# UNIVERSAL DISTRIBUTED STORAGE, CACHING & DATABASE LIBRARY ($lib::sys::store)

- **NOTE**: This specification defines the complete Universal Distributed Storage, Caching & Database Library (`$lib::sys::store`, aliased as `$lib::sys::db`). It encompasses multi-tier caching (hot memory & cold disk) with W-TinyLFU admission, S3-compatible chunked object stores, database sharding routers, multi-replica Raft-style consensus replication, HNSW and IVF-PQ vector search, and Snowflake/UUIDv7/ULID unique ID generators. Pairs cleanly with compiler-embedded client drivers and ORMs in [`$std::db`](../../std/db/std-db-library.md), [`$std::sqlalchemy`](../../std/db/std-db-sqlalchemy-library.md), [`$std::orm`](../../std/db/std-db-orm-library.md), and [`$std::nosql`](../../std/db/std-db-nosql-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model)**: Vetra is Hyper-Async. Every operation that touches the network, a disk tier (`$tier5_storage`), a replica quorum or an object store is **`ASYNC`** and returns `$handle[Result[T, SysStoreError]]`, completing via `$intr` / `$intr_cycle`. Pure in-memory operations (hot-cache lookups, shard routing, ID generation, vector distance kernels, index search on a resident graph) are **`COMPUTE`**. The only `SYNC-GATE` reachable from this library is the **strict durability fence** (`fsync`/`fdatasync`/`O_DSYNC` barrier) that the engine owns and that `WalMode::SyncEveryCommit` waits on; the library never issues its own gate. Each API group states its class in an `Exec` column or inline comment.
- **NOTE (receivers/generics)**: `&self` / `&mut self` follow the dominant sibling spelling (`R2-A3-09`); `$class: "X"[V]` generic classes and `$list<T>` containers keep the forms already used by this file.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::store`, package `"lib.sys.store"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.store" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: cluster membership/placement feeding the shard map: [`lib-sys-cluster-library.md`](lib-sys-cluster-library.md); queue/WAL streaming: [`lib-sys-mq-streaming-library.md`](lib-sys-mq-streaming-library.md); `$vmem` tiering: [`vmem-engine.md`](../../conventions/containers-and-constants.md); database engine internals (WAL, LSM): [`database-engine.md`](../../engines/database-engine.md); hashing primitives: [`std-hash-library.md`](../../std/core/std-hash-library.md); error registry: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

---

## Table of Contents

1. Architecture & Sub-Namespace Layout
2. Two-Tier Caching Engine (`cache`)
3. Database Sharding Router & Unique IDs (`shard`, `id`)
4. HNSW / IVF-PQ Vector Indexing (`vector`)
4A. S3-Compatible Multipart Chunked Object Store (`blob`)
4B. Replicated Log & Quorum Writes (`repl`)
5. Formal State Machine: Storage Replication Consensus
6. Export Declarations
7. Practical Ingestion & Usage Examples
8. Typed Error Model & Edge Cases
9. Thread-Safety, Ownership, Execution Class & Complexity Summary
10. Equivalent Features in Other Languages / Systems
11. Performance & Platform Notes
12. Testing & Benchmark Guidance
13. Addendum Export Declarations

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::store` organizes high-durability persistence, distributed caching, and vector indexing:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding | Exec |
| :--- | :--- | :--- | :--- |
| **`$lib::sys::store::cache`** | Hot in-memory W-TinyLFU cache and cold persistent disk cache | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` (hot), `$vmem.$tier5_storage` (cold) | COMPUTE hot; ASYNC cold |
| **`$lib::sys::store::shard`** | Database sharding routers (range, hash, directory sharding), scatter-gather | `$vmem.$tier2_dram` | COMPUTE route; ASYNC fan-out |
| **`$lib::sys::store::blob`**  | S3-compatible multipart chunked object store | `$vmem.$tier5_storage` | ASYNC |
| **`$lib::sys::store::vector`**| HNSW multi-layer graph vector indexing, IVF-PQ for billion-scale, similarity search, filtered search | `$vmem.$tier2_dram` (graph), `$vmem.$tier3_cxl` / `$tier5_storage` (vectors, PQ codes) | COMPUTE search; ASYNC persist |
| **`$lib::sys::store::repl`**  | Replicated write-ahead log, Raft-style quorum commit, snapshots | `$vmem.$tier2_dram` (log tail), `$vmem.$tier5_storage` (segments) | ASYNC |
| **`$lib::sys::store::id`**    | Snowflake 64-bit, UUIDv7, ULID and TSID time-ordered unique ID generators | CPU Registers | COMPUTE |

---

# 2. TWO-TIER CACHING ENGINE ($lib::sys::store::cache)

The hot tier is a sharded **W-TinyLFU** cache (Einziger/Friedman/Manes, as in Caffeine): a small admission window (1% of capacity, LRU) in front of a segmented-LRU main space (80% protected / 20% probation) guarded by a 4-bit **Count-Min sketch** frequency filter that is halved every `10 * capacity` accesses ("aging"). The cold tier is an append-only log-structured file set on `$tier5_storage` with a sparse in-memory index; entries evicted from the hot tier with `access_count >= 2` are demoted to it.

