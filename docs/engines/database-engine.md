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

## 1.1 Phase-0 Top-Level Engine Startup Controls (`__dbe_*__`, Pre-AST & Pre-Step 0)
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

## 7.1 Non-Blocking Asynchronous Storage & Transactions
- **Async WAL & MVCC (with Strict-Mode Sync Gate)**: Write-Ahead Logging (WAL) appends and multi-version concurrency control (MVCC) snapshots execute asynchronously using kernel-bypass DirectStorage, `io_uring`, and GDS (GPU Direct Storage) without user-thread blocking; only the final `Strict`-durability `fsync` barrier and page-latch commit execute as minimal backend synchronous gates.
- **Immediate `$handle[T]` Transaction Futures**: Invoking queries or mutations via `$async` returns `$handle[T]` transaction handles immediately while indexing and B+Tree/ART traversal proceed across background worker pools driven by `$intr` completion interrupts.

## 7.2 Ring-0 `__pipeline__` Query Waitlist Coordination
- Under exponential read/write surges, queries waiting on row locks, foreign key checks, or I/O channels are held in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` sits strictly in the Ring-0 supervisor domain, distinct from physical storage hardware queues and distinct from user-level `$pl` and `$ppl`.
- **PB-FCFE Scheduling**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as predecessor write locks release.

## 7.3 Asynchronous Multi-Step Lookahead Query Staging (`$spec_predict`)
- Anticipates query execution plans $K$ steps in advance:
  - **Index Leaf Pre-Arming**: Predictive pre-fetching of B+Tree/ART index blocks into free `$vmem.$tier0_cache` (on-die SRAM; the GPU-side SRAM alias `$tier1_sram` resolves to `$tier0_cache`/`$tier1_vram` per the alias table).
  - **Table Partition Pre-Staging**: Streams subsequent join partitions from NVMe into accelerator VRAM before the join phase executes.
  - **Zero-Loss Near-Miss Locality Retention**: If a query filter branches to an adjacent range, pre-fetched B+Tree sibling leaves are retained and reused with zero cache eviction waste.

## 7.4 Self-Sustaining Async Storage Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter senses NVMe queue depths, queue latencies, and storage controller backpressure.
- Throttles bulk batch commits dynamically via non-blocking token buckets, preventing I/O controller saturation.

## 7.5 Storage Priority Giveaway to Host OS Daemons
- The database engine guarantees non-starvation of host OS filesystem flush daemons, paging mechanisms, and system logging services:
- When OS disk queue pressure spikes, Vetra automatically yields I/O channels and pauses non-essential background compaction.

## 7.6 Catastrophic Storage Controller Failure & Synchronous Recovery Fallback
- If an unrecoverable NVMe controller reset, storage bus timeout, or filesystem metadata corruption occurs:
  1. The Database Engine intercepts the failure and suspends asynchronous write queues.
  2. Degrades to a **deterministic synchronous recovery mode**: serializes in-flight transactions into an in-memory synchronous WAL ring.
  3. Replays transactions cleanly in lock-step, verifies page checksums, and safely resumes normal operation without database corruption.

## 7.7 Formal Asynchronous Database State Machine (`$stmac`)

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

## 7.8 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Operations & Rationale |
| :--- | :--- | :--- |
| **Strict-Durability WAL `fsync` Barrier** | **Minimal Backend Sync Gate** | Flushes `O_DIRECT` WAL tail (`__dbe_wal__`) and advances durable LSN only when `durability == Strict` so committed transactions are never lost on power loss. |
| **Page-Latch & B+Tree Split Atomic Commit** | **Minimal Internal Sync Gate** | Acquires/releases short-lived page latches and updates B+Tree/ART node pointers atomically to prevent torn structural splits. |
| **Ring-0 `__pipeline__` Slot Commit & Torn-Page Fence** | **Minimal Internal Sync Gate** | Commits PB-FCFE waitlist slot (`cmpxchg16b`/`ldaxp`), quarantines CRC32C-corrupted pages, and drives lock-step recovery on controller panic. |
| **Query Execution, Joins & Index Scans** | **Hyper-Async (`$async`, `$handle[T]`)** | Vectorized SQL operators, hash joins, and range scans execute non-blockingly across worker pools without stalling caller threads. |
| **NVMe/GDS CQE & Epoch GC** | **Interrupt-Driven (`$intr`, `$intr_cycle`)** | `io_uring`/DirectStorage completions fire `$intr` bottom-half callbacks; `$intr_cycle` drives MVCC version GC, `$spec_predict` lookahead, and `$rate_limiter` token replenishment. |

```vetra
# Hyper-Async DB Pipeline with Minimal Strict-WAL Synchronous Gate
# User-level handlers reach the engine only through typed handles (never the Phase-0 dunders).
$intr:"on_nvme_cqe"(uint64 lsn, uint32 status) -> $void {
    $var: DbHandle db <- DbHandle::current().unwrap();
    if (status != 0) {
        db.wal().quarantine_lsn(lsn);
        $ret;
    }
    db.wal().mark_durable(lsn);
}

$intr_cycle:"mvcc_epoch_gc"(uint64 tick_ns) -> $void {
    DbHandle::current().unwrap().epoch_gc().reclaim_expired_epochs(tick_ns);
}

