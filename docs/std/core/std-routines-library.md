# STANDARD MULTI-SCALE ROUTINES, MICROPROCESSOR PIPELINES & TRAFFIC-CONTROLLER LIBRARY ($std::routines)

- **NOTE**: This specification defines the complete Standard Multi-Scale Routines, Pipelined Workers & Traffic-Controller Library (`$std::routines`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.routines" get .` or `$import: $std::routines;`).
- **NOTE**: Every container, buffer, pipeline (`$pl` / `$pipeline` — including complicated/switchable topologies backed by `$std::flowchart` in `std-flowchart-library.md`), state machine (`$stmac`), struct (`$struct`), function/routine (`$fn`/`$routine`/`$micro_routine`/`$nano_routine`/`$pico_routine`), and class (`$cls`/`$obj`) exported by `$std::routines` implements the **`$@` Python-style decorator & capability-attachment protocol**, allowing developers to attach them directly atop definitions or usage sites via `$@`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_...`.
- **Interrupt & Bottom-Half Bridge**: Hardware top-half ISRs (`IrqReturn::WakeBottomHalf`) defer execution onto `$routine` / `$micro_routine` / `$nano_routine` `$worker_pool` queues (`ThreadedIrqWorker`) governed by `$tc` watermark backpressure and `$rob` `$flush` squashing via [`$std::interrupts`](../systems/std-interrupts-library.md).

---

# 1. ARCHITECTURE, `$default` REGISTRATION & SUB-NAMESPACE LAYOUT

`$std::routines` bridges Go-inspired M:N lightweight concurrency with microprocessor-grade serial/parallel pipelines and hardware-aware `$traffic_controller` (`$tc`) work-stealing orchestration under the four-tier **H-T-W-R** execution hierarchy:

```text
+---------------------------------------------------------------------------------------------------+
| Tier 4: $hyperthread / $thread   (Physical SMT siblings H + OS Kernel Threads T)                  |
|   +-------------------------------------------------------------------------------------------+   |
|   | Tier 3: $routine             (2 KB - 8 KB growable split-stack M:N green routines)        |   |
|   | Tier 2: $micro_routine/$mrtn (128 B - 512 B compiler-lowered stackless $struct/$tny-ptr)  |   |
|   | Tier 1: $nano_routine/$nrtn  (0 B stack; GPR/SIMD register-resident $p0 quanta)           |   |
|   | Tier 0: $pico_routine/$warp  (Masked AVX-512/SVE2 vector lanes k0-k7 / GPU SIMT warps)    |   |
|   +-------------------------------------------------------------------------------------------+   |
| Governed by: $tc (Chase-Lev Steal + $p0/$p1/$p2 Queues + Watermark Backpressure) & $pl ($rob)     |
+---------------------------------------------------------------------------------------------------+
```

## 1. Sub-Namespace Layout Inside `$std::routines`
| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::routines::scale`** | Multi-scale routine descriptors & schedulers (`$hyperthread`, `$thread`, `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`) | GPR/SIMD Regs + `$tier0_cache` + `$tier2_dram` |
| **`$std::routines::chan`** | Rendezvous (`cap: 0`), bounded Vyukov MPMC ring (`cap: N`), `$p0/$p1/$p2` priority channels, `$select` multiplexer | `$vmem.$tier0_cache` |
| **`$std::routines::pipeline`** | Unpipelined (`none`), Serial In-Order (`IF/ID/EX/MEM/WB` + `$latch` + `$forward`/`$stall`/`$flush`), Parallel Superscalar (`W`-wide + `$rob`) | `$tier0_cache` / Register Latches |
| **`$std::routines::workers`** | `$worker_pool` H-T-W-R M:N:K topology, `ChaseLevWorkStealingDeque`, `RoutineWaitGroup`, `$par_for` scatter/gather | L1/L2 Per-SMT Cache + `$tier2_dram` |
| **`$std::routines::tc`** | `TrafficControllerGovernor` (`$tc`), watermark backpressure, dynamic worker autoscaling, SMT sibling steal ordering | Lock-Free Shared Control Slab |
| **`$std::routines::attach`** | `$@` Python-style decorator descriptors, `$wrap($target)` / `$preserve_meta`, container/pipeline/FSM attachment adapters | Zero-Cost Monomorphized |

## 2. `$default` Standard Library Ingestion & Implicit Prelude Resolution
- Because `$std::routines` ships inside the embedded `$default` standard library:
  1. Explicit `$default` import works without filesystem lookup or package manifests.
  2. When referencing `$std::routines` exports directly in **`$@` decorators** atop definitions or usages, the compiler auto-resolves unqualified `$std::routines` symbols from the `$default` prelude unless shadowed locally.

```vetra
# Wildcard ingestion from the $default standard library
at $env:$path::$default <- "std.routines" get .

# Selective submodule ingestion with aliases
at $env:$path::$default <- "std.routines.pipeline" get { "ParallelSuperscalarPipeline", "SerialPipelineController" }
at $env:$path::$default <- "std.routines.tc" get "TrafficControllerGovernor" alias "TcGov"
```

---

# 2. CORE ENUMERATIONS (`$enum`)

```vetra
$enum: RoutineTier {
    Hyperthread,       # Tier 4: Hardware SMT sibling thread
    Thread,            # Tier 4: OS kernel worker thread
    LanguageRoutine,   # Tier 3: 2-8 KB growable stack M:N routine ($routine)
    MicroRoutine,      # Tier 2: 128-512 B stackless $tny-ptr FSM ($micro_routine)
    NanoRoutine,       # Tier 1: 0 B stack register-resident quantum ($nano_routine)
    PicoWarpRoutine    # Tier 0: Predicated SIMD vector lane / SIMT warp ($pico_routine)
}

$enum: PipelineMode {
    None,                 # Unpipelined monolithic execution (item N+1 waits for N)
    SerialInOrder,        # K-stage scalar in-order latched pipeline (IF->ID->EX->MEM->WB)
    ParallelSuperscalar   # W-wide out-of-order multi-issue lanes retired via $rob
}

$enum: ExecutionModel {
    SISE,   # Single Instruction, Single Execution
    SIME,   # Single Instruction, Multiple Execution (SIMD / Warp lockstep)
    MISE,   # Multiple Instruction, Single Execution (TMR / Voted redundant commit)
    MIME    # Multiple Instruction, Multiple Execution (Concurrent divergent pools)
}

$enum: HazardKind {
    None,
    RAW,             # Read-After-Write true dependency (resolvable via $forward)
    WAR,             # Write-After-Read anti-dependency
    WAW,             # Write-After-Write output dependency
    Structural,      # Execution port or worker queue contention ($stall)
    ControlBranch    # Mispredicted branch target ($flush + ROB squash)
}

$enum: StealTopology {
    SmtSiblingFirst,   # Victim order: SMT sibling H (L1/L2) -> same-socket core (L3) -> global -> NUMA
    L3SocketFirst,
    GlobalOverflow,
    NumaAware
}

$enum: TcPriorityTier {
    P0CriticalNano,    # Bypass ring for $nano_routine & hazard recovery
    P1NetpollerMicro,  # Async I/O readiness & $micro_routine continuation wakes
    P2BulkRoutine      # General $routine & $par_for background worker pools
}

$enum: BackpressureAction {
    InjectStall,       # Freeze IF/ID latches with NOP bubble ($stall)
    ForwardBypass,     # Route ALU/MEM result across $latch ($forward)
    FlushSpeculative,  # Squash in-flight $rob entries ($flush)
    AutoscaleWorkers,  # Expand active workers in $worker_pool
    ShedIngress        # Shed or reject ingress connections at $high_watermark
}

$enum: AttachTargetKind {
    Container,
    Struct,
    Class,
    Function,
    Pipeline,
    StateMachine,
    BlockUsage
}
```

---

# 3. HARDWARE-ALIGNED DESCRIPTORS & CONTROL STRUCTS (`$struct`)

All structs below can also be applied directly via `$@` atop user `$struct` or `$cls` definitions to mix in zero-overhead scheduling, latch, or telemetry headers.

```vetra
$struct: HyperthreadContext {
    $physical_core_id: uint16;
    $smt_sibling_id: uint16;
    $numa_node: uint8;
    $l2_cache_kb: uint32;
    $pinned_affinity: bool;
}

$struct: WorkerThreadBinding {
    $worker_id: uint32;
    $os_thread_id: uint64;
    $ht_ctx: HyperthreadContext;
    $local_dq_ptr: uint64;
    $is_spinning: bool;
}

$struct: LanguageRoutineDescriptor {
    $routine_id: uint64;
    $tier: RoutineTier;
    $stack_base: uint64;
    $stack_guard: uint64;
    $stack_bytes: uint32;
    $preempt_safe: bool;
    $assigned_worker: uint32;
}

$struct: MicroRoutineFrame {
    $frame_tny_ptr: $tny-ptr;
    $continuation_state: uint16;
    $wake_channel_id: uint64;
    $slab_page_id: uint32;
    $payload_bytes: Arr[uint8:256];
}

$struct: NanoRegQuantum {
    $quantum_id: uint64;
    $gpr_window: Arr[uint64:8];
    $lane_mask: uint32;
    $priority: TcPriorityTier;
    $opcode_tag: uint16;
}

$struct: PicoWarpMaskFrame {
    $warp_id: uint32;
    $predicate_mask: uint64;   # Maps to AVX-512 k0-k7 / SVE2 P0-P15
    $vector_width: uint16;
}

$struct: StageLatchIfId {
    $epoch: uint32;
    $pc: uint64;
    $instr_word: uint64;
    $pred_taken: bool;
    $valid: bool;
    $bubble_nop: bool;
}

$struct: StageLatchIdEx {
    $epoch: uint32;
    $rob_idx: uint16;
    $rs1_tag: uint16;
    $rs2_tag: uint16;
    $rd_tag: uint16;
    $op_a: uint64;
    $op_b: uint64;
    $valid: bool;
}

$struct: StageLatchExMem {
    $epoch: uint32;
    $rob_idx: uint16;
    $alu_result: uint64;
    $mem_addr: uint64;
    $rd_tag: uint16;
    $branch_taken: bool;
    $valid: bool;
}

$struct: StageLatchMemWb {
    $epoch: uint32;
    $rob_idx: uint16;
    $writeback_val: uint64;
    $rd_tag: uint16;
    $fault_raised: bool;
    $valid: bool;
}

$struct: ForwardingBypassBus {
    $src_stage: string;
    $dst_stage: string;
    $reg_tag: uint16;
    $forwarded_value: uint64;
    $active_this_cycle: bool;
}

$struct: HazardStallSignal {
    $hazard: HazardKind;
    $stalled_stage_mask: uint8;
    $stall_cycles: uint16;
    $flush_required: bool;
}

$struct: RobReorderEntry {
    $rob_idx: uint16;
    $epoch: uint32;
    $completed: bool;
    $speculative: bool;
    $exception_bit: bool;
    $result_word: uint64;
}

$struct: TrafficControllerPolicy {
    $name: string;
    $high_watermark_pct: uint8;
    $low_watermark_pct: uint8;
    $steal_topology: StealTopology;
    $max_autoscale_workers: uint16;
    $preempt_quantum_us: uint32;
}

$struct: ElasticComputeMemPolicy {
    $keep_vmem_logical_invariant: bool;
    $anti_cpufull_wm_pct: uint8;
    $anti_gpufull_wm_pct: uint8;
    $anti_oom_spill_to_storage: bool;
    $allow_cpu_gpu_compute_offload: bool;
}

$struct: HeteroCoExecMeshPolicy {
    $cpu_weight_pct: uint8;
    $gpu_weight_pct: uint8;
    $mpu_npu_weight_pct: uint8;
    $barrier_free_cross_fetch: bool;
    $allow_cross_tier_vmem_read: bool;
}

$struct: SaturationTelemetrySnapshot {
    $cpu_util_pct: uint8;
    $gpu_util_pct: uint8;
    $vram_util_pct: uint8;
    $dram_util_pct: uint8;
    $storage_spill_bytes: uint64;
    $rerouted_compute_ops: uint64;
}

$struct: TcWatermarkMetrics {
    $p0_depth: uint32;
    $p1_depth: uint32;
    $p2_depth: uint32;
    $steal_success_count: uint64;
    $stall_cycles_total: uint64;
    $flush_count_total: uint64;
    $ipc_x100: uint32;
}

$struct: WorkerStealStats {
    $local_pops: uint64;
    $smt_sibling_steals: uint64;
    $l3_core_steals: uint64;
    $global_steals: uint64;
}

$struct: BulkTaskBatchHeader {
    $batch_id: uint64;
    $item_count: uint64;
    $chunk_grain: uint32;
    $exec_model: ExecutionModel;
    $pipe_mode: PipelineMode;
    $tier: RoutineTier;
}

$struct: AttachmentDescriptor {
    $decorator_name: string;
    $target_kind: AttachTargetKind;
    $wrap_order: uint16;
    $preserve_meta: bool;
    $zero_cost_inline: bool;
}

# Reusable Decorator Meta Method Signature ($wrap):
$fn:"$default_wrap_identity"[T](T target) -> T {
    $ret target;
}
```

---

# 4. CONCURRENT CONTAINERS, CHANNELS, LATCHES & REORDER BUFFERS

Every container below can be instantiated directly OR attached via `$@` above any user `$arr`, `$buf`, `$list`, `$queue`, `$dict`, `$struct`, or `$cls` to upgrade it transparently into a lock-free concurrent or pipelined structure:

| Container | Algorithm & Backing Memory | Concurrency Guarantee | Attachable Via `$@` To |
| :--- | :--- | :--- | :--- |
| **`UnbufferedRendezvousChan[T]`** | Direct atomic waiter handoff | Zero-buffer synchronous park/wake (`$routine`/`$micro_routine`) | `$fn`, `$routine`, `$queue`, `$struct` |
| **`BoundedMpmcChanRing[T]`** | Sequence-stamped Vyukov MPMC ring in `$vmem` | `O(1)` wait-free multi-producer / multi-consumer | `$buf`, `$queue`, `$list`, `$cls`, `$fn` |
| **`PriorityTieredChan[T]`** | Tri-lane `$p0/$p1/$p2` MPMC rings | `$nano_routine` bypasses bulk items with bounded tail latency | `$tc`, `$pl`, `$worker_pool`, `$cls` |
| **`ChaseLevWorkStealingDeque[T]`** | Cache-padded bottom LIFO / top FIFO ring | Wait-free owner pop, lock-free CAS thief steal | `$arr`, `$buf`, `$list`, `$cls`, `$worker_pool` |
| **`CachePaddedWorkerSlotArray[T]`** | `@align(64)` strided `$vmem.$tier0_cache` array | Zero SMT sibling cache-line false sharing | `$arr`, `$struct`, `$cls`, `$stmac` |
| **`StageLatchBuffer[S]`** | Double-buffered clocked/triggered `$latch` register | Clean stage isolation (`IF_ID`, `ID_EX`, `EX_MEM`, `MEM_WB`) | `$pl`, `$stmac`, `$buf`, `$fn` |
| **`SuperscalarReorderBuffer[T]`** | Circular indexed `$rob` in `$tier0_cache` | Out-of-order completion with strict in-order retirement & `$flush` | `$pl`, `$cls`, `$fn`, `$queue` |
| **`MicroFrameSlabArena`** | 64 KB aligned 16-bit `$tny-ptr` continuation slabs | `~5 ns` alloc/free for millions of `$micro_routine` frames | `$cls`, `$worker_pool`, `$struct` |
| **`BulkTaskScatterBuffer[T]`** | DMA/NUMA-aligned scatter-gather slice ring | Feeds `SIME`/`MIME` worker pools with zero copy | `$arr`, `$buf`, `$par_for`, `$pl` |

```vetra
$class: "BoundedMpmcChanRing"[T] {
    $attr: capacity: uint64;
    $attr: high_watermark: uint8;
    $attr: low_watermark: uint8;
    $attr: count: atomic[uint64];

    $fn:"new"(uint64 capacity) -> BoundedMpmcChanRing[T] { $ret self; }
    $fn:"send"(T val) -> bool { $ret true; }
    $fn:"recv"() -> Option<T> { $ret None; }
    $fn:"close"() -> void {}

    # $@ Decorator Hook: wraps a target container, class, or function with MPMC channel streaming
    $fn:"$wrap"[Target](Target target) -> Target { $ret target; }
}

$class: "ChaseLevWorkStealingDeque"[T] {
    $attr: capacity: uint64;
    $attr: worker_owner_id: uint32;

    $fn:"push_bottom"(T task) -> void {}
    $fn:"pop_bottom"() -> Option<T> { $ret None; }
    $fn:"steal_top"() -> Option<T> { $ret None; }

    $fn:"$wrap"[Target](Target target) -> Target { $ret target; }
}

$class: "SuperscalarReorderBuffer"[T] {
    $attr: entries: $arr[RobReorderEntry, 128];
    $attr: head_seq: atomic[uint32];
    $attr: tail_seq: atomic[uint32];
    $attr: commit_width: uint8;

    $fn:"allocate_slot"() -> uint16 { $ret 0; }
    $fn:"mark_completed"(uint16 idx, T value) -> void {}
    $fn:"retire_in_order"() -> uint8 { $ret 0; }
    $fn:"flush_after"(uint32 epoch) -> void {}

    $fn:"$wrap"[Target](Target target) -> Target { $ret target; }
}
```

---

# 5. CORE ORCHESTRATION & PIPELINE CLASSES (`$cls` / `$obj`)

Every orchestrator class below supports standalone construction **AND** Python-style `$@` decorator attachment via `$wrap($target)`:

1. **`MultiScaleRoutineEngine`**: Unified runtime spawning and lowering tasks across Tier 4 (`$hyperthread`/`$thread`), Tier 3 (`$routine`), Tier 2 (`$micro_routine`), Tier 1 (`$nano_routine`), and Tier 0 (`$pico_routine`).
2. **`HyperthreadWorkerPool`**: Elastic H-T-W-R pool mapping SMT siblings (`H`) and OS threads (`T`) to workers (`W`) running Chase-Lev work-stealing deques and `sysmon` syscall handoffs.
3. **`TrafficControllerGovernor` (`$tc`)**: Enforces `$p0/$p1/$p2` priority lanes, watermark backpressure (`$stall` on `$high_watermark`, `$resume` below `$low_watermark`), locality-ordered `$steal`, dynamic worker autoscaling, and elastic `CPU ↔ GPU` compute + `RAM/VRAM ↔ ZRAM/Storage` movement (via [`__stackpointer__`](../../conventions/dunder-variables-and-special-identifiers.md)) so heavy-parameter DL workloads and high-traffic bursts never halt from `oom`, `cpufull`, or `gpufull`.
4. **`SerialPipelineController`**: Drives scalar in-order `IF -> ID -> EX -> MEM -> WB` stages separated by `$latch` registers with RAW `$forward` bypasses, `$stall` hazard bubbles, and `$flush` recovery.
5. **`ParallelSuperscalarPipeline`**: Drives `W`-wide multi-issue reservation stations (`||>`), out-of-order `MIME`/`SIME` worker dispatch, and strict in-order `$rob` retirement.
6. **`UnpipelinedMonolithicRunner`**: Executes sequential `SISE` tasks with `$pipelining: none` (zero latch/hazard overhead, deterministic latency).
7. **`ChannelSelectMultiplexer`**: Fair randomized readiness poller backing `$select` across channels, `$timeout`, and `$default`.
8. **`RoutineWaitGroup`**: Cache-padded atomic barrier parking only the waiting `$routine`/`$micro_routine` without blocking OS threads.
9. **`BulkExecutionOrchestrator`**: Top-level meta-decorator automatically selecting optimal tier (`Language`/`Micro`/`Nano`/`Pico`), execution model (`SISE`/`SIME`/`MISE`/`MIME`), and pipelining mode (`none`/`serial`/`parallel`) for bulk loops and arrays.
10. **`CapabilityAttachmentResolver`**: Compiler & runtime `$@` decorator resolution engine verifying `AttachTargetKind` contracts, `$preserve_meta` metadata copying, and `Send`/`Sync` safety.

```vetra
$cls: ($name <- "TrafficControllerGovernor") {
    $attr: policy: TrafficControllerPolicy;
    $attr: metrics: TcWatermarkMetrics;

    $build: (TrafficControllerPolicy policy) {
        $ins.policy = policy;
    }

    $method: "admit_task"(NanoRegQuantum q) -> bool { $ret true; }
    $method: "balance_smt_steals"() -> uint32 { $ret 0; }
    $method: "check_watermarks"() -> BackpressureAction { $ret BackpressureAction.InjectStall; }
    $method: "route_heavy_workload"(ElasticComputeMemPolicy elastic_cfg) -> SaturationTelemetrySnapshot {
        # Enforces host/VPS singleton arbitration across all attached .vtra task namespaces (prevents E8310 collisions)
        # Spawns 2^k async $tc_worker_clone / GOT / mover clones when ring pressure >= 75%, despawns after cooldown <= 25%
        # Enforces $p0 preemptive compute shielding (bg_bw_cap_pct <= 15%) and anti-thrash cooldown hysteresis
        # Runs $p2 ECC scrubbing (E8312), periodic single-slot lossless AEAD checkpointing in $boot_hot_ckpt_zone (E8314),
        # immediate delete on clean exit or 30m..7d fault retention, and PWR_FAIL IST1/IST2 drain (E8313)
        # On L1 async ring overflow / clone fault (E8311) -> sibling steal or $p1 inline drain; on L4 GPU/link loss -> zero-drop CPU/DRAM remigration
        $ret SaturationTelemetrySnapshot {
            $cpu_util_pct: 40; $gpu_util_pct: 40; $vram_util_pct: 40; $dram_util_pct: 40;
            $storage_spill_bytes: 0; $rerouted_compute_ops: 0;
        };
    }

    # Python-style Decorator Entrypoint for $@ TrafficControllerGovernor(...)
    $method: "$wrap"[Target](Target target) -> Target {
        @preserve_meta;
        $ret target;
    }
}

$fn:"tc_route_heavy_workload"(ElasticComputeMemPolicy elastic_cfg) -> SaturationTelemetrySnapshot {
    $ret SaturationTelemetrySnapshot {
        $cpu_util_pct: 40; $gpu_util_pct: 40; $vram_util_pct: 40; $dram_util_pct: 40;
        $storage_spill_bytes: 0; $rerouted_compute_ops: 0;
    };
}
$fn:"tc_avoid_halt_on_pressure"(uint8 high_wm_pct <- 85) -> bool { $ret true; }
$fn:"tc_dispatch_hetero_coexec"(BulkTaskBatchHeader batch, HeteroCoExecMeshPolicy mesh_cfg) -> SaturationTelemetrySnapshot {
    $ret SaturationTelemetrySnapshot {
        $cpu_util_pct: 65; $gpu_util_pct: 75; $vram_util_pct: 60; $dram_util_pct: 55;
        $storage_spill_bytes: 0; $rerouted_compute_ops: batch.item_count;
    };
}

$cls: ($name <- "ParallelSuperscalarPipeline") {
    $attr: issue_width: uint8;
    $attr: forwarding_enabled: bool;
    $attr: rob: SuperscalarReorderBuffer[uint64];

    $build: (uint8 issue_width, bool forwarding_enabled) {
        $ins.issue_width = issue_width;
        $ins.forwarding_enabled = forwarding_enabled;
    }

    $method: "dispatch_wide"(BulkTaskBatchHeader batch) -> uint64 { $ret 0; }
    $method: "resolve_forwarding"(StageLatchExMem ex, StageLatchIdEx id) -> ForwardingBypassBus {
        $ret ForwardingBypassBus {
            $src_stage: "EX"; $dst_stage: "ID"; $reg_tag: id.rs1_tag;
            $forwarded_value: ex.alu_result; $active_this_cycle: true;
        };
    }

    $method: "$wrap"[Target](Target target) -> Target {
        @preserve_meta;
        $ret target;
    }
}

$cls: ($name <- "HyperthreadWorkerPool") {
    $attr: hyperthreads: uint16;
    $attr: os_threads: uint16;
    $attr: tier: RoutineTier;
    $attr: steal_topology: StealTopology;

    $build: (uint16 hyperthreads, RoutineTier tier) {
        $ins.hyperthreads = hyperthreads;
        $ins.os_threads = hyperthreads;
        $ins.tier = tier;
        $ins.steal_topology = StealTopology.SmtSiblingFirst;
    }

    $method: "$wrap"[Target](Target target) -> Target {
        @preserve_meta;
        $ret target;
    }
}

$cls: ($name <- "SerialPipelineController") {
    $attr: stages: uint8;
    $attr: forwarding_enabled: bool;
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "UnpipelinedMonolithicRunner") {
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "MultiScaleRoutineEngine") {
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "ChannelSelectMultiplexer") {
    $method: "poll_ready"(Arr[uint64:64] chan_ids, uint32 timeout_us) -> int32 { $ret 0; }
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "RoutineWaitGroup") {
    $attr: pending: atomic[uint64];
    $method: "add"(uint64 delta) -> void {}
    $method: "done"() -> void {}
    $method: "wait"() -> void {}
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "BulkExecutionOrchestrator") {
    $attr: model: ExecutionModel;
    $attr: mode: PipelineMode;
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "CapabilityAttachmentResolver") {
    $method: "verify_contract"(AttachmentDescriptor desc, AttachTargetKind kind) -> bool { $ret true; }
}
```

---

# 6. PRE-BUILT ATTACHABLE PIPELINES (`$pl`)

All five canonical microprocessor-style pipelines below can be invoked directly **or stacked via `$@` above any `$fn`, `$cls`, `$stmac`, `$worker_pool`, or bulk loop**:

| Pipeline Symbol | Mode | Threading / Exec Model | Stages & Hazard Handling |
| :--- | :--- | :--- | :--- |
| **`pl_unpipelined_sise_deterministic`** | `none` | `SISE` | Single-shot non-overlapped execution; zero latch overhead. |
| **`pl_serial_5stage_forwarded`** | `serial` | `SISE` / `MIME` | `IF \|> ID \|> EX \|> MEM \|> WB` with `$forward` RAW bypass & 1-cycle `$stall`. |
| **`pl_parallel_superscalar_rob_8w`** | `parallel` | `MIME` | `8`-wide `\|\|>` parallel reservation stations + `$rob` in-order retirement + `$tc` throttling. |
| **`pl_sime_warp_vector_lanes`** | `parallel` | `SIME` | Lockstep `$pico_routine` / `$nano_routine` SIMD lanes predicated by mask registers. |
| **`pl_mise_lockstep_tmr_voted`** | `serial` | `MISE` | 3-way redundant execution pipelines converged through majority voting commit stage. |

```vetra
$pl: ($name <- "pl_serial_5stage_forwarded"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $stage: "IF"  <- $micro_routine:"stage_fetch"()   |> $latch[IF_ID];
    $stage: "ID"  <- $micro_routine:"stage_decode"()  |> $latch[ID_EX];
    $stage: "EX"  <- $nano_routine:"stage_execute"()  |> $latch[EX_MEM];   # EX >>| ID forwarding active
    $stage: "MEM" <- $micro_routine:"stage_memory"()  |> $latch[MEM_WB];
    $stage: "WB"  <- $nano_routine:"stage_writeback"();
}

$pl: ($name <- "pl_parallel_superscalar_rob_8w"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 8) {
    $tc: "tc_default_bulk";
    $rob: ($entries <- 128; $commit_width <- 8; $flush_on_mispredict <- true);

    $stage: "IF"  <- $micro_routine:"batch_fetch_8w"()        |> $latch[IF_ID];
    $stage: "ID"  <- $micro_routine:"rename_and_dispatch"()   |> $latch[ID_EX];
    $stage: "EX"  <- $worker_pool:"default_ht_pool"          ||> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"parallel_mem_commit"()   |> $latch[MEM_WB];
    $stage: "WB"  <- $rob_retire_8w();
}

$pl: ($name <- "pl_unpipelined_sise_deterministic"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "MONOLITH" <- $routine:"execute_atomic_unit"();
}

$pl: ($name <- "pl_sime_warp_vector_lanes"; $threading <- SIME; $pipelining <- parallel; $issue_width <- 16) {
    $stage: "VF" <- $nano_routine:"gather_lanes"() ||> $latch[IF_ID];
    $stage: "VX" <- $pico_routine:"masked_alu_warp"() ||> $latch[EX_MEM];
    $stage: "VS" <- $nano_routine:"scatter_lanes"();
}

$pl: ($name <- "pl_mise_lockstep_tmr_voted"; $threading <- MISE; $pipelining <- serial; $issue_width <- 3) {
    $stage: "TRI_EXEC" <- $worker_pool:"tmr_voters" |> $latch[EX_MEM];
    $stage: "VOTE"     <- $nano_routine:"majority_vote_commit"();
}
```

---

# 7. FORMAL STATE MACHINES (`$stmac`)

Strictly adhering to the **State Struct Invariant**, every individual state across all four library state machines is declared explicitly as its own `$struct: $state_...`:

```vetra
# 1. Routine Lifecycle State Machine (stmac_routine_lifecycle_fsm)
$struct: $state_rtn_created             { $id: 0; $name: "CREATED";             }
$struct: $state_rtn_queued_local        { $id: 1; $name: "QUEUED_LOCAL";        }
$struct: $state_rtn_stolen_global       { $id: 2; $name: "STOLEN_GLOBAL";       }
$struct: $state_rtn_running_smt         { $id: 3; $name: "RUNNING_SMT";         }
$struct: $state_rtn_chan_blocked        { $id: 4; $name: "CHAN_BLOCKED";        }
$struct: $state_rtn_preempted           { $id: 5; $name: "PREEMPTED";           }
$struct: $state_rtn_completed           { $id: 6; $name: "COMPLETED";           }

$stmac: ($name <- "stmac_routine_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_rtn_created;

    $transition: ($from <- &$state_rtn_created, $to <- &$state_rtn_queued_local, $guard <- (enqueued == true)) {
        $current_state <- &$state_rtn_queued_local;
    }
    $transition: ($from <- &$state_rtn_queued_local, $to <- &$state_rtn_stolen_global, $guard <- (stolen_by_peer == true)) {
        $current_state <- &$state_rtn_stolen_global;
    }
    $transition: ($from <- &$state_rtn_queued_local, $to <- &$state_rtn_running_smt, $guard <- (dispatched == true)) {
        $current_state <- &$state_rtn_running_smt;
    }
    $transition: ($from <- &$state_rtn_stolen_global, $to <- &$state_rtn_running_smt, $guard <- (dispatched == true)) {
        $current_state <- &$state_rtn_running_smt;
    }
    $transition: ($from <- &$state_rtn_running_smt, $to <- &$state_rtn_chan_blocked, $guard <- (waiting_on_chan == true)) {
        $current_state <- &$state_rtn_chan_blocked;
    }
    $transition: ($from <- &$state_rtn_chan_blocked, $to <- &$state_rtn_queued_local, $guard <- (chan_signaled == true)) {
        $current_state <- &$state_rtn_queued_local;
    }
    $transition: ($from <- &$state_rtn_running_smt, $to <- &$state_rtn_preempted, $guard <- (tc_quantum_expired == true)) {
        $current_state <- &$state_rtn_preempted;
    }
    $transition: ($from <- &$state_rtn_preempted, $to <- &$state_rtn_queued_local, $guard <- (requeued == true)) {
        $current_state <- &$state_rtn_queued_local;
    }
    $transition: ($from <- &$state_rtn_running_smt, $to <- &$state_rtn_completed, $guard <- (finished == true)) {
        $current_state <- &$state_rtn_completed;
    }
}

# 2. Microprocessor Pipeline State Machine (stmac_microprocessor_pipeline_fsm)
$struct: $state_pipe_idle           { $id: 0; $name: "IDLE";           }
$struct: $state_pipe_fetch_if       { $id: 1; $name: "FETCH_IF";       }
$struct: $state_pipe_decode_id      { $id: 2; $name: "DECODE_ID";      }
$struct: $state_pipe_issue_rs       { $id: 3; $name: "ISSUE_RS";       }
$struct: $state_pipe_execute_ex     { $id: 4; $name: "EXECUTE_EX";     }
$struct: $state_pipe_hazard_stall   { $id: 5; $name: "HAZARD_STALL";   }
$struct: $state_pipe_forward_bypass { $id: 6; $name: "FORWARD_BYPASS"; }
$struct: $state_pipe_writeback_wb   { $id: 7; $name: "WRITEBACK_WB";   }
$struct: $state_pipe_commit_rob     { $id: 8; $name: "COMMIT_ROB";     }
$struct: $state_pipe_flushed        { $id: 9; $name: "FLUSHED";        }

$stmac: ($name <- "stmac_microprocessor_pipeline_fsm"; $model <- "synchronous-fsm") {
    $current_state: &$state_pipe_idle;

    $transition: ($from <- &$state_pipe_idle, $to <- &$state_pipe_fetch_if, $guard <- (clock_tick == true)) { $current_state <- &$state_pipe_fetch_if; }
    $transition: ($from <- &$state_pipe_fetch_if, $to <- &$state_pipe_decode_id, $guard <- (latch_ready == true)) { $current_state <- &$state_pipe_decode_id; }
    $transition: ($from <- &$state_pipe_decode_id, $to <- &$state_pipe_issue_rs, $guard <- (rob_free == true)) { $current_state <- &$state_pipe_issue_rs; }
    $transition: ($from <- &$state_pipe_issue_rs, $to <- &$state_pipe_hazard_stall, $guard <- (hazard_raw == true && !bypass_avail)) { $current_state <- &$state_pipe_hazard_stall; }
    $transition: ($from <- &$state_pipe_issue_rs, $to <- &$state_pipe_forward_bypass, $guard <- (hazard_raw == true && bypass_avail)) { $current_state <- &$state_pipe_forward_bypass; }
    $transition: ($from <- &$state_pipe_hazard_stall, $to <- &$state_pipe_execute_ex, $guard <- (hazard_cleared == true)) { $current_state <- &$state_pipe_execute_ex; }
    $transition: ($from <- &$state_pipe_forward_bypass, $to <- &$state_pipe_execute_ex, $guard <- (bypass_latched == true)) { $current_state <- &$state_pipe_execute_ex; }
    $transition: ($from <- &$state_pipe_issue_rs, $to <- &$state_pipe_execute_ex, $guard <- (operands_ready == true)) { $current_state <- &$state_pipe_execute_ex; }
    $transition: ($from <- &$state_pipe_execute_ex, $to <- &$state_pipe_flushed, $guard <- (mispredict == true)) { $current_state <- &$state_pipe_flushed; }
    $transition: ($from <- &$state_pipe_execute_ex, $to <- &$state_pipe_writeback_wb, $guard <- (ex_done == true)) { $current_state <- &$state_pipe_writeback_wb; }
    $transition: ($from <- &$state_pipe_writeback_wb, $to <- &$state_pipe_commit_rob, $guard <- (rob_head_ready == true)) { $current_state <- &$state_pipe_commit_rob; }
}

# 3. Traffic Controller Watermark Orchestrator FSM (stmac_tc_watermark_orchestrator_fsm)
$struct: $state_tc_nominal             { $id: 0; $name: "NOMINAL";             }
$struct: $state_tc_steal_balancing     { $id: 1; $name: "STEAL_BALANCING";     }
$struct: $state_tc_high_wm_stall       { $id: 2; $name: "HIGH_WM_STALL";       }
$struct: $state_tc_autoscale_expand    { $id: 3; $name: "AUTOSCALE_EXPAND";    }
$struct: $state_tc_low_wm_recover      { $id: 4; $name: "LOW_WM_RECOVER";      }
$struct: $state_tc_draining            { $id: 5; $name: "DRAINING";            }

$stmac: ($name <- "stmac_tc_watermark_orchestrator_fsm"; $model <- "timed-automata") {
    $current_state: &$state_tc_nominal;

    $transition: ($from <- &$state_tc_nominal, $to <- &$state_tc_steal_balancing, $guard <- (skew_pct > 25)) { $current_state <- &$state_tc_steal_balancing; }
    $transition: ($from <- &$state_tc_steal_balancing, $to <- &$state_tc_high_wm_stall, $guard <- (queue_pct >= high_watermark)) { $current_state <- &$state_tc_high_wm_stall; }
    $transition: ($from <- &$state_tc_high_wm_stall, $to <- &$state_tc_autoscale_expand, $guard <- (stall_ms > 5)) { $current_state <- &$state_tc_autoscale_expand; }
    $transition: ($from <- &$state_tc_autoscale_expand, $to <- &$state_tc_low_wm_recover, $guard <- (queue_pct <= low_watermark)) { $current_state <- &$state_tc_low_wm_recover; }
    $transition: ($from <- &$state_tc_low_wm_recover, $to <- &$state_tc_nominal, $guard <- (balanced == true)) { $current_state <- &$state_tc_nominal; }
    $transition: ($from <- &$state_tc_nominal, $to <- &$state_tc_draining, $guard <- (shutdown_signal == true)) { $current_state <- &$state_tc_draining; }
}

# 4. Capability Attachment Lifecycle FSM (stmac_capability_attachment_fsm)
$struct: $state_attach_unbound         { $id: 0; $name: "UNBOUND";          }
$struct: $state_attach_resolving       { $id: 1; $name: "RESOLVING_TARGET"; }
$struct: $state_attach_typechecking    { $id: 2; $name: "TYPECHECKING";     }
$struct: $state_attach_wrapping        { $id: 3; $name: "WRAPPING_HOOKS";   }
$struct: $state_attach_active          { $id: 4; $name: "ATTACHED_ACTIVE";  }
$struct: $state_attach_detached        { $id: 5; $name: "DETACHED";         }

$stmac: ($name <- "stmac_capability_attachment_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_attach_unbound;

    $transition: ($from <- &$state_attach_unbound, $to <- &$state_attach_resolving, $guard <- (seen_at_op == true)) { $current_state <- &$state_attach_resolving; }
    $transition: ($from <- &$state_attach_resolving, $to <- &$state_attach_typechecking, $guard <- (symbol_found == true)) { $current_state <- &$state_attach_typechecking; }
    $transition: ($from <- &$state_attach_typechecking, $to <- &$state_attach_wrapping, $guard <- (contract_valid == true)) { $current_state <- &$state_attach_wrapping; }
    $transition: ($from <- &$state_attach_wrapping, $to <- &$state_attach_active, $guard <- (wrap_complete == true)) { $current_state <- &$state_attach_active; }
    $transition: ($from <- &$state_attach_active, $to <- &$state_attach_detached, $guard <- (scope_exited == true)) { $current_state <- &$state_attach_detached; }
}
```

---

# 8. ATTACHABLE FUNCTIONS & MULTI-SCALE ROUTINES (`$fn`, `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`)

All functions and decorators below can be invoked directly OR attached via `$@` above target functions, classes, containers, structs, pipelines, state machines, or usage sites:

```vetra
$fn:"spawn_routine"[F](F task, string tc_name) -> uint64 { $ret 0; }
$fn:"spawn_micro"[F](F task, string pool_name) -> $tny-ptr { $ret 0; }
$fn:"spawn_nano"[F](F quantum, TcPriorityTier prio) -> void {}
$fn:"spawn_pico_warp"[F](F lane_kernel, uint64 active_mask) -> void {}

$fn:"parallel_for"(uint64 start, uint64 end, uint32 chunk, $nano_routine body) -> void {}
$fn:"bulk_scatter_gather"[T, U](Arr[T:N] inputs, $pl pipe, $tc governor) -> Arr[U:N] {}

$fn:"chan_make"[T](uint64 capacity) -> BoundedMpmcChanRing[T] {}
$fn:"chan_select"(Arr[uint64:64] handles, uint32 timeout_us) -> int32 { $ret 0; }

$fn:"tc_register_pool"(string pool_name, TrafficControllerPolicy policy) -> void {}
$fn:"tc_steal_from_sibling"(uint32 core_id) -> bool { $ret true; }

$nano_routine: "pipeline_forward_bypass"(StageLatchExMem ex, StageLatchIdEx id) -> uint64 { $ret ex.alu_result; }
$nano_routine: "pipeline_inject_stall"(uint8 stage_mask, uint16 cycles) -> void {}
$nano_routine: "pipeline_flush_rob"(uint32 epoch, SuperscalarReorderBuffer[uint64] rob) -> void {}

# Python-style Decorator Factories exported directly under $std::routines:
$decorator $fn:"async_routine"(RoutineTier tier) {
    $fn:"wrapper"[Target](Target target) -> Target {
        @preserve_meta;
        $ret $std::routines::scale::wrap_as_tier(target, tier);
    }
    $ret wrapper;
}

$decorator $fn:"pipelined"(PipelineMode mode, uint8 width, bool forwarding) {
    $fn:"wrapper"[Target](Target target) -> Target {
        @preserve_meta;
        $ret $std::routines::pipeline::wrap_with_stages(target, mode, width, forwarding);
    }
    $ret wrapper;
}

$decorator $fn:"tc_governed"(uint8 high_wm, uint8 low_wm, StealTopology steal) {
    $fn:"wrapper"[Target](Target target) -> Target {
        @preserve_meta;
        $ret $std::routines::tc::attach_governor(target, high_wm, low_wm, steal);
    }
    $ret wrapper;
}

$decorator $fn:"attach_capability"[Cap, Target](Cap capability, Target target) -> Target {
    $ret capability.$wrap(target);
}
```

---

# 9. THE `$@` PYTHON-STYLE DECORATOR & CAPABILITY-ATTACHMENT OPERATOR

Just as **`@`** works in Python decorators, **`$@`** attaches any container, pipeline, state machine, struct, function/routine, or class exported by `$std::routines` (or custom user decorators) directly **above a declaration** OR **above a usage/call/block site**.

## 1. Bottom-Up Python Decorator Wrapping & Control Flow
When multiple `$@` lines are stacked above a target entity:
- **Binding Order (Bottom-Up, identical to Python `@`)**: The lowest `$@` wraps the target first (`inner(target)`), and each higher `$@` wraps the result of the one below it (`outer(inner(target))`).
- **Execution Order (Outer-to-Inner Entry, Inner-to-Outer Exit)**: At runtime, the outermost `$@` decorator intercepts entry first (e.g., `$tc` watermark admission), forwards into inner wrappers (e.g., `ParallelSuperscalarPipeline` latch/ROB staging -> `HyperthreadWorkerPool` worker dispatch), runs the target body, and unwinds inner-to-outer (e.g., ROB in-order commit -> `$tc` telemetry update).

```vetra
$@ TrafficControllerGovernor($high_watermark <- 85%, $low_watermark <- 30%)
$@ ParallelSuperscalarPipeline($width <- 8, $forwarding <- true)
$@ HyperthreadWorkerPool($hyperthreads <- 16, $tier <- MicroRoutine)
$fn:"bulk_transform"(Arr[Packet:4096] pkts) -> Arr[Packet:4096] {
    $ret decode_all(pkts);
}

# Desugars identically to Python decorator stacking:
# bulk_transform = TrafficControllerGovernor(...)(
#     ParallelSuperscalarPipeline(...)(
#         HyperthreadWorkerPool(...)(bulk_transform)
#     )
# )
```

## 2. Parameterless Decorators, Decorator Factories & Custom `$decorator` Authoring
- **Parameterless Decorator (`$@ CapName`)**: Compiler invokes `CapName.$wrap(target)`.
- **Parameterized Decorator Factory (`$@ CapName(arg <- val)`)**: Compiler invokes `CapName(arg <- val)` to obtain a configured wrapper callable, then calls `.wrap(target)` / `.$wrap(target)`.
- **Metadata Preservation (`@preserve_meta`, analog of `functools.wraps`)**: Copies `$name`, docstrings, type signature, and `$export` identity from `target` to the decorated wrapper unless intentionally altered.

## 3. Universal Target Compatibility & Usage-Site Decoration
| Decorated Target Type | Declaration-Site `$@` Placement | Usage-Site `$@` Placement |
| :--- | :--- | :--- |
| **Containers (`$arr`, `$buf`, `$list`, `$queue`, `$dict`)** | Above container type/variable declaration to upgrade backing ring/deque | Above push/pop/drain/loop statement to attach temporary worker staging |
| **Structs (`$struct`)** | Above `$struct: Name { ... }` to inject cache-padded `$tc`/latch fields | Above struct literal construction to place inside `$micro_frame` or `$vmem.$tier0_cache` |
| **Classes (`$cls`)** | Above `$cls: ($name <- "...")` to mix in scheduler/pipeline/pool methods | Above instantiation or method call to dispatch on a worker pool |
| **Functions & Routines (`$fn`, `$routine`, `$micro_routine`, `$nano_routine`)** | Above function definition (bottom-up Python wrap) | Above call site `$@ async_routine(MicroRoutine) my_fn(x);` |
| **Pipelines (`$pl`)** | Above `$pl` definition to attach `$tc` governor, `$rob`, or Chase-Lev workers | Above `$pl` execution trigger |
| **State Machines (`$stmac`)** | Above `$stmac` definition to couple `$stmac_microprocessor_pipeline_fsm` or `$tc` supervision | Above `clock`/`trigger` state-step block |

---

# 10. END-TO-END `$@` ATTACHMENT EXAMPLES ACROSS ALL CONSTRUCT CATEGORIES

## 1. Attaching Containers, Channels & Deques onto User Structs & Containers
```vetra
# Decorate user container with ChaseLevWorkStealingDeque + CachePaddedWorkerSlotArray (bottom-up)
$@ CachePaddedWorkerSlotArray[TaskPacket]
$@ ChaseLevWorkStealingDeque[TaskPacket]
$var: $arr[TaskPacket:4096] distributed_job_queue;

# Decorate a user $struct with MicroRoutineFrame & BulkTaskBatchHeader fields at zero cost
$@ MicroRoutineFrame
$@ BulkTaskBatchHeader
$struct: PacketSessionRecord {
    $session_id: uint64;
    $rx_bytes: uint32;
}
```

## 2. Attaching Pre-Built `$pl` Pipelines & `$tc` Class Decorators onto User Functions & Loops
```vetra
# Declaration-site Python-style decorator stack atop plain user function
$@ tc_governed(high_wm: 85, low_wm: 30, steal: StealTopology.SmtSiblingFirst)
$@ pl_parallel_superscalar_rob_8w
$@ pipelined(mode: PipelineMode.ParallelSuperscalar, width: 8, forwarding: true)
$fn:"batch_encrypt_blocks"(Arr[u8:65536] blocks) -> Arr[u8:65536] {
    $ret aes_round_transform(blocks);
}

# Usage-site decoration atop a plain synchronous call & for loop
$fn:"driver_entry"(Arr[Packet:8192] burst) {
    $@ async_routine(RoutineTier.NanoRoutine)
    $@ pl_sime_warp_vector_lanes
    validate_headers(burst);

    $@ BulkExecutionOrchestrator($model <- ExecutionModel.MIME, $mode <- PipelineMode.ParallelSuperscalar) {
        for ($var: u32 i <- 0; i < 8192; i++) {
            process_single_packet(burst[i]);
        }
    }
}
```

## 3. Attaching State Machines (`$stmac`) & Classes (`$cls`) onto User `$stmac` & `$cls`
```vetra
# Attaching $std::routines supervisor FSM & $worker_pool class atop user class & FSM
$@ HyperthreadWorkerPool(hyperthreads: 16, tier: RoutineTier.MicroRoutine)
$@ stmac_tc_watermark_orchestrator_fsm
$cls: ($name <- "TelemetryIngestEngine") {
    $method: "ingest"(Arr[u8:4096] frame) -> bool { $ret true; }
}

$struct: $state_user_idle      { $id: 0; $name: "USER_IDLE"; }
$struct: $state_user_streaming { $id: 1; $name: "USER_STREAMING"; }

$@ stmac_microprocessor_pipeline_fsm
$stmac: ($name <- "user_stream_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_user_idle;
    $transition: ($from <- &$state_user_idle, $to <- &$state_user_streaming, $guard <- (rx_ready == true)) {
        $current_state <- &$state_user_streaming;
    }
}
```

---

# 11. EXPORT DECLARATIONS (`$export`) & `$default` PRELUDE MANIFEST

Public APIs exported by [`std-routines-library.md`](std-routines-library.md) conforming to the 22-category `$export` taxonomy (and available globally under `$default` via `at $env:$path::$default <- "std.routines" get .`):

```vetra
$export: {
    $obj: {
        MultiScaleRoutineEngine,
        HyperthreadWorkerPool,
        TrafficControllerGovernor,
        SerialPipelineController,
        ParallelSuperscalarPipeline,
        UnpipelinedMonolithicRunner,
        ChannelSelectMultiplexer,
        RoutineWaitGroup,
        BulkExecutionOrchestrator,
        CapabilityAttachmentResolver,
        BoundedMpmcChanRing,
        ChaseLevWorkStealingDeque,
        SuperscalarReorderBuffer,
        UnbufferedRendezvousChan,
        PriorityTieredChan,
        CachePaddedWorkerSlotArray,
        StageLatchBuffer,
        MicroFrameSlabArena,
        BulkTaskScatterBuffer
    };
    $fn: {
        spawn_routine,
        spawn_micro,
        spawn_nano,
        spawn_pico_warp,
        parallel_for,
        bulk_scatter_gather,
        chan_make,
        chan_select,
        tc_register_pool,
        tc_steal_from_sibling,
        tc_route_heavy_workload,
        tc_avoid_halt_on_pressure,
        tc_dispatch_hetero_coexec,
        pipeline_forward_bypass,
        pipeline_inject_stall,
        pipeline_flush_rob,
        async_routine,
        pipelined,
        tc_governed,
        attach_capability
    };
    $pl: {
        pl_unpipelined_sise_deterministic,
        pl_serial_5stage_forwarded,
        pl_parallel_superscalar_rob_8w,
        pl_sime_warp_vector_lanes,
        pl_mise_lockstep_tmr_voted
    };
    $struct: {
        HyperthreadContext,
        WorkerThreadBinding,
        LanguageRoutineDescriptor,
        MicroRoutineFrame,
        NanoRegQuantum,
        PicoWarpMaskFrame,
        StageLatchIfId,
        StageLatchIdEx,
        StageLatchExMem,
        StageLatchMemWb,
        ForwardingBypassBus,
        HazardStallSignal,
        RobReorderEntry,
        TrafficControllerPolicy,
        ElasticComputeMemPolicy,
        HeteroCoExecMeshPolicy,
        SaturationTelemetrySnapshot,
        TcWatermarkMetrics,
        WorkerStealStats,
        BulkTaskBatchHeader,
        AttachmentDescriptor,
        $state_rtn_created,
        $state_rtn_queued_local,
        $state_rtn_stolen_global,
        $state_rtn_running_smt,
        $state_rtn_chan_blocked,
        $state_rtn_preempted,
        $state_rtn_completed,
        $state_pipe_idle,
        $state_pipe_fetch_if,
        $state_pipe_decode_id,
        $state_pipe_issue_rs,
        $state_pipe_execute_ex,
        $state_pipe_hazard_stall,
        $state_pipe_forward_bypass,
        $state_pipe_writeback_wb,
        $state_pipe_commit_rob,
        $state_pipe_flushed,
        $state_tc_nominal,
        $state_tc_steal_balancing,
        $state_tc_high_wm_stall,
        $state_tc_autoscale_expand,
        $state_tc_low_wm_recover,
        $state_tc_draining,
        $state_attach_unbound,
        $state_attach_resolving,
        $state_attach_typechecking,
        $state_attach_wrapping,
        $state_attach_active,
        $state_attach_detached
    };
    $enum: {
        RoutineTier,
        PipelineMode,
        ExecutionModel,
        HazardKind,
        StealTopology,
        TcPriorityTier,
        BackpressureAction,
        AttachTargetKind
    };
    $stmac: {
        stmac_routine_lifecycle_fsm,
        stmac_microprocessor_pipeline_fsm,
        stmac_tc_watermark_orchestrator_fsm,
        stmac_capability_attachment_fsm
    }
}
```

---

# 12. BENCHMARKS, FORMAL VERIFICATION & DIAGNOSTIC GUARANTEES

| Diagnostic Code | Condition | Resolution |
| :--- | :--- | :--- |
| `E_RTN_NON_SEND_CAPTURE` | Cross-hyperthread `$routine` captures non-`Send` reference | Rejected by `$borrow_checker`; wrap in `$chan` or `Shared[T]` |
| `E_RTN_PICO_ALLOC_FORBIDDEN` | Heap allocation attempted inside `$pico_routine` (`$warp_routine`) | Rejected at compile time; use register-resident `$tier0_cache` |
| `E_TC_WATERMARK_INVERTED` | `low_watermark >= high_watermark` in `TrafficControllerPolicy` | Rejected by `$comptime` validator |

- **Theoretical Speedup**: Attaching `pl_parallel_superscalar_rob_8w` + `HyperthreadWorkerPool` via `$@` scales independent bulk work up to `W x K` (`issue_width x pipeline_stages`) over unpipelined scalar loops while a **VPS/host-wide singleton `$tc` governor** arbitrates all concurrent `.vtra` files and task namespaces on the unified `$vmem` array (`E8310` collision prevention), prevents queue overflow via `$high_watermark` `$stall` signals, enforces **`$p0` preemptive compute shielding (`$bg_bw_cap_pct: 15%`) + `$anti_thrash_cooldown_us` (`250us`) hysteresis**, dynamically **spawns `2^k` asynchronous worker/shard clones (`$tc_worker_clone`, `$got_shard_clone`, `$sp_mover_clone`) under exponential bursts and despawns them back to solo once load returns to minimal (`E8311` work-steal protected)**, drives asynchronous wait-free **combined `CPU + GPU + MPU` co-execution** with hardware fast-path `$vmem` cross-fetch (`< 1 ns`, `$hw_fastpath_no_syscall: true`), and cooperates with [`__stackpointer__`](../../conventions/dunder-variables-and-special-identifiers.md) (`memory-safety.md`) to elastically spill cold data (`RAM/VRAM ↔ ZRAM/Storage`) under `cpufull` / `gpufull` / `oom`, scrub ECC bit-flips (`E8312`), flush `PWR_FAIL` traps (`E8313`), and emit **single-slot lossless hypercompressed backend-AEAD checkpoints** in `$boot_hot_ckpt_zone` (deleted immediately on clean exit; `30m..7d` TTL on fault before auto-reap, `E8314`)—surviving **L1 async ring saturation (`$p1` inline drain)** and **L4 GPU/CXL/NPU link failure (zero-drop CPU+DRAM remigration + `$tier5_storage` WAL, `E8309`)**.
- **Zero-Cost Decorator Release Lowering**: Under `release` and `realtime` build profiles, `$@` chains resolve and inline at compile time with zero dynamic wrapper indirection.
- **Borrow & ROB Safety**: Static `$borrow_checker` verification runs post-`$@`-expansion to guarantee `Send`/`Sync` channel moves and `$rob` strict in-order exception squashing across all worker tiers.

---

# 13. EXTENDED API REFERENCE: TIER COMPARISON, ERROR CODES & PARITY (`$std::routines`)

## 1. Multi-Scale Routine Tier Comparison

| Tier | Stack / Frame Size | Spawn Latency | Context-Switch | Heap Alloc Allowed? | Target Hardware |
| :--- | :--- | :-: | :-: | :-: | :--- |
| `$routine` | Growable (4 KiB initial) | ~40 ns | ~15 ns | Yes | M:N OS `$worker_pool` |
| `$micro_routine` | Fixed stackless `$struct` (<= 256 B) | ~8 ns | ~3 ns | Opt-in (`$tier2_dram`) | L2/L3 work-stealing deque |
| `$nano_routine` | Register-only (<= 64 B) | ~2 ns | < 1 ns | No | L1/SMT sibling core |
| `$pico_routine` | Vector lane registers | 0 ns (fused) | 0 ns (lockstep) | Forbidden (`E_RTN_PICO_ALLOC_FORBIDDEN`) | AVX-512 / GPU warp / NPU |

## 2. Edge Cases & Error Codes (`ERR_RTN_001`–`ERR_RTN_006`)

- **Closed `$chan` semantics**: sending to a closed channel returns `Err(ERR_RTN_002)`; receiving from a closed, non-empty channel drains remaining buffered items before returning `None` / `Err(ERR_RTN_003)`.
- **`$select` fairness**: when multiple `$select` channel arms are simultaneously ready, the runtime selects uniformly at random to prevent starvation.
- **Structured cancellation**: cancelling a parent `$routine` scope propagates `$StopToken` to all child routines and drains them before the parent scope exits.

| Code | Alias | Trigger |
| :--- | :--- | :--- |
| `ERR_RTN_001` | `E_RTN_NON_SEND_CAPTURE` | Non-`Send` capture moved across hyperthread `$routine` boundary |
| `ERR_RTN_002` | `CHANNEL_CLOSED_SEND` | Send attempted on a closed `$chan` |
| `ERR_RTN_003` | `CHANNEL_CLOSED_EMPTY` | Receive attempted on a closed and drained `$chan` |
| `ERR_RTN_004` | `E_RTN_PICO_ALLOC_FORBIDDEN` | Dynamic heap allocation inside `$pico_routine` |
| `ERR_RTN_005` | `E_TC_WATERMARK_INVERTED` | `low_watermark >= high_watermark` in `TrafficControllerPolicy` |
| `ERR_RTN_006` | `ROB_SPECULATION_SQUASHED` | Speculative `$rob` micro-op squashed due to misprediction or hazard |

## 3. Parity with Other Standard Libraries & Test Guidance

| Feature | C++20 | Go | Rust | Java 21 | Vetra (`$std::routines`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Lightweight tasks | `std::coroutine` | `goroutine` | `tokio::spawn` | Virtual Threads | `$routine`, `$micro_routine`, `$nano_routine` |
| Typed channels | – | `chan T` | `crossbeam` / `mpsc` | `BlockingQueue` | `$chan[T]`, `LockFreeChannelRing` |
| Work-stealing pool | – | GMP scheduler | `rayon` / `tokio` | `ForkJoinPool` | `HyperthreadWorkerPool`, `ChaseLevWorkStealingDeque` |

- **Test guidance**: stress-test 10⁵ concurrent `$micro_routine` spawns over `$chan` fan-in/fan-out under `vetra test --sched-fuzz`; verify `$tc` `$p0` shielding keeps `p99` latency bounded under 95% background `$p2` saturation.