```vetra
$struct: CacheEntry[V] {
    string key;
    V value;
    u64 expires_at_ms;
    u64 access_count;
}

$enum: EvictionPolicy : u8 { WTinyLfu = 0, Lru = 1, Lfu = 2, Fifo = 3, Arc = 4 }

$struct: CacheConfig {
    u64 hot_capacity_bytes;
    u64 cold_capacity_bytes;           # 0 disables the cold tier
    EvictionPolicy policy;             # default WTinyLfu
    u32 shards;                        # power of two, default = cores * 4
    u64 max_value_bytes;               # default 1 MiB; larger values bypass the cache (ERR_SYS_STORE_VALUE_TOO_LARGE on put)
    u64 default_ttl_ms;                # 0 = no expiry
    f64 ttl_jitter;                    # 0.0..=0.5; randomises expiry to avoid synchronized stampedes (default 0.1)
    bool refresh_ahead;                # reload entries within 10% of expiry in the background
}

$struct: CacheStats {
    u64 hits_hot;
    u64 hits_cold;
    u64 misses;
    u64 evictions;
    u64 demotions;
    u64 loads_coalesced;               # singleflight savings
    u64 bytes_hot;
    u64 bytes_cold;
}

$class: "DistributedCacheManager"[V] {
    $static $fn:"new"(u64 hot_cache_capacity_bytes, u64 cold_cache_capacity_bytes) -> DistributedCacheManager[V];   # COMPUTE; W-TinyLFU defaults
    $static $fn:"with_config"(CacheConfig cfg) -> Result[DistributedCacheManager[V], SysStoreError];                  # COMPUTE; ERR_SYS_STORE_UNAVAILABLE if the cold dir cannot be opened
    $fn:"get"(&self, string key) -> Option[V];                                                                          # COMPUTE; hot tier only, never touches disk
    $fn:"get_async"(&self, string key) -> $handle[Option[V]];                                                           # ASYNC; hot then cold (promotes cold hits)
    $fn:"put"(&self, string key, V value, u64 ttl_ms) -> void;                                                          # COMPUTE; ttl_ms == 0 uses default_ttl_ms; eviction runs inline (O(1))
    $fn:"put_checked"(&self, string key, V value, u64 ttl_ms) -> Result[void, SysStoreError];                           # COMPUTE; ERR_SYS_STORE_VALUE_TOO_LARGE
    $fn:"get_or_load"(&self, string key, u64 ttl_ms, $handle[Result[V, SysStoreError]] loader) -> $handle[Result[V, SysStoreError]];   # ASYNC; singleflight: concurrent misses on one key share one loader
    $fn:"invalidate"(&self, string key) -> void;                                                                        # COMPUTE; both tiers (cold tombstone is written asynchronously)
    $fn:"invalidate_prefix"(&self, string prefix) -> $handle[u64];                                                      # ASYNC; returns entries removed
    $fn:"touch"(&self, string key, u64 ttl_ms) -> bool;                                                                 # COMPUTE; extend TTL without reading the value
    $fn:"stats"(&self) -> CacheStats;                                                                                   # COMPUTE
    $fn:"flush_cold"(&self) -> $handle[Result[void, SysStoreError]];                                                    # ASYNC; durability fence on the cold log
}
```

Semantics:

1. **Admission**: a candidate evicted from the window replaces the probation victim only if `freq(candidate) > freq(victim)` (ties favour the victim); this makes scans non-polluting (hit-ratio within 1% of Belady on Zipf workloads).
2. **TTL**: expired entries are removed lazily on access and by a hierarchical timer wheel (`O(1)` schedule/expire, 64-slot x 4 levels); `expires_at_ms` uses the monotonic clock.
3. **Singleflight**: `get_or_load` collapses a thundering herd into a single loader invocation; waiters complete together; a loader error is delivered to all waiters but not cached (negative caching is opt-in through `put` of a sentinel value with a short TTL).
4. **Consistency**: the cache is a *cache*, not a store: `put`-then-`get` on the same shard is linearizable per key; there is no cross-node coherence unless the application publishes `invalidate` events through [`lib-sys-mq-streaming-library.md`](lib-sys-mq-streaming-library.md).

---

# 3. DATABASE SHARDING ROUTER & UNIQUE IDS ($lib::sys::store::shard & id)

## 3.1 Sharding Router
```vetra
$enum: ShardStrategy {
    HashSharding,
    RangeSharding,
    DirectorySharding
}

$struct: ShardRoute {
    u32 shard_id;
    string connection_string;
    bool is_primary;
}

$struct: ShardRange {
    string lower_inclusive;            # "" = -infinity
    string upper_exclusive;            # "" = +infinity
    u32 shard_id;
}

$struct: ShardMap {
    u64 epoch;                         # increases on every resharding step
    ShardStrategy strategy;
    $list<ShardRoute> shards;
    $list<ShardRange> ranges;          # RangeSharding only
    $dict<string, u32> directory;      # DirectorySharding: tenant/key -> shard_id
    u32 hash_slots;                    # HashSharding: fixed slot count (default 16384, Redis Cluster compatible CRC16 or xxh3 slot hash)
}

$struct: ScatterResult {
    $list<$buf[u8]> rows;
    $list<(u32, SysStoreError)> shard_errors;   # partial failures when allow_partial is true
}

$class: "ShardedStorageRouter" {
    $static $fn:"new"(ShardStrategy strategy, $list<ShardRoute> shards) -> ShardedStorageRouter;      # COMPUTE
    $static $fn:"from_map"(ShardMap map) -> ShardedStorageRouter;                                       # COMPUTE
    $fn:"route_key"(&self, string routing_key) -> ShardRoute;                                           # COMPUTE; O(1) hash/directory, O(log S) range
    $fn:"route_checked"(&self, string routing_key) -> Result[ShardRoute, SysStoreError];                # COMPUTE; ERR_SYS_STORE_SHARD_NOT_FOUND
    $fn:"route_keys"(&self, &$list<string> keys) -> $dict<u32, $list<string>>;                          # COMPUTE; groups keys per shard for batched multi-get
    $fn:"execute_scatter_gather"(&self, string sql_query) -> $list<$buf[u8]>;                           # original signature (fails whole on any shard error); see scatter_async
    $fn:"scatter_async"(&self, string sql_query, bool allow_partial, u64 timeout_ms) -> $handle[Result[ScatterResult, SysStoreError]];   # ASYNC; one request per shard, concurrent, bounded by timeout_ms
    $fn:"apply_map"(&mut self, ShardMap map) -> Result[void, SysStoreError];                            # COMPUTE; ERR_SYS_STORE_SHARD_MAP_STALE if map.epoch <= current
    $fn:"split_range"(&self, string at_key, u32 new_shard_id) -> ShardMap;                              # COMPUTE; produces the next epoch's map (does not move data)
    $fn:"migrating"(&self) -> $list<u32>;                                                               # COMPUTE; shard ids with an in-flight resharding
}
```

Routing rules: `HashSharding` computes `slot = hash64(routing_key) % hash_slots` and looks the slot up in a dense `[u32; hash_slots]` slot-to-shard table (`O(1)`, one cache line per lookup); resharding moves whole slots, so only `moved_slots / hash_slots` of keys migrate (Redis Cluster / Vitess keyspace-id model). `RangeSharding` binary-searches `ranges` (`O(log S)`) and supports range scans touching only the covered shards. `DirectorySharding` is an explicit tenant-to-shard map for noisy-neighbour isolation. Scatter-gather runs shard queries concurrently (`$spawn` per shard) and merges; ordered merges use a `k`-way heap (`O(R log S)`).