$async $fn:"commit_order_async"(DbHandle db, uint64 order_id, int64 cents) -> Result[$handle[Result[u64, DbEngineError]], DbEngineError] {
    $var: Transaction tx <- db.begin(IsolationLevel::Serializable, false)?;
    await tx.exec_async("INSERT INTO orders(id, cents) VALUES (?, ?)", [order_id, cents]);
    # Minimal Backend Sync Gate: only the Strict WAL fsync barrier blocks the commit tail
    $var: $handle[Result[u64, DbEngineError]] lsn_handle <- tx.commit_async(DurabilityLevel::Strict);
    $ret Ok(lsn_handle);
}
```

**Failure & Stability Invariants**:
1. No user query or background compaction may hold a synchronous page latch across an I/O wait; latches are strictly bounded to in-memory pointer swaps.
2. Any NVMe controller fault (`$state_adb_catastrophic_storage_fault`) immediately freezes async write submission via the Ring-0 sync gate and replays in-flight WAL entries in lock-step before resuming `$intr` dispatch.


---

# 8. ON-DISK FORMATS, WAL & CRASH RECOVERY

## 8.1 Page Layout (Slotted Page, `PageHeader` 32 B)

Default page size is `16 KiB` (`page_size_bytes` in `DbEngineConfig`; allowed `4/8/16/32/64 KiB`, power of two, fixed per database at creation). All integers are little-endian.

| Offset | Size | Field | Meaning |
| :--- | :--- | :--- | :--- |
| 0 | 4 | `magic` | `0x56444250` (`VDBP`) |
| 4 | 2 | `format_version` | page format revision (starts at `1`) |
| 6 | 1 | `page_type` | `0` free, `1` heap, `2` B+Tree leaf, `3` B+Tree inner, `4` ART spill, `5` overflow, `6` FSM, `7` meta/root, `8` SSTable block |
| 7 | 1 | `flags` | bit0 = full-page-image-pending, bit1 = compressed (LZ4), bit2 = encrypted |
| 8 | 8 | `page_id` | logical page number (not a file offset); stored for misdirected-write detection |
| 16 | 8 | `page_lsn` | LSN of the last WAL record applied to the page (redo idempotence key) |
| 24 | 4 | `crc32c` | CRC32C over the page with this field zeroed (hardware `crc32`/`PMULL`) |
| 28 | 2 | `slot_count` | number of entries in the slot array |
| 30 | 2 | `free_end` | offset of the lowest byte used by records (records grow down from the page end, slots grow up from the header) |

- **Slot array** entries are `u16 offset` + `u16 length` (`4 B`); deleted slots are tombstoned (`offset = 0`) and reused after compaction. A record larger than `page_size / 4` is split: the first fragment stays in-page and the rest chain through `overflow` pages (`next_page_id u64` at the start of each overflow payload).
- **Free-space map (`FSM`)**: one byte per heap page (`free_bytes / 64`), organised as a 3-level max-tree so "find a page with `>= n` free bytes" is `O(log_{256} N)`.
- **Torn-page and misdirected-write detection**: a page read verifies `crc32c` and `page_id`. A failed check is repaired from the WAL (full-page image written the first time a page is dirtied after each checkpoint) before the read completes; if the WAL cannot repair it the page is quarantined (`ERR_DBE_PAGE_CORRUPT`) and the table fails closed. Because every first post-checkpoint modification logs a full-page image (`FPI`), no separate double-write buffer (InnoDB) is needed.
- **Encryption at rest**: when `flags.bit2` is set the page body is sealed with AES-256-XTS (page_id as tweak) under a key from `$tier1_secure_sram`; the header stays in clear so recovery can route records.

## 8.2 WAL Record Format and Group Commit

A WAL record is `40 B` header + payload + `4 B` trailing `crc32c`:

| Offset | Size | Field |
| :--- | :--- | :--- |
| 0 | 4 | `total_len` (header + payload + crc) |
| 4 | 1 | `rec_type` (`INSERT`, `UPDATE`, `DELETE`, `BTREE_SPLIT`, `FPI`, `COMMIT`, `ABORT`, `PREPARE`, `CHECKPOINT_BEGIN`, `CHECKPOINT_END`, `CLR` compensation) |
| 5 | 1 | `flags` (bit0 = continuation, bit1 = last-in-transaction) |
| 6 | 2 | reserved |
| 8 | 8 | `txid` |
| 16 | 8 | `lsn` (byte position in the logical WAL stream) |
| 24 | 8 | `prev_lsn` (previous record of the same transaction, for undo chains) |
| 32 | 8 | `page_id` (`0` for non-page records) |

- **Group commit (leader/follower)**: committers append to the in-memory WAL ring (`$tier2_dram`, wait-free `fetch_add` on the tail LSN). The first committer to find no flush in flight becomes the leader, waits up to `group_commit_window_us` (default `100`; `0` = flush immediately) or until `batch_bytes >= 256 KiB`, issues one `O_DIRECT` write plus `FUA`, and wakes every follower whose LSN `<=` the durable LSN. Commit latency is therefore `~ window + device_flush` (about `100 + 50 us` on NVMe with `FUA`), throughput is `batch / (window + flush)` and grows with concurrency.
- **Durability levels** (`durability` argument of `commit_async`): `Strict` (waits for the `FUA` flush: a `SYNC-GATE` of the strict-durability-fence class), `Relaxed` (acknowledges after the WAL write is queued; loss window `<= group_commit_window_us + flush`), `None` (memory only, for ephemeral `$tier4_zram` tables).
- **WAL segments**: fixed `64 MiB` segment files in `$tier5_storage`, pre-allocated (`fallocate`) and recycled; archived or recycled only after `min(checkpoint_redo_lsn, replication_slot_lsn, backup_start_lsn)` passes the segment end.

## 8.3 Checkpoints and Recovery

- **Fuzzy checkpoint**: `CHECKPOINT_BEGIN` records the redo start LSN `R` = minimum `rec_lsn` of any dirty page; dirty pages are written back asynchronously in `page_id` order under the NVMe `$rate_limiter`; `CHECKPOINT_END` stores `R`, the active-transaction table and the next `txid`. Interval default `5 min` or `1 GiB` of WAL, whichever first.
- **Recovery** (ARIES-style, three passes, all `ASYNC` except the final fence):
  1. **Analysis**: scan from the last `CHECKPOINT_END`, rebuild the dirty-page table and active-transaction table.
  2. **Redo**: from `R`, re-apply each record whose `page_id`'s `page_lsn < record.lsn` (idempotent). Redo is parallelised by hashing `page_id` onto redo workers (per-page order preserved).
  3. **Undo**: roll back transactions without `COMMIT`; each undo step writes a `CLR` so a crash during recovery never undoes work twice. With MVCC version chains, uncommitted versions are simply invisible, so undo mainly marks them dead for garbage collection.
- **Recovery time objective**: `RTO ~ dirty_bytes_since_R / redo_bandwidth`; with default checkpoint spacing and `~1 GB/s` redo the target is under `2 s` for `1 GiB` of WAL.
- **Point-in-time recovery**: base backup (`pg_basebackup`-class consistent copy bracketed by `BACKUP_BEGIN/END`) plus archived WAL; target = LSN, timestamp or named restore point.

# 9. TRANSACTIONS, MVCC & ISOLATION

## 9.1 Version Chain and Visibility

Every row version carries `begin_ts` (commit timestamp of the creator) and `end_ts` (commit timestamp of the deleter, `u64::MAX` while live) from the global hybrid logical clock `global_epoch << 32 | seq`. A reader with snapshot timestamp `S` sees the version iff `begin_ts <= S < end_ts` and the creator is committed. Versions are chained newest-to-oldest; point lookups hit the newest version first (`O(1)` extra hops in the common case). Uncommitted versions carry the writer's `txid` in `begin_ts` with the high bit set and are visible only to that writer.

| Isolation level | Snapshot taken | Anomalies prevented | Anomalies still possible | Cost |
| :--- | :--- | :--- | :--- | :--- |
| `read_committed` | per statement | dirty read | non-repeatable read, phantom, write skew | lowest |
| `snapshot` (alias `repeatable_read`) | at first statement | dirty read, non-repeatable read, phantom (for snapshot reads), lost update (first-committer-wins) | write skew | low |
| `serializable` (SSI) | at first statement + conflict tracking | all of the above incl. write skew | none (aborts instead) | `~5`-`15 %` throughput |

`read_uncommitted` is accepted and treated as `read_committed` (as PostgreSQL does); there is no dirty-read mode.

## 9.2 Serializable Snapshot Isolation

- Each transaction records `SIREAD` markers at tuple granularity, promoted to page and then relation granularity after `64` tuples per page / `16` pages per relation (bounded memory). A write that conflicts with a concurrent reader's marker creates an **rw-antidependency edge**.
- A transaction that has both an incoming and an outgoing rw edge and whose neighbour has committed first (a *dangerous structure*, Cahill et al.) is aborted at commit with `ERR_DBE_SERIALIZATION_FAILURE` (SQLSTATE `40001`). The victim is always the one that has not yet committed; read-only transactions on a `safe snapshot` never abort.
- Callers must retry; the helper `run_in_transaction_retry` of Section 12 retries up to `max_attempts` (default `5`) with full-jitter exponential backoff (`10 ms` base, `1 s` cap).

## 9.3 Locks, Deadlocks, Savepoints, Two-Phase Commit

- **Latches vs locks**: latches protect in-memory structures and are never held across I/O (invariant 1 of Section 7.8). Heavyweight locks (`ACCESS SHARE`, `ROW SHARE`, `ROW EXCLUSIVE`, `SHARE`, `SHARE ROW EXCLUSIVE`, `EXCLUSIVE`, `ACCESS EXCLUSIVE`; same compatibility matrix as PostgreSQL) are used for DDL and explicit `LOCK TABLE` only; row writes use the version chain plus a first-writer-wins check, never row locks in the lock table (`SELECT ... FOR UPDATE` uses transaction-id markers on the tuple).
- **Deadlock detection**: lock waiters are held in the Ring-0 `__pipeline__` waitlist (Section 7.2). A waits-for graph is built lazily after `deadlock_timeout` (default `1 s`) and checked with iterative Tarjan SCC in `O(V+E)`; the youngest transaction in the cycle is aborted (`ERR_DBE_DEADLOCK_DETECTED`, SQLSTATE `40P01`).
- **Savepoints**: nested subtransaction ids; `ROLLBACK TO` marks the subtransaction's versions dead without touching the parent; at most `2^16` open savepoints per transaction.
- **Two-phase commit** (`PREPARE TRANSACTION`/`COMMIT PREPARED`): the `PREPARE` record is made durable before voting yes; prepared transactions survive restart and hold their locks and SIREAD markers.

## 9.4 Version Garbage Collection

`reclaim_dead_versions(min_active_epoch)` removes every version with `end_ts < min_active_epoch` using epoch-based reclamation; it runs as an `$intr_cycle` background task paced by the `$rate_limiter`. A snapshot older than `max_snapshot_age` (default `15 min`) is aborted (`ERR_DBE_SNAPSHOT_TOO_OLD`) so one stalled reader cannot bloat the heap forever. Long-lived snapshots can opt in to being evicted to `$tier3_cxl` (version slabs only, never live rows).

# 10. QUERY PIPELINE: PARSER, OPTIMIZER, EXECUTOR

## 10.1 Stages

| Stage | Output | Notes |
| :--- | :--- | :--- |
| Parse | AST | PostgreSQL-compatible SQL grammar plus SQLite pragmas; rejects string-concatenated SQL unless the text is a `$const` (Section 14.1) |
| Bind & type-check | typed logical plan | resolves names against the catalog snapshot of the statement; implicit casts follow the SQL standard lattice, never silently narrowing |
| Rewrite | normalised plan | constant folding, predicate pushdown, projection pruning, subquery decorrelation, view inlining |
| Optimize | physical plan | cost-based (Section 10.2); plan cached under a hash of (normalised text, parameter types, catalog version) |
| Execute | row batches | vectorised, `1024`-row batches in `$tier0_cache`, morsel-driven parallelism |

## 10.2 Cost Model and Statistics

- **Cost parameters** (units of one sequential page read): `seq_page_cost = 1.0`, `random_page_cost = 1.1` on NVMe (`4.0` for rotating media), `cpu_tuple_cost = 0.01`, `cpu_index_tuple_cost = 0.005`, `cpu_operator_cost = 0.0025`, `vector_batch_discount = 0.35` applied to operators with a vectorised implementation.
- **Statistics**: per-column number of distinct values by HyperLogLog++ (`p = 14`, `16 KiB`, `~0.8 %` error), equi-depth histogram with `100` buckets, most-common-value list of `100`, null fraction, average width, correlation to physical order; multi-column functional-dependency and NDV statistics on request (`CREATE STATISTICS`). Refreshed incrementally by the `$p2` analyzer when more than `10 %` of a table changed.
- **Join ordering**: dynamic programming over connected subgraphs (`DPccp`) up to `12` relations, greedy operator ordering above, with a `join_collapse_limit` hint; physical join = hash join, sort-merge join, index nested-loop join (ART/B+Tree probe) or semi/anti variants, whichever the cost model prices lowest.
- **Plan stability**: `EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)` returns estimated vs actual rows per operator; a `q-error > 100` raises a `W_DBE_ESTIMATE_OFF` advisory.

## 10.3 Operators

| Operator | Algorithm | Spill behaviour |
| :--- | :--- | :--- |
| Hash join | radix-partitioned build with `k = ceil(log2(build_bytes / L2_bytes))` partition bits so each partition fits L2; probe in 1024-row batches; Ribbon filter pushed to the probe scan | Grace-style partition spill to `$tier4_zram` then `$tier5_storage` |
| Merge join | both inputs sorted (or index-ordered) | none beyond sort spill |
| Hash aggregation | two-phase: thread-local pre-aggregation (fixed-size cache-resident table) then partitioned merge | spill partitions like hash join |
| Sort | pdqsort for in-memory, LSD radix for fixed-width keys, external k-way merge with a loser tree for spills | runs written compressed |
| Window functions | partition by hash, order within partition, segment tree for sliding aggregates (`O(log n)` per frame) | per-partition spill |
| Top-N | bounded heap `O(n log N)` | none |
| Scan | sequential (readahead `64 pages`), index, bitmap (`u64`-word bitmaps ANDed/ORed), BRIN-like zone maps skip `>= 99 %` of blocks on clustered columns | n/a |

- **Morsel-driven parallelism**: the plan is a pipeline of operators; the scan hands out morsels of `~100,000` rows to workers (work-stealing between NUMA nodes only when the local queue is empty), so a query uses all cores without a fixed degree of parallelism.
- **Cancellation**: dropping the query handle cancels at the next 1024-row batch boundary; memory is returned to the arena immediately.

# 11. WIRE PROTOCOLS & TYPE MAPPING

## 11.1 Protocol Framing (`ZeroCopyWireFramer` parsers)

| Protocol | Framing | Notes |
| :--- | :--- | :--- |
| PostgreSQL v3.0 / v3.2 | 1-byte message tag + `int32` length (includes itself) + payload; startup message untagged | extended-query pipelining (`Parse/Bind/Execute/Sync`) batches statements into one iovec chain; `COPY BINARY` bulk path; SCRAM-SHA-256 auth |
| MySQL / MariaDB | `3 B` payload length + `1 B` sequence id; payloads `>= 16 MiB - 1` split across packets | `CLIENT_PROTOCOL_41`, binary result protocol for prepared statements, `caching_sha2_password` |
| Redis RESP3 | type byte (`+ - : $ * _ , # ! = % ~ >`) + CRLF-delimited data | `HELLO 3`, push messages (`>`), client-side caching invalidations, pipelining |
| MongoDB `OP_MSG` | `16 B` header (`messageLength`, `requestID`, `responseTo`, `opCode = 2013`), `flagBits`, section kind `0` (body) / `1` (document sequence), optional `CRC32C` | BSON documents decoded as zero-copy views |
| Cassandra CQL native v5 | segment framing with CRC24 header and CRC32 payload checks; stream ids multiplex requests | prepared statements by id, paging state, compression (LZ4) per segment |
| Neo4j Bolt 4.4 / 5.x | handshake `0x6060B017` + 4 proposed versions; PackStream chunks (`u16` size, `0x0000` terminator) | `RUN`/`PULL` with `qid`, explicit transactions |
| SQLite (embedded) | no wire; in-process pager API | file format compatible read/write mode (Section 15) |

