# `$std::loom` part 2: Channels, Reactors, Synchronization, Contexts, Reactive Blackboards & Collectives

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-reference-tables-library.md) | [15](./std-loom-reference-tables-library.md) | [16](./std-loom-reference-tables-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 2. Channels, Reactors, Synchronization, Contexts, Reactive Blackboards & Collectives

Multi-plane queues/channels, OS/hardware I/O reactors, sync/coordination primitives, singleflight coalescing batchers, CEP event-time streams, structured cancellation/scope trees, SIMD/RDMA collectives, and reactive tuple-space blackboards.

## 2.1 Channel / Queue / Bus (`$std::loom::channel`)

> **Requirement Source**: `a channel / queue / bus needs:` (Catalog Entry **#7**, **15 requirement pillars**, Archetype Error: `E10726` / `ERR_LOOM_CHN_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) SPSC/MPMC ring; O(log P) jump-hash partition

### 2.1.1 Requirement Pillar Traceability & Utility Coverage (15 / 15)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Topology & Cardinality** | SPSC, MPSC, SPMC, MPMC, Broadcast, Pub/Sub, Watch/Latest-Value | `LoomChannelBus.route_jump_partition`, `LoomChannelBusTelemetry`, `loom_chn_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 2 | **Delivery & Ordering Guarantees** | FIFO, LIFO, Priority, Causal, Total Order, At-Most/At-Least/Exactly-Once | `LoomChannelBus.fetch_with_delivery_token`, `ChannelBusExtension.on_cdc_publish`, `LoomChannelBusConfig`, `ChannelPlaneKind`, `loom_chn_fsm`, `loom_chn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 3 | **Capacity, Buffering & Overflow Policy** | Unbounded, Bounded, Ring/Circular, Drop-Oldest, Drop-Newest, Block, Reject | `LoomChannelBus.publish_with_backpressure`, `LoomChannelBusConfig`, `ChannelOverflowPolicy`, `loom_chn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 4 | **Sync & Async Interface** | Blocking Send/Recv, Non-Blocking Try, Async Poll/Waker, Batch Drain/Fill, Select/Multiplex | `LoomChannelBus.fetch_with_delivery_token`, `ChannelBusExtension.on_cdc_publish`, `loom_chn_fsm`, `$state_chn_half_closed`, `loom_chn_pl::mint_delivery_settlement_token`, `loom_chn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 5 | **Memory & Ownership Semantics** | Zero-Copy Move, Borrowed/Loaned Slices, Shared/Arc, Arena/Pool-Backed, DMA/SHM | `LoomChannelBus.route_jump_partition`, `LoomChannelBusConfig`, `ChannelPlaneKind`, `loom_chn_fsm`, `loom_chn_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 6 | **Backpressure & Flow Control** | Credits/Permits, High/Low Watermarks, Producer Throttling, Windowing | `LoomChannelBus.publish_with_backpressure`, `LoomChannelBusConfig`, `ChannelOverflowPolicy`, `loom_chn_pl::compute_jump_hash_lane`, `loom_chn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 7 | **Framing, Serialization & Schema Boundary** | Typed In-Memory, Length-Prefixed, Zero-Copy Codec, Versioned Envelopes | `LoomChannelBus.route_jump_partition`, `ChannelPlaneKind`, `loom_chn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Lifecycle, Closure & Half-Close Semantics** | Graceful Close, Drain-on-Close, Disconnect Detection, Orphan/Drop Cleanup | `LoomChannelBus.dry_run_dlq_replay`, `loom_chn_fsm`, `$state_chn_dlq_redriving`, `loom_chn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 9 | **Partitioning, Sharding & Routing Keys** | Key-Hashed Lanes, Topic/Filter Matching, Dead-Letter Sink | `LoomChannelBus.dry_run_dlq_replay`, `ChannelBusExtension.on_dlq_filter`, `loom_chn_ppl::detect_stuck_partition_leases`, `loom_chn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Concurrency & Contention Discipline** | Lock-Free/Wait-Free Atomics, Cache-Line Padding, Spin-Then-Park, NUMA Locality | `LoomChannelBus.publish_with_backpressure`, `loom_chn_ppl::monitor_consumer_lag`, `loom_chn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 11 | **Observability & Health Metrics** | Depth, Enqueue/Dequeue Rate, Wait Latency, Drop/Reject Counts, Lag | `LoomChannelBus.publish_with_backpressure`, `LoomChannelBusTelemetry`, `loom_chn_pl::enforce_credit_watermark_or_reject`, `loom_chn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 12 | **Three-Plane Channel Taxonomy: Durable, Stream & Session** | Unified Addressing and Policy Governance Across Persistent Brokered Topics/DLQs, Low-Latency Ephemeral Data Streams, and Bidirectional Interactive Tool/Control Session Channels | `LoomChannelBus.dry_run_dlq_replay`, `LoomChannelBusConfig`, `ChannelOverflowPolicy`, `loom_chn_pl::mint_delivery_settlement_token`, `loom_chn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 13 | **Strict-Order Change-Data-Capture & Reject-On-Full Backpressure** | Jump-Hash Partition Pinning, Monotonic Sequence Watermarks, Single-Use Settler Delivery Tokens, and Explicit Reject-New Backpressure for Loss-Intolerant Pipelines | `LoomChannelBus.route_jump_partition`, `LoomChannelBus.publish_with_backpressure`, `LoomChannelBus.fetch_with_delivery_token`, `ChannelBusExtension.on_cdc_publish`, `LoomChannelBusConfig`, `ChannelOverflowPolicy` | `ASYNC` (`$tier2_dram`) |
| 14 | **Schema-Registry Subject Binding & Dead-Letter Replay** | Mandatory Producer/Consumer Schema Compatibility Verification; Dry-Run Filtered Redrive from Dead-Letter Sinks into Live Partitions under Audit Approval | `LoomChannelBus.dry_run_dlq_replay`, `ChannelBusExtension.on_dlq_filter`, `LoomChannelBusTelemetry`, `loom_chn_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 15 | **Mandatory Dead-Letter Queue Guard & Single-Use Settlement Tokens** | Structural Rejection of Self-Referential or Missing DLQs Alongside Proof-of-Delivery Consumption Tokens | `LoomChannelBus.fetch_with_delivery_token`, `LoomChannelBus.dry_run_dlq_replay`, `LoomChannelBusConfig`, `ChannelOverflowPolicy`, `loom_chn_pl::enforce_credit_watermark_or_reject`, `@LoomChannelBusAttr` | `ASYNC` (`$tier2_dram`) |

### 2.1.2 Vetra Standard Library Utilities (`$std::loom::channel`)

```vetra
$mod <- "$std::loom::channel";

$enum: ChannelPlaneKind : u16 {
    DURABLETOPICQUEUE = 0,
    LOWLATENCYSTREAM = 1,
    INTERACTIVESESSION = 2
};

$enum: ChannelOverflowPolicy : u16 {
    BLOCKPRODUCER = 0,
    DROPOLDEST = 1,
    DISCARDNEWREJECT = 2,
    DEADLETTERSPILL = 3
};

// Typed configuration blueprint for LoomChannelBus (pinned in $tier2_dram)
$struct: LoomChannelBusConfig {
    ChannelPlaneKind mode;
    ChannelOverflowPolicy policy;
    ChannelPlaneKind plane_kind; // Unified 3-plane channel class
    ChannelOverflowPolicy overflow; // Backpressure saturation rule
    bool require_dlq_guard; // Reject creation if DLQ missing or self-loop
    bool require_delivery_token; // Issue single-use settlement tokens
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomChannelBus
$struct: LoomChannelBusTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomChannelBusTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_chn_open {
    u64 head_seq;
    u64 depth;
};
$struct: $state_chn_pressured {
    u64 rejected_count;
    u64 high_wm;
};
$struct: $state_chn_dlq_redriving {
    u64 replay_cursor;
    bool approved;
};
$struct: $state_chn_half_closed {
    u64 pending_acks;
};
$struct: $state_chn_closed {
    bool orphans_cleaned;
};

$sig: loom_chn_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomChannelBus
$trait: ChannelBusExtension {
    // Strict-order jump-hash partition send
    $async $fn: on_cdc_publish(u64 seq_watermark, Bytes payload, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // Verify caller identity & settle
    $async $fn: on_settle(Bytes delivery_token, bool ack, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Predicate for selective dry-run replay
    $fn: on_dlq_filter(&DlqEntry entry) -> bool;
};

// Primary stdlib orchestrable component implementing 15 capability pillars
$class: "LoomChannelBus" {
    $field: LoomChannelBusConfig config;
    $field: LoomChannelBusTelemetry metrics;
    $field: $state_chn_open fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ChannelBusExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomChannelBusConfig cfg, Option[Box[ChannelBusExtension]] ext) -> Result[LoomChannelBus, LoomError] {
        $cslf.config = loom_chn_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Zero-state jump consistent partitioner
    $fn: route_jump_partition(u64 key_hash, i32 num_parts) -> i32;
    // [ASYNC] Enqueue honoring DISCARD_NEW_REJECT
    $async $fn: publish_with_backpressure(Bytes msg, u64 watermark, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Pull batch + single-use tokens
    $async $fn: fetch_with_delivery_token(str group, u32 batch, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[$list[SettledEnvelope], LoomError]];
    // [ASYNC] Audited dead-letter range redrive
    $async $fn: dry_run_dlq_replay(u64 start_seq, u64 end_seq, bool execute, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[ReplayPlan, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomChannelBusTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomChannelBusConfig
$fn: loom_chn_validate_spec(LoomChannelBusConfig cfg) -> Result[LoomChannelBusConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_chn_route_hint(LoomChannelBusConfig cfg, LoomChannelBusTicket ticket) -> str {
    $ret $fmt("loom.chn.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomChannelBusAttr"(
    ChannelOverflowPolicy policy = ChannelOverflowPolicy::BLOCKPRODUCER,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_CHN_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_chn_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_chn_open, $struct:$state_chn_pressured, $struct:$state_chn_dlq_redriving, $struct:$state_chn_half_closed, $struct:$state_chn_closed ];
    $init: $struct:$state_chn_open;
    $transitions: [
        $transition: (from: $state_chn_open, to: $state_chn_pressured, on: watermark_full);
        $transition: (from: $state_chn_pressured, to: $state_chn_open, on: depth_below_low_wm);
        $transition: (from: $state_chn_dlq_redriving, to: $state_chn_open, on: replay_finished);
        $transition: (from: $state_chn_half_closed, to: $state_chn_closed, on: drained);
        $transition: (from: $state_chn_closed, to: $state_chn_open, on: reopened);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_chn_pl";
    $threading <- "SIME";
    $rob <- 64;
    $latch: loom_chn_latch;
    $stage: check_schema_subject_compat;
    $stage: compute_jump_hash_lane;
    $stage: enforce_credit_watermark_or_reject;
    $stage: mint_delivery_settlement_token;
    $route <- check_schema_subject_compat |> compute_jump_hash_lane |> enforce_credit_watermark_or_reject |> mint_delivery_settlement_token;
    $on_sig(loom_chn_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_chn_ppl";
    $schedule <- "adaptive";
    $fanout <- [ monitor_consumer_lag, adjust_credit_windows, detect_stuck_partition_leases ];
    $join <- WaitAllQuorum;
    $route <- monitor_consumer_lag ||> adjust_credit_windows ||> detect_stuck_partition_leases;
);
```

## 2.2 Reactor / Poller / Event Loop (`$std::loom::reactor`)

> **Requirement Source**: `a reactor / poller / event loop needs:` (Catalog Entry **#8**, **14 requirement pillars**, Archetype Error: `E10727` / `ERR_LOOM_RCT_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: no (pinned core) | **Arena Tier**: `$tier0_cache` | **Complexity**: O(1) io_uring/epoll dispatch; O(1) hot-ptr swap

### 2.2.1 Requirement Pillar Traceability & Utility Coverage (14 / 14)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **OS & Hardware I/O Backends** | io_uring, epoll, kqueue, IOCP, DPDK/Userspace Poll, DMA Completion Queues | `LoomEventReactor.poll_once_bounded`, `EventReactorExtension.on_completion_cqe`, `loom_rct_pl::drain_hierarchical_timing_wheel`, `loom_rct_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 2 | **Readiness vs. Completion Semantics** | Edge/Level-Triggered Readiness, Proactor/Async Completion Rings, Registered Buffers | `LoomEventReactor.swap_immutable_hot_table`, `EventReactorExtension.on_completion_cqe`, `LoomEventReactorConfig`, `ReactorBackendKind`, `loom_rct_fsm`, `loom_rct_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 3 | **Registration, Interest & Token Mapping** | FD/Handle Table, Interest Masks Read/Write/Error, Slab/Generational Tokens | `LoomEventReactor.register_fd_handle`, `LoomEventReactor.swap_immutable_hot_table`, `EventReactorExtension.on_hot_table_swap`, `LoomEventReactorTelemetry`, `LoomEventReactorTicket`, `loom_rct_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 4 | **Waker & Notification Dispatch** | Task Waker Registry, Cross-Thread Eventfd/Pipe Wakeup, Batch Event Delivery | `LoomEventReactor.bind_nic_irq_rps_core`, `EventReactorExtension.on_os_signal`, `loom_rct_pl::observe_atomic_snapshot_swap`, `loom_rct_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 5 | **Timer & Timeout Integration** | Hierarchical Timing Wheel, Min-Heap Timers, Coalescing, Monotonic Deadlines | `LoomEventReactor.poll_once_bounded`, `@LoomEventReactorAttr`, `loom_rct_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 6 | **Signal, Trap & OS Event Handling** | POSIX Signals, Child Exit/SIGCHLD, File/FS Watchers, Device Hotplug | `LoomEventReactor.swap_immutable_hot_table`, `EventReactorExtension.on_os_signal`, `@LoomEventReactorAttr`, `loom_rct_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 7 | **Polling & Idle Policy** | Busy-Poll/Spin Budget, Adaptive Sleep/Park, Max Events Per Tick, Starvation Prevention | `LoomEventReactor.poll_once_bounded`, `LoomEventReactorConfig`, `ReactorIdleStrategy`, `loom_rct_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 8 | **Threading & Sharding Model** | Thread-Per-Core Shared-Nothing, Dedicated I/O Thread Pool, Work-Stealing Handoff | `LoomEventReactor.bind_nic_irq_rps_core`, `loom_rct_ppl::tune_busy_spin_cycles`, `ReactorBackendKind`, `loom_rct_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 9 | **Resource & Descriptor Limits** | Max FDs, Registered Buffer Pools, Memory Pinning Quotas, Backpressure on Accept | `LoomEventReactor.register_fd_handle`, `EventReactorExtension.on_completion_cqe`, `LoomEventReactorConfig`, `ReactorIdleStrategy`, `loom_rct_pl::drain_hierarchical_timing_wheel`, `loom_rct_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 10 | **Fault & Error Semantics** | Spurious Wakeups, EAGAIN/EWOULDBLOCK, Hung/Closed Peer Detection, Reactor Recovery | `LoomEventReactor.swap_immutable_hot_table`, `loom_rct_fsm`, `$state_rct_shutting_down`, `loom_rct_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 11 | **Observability & Loop Health** | Poll Latency, Tick Duration, Event-Loop Lag, Active Handles, Syscall Rate | `LoomEventReactor.poll_once_bounded`, `LoomEventReactorTelemetry`, `LoomEventReactorTicket`, `loom_rct_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 12 | **Strict Hot-Data vs. Asynchronous Control Loop Isolation** | Dedicated Pinned Reader Threads Serving Sub-Millisecond Packets/Queries from Lock-Free Immutable Tables, Completely Decoupled from Async Control/Compilation/Storage Threads | `LoomEventReactor.swap_immutable_hot_table`, `LoomEventReactor.poll_once_bounded`, `LoomEventReactor.bind_nic_irq_rps_core`, `EventReactorExtension.on_hot_table_swap`, `LoomEventReactorConfig`, `ReactorBackendKind` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 13 | **Validate-Then-Swap Immutable Table Reloading** | Background Staging, Signature/Schema Check, and Atomic Arc/Pointer Swap of Compiled Route, Zone, and Policy Snapshots Without Dropping Poll Ticks | `LoomEventReactor.swap_immutable_hot_table`, `LoomEventReactor.poll_once_bounded`, `EventReactorExtension.on_hot_table_swap`, `LoomEventReactorConfig`, `ReactorIdleStrategy`, `loom_rct_pl::drain_hierarchical_timing_wheel` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 14 | **Hardware NIC Queue, RPS/XPS & IRQ Affinity Steering** | RSS Spread, Receive/Transmit Packet Steering Across Pinned Cores, and Zero-Copy XDP/Socket Fast Paths | `LoomEventReactor.bind_nic_irq_rps_core`, `EventReactorExtension.on_completion_cqe`, `EventReactorExtension.on_os_signal`, `loom_rct_pl::reap_io_uring_cqes`, `loom_rct_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |

### 2.2.2 Vetra Standard Library Utilities (`$std::loom::reactor`)

```vetra
$mod <- "$std::loom::reactor";

$enum: ReactorBackendKind : u16 {
    IOURINGPROACTOR = 0,
    EPOLLEDGE = 1,
    KQUEUEWAIT = 2,
    DPDKUSERSPACEPOLL = 3
};

$enum: ReactorIdleStrategy : u16 {
    SPINTHENPARK = 0,
    BUSYPOLLBUDGET = 1,
    ADAPTIVESLEEP = 2,
    YIELDEVERYTICK = 3
};

// Typed configuration blueprint for LoomEventReactor (pinned in $tier0_cache)
$struct: LoomEventReactorConfig {
    ReactorBackendKind mode;
    ReactorIdleStrategy policy;
    ReactorBackendKind backend; // OS/hardware completion or readiness engine
    bool strict_hot_data_split; // Isolate reader loop from control/compile threads
    u32 max_events_per_tick; // Bound tick batch to prevent starvation
    u32 irq_affinity_core; // Pinned NIC queue / RPS / XPS CPU core
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomEventReactor
$struct: LoomEventReactorTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier0_cache / $tier0_cache atomic slice)
$struct: LoomEventReactorTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_rct_initializing {
    u32 reg_bufs;
    bool timing_wheel_ok;
};
$struct: $state_rct_polling {
    u64 tick_count;
    u64 active_fds;
};
$struct: $state_rct_swapping_table {
    u64 new_gen;
    bool verified;
};
$struct: $state_rct_backpressured {
    u64 fd_limit;
    bool accept_paused;
};
$struct: $state_rct_shutting_down {
    u32 remaining_wq;
};

$sig: loom_rct_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomEventReactor
$trait: EventReactorExtension {
    // Process zero-copy registered buffer completion
    $fn: on_completion_cqe(u64 token, i32 res_bytes) -> Result[void, LoomError];
    // Validate-then-swap lock-free Arc pointer
    $fn: on_hot_table_swap(Bytes compiled_snapshot) -> Result[bool, LoomError];
    // Fast non-blocking signal wake dispatch
    $fn: on_os_signal(i32 sig_num) -> void;
};

// Primary stdlib orchestrable component implementing 14 capability pillars
$class: "LoomEventReactor" {
    $field: LoomEventReactorConfig config;
    $field: LoomEventReactorTelemetry metrics;
    $field: $state_rct_initializing fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[EventReactorExtension]] extension;

    // Construct & pre-warm arenas ($tier0_cache); COMPUTE validation prior to network I/O
    $fn: new(LoomEventReactorConfig cfg, Option[Box[EventReactorExtension]] ext) -> Result[LoomEventReactor, LoomError] {
        $cslf.config = loom_rct_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Bind generational slab token
    $fn: register_fd_handle(i32 fd, u32 interest_mask) -> Result[u64, LoomError];
    // [COMPUTE] Atomic RCU/Arc pointer publication
    $fn: swap_immutable_hot_table(Bytes candidate_table) -> Result[u64, LoomError];
    // [ASYNC] Drain timing wheel + CQEs lock-free
    $async $fn: poll_once_bounded(u32 budget_us, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u32, LoomError]];
    // [COMPUTE] Steer NIC RX/TX IRQ to pinned core
    $fn: bind_nic_irq_rps_core(str iface, u32 core_id) -> Result[void, LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomEventReactorTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomEventReactorConfig
$fn: loom_rct_validate_spec(LoomEventReactorConfig cfg) -> Result[LoomEventReactorConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_rct_route_hint(LoomEventReactorConfig cfg, LoomEventReactorTicket ticket) -> str {
    $ret $fmt("loom.rct.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomEventReactorAttr"(
    ReactorIdleStrategy policy = ReactorIdleStrategy::SPINTHENPARK,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_RCT_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_rct_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_rct_initializing, $struct:$state_rct_polling, $struct:$state_rct_swapping_table, $struct:$state_rct_backpressured, $struct:$state_rct_shutting_down ];
    $init: $struct:$state_rct_initializing;
    $transitions: [
        $transition: (from: $state_rct_initializing, to: $state_rct_polling, on: loop_started);
        $transition: (from: $state_rct_polling, to: $state_rct_swapping_table, on: swap_staged);
        $transition: (from: $state_rct_swapping_table, to: $state_rct_polling, on: arc_flipped);
        $transition: (from: $state_rct_backpressured, to: $state_rct_polling, on: fds_reclaimed);
        $transition: (from: $state_rct_shutting_down, to: $state_rct_initializing, on: loop_exited);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_rct_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_rct_latch;
    $stage: drain_hierarchical_timing_wheel;
    $stage: reap_io_uring_cqes;
    $stage: dispatch_waker_notifications;
    $stage: observe_atomic_snapshot_swap;
    $route <- drain_hierarchical_timing_wheel |> reap_io_uring_cqes |> dispatch_waker_notifications |> observe_atomic_snapshot_swap;
    $on_sig(loom_rct_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_rct_ppl";
    $schedule <- "adaptive";
    $fanout <- [ profile_tick_lag_us, tune_busy_spin_cycles, balance_thread_per_core_queues ];
    $join <- WaitAllQuorum;
    $route <- profile_tick_lag_us ||> tune_busy_spin_cycles ||> balance_thread_per_core_queues;
);
```

## 2.3 Synchronizer / Coordinator (`$std::loom::sync`)

> **Requirement Source**: `a synchronizer / coordinator needs:` (Catalog Entry **#10**, **14 requirement pillars**, Archetype Error: `E10728` / `ERR_LOOM_SYN_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier0_cache` | **Complexity**: O(1) MCS/seqlock/CAS; O(1) SKIP-LOCKED claim

### 2.3.1 Requirement Pillar Traceability & Utility Coverage (14 / 14)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Mutual Exclusion & Shared-Access Primitives** | Mutex, RwLock, Spinlock, Fair/Queue Locks MCS/CLH, Seqlock | `LoomSynchronizer.acquire_ordered_multi`, `loom_syn_pl::verify_lock_order_rank`, `loom_syn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 2 | **Signaling & Rendezvous Primitives** | Condvar, Notify, Event/Latch, Barrier, Phaser, WaitGroup, Once/Lazy | `LoomSynchronizer.arrive_witness_barrier`, `loom_syn_fsm`, `$state_syn_held`, `@LoomSynchronizerAttr`, `loom_syn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 3 | **Permits, Quotas & Admission Primitives** | Semaphore, Counting Permits, Multi-Resource Lock/Banker Acquisition | `LoomSynchronizer.acquire_ordered_multi`, `SynchronizerExtension.on_holder_crash_poison`, `LoomSynchronizerConfig`, `DeadlockDefense`, `loom_syn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 4 | **Lock-Free & Non-Blocking Primitives** | Atomics, CAS/LL-SC, RCU, Epoch/Hazard-Pointer Reclamation, Atomic Swap | `LoomSynchronizer.acquire_ordered_multi`, `SynchronizerExtension.on_acquire_fenced`, `SynchronizerExtension.on_holder_crash_poison`, `LoomSynchronizerConfig`, `SyncPrimitiveKind`, `loom_syn_fsm` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 5 | **Sync & Async Duality** | OS-Blocking Futex/Mutex vs. Async Waker-Queue Mutex/Semaphore, Cancellation Safety | `LoomSynchronizer.acquire_ordered_multi`, `loom_syn_pl::verify_lock_order_rank`, `@LoomSynchronizerAttr`, `loom_syn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 6 | **Deadlock, Livelock & Priority Inversion Defenses** | Lock Ordering/Hierarchy, Try-Lock/Timeout, Priority Inheritance/Ceiling | `LoomSynchronizer.acquire_ordered_multi`, `SynchronizerExtension.on_holder_crash_poison`, `@LoomSynchronizerAttr`, `loom_syn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 7 | **Distributed Coordination & Consensus** | Leases/TTLs, Fencing Tokens, Distributed Locks, Leader Election, Quorums/Raft | `LoomSynchronizer.mint_fencing_generation`, `LoomSynchronizer.switch_coordination_mode`, `loom_syn_fsm`, `$state_syn_held`, `LoomSynchronizerConfig`, `DeadlockDefense` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 8 | **Memory Ordering & Visibility Guarantees** | Acquire/Release/SeqCst/Relaxed, Memory Fences, Cache-Coherency Alignment | `LoomSynchronizer.acquire_ordered_multi`, `SynchronizerExtension.on_acquire_fenced`, `LoomSynchronizerTicket`, `loom_syn_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 9 | **Poisoning, Fault & Holder-Crash Semantics** | Lock Poisoning on Panic, Lease Expiry on Crash, Recovery Hooks | `LoomSynchronizer.acquire_ordered_multi`, `SynchronizerExtension.on_holder_crash_poison`, `SynchronizerExtension.try_claim_skip_locked`, `loom_syn_fsm`, `$state_syn_poisoned`, `LoomSynchronizerTicket` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 10 | **Contention & Fairness Policy** | FIFO/Ticket Fairness vs. Barging/Throughput, Adaptive Spinning, Backoff | `LoomSynchronizer.mint_fencing_generation`, `LoomSynchronizerConfig`, `DeadlockDefense`, `LoomSynchronizerTicket`, `loom_syn_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 11 | **Observability & Contention Diagnostics** | Lock Wait Time, Hold Duration, Contention Counts, Deadlock Graph | `LoomSynchronizer.acquire_ordered_multi`, `SynchronizerExtension.on_holder_crash_poison`, `LoomSynchronizerTelemetry`, `loom_syn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 12 | **Log-Less Witness Arbitration & Joint-Consensus Membership** | Passive Arbiter Nodes Storing Only Term/Vote/Lease Metadata to Break Ties in Even-Sized Clusters Without Replication Overhead; Two-Phase Joint-Consensus Voter Reconfiguration | `LoomSynchronizer.arrive_witness_barrier`, `SynchronizerExtension.try_claim_skip_locked`, `loom_syn_fsm`, `$state_syn_held`, `LoomSynchronizerConfig`, `DeadlockDefense` | `ASYNC` (`$tier0_cache`) |
| 13 | **Adaptive Three-Mode Coordination** | Seamless Mode Switching Between Standalone Isolated Execution, Centralized Leader-Coordinated Consensus Cells, and Decentralized Gossip+Quorum Peer Cells | `LoomSynchronizer.arrive_witness_barrier`, `LoomSynchronizer.switch_coordination_mode`, `loom_syn_ppl::track_hold_wait_histograms`, `SyncPrimitiveKind`, `loom_syn_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 14 | **Skip-Locked Work Leasing & Generation-Number Write Fencing** | Database-Level Row Claims with Monotonic Fencing Generations Passed Through Every Downstream Write | `LoomSynchronizer.mint_fencing_generation`, `SynchronizerExtension.on_acquire_fenced`, `SynchronizerExtension.try_claim_skip_locked`, `loom_syn_fsm`, `$state_syn_poisoned`, `loom_syn_pl::spin_adaptive_or_park_waker` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |

### 2.3.2 Vetra Standard Library Utilities (`$std::loom::sync`)

```vetra
$mod <- "$std::loom::sync";

$enum: SyncPrimitiveKind : u16 {
    ROUTINEASYNCMUTEX = 0,
    RWLOCKUPGRADABLE = 1,
    MCSQUEUELOCK = 2,
    DISTRIBUTEDFENCEDLEASE = 3
};

$enum: DeadlockDefense : u16 {
    HIERARCHYORDER = 0,
    TRYLOCKTIMEOUT = 1,
    PRIORITYINHERITANCE = 2,
    WAITFORGRAPHAUDIT = 3
};

// Typed configuration blueprint for LoomSynchronizer (pinned in $tier0_cache)
$struct: LoomSynchronizerConfig {
    SyncPrimitiveKind mode;
    DeadlockDefense policy;
    SyncPrimitiveKind kind; // Lock / rendezvous mechanism
    DeadlockDefense defense; // Deadlock & inversion shield
    u64 fencing_generation; // Monotonic write-fencing epoch passed downstream
    bool poison_on_holder_panic; // Mark lock poisoned on holder unwind
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomSynchronizer
$struct: LoomSynchronizerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier0_cache / $tier0_cache atomic slice)
$struct: LoomSynchronizerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_syn_unlocked {
    u64 last_gen;
    u32 waiters;
};
$struct: $state_syn_held {
    u64 holder_id;
    u64 active_gen;
};
$struct: $state_syn_contended_boost {
    u64 waiter_prio;
    bool pi_active;
};
$struct: $state_syn_poisoned {
    u64 panicked_gen;
    str cause;
};
$struct: $state_syn_fenced_expired {
    u64 stale_gen;
};

$sig: loom_syn_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomSynchronizer
$trait: SynchronizerExtension {
    // Hook invoked with newly minted epoch
    $fn: on_acquire_fenced(u64 gen_token) -> Result[void, LoomError];
    // Recover or escalate poisoned lock
    $fn: on_holder_crash_poison(u64 failed_epoch) -> Result[bool, LoomError];
    // DB/store skip-locked row lease
    $async $fn: try_claim_skip_locked(str row_pool, u64 lease_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Option[u64], LoomError]];
};

// Primary stdlib orchestrable component implementing 14 capability pillars
$class: "LoomSynchronizer" {
    $field: LoomSynchronizerConfig config;
    $field: LoomSynchronizerTelemetry metrics;
    $field: $state_syn_unlocked fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[SynchronizerExtension]] extension;

    // Construct & pre-warm arenas ($tier0_cache); COMPUTE validation prior to network I/O
    $fn: new(LoomSynchronizerConfig cfg, Option[Box[SynchronizerExtension]] ext) -> Result[LoomSynchronizer, LoomError] {
        $cslf.config = loom_syn_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Deadlock-free hierarchical multi-acquire
    $async $fn: acquire_ordered_multi($list[u64] lock_ids, u64 deadline_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [COMPUTE] Return strictly monotonic token
    $fn: mint_fencing_generation(u64 lock_id) -> Result[u64, LoomError];
    // [ASYNC] Coordinate log-less witness quorum barrier
    $async $fn: arrive_witness_barrier(u64 barrier_id, bool is_witness, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u32, LoomError]];
    // [ASYNC] Shift Isolated <-> Leader <-> Swarm
    $async $fn: switch_coordination_mode(u8 target_mode, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomSynchronizerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomSynchronizerConfig
$fn: loom_syn_validate_spec(LoomSynchronizerConfig cfg) -> Result[LoomSynchronizerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_syn_route_hint(LoomSynchronizerConfig cfg, LoomSynchronizerTicket ticket) -> str {
    $ret $fmt("loom.syn.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomSynchronizerAttr"(
    DeadlockDefense policy = DeadlockDefense::HIERARCHYORDER,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_SYN_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_syn_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_syn_unlocked, $struct:$state_syn_held, $struct:$state_syn_contended_boost, $struct:$state_syn_poisoned, $struct:$state_syn_fenced_expired ];
    $init: $struct:$state_syn_unlocked;
    $transitions: [
        $transition: (from: $state_syn_unlocked, to: $state_syn_held, on: lock_acquired);
        $transition: (from: $state_syn_held, to: $state_syn_unlocked, on: release_called);
        $transition: (from: $state_syn_contended_boost, to: $state_syn_unlocked, on: holder_finished);
        $transition: (from: $state_syn_poisoned, to: $state_syn_unlocked, on: admin_cleared);
        $transition: (from: $state_syn_fenced_expired, to: $state_syn_held, on: re_acquired);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_syn_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_syn_latch;
    $stage: verify_lock_order_rank;
    $stage: spin_adaptive_or_park_waker;
    $stage: advance_fencing_generation;
    $stage: release_with_pi_restore;
    $route <- verify_lock_order_rank |> spin_adaptive_or_park_waker |> advance_fencing_generation |> release_with_pi_restore;
    $on_sig(loom_syn_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_syn_ppl";
    $schedule <- "adaptive";
    $fanout <- [ track_hold_wait_histograms, adapt_spin_threshold, build_live_wait_for_graph ];
    $join <- WaitAllQuorum;
    $route <- track_hold_wait_histograms ||> adapt_spin_threshold ||> build_live_wait_for_graph;
);
```

## 2.4 Batcher / Coalescer / Singleflight Engine (`$std::loom::batcher`)

> **Requirement Source**: `a batcher / coalescer / singleflight engine needs:` (Catalog Entry **#27**, **13 requirement pillars**, Archetype Error: `E10729` / `ERR_LOOM_BTC_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) singleflight hit; O(B) vectored flush

### 2.4.1 Requirement Pillar Traceability & Utility Coverage (13 / 13)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Grouping & Partitioning Keys** | Global Batch, Per-Key/Per-Target Batch, Deduplication Key for Singleflight | `LoomBatcherCoalescer.singleflight_do`, `BatcherCoalescerExtension.on_flush_batch`, `BatcherCoalescerExtension.on_singleflight_load`, `loom_btc_pl::compute_singleflight_or_batch_key`, `loom_btc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 2 | **Flush Triggers & Sizing Bounds** | Max Item Count, Max Byte Size, Max Wait/Linger Latency, Explicit Flush | `LoomBatcherCoalescer.hedge_on_straggler`, `LoomBatcherCoalescer.adjust_dynamic_linger`, `BatcherCoalescerExtension.on_flush_batch`, `LoomBatcherCoalescerConfig`, `FlushTriggerPolicy`, `loom_btc_fsm` | `ASYNC` (`$tier2_dram`) |
| 3 | **Request Deduplication** | Singleflight: Coalesce Identical In-Flight Requests, Share Result/Clone to All Waiters | `LoomBatcherCoalescer.singleflight_do`, `BatcherCoalescerExtension.on_singleflight_load`, `LoomBatcherCoalescerConfig`, `FlushTriggerPolicy`, `loom_btc_fsm`, `loom_btc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Partial-Failure & Error Demultiplexing** | Map Per-Item Results/Errors Back to Individual Callers, Isolated Caller Cancellation | `LoomBatcherCoalescer.enqueue_partitioned`, `@LoomBatcherCoalescerAttr`, `loom_btc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Backpressure & Queue Limits** | Max Pending Batches, Max Concurrent Flushes, Reject/Block on Saturation | `LoomBatcherCoalescer.singleflight_do`, `LoomBatcherCoalescerConfig`, `ErrorDemuxPolicy`, `loom_btc_pl::compute_singleflight_or_batch_key`, `loom_btc_ppl::tune_linger_ms_for_slo`, `loom_btc_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 6 | **Ordering & Fairness Guarantees** | Preserve Per-Key Order, Avoid Starving Small Batches Behind Large Ones | `LoomBatcherCoalescer.enqueue_partitioned`, `loom_btc_pl::pack_contiguous_iovec_slice`, `loom_btc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 7 | **Adaptive Sizing** | Dynamically Tune Batch Size/Linger Based on Downstream Latency and Throughput | `LoomBatcherCoalescer.hedge_on_straggler`, `LoomBatcherCoalescer.adjust_dynamic_linger`, `BatcherCoalescerExtension.on_flush_batch`, `loom_btc_pl::execute_shielded_upstream_flush`, `loom_btc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Memory & Zero-Copy Packing** | Pre-Allocated Batch Buffers, Contiguous Slice/IoVec Packing | `LoomBatcherCoalescer.adjust_dynamic_linger`, `BatcherCoalescerExtension.on_flush_batch`, `loom_btc_pl::demux_isolated_caller_results`, `loom_btc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 9 | **Scatter-Gather & Fan-Out/Fan-In** | Split Request Across N Targets, Quorum/All/First-Valid Aggregation, Straggler Timeout | `LoomBatcherCoalescer.hedge_on_straggler`, `loom_btc_ppl::adjust_dynamic_token_packing`, `@LoomBatcherCoalescerAttr`, `loom_btc_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 10 | **Observability** | Average/P99 Batch Size, Flush Reason Distribution, Coalesce Hit Rate, Added Linger Latency | `LoomBatcherCoalescer.hedge_on_straggler`, `LoomBatcherCoalescer.adjust_dynamic_linger`, `BatcherCoalescerExtension.on_flush_batch`, `LoomBatcherCoalescerTelemetry`, `loom_btc_pl::pack_contiguous_iovec_slice`, `loom_btc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Tiered Origin-Shield Request Collapse & Continuous Inference Batching** | Coalescing Concurrent Cache Misses Locally and at Upstream Shield Tiers to Prevent Thundering-Herd Origin Overload, Plus Iteration-Level Dynamic Token Batching | `LoomBatcherCoalescer.singleflight_do`, `LoomBatcherCoalescer.adjust_dynamic_linger`, `BatcherCoalescerExtension.on_singleflight_load`, `LoomBatcherCoalescerConfig`, `ErrorDemuxPolicy`, `loom_btc_pl::execute_shielded_upstream_flush` | `ASYNC` (`$tier2_dram`) |
| 12 | **Closed-Window Cursor Reconciliation & Deduplicated Usage Rollups** | Guaranteeing Zero Double-Counting Across Retry Windows Using Monotonic Sequence Watermarks | `LoomBatcherCoalescer.hedge_on_straggler`, `BatcherCoalescerExtension.reconcile_window_cursor`, `LoomBatcherCoalescerConfig`, `ErrorDemuxPolicy`, `@LoomBatcherCoalescerAttr`, `loom_btc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 13 | **Peer-Fill Request Collapsing & Timeout Straggler Hedging** | Coordinating In-Flight Cache Fill Locks Across Peer Nodes While Bounding Tail Latency via Hedged Reads | `LoomBatcherCoalescer.singleflight_do`, `LoomBatcherCoalescer.hedge_on_straggler`, `LoomBatcherCoalescer.adjust_dynamic_linger`, `@LoomBatcherCoalescerAttr`, `loom_btc_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |

### 2.4.2 Vetra Standard Library Utilities (`$std::loom::batcher`)

```vetra
$mod <- "$std::loom::batcher";

$enum: FlushTriggerPolicy : u16 {
    MAXITEMS = 0,
    MAXBYTES = 1,
    LINGERDEADLINEUS = 2,
    EXPLICITBARRIER = 3
};

$enum: ErrorDemuxPolicy : u16 {
    PERCALLERMAPPED = 0,
    ALLFAILFAST = 1,
    PARTIALSUCCESSOK = 2,
    RETRYABLEISOLATED = 3
};

// Typed configuration blueprint for LoomBatcherCoalescer (pinned in $tier2_dram)
$struct: LoomBatcherCoalescerConfig {
    FlushTriggerPolicy mode;
    ErrorDemuxPolicy policy;
    FlushTriggerPolicy trigger; // Primary batch release trigger
    u32 max_batch_items; // Upper count bound per flush
    u64 linger_window_us; // Max tail coalesce wait budget
    bool origin_shield_collapse; // Deduplicate misses across shield tier
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomBatcherCoalescer
$struct: LoomBatcherCoalescerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomBatcherCoalescerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_btc_accumulating {
    u32 item_count;
    u64 byte_size;
};
$struct: $state_btc_flushing {
    u32 inflight_batches;
    bool shield_locked;
};
$struct: $state_btc_saturated {
    u64 queued_callers;
    bool rejecting;
};
$struct: $state_btc_reconciling_cursor {
    u64 cursor_watermark;
};
$struct: $state_btc_closed {
    u32 flushed_total;
};

$sig: loom_btc_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomBatcherCoalescer
$trait: BatcherCoalescerExtension {
    // Execute vectorized downstream flush
    $async $fn: on_flush_batch($list[Bytes] items, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[$list[Bytes], LoomError]];
    // Upstream loader shared by waiters
    $async $fn: on_singleflight_load(Bytes key, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // Verify monotonic dedup cursor
    $fn: reconcile_window_cursor(u64 prev_seq, u64 next_seq) -> Result[u64, LoomError];
};

// Primary stdlib orchestrable component implementing 13 capability pillars
$class: "LoomBatcherCoalescer" {
    $field: LoomBatcherCoalescerConfig config;
    $field: LoomBatcherCoalescerTelemetry metrics;
    $field: $state_btc_accumulating fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[BatcherCoalescerExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomBatcherCoalescerConfig cfg, Option[Box[BatcherCoalescerExtension]] ext) -> Result[LoomBatcherCoalescer, LoomError] {
        $cslf.config = loom_btc_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Collapse identical in-flight requests
    $async $fn: singleflight_do(Bytes key, bool bypass, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [ASYNC] Buffer & demux isolated caller future
    $async $fn: enqueue_partitioned(u64 key, Bytes item, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [ASYNC] Fan-out hedged retry for tail latency
    $async $fn: hedge_on_straggler(u64 shard_id, u64 hedge_us, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [COMPUTE] Tune linger & size from downstream latency
    $fn: adjust_dynamic_linger(u64 downstream_p99_us) -> u64;

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomBatcherCoalescerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomBatcherCoalescerConfig
$fn: loom_btc_validate_spec(LoomBatcherCoalescerConfig cfg) -> Result[LoomBatcherCoalescerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_btc_route_hint(LoomBatcherCoalescerConfig cfg, LoomBatcherCoalescerTicket ticket) -> str {
    $ret $fmt("loom.btc.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomBatcherCoalescerAttr"(
    ErrorDemuxPolicy policy = ErrorDemuxPolicy::PERCALLERMAPPED,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_BTC_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_btc_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_btc_accumulating, $struct:$state_btc_flushing, $struct:$state_btc_saturated, $struct:$state_btc_reconciling_cursor, $struct:$state_btc_closed ];
    $init: $struct:$state_btc_accumulating;
    $transitions: [
        $transition: (from: $state_btc_accumulating, to: $state_btc_flushing, on: trigger_fired);
        $transition: (from: $state_btc_flushing, to: $state_btc_accumulating, on: demux_delivered);
        $transition: (from: $state_btc_saturated, to: $state_btc_accumulating, on: flushes_drained);
        $transition: (from: $state_btc_reconciling_cursor, to: $state_btc_accumulating, on: cursor_committed);
        $transition: (from: $state_btc_closed, to: $state_btc_accumulating, on: reopened);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_btc_pl";
    $threading <- "SIME";
    $rob <- 64;
    $latch: loom_btc_latch;
    $stage: compute_singleflight_or_batch_key;
    $stage: pack_contiguous_iovec_slice;
    $stage: execute_shielded_upstream_flush;
    $stage: demux_isolated_caller_results;
    $route <- compute_singleflight_or_batch_key |> pack_contiguous_iovec_slice |> execute_shielded_upstream_flush |> demux_isolated_caller_results;
    $on_sig(loom_btc_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_btc_ppl";
    $schedule <- "adaptive";
    $fanout <- [ sample_batch_fill_ratio, tune_linger_ms_for_slo, adjust_dynamic_token_packing ];
    $join <- WaitAllQuorum;
    $route <- sample_batch_fill_ratio ||> tune_linger_ms_for_slo ||> adjust_dynamic_token_packing;
);
```

## 2.5 Stream / Window / Cep Engine (`$std::loom::stream`)

> **Requirement Source**: `a stream / window / cep engine needs:` (Catalog Entry **#28**, **13 requirement pillars**, Archetype Error: `E10730` / `ERR_LOOM_STM_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: no (keyed) | **Arena Tier**: `$tier2_dram` | **Complexity**: O(log W) window trigger; O(1) CEP NFA transition

### 2.5.1 Requirement Pillar Traceability & Utility Coverage (13 / 13)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Time Semantics** | Event-Time, Ingestion-Time, Processing-Time, Watermark Generation & Propagation | `LoomStreamCepEngine.advance_watermark`, `loom_stm_pl::assign_salted_keyed_partition`, `loom_stm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 2 | **Windowing Primitives** | Tumbling, Sliding/Hopping, Session/Gap, Global, Count-Based Windows | `LoomStreamCepEngine.eval_slo_burn_windows`, `LoomStreamCepEngineConfig`, `WindowShapeKind`, `loom_stm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 3 | **Late & Out-of-Order Data Policy** | Allowed Lateness, Retractions/Updates, Side-Output for Too-Late Events | `LoomStreamCepEngine.align_checkpoint_barrier`, `StreamCepEngineExtension.on_window_emit`, `LoomStreamCepEngineConfig`, `WindowShapeKind`, `loom_stm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Stateful Stream Operators** | Keyed Reduce/Aggregate, Stream-Stream Joins, Stream-Table Joins, Deduplication | `LoomStreamCepEngine.correlate_security_signals`, `loom_stm_fsm`, `$state_stm_backpressured`, `loom_stm_pl::align_exactly_once_barrier`, `loom_stm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Complex Event Processing** | CEP) (Temporal Pattern Matching: Followed-By, Within-Time, Absence/Timeout Triggers | `LoomStreamCepEngine.advance_watermark`, `StreamCepEngineExtension.on_cep_match`, `@LoomStreamCepEngineAttr`, `loom_stm_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 6 | **Trigger & Emission Policies** | On-Watermark, Early Speculative Firing, On-Count, Purge vs. Accumulate | `LoomStreamCepEngine.advance_watermark`, `LoomStreamCepEngineConfig`, `StreamTimeDomain`, `loom_stm_fsm`, `loom_stm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 7 | **Checkpointing & Exactly-Once Alignment** | Aligned/Unaligned Barrier Snapshots, Replayable Source Offsets | `LoomStreamCepEngine.align_checkpoint_barrier`, `LoomStreamCepEngineConfig`, `StreamTimeDomain`, `loom_stm_fsm`, `loom_stm_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 8 | **Backpressure & Skew Mitigation** | Per-Key Spill-to-Disk, Local Pre-Aggregation/Combiners, Salted Keys | `LoomStreamCepEngine.correlate_security_signals`, `loom_stm_pl::align_exactly_once_barrier`, `loom_stm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 9 | **Dynamic Watermark & Idle-Source Handling** | Mark Idle Partitions So Global Watermark Advances | `LoomStreamCepEngine.advance_watermark`, `LoomStreamCepEngineConfig`, `StreamTimeDomain`, `loom_stm_fsm`, `loom_stm_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Stream Telemetry** | Watermark Lag, Late-Event Rate, State Size, Operator Backpressure Ratio | `LoomStreamCepEngine.advance_watermark`, `LoomStreamCepEngine.align_checkpoint_barrier`, `StreamCepEngineExtension.on_window_emit`, `loom_stm_fsm`, `$state_stm_rewinding`, `LoomStreamCepEngineTelemetry` | `ASYNC` (`$tier2_dram`) |
| 11 | **Multi-Window SLO Error-Budget Burn & Exact Decimal Aggregators** | Concurrent Short/Long Burn-Rate Windows Triggering Page/Ticket Alerts, Paired with Provenance-Bearing Arbitrary-Precision Decimal Metering Rollups | `LoomStreamCepEngine.eval_slo_burn_windows`, `StreamCepEngineExtension.on_window_emit`, `LoomStreamCepEngineConfig`, `WindowShapeKind`, `LoomStreamCepEngineTelemetry`, `loom_stm_ppl::recalibrate_watermark_idleness` | `ASYNC` (`$tier2_dram`) |
| 12 | **CDC Hop-Lag Attribution & Consumer Backfill/Rewind Pipelines** | Tracking End-to-End Pipeline Freshness Across Commit -> Broker -> Consumer -> Index Apply Hops with Safe Replay | `LoomStreamCepEngine.correlate_security_signals`, `StreamCepEngineExtension.on_cdc_hop_lag`, `loom_stm_pl::align_exactly_once_barrier`, `loom_stm_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 13 | **Multi-Signal Security Correlation Rules & Entity Graphs** | Streaming Join Evaluation Across Auth, Network, Decoy, and Process Signals to Emit Correlated Incident Alerts | `LoomStreamCepEngine.correlate_security_signals`, `StreamCepEngineExtension.on_window_emit`, `LoomStreamCepEngineTelemetry`, `loom_stm_pl::assign_salted_keyed_partition`, `@LoomStreamCepEngineAttr`, `LoomStreamCepEngineTicket` | `ASYNC` (`$tier2_dram`) |

### 2.5.2 Vetra Standard Library Utilities (`$std::loom::stream`)

```vetra
$mod <- "$std::loom::stream";

$enum: StreamTimeDomain : u16 {
    EVENTTIMEWATERMARK = 0,
    INGESTIONTIME = 1,
    PROCESSINGTIME = 2,
    ALIGNEDBARRIERSNAPSHOT = 3
};

$enum: WindowShapeKind : u16 {
    TUMBLING = 0,
    SLIDINGHOPPING = 1,
    SESSIONGAP = 2,
    MULTIWINDOWSLOBURN = 3
};

// Typed configuration blueprint for LoomStreamCepEngine (pinned in $tier2_dram)
$struct: LoomStreamCepEngineConfig {
    StreamTimeDomain mode;
    WindowShapeKind policy;
    StreamTimeDomain time_domain; // Timestamp & watermark progression clock
    WindowShapeKind window_kind; // Aggregation windowing topology
    u64 allowed_lateness_ms; // Bounds before side-output late routing
    bool decimal_exact_rating; // Zero float drift for financial rollups
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomStreamCepEngine
$struct: LoomStreamCepEngineTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomStreamCepEngineTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_stm_ingesting {
    i64 watermark_ms;
    u64 late_events;
};
$struct: $state_stm_emitting {
    u64 window_id;
    bool retraction_sent;
};
$struct: $state_stm_checkpointing {
    u64 barrier_epoch;
    bool aligned;
};
$struct: $state_stm_backpressured {
    bool spilled_to_disk;
    u32 salted_keys;
};
$struct: $state_stm_rewinding {
    i64 target_offset;
};

$sig: loom_stm_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomStreamCepEngine
$trait: StreamCepEngineExtension {
    // Emit rollup or late retraction
    $fn: on_window_emit(u64 win_start, &Bytes acc, bool is_retraction) -> Result[Bytes, LoomError];
    // Handle temporal FollowedBy/Within pattern
    $fn: on_cep_match($list[Bytes] matched_seq) -> Result[Bytes, LoomError];
    // Escalate CDC freshness SLA warning
    $fn: on_cdc_hop_lag(str hop_name, u64 lag_ms) -> void;
};

// Primary stdlib orchestrable component implementing 13 capability pillars
$class: "LoomStreamCepEngine" {
    $field: LoomStreamCepEngineConfig config;
    $field: LoomStreamCepEngineTelemetry metrics;
    $field: $state_stm_ingesting fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[StreamCepEngineExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomStreamCepEngineConfig cfg, Option[Box[StreamCepEngineExtension]] ext) -> Result[LoomStreamCepEngine, LoomError] {
        $cslf.config = loom_stm_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Mark idle sources & advance min watermark
    $fn: advance_watermark(u32 source_id, i64 event_ts_ms) -> Result[i64, LoomError];
    // [COMPUTE] Detect dual-window error budget burn
    $fn: eval_slo_burn_windows(f64 short_err, f64 long_err) -> Result[bool, LoomError];
    // [ASYNC] Snapshot operator state for exactly-once
    $async $fn: align_checkpoint_barrier(u64 epoch_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [COMPUTE] CEP join across auth/net/sensor streams
    $fn: correlate_security_signals(&StreamEvent evt) -> Result[Option[Bytes], LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomStreamCepEngineTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomStreamCepEngineConfig
$fn: loom_stm_validate_spec(LoomStreamCepEngineConfig cfg) -> Result[LoomStreamCepEngineConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_stm_route_hint(LoomStreamCepEngineConfig cfg, LoomStreamCepEngineTicket ticket) -> str {
    $ret $fmt("loom.stm.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomStreamCepEngineAttr"(
    WindowShapeKind policy = WindowShapeKind::TUMBLING,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_STM_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_stm_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_stm_ingesting, $struct:$state_stm_emitting, $struct:$state_stm_checkpointing, $struct:$state_stm_backpressured, $struct:$state_stm_rewinding ];
    $init: $struct:$state_stm_ingesting;
    $transitions: [
        $transition: (from: $state_stm_ingesting, to: $state_stm_emitting, on: trigger_ready);
        $transition: (from: $state_stm_emitting, to: $state_stm_ingesting, on: emissions_done);
        $transition: (from: $state_stm_checkpointing, to: $state_stm_ingesting, on: snapshot_persisted);
        $transition: (from: $state_stm_backpressured, to: $state_stm_ingesting, on: lag_cleared);
        $transition: (from: $state_stm_rewinding, to: $state_stm_ingesting, on: replay_caught_up);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_stm_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_stm_latch;
    $stage: assign_salted_keyed_partition;
    $stage: evaluate_cep_and_burn_windows;
    $stage: handle_late_retractions_or_spill;
    $stage: align_exactly_once_barrier;
    $route <- assign_salted_keyed_partition |> evaluate_cep_and_burn_windows |> handle_late_retractions_or_spill |> align_exactly_once_barrier;
    $on_sig(loom_stm_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_stm_ppl";
    $schedule <- "adaptive";
    $fanout <- [ detect_hot_key_skew, recalibrate_watermark_idleness, optimize_local_combiners ];
    $join <- WaitAllQuorum;
    $route <- detect_hot_key_skew ||> recalibrate_watermark_idleness ||> optimize_local_combiners;
);
```

## 2.6 Context / Scope / Cancellation Tree (`$std::loom::context`)

> **Requirement Source**: `a context / scope / cancellation tree needs:` (Catalog Entry **#31**, **14 requirement pillars**, Archetype Error: `E10731` / `ERR_LOOM_CTX_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier0_cache` | **Complexity**: O(1) COW value lookup; O(C) cancel propagation

### 2.6.1 Requirement Pillar Traceability & Utility Coverage (14 / 14)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Hierarchical Tree Structure** | Parent-to-Child Propagation, Scoped Lifetimes, Structured Concurrency Join-on-Exit | `LoomContextScopeTree.derive_child_scope`, `LoomContextScopeTree.trigger_cancel_cascade`, `ContextScopeTreeExtension.eval_narrow_only`, `loom_ctx_ppl::track_cancel_latency_us`, `loom_ctx_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 2 | **Cancellation & Signal Semantics** | Cooperative Cancel Token, Linked/Derived Tokens, Idempotent Trigger, Cancel Reason | `LoomContextScopeTree.trigger_cancel_cascade`, `ContextScopeTreeExtension.on_cancel_hook`, `@LoomContextScopeTreeAttr`, `LoomContextScopeTreeTicket`, `loom_ctx_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 3 | **Deadline & Timeout Inheritance** | Earliest-Wins Child Clamping, Monotonic Remaining-Time Query, Grace-Period Extension | `LoomContextScopeTree.derive_child_scope`, `LoomContextScopeTree.trigger_cancel_cascade`, `ContextScopeTreeExtension.eval_narrow_only`, `ContextScopeTreeExtension.on_rpc_boundary_encode`, `@LoomContextScopeTreeAttr`, `loom_ctx_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 4 | **Context-Bound Value Propagation** | Immutable Copy-on-Write/Layered Key-Value Map, Typed Keys, Task-Local Inheritance | `LoomContextScopeTree.check_scope_share_grant`, `LoomContextScopeTreeConfig`, `ReachScopeTier`, `loom_ctx_fsm`, `loom_ctx_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 5 | **Resource & Capability Scoping** | Scoped Allocator, Scoped Clock/RNG, Scoped Trace Span, Scoped Capability Attenuation | `LoomContextScopeTree.derive_child_scope`, `ContextScopeTreeExtension.on_rpc_boundary_encode`, `LoomContextScopeTreeTelemetry`, `loom_ctx_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 6 | **Async & Sync Hook Registration** | On-Cancel Callbacks, Waker Notification on Cancel, Drop-Guard Cleanup Ordering | `LoomContextScopeTree.enter_shielded_cleanup`, `LoomContextScopeTree.trigger_cancel_cascade`, `ContextScopeTreeExtension.on_cancel_hook`, `@LoomContextScopeTreeAttr`, `loom_ctx_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 7 | **Shielding & Detachment Controls** | Non-Cancellable Critical Cleanup Regions, Explicit Detached Background Scope | `LoomContextScopeTree.derive_child_scope`, `LoomContextScopeTree.enter_shielded_cleanup`, `LoomContextScopeTree.check_scope_share_grant`, `ContextScopeTreeExtension.on_cancel_hook`, `ContextScopeTreeExtension.on_rpc_boundary_encode`, `@LoomContextScopeTreeAttr` | `ASYNC` (`$tier0_cache`) |
| 8 | **Cross-Boundary Serialization** | Propagating Deadlines, Trace IDs, Baggage, and Cancel Signals Over RPC/IPC | `LoomContextScopeTree.trigger_cancel_cascade`, `ContextScopeTreeExtension.on_cancel_hook`, `ContextScopeTreeExtension.on_rpc_boundary_encode`, `LoomContextScopeTreeTelemetry`, `@LoomContextScopeTreeAttr`, `loom_ctx_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 9 | **Leak & Orphan Prevention** | Compile-Time or Runtime Enforcement That No Child Outlives Its Lexical Scope | `LoomContextScopeTree.derive_child_scope`, `LoomContextScopeTree.trigger_cancel_cascade`, `LoomContextScopeTree.check_scope_share_grant`, `ContextScopeTreeExtension.eval_narrow_only`, `ContextScopeTreeExtension.on_rpc_boundary_encode`, `LoomContextScopeTreeConfig` | `ASYNC` (`$tier0_cache`) |
| 10 | **Observability** | Active Scope Tree Dump, Cancel-Propagation Latency, Orphan/Detached Task Counts | `LoomContextScopeTree.derive_child_scope`, `LoomContextScopeTree.trigger_cancel_cascade`, `LoomContextScopeTree.check_scope_share_grant`, `ContextScopeTreeExtension.on_cancel_hook`, `ContextScopeTreeExtension.on_rpc_boundary_encode`, `LoomContextScopeTreeTelemetry` | `ASYNC` (`$tier0_cache`) |
| 11 | **Seven-Tier Reach & Isolation Scope Model** | First-Class Scope Labels Distinguishing Global, Global-Isolated, Domain, Domain-Isolated, Cell, Cell-Isolated, and Neutral Enclaves with Static and Runtime Reach-Envelope Enforcement | `LoomContextScopeTree.derive_child_scope`, `LoomContextScopeTree.check_scope_share_grant`, `ContextScopeTreeExtension.on_rpc_boundary_encode`, `LoomContextScopeTreeConfig`, `CancelPropagationMode`, `ReachScopeTier` | `ASYNC` (`$tier0_cache`) |
| 12 | **Non-Cross-Scope Collective & Credential Containment** | Hard Prohibition on Spanning Tightly-Coupled Collectives or Ephemeral Scope Tokens Across Isolation Boundaries Without Explicit Policy Links | `LoomContextScopeTree.derive_child_scope`, `LoomContextScopeTree.check_scope_share_grant`, `ContextScopeTreeExtension.on_rpc_boundary_encode`, `LoomContextScopeTreeConfig`, `CancelPropagationMode`, `LoomContextScopeTreeTicket` | `ASYNC` (`$tier0_cache`) |
| 13 | **Hierarchy-Tiered Quota/Policy Narrowing Invariant** | Ensuring Child Scopes May Only Narrow Parent Bounds and Never Elevate Permissions or Widen Quotas | `LoomContextScopeTree.derive_child_scope`, `LoomContextScopeTree.trigger_cancel_cascade`, `ContextScopeTreeExtension.eval_narrow_only`, `LoomContextScopeTreeConfig`, `CancelPropagationMode`, `loom_ctx_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 14 | **Scope-Local Ownership & Explicit Cross-Scope Share Grants** | Binding Resources to Home Scopes While Modeling Cross-Scope Access Explicitly via Audited Share Objects | `LoomContextScopeTree.derive_child_scope`, `LoomContextScopeTree.check_scope_share_grant`, `ContextScopeTreeExtension.on_rpc_boundary_encode`, `LoomContextScopeTreeTelemetry`, `ReachScopeTier`, `loom_ctx_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |

### 2.6.2 Vetra Standard Library Utilities (`$std::loom::context`)

```vetra
$mod <- "$std::loom::context";

$enum: ReachScopeTier : u16 {
    GLOBAL = 0,
    GLOBALISOLATED = 1,
    DOMAIN = 2,
    DOMAINISOLATED = 3,
    CELL = 4,
    CELLISOLATED = 5,
    NEUTRAL = 6
};

$enum: CancelPropagationMode : u16 {
    COOPERATIVETOKEN = 0,
    LINKEDDERIVED = 1,
    SHIELDEDCLEANUP = 2,
    DETACHEDEXPLICIT = 3
};

// Typed configuration blueprint for LoomContextScopeTree (pinned in $tier0_cache)
$struct: LoomContextScopeTreeConfig {
    ReachScopeTier mode;
    CancelPropagationMode policy;
    ReachScopeTier scope_tier; // 7-tier reach & isolation label
    CancelPropagationMode cancel_mode; // Destruction & propagation behavior
    u64 clamped_deadline_ms; // Earliest-wins deadline across ancestor path
    bool forbid_cross_scope_gang; // Hard ban spanning collectives across isolation
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomContextScopeTree
$struct: LoomContextScopeTreeTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier0_cache / $tier0_cache atomic slice)
$struct: LoomContextScopeTreeTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_ctx_active {
    ReachScopeTier scope_tier;
    u32 children;
};
$struct: $state_ctx_cancelling {
    str reason;
    u32 notified_wakers;
};
$struct: $state_ctx_shielded {
    u64 cleanup_deadline_ms;
};
$struct: $state_ctx_detached {
    u64 origin_trace_id;
};
$struct: $state_ctx_closed {
    u32 orphan_violations;
};

$sig: loom_ctx_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomContextScopeTree
$trait: ContextScopeTreeExtension {
    // Run registered synchronous/waker cleanup
    $fn: on_cancel_hook(str cancel_reason) -> void;
    // Verify child never widens parent
    $fn: eval_narrow_only(ReachScopeTier parent, ReachScopeTier child) -> bool;
    // Serialize trace/deadline/scope metadata
    $fn: on_rpc_boundary_encode() -> Result[Bytes, LoomError];
};

// Primary stdlib orchestrable component implementing 14 capability pillars
$class: "LoomContextScopeTree" {
    $field: LoomContextScopeTreeConfig config;
    $field: LoomContextScopeTreeTelemetry metrics;
    $field: $state_ctx_active fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ContextScopeTreeExtension]] extension;

    // Construct & pre-warm arenas ($tier0_cache); COMPUTE validation prior to network I/O
    $fn: new(LoomContextScopeTreeConfig cfg, Option[Box[ContextScopeTreeExtension]] ext) -> Result[LoomContextScopeTree, LoomError] {
        $cslf.config = loom_ctx_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Validate containment & clamp earliest deadline
    $fn: derive_child_scope(ReachScopeTier req_tier, u64 req_deadline_ms) -> Result[ContextScopeTree, LoomError];
    // [COMPUTE] Non-cancellable bounded critical teardown
    $fn: enter_shielded_cleanup() -> Result[ShieldGuard, LoomError];
    // [ASYNC] Cancel subtree & notify all child wakers
    $async $fn: trigger_cancel_cascade(str reason, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u32, LoomError]];
    // [COMPUTE] Allow explicit share or deny lateral transit
    $fn: check_scope_share_grant(ReachScopeTier target) -> Result[bool, LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomContextScopeTreeTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomContextScopeTreeConfig
$fn: loom_ctx_validate_spec(LoomContextScopeTreeConfig cfg) -> Result[LoomContextScopeTreeConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_ctx_route_hint(LoomContextScopeTreeConfig cfg, LoomContextScopeTreeTicket ticket) -> str {
    $ret $fmt("loom.ctx.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomContextScopeTreeAttr"(
    CancelPropagationMode policy = CancelPropagationMode::COOPERATIVETOKEN,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_CTX_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_ctx_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_ctx_active, $struct:$state_ctx_cancelling, $struct:$state_ctx_shielded, $struct:$state_ctx_detached, $struct:$state_ctx_closed ];
    $init: $struct:$state_ctx_active;
    $transitions: [
        $transition: (from: $state_ctx_active, to: $state_ctx_cancelling, on: cancel_triggered);
        $transition: (from: $state_ctx_cancelling, to: $state_ctx_shielded, on: cleanup_shielded);
        $transition: (from: $state_ctx_shielded, to: $state_ctx_closed, on: children_joined);
        $transition: (from: $state_ctx_detached, to: $state_ctx_cancelling, on: manual_cancel);
        $transition: (from: $state_ctx_closed, to: $state_ctx_active, on: reused);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_ctx_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_ctx_latch;
    $stage: validate_scope_containment;
    $stage: clamp_earliest_deadline;
    $stage: propagate_cow_capabilities;
    $stage: join_children_on_lexical_exit;
    $route <- validate_scope_containment |> clamp_earliest_deadline |> propagate_cow_capabilities |> join_children_on_lexical_exit;
    $on_sig(loom_ctx_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_ctx_ppl";
    $schedule <- "adaptive";
    $fanout <- [ track_cancel_latency_us, audit_detached_leak_counts, profile_cow_map_depth ];
    $join <- WaitAllQuorum;
    $route <- track_cancel_latency_us ||> audit_detached_leak_counts ||> profile_cow_map_depth;
);
```

## 2.7 Collective / Data-parallel / Simd Engine (`$std::loom::collective`)

> **Requirement Source**: `a collective / data-parallel / simd engine needs:` (Catalog Entry **#32**, **14 requirement pillars**, Archetype Error: `E10732` / `ERR_LOOM_COL_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier1_hbm` | **Complexity**: O(N/W + log P) AllReduce; O(R) gang quorum

### 2.7.1 Requirement Pillar Traceability & Utility Coverage (14 / 14)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Data-Parallel Primitives** | Parallel Iterators, Fork-Join Divide-and-Conquer, Parallel Map/Filter/Reduce/Scan/Sort | `LoomCollectiveSimdEngine.all_reduce_reproducible`, `CollectiveSimdEngineExtension.monoid_reduce`, `loom_col_ppl::measure_allreduce_bus_bw`, `loom_col_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 2 | **Collective Communication Ops** | Broadcast, Scatter, Gather, AllGather, Reduce, AllReduce, ReduceScatter, AllToAll | `LoomCollectiveSimdEngine.all_reduce_reproducible`, `CollectiveSimdEngineExtension.monoid_reduce`, `loom_col_ppl::detect_rank_straggler_skew`, `loom_col_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 3 | **SIMD & Vectorization Abstractions** | Portable Fixed/Scalable Vector Lanes, Masked Ops, Swizzle/Shuffle, Runtime ISA Dispatch | `LoomCollectiveSimdEngine.dispatch_simd_soa_kernel`, `loom_col_pl::execute_hierarchical_nvlink_rdma`, `loom_col_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 4 | **Topology-Aware Collective Algorithms** | Ring, Tree, Rabenseifner, Bruck, Hierarchical Intra-Node NVLink + Inter-Node RDMA | `LoomCollectiveSimdEngine.all_reduce_reproducible`, `LoomCollectiveSimdEngine.elastic_rank_handoff`, `LoomCollectiveSimdEngineTelemetry`, `CollectiveTopologyAlg`, `loom_col_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 5 | **Partitioning & Chunking Policies** | Static Equal Splits, Dynamic Work-Stealing Chunks, Guided/Adaptive Grain Sizing | `LoomCollectiveSimdEngine.all_reduce_reproducible`, `LoomCollectiveSimdEngineConfig`, `CollectiveTopologyAlg`, `loom_col_fsm`, `loom_col_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 6 | **Reduction & Associativity Contracts** | Commutative/Associative Monoids, Deterministic Floating-Point Reproducible Reduce | `LoomCollectiveSimdEngine.all_reduce_reproducible`, `CollectiveSimdEngineExtension.monoid_reduce`, `LoomCollectiveSimdEngineConfig`, `CollectiveTopologyAlg`, `loom_col_fsm`, `loom_col_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 7 | **Synchronization & Progress** | Collective Barriers, Split/Sub-Communicators, Non-Blocking Async Collectives | `LoomCollectiveSimdEngine.all_reduce_reproducible`, `LoomCollectiveSimdEngineConfig`, `CollectiveTopologyAlg`, `loom_col_fsm`, `loom_col_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 8 | **Memory Layout & Alignment** | SoA vs. AoS Views, Strided/Tiled NdArray Slices, Cache-Blocking, NUMA First-Touch | `LoomCollectiveSimdEngine.elastic_rank_handoff`, `LoomCollectiveSimdEngineConfig`, `CollectiveTopologyAlg`, `loom_col_fsm`, `loom_col_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 9 | **Accelerator & Heterogeneous Offload** | Unified Host-CPU + GPU/NPU Collective Groups, Zero-Copy Tensor Views | `LoomCollectiveSimdEngine.all_reduce_reproducible`, `LoomCollectiveSimdEngineConfig`, `CollectiveTopologyAlg`, `loom_col_fsm`, `loom_col_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 10 | **Fault Tolerance in Collectives** | Straggler Detection, Elastic Shrink/Grow of Communicator Groups, Collective Timeouts | `LoomCollectiveSimdEngine.all_reduce_reproducible`, `LoomCollectiveSimdEngine.elastic_rank_handoff`, `CollectiveSimdEngineExtension.on_straggler_replace`, `@LoomCollectiveSimdEngineAttr`, `loom_col_validate_spec` | `ASYNC` (`$tier1_hbm`) |
| 11 | **Telemetry** | Parallel Speedup/Efficiency, Barrier Skew/Wait Time, AllReduce Bus Bandwidth, SIMD Lane Utilization | `LoomCollectiveSimdEngine.criu_barrier_quiesce`, `LoomCollectiveSimdEngine.dispatch_simd_soa_kernel`, `CollectiveSimdEngineExtension.on_rank_quiesce`, `LoomCollectiveSimdEngineTelemetry`, `loom_col_ppl::detect_rank_straggler_skew`, `loom_col_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 12 | **Fenced Gang Admission & Planned Multi-Node Rank Handoff** | All-or-Nothing Gather-Cluster Scheduling, Coordinated Application/Process/Device Checkpointing Across Ranks, and Planned or Failure-Driven Rank Replacement | `LoomCollectiveSimdEngine.all_reduce_reproducible`, `LoomCollectiveSimdEngine.criu_barrier_quiesce`, `LoomCollectiveSimdEngine.elastic_rank_handoff`, `CollectiveSimdEngineExtension.on_rank_quiesce`, `CollectiveSimdEngineExtension.on_straggler_replace`, `loom_col_ppl::switch_ring_tree_rabenseifner` | `ASYNC` (`$tier1_hbm`) |
| 13 | **CRIU Live Checkpoint/Restore & GPU State Quiescence Integration** | Coordinating Memory/Process/Device Checkpoints Across Participating Ranks Inside a Collectives Barrier | `LoomCollectiveSimdEngine.criu_barrier_quiesce`, `CollectiveSimdEngineExtension.on_rank_quiesce`, `loom_col_fsm`, `$state_col_checkpointing`, `loom_col_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier1_hbm`) |
| 14 | **Deterministic BlobRef Digest Control vs. High-Speed Data Plane** | Separating Lightweight Signed Consensus Messages from Heavy RDMA/NVLink Tensor/Weight Transfers | `LoomCollectiveSimdEngine.all_reduce_reproducible`, `LoomCollectiveSimdEngine.criu_barrier_quiesce`, `LoomCollectiveSimdEngineConfig`, `FloatingAssociativityMode`, `loom_col_ppl::detect_rank_straggler_skew`, `@LoomCollectiveSimdEngineAttr` | `ASYNC` (`$tier1_hbm`) |

### 2.7.2 Vetra Standard Library Utilities (`$std::loom::collective`)

```vetra
$mod <- "$std::loom::collective";

$enum: CollectiveTopologyAlg : u16 {
    RING = 0,
    TREEBRUCK = 1,
    RABENSEIFNER = 2,
    HIERARCHICALNVLINKRDMA = 3
};

$enum: FloatingAssociativityMode : u16 {
    FASTNONASSOCIATIVE = 0,
    REPRODUCIBLEBITEXACT = 1,
    COMPENSATEDKAHAN = 2
};

// Typed configuration blueprint for LoomCollectiveSimdEngine (pinned in $tier1_hbm)
$struct: LoomCollectiveSimdEngineConfig {
    CollectiveTopologyAlg mode;
    FloatingAssociativityMode policy;
    CollectiveTopologyAlg algorithm; // Selected intra/inter-node collective tree
    FloatingAssociativityMode fp_mode; // Determinism contract for reductions
    u32 simd_lane_width; // Fixed or scalable portable SIMD lane width
    u64 gather_cluster_id; // Scope-locked gang communicator ID
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomCollectiveSimdEngine
$struct: LoomCollectiveSimdEngineTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier1_hbm / $tier0_cache atomic slice)
$struct: LoomCollectiveSimdEngineTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_col_forming {
    u32 joined_ranks;
    u32 expected_ranks;
};
$struct: $state_col_active_ring {
    u64 comm_epoch;
    u64 bus_bw_mbps;
};
$struct: $state_col_checkpointing {
    u64 criu_epoch;
    u32 acks;
};
$struct: $state_col_degraded_straggler {
    u32 slow_rank;
    bool replacing;
};
$struct: $state_col_torn_down {
    bool mem_unpinned;
};

$sig: loom_col_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomCollectiveSimdEngine
$trait: CollectiveSimdEngineExtension {
    // Snapshot rank VRAM/state at CRIU barrier
    $async $fn: on_rank_quiesce(u32 rank, u64 epoch, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // User associative reduction operator
    $fn: monoid_reduce(Bytes left, Bytes right) -> Bytes;
    // Elastic shrink/swap communicator rank
    $async $fn: on_straggler_replace(u32 bad_rank, u32 standby_rank, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
};

// Primary stdlib orchestrable component implementing 14 capability pillars
$class: "LoomCollectiveSimdEngine" {
    $field: LoomCollectiveSimdEngineConfig config;
    $field: LoomCollectiveSimdEngineTelemetry metrics;
    $field: $state_col_forming fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[CollectiveSimdEngineExtension]] extension;

    // Construct & pre-warm arenas ($tier1_hbm); COMPUTE validation prior to network I/O
    $fn: new(LoomCollectiveSimdEngineConfig cfg, Option[Box[CollectiveSimdEngineExtension]] ext) -> Result[LoomCollectiveSimdEngine, LoomError] {
        $cslf.config = loom_col_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Deterministic cross-node collective reduce
    $async $fn: all_reduce_reproducible(Bytes tensor_ref, Bytes comm_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [ASYNC] Freeze all ranks & emit BlobRef manifest
    $async $fn: criu_barrier_quiesce(u64 checkpoint_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[CheckpointManifest, LoomError]];
    // [COMPUTE] Runtime ISA-dispatched masked vector loop
    $fn: dispatch_simd_soa_kernel(Bytes slice_soa) -> Result[Bytes, LoomError];
    // [ASYNC] Preserve healthy ring while swapping rank
    $async $fn: elastic_rank_handoff(u32 dead_rank, u32 hot_rank, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomCollectiveSimdEngineTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomCollectiveSimdEngineConfig
$fn: loom_col_validate_spec(LoomCollectiveSimdEngineConfig cfg) -> Result[LoomCollectiveSimdEngineConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_col_route_hint(LoomCollectiveSimdEngineConfig cfg, LoomCollectiveSimdEngineTicket ticket) -> str {
    $ret $fmt("loom.col.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomCollectiveSimdEngineAttr"(
    FloatingAssociativityMode policy = FloatingAssociativityMode::FASTNONASSOCIATIVE,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_COL_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_col_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_col_forming, $struct:$state_col_active_ring, $struct:$state_col_checkpointing, $struct:$state_col_degraded_straggler, $struct:$state_col_torn_down ];
    $init: $struct:$state_col_forming;
    $transitions: [
        $transition: (from: $state_col_forming, to: $state_col_active_ring, on: barrier_reached);
        $transition: (from: $state_col_active_ring, to: $state_col_checkpointing, on: quiesce_called);
        $transition: (from: $state_col_checkpointing, to: $state_col_active_ring, on: manifest_sealed);
        $transition: (from: $state_col_degraded_straggler, to: $state_col_active_ring, on: ring_healed);
        $transition: (from: $state_col_torn_down, to: $state_col_forming, on: re_formed);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_col_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_col_latch;
    $stage: verify_scope_locked_gather;
    $stage: arrange_soa_numa_first_touch;
    $stage: execute_hierarchical_nvlink_rdma;
    $stage: verify_reproducible_reduction;
    $route <- verify_scope_locked_gather |> arrange_soa_numa_first_touch |> execute_hierarchical_nvlink_rdma |> verify_reproducible_reduction;
    $on_sig(loom_col_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_col_ppl";
    $schedule <- "gpipe";
    $fanout <- [ measure_allreduce_bus_bw, detect_rank_straggler_skew, switch_ring_tree_rabenseifner ];
    $join <- WaitAllQuorum;
    $route <- measure_allreduce_bus_bw ||> detect_rank_straggler_skew ||> switch_ring_tree_rabenseifner;
);
```

## 2.8 Reactive / Signal / Blackboard / Tuple-space Engine (`$std::loom::reactive`)

> **Requirement Source**: `a reactive / signal / blackboard / tuple-space engine needs:` (Catalog Entry **#39**, **13 requirement pillars**, Archetype Error: `E10733` / `ERR_LOOM_RCTV_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(E) glitch-free topo propagation; O(1) watch rev

### 2.8.1 Requirement Pillar Traceability & Utility Coverage (13 / 13)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Reactive Dataflow Graph** | Signals/Cells, Derived/Computed Values, Glitch-Free Topological Propagation, Lazy Memoization | `LoomReactiveBlackboard.export_snapshot_and_watch`, `ReactiveBlackboardExtension.on_computed_derive`, `ReactiveBlackboardExtension.on_statement_trigger`, `ReactiveBlackboardExtension.on_runbook_reactive_fire`, `LoomReactiveBlackboardTelemetry`, `@LoomReactiveBlackboardAttr` | `ASYNC` (`$tier2_dram`) |
| 2 | **Shared-State & Blackboard Primitives** | Watchable Observables, Linda Tuple-Space Out/In/Rd Pattern Matching, Shared KV Board | `LoomReactiveBlackboard.linda_tuple_op`, `loom_rctv_fsm`, `$state_rctv_propagating`, `LoomReactiveBlackboardTelemetry`, `loom_rctv_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 3 | **Subscription & Notification Mechanics** | Fine-Grained Dependency Tracking, Batch/Coalesced Updates, Sync & Async Subscribers | `LoomReactiveBlackboard.resync_after_compaction_gap`, `loom_rctv_pl::emit_revision_delta_frames`, `loom_rctv_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Backpressure & Conflation Policies** | Latest-Value Watch/Conflate, Bounded Delta Queue, Drop-Intermediate on Slow Observers | `LoomReactiveBlackboard.export_snapshot_and_watch`, `LoomReactiveBlackboardTelemetry`, `loom_rctv_pl::prune_weak_dropped_observers`, `loom_rctv_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 5 | **Cycle & Feedback Handling** | Static/Runtime Cycle Detection, Explicit Delay/Previous-Value Nodes for Controlled Feedback | `LoomReactiveBlackboard.detect_static_feedback_cycle`, `LoomReactiveBlackboardConfig`, `BackpressureConflation`, `loom_rctv_fsm`, `loom_rctv_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **Concurrency & Thread Safety** | Lock-Free Versioned Snapshots, Multi-Reader Consistency, Cross-Thread Signal Bridging | `LoomReactiveBlackboard.detect_static_feedback_cycle`, `ReactiveBlackboardExtension.on_computed_derive`, `loom_rctv_ppl::tune_conflation_batch_size`, `@LoomReactiveBlackboardAttr`, `loom_rctv_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 7 | **Lifecycle & Auto-Disposal** | Weak Subscriptions, Automatic Unlink When Observer Drops, Preventing Memory Leaks | `LoomReactiveBlackboard.resync_after_compaction_gap`, `loom_rctv_fsm`, `$state_rctv_propagating`, `LoomReactiveBlackboardTelemetry`, `loom_rctv_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Persistence & Hydration** | Snapshot/Restore Reactive Graph State, Time-Travel Undo/Redo History | `LoomReactiveBlackboard.export_snapshot_and_watch`, `LoomReactiveBlackboard.resync_after_compaction_gap`, `ReactiveBlackboardExtension.on_statement_trigger`, `ReactiveBlackboardExtension.on_runbook_reactive_fire`, `loom_rctv_fsm`, `$state_rctv_gap_detected` | `ASYNC` (`$tier2_dram`) |
| 9 | **Observability** | Recompute Counts, Propagation Latency, Active Graph Edges, Stale/Dirty Node Metrics | `LoomReactiveBlackboard.export_snapshot_and_watch`, `LoomReactiveBlackboardTelemetry`, `loom_rctv_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Revision-Watermarked Snapshot-Plus-Watch Streams & Gap Recovery** | Atomic Initial Snapshot Export Paired with Monotonically Revisioned Delta Watch Streams and Automatic Full Re-Snapshot Recovery on History Compaction | `LoomReactiveBlackboard.export_snapshot_and_watch`, `LoomReactiveBlackboard.resync_after_compaction_gap`, `loom_rctv_fsm`, `$state_rctv_disposed`, `loom_rctv_pl::evaluate_glitch_free_memo`, `loom_rctv_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 11 | **Statement-Trigger Notification Channels & Full Re-Render Sync** | Using Database NOTIFY/Watch Triggers to Wake Reconcilers That Idempotently Re-Compute Derived Views | `LoomReactiveBlackboard.export_snapshot_and_watch`, `LoomReactiveBlackboard.resync_after_compaction_gap`, `ReactiveBlackboardExtension.on_computed_derive`, `ReactiveBlackboardExtension.on_statement_trigger`, `loom_rctv_fsm`, `$state_rctv_clean` | `ASYNC` (`$tier2_dram`) |
| 12 | **Multi-Plane Desired-State vs. Actual-State Blackboard Separation** | Separating Request-Path Desired Mutations from Reconciler-Only Actual State Reports to Eliminate Race Loops | `LoomReactiveBlackboard.linda_tuple_op`, `LoomReactiveBlackboard.detect_static_feedback_cycle`, `loom_rctv_fsm`, `$state_rctv_propagating`, `loom_rctv_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 13 | **Event-Triggered Runbook Execution & Incident Correlation Feeds** | Dispatching Automated Playbooks Reactively on Correlated Security/Health State Changes | `LoomReactiveBlackboard.export_snapshot_and_watch`, `ReactiveBlackboardExtension.on_runbook_reactive_fire`, `loom_rctv_fsm`, `$state_rctv_gap_detected`, `LoomReactiveBlackboardTelemetry`, `loom_rctv_pl::toposort_dirty_signal_cone` | `ASYNC` (`$tier2_dram`) |

### 2.8.2 Vetra Standard Library Utilities (`$std::loom::reactive`)

```vetra
$mod <- "$std::loom::reactive";

$enum: BackpressureConflation : u16 {
    LATESTVALUEWATCH = 0,
    BOUNDEDDELTASTREAM = 1,
    DROPINTERMEDIATESLOW = 2,
    REVISIONCOMPACTED = 3
};

$enum: BlackboardOpKind : u16 {
    OUTTUPLE = 0,
    INTAKETUPLE = 1,
    RDPEEKTUPLE = 2,
    STATEMENTNOTIFYSYNC = 3
};

// Typed configuration blueprint for LoomReactiveBlackboard (pinned in $tier2_dram)
$struct: LoomReactiveBlackboardConfig {
    BackpressureConflation mode;
    BlackboardOpKind policy;
    BackpressureConflation conflation; // Slow-subscriber conflation behavior
    u64 current_revision; // Monotonically increasing state version
    u64 compacted_floor_rev; // Oldest revision retained before resync needed
    bool strict_desired_actual_split; // Isolate caller writes vs. reconciler status
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomReactiveBlackboard
$struct: LoomReactiveBlackboardTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomReactiveBlackboardTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_rctv_clean {
    u64 current_rev;
    u32 active_subs;
};
$struct: $state_rctv_propagating {
    u32 dirty_nodes;
    u64 tx_rev;
};
$struct: $state_rctv_gap_detected {
    u64 consumer_rev;
    u64 floor_rev;
};
$struct: $state_rctv_replaying_history {
    u64 target_undo_rev;
};
$struct: $state_rctv_disposed {
    u32 leaked_weak_refs;
};

$sig: loom_rctv_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomReactiveBlackboard
$trait: ReactiveBlackboardExtension {
    // Glitch-free lazy derived cell evaluator
    $fn: on_computed_derive(&ReactiveSnapshot snap) -> Result[Bytes, LoomError];
    // Wake reactive reconcilers on commit
    $async $fn: on_statement_trigger(u64 new_rev, &Bytes delta, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Execute correlated health/security playbook
    $async $fn: on_runbook_reactive_fire(Bytes tuple_pattern, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
};

// Primary stdlib orchestrable component implementing 13 capability pillars
$class: "LoomReactiveBlackboard" {
    $field: LoomReactiveBlackboardConfig config;
    $field: LoomReactiveBlackboardTelemetry metrics;
    $field: $state_rctv_clean fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ReactiveBlackboardExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomReactiveBlackboardConfig cfg, Option[Box[ReactiveBlackboardExtension]] ext) -> Result[LoomReactiveBlackboard, LoomError] {
        $cslf.config = loom_rctv_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Atomic snapshot + revisioned delta feed
    $fn: export_snapshot_and_watch(u64 from_rev) -> Result[SnapshotWatchStream, LoomError];
    // [COMPUTE] Pattern-matched out/in/rd blackboard op
    $fn: linda_tuple_op(BlackboardOpKind op, Bytes pattern) -> Result[Option[Bytes], LoomError];
    // [ASYNC] Auto-fall back to full snapshot hydration
    $async $fn: resync_after_compaction_gap(u64 slow_consumer_rev, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [COMPUTE] Reject un-delayed algebraic signal loops
    $fn: detect_static_feedback_cycle(u64 node_id) -> Result[bool, LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomReactiveBlackboardTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomReactiveBlackboardConfig
$fn: loom_rctv_validate_spec(LoomReactiveBlackboardConfig cfg) -> Result[LoomReactiveBlackboardConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_rctv_route_hint(LoomReactiveBlackboardConfig cfg, LoomReactiveBlackboardTicket ticket) -> str {
    $ret $fmt("loom.rctv.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomReactiveBlackboardAttr"(
    BlackboardOpKind policy = BlackboardOpKind::OUTTUPLE,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_RCTV_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_rctv_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_rctv_clean, $struct:$state_rctv_propagating, $struct:$state_rctv_gap_detected, $struct:$state_rctv_replaying_history, $struct:$state_rctv_disposed ];
    $init: $struct:$state_rctv_clean;
    $transitions: [
        $transition: (from: $state_rctv_clean, to: $state_rctv_propagating, on: signal_mutated);
        $transition: (from: $state_rctv_propagating, to: $state_rctv_clean, on: topo_flush_done);
        $transition: (from: $state_rctv_gap_detected, to: $state_rctv_clean, on: resnapshot_sent);
        $transition: (from: $state_rctv_replaying_history, to: $state_rctv_clean, on: hydrated);
        $transition: (from: $state_rctv_disposed, to: $state_rctv_clean, on: reinitialized);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_rctv_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_rctv_latch;
    $stage: toposort_dirty_signal_cone;
    $stage: evaluate_glitch_free_memo;
    $stage: emit_revision_delta_frames;
    $stage: prune_weak_dropped_observers;
    $route <- toposort_dirty_signal_cone |> evaluate_glitch_free_memo |> emit_revision_delta_frames |> prune_weak_dropped_observers;
    $on_sig(loom_rctv_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_rctv_ppl";
    $schedule <- "adaptive";
    $fanout <- [ track_recompute_fanout, monitor_watch_stream_lag, tune_conflation_batch_size ];
    $join <- WaitAllQuorum;
    $route <- track_recompute_fanout ||> monitor_watch_stream_lag ||> tune_conflation_batch_size;
);
```


## Container adapters

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `channel_item` | `loom_channels_container_channel_item_encode` / `_decode` | channel (text), sequence (uint), delivery_token (bytes), payload (bytes) |
| `channel_ack` | `loom_channels_container_channel_ack_encode` / `_decode` | channel (text), sequence (uint), outcome (uint) |
