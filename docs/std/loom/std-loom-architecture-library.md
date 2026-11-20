# `$std::loom` part 0: Architecture, Package Manifest, `$vmem` Tiers & Execution Classes

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-reference-tables-library.md) | [15](./std-loom-reference-tables-library.md) | [16](./std-loom-reference-tables-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 0. Architecture, Package Manifest, `$vmem` Tiers & Execution Classes

### 0.1 Layered Topology & Pipeline Overview

```mermaid
flowchart TD
    UserApp["User Custom Applications ($workflow / $routine / $class)"]
    DecLayer["Cross-Cutting Aspects ($dec: *Attr) & LoomError (E10700..E10899)"]
    ExecLayer["Sec 1-2: Workers, Tasks, Coroutines, Supervision, Queues & Pipelines ($pl/$ppl)"]
    DistLayer["Sec 3-4: Consensus, Locking, Edge Proxy, RPC, Discovery & Telemetry"]
    DataLayer["Sec 5-6: WAL, Storage, KV, Databases, CDC & Streaming"]
    SecLayer["Sec 7-10: AuthZ/mTLS/KMS, AI Inference, Multi-Tenancy, Backup/DR & Lifecycle"]
    FoundLayer["Sec 11-12: Schedulers, Sandboxing, Mesh, Governance & Core $vmem Primitives"]
    UserApp --> DecLayer
    DecLayer --> ExecLayer
    ExecLayer --> DistLayer
    DistLayer --> DataLayer
    DataLayer --> SecLayer
    SecLayer --> FoundLayer
```

### 0.2 Package Manifest & Shared Primitives

```vetra
$pkg <- "std-loom";
$version <- "1.0.0";
$requires <- ["std-core", "std-concurrency", "std-vmem", "std-decorators", "std-io", "std-crypto"];

$struct: Deadline { u64 monotonic_deadline_ns; bool propagate_across_rpc; };
$struct: CancelToken { AtomicBool cancelled; u64 generation; Option[u128] parent_id; };
$struct: SpanId { u128 trace_id; u64 span_id; u8 sampled_flags; };
```

### 0.3 `$vmem` Memory Tiers & Execution Classes

| Execution Class / `$vmem` Tier | Blocking Rules | Scheduling Domain | Typical `$std::loom` Constructs |
|---|---|---|---|
| `COMPUTE` (`$tier0_cache` / slab) | Zero syscalls, zero sleeping locks, bounded CPU cycles | Work-stealing compute threads (`SISE`/`MISE`) | FSM guard evaluation, GCRA token bucket, consistent-hash routing, CRC32C |
| `ASYNC` (`$tier2_dram` arena) | Suspends cooperatively via `$handle[Result[T, LoomError]]` | `io_uring`/epoll/timer reactor (`MIME`) | Network RPC, Raft append, cache I/O, lease renewal, bounded `$pl` stage |
| `SYNC-GATE` (`$tier1_hbm` / pinned header) | Bounded barrier/latch spin; never held across `.await` | Explicit critical section / `$latch` | Epoch fencing barrier, quorum commit flip, JIT table atomic swap |
| `OFFLOAD` (`$tier4_nvme` / `$tier5_storage`) | Direct/NVMe/DMA/object store I/O | Dedicated blocking/storage I/O lanes | WAL segments, SSTable compaction, cold backup vault, immutable audit archive |