All decoders are `ASYNC` (one `$micro_routine` continuation per connection) and never copy field payloads: rows are exposed as slices of the receive slab until the next `fetch`.

## 11.2 SQL Type Mapping

| SQL type | Vetra type | Binary wire form | Notes |
| :--- | :--- | :--- | :--- |
| `SMALLINT` / `INTEGER` / `BIGINT` | `int16` / `int32` / `int64` | big-endian (PG) / little-endian (MySQL) | `NULL` -> `Option[T]` |
| `NUMERIC(p,s)` / `DECIMAL` | decimal from [`std-numerics-library.md`](../std/math/std-numerics-library.md) | PG base-10000 digits; MySQL packed BCD | exact; never through `float64` |
| `REAL` / `DOUBLE PRECISION` | `float32` / `float64` | IEEE 754 | NaN ordering as PostgreSQL (NaN > every number) |
| `BOOLEAN` | `bool` | 1 byte | |
| `CHAR`/`VARCHAR`/`TEXT` | `str` | UTF-8 | invalid UTF-8 -> `ERR_DBE_ENCODING_INVALID` |
| `BYTEA`/`BLOB` | `$buf[u8]` | raw | zero-copy view |
| `DATE` / `TIMESTAMP` / `TIMESTAMPTZ` | civil date / `Instant` / `DateTimeUtc` from [`std-time-library.md`](../std/core/std-time-library.md) | PG microseconds since 2000-01-01 | `TIMESTAMPTZ` stored as UTC |
| `UUID` | `$buf[u8]` of 16 bytes | raw | |
| `JSON`/`JSONB` | parsed tree view | text / binary | `JSONB` keys deduplicated and sorted |
| `ARRAY` | `$list[T]` | PG array header + elements | |
| `VECTOR(n)` (similarity search) | `$arr[float32, n]` | contiguous | HNSW/IVF index kinds are planned, not provided in this revision (Section 15) |