## 3.2 Snowflake, UUIDv7, ULID & TSID ID Generators
```vetra
$struct: SnowflakeId {
    u64 raw_bits;
}

$enum: IdFormat : u8 { Snowflake = 0, UuidV7 = 1, Ulid = 2, Tsid = 3 }

$struct: SnowflakeLayout {
    u64 epoch_ms;                      # custom epoch (default 2024-01-01T00:00:00Z = 1704067200000)
    u8 timestamp_bits;                 # default 41
    u8 worker_bits;                    # default 10
    u8 sequence_bits;                  # default 12; timestamp_bits + worker_bits + sequence_bits must be 63
}

$class: "DistributedIdGenerator" {
    $static $fn:"new"() -> DistributedIdGenerator;                                                      # COMPUTE; default layout
    $static $fn:"with_layout"(SnowflakeLayout layout) -> Result[DistributedIdGenerator, SysStoreError]; # COMPUTE; ERR_SYS_STORE_INVALID_WORKER_ID is raised at generate time, ERR_SYS_STORE_INTERNAL for a layout that does not sum to 63
    $fn:"generate_snowflake"(&self, u16 worker_node_id) -> SnowflakeId;                                 # COMPUTE; spins/waits within the same ms on overflow
    $fn:"generate_snowflake_checked"(&self, u16 worker_node_id) -> Result[SnowflakeId, SysStoreError];  # COMPUTE; ERR_SYS_STORE_INVALID_WORKER_ID (> 1023), ERR_SYS_STORE_SNOWFLAKE_CLOCK_ROLLBACK
    $fn:"generate_uuidv7"(&self) -> string;                                                             # COMPUTE; RFC 9562 v7 canonical text
    $fn:"generate_uuidv7_bytes"(&self) -> $buf[u8, 16];                                                 # COMPUTE
    $fn:"generate_ulid"(&self) -> string;                                                               # COMPUTE; 26-char Crockford base32, monotonic within the same ms
    $fn:"generate_tsid"(&self, u16 node_id) -> u64;                                                     # COMPUTE; 42-bit ms + 22-bit (node|counter)
    $fn:"parse_snowflake"(&self, SnowflakeId id) -> (u64, u16, u16);                                    # COMPUTE; (timestamp_ms_unix, worker, sequence)
    $fn:"timestamp_of_uuidv7"(&self, string uuid) -> Result[u64, SysStoreError];                        # COMPUTE; unix ms from the first 48 bits
}
```

Bit layout (default): `0 | 41-bit ms since epoch | 10-bit worker | 12-bit sequence` (sign bit always 0, so IDs sort correctly as `i64`). UUIDv7: `48-bit unix_ts_ms | 4-bit ver(0111) | 12-bit rand_a | 2-bit var(10) | 62-bit rand_b`; within the same millisecond `rand_a`/`rand_b` use a monotonic counter seeded randomly (RFC 9562 §6.2 method 1) so IDs from one generator are strictly increasing.

---

# 4. HNSW / IVF-PQ VECTOR INDEXING FOR AGENTIC SEARCH ($lib::sys::store::vector)

Provides Hierarchical Navigable Small World (HNSW) graphs for sub-millisecond approximate nearest neighbor searches (Malkov & Yashunin), plus an IVF-PQ index (Jégou et al.) for collections too large for a resident graph.

```vetra
$enum: VectorMetric : u8 { L2 = 0, Cosine = 1, InnerProduct = 2 }

$enum: VectorQuantization : u8 { F32 = 0, F16 = 1, Bf16 = 2, Sq8 = 3, Pq = 4 }

$struct: VectorEmbedding {
    string document_id;
    $buf[f32]: vector;
}

$struct: HnswParams {
    u32 dimensions;
    u32 max_connections_m;             # M: edges per node per layer (layer 0 uses 2*M), default 16
    u32 ef_construction;               # default 200
    u32 ef_search;                     # default 64; per-query override in search_with
    VectorMetric metric;               # default Cosine (vectors normalised on insert; distance = 1 - dot)
    VectorQuantization quantization;   # default F32
    u64 max_elements;                  # capacity hint; index grows geometrically beyond it
    u64 seed;                          # level-generator seed (deterministic builds)
}

$struct: SearchHit {
    string document_id;
    f32 distance;
}

$struct: SearchOptions {
    u32 ef_search;                     # 0 = index default
    Option[string] filter_expr;        # metadata filter evaluated during graph traversal (pre-filter), e.g. "tenant == 'a' && ts > 1700000000"
    f32 max_distance;                  # +inf = unbounded
}

$class: "HnswVectorIndex" {
    $static $fn:"new"(u32 vector_dimensions, u32 max_connections_m, u32 ef_construction) -> HnswVectorIndex;   # COMPUTE; Cosine, F32
    $static $fn:"with_params"(HnswParams p) -> Result[HnswVectorIndex, SysStoreError];                          # COMPUTE
    $fn:"insert"(&mut self, VectorEmbedding embedding) -> void;                                                 # COMPUTE; original (rejects wrong dimension with ERR_SYS_STORE_VECTOR_DIMENSION_MISMATCH via insert_checked)
    $fn:"insert_checked"(&mut self, VectorEmbedding embedding) -> Result[u64, SysStoreError];                   # COMPUTE; returns the internal label; replaces an existing document_id
    $fn:"insert_batch"(&mut self, &$list<VectorEmbedding> batch) -> $handle[Result[u64, SysStoreError]];        # ASYNC; parallel build across routines; returns count
    $fn:"delete"(&mut self, string document_id) -> bool;                                                        # COMPUTE; tombstone (graph repair deferred to compact)
    $fn:"search_knn"(&self, &$buf[f32] query_vector, u32 k) -> $list<(string, f32)>;                            # COMPUTE; Returns (doc_id, distance)
    $fn:"search_with"(&self, &$buf[f32] query_vector, u32 k, SearchOptions o) -> Result[$list<SearchHit>, SysStoreError];   # COMPUTE
    $fn:"len"(&self) -> u64;                                                                                    # COMPUTE; live (non-tombstoned) elements
    $fn:"compact"(&mut self) -> $handle[Result[u64, SysStoreError]];                                            # ASYNC; rebuilds neighbour lists around tombstones, returns removed count
    $fn:"save"(&self, string path) -> $handle[Result[u64, SysStoreError]];                                      # ASYNC; bytes written; single-file format with CRC32C per section
    $static $fn:"load"(string path) -> $handle[Result[HnswVectorIndex, SysStoreError]];                         # ASYNC
}

$struct: IvfPqParams {
    u32 dimensions;
    u32 nlist;                         # number of coarse centroids (typical sqrt(N) .. 16*sqrt(N))
    u32 pq_m;                          # sub-quantizers (dimensions % pq_m == 0)
    u32 pq_bits;                       # bits per code, 8 default (256 centroids per subspace)
    u32 nprobe;                        # lists scanned per query, default 16
    VectorMetric metric;
}

$class: "IvfPqIndex" {
    $static $fn:"train"(&$list<VectorEmbedding> sample, IvfPqParams p) -> $handle[Result[IvfPqIndex, SysStoreError]];   # ASYNC; k-means for coarse + PQ codebooks (needs >= 39 * nlist training vectors)
    $fn:"add"(&mut self, VectorEmbedding e) -> Result[u64, SysStoreError];                                      # COMPUTE; assigns to nearest list, stores residual PQ code
    $fn:"search"(&self, &$buf[f32] q, u32 k, u32 nprobe, u32 rerank) -> Result[$list<SearchHit>, SysStoreError];   # COMPUTE; ADC scan, exact re-rank of the top `rerank` from full vectors when stored
}
```

