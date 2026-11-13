# END-TO-END HIGH-SPEED DATABASE STORAGE, QUERY & TRANSACTION ENGINE SPECIFICATION (`DbEngine`)

- **NOTE**: This specification defines Vetra's native **Database Execution Engine (`DbEngine`)**, providing vectorized, cache-conscious, space- and time-complexity-optimal primitives powering **`$std::db`** (`Psycopg2/3`, `asyncpg`, `PyMySQL`, `mysqlclient`, `mysql-connector-python`, `python-oracledb`, `pyodbc`), **`$std::sqlalchemy`** (Core + ORM), **`$std::orm`** (`Peewee`, `Tortoise`, `Pony`, `SQLObject` + Django ORM **`$std::backend::orm`**), **`$std::nosql`** (`PyMongo`, `MongoEngine`, `redis-py`, `cassandra-driver`, `neo4j`), **`$std::$file:binaryfmt`** (`sqlite3`, `shelve`, `dbm`), **`$std::graph` / `$std::tree`** (`StaticCsrGraph`, `PackedMemoryGraph`, `BPlusTree`, `CompressedRadixTree` in [`std-graph-tree-library.md`](../std/graphs/std-graph-tree-library.md) and [`std-trees-containers-library.md`](../std/graphs/std-trees-containers-library.md)), and **`$std::dataframe`** SQL bridges.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Top-level **Phase-0 engine dunders (`__dbe_*__`)** execute **before** AST compilation and runtime step `0` to pre-initialize HugePage `$vmem` buffer pools, `O_DIRECT` WAL rings, index roots, and JIT query plan caches per [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) — **100% forbidden inside functions, routines, classes, structs, traits, or `$export`** (`E0801`–`E0808`). Internal class members strictly use **`$_`**, **`_$`** , **`$_..._$`** anti-dunder sigils.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. ENGINE POSITION, PIPELINE ARCHITECTURE & PHASE-0 `__dbe_*__` INITIALIZATION

```mermaid
flowchart LR
    P0["Phase-0 Engine Dunders (__dbe_*__)<br/>Pre-boot $tier2_dram HugePage BPool, WAL Ring & JIT Cache"]
    WIRE["ZeroCopyWireFramer & Pipelining<br/>O(1*RTT + N/B) Binary Bind / RESP3 / BSON / CQLv5 / Bolt"]
    ORMUOW["BitsetUnitOfWork & JitVectorizedExecutor<br/>64-bit Dirty Bitset O(1) + Kahn O(V+E) + 1024-Row SIMD Microbatch"]
    IDX["SimdBPlusPageIndex / ART / LsmRibbonStore / CsrGraphEngine<br/>O(log_B N) / O(k) / 7-bit Ribbon / CSR Graph"]
    POOL["S3FifoBufferPool & EpochMvccStore<br/>O(1) Scan-Resistant Eviction + Wait-Free Snapshot EBR"]
    VMEM["Vetra $vmem Hierarchy<br/>$tier0_cache <-> $tier2_dram <-> $tier3_cxl <-> $tier4_zram <-> $tier5_storage"]

    P0 --> WIRE --> ORMUOW --> IDX --> POOL --> VMEM
```

## 1. Phase-0 Top-Level Engine Startup Controls (`__dbe_*__`, Pre-AST & Pre-Step 0)
Evaluated before AST compilation and step `0` so database buffer frames, WAL submission queues, and JIT expression kernels start resident in `$vmem`:

```vetra
# Top-level Phase-0 Engine Scope ONLY (strictly forbidden inside $fn / $cls / $struct / $export)
__dbe_bpool__ <- "s3fifo_2mb_huge";      # 128-bit (L=9 <= 12): lock S3-FIFO buffer frames in $tier2_dram HugePages
__dbe_wal__   <- "nvme_odirect_group";   # 128-bit (L=7 <= 12): O_DIRECT NVMe group-commit WAL ring ($tier5_storage)
__dbe_idx__   <- "bplus_art_ribbon";     # 128-bit (L=7 <= 12): SIMD B+Tree + ART + Ribbon SSTable index topology
__dbe_mvcc__  <- "epoch_ebr_ssi";        # 128-bit (L=8 <= 12): Wait-free Epoch-Based Reclamation MVCC snapshots
__dbe_jit__   <- "simd_1024_vector";     # 128-bit (L=7 <= 12): 1024-row L1-resident vectorized query JIT
__dbe_uow__   <- "bitset_kahn_batch";    # 128-bit (L=7 <= 12): u64 dirty bitset + Kahn O(V+E) batch DML flush
__dbe_vmem_tier_layout__   <- "dram_huge_cxl_zram_nvme";    # 256-bit (L=20 <= 28): Phase-0 S3-FIFO/LSM $vmem tier descriptor
__dbe_jit_plan_cache__     <- "prepared_plan_simd_v1";      # 256-bit (L=18 <= 28): Phase-0 JIT query plan & ART/B+Tree dispatch cache
```