# 12. ENGINE API REFERENCE (`$std::dbengine`)

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md); the database engine surface is `$std::dbengine`. User code never names a `__dbe_*__` dunder (E0801-E0808); the runtime handles below are the only way in.

## 12.1 Handles and Execution Classes

```vetra
$enum: DurabilityLevel : u8 { Strict, Relaxed, None }
$enum: IsolationLevel  : u8 { ReadCommitted, Snapshot, Serializable }

$cls: "DbHandle" {
    $static $mtd:"open"(str path, DbEngineConfig cfg) -> $handle[Result[DbHandle, DbEngineError]];       # ASYNC (recovery runs inside)
    $mtd:"begin"(&mut self, IsolationLevel iso <- IsolationLevel::Snapshot, bool read_only <- false) -> Result[Transaction, DbEngineError];  # local, O(1) snapshot acquire
    $static $mtd:"current"() -> Option[DbHandle];         # process-default engine used by $intr / $intr_cycle handlers
    $mtd:"wal"(&self) -> WalRing;                         # engine runtime handles (replace direct __dbe_* access)
    $mtd:"epoch_gc"(&self) -> EpochGc;
    $mtd:"checkpoint"(&mut self) -> $handle[Result[u64, DbEngineError]];   # ASYNC; returns redo LSN
    $mtd:"close"(&mut self) -> $handle[Result[$void, DbEngineError]];      # ASYNC; drains WAL, final checkpoint
}

$cls: "Transaction" {
    $mtd:"exec"(&mut self, str sql, &$list[Any] params <- []) -> Result[u64, DbEngineError];                  # ASYNC: awaits completion, parking only the calling routine (never the OS thread); use exec_async to overlap
    $mtd:"exec_async"(&mut self, str sql, &$list[Any] params <- []) -> $handle[Result[u64, DbEngineError]];   # ASYNC
    $mtd:"query"(&mut self, str sql, &$list[Any] params <- []) -> $handle[Result[Cursor, DbEngineError]];     # ASYNC
    $mtd:"savepoint"(&mut self, str name) -> Result[$void, DbEngineError];
    $mtd:"rollback_to"(&mut self, str name) -> Result[$void, DbEngineError];
    $mtd:"commit_async"(&mut self, DurabilityLevel durability <- DurabilityLevel::Strict) -> $handle[Result[u64, DbEngineError]];   # ASYNC; Strict ends in the durability-fence SYNC-GATE
    $mtd:"rollback"(&mut self) -> Result[$void, DbEngineError];
}

$cls: "Cursor" {
    $mtd:"next_batch"(&mut self, u32 max_rows <- 1024u32) -> $handle[Result[Option[RowBatch], DbEngineError]];  # ASYNC, zero-copy RowBatch view
    $mtd:"close"(&mut self) -> void;
}

$cls: "WalRing"  { $mtd:"quarantine_lsn"(&self, u64 lsn) -> void; $mtd:"mark_durable"(&self, u64 lsn) -> void; $mtd:"durable_lsn"(&self) -> u64; }
$cls: "EpochGc"  { $mtd:"reclaim_expired_epochs"(&self, u64 tick_ns) -> u64; $mtd:"min_active_epoch"(&self) -> u64; }

$fn:"run_in_transaction_retry"[T](DbHandle db, IsolationLevel iso, u32 max_attempts, $fn(&mut Transaction) -> Result[T, DbEngineError] body) -> $handle[Result[T, DbEngineError]];   # ASYNC
```