Index selection: `HnswVectorIndex` for up to ~10^7 vectors that fit in DRAM (memory ~ `N * (4*dim + 8*M*2)` bytes for F32; `Sq8` cuts the vector part 4x); `IvfPqIndex` beyond that, where `pq_m = 64, pq_bits = 8` stores 64 bytes per 1536-dim vector (96x compression) and `$tier5_storage`-resident inverted lists are read via ASYNC range reads.

---

# 4A. S3-COMPATIBLE MULTIPART CHUNKED OBJECT STORE ($lib::sys::store::blob)

Wire-compatible with the S3 REST API (SigV4 authentication, path- and virtual-host-style addressing); also works against MinIO, Ceph RGW, Cloudflare R2 and GCS interoperability mode. **Every method is `ASYNC`.**

```vetra
$struct: S3MultipartChunk {
    u32 part_number;
    string etag_sha256;
    u64 size_bytes;
}

$struct: BlobObjectMetadata {
    string bucket;
    string object_key;
    u64 total_bytes;
    string content_type;
    $list<S3MultipartChunk>: chunks;
}

$struct: ObjectInfo {
    string key;
    u64 size_bytes;
    string etag;
    u64 last_modified_ms;
    string storage_class;              # "STANDARD", "STANDARD_IA", "GLACIER", ...
    Option[string] version_id;
}

$struct: ListPage {
    $list<ObjectInfo> objects;
    $list<string> common_prefixes;     # delimiter roll-up ("folders")
    Option[string] next_continuation_token;
}

$struct: PutOptions {
    Option[string] content_type;
    $dict<string, string> user_metadata;
    Option[string] if_match;           # conditional write: ETag precondition
    Option[string] if_none_match;      # "*" = create-only
    string checksum_algorithm;         # "SHA256" | "CRC32C" | "CRC64NVME" | "" (default "SHA256")
    string storage_class;
    bool server_side_encryption;       # SSE-S3 (AES-256) when true
}

$struct: BlobConfig {
    string endpoint_url;
    string bucket_name;
    string region;                     # SigV4 region, default "us-east-1"
    bool path_style;                   # true for MinIO/Ceph
    u64 part_size_bytes;               # default 16 MiB, min 5 MiB (except last), max 5 GiB
    u32 max_parts;                     # 10,000 (S3 limit)
    u32 concurrency;                   # parallel part uploads, default 8
    u32 max_retries;                   # exponential backoff with full jitter, default 5
}

$class: "BlobObjectStore" {
    $static $fn:"new"(string endpoint_url, string bucket_name) -> BlobObjectStore;                                   # COMPUTE; default BlobConfig
    $static $fn:"with_config"(BlobConfig cfg) -> BlobObjectStore;                                                    # COMPUTE
    $fn:"initiate_multipart"(&self, string object_key) -> Result[string, string];                                    # original signature (blocking-looking form kept for source compat; executes as ASYNC when awaited via initiate_multipart_async)
    $fn:"initiate_multipart_async"(&self, string object_key, PutOptions o) -> $handle[Result[string, SysStoreError]];  # ASYNC; returns upload_id
    $fn:"upload_part"(&self, string upload_id, u32 part_num, &$buf[u8] data) -> Result[S3MultipartChunk, string];    # original signature
    $fn:"upload_part_async"(&self, string upload_id, u32 part_num, &$buf[u8] data) -> $handle[Result[S3MultipartChunk, SysStoreError]];  # ASYNC; zero-copy from $buf, per-part checksum header
    $fn:"complete_multipart"(&self, string upload_id, $list<S3MultipartChunk> parts) -> Result[BlobObjectMetadata, string];   # original signature
    $fn:"complete_multipart_async"(&self, string upload_id, $list<S3MultipartChunk> parts) -> $handle[Result[BlobObjectMetadata, SysStoreError]];   # ASYNC
    $fn:"abort_multipart"(&self, string upload_id) -> $handle[Result[void, SysStoreError]];                          # ASYNC; releases stored parts
    $fn:"list_parts"(&self, string upload_id) -> $handle[Result[$list<S3MultipartChunk>, SysStoreError]];            # ASYNC; for resume after a crash
    $fn:"put_object"(&self, string object_key, &$buf[u8] data, PutOptions o) -> $handle[Result[ObjectInfo, SysStoreError]];   # ASYNC; single PUT up to 5 GiB; automatic multipart above part_size_bytes via put_stream
    $fn:"put_stream"(&self, string object_key, $stream[$buf[u8]] chunks, PutOptions o) -> $handle[Result[BlobObjectMetadata, SysStoreError]];  # ASYNC; bounded memory = concurrency * part_size
    $fn:"get_object_range"(&self, string object_key, u64 start_byte, u64 end_byte) -> Result[$buf[u8], string];      # original signature
    $fn:"get_range_async"(&self, string object_key, u64 start_byte, u64 end_byte) -> $handle[Result[$buf[u8], SysStoreError]];  # ASYNC; HTTP Range (inclusive end); ERR_SYS_STORE_RANGE_INVALID
    $fn:"head_object"(&self, string object_key) -> $handle[Result[ObjectInfo, SysStoreError]];                       # ASYNC
    $fn:"delete_object"(&self, string object_key) -> $handle[Result[void, SysStoreError]];                           # ASYNC; idempotent (404 is success)
    $fn:"copy_object"(&self, string src_key, string dst_key, Option[string] if_match) -> $handle[Result[ObjectInfo, SysStoreError]];   # ASYNC; server-side; > 5 GiB uses UploadPartCopy
    $fn:"list_objects"(&self, string prefix, Option[string] delimiter, Option[string] continuation_token, u32 max_keys) -> $handle[Result[ListPage, SysStoreError]];   # ASYNC; ListObjectsV2
    $fn:"presign_get"(&self, string object_key, u64 expires_s) -> string;                                            # COMPUTE; SigV4 query-string signature, max 7 days
    $fn:"presign_put"(&self, string object_key, u64 expires_s, Option[string] content_type) -> string;               # COMPUTE
}
```