---

# 2. ASYMPTOTIC TIME & SPACE COMPLEXITY MATRIX (VS. CONVENTIONAL PYTHON DATABASE STACKS)

| Operation / Subsystem | Conventional Python Stack Bottleneck | Vetra `DbEngine` Algorithm & Structure | `DbEngine` Time | `DbEngine` Space |
| :--- | :--- | :--- | :--- | :--- |
| **B-Tree Page Search (`sqlite3`, local index)** | Pointer/binary scalar loop over unaligned pages -> branch mispredicts | `SimdBPlusPageIndex` (AVX2 16-key SIMD prefix node on 4–16 KB `$vmem` pages) | **$O(\log_B N)$** ($B \approx 256$, height $\le 4$ for $10^9$ rows) | **$O(N / B)$** pages, >=70% page fill |
| **ORM Identity Map & In-Memory PK Lookup** | Python `WeakValueDictionary` (hash collisions + GC pressure) | `AdaptiveRadixTree` (`ART`: `Node4`/`Node16`/`Node48`/`Node256` w/ path compression) | **$O(k)$** in key byte len $k$ (0 collisions, sorted!) | **~2–4× smaller** than plain radix tries |
| **Buffer Pool Replacement (`sqlite3`, `Session`)** | Classic LRU suffers sequential-scan pollution + global mutex | `S3FifoBufferPool` (Small 10% + Main 90% + Ghost queue, lock-free atomics) | **$O(1)$ admit & evict** | **$O(M)$ buffer frames**, 0 scan thrashing |
| **Wide-Column / KV Writes & Negative Probes (`Cassandra`, `dbm`, `shelve`)** | Slow per-key read-before-write & 10–14 bit Bloom overhead | `LsmRibbonStore` (Wait-free Memtable -> LZ4 SSTable + **Ribbon Filter**) | **$O(1)$ amortized write**; **$O(1)$ negative lookup** | **~7 bits/key Ribbon Filter** (**30% less RAM** vs Bloom) |
| **SQLAlchemy / Pony Predicate & Agg Execution** | Python Volcano row-by-row object/tuple boxing ($O(N)$ virtual calls) | `JitVectorizedExecutor` (JIT-compiled fused 1024-row `$tier0_cache` micro-batches) | **$O(N)$ single SIMD pass** (10–30× higher IPC) | **$O(1024 \cdot W)$ scratchpad** in L1/L2 cache |
| **ORM Dirty Tracking & FK Ordering (`SQLAlchemy`, `Django`, `Peewee`, `Tortoise`)** | Per-attribute `__dict__` snapshot copy + $O(V^2)$ sort | `BitsetUnitOfWork` (`u64 dirty_mask` `tzcnt` + **Kahn's Topological Sort**) | **$O(1)$ dirty check**; **$O(V + E)$ flush plan** | **$8\text{ B}$ dirty state/entity** |
| **SQL / Redis / CQL / Bolt Wire Framing (`asyncpg`, `Psycopg3`, `redis-py`)** | Per-row Python `tuple`/`dict` packing + synchronous RTT stalls | `ZeroCopyWireFramer` (pre-allocated `$vmem` iovec batching + `ListPack` + `SkipList`) | **$O(1 \cdot \text{RTT} + N / B)$ pipelined** | **$3$–$5\times$ smaller Redis `ListPack`** than dict/list nodes |
| **MVCC Concurrency (`PostgreSQL`, `SQLite WAL`, `Tortoise`)** | Lock-manager hash contention / reader-writer lock cache-line ping-pong | `EpochMvccStore` (Wait-free Epoch-Based Reclamation version chain) | **$O(1)$ snapshot acquire** (0 reader locks) | **$O(N + \Delta)$ bounded deltas** reclaimed per epoch |
| **Graph Traversal (`Neo4j` Cypher 1..K hops)** | Python `dict` edge adjacency lists -> random pointer chasing | `CsrGraphEngine` (**Compressed Sparse Row `CSR`** + Direction-Optimizing BFS) | **$O(\text{deg}(v))$ sequential** / $O(\|V\|+\|E\|)$ BFS | **$O(\|V\| + \|E\|)$ contiguous** (`8B` offsets + `4B` edges) |

---

# 3. CORE ENGINE PRIMITIVES, INDEXES & VECTORIZED EXECUTION (`DbEngine`)

```vetra
$enum: IndexTopologyKind { SimdBPlusTree, AdaptiveRadixArt, LsmRibbonCompacted, CsrAdjacencyGraph, SwissHashIndex }
$enum: WalSyncPolicy     { GroupCommitNvmeDirect, AsyncBufferedZram, SynchronousBarrier }

$struct: DbEngineConfig {
    IndexTopologyKind primary_index;
    WalSyncPolicy wal_policy;
    u64 buffer_pool_bytes;        # e.g., HugePage pool in $tier2_dram
    u32 page_size_bytes;          # 4096 or 16384 bytes
    u32 jit_batch_rows;           # Canonical 1024 rows to lock working set inside $tier0_cache
    u32 group_commit_window_us;   # Microsecond NVMe WAL coalesce window
    bool enable_ebr_mvcc;
}

# 1. O(log_B N) Cache-Line Aligned SIMD B+Tree & O(k) Adaptive Radix Tree (ART)
$cls: "SimdBPlusPageIndex" {
    $field: u32 fanout_b;         # e.g., B = 256 on 16KB hugepage node
    $field: u8 height;

    $static $method: "create"(u32 page_bytes <- 16384u32) -> SimdBPlusPageIndex;
    $mtd:"search_simd"($self_ref, &$buf[u8] key) -> Option[u64];                     # AVX2 16-key comparison -> O(log_B N)
    $mtd:"insert_split"(&mut self, &$buf[u8] key, u64 row_rid) -> Result[void, DbIntegrityError];
    $mtd:"range_scan_leaf"($self_ref, &$buf[u8] low_key, &$buf[u8] high_key, &mut $list[u64] out_rids) -> u32;
}

$cls: "AdaptiveRadixTree" {
    $field: u64 entry_count;
    $static $method: "new"() -> AdaptiveRadixTree;
    $mtd:"get_art"($self_ref, &$buf[u8] key) -> Option[u64];                         # O(k) path-compressed Node4/16/48/256
    $mtd:"insert_art"(&mut self, &$buf[u8] key, u64 val_ptr) -> void;                # O(k)
    $mtd:"prefix_scan"($self_ref, &$buf[u8] prefix, &mut $list[u64] out_vals) -> u32;
}

# 2. O(1) Scan-Resistant S3-FIFO Buffer Pool & ~7-bit Ribbon LSM Engine
$cls: "S3FifoBufferPool" {
    $field: u64 total_frames;
    $field: u64 hit_count;
    $field: u64 miss_count;

    $static $method: "new"(u64 pool_bytes, u32 page_bytes <- 4096u32) -> Result[S3FifoBufferPool, VmemErrc];
    $mtd:"pin_page"(&mut self, u64 page_id) -> Result[*u8, DbOperationalError];       # O(1) Small/Main/Ghost ring check
    $mtd:"unpin_page"(&mut self, u64 page_id, bool dirty) -> void;
    $mtd:"evict_one_o1"(&mut self) -> Option[u64];                                   # O(1) scan-resistant eviction
}

$cls: "LsmRibbonStore" {
    $field: u64 memtable_bytes;
    $field: u32 level_count;

    $static $method: "open"(str wal_dir, f64 bits_per_key <- 7.2) -> Result[LsmRibbonStore, DbOperationalError];
    $mtd:"put_amortized_o1"(&mut self, &$buf[u8] key, &$buf[u8] val) -> Result[void, DbOperationalError];
    $mtd:"may_contain_ribbon"($self_ref, &$buf[u8] key) -> bool;                     # 30% smaller than Bloom -> O(1)
    $mtd:"get_tiered"($self_ref, &$buf[u8] key) -> Result[Option[$buf[u8]], DbOperationalError];
    $mtd:"compact_background"(&mut self) -> Result[u64, DbOperationalError];
}

# 3. Pipelined Binary Wire Codec, 1024-Row SIMD Query JIT & Kahn O(V+E) Unit-of-Work
$cls: "ZeroCopyWireFramer" {
    $field: u32 iovec_batch_limit;
    $static $method: "new"(u32 batch_limit <- 512u32) -> ZeroCopyWireFramer;
    $mtd:"encode_binary_params_iovec"(&mut self, &$list[Any] params, &mut $buf[u8] out_slab) -> u32; # Zero per-param alloc
    $mtd:"flush_pipeline_batch"(&mut self, u64 socket_fd) -> Result[u32, DbOperationalError];        # O(1*RTT + N/B)
    $mtd:"decode_resp3_bson_cql_view"($self_ref, &$buf[u8] rx_slab) -> u32;                          # Zero-copy view slices
}

$cls: "JitVectorizedExecutor" {
    $field: u32 batch_rows;       # Default 1024 rows pinned in $tier0_cache
    $static $method: "compile_ast_plan"(str sql_or_pony_ir) -> Result[JitVectorizedExecutor, DbProgrammingError];
    $mtd:"exec_batch_filter_agg"(&mut self, &$buf[u8] col_batch, &mut $buf[u8] out_mask_and_aggs) -> u64; # O(N) vectorized SIMD
}

$cls: "BitsetUnitOfWork" {
    $field: u32 entity_count;
    $mtd:"mark_dirty_bit"(&mut self, u32 entity_slot, u8 field_idx) -> void;                         # O(1) bit OR on u64 mask
    $mtd:"count_dirty_tzcnt"($self_ref, u32 entity_slot) -> u32;                                     # Hardware popcnt -> O(1)
    $mtd:"topo_sort_kahn_dml"(&mut self, &$list[(u32, u32)] fk_edges, &mut $list[u32] out_order) -> Result[void, DbIntegrityError]; # O(V+E)
}

# 4. Wait-Free EBR MVCC & Compressed Sparse Row (CSR) Graph Traversal
$cls: "EpochMvccStore" {
    $field: u64 global_epoch;
    $mtd:"begin_snapshot_waitfree"(&mut self) -> u64;                                                # O(1), zero reader locks
    $mtd:"commit_tx_ssi_validate"(&mut self, u64 tx_id) -> Result[u64, StaleDataError];
    $mtd:"reclaim_dead_versions"(&mut self, u64 min_active_epoch) -> u64;
}

$cls: "CsrGraphEngine" {
    $field: u64 vertex_count;
    $field: u64 edge_count;
    $mtd:"build_from_edges"(&mut self, u64 num_v, &$list[(u32, u32)] edges) -> void;                 # O(V + E) space
    $mtd:"bfs_direction_optimizing"($self_ref, u32 root_v, u32 max_hops, &mut $list[u32] out_visited) -> u64; # Top-down/bottom-up
}
```

---

# 4. VETRA `$vmem` TIER OPTIMIZATION SCENARIOS (`VmemDbOptimizer`)

| `$vmem` Scenario | Hardware Tier Binding | Complexity / Latency Benefit | Target DB / ORM / NoSQL Systems |
| :--- | :--- | :--- | :--- |
| **`Tier0HotIndexPin`** | Pin `AdaptiveRadixTree` roots, top 2 B+Tree levels, `RibbonFilter` bit arrays, Redis `SwissDict` tags & `1024`-row JIT scratchpad in **`$tier0_cache`** | Keeps index root probes & vectorized filter loops inside L1/L2 SRAM (~1–4 ns) | `SQLAlchemy`, `asyncpg`, `redis-py`, `sqlite3` |
| **`Tier2HugePageBPool`** | Map `S3FifoBufferPool` frames + `EpochMvccStore` version slabs on `mlock` 2MB HugePages in **`$tier2_dram`** | Eliminates OS 4KB TLB misses during multi-GB OLTP buffer lookups ($O(1)$ frame resolve) | `Psycopg3`, `MySQL`, `Oracle`, `Django ORM`, `Peewee` |
| **`Tier3CxlColumnCache`** | Stream cold analytical / `DataFrame` column chunks & old historical MVCC snapshots to disaggregated **`$tier3_cxl`** | Preserves hot OLTP buffer hit-rates during heavy analytical scans (`read_sql`, `SQLAlchemy`) | `SQLAlchemy`, `std::dataframe`, OLAP read replicas |
| **`Tier4ZramWarmPages`** | LZ4-compress evicted clean/warm pages & cold `shelve`/`dbm` buckets in **`$tier4_zram`** before NVMe eviction | Doubles effective working buffer capacity at ~1/10th NVMe latency | `shelve`, `dbm`, `PyMongo` cache, `sqlite3` |
| **`Tier5NvmeDirectWal`** | Flush `LsmRibbonStore` group-commit WAL & compacted SSTables via kernel-bypass `O_DIRECT` DMA to **`$tier5_storage`** | Amortizes `fsync` overhead across batched concurrent transactions ($O(1)$ amortized/tx) | `Cassandra`, `sqlite3` WAL, `MongoEngine`, `Neo4j` |

```vetra
$cls: "VmemDbOptimizer" {
    $static $method: "pin_art_ribbon_tier0"(&mut AdaptiveRadixTree art, &mut LsmRibbonStore lsm) -> Result[void, VmemErrc];
    $static $method: "alloc_hugepage_s3fifo"(u64 bytes) -> Result[S3FifoBufferPool, VmemErrc];
    $static $method: "offload_cold_olap_cxl"(u64 cold_bytes) -> Result[u64, VmemErrc];
    $static $method: "flush_nvme_odirect_group_wal"(u32 tx_batch_count) -> Result[u64, DbOperationalError];
}
```

---

# 5. FORMAL STATE MACHINE (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_dbe_phase0_bpool_locked { $id: 0; u64 hugepage_bytes; u32 s3fifo_frames; }
$struct: $state_dbe_wire_pipelining    { $id: 1; u32 batch_statements; str protocol_mode; }
$struct: $state_dbe_uow_kahn_flushing  { $id: 2; u32 dirty_entities; bool kahn_dag_valid; }
$struct: $state_dbe_jit_simd_executing { $id: 3; u64 rows_processed; u32 batch_rows; }
$struct: $state_dbe_wal_group_commit   { $id: 4; u64 lsn_flushed; bool ebr_epoch_advanced; }
$struct: $state_dbe_fault_rolled_back  { $id: 5; str error_id; u64 rolled_back_lsn; }

$stmac: ($name <- "DatabaseEngineStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_dbe_phase0_bpool_locked;
    $transition: ($from <- &$state_dbe_phase0_bpool_locked, $to <- &$state_dbe_wire_pipelining,    $guard <- (vmem_bpool_pinned == true)) { $current_state <- &$state_dbe_wire_pipelining; }
    $transition: ($from <- &$state_dbe_wire_pipelining,    $to <- &$state_dbe_uow_kahn_flushing,  $guard <- (orm_dirty_entities_nonzero == true)) { $current_state <- &$state_dbe_uow_kahn_flushing; }
    $transition: ($from <- &$state_dbe_wire_pipelining,    $to <- &$state_dbe_jit_simd_executing, $guard <- (read_or_core_plan_ready == true)) { $current_state <- &$state_dbe_jit_simd_executing; }
    $transition: ($from <- &$state_dbe_uow_kahn_flushing,  $to <- &$state_dbe_wal_group_commit,   $guard <- (dml_batch_ok == true)) { $current_state <- &$state_dbe_wal_group_commit; }
    $transition: ($from <- &$state_dbe_jit_simd_executing, $to <- &$state_dbe_wal_group_commit,   $guard <- (tx_write_commit == true)) { $current_state <- &$state_dbe_wal_group_commit; }
    $transition: ($from <- &$state_dbe_uow_kahn_flushing,  $to <- &$state_dbe_fault_rolled_back,  $guard <- (integrity_or_stale_err == true)) { $current_state <- &$state_dbe_fault_rolled_back; }
    $transition: ($from <- &$state_dbe_wal_group_commit,   $to <- &$state_dbe_wire_pipelining,    $guard <- (ready_for_next_batch == true)) { $current_state <- &$state_dbe_wire_pipelining; }
}

$export: {
    IndexTopologyKind, WalSyncPolicy, DbEngineConfig,
    SimdBPlusPageIndex, AdaptiveRadixTree, S3FifoBufferPool, LsmRibbonStore,
    ZeroCopyWireFramer, JitVectorizedExecutor, BitsetUnitOfWork, EpochMvccStore, CsrGraphEngine,
    VmemDbOptimizer,
    $state_dbe_phase0_bpool_locked, $state_dbe_wire_pipelining, $state_dbe_uow_kahn_flushing,
    $state_dbe_jit_simd_executing, $state_dbe_wal_group_commit, $state_dbe_fault_rolled_back,
    DatabaseEngineStateMachine
};
```

---

# 6. END-TO-END WORKED EXAMPLE

```vetra
at $env:$path::$default <- "std.sqlalchemy" get { "SaEngine", "sa_create_engine" }

$fn:"run_high_speed_db_engine_demo"() -> Result[u64, DbError] {
    $var: S3FifoBufferPool pool <- VmemDbOptimizer::alloc_hugepage_s3fifo(268435456u64)?;
    $var: AdaptiveRadixTree art <- AdaptiveRadixTree::new();
    $var: LsmRibbonStore lsm <- LsmRibbonStore::open("./wal_data", 7.2)?;
    VmemDbOptimizer::pin_art_ribbon_tier0(&mut art, &mut lsm)?;
    $var: BitsetUnitOfWork uow <- BitsetUnitOfWork { entity_count: 16u32 };
    uow.mark_dirty_bit(0u32, 3u8);
    $var: u32 dirty_fields <- uow.count_dirty_tzcnt(0u32);
    $ret Ok(dirty_fields as u64);
}
```


---

# 7. HYPER-ASYNC STORAGE ENGINE, MINIMAL INTERNAL/BACKEND SYNC GATES, RING-0 `__pipeline__` & CATASTROPHIC FALLBACK

The Vetra Database Engine uses a **Hyper-Async with Minimal Internal/Backend Synchronous Gates** architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously (so transactional durability, page latches, and recovery invariants never break), while **everything else**—queries, index scans, MVCC snapshots, lookahead staging, compaction, and WAL ring streaming—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)** for super hyperspeed, memory safety, and stability.

## 1. Non-Blocking Asynchronous Storage & Transactions
- **Async WAL & MVCC (with Strict-Mode Sync Gate)**: Write-Ahead Logging (WAL) appends and multi-version concurrency control (MVCC) snapshots execute asynchronously using kernel-bypass DirectStorage, `io_uring`, and GDS (GPU Direct Storage) without user-thread blocking; only the final `Strict`-durability `fsync` barrier and page-latch commit execute as minimal backend synchronous gates.
- **Immediate `$handle[T]` Transaction Futures**: Invoking queries or mutations via `$async` returns `$handle[T]` transaction handles immediately while indexing and B+Tree/ART traversal proceed across background worker pools driven by `$intr` completion interrupts.

## 2. Ring-0 `__pipeline__` Query Waitlist Coordination
- Under exponential read/write surges, queries waiting on row locks, foreign key checks, or I/O channels are held in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` sits strictly in the Ring-0 supervisor domain, distinct from physical storage hardware queues and distinct from user-level `$pl` and `$ppl`.
- **PB-FCFE Scheduling**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as predecessor write locks release.

## 3. Asynchronous Multi-Step Lookahead Query Staging (`$spec_predict`)
- Anticipates query execution plans $K$ steps in advance:
  - **Index Leaf Pre-Arming**: Predictive pre-fetching of B+Tree/ART index blocks into free `$vmem.$tier0_cache` / `$tier1_sram`.
  - **Table Partition Pre-Staging**: Streams subsequent join partitions from NVMe into accelerator VRAM before the join phase executes.
  - **Zero-Loss Near-Miss Locality Retention**: If a query filter branches to an adjacent range, pre-fetched B+Tree sibling leaves are retained and reused with zero cache eviction waste.

## 4. Self-Sustaining Async Storage Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter senses NVMe queue depths, queue latencies, and storage controller backpressure.
- Throttles bulk batch commits dynamically via non-blocking token buckets, preventing I/O controller saturation.

## 5. Storage Priority Giveaway to Host OS Daemons
- The database engine guarantees non-starvation of host OS filesystem flush daemons, paging mechanisms, and system logging services:
- When OS disk queue pressure spikes, Vetra automatically yields I/O channels and pauses non-essential background compaction.

## 6. Catastrophic Storage Controller Failure & Synchronous Recovery Fallback
- If an unrecoverable NVMe controller reset, storage bus timeout, or filesystem metadata corruption occurs:
  1. The Database Engine intercepts the failure and suspends asynchronous write queues.
  2. Degrades to a **deterministic synchronous recovery mode**: serializes in-flight transactions into an in-memory synchronous WAL ring.
  3. Replays transactions cleanly in lock-step, verifies page checksums, and safely resumes normal operation without database corruption.

## 7. Formal Asynchronous Database State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Database State Machine Phase (E4001 compliance)
$struct: $state_adb_idle {
    $field: timestamp: u64
}

$struct: $state_adb_waitlisted {
    $field: txn_id: u64,
    $field: priority_tier: u8,
    $field: waitlist_depth: u32
}

$struct: $state_adb_lookahead_prestaged {
    $field: txn_id: u64,
    $field: prestaged_pages_count: u32
}

$struct: $state_adb_rate_throttled {
    $field: nvme_queue_depth: u32,
    $field: throttle_tokens: u32
}

$struct: $state_adb_async_committing {
    $field: txn_id: u64,
    $field: lsn: u64
}

$struct: $state_adb_near_miss_reused {
    $field: txn_id: u64,
    $field: reused_index_leaves: u32
}

$struct: $state_adb_catastrophic_storage_fault {
    $field: error_code: u32,
    $field: controller_status_reg: u64
}

$struct: $state_adb_sync_wal_fallback {
    $field: replayed_transactions: u32,
    $field: lock_step_active: bool
}

$stmac: AsyncDatabaseStorageFSM {
    $states: [
        $state_adb_idle,
        $state_adb_waitlisted,
        $state_adb_lookahead_prestaged,
        $state_adb_rate_throttled,
        $state_adb_async_committing,
        $state_adb_near_miss_reused,
        $state_adb_catastrophic_storage_fault,
        $state_adb_sync_wal_fallback
    ]

    $transition: ($state_adb_idle -> $state_adb_waitlisted) on "transaction_surge"
    $transition: ($state_adb_waitlisted -> $state_adb_lookahead_prestaged) on "lookahead_prestage"
    $transition: ($state_adb_lookahead_prestaged -> $state_adb_rate_throttled) on "disk_bus_saturated"
    $transition: ($state_adb_lookahead_prestaged -> $state_adb_async_committing) on "tokens_available"
    $transition: ($state_adb_rate_throttled -> $state_adb_async_committing) on "bus_cleared"
    $transition: ($state_adb_async_committing -> $state_adb_near_miss_reused) on "query_range_adjacent"
    $transition: ($state_adb_near_miss_reused -> $state_adb_async_committing) on "adjacent_leaf_reused"
    $transition: ($state_adb_async_committing -> $state_adb_catastrophic_storage_fault) on "controller_panic"
    $transition: ($state_adb_catastrophic_storage_fault -> $state_adb_sync_wal_fallback) on "engage_sync_wal_recovery"
    $transition: ($state_adb_sync_wal_fallback -> $state_adb_idle) on "wal_recovery_complete"
}
```

## 8. Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Operations & Rationale |
| :--- | :--- | :--- |
| **Strict-Durability WAL `fsync` Barrier** | **Minimal Backend Sync Gate** | Flushes `O_DIRECT` WAL tail (`__dbe_wal__`) and advances durable LSN only when `durability == Strict` so committed transactions are never lost on power loss. |
| **Page-Latch & B+Tree Split Atomic Commit** | **Minimal Internal Sync Gate** | Acquires/releases short-lived page latches and updates B+Tree/ART node pointers atomically to prevent torn structural splits. |
| **Ring-0 `__pipeline__` Slot Commit & Torn-Page Fence** | **Minimal Internal Sync Gate** | Commits PB-FCFE waitlist slot (`cmpxchg16b`/`ldaxp`), quarantines CRC32C-corrupted pages, and drives lock-step recovery on controller panic. |
| **Query Execution, Joins & Index Scans** | **Hyper-Async (`$async`, `$handle[T]`)** | Vectorized SQL operators, hash joins, and range scans execute non-blockingly across worker pools without stalling caller threads. |
| **NVMe/GDS CQE & Epoch GC** | **Interrupt-Driven (`$intr`, `$intr_cycle`)** | `io_uring`/DirectStorage completions fire `$intr` bottom-half callbacks; `$intr_cycle` drives MVCC version GC, `$spec_predict` lookahead, and `$rate_limiter` token replenishment. |

```vetra
# Hyper-Async DB Pipeline with Minimal Strict-WAL Synchronous Gate
$intr:"on_nvme_cqe"(uint64 lsn, uint32 status) -> $void {
    if (status != 0) {
        __dbe_wal__.quarantine_lsn(lsn);
        $ret;
    }
    __dbe_wal__.mark_durable(lsn);
}

$intr_cycle:"mvcc_epoch_gc"(uint64 tick_ns) -> $void {
    __dbe_mvcc__.reclaim_expired_epochs(tick_ns);
}

$async $fn:"commit_order_async"(DbHandle db, uint64 order_id, int64 cents) -> Result[$handle[uint64], DbError] {
    Transaction tx = db.begin(isolation <- "serializable")?;
    $await tx.exec_async("INSERT INTO orders(id, cents) VALUES (?, ?)", [order_id, cents])?;
    # Minimal Backend Sync Gate: only Strict WAL fsync barrier blocks the commit tail
    $handle[uint64] lsn_handle <- tx.commit_async(durability <- "Strict")?;
    $ret Ok(lsn_handle);
}
```

**Failure & Stability Invariants**:
1. No user query or background compaction may hold a synchronous page latch across an I/O wait; latches are strictly bounded to in-memory pointer swaps.
2. Any NVMe controller fault (`$state_adb_catastrophic_storage_fault`) immediately freezes async write submission via the Ring-0 sync gate and replays in-flight WAL entries in lock-step before resuming `$intr` dispatch.


---

# 8. REFERENCE SUPPLEMENT: API CONTRACTS, ISOLATION LEVELS, FAILURE MODES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 1. Cross-Language Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra `DbEngine` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Embedded SQL engine | SQLite C API | SOCI / sqlite3pp | `sqlite3` | `rusqlite` | JDBC + H2 | native vectorized SQL (`__dbe_jit__`) |
| Prepared statements | `sqlite3_prepare_v2` | same | `cursor.execute(?, ...)` | `prepare` | `PreparedStatement` | prepared plan cache (`__dbe_jit_plan_cache__`) |
| Transactions | `BEGIN/COMMIT` | same | `conn.commit()` | `Transaction` (RAII) | `Connection.setAutoCommit` | MVCC snapshot transactions with RAII `$drop` rollback |
| Isolation levels | SQL std | SQL std | driver-defined | driver-defined | `TRANSACTION_*` constants | `read_committed`, `snapshot`, `serializable` (SSI) |
| Connection pooling | external | external | `sqlalchemy.pool` | `r2d2`/`deadpool` | HikariCP | built-in `$worker_pool` |
| ORM unit-of-work | none | ODB | SQLAlchemy `Session` | Diesel/SeaORM | JPA `EntityManager` | `__dbe_uow__` dirty-bitset flush |
| WAL / durability | `PRAGMA journal_mode` | same | via sqlite3 | via driver | via driver | group-commit WAL (`__dbe_wal__`, `O_DIRECT`) |
| Parameter binding (anti-injection) | `?` placeholders | same | `?` / `%s` | typed binds | `?` | typed binds only; string-concatenated SQL is rejected at compile time when the text is not a `$const` |

## 2. Contracts

| Operation | Time | Space | Thread-safety | Ownership |
| :--- | :-: | :-: | :--- | :--- |
| Point lookup (B+Tree/ART) | `O(log n)` / `O(k)` | `O(1)` | lock-free readers (epoch-based) | returned row view borrows the snapshot; released at snapshot end |
| Range scan | `O(log n + m)` | `O(1)` streaming | lock-free readers | cursor owns a snapshot pin |
| Insert | amortized `O(log n)` | `O(1)` + WAL record | single-writer per page latch, many writers per table | engine owns stored bytes; caller keeps its input |
| Commit | `O(1)` amortized (group commit) | `O(w)` write-set | serialized at WAL tail only | WAL ring owned by engine |
| Hash join | `O(n + m)` | `O(min(n, m))` build side | build single-threaded per partition, probe parallel | build table freed at operator close |

## 3. Failure Modes & Edge Cases

1. **Serialization failure (SSI)**: the later committer aborts with a retryable error; callers MUST wrap the transaction in a retry loop with bounded attempts.
2. **Torn page write**: detected by page CRC32C on read; the page is rebuilt from the WAL; if the WAL is also damaged the table is marked `quarantined` and reads fail closed.
3. **Disk full during commit**: commit fails before the WAL fsync completes; no partial transaction is ever visible.
4. **Long-running snapshot**: pins the epoch and blocks version GC; the engine MUST expose a configurable maximum snapshot age and abort offenders.
5. **NULL semantics**: three-valued logic as in SQL; `NULL = NULL` is unknown, `IS NULL` is the only test.
6. **Integer overflow in aggregates**: `SUM` over `int64` widens to `int128`; overflow beyond that is an error, never wraparound.
7. **Cancellation**: dropping a query handle cancels the pipeline at the next 1024-row vector boundary.
> **Convention (`ERR-RANGE`)**: Engine diagnostics occupy `E9200`–`E9899` (`E9200`–`E9299` compiler/driver/test toolchain, `E9300`–`E9399` bootstrap targets, `E9500`–`E9599` accelerator gates, `E9600`–`E9699` ML/DL runtime, `E9700`–`E9799` network/process/security) as defined in §8 of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md); engine diagnostics are numeric struct/table codes, and any engine `$enum` MUST carry `@error_band(...)`.

## 4. Pure-Vetra Example: Retrying Serializable Transaction

```vetra
$fn:"transfer_funds"(DbHandle db, uint64 from_id, uint64 to_id, int64 amount) -> Result[bool, DbError] {
    $var: uint32 attempt <- 0;
    while (attempt < 5) {
        Transaction tx = db.begin(isolation <- "serializable")?;
        Result[bool, DbError] step = tx.exec("UPDATE acct SET bal = bal - ? WHERE id = ?", [amount, from_id]);
        if (step.is_ok()) {
            tx.exec("UPDATE acct SET bal = bal + ? WHERE id = ?", [amount, to_id])?;
            Result[bool, DbError] done = tx.commit();
            if (done.is_ok()) { $ret Ok(true); }
        }
        attempt <- attempt + 1;   # tx dropped here => automatic rollback via $drop
    }
    $ret Err(DbError::SERIALIZATION_RETRY_EXHAUSTED);
}
```

## 5. Performance, Platform & Test Guidance

- **Platform**: Linux uses `io_uring` + `O_DIRECT`; macOS uses `F_NOCACHE` + `F_FULLFSYNC`; Windows uses `FILE_FLAG_NO_BUFFERING` + `FlushFileBuffers`. Durability semantics MUST be equivalent on all three.
- **Benchmarks** (`$bench`): point-lookup latency p50/p99/p99.9, group-commit throughput versus batch window, TPC-C-style mixed workloads, scan bandwidth versus NVMe peak.
- **Tests**: crash-consistency tests that kill the process at every WAL write boundary (`$test_concurrent` for interleavings), property tests that compare against an in-memory model, fuzzing SQL text with `$fuzz`.

## 6. Cross-Links
[`network-engine.md`](network-engine.md) · [`memory-safety.md`](memory-safety.md) · [`execution-engine.md`](execution-engine.md) · [`testing-and-benchmarking.md`](testing-and-benchmarking.md) · [`../std/db`](../std/db)