| API | Execution class | Complexity | Ownership / thread-safety |
| :--- | :---: | :--- | :--- |
| `DbHandle::open` | `ASYNC` | `O(WAL since checkpoint)` | handle is `Send + Sync`; owns files, buffer pool, WAL ring |
| `begin` | local | `O(1)` wait-free snapshot | `Transaction` is `Send` but not `Sync`; one active statement at a time |
| `exec_async` / `query` | `ASYNC` | plan cost dependent | statement text borrowed only for the call; plan cache owns the plan |
| `commit_async(Strict)` | `ASYNC` + durability-fence `SYNC-GATE` | `O(1)` amortized (group commit) | returns the commit LSN |
| `Cursor::next_batch` | `ASYNC` | `O(batch)` | `RowBatch` borrows the receive/page slab until the next call |
| `checkpoint` | `ASYNC` | `O(dirty pages)` | concurrent with writers (fuzzy) |
| `close` | `ASYNC` | drain + checkpoint | drop without `close` is crash-equivalent (recovery on next open) |

Dropping a `Transaction` without `commit_async` rolls it back via `$drop` (never auto-commits). Dropping a `Cursor` releases its snapshot pin.

# 13. LSM / KEY-VALUE ENGINE DETAILS (`LsmRibbonStore`)

| Aspect | Specification | Upstream parity (RocksDB / LevelDB / Cassandra) |
| :--- | :--- | :--- |
| Memtable | wait-free skip list (`~64 MiB` default), switched to immutable when full; flushed by a background `$micro_routine` | RocksDB `write_buffer_size`, concurrent memtable |
| SSTable | `64 MiB` target, `4 KiB` data blocks LZ4/Zstd compressed, index block + Ribbon filter block + footer with `crc32c` | RocksDB BlockBasedTable |
| Filters | Ribbon filter, `7.2` bits/key at `~1 %` false positives (`~30 %` less memory than a 10-bit Bloom filter); prefix filters for scan-heavy keys | RocksDB `ribbon_filter` (`format_version >= 5`) |
| Compaction styles | `Leveled` (size ratio `10`, write amp `~10-30`), `Tiered/Universal` (lower write amp, higher space amp), `Fifo` (TTL data) | RocksDB leveled/universal/FIFO, Cassandra STCS/LCS/TWCS |
| Write stalls | slowdown at `20` L0 files, stop at `36`; pacing by `$rate_limiter` (compaction bytes/s) so foreground p99 stays flat | RocksDB `level0_slowdown/stop_writes_trigger` |
| Column families | independent memtable/SST sets sharing one WAL | RocksDB column families |
| Snapshots / iterators | sequence-number snapshots pinned through `EpochMvccStore`; `seek`/`prev` iterators with bounds | RocksDB snapshots |
| Atomic batches | `WriteBatch` committed as one WAL record | RocksDB `WriteBatch` |
| Manifest | append-only `MANIFEST` of version edits; recovered before WAL replay | RocksDB MANIFEST |
| Bulk load | external sorted-file ingestion bypassing the memtable (`ingest_external_file`) | RocksDB SST ingestion |
| Space amplification | leveled `~1.11`, universal `<= 2` | |

Execution classes: `put_amortized_o1`, `get_tiered`, `compact_background` are `ASYNC`; the WAL tail flush under `Strict` durability and the atomic `MANIFEST` pointer swap are the only `SYNC-GATE`s.

# 14. SECURITY, PARAMETER BINDING & ADMISSION

## 14.1 Anti-Injection Rule

SQL text passed to `exec`/`query` must be a `$const` literal, a compile-time concatenation of `$const` fragments, or the result of the typed builder (`SqlBuilder`); values travel only as bound parameters. A runtime string that is not `$const` is accepted only through `exec_dynamic(DynamicSql)` where `DynamicSql` can be built solely from validated identifiers (`quote_ident`, `^[A-Za-z_][A-Za-z0-9_]*$`, max 63 bytes) and literals (`quote_literal`). The compile-time diagnostic is `ERR_DBE_NON_CONST_SQL` (compile error for `$const` contexts, runtime error otherwise).

## 14.2 Access Control and Admission

| Control | Mechanism |
| :--- | :--- |
| Authentication | SCRAM-SHA-256 / `caching_sha2_password` / mTLS; credentials in `$tier1_secure_sram`, compared with `$const_time` |
| Authorisation | role-based `GRANT`/`REVOKE` on database, schema, table, column; row-level security policies compiled into the plan as filter predicates |
| Resource governor | per-role `max_connections`, `statement_timeout` (default `0` = off), `work_mem` budget, `$tc` priority class (`$p0` OLTP, `$p1` default, `$p2` analytics) |
| Encryption in transit | TLS 1.3 only through `$std::ssl` |
| Audit | statement and DDL audit records appended to a separate WAL stream |

# 15. COMPATIBILITY & UPSTREAM COVERAGE NOTES

| Upstream | Vetra position |
| :--- | :--- |
| SQLite (pager, B-tree, WAL, VDBE, FTS5, R*Tree, JSON1, window functions, `ATTACH`) | file-format-compatible read/write mode for `.sqlite` files (`$std::$file:binaryfmt`); VDBE bytecode replaced by `JitVectorizedExecutor`; FTS5 and R*Tree provided by `$std::db` extensions, not the core engine |
| PostgreSQL (heap + MVCC, WAL, TOAST, BRIN/GIN/GiST/SP-GiST/hash/bloom indexes, parallel query, logical replication, `pg_stat_*`) | wire v3 compatible; heap-with-version-chains, B+Tree/ART/hash/BRIN-like zone maps in core; GIN/GiST/SP-GiST as pluggable index providers; logical replication via WAL decoding (Section 16) |
| MySQL InnoDB (clustered index, redo/undo, change buffer, adaptive hash index) | clustered-index tables supported (`WITHOUT ROWID` layout); change buffer replaced by async `$p2` index maintenance; adaptive hash replaced by ART roots pinned in `$tier0_cache` |
| RocksDB / LevelDB / LMDB | `LsmRibbonStore` (Section 13); LMDB-style copy-on-write B+Tree available as `CowBPlusTree` read-mostly mode with a single writer |
| DuckDB (vectorised, morsel-driven, columnar) | same execution model (Section 10.3); columnar tables via `$std::dataframe` bridge |
| Redis / MongoDB / Cassandra / Neo4j | protocol framing and data-model adapters in `$std::nosql` over the same LSM/CSR primitives |
| Not provided | stored procedures in a foreign language runtime (PL/Python etc.: use `$fn` UDFs compiled with the engine), distributed consensus (Raft/Paxos is `$std::consensus`), approximate-nearest-neighbour indexes (HNSW/IVF-PQ, planned), full-text engines beyond FTS5 parity |

