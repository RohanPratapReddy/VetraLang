# `$std::loom` part 4: Memory, Allocators, Reclaimers/GC, Buffers, Devices, DSM/RDMA, Concurrent Collections & Power Governors

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-reference-tables-library.md) | [15](./std-loom-reference-tables-library.md) | [16](./std-loom-reference-tables-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 4. Memory, Allocators, Reclaimers/GC, Buffers, Devices, DSM/RDMA, Concurrent Collections & Power Governors

Arena/slab/DMA allocators, accelerator/offload managers, generic lease pools, EBR/hazard-pointer GC, partitioned RDMA global address spaces, lock-free collections/sketches, and power/thermal governors.

## 4.1 Allocator / Memory & Buffer Manager (`$std::loom::alloc`)

> **Requirement Source**: `an allocator / memory & buffer manager needs:` (Catalog Entry **#12**, **15 requirement pillars**, Archetype Error: `E10738` / `ERR_LOOM_ALC_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) TLS slab/bump alloc; O(B) zeroize-on-free

### 4.1.1 Requirement Pillar Traceability & Utility Coverage (15 / 15)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Allocation Strategies & Paradigms** | General Heap, Arena/Bump, Slab/Pool, Buddy, Stack/Frame, Object Cache | `LoomAllocator.alloc_aligned`, `LoomAllocatorTelemetry`, `loom_alc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 2 | **Concurrency & Scalability Model** | Thread-Local Caches, Lock-Free Freelists, Sharded Arenas, Zero-Contention Fast Path | `LoomAllocator.free_and_poison_or_zero`, `AllocatorExtension.on_tenant_switch_sanitize`, `loom_alc_ppl::tune_slab_size_classes`, `AllocatorStrategy`, `loom_alc_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 3 | **Hardware & Topology Awareness** | Cache-Line Alignment, NUMA-Node Local Allocation, HugePages, GPU/VRAM/Pinned DMA | `LoomAllocator.alloc_aligned`, `AllocatorExtension.on_tenant_switch_sanitize`, `LoomAllocatorTelemetry`, `loom_alc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Ownership, Lifetime & Reclamation** | RAII/Deterministic Free, Ref-Counting, Epoch/RCU, Optional GC/Tracing Hooks | `LoomAllocator.free_and_poison_or_zero`, `LoomAllocatorConfig`, `AllocatorStrategy`, `loom_alc_fsm`, `loom_alc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Zero-Copy Buffer & Slice Management** | Bytes/IoBuf, Scatter-Gather IoVecs, Split/Freeze/Clone, Registered I/O Buffers | `LoomAllocator.alloc_aligned`, `LoomAllocator.free_and_poison_or_zero`, `AllocatorExtension.on_tenant_switch_sanitize`, `loom_alc_ppl::tune_slab_size_classes`, `loom_alc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **Quotas, Limits & Pressure Handling** | Per-Task/Tenant/Worker Caps, OOM Callbacks, Soft/Hard Watermarks, Reclamation Triggers | `LoomAllocator.crypto_erase_ephemeral_thin`, `AllocatorExtension.on_oom_pressure`, `AllocatorExtension.on_tenant_switch_sanitize`, `LoomAllocatorConfig`, `SecureMemClass`, `loom_alc_ppl::balance_hbm_dram_spill` | `ASYNC` (`$tier2_dram`) |
| 7 | **Safety, Isolation & Hardening** | Guard Pages, Poisoning on Free, Quarantine, Bounds/Use-After-Free Detection, Zero-on-Free | `LoomAllocator.free_and_poison_or_zero`, `AllocatorExtension.on_tenant_switch_sanitize`, `@LoomAllocatorAttr`, `loom_alc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Fragmentation & Compaction Controls** | Size-Class Segregation, Coalescing, Periodic Trim/Madvise/Return-to-OS | `LoomAllocator.crypto_erase_ephemeral_thin`, `AllocatorExtension.on_oom_pressure`, `LoomAllocatorConfig`, `AllocatorStrategy`, `loom_alc_fsm`, `loom_alc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 9 | **Composability & Scoped Injection** | Allocator Trait, Fallback/Chained Allocators, Scoped/Context-Bound Allocators | `LoomAllocator.alloc_paged_kv_context`, `LoomAllocatorConfig`, `AllocatorStrategy`, `loom_alc_fsm`, `loom_alc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Determinism & Fault Injection** | Simulated OOM, Fixed-Buffer No-Alloc Mode for Embedded/Real-Time | `LoomAllocator.alloc_aligned`, `LoomAllocator.alloc_paged_kv_context`, `AllocatorStrategy`, `loom_alc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Telemetry & Profiling** | Live Bytes, Peak Usage, Allocation Rate, Fragmentation Ratio, Leak/Site Attribution | `LoomAllocator.alloc_paged_kv_context`, `LoomAllocatorTelemetry`, `loom_alc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 12 | **Accelerator & Device Memory Sanitization Between Tenants** | Deterministic VRAM/HBM Zeroing, Hardware ECC Page-Retirement Tracking, and Cache/Register State Scrubbing Across Tenant Context Switches to Eliminate Remanence | `LoomAllocator.alloc_aligned`, `LoomAllocator.free_and_poison_or_zero`, `LoomAllocator.alloc_paged_kv_context`, `AllocatorExtension.on_tenant_switch_sanitize`, `loom_alc_fsm`, `$state_alc_reclaiming` | `ASYNC` (`$tier2_dram`) |
| 13 | **Paged KV-Cache & Context Residency Tiering** | Addressable Context Block IDs Spanning HBM, Pinned Host DRAM, and High-Speed NVMe Swap with Copy-on-Write Prefix Sharing Reference Counts | `LoomAllocator.alloc_aligned`, `LoomAllocator.alloc_paged_kv_context`, `LoomAllocatorConfig`, `SecureMemClass`, `loom_alc_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 14 | **Memory-Safe Key & Secret Region Hardening** | Mlock/No-Dump/Zero-on-Drop Secure Allocator Enclaves Dedicated to Cryptographic Material and Ephemeral Plaintext Envelopes | `LoomAllocator.alloc_aligned`, `LoomAllocator.free_and_poison_or_zero`, `LoomAllocator.crypto_erase_ephemeral_thin`, `AllocatorExtension.on_tenant_switch_sanitize`, `LoomAllocatorConfig`, `AllocatorStrategy` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 15 | **Thin-Pool Ephemeral Scratch & Confidential Memory Enclaves** | Copy-on-Write Thin-Provisioned Task Storage Backed by Ephemeral Key Crypto-Erase on Task Exit | `LoomAllocator.crypto_erase_ephemeral_thin`, `LoomAllocatorConfig`, `AllocatorStrategy`, `loom_alc_fsm`, `loom_alc_validate_spec` | `ASYNC` (`$tier2_dram`) |

### 4.1.2 Vetra Standard Library Utilities (`$std::loom::alloc`)

```vetra
$mod <- "$std::loom::alloc";

$enum: AllocatorStrategy : u16 {
    THREADLOCALSLAB = 0,
    ARENABUMP = 1,
    BUDDYCOALESCE = 2,
    FIXEDNOALLOCEMBEDDED = 3
};

$enum: SecureMemClass : u16 {
    GENERALHEAP = 0,
    MLOCKZEROONDROPKEY = 1,
    PINNEDDMAIOVEC = 2,
    PAGEDKVHBMBLOCK = 3
};

// Typed configuration blueprint for LoomAllocator (pinned in $tier2_dram)
$struct: LoomAllocatorConfig {
    AllocatorStrategy mode;
    SecureMemClass policy;
    AllocatorStrategy strategy; // Backing heap / region strategy
    SecureMemClass mem_class; // Security, DMA, or VRAM residency class
    bool scrub_vram_between_tenants; // Zero HBM/VRAM & check ECC before reuse
    u64 thin_pool_scratch_cap_bytes; // Ephemeral CoW scratch cap per task
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomAllocator
$struct: LoomAllocatorTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomAllocatorTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_alc_healthy {
    u64 live_bytes;
    f64 frag_ratio;
};
$struct: $state_alc_reclaiming {
    u64 freed_bytes;
    bool madvise_sent;
};
$struct: $state_alc_sanitizing_device {
    u64 tenant_id;
    bool ecc_ok;
};
$struct: $state_alc_oom_critical {
    u64 denied_allocs;
    bool sim_oom;
};
$struct: $state_alc_quarantined_ecc {
    u64 retired_pages;
};

$sig: loom_alc_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomAllocator
$trait: AllocatorExtension {
    // Trigger eviction / trim before failing OOM
    $fn: on_oom_pressure(u64 requested_bytes, u64 avail_bytes) -> Result[bool, LoomError];
    // Zero device registers, L2 & VRAM
    $fn: on_tenant_switch_sanitize(u32 prev_tenant, u32 next_tenant) -> Result[void, LoomError];
};

// Primary stdlib orchestrable component implementing 15 capability pillars
$class: "LoomAllocator" {
    $field: LoomAllocatorConfig config;
    $field: LoomAllocatorTelemetry metrics;
    $field: $state_alc_healthy fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[AllocatorExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomAllocatorConfig cfg, Option[Box[AllocatorExtension]] ext) -> Result[LoomAllocator, LoomError] {
        $cslf.config = loom_alc_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Allocate cache-line / HugePage / mlock buffer
    $fn: alloc_aligned(u64 size, u64 align, SecureMemClass cls) -> Result[MemSlice, LoomError];
    // [COMPUTE] Guard page check + deterministic zero-on-free
    $fn: free_and_poison_or_zero(MemSlice slice) -> Result[void, LoomError];
    // [COMPUTE] Allocate HBM->DRAM->NVMe KV blocks
    $fn: alloc_paged_kv_context(u64 context_id, u32 num_blocks) -> Result[KvResidencyHandle, LoomError];
    // [ASYNC] Destroy ephemeral task CoW scratch key
    $async $fn: crypto_erase_ephemeral_thin(u64 thin_vol_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomAllocatorTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomAllocatorConfig
$fn: loom_alc_validate_spec(LoomAllocatorConfig cfg) -> Result[LoomAllocatorConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_alc_route_hint(LoomAllocatorConfig cfg, LoomAllocatorTicket ticket) -> str {
    $ret $fmt("loom.alc.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomAllocatorAttr"(
    SecureMemClass policy = SecureMemClass::GENERALHEAP,
    Duration timeout_ms = 5000,
    bool emit_audit = true
) for [Function, Routine, Class, Struct, Pipeline, StateMachine] {
    $before($ctx) {
        $ctx.assert_epoch_not_stale()?;
        $ctx.arm_deadline(timeout_ms);
    };
    $after($result) {
        $if (emit_audit) { $ctx.record_audit_ok(); };
        $ret $result;
    };
    $on_error($err) {
        $ctx.emit_error_metric(LoomError::ERR_LOOM_ALC_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_alc_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_alc_healthy, $struct:$state_alc_reclaiming, $struct:$state_alc_sanitizing_device, $struct:$state_alc_oom_critical, $struct:$state_alc_quarantined_ecc ];
    $init: $struct:$state_alc_healthy;
    $transitions: [
        $transition: (from: $state_alc_healthy, to: $state_alc_reclaiming, on: soft_watermark_hit);
        $transition: (from: $state_alc_reclaiming, to: $state_alc_healthy, on: below_low_wm);
        $transition: (from: $state_alc_sanitizing_device, to: $state_alc_healthy, on: zeroed_clean);
        $transition: (from: $state_alc_oom_critical, to: $state_alc_reclaiming, on: emergency_evicted);
        $transition: (from: $state_alc_quarantined_ecc, to: $state_alc_healthy, on: reset_pool);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_alc_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_alc_latch;
    $stage: fast_path_tls_slab_alloc;
    $stage: track_prefix_cow_refcounts;
    $stage: scrub_secret_and_device_mem;
    $stage: trim_and_madvise_fragmentation;
    $route <- fast_path_tls_slab_alloc |> track_prefix_cow_refcounts |> scrub_secret_and_device_mem |> trim_and_madvise_fragmentation;
    $on_sig(loom_alc_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_alc_ppl";
    $schedule <- "adaptive";
    $fanout <- [ profile_allocation_sites, tune_slab_size_classes, balance_hbm_dram_spill ];
    $join <- WaitAllQuorum;
    $route <- profile_allocation_sites ||> tune_slab_size_classes ||> balance_hbm_dram_spill;
);
```

## 4.2 Device / Accelerator / Offload Manager (`$std::loom::device`)

> **Requirement Source**: `a device / accelerator / offload manager needs:` (Catalog Entry **#24**, **15 requirement pillars**, Archetype Error: `E10739` / `ERR_LOOM_DEV_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier1_hbm` | **Complexity**: O(1) stream submit; O(D) topology/ECC scan

### 4.2.1 Requirement Pillar Traceability & Utility Coverage (15 / 15)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Device Discovery & Capability Query** | GPU/NPU/FPGA/DSP Enumeration, Compute Units, VRAM, Precision/Tensor Support, PCIe/NVLink | `LoomAcceleratorManager.discover_devices_and_topology`, `LoomAcceleratorManager.bind_vfio_passthrough`, `AcceleratorManagerExtension.on_kernel_dispatch`, `LoomAcceleratorManagerConfig`, `DeviceBackendKind`, `loom_dev_fsm` | `ASYNC` (`$tier1_hbm`) |
| 2 | **Command Queues & Execution Streams** | Async Compute/Copy Streams, Multi-Stream Concurrency, Priority Streams | `LoomAcceleratorManager.submit_overlapped_graph`, `AcceleratorManagerExtension.on_kernel_dispatch`, `loom_dev_pl::sanitize_vram_prior_to_bind`, `loom_dev_ppl::throttle_clocks_on_thermal`, `loom_dev_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 3 | **Host-Device Memory & DMA Management** | Pinned/Page-Locked Host Memory, Unified/Managed Memory, VRAM Arenas, Peer-to-Peer DMA | `LoomAcceleratorManager.bind_vfio_passthrough`, `AcceleratorManagerExtension.on_xid_or_ecc_alert`, `LoomAcceleratorManagerConfig`, `DeviceBackendKind`, `loom_dev_fsm`, `loom_dev_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 4 | **Kernel / Compute Dispatch** | Compiled Kernel Registry, Grid/Block/Workgroup Sizing, Graph Capture & Replay | `LoomAcceleratorManager.submit_overlapped_graph`, `AcceleratorManagerExtension.on_kernel_dispatch`, `loom_dev_pl::poll_dcgm_xid_ecc_watchdog`, `loom_dev_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 5 | **Cross-Domain Synchronization** | Device Events, Fences, Host-Wait/Device-Wait Barriers, Async Future Integration | `LoomAcceleratorManager.bind_vfio_passthrough`, `AcceleratorManagerExtension.on_kernel_dispatch`, `LoomAcceleratorManagerConfig`, `DeviceBackendKind`, `loom_dev_fsm`, `loom_dev_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 6 | **Scheduling & Multi-Tenant Sharing** | MIG/Spatial Partitioning, Time-Slicing, Context Switching, VRAM Quotas | `LoomAcceleratorManager.submit_overlapped_graph`, `LoomAcceleratorManagerConfig`, `HardwareFaultSeverity`, `loom_dev_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 7 | **Batching & Pipeline Overlap** | Double/Triple Buffering, Compute-Transfer Overlap, Dynamic Tensor/Inference Batching | `LoomAcceleratorManager.submit_overlapped_graph`, `AcceleratorManagerExtension.on_kernel_dispatch`, `loom_dev_pl::overlap_dma_and_tensor_graphs`, `loom_dev_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 8 | **Precision, Numerics & Determinism** | FP32/FP16/BF16/INT8 Modes, Deterministic Kernel Flags, NaN/Inf Traps | `LoomAcceleratorManager.quarantine_and_relevel`, `AcceleratorManagerExtension.on_kernel_dispatch`, `DeviceBackendKind`, `loom_dev_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 9 | **Fault, Reset & Thermal Handling** | Device Lost/Hang Watchdog, ECC Memory Error Handling, Thermal Throttle Signals | `LoomAcceleratorManager.bind_vfio_passthrough`, `AcceleratorManagerExtension.on_xid_or_ecc_alert`, `LoomAcceleratorManagerConfig`, `HardwareFaultSeverity`, `@LoomAcceleratorManagerAttr`, `loom_dev_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 10 | **Portability & Backend Abstraction** | Unified Trait over CUDA, ROCm, Metal, Vulkan, WebGPU, CPU-SIMD Fallback | `LoomAcceleratorManager.submit_overlapped_graph`, `LoomAcceleratorManagerConfig`, `DeviceBackendKind`, `loom_dev_fsm`, `loom_dev_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 11 | **Device Telemetry** | SM/Compute Utilization, VRAM Free/Used, PCIe/NVLink Bandwidth, Power Draw, Temperature | `LoomAcceleratorManager.discover_devices_and_topology`, `LoomAcceleratorManager.bind_vfio_passthrough`, `AcceleratorManagerExtension.on_kernel_dispatch`, `LoomAcceleratorManagerTelemetry`, `loom_dev_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 12 | **Hardware Fault State Machine** | XID/ECC/Link Errors) & Dynamic Re-Leveling (Real-Time Uncorrectable Memory/Compute Fault Detection Triggering Automatic Page Retirement, Workload Eviction, Node Quarantine, and Live Capability Score Recalculation | `LoomAcceleratorManager.quarantine_and_relevel`, `AcceleratorManagerExtension.on_kernel_dispatch`, `AcceleratorManagerExtension.on_xid_or_ecc_alert`, `loom_dev_fsm`, `$state_dev_online`, `loom_dev_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 13 | **IOMMU/VFIO Secure Passthrough & Fabric Locality Scoring** | Isolated Device Assignment into Hardware MicroVMs with Interrupt Remapping, NVLink/RoCE/PCIe Switch Locality Graphs, and Graceful Capacity Drain Before Driver Updates | `LoomAcceleratorManager.discover_devices_and_topology`, `LoomAcceleratorManager.bind_vfio_passthrough`, `AcceleratorManagerExtension.eval_vfio_iommu_attach`, `loom_dev_fsm`, `$state_dev_draining_driver`, `@LoomAcceleratorManagerAttr` | `ASYNC` (`$tier1_hbm`) |
| 14 | **Fabric Manager Switch Partitioning & Kernel-Module Load Control** | Managing Multi-GPU Switch Fabrics, Driver Kernel Parameters, and Dynamic Thermal/ECC Node De-Rating | `LoomAcceleratorManager.submit_overlapped_graph`, `AcceleratorManagerExtension.on_kernel_dispatch`, `AcceleratorManagerExtension.on_xid_or_ecc_alert`, `LoomAcceleratorManagerConfig`, `DeviceBackendKind`, `loom_dev_fsm` | `ASYNC` (`$tier1_hbm`) |
| 15 | **Device Approval Quarantine & Command-Rate Access Policies** | Holding Newly Discovered Hardware in Quarantined Pending State Until Policy-Authorized Before Exporting to Workloads | `LoomAcceleratorManager.bind_vfio_passthrough`, `LoomAcceleratorManager.quarantine_and_relevel`, `loom_dev_fsm`, `$state_dev_faulted_quarantined`, `LoomAcceleratorManagerConfig`, `HardwareFaultSeverity` | `ASYNC` (`$tier1_hbm`) |

### 4.2.2 Vetra Standard Library Utilities (`$std::loom::device`)

```vetra
$mod <- "$std::loom::device";

$enum: DeviceBackendKind : u16 {
    CUDASTREAM = 0,
    ROCMHIP = 1,
    METALWEBGPU = 2,
    VFIOMICROVMPASSTHROUGH = 3
};

$enum: HardwareFaultSeverity : u16 {
    NOMINAL = 0,
    CORRECTEDECCWARN = 1,
    XIDUNCORRECTABLE = 2,
    QUARANTINEDOFFLINE = 3
};

// Typed configuration blueprint for LoomAcceleratorManager (pinned in $tier1_hbm)
$struct: LoomAcceleratorManagerConfig {
    DeviceBackendKind mode;
    HardwareFaultSeverity policy;
    DeviceBackendKind backend; // Compute/offload driver backend
    HardwareFaultSeverity health_state; // Real-time ECC/XID/thermal status
    bool require_operator_approval; // Hold newly discovered hardware pending auth
    u8 advertised_level; // Re-computed 0-255 device tier contribution
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomAcceleratorManager
$struct: LoomAcceleratorManagerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier1_hbm / $tier0_cache atomic slice)
$struct: LoomAcceleratorManagerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_dev_pending_approval {
    u64 dev_uuid;
    bool bus_enumerated;
};
$struct: $state_dev_online {
    u32 sm_util_pct;
    f64 temp_c;
};
$struct: $state_dev_draining_driver {
    u32 remaining_kernels;
};
$struct: $state_dev_vfio_attached {
    u64 owner_vm_id;
    bool iommu_isolated;
};
$struct: $state_dev_faulted_quarantined {
    u32 retired_pages;
    u32 fault_code;
};

$sig: loom_dev_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomAcceleratorManager
$trait: AcceleratorManagerExtension {
    // Enqueue async compute/DMA stream
    $async $fn: on_kernel_dispatch(u64 kernel_id, &BufferList args, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[DeviceEvent, LoomError]];
    // Retire memory page & re-level node
    $fn: on_xid_or_ecc_alert(u32 dev_idx, u32 code, u64 bad_addr) -> Result[void, LoomError];
    // Validate clean IOMMU group isolation
    $async $fn: eval_vfio_iommu_attach(u32 dev_idx, u64 vm_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
};

// Primary stdlib orchestrable component implementing 15 capability pillars
$class: "LoomAcceleratorManager" {
    $field: LoomAcceleratorManagerConfig config;
    $field: LoomAcceleratorManagerTelemetry metrics;
    $field: $state_dev_pending_approval fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[AcceleratorManagerExtension]] extension;

    // Construct & pre-warm arenas ($tier1_hbm); COMPUTE validation prior to network I/O
    $fn: new(LoomAcceleratorManagerConfig cfg, Option[Box[AcceleratorManagerExtension]] ext) -> Result[LoomAcceleratorManager, LoomError] {
        $cslf.config = loom_dev_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Enumerate GPUs/NPUs/FPGAs & NVLink/PCIe
    $fn: discover_devices_and_topology() -> Result[$list[DeviceCapability], LoomError];
    // [ASYNC] Capture & replay double-buffered graph
    $async $fn: submit_overlapped_graph(u64 stream_id, Bytes graph_buf, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[DeviceFence, LoomError]];
    // [ASYNC] Attach interrupt-remapped VFIO device
    $async $fn: bind_vfio_passthrough(u32 dev_idx, u64 vm_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Quarantine faulty GPU & publish lower score
    $async $fn: quarantine_and_relevel(u32 dev_idx, str reason, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u8, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomAcceleratorManagerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomAcceleratorManagerConfig
$fn: loom_dev_validate_spec(LoomAcceleratorManagerConfig cfg) -> Result[LoomAcceleratorManagerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_dev_route_hint(LoomAcceleratorManagerConfig cfg, LoomAcceleratorManagerTicket ticket) -> str {
    $ret $fmt("loom.dev.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomAcceleratorManagerAttr"(
    HardwareFaultSeverity policy = HardwareFaultSeverity::NOMINAL,
    Duration timeout_ms = 5000,
    bool emit_audit = true
) for [Function, Routine, Class, Struct, Pipeline, StateMachine] {
    $before($ctx) {
        $ctx.assert_epoch_not_stale()?;
        $ctx.arm_deadline(timeout_ms);
    };
    $after($result) {
        $if (emit_audit) { $ctx.record_audit_ok(); };
        $ret $result;
    };
    $on_error($err) {
        $ctx.emit_error_metric(LoomError::ERR_LOOM_DEV_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_dev_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_dev_pending_approval, $struct:$state_dev_online, $struct:$state_dev_draining_driver, $struct:$state_dev_vfio_attached, $struct:$state_dev_faulted_quarantined ];
    $init: $struct:$state_dev_pending_approval;
    $transitions: [
        $transition: (from: $state_dev_pending_approval, to: $state_dev_online, on: operator_approved);
        $transition: (from: $state_dev_online, to: $state_dev_faulted_quarantined, on: ecc_dbe_or_xid);
        $transition: (from: $state_dev_draining_driver, to: $state_dev_online, on: driver_reloaded);
        $transition: (from: $state_dev_vfio_attached, to: $state_dev_online, on: vm_detached);
        $transition: (from: $state_dev_faulted_quarantined, to: $state_dev_pending_approval, on: hw_repaired);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_dev_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_dev_latch;
    $stage: enumerate_iommu_nvlink_topo;
    $stage: sanitize_vram_prior_to_bind;
    $stage: overlap_dma_and_tensor_graphs;
    $stage: poll_dcgm_xid_ecc_watchdog;
    $route <- enumerate_iommu_nvlink_topo |> sanitize_vram_prior_to_bind |> overlap_dma_and_tensor_graphs |> poll_dcgm_xid_ecc_watchdog;
    $on_sig(loom_dev_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_dev_ppl";
    $schedule <- "adaptive";
    $fanout <- [ balance_mig_slice_packing, throttle_clocks_on_thermal, route_away_from_degraded_links ];
    $join <- WaitAllQuorum;
    $route <- balance_mig_slice_packing ||> throttle_clocks_on_thermal ||> route_away_from_degraded_links;
);
```

## 4.3 Resource Pool / Lease Manager (`$std::loom::pool`)

> **Requirement Source**: `a resource pool / lease manager needs:` (Catalog Entry **#25**, **14 requirement pillars**, Archetype Error: `E10740` / `ERR_LOOM_RPL_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) core-local cache borrow; O(log L) expiry

### 4.3.1 Requirement Pillar Traceability & Utility Coverage (14 / 14)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Generic Resource Lifecycle** | Factory/Create, Validate/Ping, Reset/Clean, Destroy/Close for Connections, Handles, Buffers, Devices | `LoomResourcePoolLease.borrow_raii_lease`, `ResourcePoolLeaseExtension.factory_create`, `ResourcePoolLeaseExtension.health_validate`, `ResourcePoolLeaseExtension.factory_destroy`, `loom_rpl_fsm`, `$state_rpl_warming` | `ASYNC` (`$tier2_dram`) |
| 2 | **Borrow & Return Semantics** | RAII Lease Guard Auto-Return on Drop, Sync/Async Acquire with Timeout, Try-Acquire | `LoomResourcePoolLease.borrow_raii_lease`, `ResourcePoolLeaseExtension.health_validate`, `@LoomResourcePoolLeaseAttr`, `LoomResourcePoolLeaseTicket`, `loom_rpl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 3 | **Sizing & Scaling Controls** | Min Idle, Max Total, Max Waiters, Pre-Warming, Idle/Max-Lifetime Eviction | `LoomResourcePoolLease.reap_expired_and_leaks`, `LoomResourcePoolLeaseConfig`, `PoolQueueDiscipline`, `loom_rpl_fsm`, `loom_rpl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Health & Hygiene Checks** | Test-on-Borrow, Test-on-Return, Background Evictor/Reaper, Broken-Resource Discard | `LoomResourcePoolLease.borrow_raii_lease`, `ResourcePoolLeaseExtension.health_validate`, `ResourcePoolLeaseExtension.factory_destroy`, `LoomResourcePoolLeaseTelemetry`, `loom_rpl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Fairness & Queueing Policy** | FIFO vs. LIFO Warm-Cache Reuse, Priority Borrowers, Per-Tenant Sub-Pool Quotas | `LoomResourcePoolLease.drain_pool_graceful`, `LoomResourcePoolLeaseConfig`, `LeakWatchdogAction`, `loom_rpl_pl::check_thread_local_fast_cache`, `loom_rpl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **Leak Detection & Force Reclamation** | Borrow-Duration Watchdog, Allocation-Site Stack Capture, Forced Revocation | `LoomResourcePoolLease.borrow_raii_lease`, `LoomResourcePoolLease.evaluate_partition_holdover`, `LoomResourcePoolLease.reap_expired_and_leaks`, `ResourcePoolLeaseExtension.health_validate`, `LoomResourcePoolLeaseConfig`, `PoolQueueDiscipline` | `ASYNC` (`$tier2_dram`) |
| 7 | **Sharding & Contention Reduction** | Thread-Local/Core-Local Fast-Path Caches, Lock-Free Pool Backing | `LoomResourcePoolLease.drain_pool_graceful`, `loom_rpl_ppl::predict_warm_pool_sizing`, `loom_rpl_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 8 | **Graceful Drain & Shutdown** | Stop New Borrows, Wait for Active Leases to Return, Force-Close After Deadline | `LoomResourcePoolLease.borrow_raii_lease`, `LoomResourcePoolLease.drain_pool_graceful`, `ResourcePoolLeaseExtension.health_validate`, `ResourcePoolLeaseExtension.factory_destroy`, `loom_rpl_fsm`, `$state_rpl_saturated` | `ASYNC` (`$tier2_dram`) |
| 9 | **Backpressure Integration** | Bounded Wait Queue, Fast-Fail on Exhaustion, Utilization Watermarks | `LoomResourcePoolLease.borrow_raii_lease`, `loom_rpl_pl::check_thread_local_fast_cache`, `loom_rpl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Pool Telemetry** | Active/Idle/Waiting Counts, Acquire Wait Latency, Creation/Eviction/Leak Rates | `LoomResourcePoolLease.borrow_raii_lease`, `LoomResourcePoolLease.drain_pool_graceful`, `LoomResourcePoolLeaseTelemetry`, `loom_rpl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Two-Tier Hierarchical Lease Accounting & Partition Holdover Rules** | Coordination Between Parent Global Assignments and Child Cell/Node Sub-Leases with Independent Heartbeat Cadences, Controlled Partition Grace Windows, and Fenced Eviction | `LoomResourcePoolLease.borrow_raii_lease`, `LoomResourcePoolLease.evaluate_partition_holdover`, `LoomResourcePoolLeaseConfig`, `LeakWatchdogAction`, `@LoomResourcePoolLeaseAttr`, `LoomResourcePoolLeaseTicket` | `ASYNC` (`$tier2_dram`) |
| 12 | **Managed Reservation Commitments & Shared Cross-Scope Pools** | Capacity Reservations, Pre-Committed Quota Blocks, and Audited Cross-Scope Resource Sharing with Immediate Revocation propagation | `LoomResourcePoolLease.borrow_raii_lease`, `LoomResourcePoolLease.reap_expired_and_leaks`, `LoomResourcePoolLeaseConfig`, `LeakWatchdogAction`, `LoomResourcePoolLeaseTelemetry`, `loom_rpl_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 13 | **Cross-Tenant Lending Bounds & Capacity-Request Backfill Queueing** | Deterministic Deferred/Partial/Accepted Responses Paired with Reservation Expiry Sweeps | `LoomResourcePoolLease.borrow_raii_lease`, `loom_rpl_pl::check_thread_local_fast_cache`, `loom_rpl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 14 | **Pool Drain Choreography & Orphaned Lease Recovery** | Halting New Grants, Waiting In-Flight Grace Intervals, and Reclaiming Stale Leases on Cold Restarts | `LoomResourcePoolLease.borrow_raii_lease`, `LoomResourcePoolLease.evaluate_partition_holdover`, `LoomResourcePoolLease.reap_expired_and_leaks`, `LoomResourcePoolLease.drain_pool_graceful`, `loom_rpl_fsm`, `$state_rpl_partition_holdover` | `ASYNC` (`$tier2_dram`) |

### 4.3.2 Vetra Standard Library Utilities (`$std::loom::pool`)

```vetra
$mod <- "$std::loom::pool";

$enum: PoolQueueDiscipline : u16 {
    LIFOWARMCACHE = 0,
    FIFOFAIR = 1,
    PRIORITYBORROWER = 2,
    WEIGHTEDTENANTQUOTA = 3
};

$enum: LeakWatchdogAction : u16 {
    WARNTELEMETRYONLY = 0,
    FORCEREVOKEDROP = 1,
    CAPTURESTACKANDRESET = 2
};

// Typed configuration blueprint for LoomResourcePoolLease (pinned in $tier2_dram)
$struct: LoomResourcePoolLeaseConfig {
    PoolQueueDiscipline mode;
    LeakWatchdogAction policy;
    PoolQueueDiscipline queue_policy; // Idle reuse & waiter dequeue ordering
    u32 min_idle; // Pre-warmed ready resource count
    u32 max_total; // Hard pool saturation bound
    u64 parent_lease_id; // Parent lease for 2-tier nested holdover
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomResourcePoolLease
$struct: LoomResourcePoolLeaseTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomResourcePoolLeaseTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_rpl_warming {
    u32 created;
    u32 target_min;
};
$struct: $state_rpl_ready {
    u32 idle;
    u32 active;
};
$struct: $state_rpl_saturated {
    u32 waiters;
    u64 queue_wait_us;
};
$struct: $state_rpl_partition_holdover {
    u64 grace_rem_ms;
};
$struct: $state_rpl_draining {
    u32 remaining_active;
};

$sig: loom_rpl_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomResourcePoolLease
$trait: ResourcePoolLeaseExtension {
    // Instantiate new pooled handle
    $async $fn: factory_create(Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // Test-on-borrow / Test-on-return probe
    $async $fn: health_validate(u64 handle_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
    // Close and scrub broken or expired item
    $async $fn: factory_destroy(u64 handle_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
};

// Primary stdlib orchestrable component implementing 14 capability pillars
$class: "LoomResourcePoolLease" {
    $field: LoomResourcePoolLeaseConfig config;
    $field: LoomResourcePoolLeaseTelemetry metrics;
    $field: $state_rpl_warming fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ResourcePoolLeaseExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomResourcePoolLeaseConfig cfg, Option[Box[ResourcePoolLeaseExtension]] ext) -> Result[LoomResourcePoolLease, LoomError] {
        $cslf.config = loom_rpl_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Acquire with deadline + auto-return on drop
    $async $fn: borrow_raii_lease(u64 tenant_id, u64 timeout_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[PooledLeaseGuard, LoomError]];
    // [COMPUTE] Permit transient grace before forced revoke
    $fn: evaluate_partition_holdover(u64 lost_ctrl_ms) -> Result[bool, LoomError];
    // [ASYNC] Sweep stale reservations & capture stack leaks
    $async $fn: reap_expired_and_leaks(Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u32, LoomError]];
    // [ASYNC] Block new borrows & await active returns
    $async $fn: drain_pool_graceful(u64 grace_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomResourcePoolLeaseTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomResourcePoolLeaseConfig
$fn: loom_rpl_validate_spec(LoomResourcePoolLeaseConfig cfg) -> Result[LoomResourcePoolLeaseConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_rpl_route_hint(LoomResourcePoolLeaseConfig cfg, LoomResourcePoolLeaseTicket ticket) -> str {
    $ret $fmt("loom.rpl.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomResourcePoolLeaseAttr"(
    LeakWatchdogAction policy = LeakWatchdogAction::WARNTELEMETRYONLY,
    Duration timeout_ms = 5000,
    bool emit_audit = true
) for [Function, Routine, Class, Struct, Pipeline, StateMachine] {
    $before($ctx) {
        $ctx.assert_epoch_not_stale()?;
        $ctx.arm_deadline(timeout_ms);
    };
    $after($result) {
        $if (emit_audit) { $ctx.record_audit_ok(); };
        $ret $result;
    };
    $on_error($err) {
        $ctx.emit_error_metric(LoomError::ERR_LOOM_RPL_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_rpl_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_rpl_warming, $struct:$state_rpl_ready, $struct:$state_rpl_saturated, $struct:$state_rpl_partition_holdover, $struct:$state_rpl_draining ];
    $init: $struct:$state_rpl_warming;
    $transitions: [
        $transition: (from: $state_rpl_warming, to: $state_rpl_ready, on: min_idle_reached);
        $transition: (from: $state_rpl_ready, to: $state_rpl_saturated, on: max_total_hit);
        $transition: (from: $state_rpl_saturated, to: $state_rpl_ready, on: lease_returned);
        $transition: (from: $state_rpl_partition_holdover, to: $state_rpl_warming, on: lease_expired);
        $transition: (from: $state_rpl_draining, to: $state_rpl_warming, on: all_closed);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_rpl_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_rpl_latch;
    $stage: check_thread_local_fast_cache;
    $stage: test_health_before_grant;
    $stage: enforce_hierarchical_lease_ttl;
    $stage: reap_leaked_borrows_and_drain;
    $route <- check_thread_local_fast_cache |> test_health_before_grant |> enforce_hierarchical_lease_ttl |> reap_leaked_borrows_and_drain;
    $on_sig(loom_rpl_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_rpl_ppl";
    $schedule <- "adaptive";
    $fanout <- [ predict_warm_pool_sizing, reclaim_idle_tenant_lends, profile_acquire_wait_p99 ];
    $join <- WaitAllQuorum;
    $route <- predict_warm_pool_sizing ||> reclaim_idle_tenant_lends ||> profile_acquire_wait_p99;
);
```

## 4.4 Reclaimer / Gc / Lifetime Engine (`$std::loom::reclaimer`)

> **Requirement Source**: `a reclaimer / gc / lifetime engine needs:` (Catalog Entry **#36**, **14 requirement pillars**, Archetype Error: `E10741` / `ERR_LOOM_REC_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) EBR pin/retire; O(G) reachability dry-run

### 4.4.1 Requirement Pillar Traceability & Utility Coverage (14 / 14)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Reclamation Paradigms** | Epoch-Based Reclamation/EBR, Hazard Pointers, Reference Counting + Cycle Collector, Optional Tracing GC | `LoomLifetimeReclaimer.retire_deferred`, `LoomLifetimeReclaimer.plan_reference_gc`, `LoomLifetimeReclaimer.sweep_stalled_pinned_threads`, `LifetimeReclaimerExtension.on_epoch_pin`, `LoomLifetimeReclaimerConfig`, `ReclamationParadigm` | `ASYNC` (`$tier2_dram`) |
| 2 | **Safe Memory Reclamation for Lock-Free Structures** | Deferred Retire Lists, Pin/Unpin Guards, Quiescent-State Detection | `LoomLifetimeReclaimer.retire_deferred`, `LifetimeReclaimerExtension.on_epoch_pin`, `loom_rec_fsm`, `$state_rec_marking`, `@LoomLifetimeReclaimerAttr`, `loom_rec_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 3 | **Tracing & Barrier Hooks** | If GC-Enabled: Write/Read Barriers, Root Scanning, Incremental/Concurrent Tri-Color Marking, Compaction | `LoomLifetimeReclaimer.advance_retention_stage`, `LifetimeReclaimerExtension.on_epoch_pin`, `loom_rec_ppl::balance_cycle_collector_cadence`, `loom_rec_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 4 | **Finalization & Destructor Ordering** | Deterministic Drop vs. Deferred Finalizer Queue, Resurrection Prevention, Weak References | `LoomLifetimeReclaimer.retire_deferred`, `LoomLifetimeReclaimer.plan_reference_gc`, `loom_rec_pl::crypto_erase_and_reclaim_arena`, `loom_rec_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Pacing & Pause-Time Controls** | Allocation-Triggered vs. Time-Sliced Collection, Max-Pause-Time Targets, Background Sweeper | `LoomLifetimeReclaimer.retire_deferred`, `LoomLifetimeReclaimerConfig`, `ReclamationParadigm`, `loom_rec_fsm`, `loom_rec_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **Stalled-Thread Protection** | Detecting Pinned/Blocked Threads Holding Old Epochs, Bounded Retire-List Backpressure | `LoomLifetimeReclaimer.retire_deferred`, `LoomLifetimeReclaimer.sweep_stalled_pinned_threads`, `loom_rec_pl::trace_pinned_reference_closure`, `loom_rec_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 7 | **Region & Arena Bulk Reclamation** | O(1) Whole-Arena/Region Drop, Scoped Lifetime Escape Verification | `LoomLifetimeReclaimer.plan_reference_gc`, `LoomLifetimeReclaimerConfig`, `ReclamationParadigm`, `loom_rec_fsm`, `loom_rec_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Interop & Pinning** | Pinning Objects Against Relocation for FFI, DMA, and Self-Referential Async Frames | `LoomLifetimeReclaimer.sweep_stalled_pinned_threads`, `LoomLifetimeReclaimerConfig`, `ReclamationParadigm`, `loom_rec_fsm`, `loom_rec_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 9 | **Telemetry** | Reclamation Lag, Pending Retired Bytes, Pause-Time P99, Cycle-Collection Rate, Weak-Ref Clearing Counts | `LoomLifetimeReclaimer.retire_deferred`, `LoomLifetimeReclaimerTelemetry`, `loom_rec_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Multi-Stage Recycle Bin, Retention Floor & Cryptographic Erasure Chain** | Staged Entity Lifecycle Through Soft-Delete Recycle Bin with Restore Window -> Retention-Floor and Legal-Hold Verification -> KMS Key Destruction and Physical Wipe | `LoomLifetimeReclaimer.advance_retention_stage`, `LifetimeReclaimerExtension.on_crypto_shred`, `loom_rec_fsm`, `$state_rec_stalled_epoch`, `LoomLifetimeReclaimerConfig`, `StalledThreadPolicy` | `ASYNC` (`$tier2_dram`) |
| 11 | **Reference-Graph Garbage Collection with Dry-Run Planning** | Dry-Run Reachability Planning Before Blob/Weight/Artifact Sweeps to Protect Pinned Releases, Running Jobs, and Active Snapshots | `LoomLifetimeReclaimer.plan_reference_gc`, `LoomLifetimeReclaimer.advance_retention_stage`, `LoomLifetimeReclaimer.sweep_stalled_pinned_threads`, `LifetimeReclaimerExtension.on_compute_reachability`, `LoomLifetimeReclaimerConfig`, `StalledThreadPolicy` | `ASYNC` (`$tier2_dram`) |
| 12 | **Expiry Verification Sweeps Before Chain Pruning** | Confirming Dependent Snapshots/Backups/Leases Have Cleared Retention Floors Before Reclaiming Incremental Chains | `LoomLifetimeReclaimer.plan_reference_gc`, `LoomLifetimeReclaimer.advance_retention_stage`, `LifetimeReclaimerExtension.on_compute_reachability`, `LoomLifetimeReclaimerTicket`, `loom_rec_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 13 | **Active-Pin Closure Computation & Scheduled Delay Windows** | Respecting Pinned Tags, Active Sessions, and Deletion Cooldowns Across Storage, Weights, and KMS Keys | `LoomLifetimeReclaimer.advance_retention_stage`, `LoomLifetimeReclaimer.sweep_stalled_pinned_threads`, `LifetimeReclaimerExtension.on_compute_reachability`, `LoomLifetimeReclaimerConfig`, `StalledThreadPolicy`, `loom_rec_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 14 | **Automated Empty-Trash & Orphaned-Artifact Reclamation Agents** | Reaping Unattached Scratch Volumes, Stale Cache Blobs, and Dangling Namespace Objects Safely | `LoomLifetimeReclaimer.plan_reference_gc`, `LoomLifetimeReclaimerConfig`, `ReclamationParadigm`, `loom_rec_fsm`, `loom_rec_validate_spec` | `ASYNC` (`$tier2_dram`) |

### 4.4.2 Vetra Standard Library Utilities (`$std::loom::reclaimer`)

```vetra
$mod <- "$std::loom::reclaimer";

$enum: ReclamationParadigm : u16 {
    EPOCHBASEDEBR = 0,
    HAZARDPOINTERS = 1,
    REFCOUNTCYCLEGC = 2,
    STAGEDRETENTIONCHAIN = 3
};

$enum: StalledThreadPolicy : u16 {
    WAITGRACEFUL = 0,
    BOUNDRETIREBACKPRESSURE = 1,
    FORCEPINSWEEP = 2,
    ESCALATEWATCHDOG = 3
};

// Typed configuration blueprint for LoomLifetimeReclaimer (pinned in $tier2_dram)
$struct: LoomLifetimeReclaimerConfig {
    ReclamationParadigm mode;
    StalledThreadPolicy policy;
    ReclamationParadigm paradigm; // Memory/object reclamation algorithm
    bool enable_soft_delete_bin; // Move deletes to recoverable recycle bin first
    bool enforce_legal_hold_pin; // Block physical purge if legal hold active
    bool dry_run_plan_before_gc; // Require reachable-closure plan prior to sweep
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomLifetimeReclaimer
$struct: LoomLifetimeReclaimerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomLifetimeReclaimerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_rec_collecting {
    u64 global_epoch;
    u64 retired_bytes;
};
$struct: $state_rec_marking {
    u64 live_roots;
    bool dry_run;
};
$struct: $state_rec_sweeping {
    u64 freed_bytes;
    u32 held_blocked;
};
$struct: $state_rec_hold_blocked {
    u64 entity_id;
    str case_ref;
};
$struct: $state_rec_stalled_epoch {
    u32 hung_thread_id;
};

$sig: loom_rec_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomLifetimeReclaimer
$trait: LifetimeReclaimerExtension {
    // Enter quiescent-state lock-free read guard
    $fn: on_epoch_pin(u32 thread_id) -> EbrPinGuard;
    // Mark active leases, pins & snapshots
    $async $fn: on_compute_reachability(u64 scope_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[GcClosurePlan, LoomError]];
    // Destroy wrap key & zero physical blocks
    $async $fn: on_crypto_shred(u64 entity_id, u64 key_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
};

// Primary stdlib orchestrable component implementing 14 capability pillars
$class: "LoomLifetimeReclaimer" {
    $field: LoomLifetimeReclaimerConfig config;
    $field: LoomLifetimeReclaimerTelemetry metrics;
    $field: $state_rec_collecting fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[LifetimeReclaimerExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomLifetimeReclaimerConfig cfg, Option[Box[LifetimeReclaimerExtension]] ext) -> Result[LoomLifetimeReclaimer, LoomError] {
        $cslf.config = loom_rec_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Append lock-free retired object to epoch list
    $fn: retire_deferred(u64 ptr, u64 drop_fn_id) -> Result[void, LoomError];
    // [ASYNC] Verify dependent backup/lease pins before drop
    $async $fn: plan_reference_gc(bool dry_run, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[GcClosurePlan, LoomError]];
    // [ASYNC] Step Active -> RecycleBin -> FloorGate -> Purge
    $async $fn: advance_retention_stage(u64 entity_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[str, LoomError]];
    // [COMPUTE] Detect hung threads stalling global EBR epoch
    $fn: sweep_stalled_pinned_threads(u64 max_pin_ms) -> Result[$list[u32], LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomLifetimeReclaimerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomLifetimeReclaimerConfig
$fn: loom_rec_validate_spec(LoomLifetimeReclaimerConfig cfg) -> Result[LoomLifetimeReclaimerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_rec_route_hint(LoomLifetimeReclaimerConfig cfg, LoomLifetimeReclaimerTicket ticket) -> str {
    $ret $fmt("loom.rec.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomLifetimeReclaimerAttr"(
    StalledThreadPolicy policy = StalledThreadPolicy::WAITGRACEFUL,
    Duration timeout_ms = 5000,
    bool emit_audit = true
) for [Function, Routine, Class, Struct, Pipeline, StateMachine] {
    $before($ctx) {
        $ctx.assert_epoch_not_stale()?;
        $ctx.arm_deadline(timeout_ms);
    };
    $after($result) {
        $if (emit_audit) { $ctx.record_audit_ok(); };
        $ret $result;
    };
    $on_error($err) {
        $ctx.emit_error_metric(LoomError::ERR_LOOM_REC_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_rec_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_rec_collecting, $struct:$state_rec_marking, $struct:$state_rec_sweeping, $struct:$state_rec_hold_blocked, $struct:$state_rec_stalled_epoch ];
    $init: $struct:$state_rec_collecting;
    $transitions: [
        $transition: (from: $state_rec_collecting, to: $state_rec_marking, on: threshold_reached);
        $transition: (from: $state_rec_marking, to: $state_rec_sweeping, on: closure_computed);
        $transition: (from: $state_rec_sweeping, to: $state_rec_collecting, on: sweep_finished);
        $transition: (from: $state_rec_hold_blocked, to: $state_rec_sweeping, on: legal_hold_released);
        $transition: (from: $state_rec_stalled_epoch, to: $state_rec_sweeping, on: thread_unpinned);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_rec_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_rec_latch;
    $stage: pin_ebr_or_hazard_guard;
    $stage: trace_pinned_reference_closure;
    $stage: check_retention_floor_and_holds;
    $stage: crypto_erase_and_reclaim_arena;
    $route <- pin_ebr_or_hazard_guard |> trace_pinned_reference_closure |> check_retention_floor_and_holds |> crypto_erase_and_reclaim_arena;
    $on_sig(loom_rec_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_rec_ppl";
    $schedule <- "adaptive";
    $fanout <- [ tune_pause_time_p99, pace_allocation_triggers, balance_cycle_collector_cadence ];
    $join <- WaitAllQuorum;
    $route <- tune_pause_time_p99 ||> pace_allocation_triggers ||> balance_cycle_collector_cadence;
);
```

## 4.5 Dsm / Pgas / One-sided Rdma Engine (`$std::loom::dsm`)

> **Requirement Source**: `a dsm / pgas / one-sided rdma engine needs:` (Catalog Entry **#45**, **12 requirement pillars**, Archetype Error: `E10742` / `ERR_LOOM_DSM_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier1_hbm` | **Complexity**: O(1) one-sided put/get; O(1) RKey MR fence

### 4.5.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Partitioned Global Address Space** | Global Pointer/Fat-Ref Encoding NodeID + Local Offset, Affinity Queries | `LoomDsmRdmaEngine.quiet_and_flush_remote`, `DsmRdmaEngineExtension.resolve_pgas_affinity`, `LoomDsmRdmaEngineConfig`, `RdmaConsistencyModel`, `loom_dsm_fsm`, `loom_dsm_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 2 | **One-Sided RMA Primitives** | Remote Put, Remote Get, Remote Atomic CAS/Fetch-Add Without Remote CPU Involvement | `LoomDsmRdmaEngine.rma_put_or_atomic_cas`, `LoomDsmRdmaEngine.quiet_and_flush_remote`, `DsmRdmaEngineExtension.on_active_message`, `LoomDsmRdmaEngineConfig`, `RdmaConsistencyModel`, `loom_dsm_fsm` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 3 | **Memory Registration & Pinning** | NIC/RDMA Memory Regions/MR, Protection Domains, LKey/RKey Exchange, MR Caching | `LoomDsmRdmaEngine.register_pinned_mr`, `LoomDsmRdmaEngine.rma_put_or_atomic_cas`, `LoomDsmRdmaEngine.quiet_and_flush_remote`, `LoomDsmRdmaEngine.revoke_tenant_protection_domain`, `DsmRdmaEngineExtension.on_active_message`, `LoomDsmRdmaEngineConfig` | `ASYNC` (`$tier1_hbm`) |
| 4 | **Ordering & Fence Semantics** | Flush-Local, Flush-Remote, Quiet/Fence Barriers, Weak vs. Release Consistency | `LoomDsmRdmaEngine.rma_put_or_atomic_cas`, `LoomDsmRdmaEngine.quiet_and_flush_remote`, `DsmRdmaEngineExtension.on_active_message`, `DsmRdmaEngineExtension.on_link_down_fence`, `LoomDsmRdmaEngineTicket`, `loom_dsm_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 5 | **Software Cache Coherency** | Directory-Based or Lease-Based Coherency, Invalidation/Write-Back, False-Sharing Mitigation | `LoomDsmRdmaEngine.register_pinned_mr`, `LoomDsmRdmaEngine.rma_put_or_atomic_cas`, `LoomDsmRdmaEngineTicket`, `loom_dsm_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 6 | **Active Messages & RPC Offload** | Lightweight Handler Dispatch on Remote Memory Host When RMA Is Insufficient | `LoomDsmRdmaEngine.rma_put_or_atomic_cas`, `LoomDsmRdmaEngine.quiet_and_flush_remote`, `DsmRdmaEngineExtension.on_active_message`, `LoomDsmRdmaEngineConfig`, `FabricInterconnectKind`, `loom_dsm_pl::exchange_scoped_lkey_rkey` | `ASYNC` (`$tier1_hbm`) |
| 7 | **Fault & Link-Loss Handling** | RDMA Queue-Pair Error Recovery, Remote-Node Failure Fence Invalidation | `LoomDsmRdmaEngine.rma_put_or_atomic_cas`, `LoomDsmRdmaEngine.quiet_and_flush_remote`, `DsmRdmaEngineExtension.on_active_message`, `DsmRdmaEngineExtension.on_link_down_fence`, `DsmRdmaEngineExtension.resolve_pgas_affinity`, `loom_dsm_fsm` | `ASYNC` (`$tier1_hbm`) |
| 8 | **Observability** | RMA Ops/Sec, Zero-Copy Bandwidth, Remote vs. Local Access Ratio, MR Cache Hit Rate | `LoomDsmRdmaEngine.register_pinned_mr`, `LoomDsmRdmaEngine.rma_put_or_atomic_cas`, `LoomDsmRdmaEngine.quiet_and_flush_remote`, `LoomDsmRdmaEngine.revoke_tenant_protection_domain`, `DsmRdmaEngineExtension.on_active_message`, `LoomDsmRdmaEngineTelemetry` | `ASYNC` (`$tier1_hbm`) |
| 9 | **Fabric Capability Tiering & Per-Tenant Protection Domain Hygiene** | Scoring and Selecting Across PCIe, NVLink, RoCEv2, and InfiniBand Transports with Strict MR Unpin/Zeroing Between Tenant Allocations | `LoomDsmRdmaEngine.register_pinned_mr`, `LoomDsmRdmaEngine.revoke_tenant_protection_domain`, `LoomDsmRdmaEngineConfig`, `FabricInterconnectKind`, `loom_dsm_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 10 | **Multi-Node Distributed Shared Context & Sharded KV-Cache Pooling** | Pooling GPU/HBM Address Spaces Across Nodes via High-Speed Interconnects for Distributed LLM Prefix Sharing | `LoomDsmRdmaEngine.register_pinned_mr`, `DsmRdmaEngineExtension.resolve_pgas_affinity`, `loom_dsm_ppl::track_remote_vs_local_ratio`, `loom_dsm_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier1_hbm`) |
| 11 | **Topology-Aware Collective Rank Placement & NUMA Binding** | Aligning Remote Memory Registrations With NUMA Nodes and NIC PCIe Switches to Eliminate Cross-Socket Bounce | `LoomDsmRdmaEngine.register_pinned_mr`, `LoomDsmRdmaEngine.rma_put_or_atomic_cas`, `LoomDsmRdmaEngine.quiet_and_flush_remote`, `DsmRdmaEngineExtension.on_active_message`, `DsmRdmaEngineExtension.resolve_pgas_affinity`, `LoomDsmRdmaEngineTelemetry` | `ASYNC` (`$tier1_hbm`) |
| 12 | **Link-Down Quorum Fencing & Immediate Memory-Key Revocation** | Revoking Remote RDMA RKeys and Fencing Partitioned Nodes Prior to Failover Cutover | `LoomDsmRdmaEngine.rma_put_or_atomic_cas`, `LoomDsmRdmaEngine.quiet_and_flush_remote`, `DsmRdmaEngineExtension.on_active_message`, `DsmRdmaEngineExtension.on_link_down_fence`, `loom_dsm_fsm`, `$state_dsm_connected` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |

### 4.5.2 Vetra Standard Library Utilities (`$std::loom::dsm`)

```vetra
$mod <- "$std::loom::dsm";

$enum: RdmaConsistencyModel : u16 {
    RELEASECONSISTENCY = 0,
    SEQUENTIALSTRICT = 1,
    WEAKCOHERENT = 2,
    LEASEDIRECTORYSYNC = 3
};

$enum: FabricInterconnectKind : u16 {
    INFINIBANDRC = 0,
    ROCEV2 = 1,
    NVLINKSWITCH = 2,
    SHAREDMEMFALLBACK = 3
};

// Typed configuration blueprint for LoomDsmRdmaEngine (pinned in $tier1_hbm)
$struct: LoomDsmRdmaEngineConfig {
    RdmaConsistencyModel mode;
    FabricInterconnectKind policy;
    RdmaConsistencyModel consistency; // Memory visibility ordering guarantee
    FabricInterconnectKind fabric; // Physical interconnect transport
    u32 protection_domain_id; // Per-job/tenant MR protection domain
    bool enable_pooled_kv_sharding; // Share HBM context slices across peers
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomDsmRdmaEngine
$struct: LoomDsmRdmaEngineTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier1_hbm / $tier0_cache atomic slice)
$struct: LoomDsmRdmaEngineTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_dsm_unregistered {
    u32 pd_id;
};
$struct: $state_dsm_connected {
    u32 active_qps;
    f64 mr_cache_hit;
};
$struct: $state_dsm_synchronized {
    u64 quiet_seq;
};
$struct: $state_dsm_qp_error_recovery {
    u32 failed_qp;
    u32 dead_node;
};
$struct: $state_dsm_torn_down {
    bool zeroed_mrs;
};

$sig: loom_dsm_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomDsmRdmaEngine
$trait: DsmRdmaEngineExtension {
    // Dispatch lightweight remote memory RPC
    $async $fn: on_active_message(u32 src_node, Bytes handler_args, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // Invalidate RKeys & fence dead peer QPs
    $fn: on_link_down_fence(u32 dead_node_id) -> Result[void, LoomError];
    // Map global address to owning NUMA/node
    $fn: resolve_pgas_affinity(u64 fat_ptr) -> Result[u32, LoomError];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomDsmRdmaEngine" {
    $field: LoomDsmRdmaEngineConfig config;
    $field: LoomDsmRdmaEngineTelemetry metrics;
    $field: $state_dsm_unregistered fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[DsmRdmaEngineExtension]] extension;

    // Construct & pre-warm arenas ($tier1_hbm); COMPUTE validation prior to network I/O
    $fn: new(LoomDsmRdmaEngineConfig cfg, Option[Box[DsmRdmaEngineExtension]] ext) -> Result[LoomDsmRdmaEngine, LoomError] {
        $cslf.config = loom_dsm_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Pin pages & mint LKey/RKey with MR cache
    $fn: register_pinned_mr(MemSlice buf, u32 pd_id) -> Result[RdmaRegionKeys, LoomError];
    // [ASYNC] One-sided RDMA write/CAS bypassing remote CPU
    $async $fn: rma_put_or_atomic_cas(u64 global_ptr, Bytes data, bool fence, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Enforce global NIC-to-memory visibility
    $async $fn: quiet_and_flush_remote(u32 target_node, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Zero & deregister MRs between tenants
    $async $fn: revoke_tenant_protection_domain(u32 pd_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomDsmRdmaEngineTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomDsmRdmaEngineConfig
$fn: loom_dsm_validate_spec(LoomDsmRdmaEngineConfig cfg) -> Result[LoomDsmRdmaEngineConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_dsm_route_hint(LoomDsmRdmaEngineConfig cfg, LoomDsmRdmaEngineTicket ticket) -> str {
    $ret $fmt("loom.dsm.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomDsmRdmaEngineAttr"(
    FabricInterconnectKind policy = FabricInterconnectKind::INFINIBANDRC,
    Duration timeout_ms = 5000,
    bool emit_audit = true
) for [Function, Routine, Class, Struct, Pipeline, StateMachine] {
    $before($ctx) {
        $ctx.assert_epoch_not_stale()?;
        $ctx.arm_deadline(timeout_ms);
    };
    $after($result) {
        $if (emit_audit) { $ctx.record_audit_ok(); };
        $ret $result;
    };
    $on_error($err) {
        $ctx.emit_error_metric(LoomError::ERR_LOOM_DSM_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_dsm_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_dsm_unregistered, $struct:$state_dsm_connected, $struct:$state_dsm_synchronized, $struct:$state_dsm_qp_error_recovery, $struct:$state_dsm_torn_down ];
    $init: $struct:$state_dsm_unregistered;
    $transitions: [
        $transition: (from: $state_dsm_unregistered, to: $state_dsm_connected, on: mr_pinned);
        $transition: (from: $state_dsm_connected, to: $state_dsm_synchronized, on: fence_flushed);
        $transition: (from: $state_dsm_synchronized, to: $state_dsm_connected, on: op_posted);
        $transition: (from: $state_dsm_qp_error_recovery, to: $state_dsm_connected, on: rkeys_revoked);
        $transition: (from: $state_dsm_torn_down, to: $state_dsm_unregistered, on: re_pinned);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_dsm_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_dsm_latch;
    $stage: pin_numa_aligned_memory_region;
    $stage: exchange_scoped_lkey_rkey;
    $stage: post_one_sided_rma_doorbell;
    $stage: issue_quiet_fence_and_unpin_pd;
    $route <- pin_numa_aligned_memory_region |> exchange_scoped_lkey_rkey |> post_one_sided_rma_doorbell |> issue_quiet_fence_and_unpin_pd;
    $on_sig(loom_dsm_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_dsm_ppl";
    $schedule <- "adaptive";
    $fanout <- [ track_remote_vs_local_ratio, evict_cold_mr_cache, select_roce_nvlink_tier ];
    $join <- WaitAllQuorum;
    $route <- track_remote_vs_local_ratio ||> evict_cold_mr_cache ||> select_roce_nvlink_tier;
);
```

## 4.6 Concurrent-collection & Probabilistic-sketch Suite (`$std::loom::sketch`)

> **Requirement Source**: `a concurrent-collection & probabilistic-sketch suite needs:` (Catalog Entry **#46**, **12 requirement pillars**, Archetype Error: `E10743` / `ERR_LOOM_SKT_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier0_cache` | **Complexity**: O(1) lock-free lookup/sketch; O(log N) Merkle proof

### 4.6.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Lock-Free & Concurrent Maps/Sets** | Sharded DashMap, Lock-Free Hash Table, Concurrent SkipList, Concurrent B-Tree/ART | `LoomConcurrentSketchSuite.upsert_concurrent`, `LoomConcurrentSketchSuite.check_ipam_cidr_interval`, `LoomConcurrentSketchSuite.prove_merkle_consistency`, `loom_skt_ppl::monitor_probe_collision_depth`, `loom_skt_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 2 | **Wait-Free & Bounded Containers** | Single-Writer/Multi-Reader Flat Maps, Copy-on-Write/Left-Right Double-Buffered Tables | `LoomConcurrentSketchSuite.upsert_concurrent`, `LoomConcurrentSketchSuiteConfig`, `ConcurrentMapKind`, `loom_skt_fsm`, `loom_skt_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 3 | **Probabilistic Membership & Cardinality** | Bloom Filter, Cuckoo Filter, Quotient Filter, HyperLogLog, Theta Sketch | `LoomConcurrentSketchSuite.record_sketch_observation`, `ConcurrentSketchSuiteExtension.on_cardinality_overflow`, `LoomConcurrentSketchSuiteTelemetry`, `loom_skt_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 4 | **Frequency & Quantile Sketches** | Count-Min Sketch, Heavy-Hitter/Space-Saving, T-Digest, DDSketch, HDR Histogram | `LoomConcurrentSketchSuite.record_sketch_observation`, `LoomConcurrentSketchSuiteConfig`, `ConcurrentMapKind`, `loom_skt_fsm`, `loom_skt_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 5 | **Memory & Reclamation Integration** | Backed by EBR/Hazard Pointers, Intrusive Node Variants, Custom Allocator Support | `LoomConcurrentSketchSuite.upsert_concurrent`, `LoomConcurrentSketchSuiteConfig`, `ConcurrentMapKind`, `loom_skt_fsm`, `loom_skt_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 6 | **Iteration & Snapshot Semantics** | Weakly-Consistent Lock-Free Iterators vs. Point-in-Time MVCC Snapshots | `LoomConcurrentSketchSuite.upsert_concurrent`, `LoomConcurrentSketchSuiteConfig`, `ConcurrentMapKind`, `loom_skt_fsm`, `loom_skt_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 7 | **Resizing & Rehashing Discipline** | Incremental/Cooperative Lock-Free Resizing Without Stop-the-World Pauses | `LoomConcurrentSketchSuite.upsert_concurrent`, `LoomConcurrentSketchSuiteConfig`, `ConcurrentMapKind`, `loom_skt_fsm`, `loom_skt_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 8 | **Observability** | Load Factor, Collision/Probe Depth, Sketch Error Bounds, Resize Frequency | `LoomConcurrentSketchSuite.upsert_concurrent`, `LoomConcurrentSketchSuite.record_sketch_observation`, `LoomConcurrentSketchSuiteTelemetry`, `loom_skt_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 9 | **RFC-6962 Transparency Merkle Logs & Contention-Split Hot-Slot Counters** | Append-Only Hash-Chained Merkle Logs Supporting Logarithmic Inclusion and Consistency Proofs Alongside Sharded Hot-Slot Atomic Rate Counters | `LoomConcurrentSketchSuite.prove_merkle_consistency`, `ConcurrentSketchSuiteExtension.verify_inclusion_oracle`, `LoomConcurrentSketchSuiteTelemetry`, `loom_skt_ppl::auto_rotate_cardinality_sketches`, `loom_skt_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 10 | **Sliding-Window Cardinality Caps & Telemetry Series Limiters** | Enforcing Bounded Label Cardinality via Approximate Distinct-Counting Sketches to Defeat Metric-Explosion DoS | `LoomConcurrentSketchSuite.record_sketch_observation`, `ConcurrentSketchSuiteExtension.on_cardinality_overflow`, `LoomConcurrentSketchSuiteConfig`, `ProbabilisticSketchKind`, `LoomConcurrentSketchSuiteTelemetry`, `loom_skt_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 11 | **Compact IPAM Interval Trees & Conflict-Detection Sets** | Sub-Millisecond CIDR Overlap Checks and Free-Range Allocators for Virtual Network Management | `LoomConcurrentSketchSuite.upsert_concurrent`, `LoomConcurrentSketchSuite.check_ipam_cidr_interval`, `LoomConcurrentSketchSuiteConfig`, `ConcurrentMapKind`, `loom_skt_fsm`, `loom_skt_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 12 | **Content-Defined Dedup Hash Indexes & Signature Bloom Filters** | Fast Local Rejection of Known-Revoked Credentials and Already-Stored Backup Chunks | `LoomConcurrentSketchSuite.prove_merkle_consistency`, `@LoomConcurrentSketchSuiteAttr`, `loom_skt_validate_spec` | `ASYNC` (`$tier0_cache`) |

### 4.6.2 Vetra Standard Library Utilities (`$std::loom::sketch`)

```vetra
$mod <- "$std::loom::sketch";

$enum: ConcurrentMapKind : u16 {
    SHARDEDDASHMAP = 0,
    WAITFREELEFTRIGHT = 1,
    CONCURRENTSKIPLIST = 2,
    LOCKFREEARTTREE = 3
};

$enum: ProbabilisticSketchKind : u16 {
    CUCKOOFILTER = 0,
    HYPERLOGLOG = 1,
    COUNTMINHEAVYHITTER = 2,
    TDDDSQUANTILE = 3
};

// Typed configuration blueprint for LoomConcurrentSketchSuite (pinned in $tier0_cache)
$struct: LoomConcurrentSketchSuiteConfig {
    ConcurrentMapKind mode;
    ProbabilisticSketchKind policy;
    ConcurrentMapKind map_kind; // Non-blocking concurrent map topology
    ProbabilisticSketchKind sketch_kind; // Bounded-memory streaming sketch family
    u64 cardinality_cap; // Max unique label series before rejecting metric DoS
    bool enable_rfc6962_merkle; // Maintain append-only verifiable Merkle log
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomConcurrentSketchSuite
$struct: LoomConcurrentSketchSuiteTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier0_cache / $tier0_cache atomic slice)
$struct: LoomConcurrentSketchSuiteTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_skt_active {
    u64 items;
    f64 load_factor;
};
$struct: $state_skt_incremental_rehash {
    u64 bucket_cursor;
};
$struct: $state_skt_sketch_capped {
    u64 rejected_series;
};
$struct: $state_skt_snapshot_frozen {
    u64 mvcc_seq;
};
$struct: $state_skt_compacted {
    u64 merkle_root_size;
};

$sig: loom_skt_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomConcurrentSketchSuite
$trait: ConcurrentSketchSuiteExtension {
    // Decide drop vs. rollup on label explosion
    $fn: on_cardinality_overflow(str label_name, u64 est_distinct) -> bool;
    // Pure cryptographic Merkle path verification
    $fn: verify_inclusion_oracle(Bytes leaf, &MerkleProof proof) -> bool;
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomConcurrentSketchSuite" {
    $field: LoomConcurrentSketchSuiteConfig config;
    $field: LoomConcurrentSketchSuiteTelemetry metrics;
    $field: $state_skt_active fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ConcurrentSketchSuiteExtension]] extension;

    // Construct & pre-warm arenas ($tier0_cache); COMPUTE validation prior to network I/O
    $fn: new(LoomConcurrentSketchSuiteConfig cfg, Option[Box[ConcurrentSketchSuiteExtension]] ext) -> Result[LoomConcurrentSketchSuite, LoomError] {
        $cslf.config = loom_skt_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Lock-free CAS insert with incremental resize
    $fn: upsert_concurrent(Bytes k, Bytes v) -> Result[Option[Bytes], LoomError];
    // [COMPUTE] Sub-ms interval tree CIDR overlap test
    $fn: check_ipam_cidr_interval(u128 prefix_start, u8 mask_len) -> Result[bool, LoomError];
    // [COMPUTE] Track HLL cardinality & DDSketch P99
    $fn: record_sketch_observation(str metric, f64 val, u64 hll_key) -> Result[bool, LoomError];
    // [COMPUTE] Emit logarithmic RFC-6962 tree proof
    $fn: prove_merkle_consistency(u64 old_size, u64 new_size) -> Result[MerkleConsistencyProof, LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomConcurrentSketchSuiteTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomConcurrentSketchSuiteConfig
$fn: loom_skt_validate_spec(LoomConcurrentSketchSuiteConfig cfg) -> Result[LoomConcurrentSketchSuiteConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_skt_route_hint(LoomConcurrentSketchSuiteConfig cfg, LoomConcurrentSketchSuiteTicket ticket) -> str {
    $ret $fmt("loom.skt.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomConcurrentSketchSuiteAttr"(
    ProbabilisticSketchKind policy = ProbabilisticSketchKind::CUCKOOFILTER,
    Duration timeout_ms = 5000,
    bool emit_audit = true
) for [Function, Routine, Class, Struct, Pipeline, StateMachine] {
    $before($ctx) {
        $ctx.assert_epoch_not_stale()?;
        $ctx.arm_deadline(timeout_ms);
    };
    $after($result) {
        $if (emit_audit) { $ctx.record_audit_ok(); };
        $ret $result;
    };
    $on_error($err) {
        $ctx.emit_error_metric(LoomError::ERR_LOOM_SKT_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_skt_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_skt_active, $struct:$state_skt_incremental_rehash, $struct:$state_skt_sketch_capped, $struct:$state_skt_snapshot_frozen, $struct:$state_skt_compacted ];
    $init: $struct:$state_skt_active;
    $transitions: [
        $transition: (from: $state_skt_active, to: $state_skt_incremental_rehash, on: resize_threshold);
        $transition: (from: $state_skt_incremental_rehash, to: $state_skt_active, on: rehash_finished);
        $transition: (from: $state_skt_sketch_capped, to: $state_skt_active, on: window_rotated);
        $transition: (from: $state_skt_snapshot_frozen, to: $state_skt_active, on: reader_released);
        $transition: (from: $state_skt_compacted, to: $state_skt_active, on: appended);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_skt_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_skt_latch;
    $stage: hash_with_ebr_pin_guard;
    $stage: update_hot_slot_or_left_right;
    $stage: merge_hll_tdigest_quantile;
    $stage: append_rfc6962_merkle_node;
    $route <- hash_with_ebr_pin_guard |> update_hot_slot_or_left_right |> merge_hll_tdigest_quantile |> append_rfc6962_merkle_node;
    $on_sig(loom_skt_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_skt_ppl";
    $schedule <- "adaptive";
    $fanout <- [ monitor_probe_collision_depth, tune_hll_precision_bits, auto_rotate_cardinality_sketches ];
    $join <- WaitAllQuorum;
    $route <- monitor_probe_collision_depth ||> tune_hll_precision_bits ||> auto_rotate_cardinality_sketches;
);
```

## 4.7 Power / Thermal / Energy Governor (`$std::loom::power`)

> **Requirement Source**: `a power / thermal / energy governor needs:` (Catalog Entry **#50**, **11 requirement pillars**, Archetype Error: `E10744` / `ERR_LOOM_PWR_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: no (host) | **Arena Tier**: `$tier0_cache` | **Complexity**: O(1) sensor poll; O(W) energy-proportional pack

### 4.7.1 Requirement Pillar Traceability & Utility Coverage (11 / 11)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Hardware Telemetry & Sensors** | CPU/GPU/NIC Power Draw in Watts, Die/Ambient Temp, Battery/UPS State, RAPL Energy Counters | `LoomPowerThermalGovernor.sample_rapl_gpu_sensors`, `LoomPowerThermalGovernor.pack_cores_power_gate_idle`, `PowerThermalGovernorExtension.on_ups_battery_low`, `loom_pwr_fsm`, `$state_pwr_nominal`, `LoomPowerThermalGovernorTelemetry` | `ASYNC` (`$tier0_cache`) |
| 2 | **Frequency & Sleep-State Control** | DVFS/P-State Hints, Idle C-State Depth, Spin-vs-Park Tradeoff Under Power Caps | `LoomPowerThermalGovernor.pack_cores_power_gate_idle`, `loom_pwr_fsm`, `$state_pwr_throttling`, `loom_pwr_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 3 | **Thermal & TDP Envelopes** | Soft-Throttle Warnings, Hard-TDP Caps, Asymmetric Core Shedding/P-Core to E-Core Migration | `LoomPowerThermalGovernor.recompute_thermal_cap_level`, `PowerThermalGovernorExtension.on_thermal_runaway`, `PowerThermalGovernorExtension.publish_capability_derate`, `LoomPowerThermalGovernorConfig`, `EmergencyPowerState`, `LoomPowerThermalGovernorTelemetry` | `ASYNC` (`$tier0_cache`) |
| 4 | **Energy-Proportional Scheduling** | Pack Work onto Fewer Cores/Nodes to Power-Gate Idle Hardware During Low Load | `LoomPowerThermalGovernor.pack_cores_power_gate_idle`, `LoomPowerThermalGovernorConfig`, `PowerScalingPolicy`, `loom_pwr_fsm`, `loom_pwr_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 5 | **Carbon & Cost-Aware Shifting** | Defer Batch/Non-Urgent Jobs to Off-Peak or Low-Carbon Windows via Scheduler Integration | `LoomPowerThermalGovernor.recompute_thermal_cap_level`, `LoomPowerThermalGovernor.shift_carbon_batch_window`, `PowerThermalGovernorExtension.publish_capability_derate`, `LoomPowerThermalGovernorConfig`, `EmergencyPowerState`, `loom_pwr_pl::poll_rapl_dcgm_ups_sensors` | `ASYNC` (`$tier0_cache`) |
| 6 | **Safety & Emergency Interlocks** | Immediate Graceful Drain/Checkpoint on Thermal Runaway or UPS-Low Signal | `LoomPowerThermalGovernor.recompute_thermal_cap_level`, `PowerThermalGovernorExtension.on_thermal_runaway`, `PowerThermalGovernorExtension.on_ups_battery_low`, `PowerThermalGovernorExtension.publish_capability_derate`, `loom_pwr_fsm`, `$state_pwr_nominal` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 7 | **Observability** | Joules per Request/Task, Performance-per-Watt, Throttle Duration, Thermal Headroom | `LoomPowerThermalGovernor.recompute_thermal_cap_level`, `PowerThermalGovernorExtension.on_thermal_runaway`, `PowerThermalGovernorExtension.publish_capability_derate`, `LoomPowerThermalGovernorConfig`, `EmergencyPowerState`, `LoomPowerThermalGovernorTelemetry` | `ASYNC` (`$tier0_cache`) |
| 8 | **Thermal/Power Throttling Feedback into Dynamic Capability Indexing** | Live Feeding of Hardware TDP/Thermal Derating Events into the Scheduler's Unified Capability Score and Placement Filters | `LoomPowerThermalGovernor.recompute_thermal_cap_level`, `LoomPowerThermalGovernor.pack_cores_power_gate_idle`, `PowerThermalGovernorExtension.on_thermal_runaway`, `PowerThermalGovernorExtension.publish_capability_derate`, `LoomPowerThermalGovernorConfig`, `EmergencyPowerState` | `ASYNC` (`$tier0_cache`) |
| 9 | **GPU/CPU Telemetry-Driven Power Capping & Dynamic Level De-Rating** | Integrating Real-Time Wattage, Thermal Margin, and Fan/Coolant Alerts Directly Into Compute Capability Advertisements | `LoomPowerThermalGovernor.recompute_thermal_cap_level`, `LoomPowerThermalGovernor.pack_cores_power_gate_idle`, `PowerThermalGovernorExtension.on_thermal_runaway`, `PowerThermalGovernorExtension.publish_capability_derate`, `LoomPowerThermalGovernorTelemetry`, `loom_pwr_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 10 | **Thermal-Runaway Pre-Emptive Checkpoint & Workload Migration** | Triggering Graceful Checkpoint-and-Handoff Evacuations Before Hardware Hits Critical Thermal Shutdown Thresholds | `LoomPowerThermalGovernor.recompute_thermal_cap_level`, `PowerThermalGovernorExtension.on_thermal_runaway`, `PowerThermalGovernorExtension.publish_capability_derate`, `loom_pwr_fsm`, `$state_pwr_ups_quiesce`, `LoomPowerThermalGovernorConfig` | `ASYNC` (`$tier0_cache`) |
| 11 | **Battery/UPS Grace Drain & Clean Storage Quiescence Interlocks** | Transitioning Storage and DB Nodes into Sync-Only Read-Only Modes Upon Loss of Grid Power Continuity | `LoomPowerThermalGovernor.sample_rapl_gpu_sensors`, `LoomPowerThermalGovernor.pack_cores_power_gate_idle`, `PowerThermalGovernorExtension.on_ups_battery_low`, `loom_pwr_fsm`, `$state_pwr_nominal`, `PowerScalingPolicy` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |

### 4.7.2 Vetra Standard Library Utilities (`$std::loom::power`)

```vetra
$mod <- "$std::loom::power";

$enum: PowerScalingPolicy : u16 {
    PERFORMANCEMAX = 0,
    ENERGYPROPORTIONALPACK = 1,
    THERMALTDPCAPPED = 2,
    CARBONOFFPEAKDEFER = 3
};

$enum: EmergencyPowerState : u16 {
    GRIDNOMINAL = 0,
    THERMALSOFTWARN = 1,
    THERMALRUNAWAYEVACUATE = 2,
    UPSBATTERYQUIESCE = 3
};

// Typed configuration blueprint for LoomPowerThermalGovernor (pinned in $tier0_cache)
$struct: LoomPowerThermalGovernorConfig {
    PowerScalingPolicy mode;
    EmergencyPowerState policy;
    PowerScalingPolicy policy; // DVFS P-state & core packing policy
    EmergencyPowerState state; // Current thermal/UPS safety regime
    u32 tdp_cap_watts; // Enforced package power ceiling
    f64 die_temp_critical_c; // Threshold triggering pre-emptive checkpoint drain
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomPowerThermalGovernor
$struct: LoomPowerThermalGovernorTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier0_cache / $tier0_cache atomic slice)
$struct: LoomPowerThermalGovernorTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_pwr_nominal {
    u32 watts;
    f64 temp_c;
};
$struct: $state_pwr_throttling {
    u32 capped_watts;
    u8 derated_level;
};
$struct: $state_pwr_emergency_drain {
    bool checkpoints_triggered;
    bool fsynced;
};
$struct: $state_pwr_power_gated_idle {
    u32 parked_cores;
    u32 cstate_depth;
};
$struct: $state_pwr_ups_quiesce {
    bool read_only_fs;
    u64 battery_rem_s;
};

$sig: loom_pwr_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomPowerThermalGovernor
$trait: PowerThermalGovernorExtension {
    // Trigger emergency checkpoint & handoff
    $async $fn: on_thermal_runaway(f64 temp_c, u32 dev_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Force storage WAL fsync & read-only drain
    $async $fn: on_ups_battery_low(u64 hold_sec, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Notify scheduler of thermal throttling
    $fn: publish_capability_derate(u8 new_level) -> void;
};

// Primary stdlib orchestrable component implementing 11 capability pillars
$class: "LoomPowerThermalGovernor" {
    $field: LoomPowerThermalGovernorConfig config;
    $field: LoomPowerThermalGovernorTelemetry metrics;
    $field: $state_pwr_nominal fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[PowerThermalGovernorExtension]] extension;

    // Construct & pre-warm arenas ($tier0_cache); COMPUTE validation prior to network I/O
    $fn: new(LoomPowerThermalGovernorConfig cfg, Option[Box[PowerThermalGovernorExtension]] ext) -> Result[LoomPowerThermalGovernor, LoomError] {
        $cslf.config = loom_pwr_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Read CPU RAPL + GPU watts & die temps
    $fn: sample_rapl_gpu_sensors() -> Result[EnergyTelemetry, LoomError];
    // [COMPUTE] Adjust 0-255 scheduler score dynamically
    $fn: recompute_thermal_cap_level(u8 base_level, f64 headroom_c) -> u8;
    // [ASYNC] Consolidate load onto P/E cores safely
    $async $fn: pack_cores_power_gate_idle(u32 target_active_cores, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Defer non-urgent jobs to low-carbon slot
    $async $fn: shift_carbon_batch_window(u64 job_id, u64 defer_until_utc, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomPowerThermalGovernorTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomPowerThermalGovernorConfig
$fn: loom_pwr_validate_spec(LoomPowerThermalGovernorConfig cfg) -> Result[LoomPowerThermalGovernorConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_pwr_route_hint(LoomPowerThermalGovernorConfig cfg, LoomPowerThermalGovernorTicket ticket) -> str {
    $ret $fmt("loom.pwr.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomPowerThermalGovernorAttr"(
    EmergencyPowerState policy = EmergencyPowerState::GRIDNOMINAL,
    Duration timeout_ms = 5000,
    bool emit_audit = true
) for [Function, Routine, Class, Struct, Pipeline, StateMachine] {
    $before($ctx) {
        $ctx.assert_epoch_not_stale()?;
        $ctx.arm_deadline(timeout_ms);
    };
    $after($result) {
        $if (emit_audit) { $ctx.record_audit_ok(); };
        $ret $result;
    };
    $on_error($err) {
        $ctx.emit_error_metric(LoomError::ERR_LOOM_PWR_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_pwr_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_pwr_nominal, $struct:$state_pwr_throttling, $struct:$state_pwr_emergency_drain, $struct:$state_pwr_power_gated_idle, $struct:$state_pwr_ups_quiesce ];
    $init: $struct:$state_pwr_nominal;
    $transitions: [
        $transition: (from: $state_pwr_nominal, to: $state_pwr_throttling, on: soft_thermal_warn);
        $transition: (from: $state_pwr_throttling, to: $state_pwr_emergency_drain, on: runaway_critical);
        $transition: (from: $state_pwr_emergency_drain, to: $state_pwr_nominal, on: cooled_or_grid_ok);
        $transition: (from: $state_pwr_power_gated_idle, to: $state_pwr_nominal, on: demand_burst);
        $transition: (from: $state_pwr_ups_quiesce, to: $state_pwr_nominal, on: ac_restored);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_pwr_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_pwr_latch;
    $stage: poll_rapl_dcgm_ups_sensors;
    $stage: eval_tdp_and_thermal_envelope;
    $stage: adjust_dvfs_and_scheduler_level;
    $stage: trigger_runaway_checkpoint_drain;
    $route <- poll_rapl_dcgm_ups_sensors |> eval_tdp_and_thermal_envelope |> adjust_dvfs_and_scheduler_level |> trigger_runaway_checkpoint_drain;
    $on_sig(loom_pwr_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_pwr_ppl";
    $schedule <- "adaptive";
    $fanout <- [ compute_joules_per_task, learn_thermal_time_constants, optimize_perf_per_watt ];
    $join <- WaitAllQuorum;
    $route <- compute_joules_per_task ||> learn_thermal_time_constants ||> optimize_perf_per_watt;
);
```

