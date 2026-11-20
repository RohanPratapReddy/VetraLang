# `$std::loom` part 3: Pipelines, DAGs, Actors/FSMs, Durable Workflows, Sagas & Process Planes

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-reference-tables-library.md) | [15](./std-loom-reference-tables-library.md) | [16](./std-loom-reference-tables-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 3. Pipelines, DAGs, Actors/FSMs, Durable Workflows, Sagas & Process Planes

Deterministic DAG graphs, actor/FSM engines, compensating sagas/transactions, and segregated 4-surface durable human/event/runbook process planes.

## 3.1 Pipeline / Graph / Dag Engine (`$std::loom::dag`)

> **Requirement Source**: `a pipeline / graph / dag engine needs:` (Catalog Entry **#11**, **15 requirement pillars**, Archetype Error: `E10734` / `ERR_LOOM_DAG_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: no (compiled) | **Arena Tier**: `$tier2_dram` | **Complexity**: O(V + E) Kahn topo; O(1) stage fire

### 3.1.1 Requirement Pillar Traceability & Utility Coverage (15 / 15)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Topology & Graph Representation** | Linear Pipeline, Fan-Out/Fan-In, Static DAG, Dynamic/Conditional Graph, Cycles/Feedback | `LoomDagPipelineEngine.compile_kahn_dag`, `LoomDagPipelineEngineTelemetry`, `loom_dag_pl::verify_preconditions_and_bindings`, `loom_dag_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 2 | **Node & Stage Contracts** | Source, Transform/Map, Filter, Aggregate/Reduce, Join, Split, Sink, Typed Edges | `LoomDagPipelineEngine.execute_dag_run`, `DagPipelineEngineExtension.on_stage_execute`, `DagPipelineEngineExtension.on_stage_compensate`, `loom_dag_pl::fire_ready_dag_vertices`, `loom_dag_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 3 | **Execution & Materialization Strategy** | Push vs. Pull, Lazy/Streaming vs. Eager/Batch, Pipelined Parallelism, Fusion | `LoomDagPipelineEngine.pause_for_approval_vertex`, `DagPipelineEngineExtension.on_stage_execute`, `loom_dag_pl::checkpoint_chandy_barriers`, `loom_dag_ppl::optimize_worker_stage_placement`, `MaterializationStrategy`, `loom_dag_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Dependency & Dataflow Resolution** | Data-Ready Firing, Control Dependencies, Barrier/Join Semantics, Partial Completion | `LoomDagPipelineEngine.execute_dag_run`, `LoomDagPipelineEngineConfig`, `MaterializationStrategy`, `loom_dag_fsm`, `loom_dag_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 5 | **Backpressure & Watermark Propagation** | End-to-End Credit Flow, Event-Time Watermarks, Late-Data Handling, Windowing | `LoomDagPipelineEngine.execute_dag_run`, `LoomDagPipelineEngineConfig`, `DagApprovalGateMode`, `loom_dag_pl::verify_preconditions_and_bindings`, `loom_dag_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **State, Checkpointing & Replay** | Operator State, Chandy-Lamport/Barrier Snapshots, Deterministic Replay, Idempotent Sinks | `LoomDagPipelineEngine.execute_dag_run`, `loom_dag_fsm`, `$state_dag_validating`, `LoomDagPipelineEngineTicket`, `loom_dag_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 7 | **Error, Retry & Partial-Failure Semantics** | Per-Stage Retry, Dead-Letter Edges, Circuit Breaking, Compensating Rollback/Saga | `LoomDagPipelineEngine.pause_for_approval_vertex`, `DagPipelineEngineExtension.on_stage_execute`, `DagPipelineEngineExtension.on_stage_compensate`, `loom_dag_pl::checkpoint_chandy_barriers`, `@LoomDagPipelineEngineAttr`, `loom_dag_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Resource & Parallelism Mapping** | Stage-to-Worker Placement, Operator Concurrency, Memory/Buffer Sharing Across Edges | `LoomDagPipelineEngine.rollover_continue_as_new`, `DagPipelineEngineExtension.on_stage_execute`, `DagPipelineEngineExtension.on_stage_compensate`, `loom_dag_pl::execute_reverse_compensations_on_err`, `loom_dag_ppl::auto_fuse_pure_transforms`, `loom_dag_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 9 | **Dynamic Reconfiguration & Versioning** | Live Graph Mutation, Drain-and-Swap Stages, Schema Evolution | `LoomDagPipelineEngine.execute_dag_run`, `loom_dag_fsm`, `$state_dag_compensating`, `LoomDagPipelineEngineConfig`, `DagApprovalGateMode`, `loom_dag_pl::verify_preconditions_and_bindings` | `ASYNC` (`$tier2_dram`) |
| 10 | **Cancellation & Short-Circuiting** | Downstream-to-Upstream Cancel, Early Exit on First Match/Error | `LoomDagPipelineEngine.execute_dag_run`, `loom_dag_pl::fire_ready_dag_vertices`, `@LoomDagPipelineEngineAttr`, `loom_dag_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Observability & Lineage Tracking** | Per-Stage Throughput/Latency, Bottleneck/Backpressure Attribution, Data Lineage | `LoomDagPipelineEngine.execute_dag_run`, `LoomDagPipelineEngine.rollover_continue_as_new`, `DagPipelineEngineExtension.on_stage_execute`, `DagPipelineEngineExtension.on_stage_compensate`, `LoomDagPipelineEngineConfig`, `DagApprovalGateMode` | `ASYNC` (`$tier2_dram`) |
| 12 | **Typed Functional Block Contract & Effect Classification** | Mandatory Metadata Distinguishing Read, Write, Lifecycle, and Admin Effect Classes; Static Type Checking Across Primitives, Typed Resource IDs, Schema Documents, and Runtime Output Bindings | `LoomDagPipelineEngine.compile_kahn_dag`, `DagPipelineEngineExtension.on_stage_execute`, `DagPipelineEngineExtension.on_stage_compensate`, `loom_dag_fsm`, `$state_dag_running`, `loom_dag_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 13 | **Mandatory Compensation Pairing & Idempotency Contracts** | Every Mutating/Non-Read Stage Declares Either an Exact Inverse Compensation Operation/Sub-Graph or an Explicit Irreversibility Justification Plus Idempotency Key Semantics | `LoomDagPipelineEngine.compile_kahn_dag`, `DagPipelineEngineExtension.on_stage_execute`, `DagPipelineEngineExtension.on_stage_compensate`, `loom_dag_pl::verify_preconditions_and_bindings`, `LoomDagPipelineEngineTicket`, `loom_dag_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 14 | **Approval Gates & Bounded History Continue-As-New** | First-Class Pause-for-Approval Vertices Enforcing Dual/Quorum Distinct-Approver Rules and Gate Deadlines; Periodic State Checkpointing and History Compaction Rollover | `LoomDagPipelineEngine.pause_for_approval_vertex`, `LoomDagPipelineEngine.rollover_continue_as_new`, `DagPipelineEngineExtension.assert_pre_post_gate`, `loom_dag_fsm`, `$state_dag_compensating`, `loom_dag_ppl::auto_fuse_pure_transforms` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 15 | **Pre/Post-Condition Gate Assertions & Alt-Binding Re-Pinning** | Declarative Runtime Gate Verification Over Stage Outputs and Policy-Allowed Alternative Host Binding | `LoomDagPipelineEngine.pause_for_approval_vertex`, `DagPipelineEngineExtension.on_stage_execute`, `DagPipelineEngineExtension.on_stage_compensate`, `DagPipelineEngineExtension.assert_pre_post_gate`, `LoomDagPipelineEngineConfig`, `DagApprovalGateMode` | `ASYNC` (`$tier2_dram`) |

### 3.1.2 Vetra Standard Library Utilities (`$std::loom::dag`)

```vetra
$mod <- "$std::loom::dag";

$enum: MaterializationStrategy : u16 {
    PUSHEAGER = 0,
    PULLLAZYSTREAM = 1,
    FUSEDVECTORBATCH = 2,
    STATICHYBRIDMLDL = 3
};

$enum: DagApprovalGateMode : u16 {
    NOGATE = 0,
    SINGLECUSTODIAN = 1,
    DUALDISTINCTAPPROVER = 2,
    QUORUMMOFN = 3
};

// Typed configuration blueprint for LoomDagPipelineEngine (pinned in $tier2_dram)
$struct: LoomDagPipelineEngineConfig {
    MaterializationStrategy mode;
    DagApprovalGateMode policy;
    MaterializationStrategy strategy; // Push/pull fusion & execution model
    DagApprovalGateMode approval_gate; // Human/policy gate rule at sensitive nodes
    bool require_effect_compensation; // Enforce non-read stages define inverse hook
    u32 continue_as_new_threshold; // History length triggering compacted rollover
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomDagPipelineEngine
$struct: LoomDagPipelineEngineTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomDagPipelineEngineTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_dag_validating {
    u32 stages;
    bool acyclic;
};
$struct: $state_dag_running {
    u32 completed_stages;
    i64 watermark;
};
$struct: $state_dag_awaiting_approval {
    u64 gate_id;
    u64 proposer_id;
};
$struct: $state_dag_compensating {
    u32 rollback_cursor;
    u16 err_code;
};
$struct: $state_dag_failed_clean {
    u64 lineage_id;
    bool dlq_emitted;
};

$sig: loom_dag_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomDagPipelineEngine
$trait: DagPipelineEngineExtension {
    // Typed stage execution body
    $async $fn: on_stage_execute(u64 stage_id, Bytes input, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // Mandatory undo for mutating stage
    $async $fn: on_stage_compensate(u64 stage_id, Bytes forward_out, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Validate PRE/POST gate predicate
    $fn: assert_pre_post_gate(u64 stage_id, &Bytes val) -> Result[bool, LoomError];
};

// Primary stdlib orchestrable component implementing 15 capability pillars
$class: "LoomDagPipelineEngine" {
    $field: LoomDagPipelineEngineConfig config;
    $field: LoomDagPipelineEngineTelemetry metrics;
    $field: $state_dag_validating fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[DagPipelineEngineExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomDagPipelineEngineConfig cfg, Option[Box[DagPipelineEngineExtension]] ext) -> Result[LoomDagPipelineEngine, LoomError] {
        $cslf.config = loom_dag_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Type-check IDs, docs, and effect compensations
    $fn: compile_kahn_dag(DagGraphSpec spec) -> Result[CompiledDag, LoomError];
    // [ASYNC] Fire data-ready stages + Chandy snapshots
    $async $fn: execute_dag_run(CompiledDag graph, Bytes input, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [ASYNC] Enforce proposer != approver & expiry
    $async $fn: pause_for_approval_vertex(u64 gate_id, u64 proposer_id, u64 deadline_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[ApprovalReceipt, LoomError]];
    // [ASYNC] Compact long history & preserve lineage
    $async $fn: rollover_continue_as_new(u64 run_id, Bytes compact_state, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomDagPipelineEngineTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomDagPipelineEngineConfig
$fn: loom_dag_validate_spec(LoomDagPipelineEngineConfig cfg) -> Result[LoomDagPipelineEngineConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_dag_route_hint(LoomDagPipelineEngineConfig cfg, LoomDagPipelineEngineTicket ticket) -> str {
    $ret $fmt("loom.dag.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomDagPipelineEngineAttr"(
    DagApprovalGateMode policy = DagApprovalGateMode::NOGATE,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_DAG_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_dag_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_dag_validating, $struct:$state_dag_running, $struct:$state_dag_awaiting_approval, $struct:$state_dag_compensating, $struct:$state_dag_failed_clean ];
    $init: $struct:$state_dag_validating;
    $transitions: [
        $transition: (from: $state_dag_validating, to: $state_dag_running, on: compiled_ok);
        $transition: (from: $state_dag_running, to: $state_dag_awaiting_approval, on: approval_vertex_hit);
        $transition: (from: $state_dag_awaiting_approval, to: $state_dag_running, on: quorum_approved);
        $transition: (from: $state_dag_compensating, to: $state_dag_failed_clean, on: rollback_finished);
        $transition: (from: $state_dag_failed_clean, to: $state_dag_validating, on: replayed);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_dag_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_dag_latch;
    $stage: verify_preconditions_and_bindings;
    $stage: fire_ready_dag_vertices;
    $stage: checkpoint_chandy_barriers;
    $stage: execute_reverse_compensations_on_err;
    $route <- verify_preconditions_and_bindings |> fire_ready_dag_vertices |> checkpoint_chandy_barriers |> execute_reverse_compensations_on_err;
    $on_sig(loom_dag_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_dag_ppl";
    $schedule <- "gpipe";
    $fanout <- [ attribute_stage_bottlenecks, auto_fuse_pure_transforms, optimize_worker_stage_placement ];
    $join <- WaitAllQuorum;
    $route <- attribute_stage_bottlenecks ||> auto_fuse_pure_transforms ||> optimize_worker_stage_placement;
);
```

## 3.2 Actor / State Machine (fsm) (`$std::loom::actor`)

> **Requirement Source**: `an actor / state machine (fsm) needs:` (Catalog Entry **#19**, **15 requirement pillars**, Archetype Error: `E10735` / `ERR_LOOM_ACT_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes (turn) | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) mailbox enqueue & guarded transition

### 3.2.1 Requirement Pillar Traceability & Utility Coverage (15 / 15)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Identity & Addressability** | Location-Transparent ActorRef/PID, Typed Inbox Handle, Local vs. Remote Routing | `LoomActorFsmEngine.ask_with_timeout`, `LoomActorFsmEngineTicket`, `loom_act_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 2 | **Encapsulated State & Transition Model** | Private Mutable State, Explicit State/Event/Transition Table, Behavior Swap/Become | `LoomActorFsmEngine.become_swapped_behavior`, `LoomActorFsmEngine.replay_event_journal`, `ActorFsmEngineExtension.step_pure_transition`, `loom_act_fsm`, `$state_act_idle_waiting`, `MailboxDiscipline` | `ASYNC` (`$tier2_dram`) |
| 3 | **Mailbox & Message Discipline** | Bounded/Unbounded Inbox, Priority/System Mailbox Separation, Stash/Unstash for Deferred Messages | `LoomActorFsmEngine.become_swapped_behavior`, `LoomActorFsmEngineConfig`, `MailboxDiscipline`, `loom_act_fsm`, `loom_act_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Ask / Tell / Reply Semantics** | Fire-and-Forget Tell, Request-Reply Ask with Timeout, Forward Preserving Original Sender | `LoomActorFsmEngine.tell_fenced`, `LoomActorFsmEngine.ask_with_timeout`, `@LoomActorFsmEngineAttr`, `loom_act_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Lifecycle & Supervision Hooks** | PreStart, PostStop, PreRestart, PostRestart, DeathWatch/Monitor Links | `LoomActorFsmEngine.tell_fenced`, `loom_act_fsm`, `$state_act_honest_failed`, `loom_act_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **Concurrency & Turn Isolation** | Single-Threaded Turn-to-Completion Guarantee, Reentrancy Guard, Async-Await Turn Interleaving | `LoomActorFsmEngine.ask_with_timeout`, `ActorFsmEngineExtension.eval_dual_control_guard`, `loom_act_ppl::track_stashed_mailbox_depth`, `@LoomActorFsmEngineAttr`, `loom_act_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 7 | **Persistence & Event Sourcing** | Command Validation, Event Journal Append, Snapshot + Replay Recovery | `LoomActorFsmEngine.replay_event_journal`, `loom_act_fsm`, `$state_act_idle_waiting`, `loom_act_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Timers & Self-Scheduling** | Self-Targeted One-Shot/Periodic Timers, Receive-Timeout Idle Passivation | `LoomActorFsmEngine.ask_with_timeout`, `@LoomActorFsmEngineAttr`, `loom_act_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 9 | **Location & Clustering Integration** | Virtual Actors/Grains, Auto-Activation/Passivation, Shard Placement | `LoomActorFsmEngine.tell_fenced`, `loom_act_ppl::track_stashed_mailbox_depth`, `loom_act_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Serialization & Protocol Evolution** | Typed Message Envelopes, Versioned Schemas, Dead-Letter Handling | `LoomActorFsmEngine.ask_with_timeout`, `MailboxDiscipline`, `loom_act_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Observability & Introspection** | Mailbox Depth, Turn Latency, State Transition Trace, Active Actor Count | `LoomActorFsmEngine.become_swapped_behavior`, `ActorFsmEngineExtension.step_pure_transition`, `loom_act_fsm`, `$state_act_activating`, `LoomActorFsmEngineTelemetry`, `loom_act_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 12 | **Guard-Enforced Transition Tables & Honest Failure States** | Explicit State x Event x Guard -> NextState + EmittedEffects Matrix; Non-Masking Terminal Failure States Recording Machine-Readable Reason Codes and Next-Action Hints | `LoomActorFsmEngine.become_swapped_behavior`, `LoomActorFsmEngine.replay_event_journal`, `ActorFsmEngineExtension.step_pure_transition`, `ActorFsmEngineExtension.eval_dual_control_guard`, `loom_act_fsm`, `$state_act_idle_waiting` | `ASYNC` (`$tier2_dram`) |
| 13 | **Pure Transition Core vs. Imperative Side-Effect Shell** | Deterministic In-Memory State Machine Kernel Returning Declarative Side-Effect Commands Executed and Journaled by an Async Outer Daemon | `LoomActorFsmEngine.become_swapped_behavior`, `ActorFsmEngineExtension.step_pure_transition`, `ActorFsmEngineExtension.run_outbox_effect`, `loom_act_fsm`, `$state_act_in_turn`, `loom_act_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 14 | **Dual-Control & Quorum State Gates** | Built-In Pending-Approval Intermediate States Enforcing Proposer != Approver Rules, Multi-Custodian Tallying, and Expiration Timers | `LoomActorFsmEngine.become_swapped_behavior`, `ActorFsmEngineExtension.step_pure_transition`, `ActorFsmEngineExtension.eval_dual_control_guard`, `loom_act_fsm`, `$state_act_pending_quorum`, `loom_act_ppl::tune_idle_passivation_ttl` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 15 | **SQL Trigger Guarding & Non-Linear Ladder Promotion Blocks** | Database/Engine Triggers Blocking Illegal State Skips or Unauthorized Backwards Transitions Structurally | `LoomActorFsmEngine.become_swapped_behavior`, `ActorFsmEngineExtension.step_pure_transition`, `ActorFsmEngineExtension.eval_dual_control_guard`, `loom_act_fsm`, `$state_act_honest_failed`, `@LoomActorFsmEngineAttr` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |

### 3.2.2 Vetra Standard Library Utilities (`$std::loom::actor`)

```vetra
$mod <- "$std::loom::actor";

$enum: MailboxDiscipline : u16 {
    BOUNDEDFIFO = 0,
    PRIORITYSYSTEMSPLIT = 1,
    STASHDEFERRED = 2,
    EPOCHFENCEDDROPSTALE = 3
};

$enum: FsmFailureSemantics : u16 {
    HONORTERMINALSTATE = 0,
    SUPERVISERESTART = 1,
    PASSIVATEIDLE = 2,
    JOURNALREPLAYRECOVER = 3
};

// Typed configuration blueprint for LoomActorFsmEngine (pinned in $tier2_dram)
$struct: LoomActorFsmEngineConfig {
    MailboxDiscipline mode;
    FsmFailureSemantics policy;
    MailboxDiscipline mailbox_kind; // Inbox priority, stash, and epoch fencing
    u64 expected_epoch; // Reject messages stamped below current epoch
    bool pure_core_outbox_split; // State step returns declarative effect cmds
    bool honest_failure_non_masking; // Record exact failure codes without masking
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomActorFsmEngine
$struct: LoomActorFsmEngineTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomActorFsmEngineTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_act_activating {
    u64 actor_pid;
    u64 from_seq;
};
$struct: $state_act_idle_waiting {
    u32 inbox_depth;
    u64 epoch;
};
$struct: $state_act_in_turn {
    bool reentrancy_locked;
    u32 stashed;
};
$struct: $state_act_pending_quorum {
    u64 approvals;
    u64 needed;
};
$struct: $state_act_honest_failed {
    u16 reason_code;
    str recovery_hint;
};

$sig: loom_act_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomActorFsmEngine
$trait: ActorFsmEngineExtension {
    // Pure FSM returning next state + commands
    $fn: step_pure_transition(&Bytes state, &Bytes msg) -> Result[TransitionEffects, LoomError];
    // Imperative shell executing returned commands
    $async $fn: run_outbox_effect(&Bytes effect_cmd, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Block illegal non-distinct approvals
    $async $fn: eval_dual_control_guard(u64 proposer, u64 approver, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
};

// Primary stdlib orchestrable component implementing 15 capability pillars
$class: "LoomActorFsmEngine" {
    $field: LoomActorFsmEngineConfig config;
    $field: LoomActorFsmEngineTelemetry metrics;
    $field: $state_act_activating fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ActorFsmEngineExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomActorFsmEngineConfig cfg, Option[Box[ActorFsmEngineExtension]] ext) -> Result[LoomActorFsmEngine, LoomError] {
        $cslf.config = loom_act_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Fire-and-forget enqueue rejecting stale epochs
    $fn: tell_fenced(u64 actor_pid, u64 epoch, Bytes msg) -> Result[void, LoomError];
    // [ASYNC] Typed request-reply with deadline
    $async $fn: ask_with_timeout(u64 actor_pid, Bytes req, u64 timeout_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [ASYNC] Swap active state-transition table cleanly
    $async $fn: become_swapped_behavior(str behavior_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Restore snapshot + replay journal events
    $async $fn: replay_event_journal(u64 actor_pid, u64 from_seq, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomActorFsmEngineTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomActorFsmEngineConfig
$fn: loom_act_validate_spec(LoomActorFsmEngineConfig cfg) -> Result[LoomActorFsmEngineConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_act_route_hint(LoomActorFsmEngineConfig cfg, LoomActorFsmEngineTicket ticket) -> str {
    $ret $fmt("loom.act.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomActorFsmEngineAttr"(
    FsmFailureSemantics policy = FsmFailureSemantics::HONORTERMINALSTATE,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_ACT_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_act_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_act_activating, $struct:$state_act_idle_waiting, $struct:$state_act_in_turn, $struct:$state_act_pending_quorum, $struct:$state_act_honest_failed ];
    $init: $struct:$state_act_activating;
    $transitions: [
        $transition: (from: $state_act_activating, to: $state_act_idle_waiting, on: snapshot_replayed);
        $transition: (from: $state_act_idle_waiting, to: $state_act_in_turn, on: msg_dispatched);
        $transition: (from: $state_act_in_turn, to: $state_act_idle_waiting, on: turn_committed);
        $transition: (from: $state_act_pending_quorum, to: $state_act_idle_waiting, on: quorum_met);
        $transition: (from: $state_act_honest_failed, to: $state_act_activating, on: passivated);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_act_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_act_latch;
    $stage: fence_stale_epoch_at_mailbox;
    $stage: execute_pure_state_transition;
    $stage: commit_event_journal_append;
    $stage: dispatch_outbox_shell_effects;
    $route <- fence_stale_epoch_at_mailbox |> execute_pure_state_transition |> commit_event_journal_append |> dispatch_outbox_shell_effects;
    $on_sig(loom_act_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_act_ppl";
    $schedule <- "adaptive";
    $fanout <- [ profile_turn_latency_us, tune_idle_passivation_ttl, track_stashed_mailbox_depth ];
    $join <- WaitAllQuorum;
    $route <- profile_turn_latency_us ||> tune_idle_passivation_ttl ||> track_stashed_mailbox_depth;
);
```

## 3.3 Workflow / Saga / Transaction Engine (`$std::loom::workflow`)

> **Requirement Source**: `a workflow / saga / transaction engine needs:` (Catalog Entry **#21**, **15 requirement pillars**, Archetype Error: `E10736` / `ERR_LOOM_WFL_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier5_storage` | **Complexity**: O(1) step checkpoint; O(S) LIFO compensation

### 3.3.1 Requirement Pillar Traceability & Utility Coverage (15 / 15)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Durable Execution Model** | Step-Level Checkpointing, Deterministic Replay from History, Crash-Transparent Resumption | `LoomWorkflowSagaEngine.wait_durable_signal_or_timer`, `LoomWorkflowSagaEngine.redrive_dlq_dry_run`, `WorkflowSagaEngineExtension.execute_activity`, `SagaProtocolKind`, `loom_wfl_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 2 | **Transaction & Consistency Protocols** | 2PC/3PC Coordinator, Saga Forward + Compensating Rollback, Outbox/Inbox Pattern | `LoomWorkflowSagaEngine.run_reverse_compensation_saga`, `WorkflowSagaEngineExtension.execute_compensation`, `SagaProtocolKind`, `loom_wfl_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 3 | **Idempotency & Deduplication** | Idempotency Keys, Side-Effect Recording, Exactly-Once External Activity Guards | `LoomWorkflowSagaEngine.start_idempotent_run`, `WorkflowSagaEngineExtension.execute_activity`, `WorkflowSagaEngineExtension.on_human_approval_gate`, `@LoomWorkflowSagaEngineAttr`, `LoomWorkflowSagaEngineTicket`, `loom_wfl_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 4 | **Long-Running Waits & Signals** | Durable Sleep/Timers Across Days/Months, External Signal/Webhook Wait, Query Handlers | `LoomWorkflowSagaEngine.wait_durable_signal_or_timer`, `WorkflowSagaEngineExtension.on_human_approval_gate`, `@LoomWorkflowSagaEngineAttr`, `LoomWorkflowSagaEngineTicket`, `loom_wfl_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 5 | **Branching, Parallelism & Sub-Workflows** | Parallel Fan-Out/Join, Dynamic Child Workflows, Conditional Loops/Continue-As-New | `LoomWorkflowSagaEngine.start_idempotent_run`, `loom_wfl_ppl::recommend_continue_as_new`, `loom_wfl_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 6 | **Failure, Retry & Compensation Policy** | Per-Step Retry Policies, Non-Retryable Error Types, Reverse-Order Compensation | `LoomWorkflowSagaEngine.run_reverse_compensation_saga`, `WorkflowSagaEngineExtension.execute_activity`, `WorkflowSagaEngineExtension.execute_compensation`, `LoomWorkflowSagaEngineConfig`, `WorkflowConflictPolicy`, `@LoomWorkflowSagaEngineAttr` | `ASYNC` (`$tier5_storage`) |
| 7 | **Versioning & Live Patching** | In-Flight Replay Compatibility, Version Gates/Markers, Safe Code Upgrades | `LoomWorkflowSagaEngine.redrive_dlq_dry_run`, `LoomWorkflowSagaEngineConfig`, `SagaProtocolKind`, `loom_wfl_fsm`, `loom_wfl_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 8 | **Concurrency & Locking Semantics** | Optimistic Version Checks, Pessimistic Entity Locks, Isolation Levels | `LoomWorkflowSagaEngine.redrive_dlq_dry_run`, `loom_wfl_ppl::recommend_continue_as_new`, `loom_wfl_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 9 | **Cancellation, Timeouts & Deadlines** | Workflow-Level vs. Step-Level Timeouts, Graceful Cancellation with Cleanup Steps | `LoomWorkflowSagaEngine.start_idempotent_run`, `LoomWorkflowSagaEngine.run_reverse_compensation_saga`, `WorkflowSagaEngineExtension.execute_activity`, `WorkflowSagaEngineExtension.on_human_approval_gate`, `@LoomWorkflowSagaEngineAttr`, `loom_wfl_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 10 | **Human-in-the-Loop & External Approvals** | Pause-for-Approval States, Escalation Timers, Audit Attribution | `LoomWorkflowSagaEngine.wait_durable_signal_or_timer`, `WorkflowSagaEngineExtension.on_human_approval_gate`, `loom_wfl_fsm`, `$state_wfl_rolled_back`, `LoomWorkflowSagaEngineTelemetry`, `loom_wfl_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 11 | **Audit & Execution History** | Immutable Event History Log, State Inspection, Replay Debugging, Failure Root-Cause | `LoomWorkflowSagaEngine.wait_durable_signal_or_timer`, `LoomWorkflowSagaEngine.redrive_dlq_dry_run`, `loom_wfl_fsm`, `$state_wfl_scheduled`, `LoomWorkflowSagaEngineTelemetry`, `loom_wfl_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 12 | **Per-Stage Failure-to-Compensation Matrix** | Explicit Table Mapping Every Failure Code at Every Workflow Stage to Partial Side-Effect Footprint and Exact Compensation or Forward-Recovery Procedure | `LoomWorkflowSagaEngine.start_idempotent_run`, `LoomWorkflowSagaEngine.run_reverse_compensation_saga`, `WorkflowSagaEngineExtension.execute_compensation`, `WorkflowSagaEngineExtension.on_human_approval_gate`, `loom_wfl_fsm`, `$state_wfl_executing` | `ASYNC` (`$tier5_storage`) |
| 13 | **Dual/Quorum Approval Vertices & Break-Glass Override Auditing** | Interactive Human/Custodian Approval Stages Requiring Distinct Identities, Digest-Bound Signatures, Configurable Quorum Thresholds, and Immutable Escalation Trails | `LoomWorkflowSagaEngine.start_idempotent_run`, `WorkflowSagaEngineExtension.on_human_approval_gate`, `LoomWorkflowSagaEngineConfig`, `WorkflowConflictPolicy`, `LoomWorkflowSagaEngineTelemetry`, `loom_wfl_pl::verify_version_gate_determinism` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 14 | **Cross-Plane Choreography & Idempotent Redrive** | Coordinating Async Long-Running Activities, Webhook callbacks, Distributed Lock Leases, and Dry-Run Dead-Letter Replays | `LoomWorkflowSagaEngine.start_idempotent_run`, `LoomWorkflowSagaEngine.redrive_dlq_dry_run`, `WorkflowSagaEngineExtension.execute_activity`, `LoomWorkflowSagaEngineTicket`, `loom_wfl_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 15 | **Sub-Plane Reconciler Split & Append-Only Execution History Ledger** | Specialized Engines Separating Definition Publishing, Run Stepping, Event Triggers, and Human Approval Queues | `LoomWorkflowSagaEngine.run_reverse_compensation_saga`, `WorkflowSagaEngineExtension.on_human_approval_gate`, `loom_wfl_pl::coordinate_2pc_or_saga_steps`, `loom_wfl_validate_spec` | `ASYNC` (`$tier5_storage`) |

### 3.3.2 Vetra Standard Library Utilities (`$std::loom::workflow`)

```vetra
$mod <- "$std::loom::workflow";

$enum: SagaProtocolKind : u16 {
    TWOPHASECOMMIT = 0,
    ORCHESTRATEDSAGA = 1,
    TRANSACTIONALOUTBOX = 2,
    CHOREOGRAPHEDASYNC = 3
};

$enum: WorkflowConflictPolicy : u16 {
    REJECTDUPLICATEIDEMP = 0,
    ATTACHRUNNING = 1,
    TERMINATEANDRESTART = 2,
    LINEARIZABLELOCK = 3
};

// Typed configuration blueprint for LoomWorkflowSagaEngine (pinned in $tier5_storage)
$struct: LoomWorkflowSagaEngineConfig {
    SagaProtocolKind mode;
    WorkflowConflictPolicy policy;
    SagaProtocolKind protocol; // Transaction & compensation pattern
    WorkflowConflictPolicy id_reuse; // Idempotency collision behavior
    bool enforce_stage_failure_matrix; // Map every stage error -> compensation step
    bool require_distinct_approver_votes; // Enforce quorum separation of duties
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomWorkflowSagaEngine
$struct: LoomWorkflowSagaEngineTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier5_storage / $tier0_cache atomic slice)
$struct: LoomWorkflowSagaEngineTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_wfl_scheduled {
    u64 run_id;
    Bytes idemp_key;
};
$struct: $state_wfl_executing {
    u32 step_idx;
    u32 stack_depth;
};
$struct: $state_wfl_waiting {
    str signal_name;
    i64 wakeup_utc_ms;
};
$struct: $state_wfl_compensating {
    u32 undo_idx;
    u16 failed_code;
};
$struct: $state_wfl_rolled_back {
    bool history_sealed;
};

$sig: loom_wfl_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomWorkflowSagaEngine
$trait: WorkflowSagaEngineExtension {
    // Idempotent step activity
    $async $fn: execute_activity(str name, Bytes input, Bytes idemp_key, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // Reverse-order saga undo
    $async $fn: execute_compensation(str comp_name, Bytes arg, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Pause workflow for external custodian decision
    $async $fn: on_human_approval_gate(Bytes req_digest, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
};

// Primary stdlib orchestrable component implementing 15 capability pillars
$class: "LoomWorkflowSagaEngine" {
    $field: LoomWorkflowSagaEngineConfig config;
    $field: LoomWorkflowSagaEngineTelemetry metrics;
    $field: $state_wfl_scheduled fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[WorkflowSagaEngineExtension]] extension;

    // Construct & pre-warm arenas ($tier5_storage); COMPUTE validation prior to network I/O
    $fn: new(LoomWorkflowSagaEngineConfig cfg, Option[Box[WorkflowSagaEngineExtension]] ext) -> Result[LoomWorkflowSagaEngine, LoomError] {
        $cslf.config = loom_wfl_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Exactly-once workflow launch
    $async $fn: start_idempotent_run(str def_ver, Bytes idemp_key, Bytes arg, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Persist wait state surviving restarts
    $async $fn: wait_durable_signal_or_timer(str signal_name, u64 wait_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Option[Bytes], LoomError]];
    // [ASYNC] Lookup stage matrix & unwind committed steps
    $async $fn: run_reverse_compensation_saga(u64 failed_stage, u16 err_code, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Inspect & safely replay failed executions
    $async $fn: redrive_dlq_dry_run(u64 wf_id, bool apply, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u32, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomWorkflowSagaEngineTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomWorkflowSagaEngineConfig
$fn: loom_wfl_validate_spec(LoomWorkflowSagaEngineConfig cfg) -> Result[LoomWorkflowSagaEngineConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_wfl_route_hint(LoomWorkflowSagaEngineConfig cfg, LoomWorkflowSagaEngineTicket ticket) -> str {
    $ret $fmt("loom.wfl.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomWorkflowSagaEngineAttr"(
    WorkflowConflictPolicy policy = WorkflowConflictPolicy::REJECTDUPLICATEIDEMP,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_WFL_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_wfl_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_wfl_scheduled, $struct:$state_wfl_executing, $struct:$state_wfl_waiting, $struct:$state_wfl_compensating, $struct:$state_wfl_rolled_back ];
    $init: $struct:$state_wfl_scheduled;
    $transitions: [
        $transition: (from: $state_wfl_scheduled, to: $state_wfl_executing, on: worker_claimed);
        $transition: (from: $state_wfl_executing, to: $state_wfl_waiting, on: timer_or_signal_wait);
        $transition: (from: $state_wfl_waiting, to: $state_wfl_executing, on: event_arrived);
        $transition: (from: $state_wfl_compensating, to: $state_wfl_rolled_back, on: all_undone);
        $transition: (from: $state_wfl_rolled_back, to: $state_wfl_scheduled, on: redriven);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_wfl_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_wfl_latch;
    $stage: verify_version_gate_determinism;
    $stage: append_side_effect_to_history;
    $stage: coordinate_2pc_or_saga_steps;
    $stage: unwind_failed_stages_reverse;
    $route <- verify_version_gate_determinism |> append_side_effect_to_history |> coordinate_2pc_or_saga_steps |> unwind_failed_stages_reverse;
    $on_sig(loom_wfl_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_wfl_ppl";
    $schedule <- "adaptive";
    $fanout <- [ audit_history_event_bloat, recommend_continue_as_new, profile_compensation_success ];
    $join <- WaitAllQuorum;
    $route <- audit_history_event_bloat ||> recommend_continue_as_new ||> profile_compensation_success;
);
```

## 3.4 Durable-process-engine / Human-task-workflow / Event-runbook & Lock Coordinator (`$std::loom::process_plane`)

> **Requirement Source**: `a durable-process-engine / human-task-workflow / event-runbook & lock coordinator needs:` (Catalog Entry **#102**, **12 requirement pillars**, Archetype Error: `E10737` / `ERR_LOOM_PRCP_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier5_storage` | **Complexity**: O(1) skip-locked claim; O(H) replay determinism

### 3.4.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Four-Surface Segregated Reconciler Split: Definitions, Runs, Events & Humans** | Partitioning Durable Workflows Across Versioned Blueprint Publishers, Execution Steppers, Signal Dispatchers, and Approval Task Engines | `LoomDurableProcessPlane.publish_immutable_version`, `DurableProcessPlaneExtension.claim_human_approval`, `loom_prcp_pl::pin_immutable_definition_version`, `@LoomDurableProcessPlaneAttr`, `loom_prcp_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 2 | **Append-Only Immutable Execution History Triggers** | `reject_history_mutation`) (Structurally Forbidding History Deletion or Tampering Inside Relational Process Databases so Deterministic Replay Holds | `LoomDurableProcessPlane.publish_immutable_version`, `LoomDurableProcessPlane.checkpoint_continue_as_new`, `DurableProcessPlaneExtension.step_definition_publish`, `DurableProcessPlaneExtension.run_parameterized_runbook`, `LoomDurableProcessPlaneConfig`, `ProcessSubReconciler` | `ASYNC` (`$tier5_storage`) |
| 3 | **Immutable Published Workflow Definitions & Versioned Pinning on Active Runs** | Allowing Safe Live Blueprint Evolution Without Breaking In-Flight Replay Determinism of Long-Running Instances | `LoomDurableProcessPlane.publish_immutable_version`, `DurableProcessPlaneExtension.step_definition_publish`, `LoomDurableProcessPlaneConfig`, `ProcessSubReconciler`, `loom_prcp_fsm`, `loom_prcp_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 4 | **Skip-Locked Worker Claiming With Lease Extension & Heartbeat Fencing** | Supporting High-Concurrency Distributed Activity Polling Where Expired Claims Re-Queue Cleanly Without Double Execution | `LoomDurableProcessPlane.claim_skip_locked_step`, `loom_prcp_fsm`, `$state_prcp_mutex_locked`, `loom_prcp_pl::verify_fk_drift_views_clean`, `loom_prcp_ppl::track_human_approval_sla`, `LoomDurableProcessPlaneTicket` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 5 | **First-Class Human-In-The-Loop Approval Tasks With Escalation & Reminders** | Creating Claimable Approval Queues Enforcing Proposer != Approver Rules, Delegations, Quorum Counts, and Expiry Timers | `LoomDurableProcessPlane.publish_immutable_version`, `DurableProcessPlaneExtension.claim_human_approval`, `loom_prcp_pl::pin_immutable_definition_version`, `loom_prcp_ppl::compact_history_thresholds`, `loom_prcp_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 6 | **Durable External Signals, Triggers, Event Matching & Webhook Wakeups** | Persisting Arbitrary Wait States Across Days/Months While Safely Resuming Exact Continuation Frames Upon Correlated Event Arrival | `LoomDurableProcessPlane.claim_skip_locked_step`, `loom_prcp_fsm`, `$state_prcp_drafting`, `@LoomDurableProcessPlaneAttr`, `loom_prcp_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 7 | **Built-In Distributed Entity Mutex Locks With Admin Break-Glass Release** | Preventing Overlapping Concurrent Mutations on Shared Workflow Entities While Auditing Forced Lock Breaks | `LoomDurableProcessPlane.acquire_entity_mutex_fenced`, `LoomDurableProcessPlaneTelemetry`, `loom_prcp_ppl::track_human_approval_sla`, `LoomDurableProcessPlaneTicket`, `loom_prcp_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 8 | **Declarative Operational Runbook Catalog & Parameterized Execution Engine** | Treating Standard Recovery Procedures as Audited Versioned Processes Complete With Compensation Steps | `LoomDurableProcessPlane.checkpoint_continue_as_new`, `DurableProcessPlaneExtension.run_parameterized_runbook`, `loom_prcp_fsm`, `$state_prcp_awaiting_human`, `LoomDurableProcessPlaneTelemetry`, `loom_prcp_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 9 | **Automated Continue-As-New Checkpointing for Infinite/Long Workflows** | Compacting Unbounded Event History Lists Into Compact Reset Snapshots to Bound Execution Overhead | `LoomDurableProcessPlane.checkpoint_continue_as_new`, `LoomDurableProcessPlaneConfig`, `ProcessSubReconciler`, `loom_prcp_fsm`, `loom_prcp_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 10 | **Foreign-Key Drift Views & Per-Scope Cost/Projection Compilers** | Validating Cross-Table Relational Continuity and Rendering Role-Scoped Process Read Projections Safely | `LoomDurableProcessPlane.publish_immutable_version`, `DurableProcessPlaneExtension.run_parameterized_runbook`, `LoomDurableProcessPlaneConfig`, `ProcessSubReconciler`, `loom_prcp_fsm`, `loom_prcp_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 11 | **Idempotent Run Start via `(definition_id, idempotency_key)` Tuples** | Guaranteeing External Retries Never Duplicate Side-Effecting Business Workflows | `LoomDurableProcessPlane.acquire_entity_mutex_fenced`, `DurableProcessPlaneExtension.step_definition_publish`, `LoomDurableProcessPlaneTicket`, `loom_prcp_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 12 | **Durable Process Telemetry** | Active Runs by Version, Step Queue Lag, History Length Distribution, Pending Human Approvals, Broken Locks, and Compensation Frequency | `LoomDurableProcessPlane.publish_immutable_version`, `LoomDurableProcessPlane.claim_skip_locked_step`, `LoomDurableProcessPlane.checkpoint_continue_as_new`, `DurableProcessPlaneExtension.step_definition_publish`, `DurableProcessPlaneExtension.claim_human_approval`, `DurableProcessPlaneExtension.run_parameterized_runbook` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |

### 3.4.2 Vetra Standard Library Utilities (`$std::loom::process_plane`)

```vetra
$mod <- "$std::loom::process_plane";

$enum: ProcessSubReconciler : u16 {
    DEFINITIONSPLANE = 0,
    RUNSPLANE = 1,
    EVENTSTRIGGERSPLANE = 2,
    HUMANTASKSPLANE = 3
};

$enum: ProcessLockAction : u16 {
    ACQUIREENTITYMUTEX = 0,
    EXTENDLEASE = 1,
    RELEASECLEAN = 2,
    ADMINBREAKLOCK = 3
};

// Typed configuration blueprint for LoomDurableProcessPlane (pinned in $tier5_storage)
$struct: LoomDurableProcessPlaneConfig {
    ProcessSubReconciler mode;
    ProcessLockAction policy;
    ProcessSubReconciler sub_plane; // 4-way segregated process reconciler
    bool immutable_history_triggers; // DB BEFORE UPDATE/DELETE trigger active
    bool pin_definition_version_per_run; // Freeze blueprint version for active runs
    u64 default_human_escalation_ms; // Auto-escalate unclaimed approval SLA
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomDurableProcessPlane
$struct: LoomDurableProcessPlaneTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier5_storage / $tier0_cache atomic slice)
$struct: LoomDurableProcessPlaneTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_prcp_drafting {
    u64 def_id;
    bool triggers_verified;
};
$struct: $state_prcp_active_version {
    u64 run_id;
    u64 skip_lock_lease;
};
$struct: $state_prcp_awaiting_human {
    u64 reviewer_id;
    u64 remind_at_ms;
};
$struct: $state_prcp_mutex_locked {
    Bytes entity_id;
    u64 owner_epoch;
};
$struct: $state_prcp_compacted {
    u64 prev_run_id;
    u64 new_run_id;
};

$sig: loom_prcp_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomDurableProcessPlane
$trait: DurableProcessPlaneExtension {
    // Validate & freeze new immutable version
    $async $fn: step_definition_publish(Bytes blueprint_doc, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // Enforce proposer != reviewer & quorum
    $async $fn: claim_human_approval(u64 task_id, u64 reviewer_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[ApprovalVerdict, LoomError]];
    // Execute audited remediation process
    $async $fn: run_parameterized_runbook(str runbook_id, Bytes params, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomDurableProcessPlane" {
    $field: LoomDurableProcessPlaneConfig config;
    $field: LoomDurableProcessPlaneTelemetry metrics;
    $field: $state_prcp_drafting fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[DurableProcessPlaneExtension]] extension;

    // Construct & pre-warm arenas ($tier5_storage); COMPUTE validation prior to network I/O
    $fn: new(LoomDurableProcessPlaneConfig cfg, Option[Box[DurableProcessPlaneExtension]] ext) -> Result[LoomDurableProcessPlane, LoomError] {
        $cslf.config = loom_prcp_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Compile & store read-only blueprint
    $async $fn: publish_immutable_version(str proc_name, Bytes dag_spec, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Atomic DB SKIP-LOCKED step claim
    $async $fn: claim_skip_locked_step(str worker_id, u64 lease_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Option[ProcessStep], LoomError]];
    // [ASYNC] Prevent concurrent entity overlap + break-glass
    $async $fn: acquire_entity_mutex_fenced(Bytes entity_id, u64 ttl_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Roll history over keeping FK lineage
    $async $fn: checkpoint_continue_as_new(u64 run_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomDurableProcessPlaneTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomDurableProcessPlaneConfig
$fn: loom_prcp_validate_spec(LoomDurableProcessPlaneConfig cfg) -> Result[LoomDurableProcessPlaneConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_prcp_route_hint(LoomDurableProcessPlaneConfig cfg, LoomDurableProcessPlaneTicket ticket) -> str {
    $ret $fmt("loom.prcp.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomDurableProcessPlaneAttr"(
    ProcessLockAction policy = ProcessLockAction::ACQUIREENTITYMUTEX,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_PRCP_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_prcp_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_prcp_drafting, $struct:$state_prcp_active_version, $struct:$state_prcp_awaiting_human, $struct:$state_prcp_mutex_locked, $struct:$state_prcp_compacted ];
    $init: $struct:$state_prcp_drafting;
    $transitions: [
        $transition: (from: $state_prcp_drafting, to: $state_prcp_active_version, on: published_immutable);
        $transition: (from: $state_prcp_active_version, to: $state_prcp_awaiting_human, on: human_task_opened);
        $transition: (from: $state_prcp_awaiting_human, to: $state_prcp_active_version, on: decision_signed);
        $transition: (from: $state_prcp_mutex_locked, to: $state_prcp_active_version, on: lock_released_or_broken);
        $transition: (from: $state_prcp_compacted, to: $state_prcp_active_version, on: resumed);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_prcp_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_prcp_latch;
    $stage: pin_immutable_definition_version;
    $stage: claim_skip_locked_with_fencing;
    $stage: route_events_and_human_gates;
    $stage: verify_fk_drift_views_clean;
    $route <- pin_immutable_definition_version |> claim_skip_locked_with_fencing |> route_events_and_human_gates |> verify_fk_drift_views_clean;
    $on_sig(loom_prcp_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_prcp_ppl";
    $schedule <- "1f1b";
    $fanout <- [ track_human_approval_sla, compact_history_thresholds, compile_role_scoped_projections ];
    $join <- WaitAllQuorum;
    $route <- track_human_approval_sla ||> compact_history_thresholds ||> compile_role_scoped_projections;
);
```


## Container adapters

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `step` | `loom_pipelines_container_step_encode` / `_decode` | run (text), step (text), state (uint), event (uint), payload (bytes) |
| `signal` | `loom_pipelines_container_signal_encode` / `_decode` | run (text), name (text), payload (bytes) |