# 16. REPLICATION, BACKUP & OPERATIONS

- **Physical streaming replication**: standby replays the primary's WAL stream in LSN order; `synchronous_commit` levels `off`, `local`, `remote_write`, `remote_flush`, `remote_apply`; replication slots pin WAL (bounded by `max_slot_wal_keep`, default `10 GiB`).
- **Logical replication**: WAL decoding into row-change messages (`INSERT/UPDATE/DELETE` with old/new tuples keyed by replica identity), publications and subscriptions; DDL is not replicated automatically.
- **Backup**: online base backup under a snapshot (`BACKUP_BEGIN/END` records), incremental backups by page-LSN comparison, checksum verification on restore.
- **Online maintenance**: `VACUUM` (version GC plus FSM update), `REINDEX CONCURRENTLY` (build new index under `SHARE UPDATE EXCLUSIVE`, swap), `ALTER TABLE ... ADD COLUMN` with default is metadata-only.
- **Observability**: counters under `$std::metrics` (`dbe_buffer_hit_ratio`, `dbe_wal_flush_latency_us`, `dbe_checkpoint_duration_ms`, `dbe_mvcc_oldest_snapshot_age_s`, `dbe_lock_wait_ms`), per-query `EXPLAIN ANALYZE`.

## 16.1 Operation Execution Classes and Failure Mapping

| Operation | Execution class | Durability point (the only SYNC-GATE) | Failure -> `DbEngineError` |
| :--- | :--- | :--- | :--- |
| Primary commit with `synchronous_commit=local` | ASYNC (`$handle`, completes on WAL flush `$intr`) | WAL group-commit fsync fence | `ERR_DBE_DISK_FULL`, `ERR_DBE_WAL_CORRUPT` |
| Commit with `remote_flush` / `remote_apply` | ASYNC (waits on standby ack message, not a thread) | local fsync fence, then network ack | `ERR_DBE_STATEMENT_TIMEOUT`, `ERR_DBE_CANCELLED` |
| Standby WAL replay | ASYNC pipeline stage (`__pipeline__` slot per LSN batch) | none (replay is idempotent; resumes from `redo_lsn`) | `ERR_DBE_WAL_CORRUPT`, `ERR_DBE_RECOVERY_REQUIRED` |
| Base backup | ASYNC; copies pages under the snapshot at `BACKUP_BEGIN` while writers continue | manifest + `BACKUP_END` record fsync | `ERR_DBE_PAGE_CORRUPT` (page CRC32C mismatch is reported, never silently copied) |
| Incremental backup | ASYNC; page selection by `page_lsn > base_lsn` | manifest fsync | `ERR_DBE_SNAPSHOT_TOO_OLD` if the base's WAL was already recycled |
| `VACUUM` | ASYNC background; takes `SHARE UPDATE EXCLUSIVE`, never blocks readers or writers | none | `ERR_DBE_LOCK_NOT_AVAILABLE`, `ERR_DBE_BUFFER_POOL_EXHAUSTED` |
| `REINDEX CONCURRENTLY` | ASYNC, two table scans plus a catalog swap | catalog-swap commit (atomic) | `ERR_DBE_CONSTRAINT_VIOLATION` (unique violated by concurrent write during build) |

Backpressure rules: a replication slot that falls more than `max_slot_wal_keep` behind is invalidated (the standby must re-seed from a base backup), never allowed to fill the WAL volume; a standby with `remote_apply` clients and a lag above `statement_timeout` makes those commits fail with `ERR_DBE_STATEMENT_TIMEOUT` rather than hang.

```vetra
$import: $std::db::engine::{BackupManifest, BackupKind};

# Restore verification: every page checksum must match before the backup is declared usable.
$async $fn:"verify_backup"(BackupManifest m) -> $handle[Result[u64, DbEngineError]] {
    $var: u64 verified <- 0;
    $for (page in m.pages()) {
        $var: bool ok <- await page.verify_crc32c();      # ASYNC: reads through the tier-5 storage driver
        $if (!ok) { $ret Err(DbEngineError::ERR_DBE_PAGE_CORRUPT); }
        verified <- verified + 1;
    }
    $ret Ok(verified);
}

$test: "backup_with_flipped_bit_is_rejected" {
    $var: BackupManifest m <- BackupManifest::synthetic(pages: 8, kind: BackupKind::Base);
    m.flip_bit(page: 3, offset: 100);
    $var: Result[u64, DbEngineError] r <- verify_backup(m).await_blocking_in_test();
    $assert: r == Err(DbEngineError::ERR_DBE_PAGE_CORRUPT);
}
```

> **PENDING CONVENTION (R2-B2-16)**: `$std::db::engine::{BackupManifest, BackupKind}`, `page.verify_crc32c()` and the `synthetic` / `flip_bit` test helpers are illustrative names for the backup API; the semantics in the table (page CRC32C verification, `BACKUP_BEGIN/END`, `page_lsn` incrementals) are the normative content.

# 17. DB ENGINE ERROR REGISTRY (`DbEngineError`)

Engine-level APIs report failures through `DbEngineError` (band `E8560..E8579` in the DBX block, registered in §8.12 of the error registry); the driver-level `$std::db` types (`DbError`, `DbErrorKind`) wrap these at the DB-API boundary with SQLSTATE mapping.

> **Registry**: `DbEngineError` -> `E8560..E8579` has its row in §8.12 of the error registry (DBX block).

```vetra
@error_band("E8560..E8579")
$enum: DbEngineError : u16 {
    ERR_DBE_SERIALIZATION_FAILURE,        # E8560: SSI dangerous structure, SQLSTATE 40001, retryable
    ERR_DBE_DEADLOCK_DETECTED,            # E8561: SQLSTATE 40P01, retryable
    ERR_DBE_SERIALIZATION_RETRY_EXHAUSTED,# E8562
    ERR_DBE_SNAPSHOT_TOO_OLD,             # E8563
    ERR_DBE_PAGE_CORRUPT,                 # E8564: CRC32C/page_id mismatch not repairable from WAL
    ERR_DBE_WAL_CORRUPT,                  # E8565
    ERR_DBE_DISK_FULL,                    # E8566: commit fails before WAL flush completes
    ERR_DBE_NON_CONST_SQL,                # E8567
    ERR_DBE_ENCODING_INVALID,             # E8568
    ERR_DBE_CONSTRAINT_VIOLATION,         # E8569: UNIQUE/FK/NOT NULL/CHECK
    ERR_DBE_STATEMENT_TIMEOUT,            # E8570
    ERR_DBE_CANCELLED,                    # E8571
    ERR_DBE_TABLE_QUARANTINED,            # E8572
    ERR_DBE_LOCK_NOT_AVAILABLE,           # E8573
    ERR_DBE_BUFFER_POOL_EXHAUSTED,        # E8574: every frame pinned
    ERR_DBE_RECOVERY_REQUIRED             # E8575
}
```

