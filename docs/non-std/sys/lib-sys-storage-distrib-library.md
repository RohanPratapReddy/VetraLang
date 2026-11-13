# UNIVERSAL DISTRIBUTED STORAGE, CACHING & DATABASE LIBRARY ($lib::sys::store)

- **NOTE**: This specification defines the complete Universal Distributed Storage, Caching & Database Library (`$lib::sys::store`, aliased as `$lib::sys::db`). It encompasses multi-tier caching (hot memory & cold disk), S3-compatible chunked object stores, database sharding routers, multi-replica consensus, HNSW vector search, and Snowflake/UUIDv7 unique ID generators. Pairs cleanly with compiler-embedded client drivers and ORMs in [`$std::db`](../../std/db/std-db-library.md), [`$std::sqlalchemy`](../../std/db/std-db-sqlalchemy-library.md), [`$std::orm`](../../std/db/std-db-orm-library.md), and [`$std::nosql`](../../std/db/std-db-nosql-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::store`, package `"lib.sys.store"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.store" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::store` organizes high-durability persistence, distributed caching, and vector indexing:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::sys::store::cache`** | Hot in-memory LRU cache and cold persistent disk cache | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$lib::sys::store::shard`** | Database sharding routers (range, hash, directory sharding) | `$vmem.$tier2_dram` |
| **`$lib::sys::store::blob`**  | S3-compatible multipart chunked object store | `$vmem.$tier5_storage` |
| **`$lib::sys::store::vector`**| HNSW multi-layer graph vector indexing and similarity search | `$vmem.$tier2_dram` |
| **`$lib::sys::store::id`**    | Snowflake 64-bit and UUIDv7 time-ordered unique ID generators | CPU Registers |

---

# 2. TWO-TIER CACHING ENGINE ($lib::sys::store::cache)

```vetra
$struct: CacheEntry[V] {
    string key;
    V value;
    u64 expires_at_ms;
    u64 access_count;
}

$class: "DistributedCacheManager"[V] {
    $fn:"new"(u64 hot_cache_capacity_bytes, u64 cold_cache_capacity_bytes) -> DistributedCacheManager[V];
    $fn:"get"(string key) -> Option<V>;
    $fn:"put"(string key, V value, u64 ttl_ms) -> void;
    $fn:"invalidate"(string key) -> void;
}
```

---

# 3. DATABASE SHARDING ROUTER & UNIQUE IDS ($lib::sys::store::shard & id)

## 1. Sharding Router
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

$class: "ShardedStorageRouter" {
    $fn:"new"(ShardStrategy strategy, $list<ShardRoute> shards) -> ShardedStorageRouter;
    $fn:"route_key"(string routing_key) -> ShardRoute;
    $fn:"execute_scatter_gather"(string sql_query) -> $list<$buf[u8]>;
}
```

## 2. Snowflake & UUIDv7 ID Generators
```vetra
$struct: SnowflakeId {
    u64 raw_bits;
}

$class: "DistributedIdGenerator" {
    $fn:"generate_snowflake"(u16 worker_node_id) -> SnowflakeId;
    $fn:"generate_uuidv7"() -> string;
}
```

---

# 4. HNSW VECTOR INDEXING FOR AGENTIC SEARCH ($lib::sys::store::vector)

Provides Hierarchical Navigable Small World (HNSW) graphs for sub-millisecond approximate nearest neighbor searches:

```vetra
$struct: VectorEmbedding {
    string document_id;
    $buf[f32]: vector;
}

$class: "HnswVectorIndex" {
    $fn:"new"(u32 vector_dimensions, u32 max_connections_m, u32 ef_construction) -> HnswVectorIndex;
    $fn:"insert"(VectorEmbedding embedding) -> void;
    $fn:"search_knn"(&$buf[f32] query_vector, u32 k) -> $list<(string, f32)>; # Returns (doc_id, distance)
}
```

---

# 4A. S3-COMPATIBLE MULTIPART CHUNKED OBJECT STORE ($lib::sys::store::blob)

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

$class: "BlobObjectStore" {
    $fn:"new"(string endpoint_url, string bucket_name) -> BlobObjectStore;
    $fn:"initiate_multipart"(string object_key) -> Result[string, string];
    $fn:"upload_part"(string upload_id, u32 part_num, &$buf[u8] data) -> Result[S3MultipartChunk, string];
    $fn:"complete_multipart"(string upload_id, $list<S3MultipartChunk> parts) -> Result[BlobObjectMetadata, string];
    $fn:"get_object_range"(string object_key, u64 start_byte, u64 end_byte) -> Result[$buf[u8], string];
}
```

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
    $desc: "Majority ($N/2 + 1$) replicas confirmed durable write to disk";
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
}
```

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
        BlobObjectStore
    };
    $struct: {
        CacheEntry,
        ShardRoute,
        SnowflakeId,
        VectorEmbedding,
        S3MultipartChunk,
        BlobObjectMetadata,
        $state_storage_write_proposed,
        $state_storage_quorum_broadcasting,
        $state_storage_quorum_acknowledged,
        $state_storage_commit_applied,
        $state_storage_quorum_conflict,
        $state_storage_snapshot_compacted
    };
    $enum: {
        ShardStrategy
    };
    $stmac: {
        storage_replication_consensus_fsm
    }
}
```