Notes: parts are numbered `1..=10_000`; every part except the last must be `>= 5 MiB`; `complete_multipart` sends the parts in ascending order with their ETags/checksums and verifies the final composite checksum (`<sha256-of-concatenated-part-digests>-<part_count>`); `put_object` with `if_none_match: Some("*")` implements create-only semantics (S3 conditional writes); retries use full-jitter exponential backoff on `500/503/SlowDown` and connection resets only (never on `4xx`).

---

# 4B. REPLICATED LOG & QUORUM WRITES ($lib::sys::store::repl)

The storage plane replicates a write-ahead log across `2f+1` replicas with Raft semantics (leader election, log matching, commit on majority). This section specifies the application-facing API; the FSM in §5 models one write's life.

```vetra
$enum: WalMode : u8 { SyncEveryCommit = 0, GroupCommit = 1, Async = 2 }   # SyncEveryCommit waits on the engine's strict durability fence

$struct: ReplicaSetConfig {
    string group_id;
    $list<string> replicas;            # endpoints; odd count recommended
    u32 election_timeout_ms_min;       # default 150
    u32 election_timeout_ms_max;       # default 300 (randomised per election)
    u32 heartbeat_interval_ms;         # default 50
    u64 snapshot_threshold_entries;    # take a snapshot every N applied entries (default 100_000)
    u64 max_batch_bytes;               # default 1 MiB per AppendEntries
    WalMode wal_mode;                  # default GroupCommit (<= 1 ms window)
    bool read_index;                   # linearizable reads without log writes (default true)
}

$struct: LogPosition {
    u64 term;
    u64 index;
}

$struct: WriteReceipt {
    LogPosition position;
    u32 acks;                          # replicas that persisted it when the commit was declared
    u32 required_majority;
    u64 fencing_token;                 # = term, strictly increasing across leaders
}

$class: "ReplicatedLog" {
    $static $fn:"open"(ReplicaSetConfig cfg, string data_dir) -> $handle[Result[ReplicatedLog, SysStoreError]];   # ASYNC; replays the WAL, rejects a corrupt tail with ERR_SYS_STORE_WAL_CORRUPT unless repair is enabled
    $fn:"propose"(&self, &$buf[u8] entry) -> $handle[Result[WriteReceipt, SysStoreError]];                         # ASYNC; resolves after majority persisted + applied; ERR_SYS_STORE_NOT_LEADER on followers, ERR_SYS_STORE_QUORUM_NOT_REACHED on timeout
    $fn:"read_index"(&self) -> $handle[Result[u64, SysStoreError]];                                               # ASYNC; leader confirms leadership via heartbeat round, returns the commit index to wait for
    $fn:"leader"(&self) -> Option[string];                                                                         # COMPUTE; local view
    $fn:"snapshot"(&self) -> $handle[Result[LogPosition, SysStoreError]];                                          # ASYNC; compacts WAL segments below the snapshot into an immutable LSM/Parquet snapshot on $tier5_storage
    $fn:"transfer_leadership"(&self, string target) -> $handle[Result[void, SysStoreError]];                       # ASYNC
    $fn:"add_replica"(&self, string endpoint) -> $handle[Result[void, SysStoreError]];                             # ASYNC; single-server membership change (one at a time)
    $fn:"remove_replica"(&self, string endpoint) -> $handle[Result[void, SysStoreError]];                          # ASYNC
}
```

Guarantees: committed entries are durable on a majority; a leader never overwrites its own log; a stale leader's writes carry an old `term` and are rejected by followers; `fencing_token` lets external services (blob store, queue) reject zombie leaders. Membership changes use one-server-at-a-time reconfiguration (Raft dissertation §4.1), so two disjoint majorities cannot form.

---

# 5. FORMAL STATE MACHINE: STORAGE REPLICATION CONSENSUS ($stmac)

The lifecycle of a replicated write achieving quorum consensus is governed by **`storage_replication_consensus_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_storage_write_proposed {
    $id: 0;
    $name: "WRITE_PROPOSED";
    $desc: "Client write received by primary replica node; WAL entry assigned";
}

$struct: $state_storage_quorum_broadcasting {
    $id: 1;
    $name: "QUORUM_BROADCASTING";
    $desc: "Broadcasting log entries to follower replicas across network";
}

$struct: $state_storage_quorum_acknowledged {
    $id: 2;
    $name: "QUORUM_ACKNOWLEDGED";
    $desc: "Majority (floor(N/2) + 1) replicas confirmed durable write to disk";
}

$struct: $state_storage_commit_applied {
    $id: 3;
    $name: "COMMIT_APPLIED";
    $desc: "Transaction committed to state engine; success returned to client";
}

$struct: $state_storage_quorum_conflict {
    $id: 4;
    $name: "QUORUM_CONFLICT";
    $desc: "Network partition or replica timeout; transaction aborted and rolled back";
}

$struct: $state_storage_snapshot_compacted {
    $id: 5;
    $name: "SNAPSHOT_COMPACTED";
    $desc: "WAL segments compacted into immutable LSM/Parquet snapshot on $tier5_storage";
}

# State machine declaration
$stmac: ($name <- "storage_replication_consensus_fsm"; $model <- "distributed-storage") {
    $current_state: &$state_storage_write_proposed;

    $transition: ($from <- &$state_storage_write_proposed, $to <- &$state_storage_quorum_broadcasting, $guard <- (wal_written == true)) {
        $current_state <- &$state_storage_quorum_broadcasting;
    }

    $transition: ($from <- &$state_storage_quorum_broadcasting, $to <- &$state_storage_quorum_acknowledged, $guard <- (majority_acked == true)) {
        $current_state <- &$state_storage_quorum_acknowledged;
    }

    $transition: ($from <- &$state_storage_quorum_broadcasting, $to <- &$state_storage_quorum_conflict, $guard <- (quorum_timeout == true)) {
        $current_state <- &$state_storage_quorum_conflict;
    }

    $transition: ($from <- &$state_storage_quorum_acknowledged, $to <- &$state_storage_commit_applied, $guard <- (commit_applied == true)) {
        $current_state <- &$state_storage_commit_applied;
    }

    $transition: ($from <- &$state_storage_commit_applied, $to <- &$state_storage_snapshot_compacted, $guard <- (snapshot_threshold_reached == true)) {
        $current_state <- &$state_storage_snapshot_compacted;
    }

    $transition: ($from <- &$state_storage_quorum_conflict, $to <- &$state_storage_write_proposed, $guard <- (client_retry == true)) {
        $current_state <- &$state_storage_write_proposed;
    }
}
```