| Variant | SQLSTATE | Retryable | Notes |
| :--- | :--- | :---: | :--- |
| `ERR_DBE_SERIALIZATION_FAILURE` | `40001` | yes | later committer aborts |
| `ERR_DBE_DEADLOCK_DETECTED` | `40P01` | yes | youngest transaction in the cycle |
| `ERR_DBE_DISK_FULL` | `53100` | after space is freed | never leaves a partial transaction visible |
| `ERR_DBE_CONSTRAINT_VIOLATION` | `23xxx` | no | maps to `DbErrorKind::IntegrityError` |
| `ERR_DBE_STATEMENT_TIMEOUT` | `57014` | caller decision | |

# 18. WORKED EXAMPLES

## 18.1 Retrying Serializable Transaction

```vetra
$fn:"transfer_funds"(DbHandle db, uint64 from_id, uint64 to_id, int64 amount) -> Result[bool, DbEngineError] {
    $var: uint32 attempt <- 0;
    while (attempt < 5) {
        $var: Transaction tx <- db.begin(IsolationLevel::Serializable, false)?;
        $var: Result[u64, DbEngineError] step <- tx.exec("UPDATE acct SET bal = bal - ? WHERE id = ?", [amount, from_id]);
        if (step.is_ok()) {
            tx.exec("UPDATE acct SET bal = bal + ? WHERE id = ?", [amount, to_id])?;
            $var: Result[u64, DbEngineError] done <- await tx.commit_async(DurabilityLevel::Strict);
            if (done.is_ok()) { $ret Ok(true); }
            if (done != Err(DbEngineError::ERR_DBE_SERIALIZATION_FAILURE)) { $ret Err(done.unwrap_err()); }
        }
        attempt <- attempt + 1;   # tx dropped here => automatic rollback via $drop
    }
    $ret Err(DbEngineError::ERR_DBE_SERIALIZATION_RETRY_EXHAUSTED);
}
```

## 18.2 LSM Write Path with Backpressure

```vetra
$async $fn:"ingest_batch"(&mut LsmRibbonStore lsm, &$list[($buf[u8], $buf[u8])] kvs) -> Result[u64, DbEngineError] {
    $var: u64 written <- 0u64;
    for (kv in kvs) {
        # put_amortized_o1 parks this routine (not the thread) while compaction debt exceeds the slowdown trigger
        lsm.put_amortized_o1(&kv.0, &kv.1)?;
        written <- written + 1u64;
    }
    $ret Ok(written);
}
```

## 18.3 Graph Neighbourhood on `CsrGraphEngine`

```vetra
$fn:"two_hop_reach"(&CsrGraphEngine g, u32 root) -> u64 {
    $var: $list[u32] visited <- $list::new();
    $var: u64 n <- g.bfs_direction_optimizing(root, 2u32, &mut visited);
    $ret n;
}
```

# 19. TESTS & BENCHMARKS

```vetra
$test: "dbe_ssi_write_skew_aborts" {
    # Two doctors on call; each tx reads both rows and removes itself: serial order would leave one on call
    $var: DbHandle db <- await DbHandle::open("./t_ssi", DbEngineConfig::default()).unwrap();
    $var: Transaction t1 <- db.begin(IsolationLevel::Serializable, false).unwrap();
    $var: Transaction t2 <- db.begin(IsolationLevel::Serializable, false).unwrap();
    t1.exec("UPDATE doc SET oncall = 0 WHERE id = 1 AND (SELECT count(*) FROM doc WHERE oncall = 1) > 1").unwrap();
    t2.exec("UPDATE doc SET oncall = 0 WHERE id = 2 AND (SELECT count(*) FROM doc WHERE oncall = 1) > 1").unwrap();
    assert(( await t1.commit_async(DurabilityLevel::Strict) ).is_ok());
    assert_eq(await t2.commit_async(DurabilityLevel::Strict), Err(DbEngineError::ERR_DBE_SERIALIZATION_FAILURE));
}

$test: "dbe_torn_page_repaired_from_wal" {
    # flip one byte in a flushed page, reopen: recovery must rebuild the page from its FPI
    assert(crash_and_corrupt_page("./t_torn", 3u64, 100u32).is_ok());
    $var: DbHandle db <- await DbHandle::open("./t_torn", DbEngineConfig::default()).unwrap();
    assert_eq(count_rows(&db, "t"), 1000u64);
}

$test: "dbe_recovery_idempotent_under_crash_in_redo" {
    for (cut in crash_points("./t_redo")) {         # kill at every WAL write boundary
        $var: DbHandle db <- await DbHandle::open(cut.path, DbEngineConfig::default()).unwrap();
        assert(invariants_hold(&db));
    }
}

$test: "dbe_group_commit_wakes_all_followers" {
    $var: DbHandle db <- await DbHandle::open("./t_gc", DbEngineConfig::default()).unwrap();
    $var: $list[$handle[Result[u64, DbEngineError]]] hs <- $list::new();
    for (i in 0..256) { hs.push(commit_one_row(&db, i as u64)); }
    for (h in hs) { assert(( await h ).is_ok()); }
    assert(db.wal().durable_lsn() >= last_commit_lsn(&db));
}

$bench: "dbe_point_lookup_btree_1e8"(iterations: 100, warmup: 10) { /? p50/p99/p99.9 latency on 10^8 keys ?/ }
$bench: "dbe_group_commit_throughput"(iterations: 20, warmup: 3)   { /? tx/s versus group_commit_window_us in {0,50,100,500} ?/ }
$bench: "dbe_tpcc_mixed"(iterations: 5, warmup: 1)                 { /? new-order tpmC at 100 warehouses ?/ }
$bench: "dbe_scan_bandwidth_vs_nvme_peak"(iterations: 20, warmup: 3) { /? GB/s, target >= 85 % of device peak ?/ }
```

- **Property tests**: random operation sequences against an in-memory model (`BTreeMap`-equivalent) for the B+Tree, ART and LSM; SQL results checked against a reference oracle with `$fuzz` on both the SQL text and the wire frames (PG v3, RESP3, `OP_MSG`).
- **Crash consistency**: kill the process at every WAL write boundary and every checkpoint step (`$test_concurrent` for interleavings); torn-write injection at 512 B granularity.

