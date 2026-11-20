# `$std::loom` part 1: Execution Units, Supervision, Control Loops & Scheduling

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-reference-tables-library.md) | [15](./std-loom-reference-tables-library.md) | [16](./std-loom-reference-tables-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 1. Execution Units, Supervision, Control Loops & Scheduling

Execution workers, lightweight routines, supervisors/hypervisors, feedback controllers, load balancers, arbiters/schedulers, polyglot runtimes, subprocess PTY runners, cron calendars, two-level job managers, and distributed compute cells.

## 1.1 Worker (`$std::loom::worker`)

> **Requirement Source**: `a worker needs:` (Catalog Entry **#1**, **16 requirement pillars**, Archetype Error: `E10715` / `ERR_LOOM_WRK_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: no (mut) | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) claim/heartbeat; O(K) sandbox probe & wipe

### 1.1.1 Requirement Pillar Traceability & Utility Coverage (16 / 16)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **hardware specs/requirements** | CPU/Core Architecture & ISA Extensions, Memory/RAM & HugePage Footprints, GPU/VPU/NPU/FPGA Accelerator Tiers & VRAM Capacities, Local NVMe/Scratch IOPS & Bandwidth, NIC/RDMA/NVLink Interconnect Topology, Thermal/TDP Envelopes, and Dynamic 0-255 Capability Level Scoring | `LoomWorker.execute_wipe_plan`, `WorkerExtension.on_wipe`, `LoomWorkerConfig`, `WorkerIsolationMode`, `LoomWorkerTelemetry`, `loom_wrk_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 2 | **a queue/pipeline** | Bounded/Unbounded Intake Queues, Priority & Preemption Lanes, Local Staged Execution Pipelines, Batching/Coalescing Buffers, Pull-Based Lease Claiming vs. Push-Based Dispatch, and Dead-Letter/Retry Sinks | `LoomWorker.renew_fenced_lease`, `loom_wrk_pl::probe_sandbox_tier`, `@LoomWorkerAttr`, `LoomWorkerTicket`, `loom_wrk_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 3 | **a process/function** | Pure Compute Routines, Stateful Actor/Handler Loops, Sandboxed Subprocesses, Container/MicroVM/WASM Guests, Compiled Native/GPU Kernels, and Serializable Continuation Closures | `LoomWorker.handoff_and_drain`, `loom_wrk_fsm`, `$state_wrk_active`, `LoomWorkerTicket`, `loom_wrk_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **a control signal interface** | Start, Stop, Pause/Quiesce, Resume, Graceful Drain, Preempt/Cancel with Reason & Grace Period, Checkpoint-Now, Handoff/Migrate, Hot-Reload Config, and Quarantine/Wipe Signals | `LoomWorker.handoff_and_drain`, `LoomWorker.execute_wipe_plan`, `WorkerExtension.on_checkpoint`, `WorkerExtension.on_wipe`, `loom_wrk_fsm`, `$state_wrk_draining` | `ASYNC` (`$tier2_dram`) |
| 5 | **State, Context & Memory Hierarchy** | Registers/Stack/Thread-Local Scratch, Pinned Host DRAM & Arena Pools, Device HBM/VRAM & Paged KV/Context Caches, Ephemeral Copy-on-Write Scratch Volumes, and Durable Checkpoint/Journal Stores | `LoomWorker.handoff_and_drain`, `LoomWorker.execute_wipe_plan`, `WorkerExtension.on_checkpoint`, `WorkerExtension.on_wipe`, `loom_wrk_fsm`, `$state_wrk_terminated` | `ASYNC` (`$tier2_dram`) |
| 6 | **Data & I/O Boundaries** | Schemas, Transport & Backpressure) (Typed Input/Output Envelopes, Zero-Copy Shared-Memory/DMA/Vectored I/O, Credit-Based Flow Control, Resumable Chunked Streaming, and Reject/Spill Backpressure Policies | `LoomWorker.renew_fenced_lease`, `WorkerExtension.on_checkpoint`, `loom_wrk_pl::probe_sandbox_tier`, `loom_wrk_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 7 | **Feedback, Telemetry & Fault Semantics** | Liveness/Progress Heartbeats, RED/USE & Hardware Health Metrics, Structured Causal Logs & Spans, Honest Failure Classification, Crash/OOM/ECC/XID Trap Reporting, and Circuit-Breaker Feedback | `LoomWorker.handoff_and_drain`, `LoomWorkerTelemetry`, `@LoomWorkerAttr`, `loom_wrk_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Scheduling & Dispatch Policy** | Work-Stealing, FIFO/EDF/WFQ/Priority Arbitration, NUMA/Cache/Device Affinity Pinning, Gang/Collective Barrier Admission, and Cost/Energy/SLO-Aware Placement | `LoomWorker.execute_wipe_plan`, `LoomWorkerConfig`, `WorkerIsolationMode`, `LoomWorkerTelemetry`, `loom_wrk_pl::checkpoint_and_crypto_wipe`, `loom_wrk_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 9 | **Identity, Isolation & Permissions** | Cryptographic Worker ID & Attested Lease Credentials, Cgroup/Namespace/Seccomp/AppArmor/MicroVM Sandboxing, Pairwise Co-Location Trust-Tier Escalation, Time-Boxed Egress Grants, and Least-Privilege Capability Tokens | `LoomWorker.renew_fenced_lease`, `LoomWorkerConfig`, `WorkerIsolationMode`, `loom_wrk_ppl::rebalance_fuel_quotas`, `LoomWorkerTicket`, `loom_wrk_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Configuration, Environment & Dependencies** | Boot / Binding) (Validated Immutable Boot Config, Digest-Pinned Artifact/Weight/Rootfs Resolution, Lazy Layer Snapshotters, Local Sidecar & IPC Kernel Binding, and Readiness Gate Verification | `LoomWorker.admit_and_spawn`, `loom_wrk_fsm`, `$state_wrk_terminated`, `LoomWorkerConfig`, `WorkerIsolationMode`, `loom_wrk_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Lifecycle & Coordination / Ordering Guarantees** | Monotonic Epoch/Fencing-Token Validation on All State Writes, At-Least/Exactly-Once Idempotency Guards, Cooperative Checkpoint-and-Handoff Cutover, Startup Orphan Reaping, and Deterministic Ordered Scratch/Keyring/Memory Wipe on Exit | `LoomWorker.renew_fenced_lease`, `LoomWorker.handoff_and_drain`, `LoomWorker.execute_wipe_plan`, `WorkerExtension.on_checkpoint`, `WorkerExtension.on_wipe`, `loom_wrk_fsm` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 12 | **Multi-Runtime Sandbox & Isolation Tiering** | Selectable Userspace Syscall Filters/gVisor, Hardware MicroVM/Firecracker/Cloud-Hypervisor, WASI/Wasm, and Hardened Namespace/OCI Sandboxes; Fail-Closed Escalation to Hardware Virtualization on Untrusted or Mixed-Tenant Co-Location; Ephemeral Scratch Crypto-Wipe on Exit | `LoomWorker.admit_and_spawn`, `LoomWorker.execute_wipe_plan`, `WorkerExtension.on_wipe`, `LoomWorkerConfig`, `WorkerIsolationMode`, `loom_wrk_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 13 | **Fencing-Token Lease Binding & Planned Handoff** | Monotonic Epoch and Generation Fencing on Every State Mutation and Heartbeat; Cooperative Checkpoint-and-Transfer Envelope Before Drain or Eviction; Startup Orphaned-Execution Recovery and Zombie Sandbox/Tap Reaping | `LoomWorker.renew_fenced_lease`, `LoomWorker.handoff_and_drain`, `WorkerExtension.on_checkpoint`, `loom_wrk_fsm`, `$state_wrk_active`, `LoomWorkerTicket` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 14 | **Egress-Grant Binding & Artifact Digest Admission** | Time-Boxed Per-Task Outbound Network Grants; Resolve-Before-Pull Content-Addressed Digest Verification and Signature Check Prior to Bundle Execution; Fail-Closed Quarantine Mode on Tamper or Policy Violation | `LoomWorker.admit_and_spawn`, `LoomWorker.handoff_and_drain`, `WorkerExtension.on_checkpoint`, `LoomWorkerConfig`, `WorkerIsolationMode`, `@LoomWorkerAttr` | `ASYNC` (`$tier2_dram`) |
| 15 | **Local Sidecar Control & Wipe-Plan State Machine** | Mandatory Node-Lifecycle and Operator Sidecar Agent Coordination; Deterministic Ordered Wipe Plan Covering Scratch Disk, Keyrings, Loops, and Accelerator Memory | `LoomWorker.execute_wipe_plan`, `WorkerExtension.on_checkpoint`, `WorkerExtension.on_wipe`, `loom_wrk_fsm`, `$state_wrk_terminated`, `loom_wrk_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 16 | **Runtime Probe Self-Verification & Fuel/Epoch Limits** | Boot-Time Signed Probe Execution per Supported Sandbox Engine, WASM Fuel-Per-Tick & Epoch Interrupts, and Per-Task User Namespace Range Allocation | `LoomWorker.admit_and_spawn`, `LoomWorker.handoff_and_drain`, `loom_wrk_fsm`, `$state_wrk_idle`, `LoomWorkerConfig`, `WorkerIsolationMode` | `ASYNC` (`$tier2_dram`) |

### 1.1.2 Vetra Standard Library Utilities (`$std::loom::worker`)

```vetra
$mod <- "$std::loom::worker";

$enum: WorkerSandboxTier : u16 {
    OCIHARDENED = 0,
    GVISORSYSTRAP = 1,
    MICROVMHW = 2,
    WASMTIMEFUEL = 3
};

$enum: WorkerIsolationMode : u16 {
    SHAREDFIRSTPARTY = 0,
    TENANTISOLATED = 1,
    HARDWARECONFIDENTIAL = 2,
    QUARANTINED = 3
};

// Typed configuration blueprint for LoomWorker (pinned in $tier2_dram)
$struct: LoomWorkerConfig {
    WorkerSandboxTier mode;
    WorkerIsolationMode policy;
    u8 capability_level; // Dynamic 0-255 compute capability score
    WorkerSandboxTier sandbox_tier; // Active runtime isolation backend
    u64 fencing_epoch; // Monotonic coordinator lease fencing epoch
    u64 wasm_fuel_budget; // Deterministic cycle/fuel cap per quantum
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomWorker
$struct: LoomWorkerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomWorkerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_wrk_idle {
    u64 epoch;
    u8 cap_level;
};
$struct: $state_wrk_admitting {
    Bytes artifact_digest;
    bool probed;
};
$struct: $state_wrk_active {
    u64 fuel_used;
    u64 lease_exp_ms;
};
$struct: $state_wrk_draining {
    bool checkpoint_saved;
    u32 inflight;
};
$struct: $state_wrk_terminated {
    u32 exit_code;
    bool wiped;
};

$sig: loom_wrk_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomWorker
$trait: WorkerExtension {
    // Execute assigned workload
    $async $fn: on_execute(Bytes payload, &WorkerContext ctx, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // Serialize resumable state before handoff
    $fn: on_checkpoint() -> Result[Bytes, LoomError];
    // Sanitize ephemeral scratch and keys on exit
    $async $fn: on_wipe(u64 epoch, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
};

// Primary stdlib orchestrable component implementing 16 capability pillars
$class: "LoomWorker" {
    $field: LoomWorkerConfig config;
    $field: LoomWorkerTelemetry metrics;
    $field: $state_wrk_idle fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[WorkerExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomWorkerConfig cfg, Option[Box[WorkerExtension]] ext) -> Result[LoomWorker, LoomError] {
        $cslf.config = loom_wrk_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Verify digest, probe runtime & launch
    $async $fn: admit_and_spawn(WorkerSpec spec, Bytes digest, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[WorkerLease, LoomError]];
    // [COMPUTE] Commit monotonic heartbeat under lease
    $fn: renew_fenced_lease(u64 epoch, u64 progress_seq) -> Result[bool, LoomError];
    // [ASYNC] Freeze, checkpoint, and migrate task
    $async $fn: handoff_and_drain(WorkerHandoffTarget dst, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[CheckpointManifest, LoomError]];
    // [ASYNC] Crypto-erase scratch volumes and keyrings
    $async $fn: execute_wipe_plan(Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[WipeReceipt, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomWorkerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomWorkerConfig
$fn: loom_wrk_validate_spec(LoomWorkerConfig cfg) -> Result[LoomWorkerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_wrk_route_hint(LoomWorkerConfig cfg, LoomWorkerTicket ticket) -> str {
    $ret $fmt("loom.wrk.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomWorkerAttr"(
    WorkerIsolationMode policy = WorkerIsolationMode::SHAREDFIRSTPARTY,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_WRK_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_wrk_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_wrk_idle, $struct:$state_wrk_admitting, $struct:$state_wrk_active, $struct:$state_wrk_draining, $struct:$state_wrk_terminated ];
    $init: $struct:$state_wrk_idle;
    $transitions: [
        $transition: (from: $state_wrk_idle, to: $state_wrk_admitting, on: task_assigned);
        $transition: (from: $state_wrk_admitting, to: $state_wrk_active, on: sandbox_ready);
        $transition: (from: $state_wrk_active, to: $state_wrk_draining, on: handoff_requested);
        $transition: (from: $state_wrk_draining, to: $state_wrk_terminated, on: wipe_completed);
        $transition: (from: $state_wrk_terminated, to: $state_wrk_idle, on: reinitialized);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_wrk_pl";
    $threading <- "MISE";
    $rob <- 64;
    $latch: loom_wrk_latch;
    $stage: verify_digest_and_egress;
    $stage: probe_sandbox_tier;
    $stage: execute_quantum_task;
    $stage: checkpoint_and_crypto_wipe;
    $route <- verify_digest_and_egress |> probe_sandbox_tier |> execute_quantum_task |> checkpoint_and_crypto_wipe;
    $on_sig(loom_wrk_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_wrk_ppl";
    $schedule <- "1f1b";
    $fanout <- [ sample_hw_capabilities, score_co_location_risk, rebalance_fuel_quotas ];
    $join <- WaitAllQuorum;
    $route <- sample_hw_capabilities ||> score_co_location_risk ||> rebalance_fuel_quotas;
);
```

## 1.2 Routine (`$std::loom::routine`)

> **Requirement Source**: `a routine needs:` (Catalog Entry **#2**, **14 requirement pillars**, Archetype Error: `E10716` / `ERR_LOOM_RTN_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: no | **Arena Tier**: `$tier0_cache` | **Complexity**: O(1) spawn/yield/resume; O(stack) capture

### 1.2.1 Requirement Pillar Traceability & Utility Coverage (14 / 14)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Entry & Exit Contracts** | Parameters, Return Values, Side Effects & Calling Convention | `LoomRoutine.spawn_routine`, `RoutineExtension.on_run`, `LoomRoutineConfig`, `RoutineExecMode`, `loom_rtn_fsm`, `loom_rtn_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 2 | **Control Flow & Execution Semantics** | Sync, Async/Yield/Resume, Loop, Branching, Recursion/Reentrancy | `LoomRoutine.poll_safepoint`, `RoutineExtension.on_yield_checkpoint`, `LoomRoutineConfig`, `RoutineExecMode`, `loom_rtn_fsm`, `loom_rtn_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 3 | **Local State, Scope & Memory Discipline** | Stack/Registers, Heap/Closures, Ownership & Lifetime | `LoomRoutine.poll_safepoint`, `loom_rtn_fsm`, `$state_rtn_suspended`, `loom_rtn_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 4 | **Execution Context & Environment Binding** | Thread/Task Context, Globals, Dependency Injection, Implicit State | `LoomRoutine.unwind_with_compensation`, `loom_rtn_fsm`, `$state_rtn_unwinding`, `loom_rtn_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 5 | **Resource & Compute Budget** | Time/Cycles, Stack Depth, Memory/VRAM Caps, Gas/Quotas | `LoomRoutine.poll_safepoint`, `LoomRoutineConfig`, `RoutineEffectClass`, `loom_rtn_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 6 | **Exception, Error & Cancellation Handling** | Error Propagation, Cleanup/Defer/Finally, Rollback & Unwinding | `LoomRoutine.unwind_with_compensation`, `RoutineExtension.on_unwind`, `@LoomRoutineAttr`, `loom_rtn_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 7 | **Concurrency, Synchronization & Ordering Guarantees** | Atomicity, Locks/Barriers, Memory Ordering, Thread Safety | `LoomRoutine.export_continuation`, `loom_rtn_ppl::measure_poll_histograms`, `loom_rtn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 8 | **Idempotency, Determinism & Purity Guarantees** | Side-Effect Profile, Retry Safety, Referential Transparency | `LoomRoutine.unwind_with_compensation`, `@LoomRoutineAttr`, `LoomRoutineTicket`, `loom_rtn_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 9 | **Interrupt, Preemption & Yield Points** | Safepoints, Cooperative Yield, Signal/Trap Masking | `LoomRoutine.spawn_routine`, `LoomRoutine.poll_safepoint`, `RoutineExtension.on_yield_checkpoint`, `@LoomRoutineAttr`, `loom_rtn_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 10 | **Security, Privilege & Boundary Enforcement** | Capability/Scope Checks, Input Validation, Privilege Ring/Sandbox | `LoomRoutine.poll_safepoint`, `LoomRoutineConfig`, `RoutineExecMode`, `loom_rtn_fsm`, `loom_rtn_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 11 | **Observability, Tracing & Versioning Metadata** | Entry/Exit Hooks, Stack Frames/Spans, Signature/ABI Compatibility | `LoomRoutine.poll_safepoint`, `LoomRoutine.unwind_with_compensation`, `RoutineExtension.on_run`, `LoomRoutineTelemetry`, `@LoomRoutineAttr`, `loom_rtn_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 12 | **Budgeted Execution & Step/Turn Accounting** | Per-Routine Wall-Clock, CPU-Cycle, Heap/Stack Byte, I/O Byte, and Tool-Turn/Iteration Quotas with Deterministic Yield or Trap on Exhaustion | `LoomRoutine.spawn_routine`, `LoomRoutine.poll_safepoint`, `LoomRoutine.unwind_with_compensation`, `RoutineExtension.on_run`, `RoutineExtension.on_unwind`, `RoutineExtension.on_yield_checkpoint` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 13 | **Portable Continuation & Resumption Frame** | Versioned, Schema-Checked Continuation Snapshot Carrying Causal Trace IDs, Idempotency Keys, and Fencing Epoch for Cross-Worker Migration | `LoomRoutine.export_continuation`, `RoutineExtension.on_run`, `RoutineExtension.on_yield_checkpoint`, `loom_rtn_fsm`, `$state_rtn_suspended`, `LoomRoutineTelemetry` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 14 | **Effect Class Tagging & Compensation Hook Attachment** | Compile-Time Declaration of Read/Write/Lifecycle/Admin Effects, Idempotency Keys, and Inverse Compensation Callbacks | `LoomRoutine.unwind_with_compensation`, `loom_rtn_fsm`, `$state_rtn_unwinding`, `LoomRoutineTicket`, `loom_rtn_validate_spec` | `ASYNC` (`$tier0_cache`) |

### 1.2.2 Vetra Standard Library Utilities (`$std::loom::routine`)

```vetra
$mod <- "$std::loom::routine";

$enum: RoutineExecMode : u16 {
    SYNCHRONOUS = 0,
    ASYNCYIELD = 1,
    COOPERATIVEFIBER = 2,
    PREEMPTIVESAFEPOINT = 3
};

$enum: RoutineEffectClass : u16 {
    PURECOMPUTE = 0,
    READONLY = 1,
    MUTATINGWRITE = 2,
    ADMINLIFECYCLE = 3
};

// Typed configuration blueprint for LoomRoutine (pinned in $tier0_cache)
$struct: LoomRoutineConfig {
    RoutineExecMode mode;
    RoutineEffectClass policy;
    u64 cycle_budget; // Max CPU cycles before safepoint yield
    u32 turn_limit; // Max async turn iterations allowed
    RoutineExecMode exec_mode; // Suspension and reentrancy discipline
    RoutineEffectClass effect_class; // Declared purity & idempotency class
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomRoutine
$struct: LoomRoutineTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier0_cache / $tier0_cache atomic slice)
$struct: LoomRoutineTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_rtn_ready {
    u64 epoch;
    u64 budget;
};
$struct: $state_rtn_running {
    u64 cycles_used;
    u32 depth;
};
$struct: $state_rtn_suspended {
    u64 resume_token;
    bool cancellable;
};
$struct: $state_rtn_unwinding {
    u32 pending_defers;
    u16 err_code;
};
$struct: $state_rtn_completed {
    u64 total_cycles;
    bool idempotent;
};

$sig: loom_rtn_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomRoutine
$trait: RoutineExtension {
    // Primary routine entry continuation
    $async $fn: on_run(&RoutineFrame frame, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // Deterministic defer/rollback cleanup
    $fn: on_unwind(LoomError err) -> Result[void, LoomError];
    // Export portable continuation frame
    $fn: on_yield_checkpoint() -> Result[Bytes, LoomError];
};

// Primary stdlib orchestrable component implementing 14 capability pillars
$class: "LoomRoutine" {
    $field: LoomRoutineConfig config;
    $field: LoomRoutineTelemetry metrics;
    $field: $state_rtn_ready fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[RoutineExtension]] extension;

    // Construct & pre-warm arenas ($tier0_cache); COMPUTE validation prior to network I/O
    $fn: new(LoomRoutineConfig cfg, Option[Box[RoutineExtension]] ext) -> Result[LoomRoutine, LoomError] {
        $cslf.config = loom_rtn_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Spawn lightweight cooperative routine
    $fn: spawn_routine(RoutineSpec spec) -> Result[RoutineHandle, LoomError];
    // [COMPUTE] Check preemption & stack bounds
    $fn: poll_safepoint(u64 retired_cycles) -> Result[bool, LoomError];
    // [COMPUTE] Serialize versioned frame for migration
    $fn: export_continuation() -> Result[ContinuationSnapshot, LoomError];
    // [ASYNC] Execute LIFO cleanup & inverse hooks
    $async $fn: unwind_with_compensation(LoomError reason, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomRoutineTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomRoutineConfig
$fn: loom_rtn_validate_spec(LoomRoutineConfig cfg) -> Result[LoomRoutineConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_rtn_route_hint(LoomRoutineConfig cfg, LoomRoutineTicket ticket) -> str {
    $ret $fmt("loom.rtn.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomRoutineAttr"(
    RoutineEffectClass policy = RoutineEffectClass::PURECOMPUTE,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_RTN_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_rtn_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_rtn_ready, $struct:$state_rtn_running, $struct:$state_rtn_suspended, $struct:$state_rtn_unwinding, $struct:$state_rtn_completed ];
    $init: $struct:$state_rtn_ready;
    $transitions: [
        $transition: (from: $state_rtn_ready, to: $state_rtn_running, on: scheduled);
        $transition: (from: $state_rtn_running, to: $state_rtn_suspended, on: yield_safepoint);
        $transition: (from: $state_rtn_suspended, to: $state_rtn_running, on: waker_notified);
        $transition: (from: $state_rtn_unwinding, to: $state_rtn_completed, on: cleanup_finished);
        $transition: (from: $state_rtn_completed, to: $state_rtn_ready, on: reset_pool);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_rtn_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_rtn_latch;
    $stage: bind_entry_context;
    $stage: step_safepoint_body;
    $stage: capture_or_unwind;
    $stage: emit_trace_exit;
    $route <- bind_entry_context |> step_safepoint_body |> capture_or_unwind |> emit_trace_exit;
    $on_sig(loom_rtn_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_rtn_ppl";
    $schedule <- "adaptive";
    $fanout <- [ measure_poll_histograms, tune_stack_slab_size, adjust_yield_quantum ];
    $join <- WaitAllQuorum;
    $route <- measure_poll_histograms ||> tune_stack_slab_size ||> adjust_yield_quantum;
);
```

## 1.3 Supervisor / Hypervisor (`$std::loom::supervisor`)

> **Requirement Source**: `a supervisor / hypervisor needs:` (Catalog Entry **#3**, **15 requirement pillars**, Archetype Error: `E10717` / `ERR_LOOM_SUP_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) child lookup; O(N log N) fleet placement

### 1.3.1 Requirement Pillar Traceability & Utility Coverage (15 / 15)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Worker & Sandbox Lifecycle Management** | Spawn, Provision, Tear Down, Warm Pool / Pre-allocation | `LoomSupervisor.spawn_isolated`, `SupervisorExtension.eval_colocation`, `loom_sup_fsm`, `$state_sup_booting`, `loom_sup_ppl::track_crash_loop_rates`, `loom_sup_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 2 | **Isolation, Virtualization & Boundary Enforcement** | Namespaces/Cgroups, Page Tables/MMU, Trap/VM-Exit Handling, Sandboxes | `LoomSupervisor.spawn_isolated`, `SupervisorExtension.eval_colocation`, `LoomSupervisorConfig`, `RestartStrategy`, `loom_sup_fsm`, `loom_sup_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 3 | **Global Resource Allocation & Quotas** | CPU/Core Pinning, Memory/VRAM/IOPS Budgets, Overcommit & Ballooning | `LoomSupervisor.promote_neutral_standby`, `LoomSupervisorConfig`, `CoLocationVerdict`, `loom_sup_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 4 | **Fleet Scheduling, Placement & Load Balancing** | Bin-Packing, Locality/NUMA/Topology Awareness, Work Stealing, Migration | `LoomSupervisor.socket_drain_and_reap`, `LoomSupervisorTelemetry`, `loom_sup_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Health, Liveness & Progress Monitoring** | Heartbeats, Watchdogs, Hung/Deadlock Detection, Progress Watermarks | `LoomSupervisor.mint_launch_ticket`, `LoomSupervisorTelemetry`, `loom_sup_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 6 | **Fault Recovery, Restart & Escalation Policy** | Restart Strategies, Exponential Backoff, Crash Loops/Circuit Breakers, Failover | `LoomSupervisor.spawn_isolated`, `SupervisorExtension.on_child_crash`, `loom_sup_fsm`, `$state_sup_booting`, `LoomSupervisorConfig`, `CoLocationVerdict` | `ASYNC` (`$tier2_dram`) |
| 7 | **State Persistence, Checkpointing & Live Migration** | Snapshots, State Handoff, Pre/Post-Copy Migration, Epoch/Fencing Tokens | `LoomSupervisor.promote_neutral_standby`, `loom_sup_fsm`, `$state_sup_supervising`, `LoomSupervisorTicket`, `loom_sup_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 8 | **Control Plane & Policy Enforcement** | Admission Control, Rate/Concurrency Caps, Kill/Drain/Quiesce Commands, Tenant SLAs | `LoomSupervisor.socket_drain_and_reap`, `loom_sup_fsm`, `$state_sup_escalated`, `LoomSupervisorConfig`, `CoLocationVerdict`, `LoomSupervisorTelemetry` | `ASYNC` (`$tier2_dram`) |
| 9 | **Inter-Worker Coordination & Consensus** | Leader/Lease Management, Barriers/Quorums, Split-Brain Prevention, Ordering | `LoomSupervisor.mint_launch_ticket`, `loom_sup_ppl::optimize_numa_pinning`, `LoomSupervisorTicket`, `loom_sup_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 10 | **Telemetry, Audit & Incident Diagnostics** | Fleet Metrics/Traces, Crash Dumps/Core/VM-Exit Logs, Policy Violation Alerts | `LoomSupervisor.spawn_isolated`, `SupervisorExtension.on_child_crash`, `LoomSupervisorConfig`, `CoLocationVerdict`, `LoomSupervisorTelemetry`, `loom_sup_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Self-Protection & Control-Plane Resilience** | Out-of-Band Control Path, Watchdog for the Supervisor, Graceful Degradation | `LoomSupervisor.promote_neutral_standby`, `LoomSupervisorConfig`, `RestartStrategy`, `loom_sup_fsm`, `loom_sup_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 12 | **Trust-Tier Co-Location Matrix & Fail-Closed Escalation** | Pairwise Workload Compatibility Rules; Mandatory Hardware MicroVM/Hypervisor Isolation Whenever Mutually Untrusted Workloads Share Physical Host Silicon; Zero-Tolerance Direct Shell/Execve Ban in Input Parsers | `LoomSupervisor.mint_launch_ticket`, `SupervisorExtension.eval_colocation`, `LoomSupervisorConfig`, `CoLocationVerdict`, `loom_sup_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 13 | **Single-Use Launch Tickets & Dual-Leg Group Matrix Gates** | Cryptographically Sealed Single-Use Process/Sandbox Admission Tickets with TTL; Caller/Callee UNIX-Group Permission Verification; Dedicated Per-Instance Loopback /32 or /128 Address and Cgroup-v2 Slice Provisioning | `LoomSupervisor.mint_launch_ticket`, `LoomSupervisor.spawn_isolated`, `LoomSupervisor.promote_neutral_standby`, `SupervisorExtension.eval_colocation`, `LoomSupervisorConfig`, `CoLocationVerdict` | `ASYNC` (`$tier2_dram`) |
| 14 | **Neutral Standby Promotion & Demotion Sandbox** | Policy-Gated Promotion of Unprivileged Standby Workers into Active Control Roles via Controlled Privilege Elevation; Complete State Scrubbing and Privilege Drop on Demotion | `LoomSupervisor.promote_neutral_standby`, `SupervisorExtension.eval_colocation`, `SupervisorExtension.on_neutral_promote`, `loom_sup_fsm`, `$state_sup_promoting`, `LoomSupervisorConfig` | `ASYNC` (`$tier2_dram`) |
| 15 | **Socket Activation, Least-Privilege Dropping & Swap/Dump Disablement** | Socket-Activated Bind FDs, Zero-Swap & Zero-Core-Dump Hardening, and Dynamic Runtime-Set Probe Gating | `LoomSupervisor.socket_drain_and_reap`, `LoomSupervisorTelemetry`, `loom_sup_validate_spec` | `ASYNC` (`$tier2_dram`) |

### 1.3.2 Vetra Standard Library Utilities (`$std::loom::supervisor`)

```vetra
$mod <- "$std::loom::supervisor";

$enum: RestartStrategy : u16 {
    ONEFORONE = 0,
    ONEFORALL = 1,
    RESTFORONE = 2,
    ESCALATINGCIRCUIT = 3
};

$enum: CoLocationVerdict : u16 {
    ALLOWSHAREDCONTAINER = 0,
    ESCALATEMICROVM = 1,
    DEDICATEDSILICON = 2,
    DENYPLACEMENT = 3
};

// Typed configuration blueprint for LoomSupervisor (pinned in $tier2_dram)
$struct: LoomSupervisorConfig {
    RestartStrategy mode;
    CoLocationVerdict policy;
    RestartStrategy restart_policy; // Child crash escalation strategy
    u32 warm_pool_target; // Pre-initialized standby sandbox count
    bool forbid_execve_parsers; // Strict zero-shell ban in parsers
    u64 ticket_ttl_ms; // Single-use launch ticket lifetime
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomSupervisor
$struct: LoomSupervisorTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomSupervisorTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_sup_booting {
    u32 warm_ready;
    bool socket_bound;
};
$struct: $state_sup_supervising {
    u32 active_children;
    u64 crash_count;
};
$struct: $state_sup_escalated {
    u32 cooldown_ms;
    bool circuit_open;
};
$struct: $state_sup_promoting {
    u64 standby_id;
    bool elevated;
};
$struct: $state_sup_halted {
    u32 zombies_reaped;
    bool core_disabled;
};

$sig: loom_sup_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomSupervisor
$trait: SupervisorExtension {
    // Determine pairwise sandbox isolation floor
    $fn: eval_colocation(WorkerTrustTier a, WorkerTrustTier b) -> CoLocationVerdict;
    // Decide restart/backoff/escalate
    $async $fn: on_child_crash(u64 child_id, LoomError err, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[RestartStrategy, LoomError]];
    // Verify promotion eligibility gate
    $async $fn: on_neutral_promote(u64 standby_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
};

// Primary stdlib orchestrable component implementing 15 capability pillars
$class: "LoomSupervisor" {
    $field: LoomSupervisorConfig config;
    $field: LoomSupervisorTelemetry metrics;
    $field: $state_sup_booting fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[SupervisorExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomSupervisorConfig cfg, Option[Box[SupervisorExtension]] ext) -> Result[LoomSupervisor, LoomError] {
        $cslf.config = loom_sup_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Issue single-use group-matrix ticket
    $fn: mint_launch_ticket(u64 requester_uid, u64 target_gid) -> Result[LaunchTicket, LoomError];
    // [ASYNC] Provision cgroup/loopback & boot guest
    $async $fn: spawn_isolated(SandboxProfile prof, LaunchTicket tkt, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Elevate standby with clean demotion guard
    $async $fn: promote_neutral_standby(u64 node_id, Bytes auth_proof, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
    // [ASYNC] Quiesce, wait grace, force-reap zombie
    $async $fn: socket_drain_and_reap(u64 child_id, u64 grace_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomSupervisorTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomSupervisorConfig
$fn: loom_sup_validate_spec(LoomSupervisorConfig cfg) -> Result[LoomSupervisorConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_sup_route_hint(LoomSupervisorConfig cfg, LoomSupervisorTicket ticket) -> str {
    $ret $fmt("loom.sup.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomSupervisorAttr"(
    CoLocationVerdict policy = CoLocationVerdict::ALLOWSHAREDCONTAINER,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_SUP_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_sup_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_sup_booting, $struct:$state_sup_supervising, $struct:$state_sup_escalated, $struct:$state_sup_promoting, $struct:$state_sup_halted ];
    $init: $struct:$state_sup_booting;
    $transitions: [
        $transition: (from: $state_sup_booting, to: $state_sup_supervising, on: probes_passed);
        $transition: (from: $state_sup_supervising, to: $state_sup_escalated, on: threshold_breached);
        $transition: (from: $state_sup_escalated, to: $state_sup_supervising, on: backoff_elapsed);
        $transition: (from: $state_sup_promoting, to: $state_sup_supervising, on: demotion_wiped);
        $transition: (from: $state_sup_halted, to: $state_sup_booting, on: manual_reset);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_sup_pl";
    $threading <- "MISE";
    $rob <- 64;
    $latch: loom_sup_latch;
    $stage: verify_group_matrix_ticket;
    $stage: enforce_colocation_tier;
    $stage: monitor_liveness_watchdogs;
    $stage: reconcile_crash_backoff;
    $route <- verify_group_matrix_ticket |> enforce_colocation_tier |> monitor_liveness_watchdogs |> reconcile_crash_backoff;
    $on_sig(loom_sup_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_sup_ppl";
    $schedule <- "1f1b";
    $fanout <- [ track_crash_loop_rates, resize_warm_sandboxes, optimize_numa_pinning ];
    $join <- WaitAllQuorum;
    $route <- track_crash_loop_rates ||> resize_warm_sandboxes ||> optimize_numa_pinning;
);
```

## 1.4 Controller (`$std::loom::controller`)

> **Requirement Source**: `a controller needs:` (Catalog Entry **#4**, **14 requirement pillars**, Archetype Error: `E10718` / `ERR_LOOM_CTL_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: no (reconciler) | **Arena Tier**: `$tier2_dram` | **Complexity**: O(R) reconcile pass; O(1) PID/hysteresis eval

### 1.4.1 Requirement Pillar Traceability & Utility Coverage (14 / 14)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Target Goals, Setpoints & Policy Objectives** | Desired State, SLAs/SLOs, Cost/Latency/Safety Targets, Priority Weights | `LoomController.freeze_on_invariant_violation`, `ControllerExtension.check_safety_interlocks`, `loom_ctl_fsm`, `$state_ctl_calibrating`, `LoomControllerConfig`, `ControllerDegradeMode` | `ASYNC` (`$tier2_dram`) |
| 2 | **Sensing, Observability & State Estimation** | Telemetry Ingestion, Lag/Queue/Load/Temp Signals, Filtering & State Reconstruction | `LoomController.freeze_on_invariant_violation`, `loom_ctl_fsm`, `$state_ctl_reconciling`, `LoomControllerTelemetry`, `loom_ctl_pl::evaluate_pure_control_law`, `@LoomControllerAttr` | `ASYNC` (`$tier2_dram`) |
| 3 | **Control Law, Decision Logic & Optimization** | Rule/Threshold, PID/Feedback, Rate/Token-Bucket, Constrained/MPC/Heuristic Policy | `LoomController.execute_patch_wave`, `ControllerExtension.compute_control_step`, `LoomControllerConfig`, `ControllerDegradeMode`, `LoomControllerTelemetry`, `LoomControllerTicket` | `ASYNC` (`$tier2_dram`) |
| 4 | **Actuation & Command Interface** | Emitting Setpoints, Throttles, Batch Sizes, Pause/Resume/Scale/Kill Signals to Targets | `LoomController.freeze_on_invariant_violation`, `ControllerExtension.apply_actuation`, `LoomControllerConfig`, `ControllerDegradeMode`, `loom_ctl_pl::record_why_decision_trace`, `@LoomControllerAttr` | `ASYNC` (`$tier2_dram`) |
| 5 | **Stability, Damping & Oscillation Guardrails** | Hysteresis, Deadbands, Cooldowns, Rate-of-Change Caps, Anti-Windup | `LoomController.explain_reconcile_plan`, `ControllerExtension.check_safety_interlocks`, `@LoomControllerAttr`, `loom_ctl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **Feedback Timing, Cadence & Latency Bounds** | Control Loop Period, Event-Driven vs. Periodic Tick, Staleness/Freshness Checks | `LoomController.run_reconcile_tick`, `ControllerExtension.compute_control_step`, `ControllerExtension.check_safety_interlocks`, `LoomControllerConfig`, `ControlLawKind`, `loom_ctl_fsm` | `ASYNC` (`$tier2_dram`) |
| 7 | **Safety Envelope, Constraints & Hard Interlocks** | Hard Bounds, Circuit Breakers, Fail-Safe Defaults, Override/Manual Precedence | `LoomController.freeze_on_invariant_violation`, `ControllerExtension.check_safety_interlocks`, `@LoomControllerAttr`, `loom_ctl_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 8 | **Authority, Scoping & Conflict Resolution** | Target Ownership, Multi-Controller Arbitration, Precedence & Escalation Rules | `LoomController.freeze_on_invariant_violation`, `@LoomControllerAttr`, `loom_ctl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 9 | **Environment, Model & Parameter Adaptation** | Gain/Threshold Tuning, Regime/Workload Shifts, Online Calibration, Shadow/Dry-Run Mode | `LoomController.explain_reconcile_plan`, `LoomControllerConfig`, `ControllerDegradeMode`, `ControlLawKind`, `loom_ctl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Fault Tolerance, Degradation & Fallback Modes** | Sensor-Loss Handling, Stale-State Fallbacks, Open-Loop / Safe-Hold Mode | `LoomController.freeze_on_invariant_violation`, `loom_ctl_fsm`, `$state_ctl_stopped`, `ControlLawKind`, `loom_ctl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Auditability, Explainability & Telemetry** | Action Logs, Why-Decision Traces, Control-Loop Health, Drift & Stability Metrics | `LoomController.execute_patch_wave`, `ControllerExtension.compute_control_step`, `LoomControllerTelemetry`, `loom_ctl_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 12 | **Multi-Layer Intent-to-Plan-to-Reconcile Loop** | Signed Desired-State Intake, Side-Effect-Free Plan Explanation/Dry-Run, Dependency-Ordered Delegation to Owning Engines, Continuous Actual-vs-Desired Drift Sweeps, and Idempotent Self-Healing | `LoomController.explain_reconcile_plan`, `LoomController.run_reconcile_tick`, `LoomController.freeze_on_invariant_violation`, `loom_ctl_fsm`, `$state_ctl_reconciling`, `@LoomControllerAttr` | `ASYNC` (`$tier2_dram`) |
| 13 | **Change-Freeze Calendars & Blast-Radius Campaign Waves** | Maintenance Blackout and Release-Freeze Window Enforcement; Failure-Domain-Scoped Rolling Campaigns with Canary Soak Gates and Automated Revert on Health Regression | `LoomController.execute_patch_wave`, `LoomController.freeze_on_invariant_violation`, `LoomControllerConfig`, `ControllerDegradeMode`, `LoomControllerTelemetry`, `LoomControllerTicket` | `ASYNC` (`$tier2_dram`) |
| 14 | **SQL-Backed Lease Claim & Invariant Freeze-Switch** | SKIP-LOCKED Work Claiming Paired with Empty-Invariant View Verification That Freezes Forward Control on Integrity Violation | `LoomController.run_reconcile_tick`, `LoomController.execute_patch_wave`, `LoomController.freeze_on_invariant_violation`, `ControllerExtension.compute_control_step`, `ControllerExtension.apply_actuation`, `LoomControllerTicket` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |

### 1.4.2 Vetra Standard Library Utilities (`$std::loom::controller`)

```vetra
$mod <- "$std::loom::controller";

$enum: ControlLawKind : u16 {
    THRESHOLDHYSTERESIS = 0,
    PIDFEEDBACK = 1,
    CONSTRAINEDMPC = 2,
    DECLARATIVERECONCILE = 3
};

$enum: ControllerDegradeMode : u16 {
    CLOSEDLOOP = 0,
    DRYRUNSHADOW = 1,
    SAFEHOLDOPENLOOP = 2,
    FROZENINVARIANT = 3
};

// Typed configuration blueprint for LoomController (pinned in $tier2_dram)
$struct: LoomControllerConfig {
    ControlLawKind mode;
    ControllerDegradeMode policy;
    ControlLawKind law_kind; // Active actuation control law
    u64 loop_period_ms; // Target control loop cadence
    bool invariant_freeze_enabled; // Halt forward writes when invariant view non-empty
    bool freeze_calendar_active; // Suppress mutating campaigns during blackout
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomController
$struct: LoomControllerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomControllerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_ctl_calibrating {
    f64 kp;
    f64 ki;
    f64 kd;
};
$struct: $state_ctl_reconciling {
    u64 tick_seq;
    u64 drift_count;
};
$struct: $state_ctl_frozen {
    str failed_view;
    u64 frozen_since_ms;
};
$struct: $state_ctl_degraded_hold {
    u64 sensor_loss_ms;
    bool manual_override;
};
$struct: $state_ctl_stopped {
    bool safe_parked;
};

$sig: loom_ctl_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomController
$trait: ControllerExtension {
    // Pure control law decision
    $fn: compute_control_step(&TelemetryState obs, &DesiredGoal goal) -> Result[ActuationPlan, LoomError];
    // Verify deadbands & hard bounds
    $fn: check_safety_interlocks(&ActuationPlan plan) -> Result[bool, LoomError];
    // Claim SKIP-LOCKED work & actuate
    $async $fn: apply_actuation(&ActuationPlan plan, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
};

// Primary stdlib orchestrable component implementing 14 capability pillars
$class: "LoomController" {
    $field: LoomControllerConfig config;
    $field: LoomControllerTelemetry metrics;
    $field: $state_ctl_calibrating fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ControllerExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomControllerConfig cfg, Option[Box[ControllerExtension]] ext) -> Result[LoomController, LoomError] {
        $cslf.config = loom_ctl_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Side-effect-free plan dry-run
    $fn: explain_reconcile_plan(Bytes desired_intent) -> Result[ReconcilePlan, LoomError];
    // [ASYNC] Sense -> diff -> claim -> actuate
    $async $fn: run_reconcile_tick(bool dry_run, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[ReconcileOutcome, LoomError]];
    // [ASYNC] Run failure-domain wave with canary soak
    $async $fn: execute_patch_wave(CampaignSpec spec, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[WaveReport, LoomError]];
    // [COMPUTE] Enter FrozenInvariant safe state
    $fn: freeze_on_invariant_violation(str view_name) -> Result[void, LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomControllerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomControllerConfig
$fn: loom_ctl_validate_spec(LoomControllerConfig cfg) -> Result[LoomControllerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_ctl_route_hint(LoomControllerConfig cfg, LoomControllerTicket ticket) -> str {
    $ret $fmt("loom.ctl.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomControllerAttr"(
    ControllerDegradeMode policy = ControllerDegradeMode::CLOSEDLOOP,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_CTL_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_ctl_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_ctl_calibrating, $struct:$state_ctl_reconciling, $struct:$state_ctl_frozen, $struct:$state_ctl_degraded_hold, $struct:$state_ctl_stopped ];
    $init: $struct:$state_ctl_calibrating;
    $transitions: [
        $transition: (from: $state_ctl_calibrating, to: $state_ctl_reconciling, on: baseline_locked);
        $transition: (from: $state_ctl_reconciling, to: $state_ctl_frozen, on: invariant_violated);
        $transition: (from: $state_ctl_frozen, to: $state_ctl_reconciling, on: invariant_cleared);
        $transition: (from: $state_ctl_degraded_hold, to: $state_ctl_reconciling, on: sensors_restored);
        $transition: (from: $state_ctl_stopped, to: $state_ctl_calibrating, on: restarted);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_ctl_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_ctl_latch;
    $stage: ingest_filtered_signals;
    $stage: evaluate_pure_control_law;
    $stage: claim_and_actuate_setpoints;
    $stage: record_why_decision_trace;
    $route <- ingest_filtered_signals |> evaluate_pure_control_law |> claim_and_actuate_setpoints |> record_why_decision_trace;
    $on_sig(loom_ctl_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_ctl_ppl";
    $schedule <- "adaptive";
    $fanout <- [ tune_pid_deadbands, detect_regime_drift, update_wave_blast_caps ];
    $join <- WaitAllQuorum;
    $route <- tune_pid_deadbands ||> detect_regime_drift ||> update_wave_blast_caps;
);
```

## 1.5 Load Balancer (`$std::loom::lb`)

> **Requirement Source**: `a load balancer needs:` (Catalog Entry **#5**, **15 requirement pillars**, Archetype Error: `E10719` / `ERR_LOOM_LB_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier0_cache` | **Complexity**: O(1) P2C/RR; O(K) geo/RTT soft-relaxation

### 1.5.1 Requirement Pillar Traceability & Utility Coverage (15 / 15)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Target Pool, Membership & Topology Awareness** | Endpoints/Nodes/Cores/Shards, Zones/Racks/NUMA/NVLink/Mesh Topology | `LoomLoadBalancer.select_target`, `LoomLoadBalancerTelemetry`, `loom_lb_ppl::ingest_pop_load_telemetry`, `loom_lb_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 2 | **Routing & Selection Policy** | Round-Robin, Least-Connections/Queue, Power-of-Two Choices, Consistent Hash, Affinity/KV-Locality | `LoomLoadBalancer.record_outcome_ewma`, `LoadBalancerExtension.score_endpoint`, `LoomLoadBalancerConfig`, `LbDrainPhase`, `loom_lb_pl::score_with_soft_relaxation`, `loom_lb_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 3 | **Load & Capacity Signals** | Queue Depth, In-Flight Count, Latency/EWMA, Utilization, Memory/KV-Cache/Buffer Headroom | `LoomLoadBalancer.record_outcome_ewma`, `loom_lb_pl::dispatch_hedged_or_coalesced`, `@LoomLoadBalancerAttr`, `loom_lb_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 4 | **Health Checking, Liveness & Outlier Ejection** | Active/Passive Probes, Consecutive Failure Thresholds, Circuit/Ejection & Recovery | `LoomLoadBalancer.record_outcome_ewma`, `LoadBalancerExtension.probe_active`, `loom_lb_fsm`, `$state_lb_draining`, `LoomLoadBalancerConfig`, `LbDrainPhase` | `ASYNC` (`$tier0_cache`) |
| 5 | **Affinity, Locality & State Stickiness** | Session/User Stickiness, Tenant/Shard Routing, KV-Cache Prefix/Block Hit Routing | `LoomLoadBalancer.select_target`, `LoadBalancerExtension.score_endpoint`, `loom_lb_fsm`, `$state_lb_withdrawn`, `loom_lb_ppl::adjust_ewma_decay`, `loom_lb_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 6 | **Congestion, Overload & Backpressure Handling** | Bounded Queues, Shedding/Rejection, Slow-Start, Hedged/Retry Routing | `LoomLoadBalancer.record_outcome_ewma`, `LoadBalancerExtension.score_endpoint`, `LoomLoadBalancerTelemetry`, `loom_lb_pl::score_with_soft_relaxation`, `@LoomLoadBalancerAttr`, `loom_lb_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 7 | **Weighting, Capacity Calibration & Heterogeneity** | Static/Dynamic Weights, Heterogeneous Hardware Speeds, Degraded/Warmup Tiers | `LoomLoadBalancer.coalesce_origin_miss`, `LoomLoadBalancerConfig`, `LbDrainPhase`, `loom_lb_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 8 | **Fairness, Multi-Tenancy & Priority Isolation** | Weighted Fair Queuing, Tenant Quotas, High-Priority Lane/Preemption | `LoomLoadBalancer.coordinated_drain`, `LoomLoadBalancerConfig`, `LbDrainPhase`, `loom_lb_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 9 | **Consistency, Ordering & Split/Batch Semantics** | Per-Key/Session Ordering, Request/Token Batching, Scatter-Gather / Fan-Out-Fan-In | `LoomLoadBalancer.select_target`, `LoadBalancerExtension.verify_edge_token`, `loom_lb_pl::filter_residency_and_quarantine`, `loom_lb_ppl::tune_hedge_percentile`, `LoomLoadBalancerTicket`, `loom_lb_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 10 | **Control-Plane Updates, Convergence & Failover** | Service Discovery, Config Push/Pull, Graceful Drain, Split-Brain/Stale-View Protection | `LoomLoadBalancer.coordinated_drain`, `loom_lb_fsm`, `$state_lb_withdrawn`, `LoomLoadBalancerConfig`, `LbDrainPhase`, `loom_lb_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 11 | **Telemetry, Tracing & Routing Observability** | Per-Target Hit/Latency/Error Stats, Skew/Imbalance Metrics, Route Decision Traces | `LoomLoadBalancer.select_target`, `LoadBalancerExtension.score_endpoint`, `LoomLoadBalancerTelemetry`, `loom_lb_pl::dispatch_hedged_or_coalesced`, `loom_lb_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 12 | **Multi-Stage Geo/RTT/Residency Steering & Progressive Relaxation** | Hard Data-Residency, Compliance, and Quarantine Exclusions Followed by Configurable Soft-Filter Relaxation Across Locality, Latency, Load, and Cost Tiers; Last-Known-Good Endpoint Fallback | `LoomLoadBalancer.select_target`, `LoadBalancerExtension.score_endpoint`, `LoomLoadBalancerConfig`, `LbDrainPhase`, `loom_lb_pl::update_outlier_ewma`, `loom_lb_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 13 | **Origin-Shield Coalescing & Synchronized Anycast/DNS Drain** | Multi-Tier Edge Cache Fill Collapsing Through Designated Origin Shields; Coordinated BGP Anycast Withdrawal and DNS Weight Zeroing Before Connection Draining | `LoomLoadBalancer.coalesce_origin_miss`, `LoomLoadBalancer.coordinated_drain`, `LoadBalancerExtension.score_endpoint`, `LoadBalancerExtension.verify_edge_token`, `loom_lb_fsm`, `$state_lb_degraded` | `ASYNC` (`$tier0_cache`) |
| 14 | **Dual-Plane Client-Side & Gateway Load Balancing** | Consistent-Hashed HRW Client-Side Endpoint Selection Paired with L4/L7 Gateway Reverse Proxying and Real-Time PoP Load Feedback | `LoomLoadBalancer.record_outcome_ewma`, `LoadBalancerExtension.score_endpoint`, `LoomLoadBalancerConfig`, `LbSelectionPolicy`, `loom_lb_fsm`, `loom_lb_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 15 | **Signed-Keyset Edge Token Offloading & EWMA Outlier Ejection** | PoP/Gateway Token Validation, Passive HTTP/RPC 5xx Outlier Ejection, and Per-Tenant Capacity Borrowing | `LoomLoadBalancer.record_outcome_ewma`, `LoadBalancerExtension.verify_edge_token`, `@LoomLoadBalancerAttr`, `LoomLoadBalancerTicket`, `loom_lb_validate_spec` | `ASYNC` (`$tier0_cache`) |

### 1.5.2 Vetra Standard Library Utilities (`$std::loom::lb`)

```vetra
$mod <- "$std::loom::lb";

$enum: LbSelectionPolicy : u16 {
    POWEROFTWOCHOICES = 0,
    CONSISTENTHRW = 1,
    LEASTINFLIGHTEWMA = 2,
    KVPREFIXLOCALITY = 3
};

$enum: LbDrainPhase : u16 {
    SERVING = 0,
    BGPWITHDRAWN = 1,
    DNSTTLWAIT = 2,
    CONNECTIONDRAINING = 3
};

// Typed configuration blueprint for LoomLoadBalancer (pinned in $tier0_cache)
$struct: LoomLoadBalancerConfig {
    LbSelectionPolicy mode;
    LbDrainPhase policy;
    LbSelectionPolicy policy; // Endpoint selection algorithm
    bool hard_residency_filter; // Enforce hard geo/residency boundaries
    f64 outlier_5xx_threshold; // Passive 5xx ejection error ratio
    u32 origin_shield_fanout; // Max concurrent miss coalesces per shield
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomLoadBalancer
$struct: LoomLoadBalancerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier0_cache / $tier0_cache atomic slice)
$struct: LoomLoadBalancerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_lb_warmup {
    u32 weight_pct;
    bool shield_ready;
};
$struct: $state_lb_serving {
    u64 healthy_eps;
    u64 ejected_eps;
};
$struct: $state_lb_degraded {
    u32 relaxed_filter_depth;
    bool lkg_fallback;
};
$struct: $state_lb_draining {
    bool bgp_withdrawn;
    u64 inflight;
};
$struct: $state_lb_withdrawn {
    u64 drained_at_ms;
};

$sig: loom_lb_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomLoadBalancer
$trait: LoadBalancerExtension {
    // Custom routing weight scorer
    $fn: score_endpoint(&EndpointHealth ep, &RequestKey key) -> f64;
    // Execute active health check
    $async $fn: probe_active(&EndpointAddr addr, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[ProbeVerdict, LoomError]];
    // Offload signed-URL keyset check
    $fn: verify_edge_token(Bytes token) -> Result[bool, LoomError];
};

// Primary stdlib orchestrable component implementing 15 capability pillars
$class: "LoomLoadBalancer" {
    $field: LoomLoadBalancerConfig config;
    $field: LoomLoadBalancerTelemetry metrics;
    $field: $state_lb_warmup fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[LoadBalancerExtension]] extension;

    // Construct & pre-warm arenas ($tier0_cache); COMPUTE validation prior to network I/O
    $fn: new(LoomLoadBalancerConfig cfg, Option[Box[LoadBalancerExtension]] ext) -> Result[LoomLoadBalancer, LoomError] {
        $cslf.config = loom_lb_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Apply hard filters then soft-relax pick
    $fn: select_target(Bytes routing_key, ResidencyScope scope) -> Result[EndpointAddr, LoomError];
    // [COMPUTE] Update passive EWMA & outlier breaker
    $fn: record_outcome_ewma(u64 ep_id, bool err_5xx, u64 rtt_us) -> void;
    // [ASYNC] Collapse concurrent misses at shield
    $async $fn: coalesce_origin_miss(Bytes cache_key, &EndpointAddr shield, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [ASYNC] Withdraw anycast -> wait TTL -> drain
    $async $fn: coordinated_drain(u64 ep_id, u64 ttl_wait_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomLoadBalancerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomLoadBalancerConfig
$fn: loom_lb_validate_spec(LoomLoadBalancerConfig cfg) -> Result[LoomLoadBalancerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_lb_route_hint(LoomLoadBalancerConfig cfg, LoomLoadBalancerTicket ticket) -> str {
    $ret $fmt("loom.lb.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomLoadBalancerAttr"(
    LbDrainPhase policy = LbDrainPhase::SERVING,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_LB_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_lb_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_lb_warmup, $struct:$state_lb_serving, $struct:$state_lb_degraded, $struct:$state_lb_draining, $struct:$state_lb_withdrawn ];
    $init: $struct:$state_lb_warmup;
    $transitions: [
        $transition: (from: $state_lb_warmup, to: $state_lb_serving, on: readiness_ok);
        $transition: (from: $state_lb_serving, to: $state_lb_degraded, on: outlier_burst);
        $transition: (from: $state_lb_degraded, to: $state_lb_serving, on: pool_recovered);
        $transition: (from: $state_lb_draining, to: $state_lb_withdrawn, on: inflight_zero);
        $transition: (from: $state_lb_withdrawn, to: $state_lb_warmup, on: re_admitted);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_lb_pl";
    $threading <- "MISE";
    $rob <- 64;
    $latch: loom_lb_latch;
    $stage: filter_residency_and_quarantine;
    $stage: score_with_soft_relaxation;
    $stage: dispatch_hedged_or_coalesced;
    $stage: update_outlier_ewma;
    $route <- filter_residency_and_quarantine |> score_with_soft_relaxation |> dispatch_hedged_or_coalesced |> update_outlier_ewma;
    $on_sig(loom_lb_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_lb_ppl";
    $schedule <- "adaptive";
    $fanout <- [ ingest_pop_load_telemetry, adjust_ewma_decay, tune_hedge_percentile ];
    $join <- WaitAllQuorum;
    $route <- ingest_pop_load_telemetry ||> adjust_ewma_decay ||> tune_hedge_percentile;
);
```

## 1.6 Arbiter / Scheduler (`$std::loom::arbiter`)

> **Requirement Source**: `an arbiter / scheduler needs:` (Catalog Entry **#6**, **15 requirement pillars**, Archetype Error: `E10720` / `ERR_LOOM_ARB_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: no | **Arena Tier**: `$tier2_dram` | **Complexity**: O(log N) EDF/WFQ; O(F*N) filter-score plugins

### 1.6.1 Requirement Pillar Traceability & Utility Coverage (15 / 15)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Contender Set, Ready Pool & Resource Model** | Runnable Entities/Requests, Shared Resource Capacity, Slot/Bank/Time-Slice Model | `LoomArbiter.emit_unschedulable_demand`, `LoomArbiterTelemetry`, `ArbitrationPolicy`, `loom_arb_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 2 | **Grant, Dispatch & Arbitration Policy** | FIFO, Strict Priority, Round-Robin, WFQ/Lottery, EDF, SJF/SRTF, Age/LRU, Scoreboard/Tomasulo | `LoomArbiter.explain_placement`, `LoomArbiterConfig`, `PreemptionMode`, `loom_arb_pl::run_pure_filter_plugins`, `loom_arb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 3 | **Starvation Prevention & Fairness Guarantees** | Aging/Boosts, Deficit/Credit Counters, Quantum/Max-Wait Bounds, Work Conservation | `LoomArbiter.arbitrate_cycle`, `LoomArbiterConfig`, `ArbitrationPolicy`, `loom_arb_fsm`, `loom_arb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Priority, Preemption & Time-Slicing Rules** | Time Quanta/Slices, Preemptive vs. Non-Preemptive, Priority Inheritance/Ceiling | `LoomArbiter.emit_unschedulable_demand`, `LoomArbiterConfig`, `ArbitrationPolicy`, `loom_arb_fsm`, `loom_arb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Contention, Conflict & Hazard Resolution** | Mutual Exclusion, Read/Write or Bank Conflicts, RAW/WAR/WAW Hazards, Backoff/Retry | `LoomArbiter.compute_capability_score`, `@LoomArbiterAttr`, `loom_arb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **Locality, Affinity & Topology Alignment** | Core/NUMA/Cache Affinity, Tensor/KV/Pipeline Locality, Bank/Channel/Link Interleaving | `LoomArbiter.explain_placement`, `LoomArbiterTelemetry`, `loom_arb_pl::run_pure_filter_plugins`, `loom_arb_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 7 | **Deadline, Latency & SLA Awareness** | Deadlines/Slacks, TTFT/TPOT/SLO Targets, Real-Time Admission & Slack Stealing | `LoomArbiter.arbitrate_cycle`, `LoomArbiterTelemetry`, `@LoomArbiterAttr`, `loom_arb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Batching, Coalescing & Burst Handling** | Request/Token/Micro-Op Batching, Read/Write Merging, Burst Credits & Max-Burst Caps | `LoomArbiter.emit_unschedulable_demand`, `loom_arb_pl::commit_term_fenced_bind`, `LoomArbiterTicket`, `loom_arb_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 9 | **Determinism, Ordering & Atomicity Guarantees** | Strict/FIFO/Causal Order, Grant Atomicity, Lock-Free/Cycle-Exact Determinism | `LoomArbiter.arbitrate_cycle`, `LoomArbiterConfig`, `ArbitrationPolicy`, `loom_arb_fsm`, `loom_arb_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 10 | **State, Reconfiguration & Fault Handling** | Queue/Grant State, Dynamic Policy/Mask Updates, Hung/Faulted Holder Recovery | `LoomArbiter.explain_placement`, `loom_arb_fsm`, `$state_arb_stalled`, `LoomArbiterConfig`, `PreemptionMode`, `loom_arb_pl::run_pure_filter_plugins` | `ASYNC` (`$tier2_dram`) |
| 11 | **Observability, Contention Metrics & Traceability** | Wait/Queue/Grant Latency, Starvation/Preemption Counts, Conflict & Utilization Stats | `LoomArbiter.arbitrate_cycle`, `LoomArbiterTelemetry`, `loom_arb_pl::score_affinity_and_shares`, `loom_arb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 12 | **Unified Scalar Capability Leveling & Accelerator Share Algebra** | Deterministic 0-255 Capability Indexing Combining Device Compute Tier, Fractional/Spatial/Time-Slice Sharing Factors, Thermal Caps, and Interconnect Bandwidth Class | `LoomArbiter.compute_capability_score`, `LoomArbiterConfig`, `PreemptionMode`, `loom_arb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 13 | **Two-Level Hierarchical Lease & Cell Delegation** | Global Work Scheduler Leasing Whole Jobs to Compute Cells Coupled with Local Cell Coordinator Sub-Leases to Workers; Unschedulable Demand-Signal Emission to Capacity Autoscalers | `LoomArbiter.compute_capability_score`, `LoomArbiter.emit_unschedulable_demand`, `ArbiterExtension.commit_sublease`, `loom_arb_ppl::collect_wait_slack_metrics`, `@LoomArbiterAttr`, `LoomArbiterTicket` | `ASYNC` (`$tier2_dram`) |
| 14 | **Heterogeneous Constraint & Affinity Matching** | Bin-Packing Across NUMA Bindings, GPU/VPU Fabric Links, Data Residency Scopes, and Co-Location Trust Tiers with Side-Effect-Free Placement Explainability | `LoomArbiter.explain_placement`, `ArbiterExtension.score_candidate`, `ArbiterExtension.commit_sublease`, `LoomArbiterConfig`, `PreemptionMode`, `loom_arb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 15 | **Pluggable Filter/Score Stage Extension & SQL Term-Fenced Binding** | Modular Pre-Filter, Score, Reserve, and Permit Scheduler Plugins With Compare-and-Set Leader-Term Binding | `LoomArbiter.compute_capability_score`, `LoomArbiter.arbitrate_cycle`, `ArbiterExtension.filter_candidate`, `ArbiterExtension.score_candidate`, `ArbiterExtension.commit_sublease`, `loom_arb_pl::score_affinity_and_shares` | `ASYNC` (`$tier2_dram`) |

### 1.6.2 Vetra Standard Library Utilities (`$std::loom::arbiter`)

```vetra
$mod <- "$std::loom::arbiter";

$enum: ArbitrationPolicy : u16 {
    WEIGHTEDFAIRQUEUE = 0,
    EARLIESTDEADLINEFIRST = 1,
    DEFICITROUNDROBIN = 2,
    TOMASULOSCOREBOARD = 3
};

$enum: PreemptionMode : u16 {
    NONPREEMPTIVE = 0,
    PRIORITYINHERIT = 1,
    ELASTICBORROWRECLAIM = 2,
    DEADLINESLACKSTEAL = 3
};

// Typed configuration blueprint for LoomArbiter (pinned in $tier2_dram)
$struct: LoomArbiterConfig {
    ArbitrationPolicy mode;
    PreemptionMode policy;
    ArbitrationPolicy policy; // Contention & grant arbitration policy
    u64 leader_term; // SQL/Consensus term fencing every bind
    u8 min_capability_level; // Minimum 0-255 node level filter
    bool enable_demand_signals; // Emit unschedulable resource demand
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomArbiter
$struct: LoomArbiterTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomArbiterTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_arb_idle {
    u64 runnable_count;
    u64 term;
};
$struct: $state_arb_scoring {
    u32 evaluated;
    u64 best_score;
};
$struct: $state_arb_granting {
    u64 lease_id;
    bool fenced_ok;
};
$struct: $state_arb_starvation_boost {
    u64 max_wait_ms;
    u32 boosted_count;
};
$struct: $state_arb_stalled {
    u32 unschedulable;
    bool demand_sent;
};

$sig: loom_arb_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomArbiter
$trait: ArbiterExtension {
    // Pure admissibility predicate plugin
    $fn: filter_candidate(&ContenderJob job, &NodeSlot slot) -> bool;
    // Pure multi-objective placement scorer
    $fn: score_candidate(&ContenderJob job, &NodeSlot slot) -> u64;
    // Fenced bind with cell sub-lease
    $async $fn: commit_sublease(u64 job_id, u64 cell_id, u64 term, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
};

// Primary stdlib orchestrable component implementing 15 capability pillars
$class: "LoomArbiter" {
    $field: LoomArbiterConfig config;
    $field: LoomArbiterTelemetry metrics;
    $field: $state_arb_idle fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ArbiterExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomArbiterConfig cfg, Option[Box[ArbiterExtension]] ext) -> Result[LoomArbiter, LoomError] {
        $cslf.config = loom_arb_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Compute unified 0-255 scalar level
    $fn: compute_capability_score(u32 tier_pts, f64 share_frac, u32 ic_pts) -> u8;
    // [COMPUTE] Pure trace of filters & scores
    $fn: explain_placement(&ContenderJob job) -> Result[PlacementExplain, LoomError];
    // [ASYNC] Run filter -> score -> reserve -> bind
    $async $fn: arbitrate_cycle(u32 max_grants, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u32, LoomError]];
    // [COMPUTE] Signal capacity deficiency to scaler
    $fn: emit_unschedulable_demand(&ContenderJob job) -> Result[DemandSignal, LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomArbiterTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomArbiterConfig
$fn: loom_arb_validate_spec(LoomArbiterConfig cfg) -> Result[LoomArbiterConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_arb_route_hint(LoomArbiterConfig cfg, LoomArbiterTicket ticket) -> str {
    $ret $fmt("loom.arb.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomArbiterAttr"(
    PreemptionMode policy = PreemptionMode::NONPREEMPTIVE,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_ARB_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_arb_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_arb_idle, $struct:$state_arb_scoring, $struct:$state_arb_granting, $struct:$state_arb_starvation_boost, $struct:$state_arb_stalled ];
    $init: $struct:$state_arb_idle;
    $transitions: [
        $transition: (from: $state_arb_idle, to: $state_arb_scoring, on: contenders_queued);
        $transition: (from: $state_arb_scoring, to: $state_arb_granting, on: bind_selected);
        $transition: (from: $state_arb_granting, to: $state_arb_idle, on: cycle_committed);
        $transition: (from: $state_arb_starvation_boost, to: $state_arb_scoring, on: aging_resolved);
        $transition: (from: $state_arb_stalled, to: $state_arb_scoring, on: capacity_added);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_arb_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_arb_latch;
    $stage: dequeue_priority_contenders;
    $stage: run_pure_filter_plugins;
    $stage: score_affinity_and_shares;
    $stage: commit_term_fenced_bind;
    $route <- dequeue_priority_contenders |> run_pure_filter_plugins |> score_affinity_and_shares |> commit_term_fenced_bind;
    $on_sig(loom_arb_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_arb_ppl";
    $schedule <- "1f1b";
    $fanout <- [ collect_wait_slack_metrics, calibrate_priority_aging, tune_fair_borrow_weights ];
    $join <- WaitAllQuorum;
    $route <- collect_wait_slack_metrics ||> calibrate_priority_aging ||> tune_fair_borrow_weights;
);
```

## 1.7 Executor / Runtime (`$std::loom::executor`)

> **Requirement Source**: `an executor / runtime needs:` (Catalog Entry **#9**, **14 requirement pillars**, Archetype Error: `E10721` / `ERR_LOOM_EXE_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) work-steal deque; O(S) kill-switch withdraw

### 1.7.1 Requirement Pillar Traceability & Utility Coverage (14 / 14)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Execution Model & Threading Topology** | Single-Threaded, Multi-Threaded Work-Stealing, Thread-Per-Core, Hybrid Sync/Async | `LoomExecutor.spawn_scoped`, `LoomExecutorTelemetry`, `RuntimeThreadingModel`, `loom_exe_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 2 | **Task Representation & Spawn Interface** | Spawn, Spawn-Local, Spawn-Blocking, Scoped/Structured Concurrency, JoinHandles | `LoomExecutor.spawn_scoped`, `ExecutorExtension.on_spawn_hook`, `loom_exe_ppl::adjust_worker_park_spin`, `LoomExecutorTicket`, `loom_exe_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 3 | **Bridge Between Reactor, Scheduler & Workers** | I/O-to-Task Wakeup, Timer-to-Task Wakeup, Blocking-Pool Offload | `LoomExecutor.spawn_scoped`, `LoomExecutor.bridge_polyglot_lane`, `loom_exe_ppl::tune_blocking_pool_cap`, `loom_exe_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 4 | **Cooperative & Preemptive Scheduling Hooks** | Poll Budgets, Yield Queues, Safepoint/Preemption Integration | `LoomExecutor.drain_and_detect_leaks`, `LoomExecutorConfig`, `ExposureLevel`, `loom_exe_pl::emit_metering_and_drain`, `loom_exe_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Context & Environment Propagation** | Allocators, Clocks, RNG, Cancellation Trees, Trace Spans, Task-Locals | `LoomExecutor.spawn_scoped`, `ExecutorExtension.on_spawn_hook`, `LoomExecutorTelemetry`, `@LoomExecutorAttr`, `loom_exe_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 6 | **Shutdown & Drain Lifecycle** | Graceful Drain, Cancel-All, Timeout-to-Force-Drop, Leak/Orphan Detection | `LoomExecutor.engage_exposure_killswitch`, `LoomExecutor.drain_and_detect_leaks`, `loom_exe_fsm`, `$state_exe_booting`, `@LoomExecutorAttr`, `loom_exe_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 7 | **Deterministic & Simulation Mode** | Single-Threaded Seeded Execution, Virtual Time, Fault/Delay Injection | `LoomExecutor.engage_exposure_killswitch`, `RuntimeThreadingModel`, `loom_exe_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Resource & Memory Integration** | Task Slab Allocators, Stack Pools for Fibers, Pinning/NUMA-Aware Thread Spawning | `LoomExecutor.spawn_scoped`, `LoomExecutorTelemetry`, `loom_exe_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 9 | **FFI & Foreign Runtime Interop** | Running Inside Host Event Loops, C-ABI Callbacks, Blocking-Bridge Safety | `LoomExecutor.bridge_polyglot_lane`, `ExecutorExtension.on_ffi_host_tick`, `LoomExecutorConfig`, `RuntimeThreadingModel`, `loom_exe_fsm`, `loom_exe_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 10 | **Error, Panic & Unwind Boundary** | Catch-Unwind per Task, Panic Hook, Abort vs. Isolate Policy | `LoomExecutor.spawn_scoped`, `ExecutorExtension.on_spawn_hook`, `ExecutorExtension.on_panic_isolate`, `LoomExecutorConfig`, `ExposureLevel`, `loom_exe_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 11 | **Runtime Telemetry & Introspection** | Active/Parked Workers, Run-Queue Depth, Task Dump, Poll-Time Histograms | `LoomExecutor.spawn_scoped`, `ExecutorExtension.on_panic_isolate`, `LoomExecutorTelemetry`, `loom_exe_pl::route_cross_lane_ipc`, `loom_exe_ppl::adjust_worker_park_spin`, `loom_exe_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 12 | **Polyglot Four-Lane Execution & IPC Separation** | Dedicated Memory-Safe Systems/Daemon Lane for OS Primitives, Control/Engine Lane for State & Coordination, High-Concurrency Worker Lane for Parallel Fan-Out, and Isolated IPC Kernel Lane Mediating All Cross-Lane Hops | `LoomExecutor.bridge_polyglot_lane`, `loom_exe_fsm`, `$state_exe_running`, `loom_exe_ppl::tune_blocking_pool_cap`, `loom_exe_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 13 | **Instant Exposure Kill-Switch & Hosted Surface Governance** | Per-Service None/Internal/Public Exposure State Transitions, Instantaneous Circuit-Breaker Withdraw, Warm-Pool Pre-Initialization, and Windowed Resource Metering Export | `LoomExecutor.engage_exposure_killswitch`, `ExecutorExtension.on_spawn_hook`, `loom_exe_fsm`, `$state_exe_kill_switched`, `LoomExecutorConfig`, `ExposureLevel` | `ASYNC` (`$tier2_dram`) |
| 14 | **Per-Service Ephemeral Credential Rotation & Dry-Run Exposure Checks** | Automatic Token Rotation Without Downtime and Offline Manifest Schema Checks Prior to Exposure | `LoomExecutor.engage_exposure_killswitch`, `LoomExecutorTicket`, `loom_exe_validate_spec` | `ASYNC` (`$tier2_dram`) |

### 1.7.2 Vetra Standard Library Utilities (`$std::loom::executor`)

```vetra
$mod <- "$std::loom::executor";

$enum: RuntimeThreadingModel : u16 {
    THREADPERCORE = 0,
    MULTITHREADWORKSTEAL = 1,
    POLYGLOTFOURLANE = 2,
    HYBRIDSYNCASYNC = 3
};

$enum: ExposureLevel : u16 {
    EXPOSENONE = 0,
    EXPOSEINTERNAL = 1,
    EXPOSEPUBLIC = 2,
    KILLSWITCHED = 3
};

// Typed configuration blueprint for LoomExecutor (pinned in $tier2_dram)
$struct: LoomExecutorConfig {
    RuntimeThreadingModel mode;
    ExposureLevel policy;
    RuntimeThreadingModel model; // Task scheduling & lane topology
    ExposureLevel exposure; // Active surface visibility gate
    u64 poll_budget_us; // Cooperative task poll time ceiling
    bool deterministic_sim_clock; // Swap real clock/RNG for seeded sim
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomExecutor
$struct: LoomExecutorTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomExecutorTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_exe_booting {
    u32 lanes_ready;
    bool warm_pool;
};
$struct: $state_exe_running {
    u64 active_tasks;
    ExposureLevel exposure;
};
$struct: $state_exe_kill_switched {
    str withdrawn_surface;
    u64 ts_ms;
};
$struct: $state_exe_draining {
    u64 remaining;
    u64 deadline_ms;
};
$struct: $state_exe_stopped {
    u64 leaked_orphans;
};

$sig: loom_exe_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomExecutor
$trait: ExecutorExtension {
    // Attach context, trace, and metering
    $async $fn: on_spawn_hook(u64 task_id, &ContextTree ctx, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Catch unwind & emit crash telemetry
    $async $fn: on_panic_isolate(u64 task_id, str msg, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Pump external host event loop
    $fn: on_ffi_host_tick(u64 budget_us) -> Result[u32, LoomError];
};

// Primary stdlib orchestrable component implementing 14 capability pillars
$class: "LoomExecutor" {
    $field: LoomExecutorConfig config;
    $field: LoomExecutorTelemetry metrics;
    $field: $state_exe_booting fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ExecutorExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomExecutorConfig cfg, Option[Box[ExecutorExtension]] ext) -> Result[LoomExecutor, LoomError] {
        $cslf.config = loom_exe_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Launch structured child task
    $fn: spawn_scoped(ScopeId scope, RoutineFn entry) -> Result[TaskJoinHandle, LoomError];
    // [ASYNC] Forward through IPC kernel lane
    $async $fn: bridge_polyglot_lane(LaneId src, LaneId dst, Bytes msg, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [ASYNC] Instantly drop public/internal exposure
    $async $fn: engage_exposure_killswitch(str surface_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Drain tasks & report orphan tasks
    $async $fn: drain_and_detect_leaks(u64 timeout_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[DrainAudit, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomExecutorTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomExecutorConfig
$fn: loom_exe_validate_spec(LoomExecutorConfig cfg) -> Result[LoomExecutorConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_exe_route_hint(LoomExecutorConfig cfg, LoomExecutorTicket ticket) -> str {
    $ret $fmt("loom.exe.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomExecutorAttr"(
    ExposureLevel policy = ExposureLevel::EXPOSENONE,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_EXE_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_exe_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_exe_booting, $struct:$state_exe_running, $struct:$state_exe_kill_switched, $struct:$state_exe_draining, $struct:$state_exe_stopped ];
    $init: $struct:$state_exe_booting;
    $transitions: [
        $transition: (from: $state_exe_booting, to: $state_exe_running, on: runtime_ready);
        $transition: (from: $state_exe_running, to: $state_exe_kill_switched, on: kill_switch_fired);
        $transition: (from: $state_exe_kill_switched, to: $state_exe_running, on: exposure_restored);
        $transition: (from: $state_exe_draining, to: $state_exe_stopped, on: all_drained);
        $transition: (from: $state_exe_stopped, to: $state_exe_booting, on: restarted);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_exe_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_exe_latch;
    $stage: propagate_scoped_context;
    $stage: poll_work_steal_queues;
    $stage: route_cross_lane_ipc;
    $stage: emit_metering_and_drain;
    $route <- propagate_scoped_context |> poll_work_steal_queues |> route_cross_lane_ipc |> emit_metering_and_drain;
    $on_sig(loom_exe_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_exe_ppl";
    $schedule <- "adaptive";
    $fanout <- [ profile_runqueue_skew, adjust_worker_park_spin, tune_blocking_pool_cap ];
    $join <- WaitAllQuorum;
    $route <- profile_runqueue_skew ||> adjust_worker_park_spin ||> tune_blocking_pool_cap;
);
```

## 1.8 Process / Subprocess / Pty Runner (`$std::loom::process`)

> **Requirement Source**: `a process / subprocess / pty runner needs:` (Catalog Entry **#35**, **13 requirement pillars**, Archetype Error: `E10722` / `ERR_LOOM_PRC_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: no | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) re-exec spawn/reap; O(D) FD clean

### 1.8.1 Requirement Pillar Traceability & Utility Coverage (13 / 13)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Process Spawning & Execution** | Fork/Exec/Posix_Spawn/CreateProcess, Path Resolution, Argv/Env Sanitization, Working Dir | `LoomProcessRunner.check_parser_no_exec_guard`, `LoomProcessRunner.spawn_hardened_child`, `LoomProcessRunner.terminate_process_tree`, `ProcessRunnerExtension.verify_binary_pin`, `LoomProcessRunnerConfig`, `SubprocessConfinement` | `ASYNC` (`$tier2_dram`) |
| 2 | **Standard I/O & Pipe Plumbing** | Async/Sync Stdin/Stdout/Stderr Pipes, Pipe Chaining, Zero-Copy File/Socket Inheritance | `LoomProcessRunner.stream_pty_io`, `LoomProcessRunnerConfig`, `SubprocessConfinement`, `loom_prc_fsm`, `loom_prc_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 3 | **PTY & Terminal Emulation** | Pseudo-Terminal Allocation, Window-Size/SIGWINCH Propagation, Raw vs. Cooked Mode | `LoomProcessRunner.terminate_process_tree`, `ProcessRunnerExtension.on_pty_resize`, `LoomProcessRunnerConfig`, `ChildTerminationEscalation`, `SubprocessConfinement`, `loom_prc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Process Groups, Sessions & Job Control** | PGID/SID Isolation, Kill-Entire-Tree on Drop/Cancel, No Orphaned Grandchildren | `LoomProcessRunner.terminate_process_tree`, `@LoomProcessRunnerAttr`, `loom_prc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Signal & Exit Handling** | Send SIGTERM/SIGKILL/SIGINT, Async Wait/SIGCHLD Reaping, Exit Status & Core-Dump Decoding | `LoomProcessRunner.stream_pty_io`, `ProcessRunnerExtension.on_child_exit`, `@LoomProcessRunnerAttr`, `loom_prc_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 6 | **Resource & Sandbox Confinement** | Rlimits, Cgroups, Namespaces, Seccomp, Chroot/Pivot-Root, Drop UID/GID Privileges | `LoomProcessRunner.spawn_hardened_child`, `LoomProcessRunnerConfig`, `ChildTerminationEscalation`, `loom_prc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 7 | **File Descriptor Hygiene** | CLOEXEC Default, Explicit FD Passing/Inheritance Allowlist, Preventing FD Leaks | `LoomProcessRunner.spawn_hardened_child`, `LoomProcessRunner.terminate_process_tree`, `LoomProcessRunnerConfig`, `SubprocessConfinement`, `loom_prc_fsm`, `loom_prc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Lifecycle & Watchdog Policies** | Spawn Timeout, Max Execution Time, Output-Size Caps, Graceful SIGTERM-Then-SIGKILL Escalation | `LoomProcessRunner.check_parser_no_exec_guard`, `LoomProcessRunner.spawn_hardened_child`, `loom_prc_fsm`, `$state_prc_terminating`, `@LoomProcessRunnerAttr`, `loom_prc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 9 | **Process Telemetry** | Child CPU/RSS/IO Usage via rusage, Exit Code History, Active Subprocess Count | `LoomProcessRunner.spawn_hardened_child`, `LoomProcessRunner.terminate_process_tree`, `ProcessRunnerExtension.on_child_exit`, `LoomProcessRunnerTelemetry`, `loom_prc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Zero-Execve Parser Invariant & Mandatory Service Hardening Baseline** | Compile/Lint Ban on Spawning Subprocesses from Input Parsers; Mandatory NoNewPrivileges, Strict RootFS, PrivateTmp, Address-Family Restrictions, and Seccomp Filters | `LoomProcessRunner.check_parser_no_exec_guard`, `LoomProcessRunner.stream_pty_io`, `LoomProcessRunnerConfig`, `SubprocessConfinement`, `loom_prc_fsm`, `loom_prc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Static Binary-Pin Verification & Kernel Module Allowlisting** | Validating Exact Binary Digests and Blocking Dynamic Unsigned Kernel Extensions Before Process/Sandbox Execution | `LoomProcessRunner.terminate_process_tree`, `ProcessRunnerExtension.verify_binary_pin`, `@LoomProcessRunnerAttr`, `loom_prc_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 12 | **Rootless Builder Jailers & Privileged Helper Mediation** | Running Compilation and Untrusted Builds Inside Rootless Jails Connected to Narrow Audited Control Pipes | `LoomProcessRunner.stream_pty_io`, `LoomProcessRunnerTelemetry`, `loom_prc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 13 | **Memory-Deny-Write-Execute & Address-Family Confinement Policies** | Enforcing W^X Except Approved JIT Sandboxes and Restricting Allowed Network Socket Families | `LoomProcessRunner.check_parser_no_exec_guard`, `LoomProcessRunnerConfig`, `SubprocessConfinement`, `loom_prc_fsm`, `loom_prc_validate_spec` | `ASYNC` (`$tier2_dram`) |

### 1.8.2 Vetra Standard Library Utilities (`$std::loom::process`)

```vetra
$mod <- "$std::loom::process";

$enum: SubprocessConfinement : u16 {
    NAMESPACESECCOMP = 0,
    CHROOTPIVOTROOT = 1,
    ROOTLESSBUILDERJAIL = 2,
    PTYSESSION = 3
};

$enum: ChildTerminationEscalation : u16 {
    SIGTERMONLY = 0,
    SIGTERMTHENSIGKILL = 1,
    PROCESSGROUPTREEKILL = 2,
    DEADMANIMMEDIATE = 3
};

// Typed configuration blueprint for LoomProcessRunner (pinned in $tier2_dram)
$struct: LoomProcessRunnerConfig {
    SubprocessConfinement mode;
    ChildTerminationEscalation policy;
    SubprocessConfinement confinement; // Isolation floor for child binary
    bool forbid_shell_spawn_in_parsers; // Hard compile/runtime parser ban
    bool no_new_privileges; // Enforce PR_SET_NO_NEW_PRIVS & W^X
    u64 output_cap_bytes; // Stdout/stderr ring truncation bound
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomProcessRunner
$struct: LoomProcessRunnerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomProcessRunnerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_prc_preparing {
    bool digest_verified;
    bool cloexec_ok;
};
$struct: $state_prc_running {
    u64 pid;
    u64 pgid;
    u64 output_bytes;
};
$struct: $state_prc_terminating {
    u64 sigterm_ms;
    bool force_kill;
};
$struct: $state_prc_exited {
    i32 status_code;
    bool core_dumped;
};
$struct: $state_prc_blocked {
    str security_violation;
};

$sig: loom_prc_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomProcessRunner
$trait: ProcessRunnerExtension {
    // Propagate SIGWINCH to PTY slave
    $async $fn: on_pty_resize(u16 rows, u16 cols, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Validate digest before exec
    $fn: verify_binary_pin(str exe_path, Bytes expected_sha256) -> Result[bool, LoomError];
    // Reap child & ship rusage telemetry
    $async $fn: on_child_exit(i32 exit_code, &RusageStats stats, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
};

// Primary stdlib orchestrable component implementing 13 capability pillars
$class: "LoomProcessRunner" {
    $field: LoomProcessRunnerConfig config;
    $field: LoomProcessRunnerTelemetry metrics;
    $field: $state_prc_preparing fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ProcessRunnerExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomProcessRunnerConfig cfg, Option[Box[ProcessRunnerExtension]] ext) -> Result[LoomProcessRunner, LoomError] {
        $cslf.config = loom_prc_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Refuse spawn from input parser context
    $fn: check_parser_no_exec_guard(str caller_module) -> Result[bool, LoomError];
    // [ASYNC] Verify digest, cloexec FDs & spawn
    $async $fn: spawn_hardened_child(SpawnSpec spec, &FdAllowlist fds, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[ChildHandle, LoomError]];
    // [ASYNC] Kill entire PGID preventing orphan grandchildren
    $async $fn: terminate_process_tree(u64 pgid, u64 grace_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[i32, LoomError]];
    // [COMPUTE] Async zero-copy pipe/PTY pump
    $fn: stream_pty_io(Bytes stdin_chunk) -> Result[Bytes, LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomProcessRunnerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomProcessRunnerConfig
$fn: loom_prc_validate_spec(LoomProcessRunnerConfig cfg) -> Result[LoomProcessRunnerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_prc_route_hint(LoomProcessRunnerConfig cfg, LoomProcessRunnerTicket ticket) -> str {
    $ret $fmt("loom.prc.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomProcessRunnerAttr"(
    ChildTerminationEscalation policy = ChildTerminationEscalation::SIGTERMONLY,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_PRC_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_prc_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_prc_preparing, $struct:$state_prc_running, $struct:$state_prc_terminating, $struct:$state_prc_exited, $struct:$state_prc_blocked ];
    $init: $struct:$state_prc_preparing;
    $transitions: [
        $transition: (from: $state_prc_preparing, to: $state_prc_running, on: child_execed);
        $transition: (from: $state_prc_running, to: $state_prc_terminating, on: graceful_stop);
        $transition: (from: $state_prc_terminating, to: $state_prc_exited, on: sigchld_reaped);
        $transition: (from: $state_prc_exited, to: $state_prc_preparing, on: cleaned);
        $transition: (from: $state_prc_blocked, to: $state_prc_preparing, on: cleared);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_prc_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_prc_latch;
    $stage: verify_binary_digest_and_no_exec;
    $stage: sanitize_env_and_cloexec_fds;
    $stage: apply_rlimits_seccomp_wx;
    $stage: monitor_output_and_reap_tree;
    $route <- verify_binary_digest_and_no_exec |> sanitize_env_and_cloexec_fds |> apply_rlimits_seccomp_wx |> monitor_output_and_reap_tree;
    $on_sig(loom_prc_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_prc_ppl";
    $schedule <- "adaptive";
    $fanout <- [ track_rusage_rss_io, tune_pty_buffer_watermarks, detect_zombie_pgids ];
    $join <- WaitAllQuorum;
    $route <- track_rusage_rss_io ||> tune_pty_buffer_watermarks ||> detect_zombie_pgids;
);
```

## 1.9 Cron / Calendar / Recurring-job Scheduler (`$std::loom::cron`)

> **Requirement Source**: `a cron / calendar / recurring-job scheduler needs:` (Catalog Entry **#38**, **13 requirement pillars**, Archetype Error: `E10723` / `ERR_LOOM_CRN_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: no (heap) | **Arena Tier**: `$tier2_dram` | **Complexity**: O(log J) next-fire heap; O(1) jitter compute

### 1.9.1 Requirement Pillar Traceability & Utility Coverage (13 / 13)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Schedule Expressions & Calendars** | Cron Syntax, Fixed-Rate vs. Fixed-Delay, Human Calendars, Business Days/Holiday Exclusions | `LoomCronScheduler.compute_hash_jitter`, `CronSchedulerExtension.eval_blackout_calendar`, `LoomCronSchedulerConfig`, `MisfirePolicy`, `loom_crn_fsm`, `loom_crn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 2 | **Timezone & DST Correctness** | IANA Timezone Database, Ambiguous/Skipped Wall-Clock Times During DST Transitions | `LoomCronScheduler.preview_next_n_firings`, `loom_crn_fsm`, `$state_crn_firing`, `loom_crn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 3 | **Misfire & Catch-Up Policies** | Fire-Once, Fire-All-Missed, Skip-Missed, Backfill Window Limits | `LoomCronScheduler.tick_leader_fenced_slots`, `LoomCronScheduler.record_misfire_audit`, `CronSchedulerExtension.next_fire_after`, `LoomCronSchedulerConfig`, `CronOverlapPolicy`, `loom_crn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Distributed Deduplication & Concurrency** | Cluster-Wide Single-Execution Lease, Allow/Forbid/Replace Overlapping Runs | `LoomCronScheduler.record_misfire_audit`, `loom_crn_ppl::measure_start_drift_lag`, `LoomCronSchedulerTicket`, `loom_crn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Job Persistence & Recovery** | Durable Schedule Store, Next-Run Index, Crash-Safe State Transitions | `LoomCronScheduler.preview_next_n_firings`, `CronSchedulerExtension.next_fire_after`, `loom_crn_fsm`, `$state_crn_suspended`, `loom_crn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **Jitter & Thundering-Herd Smoothing** | Deterministic Per-Job Offset Jitter Within Window to Avoid Top-of-the-Hour Spikes | `LoomCronScheduler.compute_hash_jitter`, `LoomCronSchedulerConfig`, `CronOverlapPolicy`, `loom_crn_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 7 | **Chaining & Trigger Composition** | Time-Triggered + Event-Triggered + Dependency-Triggered DAG Runs | `LoomCronScheduler.tick_leader_fenced_slots`, `CronSchedulerExtension.on_slot_trigger`, `LoomCronSchedulerConfig`, `MisfirePolicy`, `loom_crn_fsm`, `loom_crn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Pause, Manual Trigger & Override** | Ad-Hoc Run-Now, Dry-Run Next-N-Fire-Times Preview, Temporary Blackout Windows | `LoomCronScheduler.preview_next_n_firings`, `LoomCronScheduler.tick_leader_fenced_slots`, `CronSchedulerExtension.next_fire_after`, `CronSchedulerExtension.on_slot_trigger`, `CronSchedulerExtension.eval_blackout_calendar`, `LoomCronSchedulerConfig` | `ASYNC` (`$tier2_dram`) |
| 9 | **Job Telemetry** | Scheduled vs. Actual Start Drift, Run Duration, Misfire Count, Overlap/Skip Rate | `LoomCronScheduler.record_misfire_audit`, `LoomCronSchedulerTelemetry`, `loom_crn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Epoch-Fenced Leader Firing, Freeze-Calendar Gating & Hash Jitter** | Single-Leader Clock-Fenced Trigger Evaluation, Integration with Change-Freeze/Maintenance Calendars, and Hash-Derived Anti-Stampede Jitter | `LoomCronScheduler.compute_hash_jitter`, `LoomCronScheduler.preview_next_n_firings`, `LoomCronScheduler.tick_leader_fenced_slots`, `CronSchedulerExtension.on_slot_trigger`, `CronSchedulerExtension.eval_blackout_calendar`, `LoomCronSchedulerConfig` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 11 | **Misfire Backfill Bounds, Blackout Calendars & Overlap Resolution** | Declarative Skip/Run-Once/All-Missed Backfill Policies Paired with Planned Maintenance Blackout Suppression | `LoomCronScheduler.record_misfire_audit`, `CronSchedulerExtension.eval_blackout_calendar`, `LoomCronSchedulerConfig`, `MisfirePolicy`, `loom_crn_fsm`, `loom_crn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 12 | **Predictive/Scheduled Scaling Integration & Demand Signals** | Coupling Time-Based Resource Pre-Warming Schedules With Real-Time Queue-Depth Autoscalers | `LoomCronScheduler.record_misfire_audit`, `loom_crn_pl::persist_idempotent_firing_row`, `@LoomCronSchedulerAttr`, `loom_crn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 13 | **Immutable Trigger firing Ledgers with Fencing Generation Checks** | Recording Each Scheduled Slot Firing Idempotently in DB Stores Under Monotonic Leader Terms | `LoomCronScheduler.compute_hash_jitter`, `LoomCronScheduler.tick_leader_fenced_slots`, `CronSchedulerExtension.next_fire_after`, `CronSchedulerExtension.on_slot_trigger`, `loom_crn_fsm`, `$state_crn_blackout_held` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |

### 1.9.2 Vetra Standard Library Utilities (`$std::loom::cron`)

```vetra
$mod <- "$std::loom::cron";

$enum: MisfirePolicy : u16 {
    SKIPMISSED = 0,
    FIREONCENOW = 1,
    FIREALLMISSED = 2,
    BACKFILLBOUNDED = 3
};

$enum: CronOverlapPolicy : u16 {
    ALLOWCONCURRENT = 0,
    FORBIDSKIP = 1,
    REPLACERUNNING = 2,
    QUEUENEXT = 3
};

// Typed configuration blueprint for LoomCronScheduler (pinned in $tier2_dram)
$struct: LoomCronSchedulerConfig {
    MisfirePolicy mode;
    CronOverlapPolicy policy;
    MisfirePolicy misfire_policy; // Behavior when leader lagged past slot
    CronOverlapPolicy overlap_policy; // Concurrency rule across overlapping slots
    bool respect_freeze_calendars; // Pause triggering during blackout windows
    u64 jitter_window_ms; // Deterministic hash-seeded anti-stampede spread
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomCronScheduler
$struct: LoomCronSchedulerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomCronSchedulerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_crn_armed {
    i64 next_slot_ms;
    u64 term;
};
$struct: $state_crn_firing {
    u64 firing_id;
    bool leader_ok;
};
$struct: $state_crn_blackout_held {
    str calendar_id;
    i64 resume_ms;
};
$struct: $state_crn_misfire_recover {
    u32 missed_slots;
    MisfirePolicy policy;
};
$struct: $state_crn_suspended {
    str reason;
};

$sig: loom_crn_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomCronScheduler
$trait: CronSchedulerExtension {
    // DST-safe next slot lookup
    $fn: next_fire_after(str expr, i64 after_utc_ms, str tz) -> Result[i64, LoomError];
    // Fenced slot emission
    $async $fn: on_slot_trigger(u64 job_id, u64 firing_id, u64 term, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Check holiday/maintenance freeze
    $fn: eval_blackout_calendar(i64 slot_utc_ms, str scope) -> bool;
};

// Primary stdlib orchestrable component implementing 13 capability pillars
$class: "LoomCronScheduler" {
    $field: LoomCronSchedulerConfig config;
    $field: LoomCronSchedulerTelemetry metrics;
    $field: $state_crn_armed fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[CronSchedulerExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomCronSchedulerConfig cfg, Option[Box[CronSchedulerExtension]] ext) -> Result[LoomCronScheduler, LoomError] {
        $cslf.config = loom_crn_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Deterministic per-job slot offset
    $fn: compute_hash_jitter(u64 job_id, u64 max_window_ms) -> u64;
    // [COMPUTE] Dry-run calendar + DST preview
    $fn: preview_next_n_firings(u64 job_id, u32 count) -> Result[$list[i64], LoomError];
    // [ASYNC] Fire due jobs idempotently under term
    $async $fn: tick_leader_fenced_slots(i64 now_utc_ms, u64 term, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u32, LoomError]];
    // [ASYNC] Apply misfire policy & log drift
    $async $fn: record_misfire_audit(u64 job_id, i64 scheduled_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomCronSchedulerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomCronSchedulerConfig
$fn: loom_crn_validate_spec(LoomCronSchedulerConfig cfg) -> Result[LoomCronSchedulerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_crn_route_hint(LoomCronSchedulerConfig cfg, LoomCronSchedulerTicket ticket) -> str {
    $ret $fmt("loom.crn.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomCronSchedulerAttr"(
    CronOverlapPolicy policy = CronOverlapPolicy::ALLOWCONCURRENT,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_CRN_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_crn_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_crn_armed, $struct:$state_crn_firing, $struct:$state_crn_blackout_held, $struct:$state_crn_misfire_recover, $struct:$state_crn_suspended ];
    $init: $struct:$state_crn_armed;
    $transitions: [
        $transition: (from: $state_crn_armed, to: $state_crn_firing, on: slot_reached);
        $transition: (from: $state_crn_firing, to: $state_crn_armed, on: dispatched);
        $transition: (from: $state_crn_blackout_held, to: $state_crn_armed, on: window_ended);
        $transition: (from: $state_crn_misfire_recover, to: $state_crn_armed, on: backfill_done);
        $transition: (from: $state_crn_suspended, to: $state_crn_armed, on: resumed);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_crn_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_crn_latch;
    $stage: evaluate_dst_and_freeze_calendar;
    $stage: compute_deterministic_hash_jitter;
    $stage: verify_leader_term_fence;
    $stage: persist_idempotent_firing_row;
    $route <- evaluate_dst_and_freeze_calendar |> compute_deterministic_hash_jitter |> verify_leader_term_fence |> persist_idempotent_firing_row;
    $on_sig(loom_crn_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_crn_ppl";
    $schedule <- "adaptive";
    $fanout <- [ measure_start_drift_lag, feed_predictive_scaler, adjust_jitter_spread ];
    $join <- WaitAllQuorum;
    $route <- measure_start_drift_lag ||> feed_predictive_scaler ||> adjust_jitter_spread;
);
```

## 1.10 Job-manager / Two-level-scheduler / Cron-dag & Capacity-demand Engine (`$std::loom::job_manager`)

> **Requirement Source**: `a job-manager / two-level-scheduler / cron-dag & capacity-demand engine needs:` (Catalog Entry **#100**, **12 requirement pillars**, Archetype Error: `E10724` / `ERR_LOOM_JOBM_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes (leader) | **Arena Tier**: `$tier2_dram` | **Complexity**: O(J log C) two-level bind; O(1) SQL term check

### 1.10.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Authoritative Two-Level Job-to-Task Scheduling Coordinator** | Ingesting High-Level Tenant Jobs, Decomposing Execution DAGs, and Binding Tasks onto Cell/Worker Sub-Leases With Term Fencing | `LoomJobManager.submit_job_idempotent`, `LoomJobManager.bind_two_level_task`, `LoomJobManager.drain_worker_safely`, `loom_jobm_fsm`, `$state_jobm_queued`, `loom_jobm_pl::declare_tenant_task_dlq_topics` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 2 | **Pluggable Two-Phase Filter & Multi-Objective Score Scheduling Pipeline** | Running Pure Deterministically-Ordered Filter Plugins Followed by Weighted Cost/Locality/Utilization Scoring Plugins | `LoomJobManager.submit_job_idempotent`, `JobManagerExtension.plugin_filter`, `JobManagerExtension.plugin_score`, `loom_jobm_fsm`, `$state_jobm_running`, `LoomJobManagerConfig` | `ASYNC` (`$tier2_dram`) |
| 3 | **Leader-Term Fenced SQL Persistence** | `WHERE leader_term <= $term`) (Protecting Every State Mutation, Task Bind, and Cron Firing Against Stale Split-Brain Leader Overwrites | `LoomJobManager.bind_two_level_task`, `loom_jobm_fsm`, `$state_jobm_reconciling`, `loom_jobm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Native Time-Based Cron Triggers & Inter-Job Dependency DAG Workflows** | Supporting Full Cron Expressions, Hash Jitter, Freeze Calendars, Fan-Out DAG Steps, and Task-Group Quotas Inside One Scheduler | `LoomJobManager.bind_two_level_task`, `LoomJobManagerConfig`, `JobLifecyclePhase`, `loom_jobm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Hierarchical Queue Admission: Guaranteed Capacity & Fair-Borrowing Limits** | Enforcing Per-Tenant Minimum Guarantees While Elastic-Lending Idle Fleet Capacity Under Preemption Rules | `LoomJobManager.submit_job_idempotent`, `JobManagerExtension.on_capacity_shortfall`, `LoomJobManagerConfig`, `JobLifecyclePhase`, `loom_jobm_pl::declare_tenant_task_dlq_topics`, `loom_jobm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **Two-Tier Lease Monitoring & Automatic Eviction Recovery** | Watching Cell Heartbeats vs. Task Progress Windows to Detect Silent Failures and Re-Queue Lost Tasks Idempotently | `LoomJobManager.bind_two_level_task`, `loom_jobm_fsm`, `$state_jobm_queued`, `LoomJobManagerConfig`, `JobLifecyclePhase`, `loom_jobm_pl::run_filter_score_plugin_cycle` | `ASYNC` (`$tier2_dram`) |
| 7 | **Explicit Worker/Cell Drain Coordination With Safe Task Handoff** | Triggering Planned Drains That Finish Short Tasks, Checkpoint Long Tasks, and Prevent New Bindings | `LoomJobManager.bind_two_level_task`, `LoomJobManager.drain_worker_safely`, `loom_jobm_fsm`, `$state_jobm_running`, `loom_jobm_ppl::track_queue_wait_p99`, `loom_jobm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Job-Service Long-Lived Endpoints & Service Discovery Integration** | Managing Sticky Long-Running Worker Services Inside the Job Scheduler Registered Into Service Discovery Planes | `LoomJobManager.drain_worker_safely`, `loom_jobm_ppl::reclaim_elastic_borrowed_slots`, `loom_jobm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 9 | **Monotonic Snowflake Key Generation via Leased Worker-ID Blocks** | Issuing Sortable 64-Bit Job/Firing/Step Keys Without Coordination Bottlenecks Using Coordinator-Leased Worker Slices | `LoomJobManager.mint_snowflake_job_id`, `LoomJobManager.drain_worker_safely`, `LoomJobManagerConfig`, `JobLifecyclePhase`, `loom_jobm_ppl::balance_snowflake_worker_leases`, `LoomJobManagerTicket` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 10 | **Proactive Demand Signal Emission to Fleet Autoscalers** | Quantifying Unschedulable Resource Predicates [GPU Model, RAM, Scope] and Exporting Real-Time Capacity Requests | `LoomJobManager.submit_job_idempotent`, `JobManagerExtension.on_capacity_shortfall`, `@LoomJobManagerAttr`, `QueueAdmissionTier`, `loom_jobm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Scheduled Topic Declaration & Tenant Dead-Letter Pipeline Plumbing** | Initializing Required Task, Event, and Dead-Letter Queue Channels Before Accepting Tenant Submissions | `LoomJobManager.submit_job_idempotent`, `LoomJobManager.bind_two_level_task`, `loom_jobm_pl::commit_term_fenced_sql_bind`, `loom_jobm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 12 | **Job Manager Telemetry** | Scheduler Cycle Latency, Queue Wait P99, Filter Rejection Reasons, Eviction/Preemption Rate, Borrowed Capacity Ratio, and Cron Drift | `LoomJobManager.drain_worker_safely`, `JobManagerExtension.plugin_filter`, `JobManagerExtension.on_capacity_shortfall`, `LoomJobManagerTelemetry`, `loom_jobm_pl::emit_unschedulable_demand`, `loom_jobm_validate_spec` | `ASYNC` (`$tier2_dram`) |

### 1.10.2 Vetra Standard Library Utilities (`$std::loom::job_manager`)

```vetra
$mod <- "$std::loom::job_manager";

$enum: QueueAdmissionTier : u16 {
    GUARANTEEDMIN = 0,
    ELASTICBORROW = 1,
    BESTEFFORTSPOT = 2,
    PREEMPTIBLEBATCH = 3
};

$enum: JobLifecyclePhase : u16 {
    PENDINGINTAKE = 0,
    DAGDECOMPOSING = 1,
    SUBLEASED = 2,
    SUCCEEDED = 3
};

// Typed configuration blueprint for LoomJobManager (pinned in $tier2_dram)
$struct: LoomJobManagerConfig {
    QueueAdmissionTier mode;
    JobLifecyclePhase policy;
    u64 leader_term; // SQL term protecting WHERE leader_term <= term
    QueueAdmissionTier tier; // Tenant queue guarantee vs. borrow class
    bool enable_cron_dag_unified; // Allow time + DAG dependency triggers
    u16 leased_worker_slice_id; // 10-bit Snowflake generator worker slice
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomJobManager
$struct: LoomJobManagerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomJobManagerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_jobm_queued {
    u64 job_id;
    QueueAdmissionTier tier;
};
$struct: $state_jobm_running {
    u64 term;
    u32 active_tasks;
};
$struct: $state_jobm_reconciling {
    u32 orphaned_tasks;
};
$struct: $state_jobm_draining_node {
    u64 draining_worker_id;
    bool handoff_ok;
};
$struct: $state_jobm_terminal {
    bool succeeded;
    u32 dlq_count;
};

$sig: loom_jobm_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomJobManager
$trait: JobManagerExtension {
    // Pluggable phase-1 admissibility check
    $fn: plugin_filter(&JobSpec job, &CellCapability cell) -> bool;
    // Pluggable phase-2 affinity scorer
    $fn: plugin_score(&JobSpec job, &CellCapability cell) -> u64;
    // Emit demand signal to autoscaler
    $async $fn: on_capacity_shortfall(&ResourcePredicates req, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomJobManager" {
    $field: LoomJobManagerConfig config;
    $field: LoomJobManagerTelemetry metrics;
    $field: $state_jobm_queued fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[JobManagerExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomJobManagerConfig cfg, Option[Box[JobManagerExtension]] ext) -> Result[LoomJobManager, LoomError] {
        $cslf.config = loom_jobm_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Generate sortable 64-bit Snowflake ID
    $fn: mint_snowflake_job_id(u16 worker_slice_id) -> Result[u64, LoomError];
    // [ASYNC] Persist job + initialize tenant topics
    $async $fn: submit_job_idempotent(JobSpec spec, Bytes idemp_key, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Commit term-fenced task -> cell bind
    $async $fn: bind_two_level_task(u64 task_id, u64 cell_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[SubLease, LoomError]];
    // [ASYNC] Pause new binds & trigger handoffs
    $async $fn: drain_worker_safely(u64 worker_id, u64 grace_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[DrainSummary, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomJobManagerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomJobManagerConfig
$fn: loom_jobm_validate_spec(LoomJobManagerConfig cfg) -> Result[LoomJobManagerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_jobm_route_hint(LoomJobManagerConfig cfg, LoomJobManagerTicket ticket) -> str {
    $ret $fmt("loom.jobm.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomJobManagerAttr"(
    JobLifecyclePhase policy = JobLifecyclePhase::PENDINGINTAKE,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_JOBM_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_jobm_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_jobm_queued, $struct:$state_jobm_running, $struct:$state_jobm_reconciling, $struct:$state_jobm_draining_node, $struct:$state_jobm_terminal ];
    $init: $struct:$state_jobm_queued;
    $transitions: [
        $transition: (from: $state_jobm_queued, to: $state_jobm_running, on: admitted);
        $transition: (from: $state_jobm_running, to: $state_jobm_reconciling, on: cell_lease_expired);
        $transition: (from: $state_jobm_reconciling, to: $state_jobm_running, on: requeued_ok);
        $transition: (from: $state_jobm_draining_node, to: $state_jobm_running, on: drain_finished);
        $transition: (from: $state_jobm_terminal, to: $state_jobm_queued, on: archived);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_jobm_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_jobm_latch;
    $stage: declare_tenant_task_dlq_topics;
    $stage: run_filter_score_plugin_cycle;
    $stage: commit_term_fenced_sql_bind;
    $stage: emit_unschedulable_demand;
    $route <- declare_tenant_task_dlq_topics |> run_filter_score_plugin_cycle |> commit_term_fenced_sql_bind |> emit_unschedulable_demand;
    $on_sig(loom_jobm_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_jobm_ppl";
    $schedule <- "1f1b";
    $fanout <- [ track_queue_wait_p99, reclaim_elastic_borrowed_slots, balance_snowflake_worker_leases ];
    $join <- WaitAllQuorum;
    $route <- track_queue_wait_p99 ||> reclaim_elastic_borrowed_slots ||> balance_snowflake_worker_leases;
);
```

## 1.11 Distributed-compute-cell / Three-mode-coordinator / Gang-scheduler & Accelerator-fabric Engine (`$std::loom::compute_cell`)

> **Requirement Source**: `a distributed-compute-cell / three-mode-coordinator / gang-scheduler & accelerator-fabric engine needs:` (Catalog Entry **#101**, **12 requirement pillars**, Archetype Error: `E10725` / `ERR_LOOM_CELL_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier1_hbm` | **Complexity**: O(R) gang barrier; O(1) T1-T13 transition

### 1.11.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Seamless Three-Mode Execution: Isolated, Centralized & Decentralized Cell** | Supporting Standalone Local Compute, Raft-Coordinated Cluster Cells, and Peer-to-Peer SWIM+Quorum Autonomous Cells | `LoomDistributedComputeCell.compute_cell_level`, `LoomDistributedComputeCell.admit_gang_gather`, `LoomDistributedComputeCell.step_down_coordinator`, `loom_cell_ppl::aggregate_collective_bw`, `CellCoordMode`, `loom_cell_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 2 | **Unified 0-255 Scalar Compute Capability Leveling Algebra** | Calculating Dynamic Hardware Scores Combining GPU/NPU/CPU Tier Points, Share Modes, Thermal Derates, and Interconnect Classes | `LoomDistributedComputeCell.compute_cell_level`, `LoomDistributedComputeCellConfig`, `AcceleratorShareMode`, `CellCoordMode`, `loom_cell_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier1_hbm`) |
| 3 | **Standardized T1-T13 Distributed Compute Lifecycle State Machine** | Orchestrating Signed Task Intake, Handshake, Lease-Ack, Checkpoint Notice, Handoff, Result, Cancel, and Error Transitions | `LoomDistributedComputeCell.compute_cell_level`, `LoomDistributedComputeCell.cordon_and_handoff_task`, `loom_cell_fsm`, `$state_cell_serving_cell`, `@LoomDistributedComputeCellAttr`, `LoomDistributedComputeCellTicket` | `ASYNC` (`$tier1_hbm`) |
| 4 | **Gather-Cluster** | `GATHER-ID`) Gang Scheduling & All-or-Nothing Barriers (Synchronizing Multi-Node Distributed Compute Clusters with Strictly Matching Scope and Interconnect Affinity | `LoomDistributedComputeCell.compute_cell_level`, `LoomDistributedComputeCell.admit_gang_gather`, `DistributedComputeCellExtension.on_ecc_xid_fault`, `loom_cell_ppl::aggregate_collective_bw`, `loom_cell_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 5 | **Multi-Tenant Accelerator Sharing: Whole-Device, MIG Spatial & Time-Slicing** | Applying Explicit Device Sharing Policies Combined With Mandatory Cross-Tenant VRAM/L2 Cache Hygiene | `LoomDistributedComputeCell.cordon_and_handoff_task`, `DistributedComputeCellExtension.on_ecc_xid_fault`, `LoomDistributedComputeCellConfig`, `CellCoordMode`, `loom_cell_fsm`, `loom_cell_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 6 | **Hardware Health, ECC DBE & Driver XID Fault State Machine** | Continuously Polling Device Health Daemons, Quarantining Degraded GPUs/VPUs Immediately, and Updating Advertised Capability Levels | `LoomDistributedComputeCell.compute_cell_level`, `DistributedComputeCellExtension.on_ecc_xid_fault`, `loom_cell_fsm`, `$state_cell_isolated`, `LoomDistributedComputeCellTelemetry`, `loom_cell_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier1_hbm`) |
| 7 | **NCCL/MPI Distributed Collective Fabric Setup & VFIO VM Passthrough** | Configuring Optimal RDMA/NVLink Communicators Inside Bare-Metal Jobs Alongside Secure IOMMU Passthrough for Isolated MicroVMs | `LoomDistributedComputeCell.cordon_and_handoff_task`, `DistributedComputeCellExtension.setup_collective_fabric`, `LoomDistributedComputeCellConfig`, `AcceleratorShareMode`, `loom_cell_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 8 | **Compute-Cell Cordon, Planned Task Handoff & Leadership Step-Down Controls** | Executing Live Single-Task Break-Glass Transfers, Forced Process Checkpoints, and Coordinator Transfers Zero-Drop | `LoomDistributedComputeCell.compute_cell_level`, `LoomDistributedComputeCell.cordon_and_handoff_task`, `LoomDistributedComputeCell.step_down_coordinator`, `LoomDistributedComputeCellConfig`, `CellCoordMode`, `loom_cell_fsm` | `ASYNC` (`$tier1_hbm`) |
| 9 | **Dual-Plane Signed Control Messages vs. Bulk BlobRef Data Streaming** | Keeping All Consensus and Scheduling RPCs Compact Using Digests While Offloading Weights/Images to High-Speed Data Planes | `LoomDistributedComputeCell.compute_cell_level`, `DistributedComputeCellExtension.on_dcompute_transition`, `LoomDistributedComputeCellConfig`, `AcceleratorShareMode`, `loom_cell_pl::verify_scope_local_gather_id`, `loom_cell_ppl::optimize_intra_cell_stealing` | `ASYNC` (`$tier1_hbm`) |
| 10 | **Cell-Level Policy Apply: Mode, Topology, Steal & Quorum Tunables** | Atomically Reconfiguring Intra-Cell Work Stealing, Coordinator Quorums, and Level Caps Under Signed Bundles | `LoomDistributedComputeCell.compute_cell_level`, `LoomDistributedComputeCell.step_down_coordinator`, `DistributedComputeCellExtension.on_ecc_xid_fault`, `LoomDistributedComputeCellConfig`, `AcceleratorShareMode`, `LoomDistributedComputeCellTelemetry` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 11 | **Side-Effect-Free Placement Explanation & Cell Inspection Commands** | Showing Operators Why Tasks Placed on Specific Hosts and Viewing Per-Cell Queue Depths Live | `LoomDistributedComputeCell.compute_cell_level`, `loom_cell_pl::sync_t1_t13_blobref_control`, `loom_cell_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 12 | **Compute Cell Telemetry** | Capability Level Score, Gang Admission Wait Time, Active Collectives, ECC/XID Fault Counts, Steal Operations, and Planned Handoff Duration | `LoomDistributedComputeCell.compute_cell_level`, `LoomDistributedComputeCell.admit_gang_gather`, `LoomDistributedComputeCell.cordon_and_handoff_task`, `DistributedComputeCellExtension.on_ecc_xid_fault`, `LoomDistributedComputeCellTelemetry`, `loom_cell_validate_spec` | `ASYNC` (`$tier1_hbm`) |

### 1.11.2 Vetra Standard Library Utilities (`$std::loom::compute_cell`)

```vetra
$mod <- "$std::loom::compute_cell";

$enum: CellCoordMode : u16 {
    ISOLATEDSTANDALONE = 0,
    CENTRALIZEDLEADERRAFT = 1,
    DECENTRALIZEDQUORUMSWIM = 2
};

$enum: AcceleratorShareMode : u16 {
    EXCLUSIVEWHOLE = 0,
    MIGSPATIAL = 1,
    TIMESLICED = 2,
    QUARANTINED = 3
};

// Typed configuration blueprint for LoomDistributedComputeCell (pinned in $tier1_hbm)
$struct: LoomDistributedComputeCellConfig {
    CellCoordMode mode;
    AcceleratorShareMode policy;
    CellCoordMode coord_mode; // Operating coordination topology
    u8 scalar_compute_level; // Unified 0-255 cell capability score
    u64 gather_id; // Scope-local GATHER-ID gang handle
    AcceleratorShareMode share_mode; // Multi-tenant GPU/VPU slice mode
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomDistributedComputeCell
$struct: LoomDistributedComputeCellTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier1_hbm / $tier0_cache atomic slice)
$struct: LoomDistributedComputeCellTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_cell_isolated {
    u8 local_level;
    bool ready;
};
$struct: $state_cell_forming_quorum {
    u64 gather_id;
    u32 acks;
};
$struct: $state_cell_serving_cell {
    CellCoordMode mode;
    u32 active_gangs;
};
$struct: $state_cell_degraded_relevel {
    u8 reduced_level;
    bool draining;
};
$struct: $state_cell_handing_off {
    Bytes blob_ref;
    u64 new_epoch;
};

$sig: loom_cell_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomDistributedComputeCell
$trait: DistributedComputeCellExtension {
    // Execute T1-T13 control transition
    $async $fn: on_dcompute_transition(u8 t_step_1_to_13, Bytes blob_ref, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Quarantine device & re-level node
    $async $fn: on_ecc_xid_fault(u32 dev_id, u32 fault_code, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Bind NVLink/RDMA/VFIO channels
    $async $fn: setup_collective_fabric(u64 gather_id, &NodeList ranks, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[FabricHandle, LoomError]];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomDistributedComputeCell" {
    $field: LoomDistributedComputeCellConfig config;
    $field: LoomDistributedComputeCellTelemetry metrics;
    $field: $state_cell_isolated fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[DistributedComputeCellExtension]] extension;

    // Construct & pre-warm arenas ($tier1_hbm); COMPUTE validation prior to network I/O
    $fn: new(LoomDistributedComputeCellConfig cfg, Option[Box[DistributedComputeCellExtension]] ext) -> Result[LoomDistributedComputeCell, LoomError] {
        $cslf.config = loom_cell_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Calculate scalar 0-255 capability level
    $fn: compute_cell_level(u32 accel_pts, f64 share_f, u32 ic_pts) -> u8;
    // [ASYNC] All-or-nothing scope-local barrier
    $async $fn: admit_gang_gather(u64 gather_id, ScopeId scope, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[GatherLease, LoomError]];
    // [ASYNC] Checkpoint VRAM/process & migrate
    $async $fn: cordon_and_handoff_task(u64 task_id, u64 peer_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Graceful Raft/quorum leadership transfer
    $async $fn: step_down_coordinator(u64 target_peer_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomDistributedComputeCellTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomDistributedComputeCellConfig
$fn: loom_cell_validate_spec(LoomDistributedComputeCellConfig cfg) -> Result[LoomDistributedComputeCellConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_cell_route_hint(LoomDistributedComputeCellConfig cfg, LoomDistributedComputeCellTicket ticket) -> str {
    $ret $fmt("loom.cell.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomDistributedComputeCellAttr"(
    AcceleratorShareMode policy = AcceleratorShareMode::EXCLUSIVEWHOLE,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_CELL_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_cell_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_cell_isolated, $struct:$state_cell_forming_quorum, $struct:$state_cell_serving_cell, $struct:$state_cell_degraded_relevel, $struct:$state_cell_handing_off ];
    $init: $struct:$state_cell_isolated;
    $transitions: [
        $transition: (from: $state_cell_isolated, to: $state_cell_forming_quorum, on: cell_joined);
        $transition: (from: $state_cell_forming_quorum, to: $state_cell_serving_cell, on: quorum_locked);
        $transition: (from: $state_cell_serving_cell, to: $state_cell_degraded_relevel, on: ecc_or_cordoned);
        $transition: (from: $state_cell_degraded_relevel, to: $state_cell_serving_cell, on: device_healthy);
        $transition: (from: $state_cell_handing_off, to: $state_cell_serving_cell, on: handoff_committed);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_cell_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_cell_latch;
    $stage: verify_scope_local_gather_id;
    $stage: sanitize_vram_and_bind_vfio;
    $stage: sync_t1_t13_blobref_control;
    $stage: monitor_dcgm_ecc_relevel;
    $route <- verify_scope_local_gather_id |> sanitize_vram_and_bind_vfio |> sync_t1_t13_blobref_control |> monitor_dcgm_ecc_relevel;
    $on_sig(loom_cell_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_cell_ppl";
    $schedule <- "1f1b";
    $fanout <- [ aggregate_collective_bw, adjust_share_thermal_derating, optimize_intra_cell_stealing ];
    $join <- WaitAllQuorum;
    $route <- aggregate_collective_bw ||> adjust_share_thermal_derating ||> optimize_intra_cell_stealing;
);
```