Transition notes: `wal_written` is the completion of the leader's local append (a durability fence under `SyncEveryCommit`); `quorum_timeout` fires after `max(2 * heartbeat_interval_ms, 1.5 * election_timeout_ms_min)`; the rollback in `QUORUM_CONFLICT` only discards *uncommitted* tail entries (a committed entry is never rolled back); `snapshot_threshold_reached` is `applied_index - last_snapshot_index >= snapshot_threshold_entries`. A retry after `QUORUM_CONFLICT` carries a client-supplied idempotency key so a write that actually committed is not applied twice.

---

# 6. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        DistributedCacheManager,
        ShardedStorageRouter,
        DistributedIdGenerator,
        HnswVectorIndex,
        IvfPqIndex,
        BlobObjectStore,
        ReplicatedLog
    };
    $struct: {
        CacheEntry,
        CacheConfig,
        CacheStats,
        ShardRoute,
        ShardRange,
        ShardMap,
        ScatterResult,
        SnowflakeId,
        SnowflakeLayout,
        VectorEmbedding,
        HnswParams,
        IvfPqParams,
        SearchHit,
        SearchOptions,
        S3MultipartChunk,
        BlobObjectMetadata,
        ObjectInfo,
        ListPage,
        PutOptions,
        BlobConfig,
        ReplicaSetConfig,
        LogPosition,
        WriteReceipt,
        $state_storage_write_proposed,
        $state_storage_quorum_broadcasting,
        $state_storage_quorum_acknowledged,
        $state_storage_commit_applied,
        $state_storage_quorum_conflict,
        $state_storage_snapshot_compacted
    };
    $enum: {
        ShardStrategy,
        EvictionPolicy,
        IdFormat,
        VectorMetric,
        VectorQuantization,
        WalMode
    };
    $stmac: {
        storage_replication_consensus_fsm
    }
}
```

---

# 7. PRACTICAL INGESTION & USAGE EXAMPLES

## 7.1 High-Speed Approximate Nearest Neighbor Vector Search
```vetra
at $env:$path::$installed <- "lib.sys.store" get { "HnswVectorIndex", "VectorEmbedding" }

$fn:"query_semantic_memory"(&$buf[f32] query_embedding) -> void {
    $var: HnswVectorIndex index <- HnswVectorIndex.new(1536, 16, 200);

    $var: $list<(string, f32)> top_results <- index.search_knn(query_embedding, 5);
    for ((doc_id, dist) in top_results) {
        $std::io::println("Match: {doc_id} (Cosine Distance: {dist})");
    }
}
```

## 7.2 Resumable large-object upload with checksum, bounded memory (ASYNC)
```vetra
at $env:$path::$installed <- "lib.sys.store" get { "BlobObjectStore", "BlobConfig", "PutOptions", "S3MultipartChunk" }

$async $fn:"upload_dataset"(string key, $stream[$buf[u8]] chunks) -> Result[BlobObjectMetadata, SysStoreError] {
    $var: BlobObjectStore store <- BlobObjectStore.with_config(BlobConfig(
        endpoint_url: "https://s3.eu-west-1.example", bucket_name: "datasets", region: "eu-west-1", path_style: false,
        part_size_bytes: 32u64 * 1024u64 * 1024u64, max_parts: 10000u32, concurrency: 8u32, max_retries: 5u32));
    $var: PutOptions opts <- PutOptions(
        content_type: Some("application/octet-stream"), user_metadata: {"origin": "etl-17"},
        if_match: None, if_none_match: Some("*"),          # create-only: fail rather than overwrite
        checksum_algorithm: "SHA256", storage_class: "STANDARD", server_side_encryption: true);
    # put_stream keeps at most concurrency * part_size = 256 MiB in flight regardless of object size.
    $ret $await store.put_stream(key, chunks, opts);
}
```

## 7.3 Sharded read-your-writes with replicated log and singleflight cache
```vetra
at $env:$path::$installed <- "lib.sys.store" get { "ShardedStorageRouter", "ReplicatedLog", "DistributedCacheManager", "ShardStrategy" }

$async $fn:"read_user"(ShardedStorageRouter router, DistributedCacheManager[$buf[u8]] cache, string user_id)
        -> Result[$buf[u8], SysStoreError] {
    $var: ShardRoute route <- router.route_checked(user_id)?;
    $ret $await cache.get_or_load("user:{user_id}", 30000u64, fetch_from_primary(route, user_id));
}
```

---

# 8. TYPED ERROR MODEL & EDGE CASES (`$lib::sys::store`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SysStoreError` -> `@error_band("E10800..E10819")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10800..E10819")
$enum: SysStoreError : u16 {
    ERR_SYS_STORE_SHARD_NOT_FOUND            = 10800,   # no route for the key / unknown shard id (was ErrShardNotFound)
    ERR_SYS_STORE_QUORUM_NOT_REACHED         = 10801,   # (acked_replicas, required_majority) now in WriteReceipt-style diagnostics (was ErrQuorumNotReached(u32,u32))
    ERR_SYS_STORE_MULTIPART_UPLOAD_ABORTED   = 10802,   # (was ErrMultipartUploadAborted)
    ERR_SYS_STORE_OBJECT_NOT_FOUND           = 10803,   # 404 / NoSuchKey / NoSuchBucket / NoSuchUpload (was ErrObjectNotFound)
    ERR_SYS_STORE_RANGE_INVALID              = 10804,   # start > end or start >= object size (HTTP 416) (was ErrRangeInvalid(u64,u64))
    ERR_SYS_STORE_VECTOR_DIMENSION_MISMATCH  = 10805,   # (was ErrVectorDimensionMismatch(u32,u32))
    ERR_SYS_STORE_SNOWFLAKE_CLOCK_ROLLBACK   = 10806,   # System clock moved backward beyond the tolerated skew (was ErrSnowflakeClockRollback)
    ERR_SYS_STORE_INVALID_WORKER_ID          = 10807,   # worker_node_id >= 2^worker_bits
    ERR_SYS_STORE_ETAG_MISMATCH              = 10808,   # part/object checksum differs from the one supplied at upload
    ERR_SYS_STORE_PART_ORDER_INVALID         = 10809,   # parts not strictly ascending, gap, or part < 5 MiB (non-last)
    ERR_SYS_STORE_VALUE_TOO_LARGE            = 10810,   # value exceeds CacheConfig.max_value_bytes or a record size limit
    ERR_SYS_STORE_NOT_LEADER                 = 10811,   # propose on a follower; the leader hint is in the diagnostic
    ERR_SYS_STORE_WAL_CORRUPT                = 10812,   # CRC32C mismatch / torn record before the tail
    ERR_SYS_STORE_INDEX_EMPTY                = 10813,   # search on an empty or untrained index
    ERR_SYS_STORE_PRECONDITION_FAILED        = 10814,   # If-Match / If-None-Match failed (HTTP 412)
    ERR_SYS_STORE_CODEC_FAILED               = 10815,   # value (de)serialization failed
    ERR_SYS_STORE_SHARD_MAP_STALE            = 10816,   # apply_map with epoch <= current, or a shard answered "moved"
    ERR_SYS_STORE_SNAPSHOT_FAILED            = 10817,   # snapshot write/verify failed; WAL kept
    ERR_SYS_STORE_UNAVAILABLE                = 10818,   # transport failure / retries exhausted / cold dir unavailable
    ERR_SYS_STORE_INTERNAL                   = 10819
}

$fn:"sys_store_error_message"(SysStoreError err) -> string;
$fn:"sys_store_error_is_retryable"(SysStoreError err) -> bool;   # QUORUM_NOT_REACHED, NOT_LEADER, SHARD_MAP_STALE, UNAVAILABLE
```