# 20. REFERENCE SUPPLEMENT: PARITY, CONTRACTS, FAILURE MODES & PLATFORM NOTES

## 20.1 Cross-Language Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra `DbEngine` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Embedded SQL engine | SQLite C API | SOCI / sqlite3pp | `sqlite3` | `rusqlite` | JDBC + H2 | native vectorized SQL (`__dbe_jit__`) |
| Prepared statements | `sqlite3_prepare_v2` | same | `cursor.execute(?, ...)` | `prepare` | `PreparedStatement` | prepared plan cache (`__dbe_jit_plan_cache__`) |
| Transactions | `BEGIN/COMMIT` | same | `conn.commit()` | `Transaction` (RAII) | `Connection.setAutoCommit` | MVCC snapshot transactions with RAII `$drop` rollback |
| Isolation levels | SQL std | SQL std | driver-defined | driver-defined | `TRANSACTION_*` constants | `read_committed`, `snapshot`, `serializable` (SSI) |
| Savepoints / 2PC | `SAVEPOINT` | same | `conn.execute("SAVEPOINT")` / `tpc_*` | `savepoint()` | `Connection.setSavepoint` / XA | Section 9.3 |
| Connection pooling | external | external | `sqlalchemy.pool` | `r2d2`/`deadpool` | HikariCP | built-in `$worker_pool` |
| ORM unit-of-work | none | ODB | SQLAlchemy `Session` | Diesel/SeaORM | JPA `EntityManager` | `__dbe_uow__` dirty-bitset flush |
| WAL / durability | `PRAGMA journal_mode` | same | via sqlite3 | via driver | via driver | group-commit WAL (`__dbe_wal__`, `O_DIRECT`) |
| Parameter binding (anti-injection) | `?` placeholders | same | `?` / `%s` | typed binds | `?` | typed binds only; non-`$const` SQL rejected (Section 14.1) |
| Backup | `sqlite3_backup` | same | `Connection.backup` | `rusqlite::backup` | vendor tools | online base backup + incremental (Section 16) |
| Query cancellation | `sqlite3_interrupt` | same | `Connection.interrupt` | `InterruptHandle` | `Statement.cancel` | dropping the query handle |
| Extension loading | `sqlite3_load_extension` | same | `enable_load_extension` | feature flags | JDBC drivers | pluggable index/UDF providers, signed only |

## 20.2 Contracts

| Operation | Time | Space | Thread-safety | Ownership |
| :--- | :-: | :-: | :--- | :--- |
| Point lookup (B+Tree/ART) | `O(log n)` / `O(k)` | `O(1)` | lock-free readers (epoch-based) | returned row view borrows the snapshot; released at snapshot end |
| Range scan | `O(log n + m)` | `O(1)` streaming | lock-free readers | cursor owns a snapshot pin |
| Insert | amortized `O(log n)` | `O(1)` + WAL record | single-writer per page latch, many writers per table | engine owns stored bytes; caller keeps its input |
| Commit | `O(1)` amortized (group commit) | `O(w)` write-set | serialized at WAL tail only | WAL ring owned by engine |
| Hash join | `O(n + m)` | `O(min(n, m))` build side | build single-threaded per partition, probe parallel | build table freed at operator close |
| Recovery | `O(WAL since redo LSN)` | `O(dirty page table)` | parallel redo by `page_id` hash | exclusive until `open` completes |

## 20.3 Failure Modes & Edge Cases

1. **Serialization failure (SSI)**: the later committer aborts with the retryable `ERR_DBE_SERIALIZATION_FAILURE`; callers MUST wrap the transaction in a retry loop with bounded attempts.
2. **Torn page write**: detected by page CRC32C on read; the page is rebuilt from the WAL full-page image; if the WAL is also damaged the table is marked `quarantined` and reads fail closed.
3. **Disk full during commit**: commit fails before the WAL fsync completes; no partial transaction is ever visible.
4. **Long-running snapshot**: pins the epoch and blocks version GC; the engine exposes a configurable maximum snapshot age and aborts offenders (`ERR_DBE_SNAPSHOT_TOO_OLD`).
5. **NULL semantics**: three-valued logic as in SQL; `NULL = NULL` is unknown, `IS NULL` is the only test.
6. **Integer overflow in aggregates**: `SUM` over `int64` widens to `int128`; overflow beyond that is an error, never wraparound.
7. **Cancellation**: dropping a query handle cancels the pipeline at the next 1024-row vector boundary.
8. **Clock rollback**: the hybrid logical clock never decreases; a wall clock that steps backwards only freezes the physical part until it catches up.
9. **Partial `fsync` failure**: an `fsync` error is treated as fatal for that file (the kernel may have dropped dirty pages): the engine stops accepting writes and recovers from the WAL instead of retrying the same `fsync` (the "fsyncgate" lesson).

> **Convention (`ERR-RANGE`)**: Database engine diagnostics occupy the DB overflow block `E8500`–`E8899` (other engines use the toolchain bands `E9200`–`E9899`) as defined in §8 of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md); this engine's own enum `DbEngineError` lives in the DBX block (`E8560..E8579`); every engine `$enum` MUST carry `@error_band(...)`.

## 20.4 Performance, Platform & Test Guidance

- **Platform**: Linux uses `io_uring` + `O_DIRECT`; macOS uses `F_NOCACHE` + `F_FULLFSYNC`; Windows uses `FILE_FLAG_NO_BUFFERING` + `FlushFileBuffers`. Durability semantics MUST be equivalent on all three. x86-64 uses `crc32` (SSE4.2) / `PCLMULQDQ` for CRC32C and AVX2/AVX-512 for page search; AArch64 uses `crc32c` instructions and NEON/SVE2 `MATCH`/`CMEQ`.
- **Benchmarks** (`$bench`): point-lookup latency p50/p99/p99.9, group-commit throughput versus batch window, TPC-C-style mixed workloads, scan bandwidth versus NVMe peak.
- **Tests**: crash-consistency tests that kill the process at every WAL write boundary (`$test_concurrent` for interleavings), property tests that compare against an in-memory model, fuzzing SQL text with `$fuzz`.

## 20.5 Cross-Links
[`network-engine.md`](network-engine.md) · [`memory-safety.md`](memory-safety.md) · [`execution-engine.md`](execution-engine.md) · [`testing-and-benchmarking.md`](testing-and-benchmarking.md) · [`../std/db`](../std/db) · [`../std/db/std-db-library.md`](../std/db/std-db-library.md)

---

# 21. COMPLETE `$export` (ADDITIVE BLOCK FOR CHAPTERS 8-19)

```vetra
$export: {
    DurabilityLevel, IsolationLevel, DbEngineError,
    DbHandle, Transaction, Cursor, WalRing, EpochGc,
    run_in_transaction_retry
};
```
