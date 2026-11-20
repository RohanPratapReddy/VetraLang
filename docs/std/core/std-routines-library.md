# STANDARD MULTI-SCALE ROUTINES, MICROPROCESSOR PIPELINES & TRAFFIC-CONTROLLER LIBRARY ($std::routines)

- **NOTE**: This specification defines the complete Standard Multi-Scale Routines, Pipelined Workers & Traffic-Controller Library (`$std::routines`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.routines" get .` or `$import: $std::routines;`).
- **NOTE**: Every container, buffer, pipeline (`$pl` / `$pipeline` - including complicated/switchable topologies backed by `$std::flowchart` in `std-flowchart-library.md`), state machine (`$stmac`), struct (`$struct`), function/routine (`$fn`/`$routine`/`$micro_routine`/`$nano_routine`/`$pico_routine`), and class (`$cls`/`$obj`) exported by `$std::routines` implements the **`$@` Python-style decorator & capability-attachment protocol** ([`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) section 8), allowing developers to attach them directly atop definitions or usage sites via `$@`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_...`.
- **Interrupt & Bottom-Half Bridge**: Hardware top-half ISRs (`IrqReturn::WakeBottomHalf`) defer execution onto `$routine` / `$micro_routine` / `$nano_routine` `$worker_pool` queues (`ThreadedIrqWorker`) governed by `$tc` watermark backpressure and `$rob` `$flush` squashing via [`$std::interrupts`](../systems/std-interrupts-library.md).
- **NOTE (round 2)**: the earlier revision declared most classes with placeholder bodies (`{ $ret true; }`, `{ $ret $cslf; }`); they are now *specifications* (signature + contract) because behaviour is defined by the scheduler of section 1.3 and the runtime, not by user-visible bodies. Errors are the typed `$enum` `RoutinesError` (section 14.2); the ordinals `ERR_RTN_001`..`ERR_RTN_006` (cited by [`constants,notations-and-operators.md`](../../conventions/constants,notations-and-operators.md) section on operator execution classes as `ERR_RTN_002`/`ERR_RTN_003`) remain as name aliases in the mapping table. Signatures carry no receiver parameter (owner rule R3-1); bodies reach the instance through `$cslf`. Single-writer FSM states, generics and `Arr[T:N]` array notation are kept as already used here.

# 0. ASYNC RUNTIME HOOKS USED BY THE COMPILER PIPELINE

The streaming compiler, executor and debugger ([compilation-engine](../../engines/compilation-engine.md) section 0.5) are built on this runtime: `Future` and the `poll(frame, waker) -> Poll` protocol, `Waker`, bounded `$channel` between pipeline stages (default capacity `256`, a full channel suspends the producer), `spawn` for per-function jobs keyed by function hash with deduplication, a worker pool sized by `--compile-threads`, and cancellation tokens (used to cancel superseded LSP and tier-up jobs). `$async`/`$await` lowering is a bootstrap level nine feature: each `$async` function becomes a state machine record whose suspension points are VBF/DCVBF anchors, which is also what the async debugger steps over. `--async-compile=off` runs the same code with an inline single-task executor.


## Table of contents

1. Architecture, `$default` registration & sub-namespace layout (scheduler design, execution classes)
2. Core enumerations (`$enum`)
3. Hardware-aligned descriptors & control structs (`$struct`)
4. Concurrent containers, channels, latches & reorder buffers
5. Core orchestration & pipeline classes (`$cls` / `$obj`)
6. Pre-built attachable pipelines (`$pl`) and pipeline semantics
7. Formal state machines (`$stmac`)
8. Attachable functions & multi-scale routines
9. The `$@` Python-style decorator & capability-attachment operator
10. End-to-end `$@` attachment examples
11. Structured concurrency, cancellation, timers & `$select`
12. Export declarations (`$export`) & `$default` prelude manifest
13. Benchmarks, formal verification & diagnostic guarantees
14. Extended API reference: tier comparison, errors & parity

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

## 1.1 Sub-Namespace Layout Inside `$std::routines`
| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::routines::scale`** | Multi-scale routine descriptors & schedulers (`$hyperthread`, `$thread`, `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`) | GPR/SIMD Regs + `$tier0_cache` + `$tier2_dram` |
| **`$std::routines::chan`** | Rendezvous (`cap: 0`), bounded Vyukov MPMC ring (`cap: N`), `$p0/$p1/$p2` priority channels, `$select` multiplexer | `$vmem.$tier0_cache` |
| **`$std::routines::pipeline`** | Unpipelined (`none`), Serial In-Order (`IF/ID/EX/MEM/WB` + `$latch` + `$forward`/`$stall`/`$flush`), Parallel Superscalar (`W`-wide + `$rob`) | `$tier0_cache` / Register Latches |
| **`$std::routines::workers`** | `$worker_pool` H-T-W-R M:N:K topology, `ChaseLevWorkStealingDeque`, `RoutineWaitGroup`, `$par_for` scatter/gather | L1/L2 Per-SMT Cache + `$tier2_dram` |
| **`$std::routines::tc`** | `TrafficControllerGovernor` (`$tc`), watermark backpressure, dynamic worker autoscaling, SMT sibling steal ordering | Lock-Free Shared Control Slab |
| **`$std::routines::scope`** | `TaskScope` (structured concurrency), `JoinHandle`, `StopToken` plumbing, timers, `Deadline` | `$tier2_dram` (small control blocks) |
| **`$std::routines::attach`** | `$@` Python-style decorator descriptors, `$wrap($target)` / `$preserve_meta`, container/pipeline/FSM attachment adapters | Zero-Cost Monomorphized |

## 1.2 `$default` Standard Library Ingestion & Implicit Prelude Resolution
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

## 1.3 Scheduler design (normative reference behaviour)

The runtime is an **M:N work-stealing scheduler** (Go GMP model extended with SMT-aware stealing and a priority ring). Terms: **G** = a routine (any tier), **P** = a *processor context* (one per active worker; owns a local queue and a timer heap), **M** = an OS thread (a *hyperthread* binding of section 3) that runs one P at a time.

| Mechanism | Behaviour |
| :--- | :--- |
| **Local queue** | per-P `ChaseLevWorkStealingDeque` of capacity 256 (power of two, resizable only for `$p2` bulk lanes up to `2^20`) plus a one-slot `runnext` LIFO slot: a routine woken by the running routine (channel hand-off) runs next on the same P, preserving cache locality and giving channel ping-pong ~1 context switch per message. `runnext` inherits the remaining quantum so two ping-ponging routines cannot starve the queue. |
| **Priority lanes** | each P has three rings `$p0` (nano/hazard recovery, bypass), `$p1` (netpoller wakes, micro continuations), `$p2` (bulk routines). Dispatch order is `p0 > p1 > p2` with an *aging* rule: a `p2` item waiting more than `4 * preempt_quantum_us` is promoted one lane, so bulk work is never starved. |
| **Global queue** | one MPMC injector for overflow (a local deque full) and for work spawned from non-worker threads; consulted by every P on each 61st scheduling tick (fairness against local-queue monopolies) and whenever a P's local lanes are empty. |
| **Stealing** | an idle P picks victims by `StealTopology`: SMT sibling (L1/L2 shared) -> same-L3 cores -> same-socket -> remote NUMA node; it steals **half** of the victim's deque (at least 1) with one CAS on `top`; at most one *spinning* thief per socket at a time (bounded 4 rounds of `spin_loop_hint`) to avoid thundering herds; then the M parks on a futex (`futex_wait`/`WaitOnAddress`/`os_sync_wait_on_address`) after publishing "P idle". |
| **Netpoller** | `$p1` wakes originate from the `$std::io::async` completion ring (`io_uring` CQEs, IOCP packets, kqueue events); a worker with nothing to run blocks *in the poller* (not in a futex) so I/O readiness wakes it directly. Timer expirations are delivered as `$p1` wakes. |
| **Timers** | per-P 4-ary min-heap of `(deadline_ns, routine)`; the earliest deadline over all Ps bounds the poller timeout; timer migration on P handoff is O(log n). |
| **Blocking calls (`sysmon`)** | all Vetra I/O is asynchronous, so only blocking `$extern` FFI calls (see the PENDING note below) and `SYNC-GATE`s can hold an M: a background `sysmon` thread (wake interval 20 us backing off to 10 ms when idle) retakes the P from an M that has been in a blocking call for more than 20 us and hands it to another M (spawned up to `max_os_threads`, default `4 * hyperthreads`). |
| **Preemption** | *cooperative*: at `$yield`, at `await`, and at the stack-check prologue of `$routine` frames (cost: one compare against the stack guard). *Asynchronous* (`$routine` tier only, when `LanguageRoutineDescriptor.$preempt_safe`): a timer signal / `SuspendThread` stops a routine that has run longer than `preempt_quantum_us` (default 250 us) at the next safepoint (loop back-edge or call; safepoint maps are emitted for functions without `@noyield`). `$micro_routine` and `$nano_routine` are **run-to-completion between explicit `$yield` points** and are never preempted; `$pico_routine` lanes execute in lockstep within one instruction stream. |
| **Stacks** | `$routine` stacks are segmented `$vmem` regions with an initial size of 2-8 KiB chosen by static frame analysis (default 4 KiB); the prologue check grows by doubling (hot-split mitigation: a segment boundary crossed more than 16 times per ms is promoted to a contiguous doubling). Stack overflow beyond `max_stack_bytes` (default 256 MiB virtual, 1 MiB when `SpawnOptions.stack_hint_bytes` selects the small class) raises `ERR_RTN_STACK_OVERFLOW` as a routine-local `$panic`. `$micro_routine` frames are fixed (`$frame_limit`), `$nano_routine` use registers only. |
| **Determinism** | `$deterministic` builds seed the steal-victim and `$select` random streams from the routine id and run all Ps on a single-queue replay scheduler so a recorded schedule can be replayed (`vetra test --sched-replay <seed>`). |

> **PENDING CONVENTION (R2-C2-02)**: the scheduler needs to know that an `$extern` call may block an OS thread (`sysmon` handoff, section 1.3). Conventions define no attribute for it; proposed form `@blocking` on the `$extern` declaration (default: assume non-blocking, as the FFI chapter specifies for pure C calls). Until adopted, blocking FFI must be wrapped by the caller in `spawn_routine_with(..., SpawnOptions { tier <- RoutineTier::Thread })`, which runs it on a dedicated OS thread.

## 1.4 Execution classes (this library)

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | `try_send`, `try_recv`, `try_steal`, pipeline stage bodies, `StageLatchBuffer.latch`, `SuperscalarReorderBuffer.*`, `RoutineWaitGroup.add/done`, `StopToken.stop_requested`, `TrafficControllerGovernor.metrics()`, direct (inline) calls of any routine | never park the caller |
| **ASYNC** | `spawn_*` / `~>` (returns `$handle[R]`; ring-slot commit is the atomic `__pipeline__` slot gate, < 50 ns), `chan.send` on a full channel, `chan.recv` on an empty one, `RoutineWaitGroup.wait`, `TaskScope.join`, `JoinHandle.join`, `sleep`, `$select`, `parallel_for`, `bulk_scatter_gather`, rendezvous hand-off | suspend only the *routine* (park/unpark through the scheduler); the OS thread keeps running other routines; completion through `$intr_cycle`; a full spawn ring yields cooperatively and retries |
| **SYNC-GATE** | the `__pipeline__` ring-slot commit of a spawn/enqueue (engine-internal), top-half ISR acknowledgement for interrupt-driven wakes, `$flush` of in-flight `$rob` speculative state on a capability/ECC trap, constant-time zeroisation of a cancelled routine's secret frames | the minimal engine gates; nothing in this library exposes a blocking wait |

Because blocking-looking calls are explicit: `wg.wait()`, `ch.send(v)` and `ch.recv()` are **ASYNC** and are written `await wg.wait()` etc. (the operators `ch <- v` / `x <- ch` of [`constants,notations-and-operators.md`](../../conventions/constants,notations-and-operators.md) are the same operations in operator form).

## 1.5 `ExecutionModel` Versus Flynn's Taxonomy and SIMT, and How `$pl` and `$ppl` Use It

`SISE`, `SIME`, `MISE`, `MIME` are the four values of the `$threading` (also written `$model` in `$bulk` blocks) property of a `$pl` pipeline; their definitions are those of [`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) Section 20, [`memory-safety.md`](../../engines/memory-safety.md) 5.2 and [`interpreter-engine.md`](../../engines/interpreter-engine.md) Section 7. They resemble Flynn's SISD, SIMD, MISD and MIMD but are **not** the same, and informal mappings (including the one in a reviewed conversation about CPU and GPU kernels) must be corrected as follows.

| Vetra model | Definition in the conventions | Flynn analogue | CPU realisation | GPU realisation | Common mis-mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `SISE` | one instruction stream, one execution (serial, cycle-exact when `$pipelining <- none`) | SISD | one thread, scalar registers, `issue_width <- 1`; control code, shape checks, scalar tails of vector loops | one thread of one warp (rare) | none |
| `SIME` | one instruction stream drives several executions in lock-step; lanes read or write disjoint slices of one `$mut_ref` | SIMD, **and** the data-parallel half of SIMT | AVX2/AVX-512/NEON/SVE lanes, `$pico_routine` predicated by mask registers | a warp or wavefront (32/64 lanes) with per-lane predication; there is **no separate SIMT model**: divergence is a `SIME` property reported by the `W_SIME_DIVERGENT` lint, and per-thread program counters are an implementation detail | listing SIMT as a fifth model; treating tensor-core, AMX or systolic-array instructions as `MISE` |
| `MISE` | **three redundant instruction streams on the same data with a majority vote** (triple modular redundancy); only the voter writes the target; 2-of-3 bit-exact agreement commits, otherwise `ERR_RTN_ROB_SPECULATION_SQUASHED` and one replay | none (Flynn's MISD has essentially no products; systolic arrays are usually classed as SIMD/MIMD hybrids) | three cores or hardware threads in lock-step plus a voter | not used for throughput | "multiple instruction, single data = systolic array / tensor core / AMX" is wrong in Vetra: an AMX `tdpbf16ps`, a tensor-core `mma` or a TPU matrix unit executes **one** instruction over a tile, which is `SIME` with tile-shaped lanes |
| `MIME` | several independent instruction streams on separate owned buffers, handed over by `$move` with Release/Acquire at the ring hand-off | MIMD | OS threads, `$worker_pool`, `ThreadPool`, handles; `issue_width <- W` | several streams/SMs/devices, `$handle` per device | "OpenMP loop = MIME" is only true when the chunks run different code; a static `parallel_for` of one kernel is `MIME` for distribution and `SIME` inside each chunk |

The expansion "Single/Multiple Execution" is the conventions' (the last letter is the *execution* of an instruction stream, which is why `MISE` is voting redundancy); the reviewed text expanded the same acronyms as "Single Execution/Data" and defined `MISE` by systolic arrays, which contradicts every engine document. **Layering rule for a CPU kernel (the two-tier design of tensor libraries, in Vetra terms)**: tier 1 is `MIME` (partition the iteration space across workers in chunks of at least the grain of `std-concurrency-library.md` 6.1, boundaries rounded to the cache line so two workers never write one line, `std-mem-library.md` 3.1.1); tier 2 is `SIME` (vector body over the chunk, mask or scalar `SISE` tail: `$std::simd` `TailMode`); the pipeline that expresses it is `$pl: (... $threading <- MIME; $pipelining <- parallel; $issue_width <- W)` whose parallel stage calls a `SIME` kernel. Per-element work below the grain, memory-bound loops (the speedup of threads stops at the DRAM bandwidth) and tiny arrays belong in `SISE` or a single `SIME` call; the measured thresholds are in `std-simd-library.md` section 11 and `std-concurrency-library.md` 6.1.

**`$ppl` is not a threading model.** `$ppl` / `$parampipeline` is the differentiable parametric pipeline container (`PARAMPPL[stages:sched:mb]`, [`datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md) 5A) used to build networks; it has no `$threading` field. Its `sched` (GPipe, 1F1B, ZeroBubble) and `mb` (micro-batches) are a *pipelining* choice over stages, the counterpart of `$pipelining <- parallel` with `$issue_width` equal to the number of micro-batches in flight; running its stages on several devices is `MIME`, and each stage's kernels are `SIME`. So the executable `$pl` carries `{threading, pipelining, issue_width}` and the parametric `$ppl` carries `{stages, sched, mb}` plus the `$static` coercion law; a `$pl` that drives a `$ppl` stage chooses its `$threading` as above.

Naming inconsistencies found (not edited here, they are in other documents): `std-backend-library.md` and `std-encoding-library.md` write `$parallelism <- "SISE"`/`"SIME"` (string) and several science/ml documents the shorthand `$pl: (serial, SIME)`, while the conventions and this library write `$threading <- SISE` (bare token) with `$pipelining` as a separate key. `PENDING CONVENTION (R5-MEM-06)`: the canonical key is `$threading` with bare tokens; the other spellings need an alias rule or a rewrite.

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

Additional enums introduced by the structured-concurrency and channel APIs:

```vetra
$enum: RoutineState {
    Created, Runnable, Running, Parked, Preempted, Completed, Cancelled, Panicked
}

$enum: ChanState {
    Open, ClosedDraining,   # closed for send, items remain
    ClosedDrained           # closed and empty
}

$enum: CancelReason {
    Requested,              # StopSource.request_stop()
    ParentCancelled,        # propagated from the enclosing TaskScope
    DeadlineExceeded,
    SiblingPanicked,        # TaskScope fail-fast
    Shutdown                # runtime teardown
}

$enum: SchedulePolicy {
    WorkStealing,           # default
    GlobalFifo,             # single shared queue (debug, fairness tests)
    ThreadPerRoutine,       # 1 M per G for blocking FFI heavy code
    ReplayDeterministic     # single-queue replay scheduler ($deterministic builds)
}

$enum: TcAdmission {
    Admit, AdmitDegraded, Defer, Shed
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

Spawn/scope control structs (round 2):

```vetra
$struct: SpawnOptions {
    RoutineTier tier <- RoutineTier::LanguageRoutine;
    TcPriorityTier priority <- TcPriorityTier::P2BulkRoutine;
    string pool_name <- "default_ht_pool";
    uint32 stack_hint_bytes <- 0;           # 0 = static frame analysis; > 0 overrides initial stack
    bool detached <- false;                 # handle dropped without await is detached; errors go to the $tc supervisor
    string name <- "";                      # shown in profilers and panic reports (<= 31 bytes)
    uint16 numa_node <- 0xFFFF;             # 0xFFFF = any
}

$struct: ChannelStats {
    uint64 sent;
    uint64 received;
    uint64 parked_senders_peak;
    uint64 parked_receivers_peak;
    uint64 high_watermark_hits;
    uint64 dropped_on_close;
}

$struct: PanicInfo {
    uint64 routine_id;
    string name;
    string message;
    $list[uint64]: backtrace;
}

# `Deadline`, `sleep` and `sleep_until` are those of [`$std::time`](std-time-library.md) section 7.4 (absolute monotonic deadlines; ASYNC waits on the timer wheel); they are re-used here, not redefined.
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

## 4.1 Channel API (typed, ASYNC where it can wait)

```vetra
$enum: SendFailure { Closed, Full }                 # try_send outcomes carried back with the value
$enum: RecvFailure { Closed, Empty }

$class: "BoundedMpmcChanRing"[T] {
    $attr: capacity: uint64;                      # power of two >= 2 (rounded up); `capacity <- 0` selects the rendezvous variant
    $attr: high_watermark: uint8;
    $attr: low_watermark: uint8;
    $attr: count: atomic[uint64];

    $fn:"new"(uint64 capacity) -> Result[BoundedMpmcChanRing[T], RoutinesError];
    $fn:"send"(T val) -> $handle[Result[void, RoutinesError]];                 # ASYNC: parks the sender only while full; Err(ERR_RTN_CHANNEL_CLOSED_SEND) if closed
    $fn:"recv"() -> $handle[Result[T, RoutinesError]];                         # ASYNC: parks the receiver only while empty; Err(ERR_RTN_CHANNEL_CLOSED_EMPTY) when closed+drained
    $fn:"try_send"(T val) -> Result[void, (SendFailure, T)];                      # COMPUTE: gives the value back on Full/Closed
    $fn:"try_recv"() -> Result[T, RecvFailure];                                   # COMPUTE
    $fn:"send_timeout"(T val, Deadline d) -> $handle[Result[void, RoutinesError]];   # ERR_RTN_TIMEOUT
    $fn:"recv_timeout"(Deadline d) -> $handle[Result[T, RoutinesError]];
    $fn:"close"() -> void;                                                      # idempotent; wakes all parked senders (with Err) and receivers (drain, then Err)
    $fn:"len"() -> uint64;
    $fn:"state"() -> ChanState;
    $fn:"stats"() -> ChannelStats;
    $fn:"sender_clone"() -> BoundedMpmcChanRing[T];                             # shares the ring; channel closes when the last sender handle drops

    # $@ Decorator Hook: wraps a target container, class, or function with MPMC channel streaming
    $fn:"$wrap"[Target](Target target) -> Target;
}
```

Algorithm and memory ordering of the ring (Vyukov bounded MPMC): each cell has a `sequence: atomic[uint64]`; a producer claims `enqueue_pos` by CAS (`Relaxed`), checks `cell.sequence == pos` (`Acquire`), writes the value, then `cell.sequence.store(pos + 1, Release)`; a consumer mirrors this with `pos + 1` / `pos + capacity`. `try_send` is `O(1)` lock-free (a failed CAS means another producer made progress); blocking sends add a parked-waiter list (intrusive, lock-free) that is signalled when `sequence` advances. FIFO order is guaranteed *per producer*; the global order is the order of successful `enqueue_pos` CAS. A value moved into `send` is owned by the channel until received; dropping a channel with items runs their `$drop` (counted in `ChannelStats.dropped_on_close`). Capacity `0` is a **rendezvous** channel: `send` completes only when a `recv` has taken the value (the `UnbufferedRendezvousChan` fast path hands the value register-to-register through the parked receiver's frame, no ring).

`PriorityTieredChan[T]` exposes the same API plus `send_p0(T)`, `send_p1(T)`, `send_p2(T)`; `recv` drains lanes in priority order with the aging rule of section 1.3, so a flood of `p2` items never delays a `p0` item by more than one in-flight dequeue.

## 4.2 Work-stealing deque, reorder buffer and slab arena

```vetra
$class: "ChaseLevWorkStealingDeque"[T] {
    $attr: capacity: uint64;
    $attr: worker_owner_id: uint32;

    $fn:"new"(uint64 initial_capacity <- 256) -> ChaseLevWorkStealingDeque[T];
    $fn:"push_bottom"(T task) -> void;                            # owner only; grows (doubles) when full, old ring reclaimed by epoch
    $fn:"pop_bottom"() -> Option[T];                              # owner only; wait-free except for the last-element race (CAS on top)
    $fn:"steal_top"() -> Option[T];                               # any thread; one CAS; None on empty or lost race
    $fn:"steal_half"(&mut ChaseLevWorkStealingDeque[T] into) -> uint64;     # batch steal used by the scheduler
    $fn:"len_hint"() -> uint64;

    $fn:"$wrap"[Target](Target target) -> Target;
}

$class: "SuperscalarReorderBuffer"[T] {
    $attr: entries: $arr[RobReorderEntry, 128];
    $attr: head_seq: atomic[uint32];
    $attr: tail_seq: atomic[uint32];
    $attr: commit_width: uint8;

    $fn:"allocate_slot"() -> Option[uint16];                      # None when the ROB is full (the issue stage then stalls: HazardKind::Structural)
    $fn:"mark_completed"(uint16 idx, T value) -> void;
    $fn:"mark_exception"(uint16 idx, uint16 code) -> void;
    $fn:"retire_in_order"() -> uint8;                             # retires up to commit_width completed head entries; stops at the first incomplete or exceptional one
    $fn:"flush_after"(uint32 epoch) -> void;                      # squash every entry younger than `epoch`, reset tail

    $fn:"$wrap"[Target](Target target) -> Target;
}

$class: "MicroFrameSlabArena" {
    $fn:"new"(uint32 slabs <- 4) -> Result[MicroFrameSlabArena, RoutinesError];
    $fn:"alloc_frame"() -> Option[$tny-ptr];                      # 16-bit slab-local pointer; None when all slabs are full
    $fn:"free_frame"($tny-ptr p) -> void;
    $fn:"live_frames"() -> uint64;
}
```

ROB semantics: entries are allocated in program order (`tail_seq` advances), complete out of order, and retire strictly in order from `head_seq`; an `exception_bit` entry reaching the head triggers `$flush` of everything younger (precise exceptions) and the exception is delivered exactly once. `flush_after(epoch)` is idempotent. Chase-Lev memory ordering: owner `push_bottom` stores the slot then `bottom.store(b+1, Release)`; thief `steal_top` loads `top` (`Acquire`), fences `SeqCst`, loads `bottom`, reads the slot, CAS on `top` (`SeqCst`); ring growth publishes the new ring with `Release` and old rings are freed after a quiescent epoch.

---

# 5. CORE ORCHESTRATION & PIPELINE CLASSES (`$cls` / `$obj`)

Every orchestrator class below supports standalone construction **AND** Python-style `$@` decorator attachment via `$wrap($target)`:

1. **`MultiScaleRoutineEngine`**: Unified runtime spawning and lowering tasks across Tier 4 (`$hyperthread`/`$thread`), Tier 3 (`$routine`), Tier 2 (`$micro_routine`), Tier 1 (`$nano_routine`), and Tier 0 (`$pico_routine`).
2. **`HyperthreadWorkerPool`**: Elastic H-T-W-R pool mapping SMT siblings (`H`) and OS threads (`T`) to workers (`W`) running Chase-Lev work-stealing deques and `sysmon` syscall handoffs.
3. **`TrafficControllerGovernor` (`$tc`)**: Enforces `$p0/$p1/$p2` priority lanes, watermark backpressure (`$stall` on `$high_watermark`, `$resume` below `$low_watermark`), locality-ordered `$steal`, dynamic worker autoscaling, and elastic `CPU <-> GPU` compute + `RAM/VRAM <-> ZRAM/Storage` movement (via [`__stackpointer__`](../../conventions/dunder-variables-and-special-identifiers.md)) so heavy-parameter DL workloads and high-traffic bursts never halt from `oom`, `cpufull`, or `gpufull`.
4. **`SerialPipelineController`**: Drives scalar in-order `IF -> ID -> EX -> MEM -> WB` stages separated by `$latch` registers with RAW `$forward` bypasses, `$stall` hazard bubbles, and `$flush` recovery.
5. **`ParallelSuperscalarPipeline`**: Drives `W`-wide multi-issue reservation stations (`||>`), out-of-order `MIME`/`SIME` worker dispatch, and strict in-order `$rob` retirement.
6. **`UnpipelinedMonolithicRunner`**: Executes sequential `SISE` tasks with `$pipelining: none` (zero latch/hazard overhead, deterministic latency).
7. **`ChannelSelectMultiplexer`**: Fair randomized readiness poller backing `$select` across channels, `$timeout`, and `$default`.
8. **`RoutineWaitGroup`**: Cache-padded atomic barrier parking only the waiting `$routine`/`$micro_routine` without blocking OS threads.
9. **`BulkExecutionOrchestrator`**: Top-level meta-decorator automatically selecting optimal tier (`Language`/`Micro`/`Nano`/`Pico`), execution model (`SISE`/`SIME`/`MISE`/`MIME`), and pipelining mode (`none`/`serial`/`parallel`) for bulk loops and arrays.
10. **`CapabilityAttachmentResolver`**: Compiler & runtime `$@` decorator resolution engine verifying `AttachTargetKind` contracts, `$preserve_meta` metadata copying, and `Send`/`Sync` safety.
11. **`TaskScope`**: structured-concurrency nursery (section 11): every routine spawned in a scope is joined before the scope exits; failure/cancel propagates.

```vetra
$cls: ($name <- "TrafficControllerGovernor") {
    $attr: policy: TrafficControllerPolicy;
    $attr: metrics: TcWatermarkMetrics;

    $build: (TrafficControllerPolicy policy) {
        $cslf.policy = policy;
    }

    $method: "admit_task"(NanoRegQuantum q) -> TcAdmission;                        # COMPUTE: P0 always Admit; P1/P2 per watermark state
    $method: "balance_smt_steals"() -> uint32;                                    # returns tasks migrated this round
    $method: "check_watermarks"() -> BackpressureAction;
    $method: "metrics"() -> TcWatermarkMetrics;
    $method: "set_policy"(TrafficControllerPolicy p) -> Result[void, RoutinesError];   # ERR_RTN_WATERMARK_INVERTED when low >= high
    $method: "route_heavy_workload"(ElasticComputeMemPolicy elastic_cfg) -> SaturationTelemetrySnapshot;

    # Python-style Decorator Entrypoint for $@ TrafficControllerGovernor(...)
    $method: "$wrap"[Target](Target target) -> Target {
        @preserve_meta;
        $ret target;
    }
}

$fn:"tc_route_heavy_workload"(ElasticComputeMemPolicy elastic_cfg) -> SaturationTelemetrySnapshot;
$fn:"tc_avoid_halt_on_pressure"(uint8 high_wm_pct <- 85) -> bool;
$fn:"tc_dispatch_hetero_coexec"(BulkTaskBatchHeader batch, HeteroCoExecMeshPolicy mesh_cfg) -> SaturationTelemetrySnapshot;
```

`route_heavy_workload` contract (the elastic policy of [`memory-safety.md`](../../engines/memory-safety.md) as seen from the scheduler): enforces host/VPS singleton arbitration across all attached `.vtra` task namespaces (prevents `E8310` collisions); spawns `2^k` async `$tc_worker_clone` / GOT / mover clones when ring pressure >= 75% and despawns them after cooldown <= 25%; enforces `$p0` preemptive compute shielding (`bg_bw_cap_pct <= 15%`) and anti-thrash cooldown hysteresis; runs `$p2` ECC scrubbing (`E8312`), periodic single-slot lossless AEAD checkpointing in `$boot_hot_ckpt_zone` (`E8314`), immediate delete on clean exit or `30m..7d` fault retention, and `PWR_FAIL` `IST1/IST2` drain (`E8313`); on L1 async ring overflow / clone fault (`E8311`) it falls back to a sibling steal or a `$p1` inline drain; on L4 GPU/link loss it performs zero-drop CPU/DRAM remigration. It returns a `SaturationTelemetrySnapshot` sampled *after* the action (all fields are instantaneous percentages, `storage_spill_bytes` cumulative).

```vetra
$cls: ($name <- "ParallelSuperscalarPipeline") {
    $attr: issue_width: uint8;
    $attr: forwarding_enabled: bool;
    $attr: rob: SuperscalarReorderBuffer[uint64];

    $build: (uint8 issue_width, bool forwarding_enabled) {
        $cslf.issue_width = issue_width;
        $cslf.forwarding_enabled = forwarding_enabled;
    }

    $method: "dispatch_wide"(BulkTaskBatchHeader batch) -> $handle[uint64];          # ASYNC: returns retired item count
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
        $cslf.hyperthreads = hyperthreads;
        $cslf.os_threads = hyperthreads;
        $cslf.tier = tier;
        $cslf.steal_topology = StealTopology.SmtSiblingFirst;
    }

    $method: "resize"(uint16 hyperthreads) -> Result[void, RoutinesError];           # elastic: park/unpark workers, never kills a running routine
    $method: "stats"() -> WorkerStealStats;
    $method: "shutdown"() -> $handle[void];                                          # ASYNC: drains queues, joins workers
    $method: "$wrap"[Target](Target target) -> Target {
        @preserve_meta;
        $ret target;
    }
}

$cls: ($name <- "SerialPipelineController") {
    $attr: stages: uint8;
    $attr: forwarding_enabled: bool;
    $method: "clock"() -> void;                                                      # COMPUTE: advance one clock edge of every latch
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "UnpipelinedMonolithicRunner") {
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "MultiScaleRoutineEngine") {
    $method: "spawn"[F](F task, SpawnOptions opts) -> JoinHandle[void];
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "ChannelSelectMultiplexer") {
    $method: "poll_ready"(Arr[uint64:64] chan_ids, uint32 timeout_us) -> $handle[int32];   # ASYNC: index of the ready arm, -1 on timeout; random tie-break
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "RoutineWaitGroup") {
    $attr: pending: atomic[uint64];
    $method: "add"(uint64 delta) -> void;                                            # COMPUTE
    $method: "done"() -> Result[void, RoutinesError];                                # Err(ERR_RTN_WAITGROUP_UNDERFLOW) if pending == 0
    $method: "wait"() -> $handle[void];                                              # ASYNC: parks only the waiting routine
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "BulkExecutionOrchestrator") {
    $attr: model: ExecutionModel;
    $attr: mode: PipelineMode;
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "CapabilityAttachmentResolver") {
    $method: "verify_contract"(AttachmentDescriptor desc, AttachTargetKind kind) -> Result[void, RoutinesError];   # ERR_RTN_ATTACH_CONTRACT_VIOLATION
}
```

Contracts: `RoutineWaitGroup.wait` returns when `pending == 0`; `add` after a `wait` has started is allowed (the waiter re-checks) but `add` on a group whose `wait` already returned is a new generation. `HyperthreadWorkerPool.resize` below the number of Ps currently running a non-preemptible `$micro_routine` defers the shrink until the next quiescent point. `TrafficControllerGovernor.admit_task` is lock-free: it reads the three lane depths with `Relaxed` loads, so admission decisions can be stale by one scheduling tick (documented; backpressure is a control loop, not a hard limit, except `ShedIngress`, which is a hard reject).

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

## 6.1 Pipeline semantics (normative)

- **Latch protocol**: each `$latch[X]` is a double-buffered register (`StageLatchBuffer`) with a `valid` bit; a stage may write its output latch only when the downstream stage has consumed the previous value (ready/valid handshake); the `|>` operator compiles to this handshake, `||>` to a W-wide array of latches plus the ROB.
- **Hazards** (`HazardKind`): `RAW` is resolved by `$forward` (value routed from `StageLatchExMem.$alu_result` to the consumer's operand, zero bubbles) or, when no bypass exists (load-use), by a 1-cycle `$stall`; `WAR`/`WAW` are removed by tag renaming (`$rd_tag` allocation from the ROB), so they never stall; `Structural` (all `$worker_pool` workers busy or ROB full) stalls issue; `ControlBranch` mispredict triggers `$flush` of every in-flight entry with `epoch > mispredict_epoch`.
- **Epochs**: every latch entry carries `$epoch`; `$flush(target_stage)` increments the pipeline epoch and entries with an older epoch are dropped at the next latch read (no scan), so a flush is `O(1)` plus lazy reclamation.
- **Throughput model**: an `S`-stage serial pipeline with no hazards retires one item per `max(stage latency)`; the 8-wide parallel pipeline retires up to 8 items per ROB commit cycle; observed speedup over `pl_unpipelined_sise_deterministic` is bounded by `min(W, workers)` and by Amdahl's law on the serial `IF`/`WB` stages.
- **Determinism**: `MISE` voting commits only when 2 of 3 lanes agree (bit-exact); a 3-way disagreement raises `ERR_RTN_ROB_SPECULATION_SQUASHED` for the item and replays it once.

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

All functions and decorators below can be invoked directly OR attached via `$@` above target functions, classes, containers, structs, pipelines, state machines, or usage sites. Spawn functions are **ASYNC**: they commit a descriptor to a `$tc` ring and return immediately (statement-level `~>` is their operator form).

```vetra
$fn:"spawn_routine"[F](F task, string tc_name) -> JoinHandle[void];
$fn:"spawn_routine_with"[F, R](F task, SpawnOptions opts) -> JoinHandle[R];
$fn:"spawn_micro"[F](F task, string pool_name) -> $handle[$tny-ptr];                # fails with ERR_RTN_FRAME_TOO_LARGE at compile time if captures exceed the 256-byte frame
$fn:"spawn_nano"[F](F quantum, TcPriorityTier prio) -> void;
$fn:"spawn_pico_warp"[F](F lane_kernel, uint64 active_mask) -> void;

$fn:"parallel_for"(uint64 start, uint64 end, uint32 chunk, $nano_routine body) -> $handle[void];
$fn:"bulk_scatter_gather"[T, U](Arr[T:N] inputs, $pl pipe, $tc governor) -> $handle[Arr[U:N]];

$fn:"chan_make"[T](uint64 capacity) -> Result[BoundedMpmcChanRing[T], RoutinesError];
$fn:"chan_select"(Arr[uint64:64] handles, uint32 timeout_us) -> $handle[int32];

$fn:"tc_register_pool"(string pool_name, TrafficControllerPolicy policy) -> Result[void, RoutinesError];   # ERR_RTN_WATERMARK_INVERTED / ERR_RTN_POOL_NOT_FOUND
$fn:"tc_steal_from_sibling"(uint32 core_id) -> bool;                                 # COMPUTE: one steal attempt

$fn:"yield_now"() -> void;                                                           # $yield as a function (cooperative)
$fn:"current_routine_id"() -> uint64;
$fn:"hint_spin"() -> void;                                                           # spin_loop_hint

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

Spawn contract: a task closure captures by *move*; every captured value must be `Send` (else `ERR_RTN_NON_SEND_CAPTURE`, a compile-time borrow-checker error, never a runtime check); `$micro_routine` captures must fit the frame (`<= 256 B` payload); `$nano_routine` captures live in registers (`<= 8 GPRs`); `$pico_routine` captures are lane-uniform scalars. The returned `JoinHandle[R]` (section 11.2) yields `Result[R, RoutinesError]`; a routine that `$panic`s completes its handle with `ERR_RTN_JOIN_PANICKED` and reports `PanicInfo` to the `$tc` supervisor; dropping a `JoinHandle` detaches the routine.

---

# 9. THE `$@` PYTHON-STYLE DECORATOR & CAPABILITY-ATTACHMENT OPERATOR

Just as **`@`** works in Python decorators, **`$@`** attaches any container, pipeline, state machine, struct, function/routine, or class exported by `$std::routines` (or custom user decorators) directly **above a declaration** OR **above a usage/call/block site**.

## 9.1 Bottom-Up Python Decorator Wrapping & Control Flow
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

## 9.2 Parameterless Decorators, Decorator Factories & Custom `$decorator` Authoring
- **Parameterless Decorator (`$@ CapName`)**: Compiler invokes `CapName.$wrap(target)`.
- **Parameterized Decorator Factory (`$@ CapName(arg <- val)`)**: Compiler invokes `CapName(arg <- val)` to obtain a configured wrapper callable, then calls `.wrap(target)` / `.$wrap(target)`.
- **Metadata Preservation (`@preserve_meta`, analog of `functools.wraps`)**: Copies `$name`, docstrings, type signature, and `$export` identity from `target` to the decorated wrapper unless intentionally altered.
- **Typing rule (conventions 8.2.5/8.2.7)**: a decorator may not change the target's signature; a decorator that introduces waiting (`tc_governed` admission under `$stall`, `pipelined` back-pressure) makes the wrapper `$async` and the *caller* sees `$handle[T]`. The stack of section 9.1 therefore changes the call type of `bulk_transform` to `$handle[Arr[Packet:4096]]` (explicit in the attached `$fn` signature `-> $handle[...]` when the target is declared this way; a plain `-> Arr[...]` target is wrapped by a COMPUTE-class variant that runs the stages inline).

## 9.3 Universal Target Compatibility & Usage-Site Decoration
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

## 10.1 Attaching Containers, Channels & Deques onto User Structs & Containers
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

## 10.2 Attaching Pre-Built `$pl` Pipelines & `$tc` Class Decorators onto User Functions & Loops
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

## 10.3 Attaching State Machines (`$stmac`) & Classes (`$cls`) onto User `$stmac` & `$cls`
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

## 10.4 Fan-out/fan-in with channels and a wait group (realistic worker pipeline)

```vetra
at $env:$path::$default <- "std.routines" get { "BoundedMpmcChanRing", "RoutineWaitGroup", "chan_make" }

$struct: Job { uint64 id; $list[u8]: payload; }
$struct: JobResult { uint64 id; uint32 checksum; }

$routine:"worker"(BoundedMpmcChanRing[Job] jobs, BoundedMpmcChanRing[JobResult] results, RoutineWaitGroup wg) -> void {
    loop {
        $match (await jobs.recv()) {
            Ok(job) => {
                await results.send(JobResult { id: job.id, checksum: crc32c(&job.payload) });
            },
            Err(_) => { break; }              # ERR_RTN_CHANNEL_CLOSED_EMPTY: closed and drained
        }
    }
    wg.done().unwrap();
}

$async $fn:"checksum_all"($list[Job] input) -> Result[$list[JobResult], RoutinesError] {
    $var: BoundedMpmcChanRing[Job] jobs <- chan_make[Job](64u64)?;
    $var: BoundedMpmcChanRing[JobResult] results <- chan_make[JobResult](64u64)?;
    $var: RoutineWaitGroup wg <- RoutineWaitGroup::new();

    for (w in 0..8) { wg.add(1u64); ~> $routine:"worker"(jobs.sender_clone(), results.sender_clone(), wg.clone()); }

    $var: u64 n <- input.len();
    ~> $routine:"feeder"(jobs.sender_clone(), input);          # sends all jobs, then closes `jobs`

    $var: $list[JobResult] out <- $list::with_capacity(n);
    for (i in 0..n) { out.push(await results.recv()?); }      # exactly n results; no polling, no blocked OS thread
    await wg.wait();
    $ret Ok(out);
}
```

---

# 11. STRUCTURED CONCURRENCY, CANCELLATION, TIMERS & `$select`

## 11.1 `TaskScope` (nursery) and cancellation

Unstructured detached spawning leaks work on error paths. `TaskScope` guarantees that **every routine spawned inside a scope has finished (or been cancelled and drained) before the scope exits**; the scope is the unit of cancellation and error propagation (Trio nursery, Kotlin `coroutineScope`, Java `StructuredTaskScope`, Rust `tokio::task::JoinSet`).

```vetra
$enum: ScopePolicy : u8 { FailFast = 0, CollectAll = 1 }

$class: "TaskScope" {
    $fn:"new"(ScopePolicy policy <- ScopePolicy::FailFast, string tc_name <- "default_ht_pool") -> TaskScope;
    $fn:"spawn"[F, R](F task, SpawnOptions opts <- SpawnOptions {}) -> JoinHandle[R];     # COMPUTE+ring commit; the routine receives the scope's StopToken
    $fn:"cancel"(CancelReason reason <- CancelReason::Requested) -> void;                  # sets the scope StopSource; propagates to children and nested scopes
    $fn:"join"() -> $handle[Result[void, RoutinesError]];                                 # ASYNC: waits for all children; FailFast: first Err/panic cancels siblings and is returned
    $fn:"stop_token"() -> StopToken;
    $fn:"child_count"() -> uint64;
}

$class: "JoinHandle"[R] {
    $fn:"join"() -> $handle[Result[R, RoutinesError]];        # ERR_RTN_JOIN_PANICKED if the routine panicked; ERR_RTN_CANCELLED if cancelled before completion
    $fn:"is_finished"() -> bool;
    $fn:"cancel"() -> void;                                   # cooperative: requests stop on this routine only
    $fn:"detach"() -> void;
    $fn:"id"() -> uint64;
}
```

Rules: (1) cancellation is **cooperative**: a routine observes it through `stop_token().stop_requested()` or by any `await` on a cancellable operation (channel ops, `sleep`, `$select`, I/O) which completes early with `Err(ERR_RTN_CANCELLED)`; compute-bound routines call `stop_token().check()` (returns `Err(ERR_RTN_CANCELLED)`) at loop boundaries; (2) `StopToken`/`StopSource` are those of [`std-concurrency-library.md`](std-concurrency-library.md); (3) cancelling a parent scope propagates `StopToken` to all child routines and drains them before the parent scope exits; children run their `$drop`s (resources are released; secret frames are zeroised in constant time); (4) `FailFast`: the first child that returns `Err` or panics cancels the siblings (reason `SiblingPanicked`), `join` returns that first error; `CollectAll`: all children run to completion and `join` returns the first error by spawn order; (5) a `TaskScope` dropped without `join` joins fire-and-forget in non-ISR contexts and reports leaked errors to the supervisor (a debug-profile lint `L_SCOPE_NOT_JOINED` fires).

## 11.2 Timers, `Deadline` and `sleep`

`$std::time::sleep(d)` parks the routine on the per-P timer heap (section 1.3); resolution is the poller timeout granularity (50 us on Linux with `io_uring` timeouts, 0.5-15 ms on Windows unless `timeBeginPeriod`/waitable timers are enabled by the platform layer); `Deadline` values are absolute monotonic nanoseconds from [`$std::time`](std-time-library.md), so retries do not drift. `send_timeout`/`recv_timeout`/`$select ... $timeout(d)` all arm the same timer heap and are cancelled (O(log n)) when the operation completes first.

## 11.3 `$select`

The `$select` statement of [`conditional,control-and-loops.md`](../../conventions/conditional,control-and-loops.md) section 10.2 is the language form of `ChannelSelectMultiplexer.poll_ready`: arms are `case v <- ch` (receive), `case ch <- v` (send), `$timeout(d)`, `$default`. Semantics: the arms are evaluated once (channel and value expressions), then (1) a non-blocking poll in a uniformly random order picks the first ready arm; (2) if none is ready and `$default` exists it runs; (3) otherwise the routine parks on *all* arms by enqueueing a waiter node (`O(arms)`, nodes in a `$tier0_cache` arena) and is woken by the first channel that completes, which atomically claims the select (CAS on the waiter's `fired` flag) so exactly one arm executes; (4) `$timeout(d)` arms the timer heap. A `$select` with no arms is `ERR_RTN_*` compile error (empty arm list); a closed channel's receive arm is always ready and yields the closed indication (`None`), a closed channel's send arm is ready and fails with `Err(ERR_RTN_CHANNEL_CLOSED_SEND)`. Fairness: random choice (reproducible under `$deterministic`).

```vetra
$async $fn:"supervise"(BoundedMpmcChanRing[Event] events, StopToken stop) -> Result[u64, RoutinesError] {
    $var: u64 handled <- 0u64;
    loop {
        $select {
            case ev <- events: {
                handle_event(ev);
                handled += 1u64;
            }
            case $timeout(250ms): {
                if (stop.stop_requested()) { break; }          # periodic cancellation poll
            }
        }
    }
    $ret Ok(handled);
}

$test: "task_scope_failfast_cancels_siblings" {
    $var: TaskScope scope <- TaskScope::new(ScopePolicy::FailFast);
    $var: JoinHandle[void] slow <- scope.spawn($lambda: await sleep(60_000_000_000u64));      # 60 s, cancelled early
    $var: JoinHandle[void] bad  <- scope.spawn($lambda: $panic("boom"));
    $var: Result[void, RoutinesError] r <- await scope.join();
    assert_eq(r, Err(RoutinesError::ERR_RTN_JOIN_PANICKED));
    assert_eq(await slow.join(), Err(RoutinesError::ERR_RTN_CANCELLED));
}
```

---

# 12. EXPORT DECLARATIONS (`$export`) & `$default` PRELUDE MANIFEST

Public APIs exported by [`std-routines-library.md`](std-routines-library.md) conforming to the 22-category `$export` taxonomy (and available globally under `$default` via `at $env:$path::$default <- "std.routines" get .`); one authoritative block:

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
        TaskScope,
        JoinHandle,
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
        attach_capability,
        spawn_routine_with,
        yield_now,
        current_routine_id,
        hint_spin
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
        SpawnOptions,
        ChannelStats,
        PanicInfo,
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
        AttachTargetKind,
        RoutineState,
        ChanState,
        CancelReason,
        SchedulePolicy,
        TcAdmission,
        ScopePolicy,
        SendFailure,
        RecvFailure,
        RoutinesError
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

# 13. BENCHMARKS, FORMAL VERIFICATION & DIAGNOSTIC GUARANTEES

| Diagnostic Code | Condition | Resolution |
| :--- | :--- | :--- |
| `E_RTN_NON_SEND_CAPTURE` | Cross-hyperthread `$routine` captures non-`Send` reference | Rejected by `$borrow_checker`; wrap in `$chan` or `Shared[T]` |
| `E_RTN_PICO_ALLOC_FORBIDDEN` | Heap allocation attempted inside `$pico_routine` (`$warp_routine`) | Rejected at compile time; use register-resident `$tier0_cache` |
| `E_TC_WATERMARK_INVERTED` | `low_watermark >= high_watermark` in `TrafficControllerPolicy` | Rejected by `$comptime` validator |
| `E_RTN_FRAME_TOO_LARGE` | `$micro_routine` captures exceed the 256-byte frame | Rejected at compile time; box the payload or use a `$routine` |
| `E_RTN_SCOPE_NOT_JOINED` (lint) | `TaskScope` dropped without `join` | Warning in `debug`, error under `-D warnings` |

These compile-time diagnostics share their names with the runtime variants `ERR_RTN_NON_SEND_CAPTURE`, `ERR_RTN_PICO_ALLOC_FORBIDDEN`, `ERR_RTN_WATERMARK_INVERTED` and `ERR_RTN_FRAME_TOO_LARGE` of `RoutinesError` (a policy built at runtime through `set_policy` returns the runtime variant).

- **Throughput and speedup model**: attaching `pl_parallel_superscalar_rob_8w` + `HyperthreadWorkerPool` via `$@` overlaps stages and spreads independent items over workers; the achievable speedup over an unpipelined scalar loop is bounded by `min(issue_width, workers)` for the parallel stage and by Amdahl's law on the serial stages (`IF`, `WB`, the commit), not by `issue_width x pipeline_stages` as a naive product would suggest. While a **VPS/host-wide singleton `$tc` governor** arbitrates all concurrent `.vtra` files and task namespaces on the unified `$vmem` array (`E8310` collision prevention), it prevents queue overflow via `$high_watermark` `$stall` signals, enforces **`$p0` preemptive compute shielding (`$bg_bw_cap_pct: 15%`) + `$anti_thrash_cooldown_us` (`250us`) hysteresis**, dynamically **spawns `2^k` asynchronous worker/shard clones (`$tc_worker_clone`, `$got_shard_clone`, `$sp_mover_clone`) under exponential bursts and despawns them back to solo once load returns to minimal (`E8311` work-steal protected)**, drives asynchronous wait-free **combined `CPU + GPU + MPU` co-execution** with hardware fast-path `$vmem` cross-fetch (`< 1 ns` on coherent fabrics, `$hw_fastpath_no_syscall: true`), and cooperates with [`__stackpointer__`](../../conventions/dunder-variables-and-special-identifiers.md) (`memory-safety.md`) to elastically spill cold data (`RAM/VRAM <-> ZRAM/Storage`) under `cpufull` / `gpufull` / `oom`, scrub ECC bit-flips (`E8312`), flush `PWR_FAIL` traps (`E8313`), and emit **single-slot lossless hypercompressed backend-AEAD checkpoints** in `$boot_hot_ckpt_zone` (deleted immediately on clean exit; `30m..7d` TTL on fault before auto-reap, `E8314`) - surviving **L1 async ring saturation (`$p1` inline drain)** and **L4 GPU/CXL/NPU link failure (zero-drop CPU+DRAM remigration + `$tier5_storage` WAL, `E8309`)**.
- **Zero-Cost Decorator Release Lowering**: Under `release` and `realtime` build profiles, `$@` chains resolve and inline at compile time with zero dynamic wrapper indirection.
- **Borrow & ROB Safety**: Static `$borrow_checker` verification runs post-`$@`-expansion to guarantee `Send`/`Sync` channel moves and `$rob` strict in-order exception squashing across all worker tiers.
- **Deadlock freedom**: the library never holds a lock across a park; the only blocking relations are channel/wait-group waits, so the runtime deadlock detector (debug profile) runs a cycle check on the wait-for graph of parked routines when the whole scheduler goes idle with parked routines but no timers/IO pending, reporting `ERR_RTN_DEADLOCK_DETECTED` with each routine's park site.

---

# 14. EXTENDED API REFERENCE: TIER COMPARISON, ERRORS & PARITY (`$std::routines`)

## 14.1 Multi-Scale Routine Tier Comparison

| Tier | Stack / Frame Size | Spawn Latency | Context-Switch | Heap Alloc Allowed? | Target Hardware |
| :--- | :--- | :-: | :-: | :-: | :--- |
| `$routine` | Growable (4 KiB initial, 2-8 KiB by frame analysis) | ~40 ns | ~15 ns | Yes | M:N OS `$worker_pool` |
| `$micro_routine` | Fixed stackless `$struct` (<= 256 B) | ~8 ns | ~3 ns | Opt-in (`$tier2_dram`) | L2/L3 work-stealing deque |
| `$nano_routine` | Register-only (<= 64 B) | ~2 ns | < 1 ns | No | L1/SMT sibling core |
| `$pico_routine` | Vector lane registers | 0 ns (fused) | 0 ns (lockstep) | Forbidden (`E_RTN_PICO_ALLOC_FORBIDDEN`) | AVX-512 / GPU warp / NPU |

(Latencies are the reference-core design targets measured by `vetra bench` on a 3 GHz x86-64 core; they are budgets for the implementation, not guarantees on other hardware.)

## 14.2 Error enum `RoutinesError` (`E13980..E13999`) and edge cases

> **Registry note (was R2-C2-01)**: band `E13980..E13999` (`RoutinesError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E13980..E13999")
$enum: RoutinesError : u16 {
    ERR_RTN_NON_SEND_CAPTURE = 13980,
    ERR_RTN_CHANNEL_CLOSED_SEND = 13981,
    ERR_RTN_CHANNEL_CLOSED_EMPTY = 13982,
    ERR_RTN_PICO_ALLOC_FORBIDDEN = 13983,
    ERR_RTN_WATERMARK_INVERTED = 13984,
    ERR_RTN_ROB_SPECULATION_SQUASHED = 13985,
    ERR_RTN_CANCELLED = 13986,
    ERR_RTN_JOIN_PANICKED = 13987,
    ERR_RTN_TIMEOUT = 13988,
    ERR_RTN_CHANNEL_FULL = 13989,
    ERR_RTN_CHANNEL_EMPTY = 13990,
    ERR_RTN_POOL_NOT_FOUND = 13991,
    ERR_RTN_ATTACH_CONTRACT_VIOLATION = 13992,
    ERR_RTN_STACK_OVERFLOW = 13993,
    ERR_RTN_WAITGROUP_UNDERFLOW = 13994,
    ERR_RTN_FRAME_TOO_LARGE = 13995,
    ERR_RTN_DEADLOCK_DETECTED = 13996
}
```

- **Closed `$chan` semantics**: sending to a closed channel returns `Err(ERR_RTN_CHANNEL_CLOSED_SEND)`; receiving from a closed, non-empty channel drains remaining buffered items before returning `None` / `Err(ERR_RTN_CHANNEL_CLOSED_EMPTY)`. Closing an already closed channel is a no-op (not an error).
- **`$select` fairness**: when multiple `$select` channel arms are simultaneously ready, the runtime selects uniformly at random to prevent starvation.
- **Structured cancellation**: cancelling a parent `$routine` scope propagates `$StopToken` to all child routines and drains them before the parent scope exits.
- **Panics**: a `$panic` inside a routine unwinds that routine only (phase-1/2 unwinding of the error document), completes its `JoinHandle` with `ERR_RTN_JOIN_PANICKED`, and is reported once to the `$tc` supervisor; it never takes down the worker, other routines or the process (the main routine's panic still exits `101`).
- **Spawn from ISR**: only `spawn_nano` and `~> $micro_routine` with a pre-allocated frame (`MicroFrameSlabArena`) are legal from a hard top-half ISR (commit is the `__pipeline__` slot gate); `spawn_routine` there is `ERR_RTN_PICO_ALLOC_FORBIDDEN`-class misuse caught as `E8210`.

| Legacy ordinal / alias | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_RTN_001` / `E_RTN_NON_SEND_CAPTURE` | `ERR_RTN_NON_SEND_CAPTURE` | Non-`Send` capture moved across hyperthread `$routine` boundary |
| `ERR_RTN_002` / `CHANNEL_CLOSED_SEND` | `ERR_RTN_CHANNEL_CLOSED_SEND` | Send attempted on a closed `$chan` |
| `ERR_RTN_003` / `CHANNEL_CLOSED_EMPTY` | `ERR_RTN_CHANNEL_CLOSED_EMPTY` | Receive attempted on a closed and drained `$chan` |
| `ERR_RTN_004` / `E_RTN_PICO_ALLOC_FORBIDDEN` | `ERR_RTN_PICO_ALLOC_FORBIDDEN` | Dynamic heap allocation inside `$pico_routine` |
| `ERR_RTN_005` / `E_TC_WATERMARK_INVERTED` | `ERR_RTN_WATERMARK_INVERTED` | `low_watermark >= high_watermark` in `TrafficControllerPolicy` |
| `ERR_RTN_006` / `ROB_SPECULATION_SQUASHED` | `ERR_RTN_ROB_SPECULATION_SQUASHED` | Speculative `$rob` micro-op squashed due to misprediction or hazard, or MISE 3-way disagreement |
| (new) | `ERR_RTN_CANCELLED` | operation observed cooperative cancellation (`StopToken`) |
| (new) | `ERR_RTN_JOIN_PANICKED` | joined routine panicked |
| (new) | `ERR_RTN_TIMEOUT` | `send_timeout`/`recv_timeout` deadline elapsed |
| (new) | `ERR_RTN_CHANNEL_FULL` / `ERR_RTN_CHANNEL_EMPTY` | non-blocking `try_send` / `try_recv` outcomes (when carried as `RoutinesError`) |
| (new) | `ERR_RTN_POOL_NOT_FOUND` | `tc_name` / `pool_name` not registered |
| (new) | `ERR_RTN_ATTACH_CONTRACT_VIOLATION` | `$@` attachment violates the `AttachTargetKind` contract or `Send`/`Sync` rules |
| (new) | `ERR_RTN_STACK_OVERFLOW` | routine stack exceeded `max_stack_bytes` |
| (new) | `ERR_RTN_WAITGROUP_UNDERFLOW` | `done()` with no pending count |
| (new) | `ERR_RTN_FRAME_TOO_LARGE` | `$micro_routine` captures exceed 256 B frame |
| (new) | `ERR_RTN_DEADLOCK_DETECTED` | debug deadlock detector found a wait-for cycle |

Slots `E13997..E13999` are reserved. The ordinals are names only (error document section 8.9).

## 14.3 Parity with Other Standard Libraries & Test Guidance

| Feature | C++20/23 | Go | Rust | Java 21 | Python | Erlang/Kotlin | Vetra (`$std::routines`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Lightweight tasks | `std::coroutine` | `goroutine` | `tokio::spawn` | Virtual Threads | `asyncio.create_task` | Erlang process / Kotlin coroutine | `$routine`, `$micro_routine`, `$nano_routine` |
| Typed channels | - | `chan T` | `crossbeam` / `mpsc` / `tokio::sync::mpsc` | `BlockingQueue`, `SynchronousQueue` | `asyncio.Queue` | Kotlin `Channel` | `$chan[T]`, `BoundedMpmcChanRing`, rendezvous variant |
| Select | - | `select` | `tokio::select!` | - | `asyncio.wait(FIRST_COMPLETED)` | Kotlin `select` | `$select`, `ChannelSelectMultiplexer` |
| Work-stealing pool | - | GMP scheduler | `rayon` / `tokio` | `ForkJoinPool` | - | BEAM schedulers | `HyperthreadWorkerPool`, `ChaseLevWorkStealingDeque` |
| Structured concurrency | `std::jthread` + `stop_token` | `errgroup` (x/sync) | `JoinSet`, `tokio::task::scope` (3rd-party) | `StructuredTaskScope` (preview) | `asyncio.TaskGroup` | `coroutineScope` | `TaskScope` |
| Wait group | `std::latch` | `sync.WaitGroup` | `tokio::sync::Barrier` / `JoinSet` | `CountDownLatch` | - | - | `RoutineWaitGroup` |
| Timers | `std::this_thread::sleep_for` | `time.After` | `tokio::time::sleep` | `Thread.sleep` | `asyncio.sleep` | `delay()` | `sleep`, `Deadline`, `$timeout` |
| Back-pressure governor | - | - | `tower::limit` (3rd-party) | - | - | - | `TrafficControllerGovernor` (`$tc`) |
| Pipelining with hazards | - | - | - | - | - | - | `$pl` + `$latch`/`$forward`/`$stall`/`$flush`/`$rob` |
| SIMD-lane routines | `std::simd` | - | `std::simd` | Vector API | NumPy ufunc | - | `$pico_routine` |

**Migration (equivalent -> Vetra):** Go `go f(x)` -> `~> $routine:"f"(x)`; `ch := make(chan T, n)` -> `chan_make[T](n)`; `ch <- v` -> `await ch.send(v)` (or the operator form); `v := <-ch` -> `await ch.recv()`; `close(ch)` -> `ch.close()`; `select { ... }` -> `$select { ... }`; `sync.WaitGroup` -> `RoutineWaitGroup`; `context.WithCancel` -> `TaskScope` + `StopToken`; Rust `tokio::spawn(fut)` -> `spawn_routine(task, "default_ht_pool")`; `JoinHandle::await` -> `await handle.join()`; `rayon::par_iter().for_each` -> `parallel_for` / `$par_for`; Java `Executors.newVirtualThreadPerTaskExecutor().submit` -> `~> $routine`; `ForkJoinPool.invoke` -> `HyperthreadWorkerPool` + `bulk_scatter_gather`; Python `asyncio.gather` -> `TaskScope` + `join` / `CollectAll`; C++ `std::latch::wait` -> `await wg.wait()`.

**Not provided (N-A):** a GIL or per-interpreter lock (Python), OS-thread-per-task as the default model (`ThreadPerRoutine` policy exists for FFI-heavy code only), Erlang-style preemptive reduction counting and process mailboxes with selective receive (channels + `$select` cover the use cases), Java `synchronized`-based monitors on routines (use `$std::sync` primitives that park routines, not threads), Go's `runtime.Gosched` name (`yield_now`/`$yield`), unbounded implicit channel buffering (every non-rendezvous channel has an explicit capacity; the *unbounded* `$chan` of the operators doc is the `$list`-backed `UnboundedChan[T]` of [`std-sync-library.md`](std-sync-library.md), not part of this library's lock-free ring family).

- **Test guidance**: stress-test 10^5 concurrent `$micro_routine` spawns over `$chan` fan-in/fan-out under `vetra test --sched-fuzz`; verify `$tc` `$p0` shielding keeps `p99` latency bounded under 95% background `$p2` saturation; schedule-replay tests (`--sched-replay`) must reproduce a failing interleaving bit-for-bit; channel linearizability test (Wing-Gong checker) on `BoundedMpmcChanRing` with 4 producers x 4 consumers x 10^6 items (no loss, no duplication, per-producer FIFO); ROB property test: random completion order always retires in program order and `flush_after(e)` leaves no entry younger than `e`; `TaskScope` cancel-storm test: 10^4 nested scopes, cancel at random depth, all `$drop`s run exactly once.

```vetra
$test: "chan_mpmc_no_loss_no_dup" {
    $var: BoundedMpmcChanRing[uint64] ch <- chan_make[uint64](256u64).unwrap();
    $var: TaskScope scope <- TaskScope::new(ScopePolicy::CollectAll);
    for (p in 0..4) {
        $fn:"producer"() -> void { for (i in 0..250000) { await ch.send(p as uint64 * 1000000u64 + i as uint64).unwrap(); } }   # multi-line capture body: named $fn, not $lambda
        scope.spawn(producer);
    }
    $var: $list[$handle[uint64]] consumers <- $list::new();
    for (c in 0..4) {
        consumers.push(~> $routine:"drain_count"(ch.sender_clone()));
    }
    await scope.join().unwrap();
    ch.close();
    $var: uint64 total <- 0u64;
    for (h in consumers) { total += await h; }
    assert_eq(total, 1000000u64);
}

$bench: "chan_pingpong_rendezvous"(iterations: 20, warmup: 3) {
    $var: BoundedMpmcChanRing[uint64] a <- chan_make[uint64](0u64).unwrap();
    $var: BoundedMpmcChanRing[uint64] b <- chan_make[uint64](0u64).unwrap();
    ~> $routine:"echo"(a.sender_clone(), b.sender_clone());
    for (i in 0..100000) { await a.send(i as uint64).unwrap(); black_box(await b.recv().unwrap()); }
}
```