All 20 codes of the band are used. Variants that formerly carried payloads (`(acked, required)`, `(start, end)`, `(expected_dim, got_dim)`) now carry them in the structured diagnostic attached to the returned `Err` (a variant with an explicit discriminant cannot hold a payload).


> **PENDING CONVENTION (R2-H1-04)**: conventions forbid mixing explicit discriminants with payloads (`oop-and-meta-programming.md` §enum rules), so the payload-carrying variants of the original draft keep their data in a structured error diagnostic attached to the returned `Err` (documented here as the "structured diagnostic"); a normative `$diag` attachment API for error values is not yet defined.

**Edge cases**:
- `DistributedIdGenerator.generate_snowflake` embeds a 41-bit millisecond epoch, 10-bit `worker_node_id`, and 12-bit sequence counter (`4096` IDs/ms/node); if the sequence overflows within a single ms, it waits (cooperative `$yield`, not a spin of the OS thread) until the next ms, and if NTP steps the clock backward it guards monotonicity: skews `<= 5 ms` are absorbed by waiting, larger skews return `ERR_SYS_STORE_SNOWFLAKE_CLOCK_ROLLBACK` from the checked form (and make the unchecked form wait up to 1 s, then panic-free saturate by borrowing the last timestamp). The 41-bit field covers `2^41 ms = 69.7 years` from `epoch_ms`.
- `BlobObjectStore.complete_multipart` verifies every `S3MultipartChunk.etag_sha256` and part ordering before committing the object atomically (an object is either entirely visible or not at all; S3 gives this guarantee on `CompleteMultipartUpload`).
- `HnswVectorIndex.insert` requires `embedding.vector.len() == vector_dimensions`; mismatched dimensions are rejected cleanly rather than corrupting distance calculations. For `VectorMetric::Cosine` a zero vector is rejected (`ERR_SYS_STORE_VECTOR_DIMENSION_MISMATCH` is reused only for length; a zero-norm vector returns `ERR_SYS_STORE_CODEC_FAILED` with detail `"zero norm"`).
- **Tombstones**: deleting from HNSW leaves the node in the graph (still navigable) until `compact()`; `len()` excludes it, `search_*` never returns it. Heavy delete churn (> 20% tombstones) degrades recall; `compact` rebuilds affected neighbour lists.
- **Hot-key stampede**: `get_or_load` + `ttl_jitter` prevent synchronized expiry; negative results are not cached by default.
- **Scatter-gather partial failure**: `scatter_async(allow_partial: false)` cancels outstanding shard calls on the first error; with `allow_partial: true` the successful rows are returned plus `shard_errors`.
- **Multipart orphan cost**: incomplete uploads keep billing storage; `BlobObjectStore` registers aborted/failed uploads and calls `abort_multipart` in `$defer`; operators should also configure a bucket lifecycle rule (`AbortIncompleteMultipartUpload` after 7 days).
- **Split leadership**: a deposed leader that still believes it leads cannot commit (it cannot reach a majority); a client that kept a connection to it sees `ERR_SYS_STORE_QUORUM_NOT_REACHED` or `NOT_LEADER` and must retry with the leader hint and the same idempotency key.

---

# 9. THREAD-SAFETY, OWNERSHIP, EXECUTION CLASS & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity | Exec |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `DistributedCacheManager[V]` | yes | yes (sharded W-TinyLFU + disk lock) | Owns hot/cold cache tiers | `O(1)` get/put/invalidate | COMPUTE hot; ASYNC cold/load |
| `ShardedStorageRouter` | yes | yes (immutable shard map swapped atomically on `apply_map`) | Owns shard route table | `O(1)` hash/directory, `O(log S)` range route; `O(S)` scatter-gather | COMPUTE route; ASYNC scatter |
| `DistributedIdGenerator` | yes | yes (atomic CAS state) | Owns last-ms + sequence atomic | `O(1)` | COMPUTE |
| `HnswVectorIndex` | yes | yes (coarse/node RwLock; searches take shared locks, inserts lock the touched neighbourhoods) | Owns multi-layer HNSW graph | `O(log N)` approximate k-NN; insert `O(M * ef_construction * log N)` | COMPUTE; persist ASYNC |
| `IvfPqIndex` | yes | yes (immutable after train; add is append-only per list) | Owns codebooks + inverted lists | `O(nprobe * N/nlist)` ADC scan | COMPUTE |
| `BlobObjectStore` | yes | yes (HTTP/S3 client pool) | Owns S3 endpoint pool | Network/chunk-size bound | ASYNC |
| `ReplicatedLog` | yes | yes (single writer task per group) | Owns WAL segments + snapshot + membership | 1 RTT + fence per commit | ASYNC |

---