---

# 7. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. High-Speed Approximate Nearest Neighbor Vector Search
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

---

# 8. TYPED ERROR MODEL & EDGE CASES (`$lib::sys::store`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SysStoreError` -> `@error_band("E10800..E10819")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10800..E10819")
$enum: SysStoreError {
    ErrShardNotFound(string),
    ErrQuorumNotReached(u32, u32), # (acked_replicas, required_majority)
    ErrMultipartUploadAborted(string),
    ErrObjectNotFound(string),
    ErrRangeInvalid(u64, u64),
    ErrVectorDimensionMismatch(u32, u32),
    ErrSnowflakeClockRollback    # System clock moved backward before last timestamp
}

$fn:"sys_store_error_message"(SysStoreError err) -> string;
```

**Edge cases**:
- `DistributedIdGenerator.generate_snowflake` embeds a 41-bit millisecond epoch, 10-bit `worker_node_id`, and 12-bit sequence counter (`4096` IDs/ms/node); if the sequence overflows within a single ms, it spins until the next ms, and if NTP steps the clock backward, it guards monotonicity.
- `BlobObjectStore.complete_multipart` verifies every `S3MultipartChunk.etag_sha256` and part ordering before committing the object atomically.
- `HnswVectorIndex.insert` requires `embedding.vector.len() == vector_dimensions`; mismatched dimensions are rejected cleanly rather than corrupting distance calculations.

---

# 9. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `DistributedCacheManager[V]` | yes | yes (sharded LRU + disk lock) | Owns hot/cold cache tiers | `O(1)` get/put/invalidate |
| `ShardedStorageRouter` | yes | yes (immutable shard map) | Owns shard route table | `O(1)` hash/range route; `O(S)` scatter-gather |
| `DistributedIdGenerator` | yes | yes (atomic CAS state) | Owns last-ms + sequence atomic | `O(1)` |
| `HnswVectorIndex` | yes | yes (coarse/node RwLock) | Owns multi-layer HNSW graph | `O(log N)` approximate k-NN |
| `BlobObjectStore` | yes | yes (HTTP/S3 client pool) | Owns S3 endpoint pool | Network/chunk-size bound |

---

# 10. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| HNSW Vector Index | `hnswlib` / `faiss` | `hnswlib` / `faiss` | `hnsw_rs` / `instant-distance` | `jvector` / Lucene HNSW | `HnswVectorIndex` |
| S3 Multipart Store | `aws-sdk-cpp` | `boto3` | `aws-sdk-s3` / `object_store` | AWS SDK S3 | `BlobObjectStore` |
| Snowflake / UUIDv7 | custom | `uuid6` | `uuid` (v7) / `snowflake` | `uuid-creator` | `DistributedIdGenerator` |

---

# 11. PERFORMANCE & PLATFORM NOTES

- **HNSW Tuning**: `max_connections_m = 16..32` and `ef_construction = 200` achieve `> 98%` recall@10 at `< 1 ms` query latency on 1M 1536-dim `f32` vectors using `$std::simd` AVX-512 / NEON dot-product kernels.
- **Hot/Cold Cache**: Hot tier resides in `$vmem.$tier0_cache` / `$tier2_dram` while cold evicted entries spill to `$tier5_storage` NVMe.

---

# 12. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) Snowflake monotonicity & uniqueness under 16 concurrent `$routine`s, (2) HNSW recall@10 vs. brute-force exact k-NN, (3) `BlobObjectStore` multipart upload + `get_object_range` byte accuracy, (4) `storage_replication_consensus_fsm` quorum timeout -> conflict rollback.
- Benchmark HNSW QPS & recall@10, and cache hit/miss throughput (ops/s).

---

# 13. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { SysStoreError };
    $fn: { sys_store_error_message }
}
```