# 10. EQUIVALENT FEATURES IN OTHER LANGUAGES / SYSTEMS

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| HNSW Vector Index | `hnswlib` / `faiss` | `hnswlib` / `faiss` | `hnsw_rs` / `instant-distance` | `jvector` / Lucene HNSW | `HnswVectorIndex` |
| IVF-PQ index | `faiss::IndexIVFPQ` | `faiss.IndexIVFPQ` | `faiss-rs` | `jvector` (PQ) | `IvfPqIndex` |
| Filtered ANN | `faiss` IDSelector, Qdrant filters | `qdrant-client` | `qdrant` | Lucene `KnnVectorQuery` + filter | `SearchOptions.filter_expr` |
| S3 Multipart Store | `aws-sdk-cpp` | `boto3` | `aws-sdk-s3` / `object_store` | AWS SDK S3 / `S3TransferManager` | `BlobObjectStore` |
| Presigned URLs | `aws-sdk-cpp` | `boto3.generate_presigned_url` | `aws-sdk-s3` presigning | `S3Presigner` | `presign_get` / `presign_put` |
| Snowflake / UUIDv7 / ULID | custom, `libuuid` (v1/v4) | `uuid6`, `python-ulid` | `uuid` (v7) / `snowflake` / `ulid` | `uuid-creator`, `java-uuid-generator` | `DistributedIdGenerator` |
| W-TinyLFU cache | `cachelib` | `cachetools` (LRU/LFU only) | `moka`, `quick_cache` | Caffeine | `DistributedCacheManager` |
| Singleflight | `folly::SharedPromise` | `aiocache` | `async-singleflight` | Caffeine `AsyncLoadingCache` | `get_or_load` |
| Sharding router | Vitess `vtgate` / ProxySQL | Citus / `sqlalchemy` sharding ext | `sqlx` + custom | ShardingSphere | `ShardedStorageRouter` |
| Raft replicated log | `braft`, `nuraft`, `etcd raft` (Go) | `pysyncobj` | `openraft`, `raft-rs` | Apache Ratis, Atomix | `ReplicatedLog` |

Not provided: multi-key distributed transactions / 2PC (use a database engine; see [`database-engine.md`](../../engines/database-engine.md)), erasure-coded object placement (Ceph CRUSH), consistent-hash cache clusters (use [`lib-sys-cluster-library.md`](lib-sys-cluster-library.md) rings to pick the cache node).

---

# 11. PERFORMANCE & PLATFORM NOTES

- **HNSW Tuning**: `max_connections_m = 16..32` and `ef_construction = 200` achieve `> 98%` recall@10 at `< 1 ms` query latency on 1M 1536-dim `f32` vectors using `$std::simd` AVX-512 / NEON dot-product kernels (a 1536-dim dot product is 96 AVX-512 FMAs ~ `35 ns`; one query visits `~ ef_search * M ~ 1000` nodes). `Sq8` quantization cuts memory 4x for `< 1%` recall loss; `Bf16` cuts it 2x with negligible loss on normalised embeddings.
- **Hot/Cold Cache**: Hot tier resides in `$vmem.$tier0_cache` / `$tier2_dram` while cold evicted entries spill to `$tier5_storage` NVMe. Hot get/put: `~40-80 ns`; cold get: one NVMe read (`~80 us`) through the sparse index.
- **Group commit**: `WalMode::GroupCommit` batches all proposals arriving within a 1 ms (or 1 MiB) window into one fence; throughput rises from `~ 1/fsync_latency` (e.g. 10 k commits/s at 100 us fsync) to `> 200 k` entries/s while per-entry latency stays `<= 1 ms + fsync`.
- **Object store**: `part_size_bytes = 16..64 MiB` with `concurrency = 8..16` saturates 10-25 Gb/s links; requests use HTTP/2 or keep-alive pools; `upload_part_async` hashes while sending (single pass over the `$buf`).
- **Snowflake**: one generator sustains `4096 IDs/ms = 4.096 M IDs/s` per worker id; hot path is one atomic CAS (`~ 10 ns`).
- **Platforms**: pure Vetra over `$std::net`/`$std::fs`; SIMD kernels select AVX2/AVX-512 (x86-64) or NEON/SVE2 (ARM64) at load time; the scalar fallback is bit-identical for `L2` and within `1 ulp` for `Cosine`.

---

# 12. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) Snowflake monotonicity & uniqueness under 16 concurrent `$routine`s, (2) HNSW recall@10 vs. brute-force exact k-NN, (3) `BlobObjectStore` multipart upload + `get_object_range` byte accuracy, (4) `storage_replication_consensus_fsm` quorum timeout -> conflict rollback, (5) W-TinyLFU hit ratio on a Zipf(0.99) trace vs LRU, (6) singleflight collapses 1,000 concurrent misses into 1 load, (7) shard map epoch monotonicity, (8) WAL torn-tail recovery.

```vetra
$test: "snowflake_unique_and_monotone_under_contention" {
    $var: DistributedIdGenerator gen <- DistributedIdGenerator.new();
    $var: $list<$handle[$list<u64>]> hs <- [];
    for (t in 0..16) {
        hs.push($spawn {
            $var: $list<u64> out <- [];
            for (i in 0..100000) { out.push(gen.generate_snowflake_checked(1u16).unwrap().raw_bits); }
            $ret out;
        });
    }
    $var: $set<u64> seen <- {};
    for (h in hs) {
        $var: $list<u64> ids <- h.await_blocking_in_test();
        for (k in 1..ids.len()) { assert(ids[k] > ids[k - 1]); }     # strictly increasing within one thread
        for (id in ids) { assert(seen.insert(id)); }                  # globally unique (same worker id: the CAS state serializes)
    }
}

$test: "multipart_part_too_small_rejected" {
    $var: BlobObjectStore s <- BlobObjectStore.with_config(minio_test_cfg());
    $var: string up <- s.initiate_multipart_async("t/obj", PutOptions.default()).await_blocking_in_test().unwrap();
    $var: $buf[u8] tiny <- $buf[u8].filled(1024, 0u8);
    s.upload_part_async(up, 1u32, &tiny).await_blocking_in_test().unwrap();
    s.upload_part_async(up, 2u32, &tiny).await_blocking_in_test().unwrap();
    $var: Result[BlobObjectMetadata, SysStoreError] r <- s.complete_multipart_async(up, parts_1_2).await_blocking_in_test();
    assert(r.unwrap_err() == SysStoreError::ERR_SYS_STORE_PART_ORDER_INVALID);    # part 1 < 5 MiB and not last
}

$bench: "hnsw_search_knn_1m_1536d"(iterations: 100000, warmup: 1000) {
    black_box(index_1m.search_knn(&query, 10));
}
$bench: "cache_hot_get_hit"(iterations: 10000000, warmup: 100000) {
    black_box(cache.get("k17"));
}
```

> **PENDING CONVENTION (R2-C3-02)**: `h.await_blocking_in_test()` is the shared test-only blocking wait on a `$handle[T]`; `$buf[u8].filled`, `PutOptions.default()` and the `$spawn { ... }` block form follow dominant sibling usage and are unverified helper names (see follow-up A5 "unverified identifiers").

- Benchmark HNSW QPS & recall@10, cache hit/miss throughput (ops/s), `propose` commit latency (p50/p99) under `GroupCommit` vs `SyncEveryCommit`, multipart upload throughput (MB/s) at 8/16 concurrency, and Snowflake generation rate.

---

# 13. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { SysStoreError };
    $fn: { sys_store_error_message, sys_store_error_is_retryable }
}
```
