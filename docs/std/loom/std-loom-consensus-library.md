# `$std::loom` part 7: Consensus, Clocks, Time-Sync, Bootstrap Seeds, Witnesses & Sharding

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-reference-tables-library.md) | [15](./std-loom-reference-tables-library.md) | [16](./std-loom-reference-tables-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 7. Consensus, Clocks, Time-Sync, Bootstrap Seeds, Witnesses & Sharding

Monotonic/HLC/SLA clocks, Raft/Paxos/CRDT consensus engines, Jump/HRW sharding managers, NTS/PTP/GNSS clock-fencing oracles, TUF bootstrap seeds, and log-less consensus witnesses.

## 7.1 Clock / Timer / Ticker (`$std::loom::clock`)

> **Requirement Source**: `a clock / timer / ticker needs:` (Catalog Entry **#15**, **13 requirement pillars**, Archetype Error: `E10774` / `ERR_LOOM_CLK_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier0_cache` | **Complexity**: O(1) timing wheel insert/cancel; O(1) HLC tick

### 7.1.1 Requirement Pillar Traceability & Utility Coverage (13 / 13)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Time Domains & Sources** | Monotonic/Steady, Wall/UTC, Process/Thread CPU Time, Hardware TSC/Cycle Counter, Logical/HLC | `LoomClockTimerTicker.tick_hlc_causal`, `LoomClockTimerTicker.warp_virtual_clock`, `LoomClockTimerTickerTelemetry`, `loom_clk_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 2 | **Timer Primitives** | One-Shot Sleep, Periodic Ticker/Interval, Deadline, Stopwatch/Elapsed, Debounce/Throttle | `LoomClockTimerTicker.now_uncertainty_interval`, `LoomClockTimerTicker.schedule_wheel_timer`, `ClockTimerTickerExtension.compute_business_sla_elapsed`, `LoomClockTimerTickerConfig`, `MissedTickPolicy`, `@LoomClockTimerTickerAttr` | `ASYNC` (`$tier0_cache`) |
| 3 | **Scheduling & Precision Mechanics** | Hierarchical Timing Wheel, Min-Heap, Coalescing/Slack for Power, High-Res vs. Coarse | `LoomClockTimerTicker.schedule_wheel_timer`, `LoomClockTimerTickerTelemetry`, `loom_clk_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 4 | **Missed-Tick & Drift Policy** | Burst, Delay, Skip — for Periodic Tickers under Load | `LoomClockTimerTicker.tick_hlc_causal`, `LoomClockTimerTickerConfig`, `MissedTickPolicy`, `loom_clk_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 5 | **Sync & Async Integration** | Blocking Sleep, Async Timer Future, Cancellable Timer Handles, Timeout Combinators | `LoomClockTimerTicker.schedule_wheel_timer`, `@LoomClockTimerTickerAttr`, `LoomClockTimerTickerTicket`, `loom_clk_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 6 | **Virtual, Deterministic & Mockable Time** | Injectable Clock Trait, Pause/Advance/Warp Time for Simulation & Testing | `LoomClockTimerTicker.tick_hlc_causal`, `LoomClockTimerTicker.warp_virtual_clock`, `LoomClockTimerTickerConfig`, `ClockTimeDomain`, `loom_clk_fsm`, `loom_clk_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 7 | **Distributed Time & Ordering** | Hybrid Logical Clocks, Lamport/Vector Clocks, Clock-Skew Bounds/TrueTime Intervals | `LoomClockTimerTicker.tick_hlc_causal`, `LoomClockTimerTicker.warp_virtual_clock`, `LoomClockTimerTickerTelemetry`, `loom_clk_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 8 | **Safety & Monotonicity Guarantees** | Immune to NTP/Wall-Clock Jumps for Timeouts, Overflow-Safe Arithmetic | `LoomClockTimerTicker.tick_hlc_causal`, `LoomClockTimerTicker.warp_virtual_clock`, `ClockTimerTickerExtension.check_fence_safety_gate`, `@LoomClockTimerTickerAttr`, `loom_clk_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 9 | **Resource & Scalability Bounds** | O(1) Insert/Cancel/Fire, Intrusive Timer Nodes, Max Active Timers | `LoomClockTimerTicker.schedule_wheel_timer`, `@LoomClockTimerTickerAttr`, `loom_clk_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 10 | **Observability & Drift Metrics** | Timer Fire Jitter/Lag, Active Timer Count, Missed-Tick Counts | `LoomClockTimerTicker.schedule_wheel_timer`, `LoomClockTimerTicker.tick_hlc_causal`, `LoomClockTimerTickerTelemetry`, `loom_clk_validate_spec` | `COMPUTE` (`$tier0_cache` / `$tier0_cache`) |
| 11 | **Uncertainty-Bound Clock Fencing & Refuse-To-Serve Gates** | Continuous Root-Dispersion and Estimated-Offset Computation; Hard Hardware/Software Gate Halting Signatures, Leases, ID Generation, and Consensus Votes Whenever Uncertainty Exceeds Threshold | `LoomClockTimerTicker.now_uncertainty_interval`, `LoomClockTimerTicker.tick_hlc_causal`, `LoomClockTimerTicker.warp_virtual_clock`, `ClockTimerTickerExtension.check_fence_safety_gate`, `loom_clk_fsm`, `$state_clk_locked_trusted` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 12 | **Multi-Source Reference Hierarchy, GNSS Spoof Detection & Leap Smearing** | Authenticated NTS/NTP + IEEE-1588 PTP + GNSS/PPS Blending, Falseticker/RF-Jamming Outlier Rejection, Bounded Oscillator Holdover Modeling, Cluster-Wide Synchronized Leap Smearing, and Signed Time Receipts | `LoomClockTimerTicker.warp_virtual_clock`, `ClockTimerTickerExtension.apply_leap_smear_curve`, `@LoomClockTimerTickerAttr`, `LoomClockTimerTickerTicket`, `ClockTimeDomain`, `loom_clk_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 13 | **Business-Hours Holiday Calendar Clocks & Pauseable SLA Stopwatches** | Elapsed Active-Time Clocks Supporting Business Shifts, Holidays, and Hold/Pause State Accounting | `LoomClockTimerTicker.warp_virtual_clock`, `ClockTimerTickerExtension.compute_business_sla_elapsed`, `loom_clk_fsm`, `$state_clk_leap_smearing`, `LoomClockTimerTickerTelemetry`, `loom_clk_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |

### 7.1.2 Vetra Standard Library Utilities (`$std::loom::clock`)

```vetra
$mod <- "$std::loom::clock";

$enum: ClockTimeDomain : u16 {
    MONOTONICSTEADY = 0,
    UTCWALL = 1,
    HARDWARETSC = 2,
    HYBRIDLOGICALHLC = 3,
    BUSINESSHOURSSLA = 4
};

$enum: MissedTickPolicy : u16 {
    BURSTCATCHUP = 0,
    DELAYFROMNOW = 1,
    SKIPMISSEDSLOTS = 2,
    HOLDOVERPAUSESLA = 3
};

// Typed configuration blueprint for LoomClockTimerTicker (pinned in $tier0_cache)
$struct: LoomClockTimerTickerConfig {
    ClockTimeDomain mode;
    MissedTickPolicy policy;
    ClockTimeDomain domain; // Clock monotonicity & calendar model
    MissedTickPolicy missed_policy; // Ticker behavior under CPU starvation
    i64 fencing_max_offset_ms; // Hard gate refusal threshold (e.g. 250ms)
    bool enable_mock_virtual_warp; // Allow deterministic virtual clock injection
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomClockTimerTicker
$struct: LoomClockTimerTickerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier0_cache / $tier0_cache atomic slice)
$struct: LoomClockTimerTickerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_clk_locked_trusted {
    u64 uncertainty_ns;
    u64 stratum;
};
$struct: $state_clk_fenced_refusing {
    u64 drift_ms;
    bool gate_closed;
};
$struct: $state_clk_leap_smearing {
    f64 smear_offset_s;
    bool cosine;
};
$struct: $state_clk_sla_paused {
    str pause_reason;
    u64 banked_ms;
};
$struct: $state_clk_virtual_warped {
    u64 sim_epoch_ms;
};

$sig: loom_clk_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomClockTimerTicker
$trait: ClockTimerTickerExtension {
    // Halt signing/IDs if uncertainty > threshold
    $fn: check_fence_safety_gate() -> Result[bool, LoomError];
    // Calculate net elapsed business seconds
    $fn: compute_business_sla_elapsed(i64 start_utc, i64 end_utc, &Calendar hols) -> u64;
    // Cosine/linear leap-second smear adjustment
    $async $fn: apply_leap_smear_curve(i64 leap_utc, f64 slew_s, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[f64, LoomError]];
};

// Primary stdlib orchestrable component implementing 13 capability pillars
$class: "LoomClockTimerTicker" {
    $field: LoomClockTimerTickerConfig config;
    $field: LoomClockTimerTickerTelemetry metrics;
    $field: $state_clk_locked_trusted fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ClockTimerTickerExtension]] extension;

    // Construct & pre-warm arenas ($tier0_cache); COMPUTE validation prior to network I/O
    $fn: new(LoomClockTimerTickerConfig cfg, Option[Box[ClockTimerTickerExtension]] ext) -> Result[LoomClockTimerTicker, LoomError] {
        $cslf.config = loom_clk_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Return [earliest_ns, latest_ns] error bound
    $fn: now_uncertainty_interval() -> Result[ClockInterval, LoomError];
    // [COMPUTE] O(1) intrusive hierarchical timing wheel
    $fn: schedule_wheel_timer(u64 delay_us, bool periodic) -> Result[TimerHandle, LoomError];
    // [COMPUTE] Advance Hybrid Logical Clock monotonically
    $fn: tick_hlc_causal(u64 observed_remote_hlc) -> u64;
    // [COMPUTE] Deterministic test/simulation time jump
    $fn: warp_virtual_clock(u64 delta_ms) -> Result[u64, LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomClockTimerTickerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomClockTimerTickerConfig
$fn: loom_clk_validate_spec(LoomClockTimerTickerConfig cfg) -> Result[LoomClockTimerTickerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_clk_route_hint(LoomClockTimerTickerConfig cfg, LoomClockTimerTickerTicket ticket) -> str {
    $ret $fmt("loom.clk.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomClockTimerTickerAttr"(
    MissedTickPolicy policy = MissedTickPolicy::BURSTCATCHUP,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_CLK_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_clk_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_clk_locked_trusted, $struct:$state_clk_fenced_refusing, $struct:$state_clk_leap_smearing, $struct:$state_clk_sla_paused, $struct:$state_clk_virtual_warped ];
    $init: $struct:$state_clk_locked_trusted;
    $transitions: [
        $transition: (from: $state_clk_locked_trusted, to: $state_clk_fenced_refusing, on: uncertainty_exceeded);
        $transition: (from: $state_clk_fenced_refusing, to: $state_clk_locked_trusted, on: sync_locked);
        $transition: (from: $state_clk_leap_smearing, to: $state_clk_locked_trusted, on: smear_completed);
        $transition: (from: $state_clk_sla_paused, to: $state_clk_locked_trusted, on: sla_resumed);
        $transition: (from: $state_clk_virtual_warped, to: $state_clk_locked_trusted, on: real_mode);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_clk_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_clk_latch;
    $stage: read_monotonic_or_ptp_tsc;
    $stage: compute_root_dispersion_interval;
    $stage: enforce_refuse_to_serve_gate;
    $stage: fire_o1_coalesced_timing_wheel;
    $route <- read_monotonic_or_ptp_tsc |> compute_root_dispersion_interval |> enforce_refuse_to_serve_gate |> fire_o1_coalesced_timing_wheel;
    $on_sig(loom_clk_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_clk_ppl";
    $schedule <- "adaptive";
    $fanout <- [ track_timer_fire_jitter, measure_oscillator_holdover_drift, audit_hlc_causality_jumps ];
    $join <- WaitAllQuorum;
    $route <- track_timer_fire_jitter ||> measure_oscillator_holdover_drift ||> audit_hlc_causality_jumps;
);
```

## 7.2 Consensus / Replication / Membership Engine (`$std::loom::consensus`)

> **Requirement Source**: `a consensus / replication / membership engine needs:` (Catalog Entry **#22**, **15 requirement pillars**, Archetype Error: `E10775` / `ERR_LOOM_CON_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier5_storage` | **Complexity**: O(1) leader lease read; O(N) TUF map/joint change

### 7.2.1 Requirement Pillar Traceability & Utility Coverage (15 / 15)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Membership & Failure Detection** | SWIM/Gossip Protocol, Phi-Accrual Detector, Join/Leave/Suspect/Dead State Machine | `LoomConsensusMembership.propose_fenced_command`, `ConsensusMembershipExtension.merge_crdt_delta`, `loom_con_fsm`, `$state_con_follower`, `ReplicationAlgorithm`, `loom_con_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 2 | **Leader Election & Lease Management** | Raft/Paxos Terms & Ballots, Pre-Vote, Step-Down on Quorum Loss, Lease Reads | `LoomConsensusMembership.propose_fenced_command`, `LoomConsensusMembership.execute_joint_consensus_reconfig`, `LoomConsensusMembership.linearizable_read_index`, `LoomConsensusMembership.handle_autonomous_quorum_fallback`, `loom_con_ppl::tune_slow_follower_flow_ctrl`, `LoomConsensusMembershipTicket` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 3 | **Log & State-Machine Replication** | AppendEntries, Commit Index, Apply Pipeline, Snapshot Install for Lagging Followers | `LoomConsensusMembership.propose_fenced_command`, `LoomConsensusMembership.linearizable_read_index`, `ConsensusMembershipExtension.on_install_tuf_map`, `loom_con_fsm`, `$state_con_candidate`, `LoomConsensusMembershipTelemetry` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 4 | **Conflict-Free & Eventual Models** | CRDTs: Counters, Sets, Registers, Maps; Causal Broadcast, Anti-Entropy Merkle Sync | `LoomConsensusMembership.handle_autonomous_quorum_fallback`, `ReplicationAlgorithm`, `loom_con_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 5 | **Quorum & Topology Policies** | Majority, Flexible/Grid Quorums, Witness/Arbiter Nodes, Read/Write Quorum Tuning | `LoomConsensusMembership.propose_fenced_command`, `LoomConsensusMembership.execute_joint_consensus_reconfig`, `LoomConsensusMembership.linearizable_read_index`, `LoomConsensusMembership.handle_autonomous_quorum_fallback`, `LoomConsensusMembershipTelemetry`, `loom_con_ppl::tune_slow_follower_flow_ctrl` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 6 | **Split-Brain & Stale-Leader Defenses** | Monotonic Fencing Tokens, Epoch Validation, Asymmetric Partition Handling | `LoomConsensusMembership.propose_fenced_command`, `LoomConsensusMembership.linearizable_read_index`, `loom_con_fsm`, `$state_con_follower`, `LoomConsensusMembershipTelemetry`, `LoomConsensusMembershipTicket` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 7 | **Dynamic Reconfiguration** | Joint Consensus, Single-Server Membership Changes, Learner/Non-Voting Promotion | `LoomConsensusMembership.execute_joint_consensus_reconfig`, `LoomConsensusMembershipConfig`, `ReadConsistencyMode`, `loom_con_ppl::monitor_phi_accrual_swim`, `loom_con_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 8 | **Storage & Network Pipelining** | Batching, Group Commit, Parallel Log Replication, Flow Control for Slow Followers | `LoomConsensusMembership.propose_fenced_command`, `ConsensusMembershipExtension.on_fsync_probe_on_boot`, `LoomConsensusMembershipTelemetry`, `loom_con_pl::serve_coalesced_read_index`, `loom_con_ppl::tune_slow_follower_flow_ctrl`, `loom_con_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 9 | **Read Consistency Modes** | Linearizable ReadIndex/Lease, Sequential/Follower Reads, Stale/Bounded-Staleness Reads | `LoomConsensusMembership.linearizable_read_index`, `LoomConsensusMembershipTicket`, `ReplicationAlgorithm`, `loom_con_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 10 | **Disaster Recovery & Bootstrap** | Cluster Initialization, Forced Quorum Recovery, Seed Discovery | `LoomConsensusMembership.propose_fenced_command`, `LoomConsensusMembership.execute_joint_consensus_reconfig`, `LoomConsensusMembership.linearizable_read_index`, `LoomConsensusMembership.handle_autonomous_quorum_fallback`, `loom_con_fsm`, `$state_con_reconfiguring_joint` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 11 | **Cluster Observability** | Term/Epoch, Commit vs. Apply Lag, Election Churn, Peer RTT, Quorum Health | `LoomConsensusMembership.propose_fenced_command`, `LoomConsensusMembership.execute_joint_consensus_reconfig`, `LoomConsensusMembership.linearizable_read_index`, `LoomConsensusMembership.handle_autonomous_quorum_fallback`, `LoomConsensusMembershipTelemetry`, `loom_con_ppl::tune_slow_follower_flow_ctrl` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 12 | **TUF-Verified Cluster Map Chain & Seed Enrollment Relay** | Signed Network-Map Publication Separating Root, Timestamp, Snapshot, and Targets Keys with Anti-Rollback Monotonic Epochs and Out-of-Band Bootstrap Challenge Relaying | `LoomConsensusMembership.handle_autonomous_quorum_fallback`, `ConsensusMembershipExtension.on_install_tuf_map`, `loom_con_fsm`, `$state_con_pre_vote`, `@LoomConsensusMembershipAttr`, `loom_con_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 13 | **Asymmetric Witness Quorum Arithmetic & Autonomous Survival Fallback** | Combining Voting Data Replicas with Log-Less Tie-Breaking Witnesses; Automatic Degradation from Parent-Granted Leases to Local Autonomous Quorum During Control-Plane Partitions | `LoomConsensusMembership.propose_fenced_command`, `LoomConsensusMembership.execute_joint_consensus_reconfig`, `LoomConsensusMembership.linearizable_read_index`, `LoomConsensusMembership.handle_autonomous_quorum_fallback`, `LoomConsensusMembershipTelemetry`, `loom_con_ppl::monitor_phi_accrual_swim` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 14 | **Peer Audit Trail & Fsync Self-Test on Join/Resume** | Cryptographic Verification of Local Vote Logs and Storage Durability Before Casting Votes After Crash or Administrative Pause | `LoomConsensusMembership.execute_joint_consensus_reconfig`, `ConsensusMembershipExtension.on_fsync_probe_on_boot`, `ConsensusMembershipExtension.merge_crdt_delta`, `LoomConsensusMembershipTelemetry`, `loom_con_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 15 | **Read-Only Watch-Coalescing Proxies & Member-Churn Quorum Safety** | Offloading High-Fanout Watchers via Proxy Caches and Preventing Unsafe Quorum Loss During Simultaneous Drain | `LoomConsensusMembership.propose_fenced_command`, `LoomConsensusMembership.execute_joint_consensus_reconfig`, `LoomConsensusMembership.linearizable_read_index`, `LoomConsensusMembership.handle_autonomous_quorum_fallback`, `loom_con_fsm`, `$state_con_reconfiguring_joint` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |

### 7.2.2 Vetra Standard Library Utilities (`$std::loom::consensus`)

```vetra
$mod <- "$std::loom::consensus";

$enum: ReplicationAlgorithm : u16 {
    RAFTLOGSTRONG = 0,
    PAXOSMULTI = 1,
    CRDTEVENTUAL = 2,
    HYBRIDSWARMQUORUM = 3
};

$enum: ReadConsistencyMode : u16 {
    LINEARIZABLEREADINDEX = 0,
    LEASEBOUNDEDREAD = 1,
    FOLLOWERSEQUENTIAL = 2,
    STALEBOUNDED = 3
};

// Typed configuration blueprint for LoomConsensusMembership (pinned in $tier5_storage)
$struct: LoomConsensusMembershipConfig {
    ReplicationAlgorithm mode;
    ReadConsistencyMode policy;
    ReplicationAlgorithm algorithm; // State-machine or conflict-free replication
    ReadConsistencyMode read_mode; // Read freshness guarantee
    bool use_watch_coalescing_proxy; // Offload read-only fans via proxy cache
    bool enable_witness_quorum_math; // Include log-less arbiters in voting set
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomConsensusMembership
$struct: LoomConsensusMembershipTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier5_storage / $tier0_cache atomic slice)
$struct: LoomConsensusMembershipTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_con_follower {
    u64 term;
    u64 commit_idx;
};
$struct: $state_con_pre_vote {
    u32 prevotes;
    u64 term;
};
$struct: $state_con_candidate {
    u32 real_votes;
    bool fsync_ok;
};
$struct: $state_con_leader {
    u64 lease_exp_ms;
    u64 apply_lag;
};
$struct: $state_con_reconfiguring_joint {
    u32 old_acks;
    u32 new_acks;
};

$sig: loom_con_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomConsensusMembership
$trait: ConsensusMembershipExtension {
    // Verify storage fsync before casting votes
    $async $fn: on_fsync_probe_on_boot(Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
    // Check root->timestamp->snapshot->targets chain
    $async $fn: on_install_tuf_map(Bytes signed_tuf_bundle, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // Commutative associative join semi-lattice
    $fn: merge_crdt_delta(Bytes local_state, Bytes remote_delta) -> Result[Bytes, LoomError];
};

// Primary stdlib orchestrable component implementing 15 capability pillars
$class: "LoomConsensusMembership" {
    $field: LoomConsensusMembershipConfig config;
    $field: LoomConsensusMembershipTelemetry metrics;
    $field: $state_con_follower fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ConsensusMembershipExtension]] extension;

    // Construct & pre-warm arenas ($tier5_storage); COMPUTE validation prior to network I/O
    $fn: new(LoomConsensusMembershipConfig cfg, Option[Box[ConsensusMembershipExtension]] ext) -> Result[LoomConsensusMembership, LoomError] {
        $cslf.config = loom_con_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Append & group-commit on leader quorum
    $async $fn: propose_fenced_command(u64 expected_term, Bytes cmd, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Two-phase non-overlapping quorum change
    $async $fn: execute_joint_consensus_reconfig($list[u64] old_v, $list[u64] new_v, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Verify leader lease/heartbeat quorum
    $async $fn: linearizable_read_index(ReadConsistencyMode mode, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Degrade smoothly from central grant to cell quorum
    $async $fn: handle_autonomous_quorum_fallback(bool parent_partitioned, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomConsensusMembershipTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomConsensusMembershipConfig
$fn: loom_con_validate_spec(LoomConsensusMembershipConfig cfg) -> Result[LoomConsensusMembershipConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_con_route_hint(LoomConsensusMembershipConfig cfg, LoomConsensusMembershipTicket ticket) -> str {
    $ret $fmt("loom.con.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomConsensusMembershipAttr"(
    ReadConsistencyMode policy = ReadConsistencyMode::LINEARIZABLEREADINDEX,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_CON_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_con_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_con_follower, $struct:$state_con_pre_vote, $struct:$state_con_candidate, $struct:$state_con_leader, $struct:$state_con_reconfiguring_joint ];
    $init: $struct:$state_con_follower;
    $transitions: [
        $transition: (from: $state_con_follower, to: $state_con_pre_vote, on: election_timeout);
        $transition: (from: $state_con_pre_vote, to: $state_con_candidate, on: quorum_reachable);
        $transition: (from: $state_con_candidate, to: $state_con_leader, on: majority_granted);
        $transition: (from: $state_con_leader, to: $state_con_follower, on: quorum_lost_or_higher_term);
        $transition: (from: $state_con_reconfiguring_joint, to: $state_con_leader, on: new_config_committed);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_con_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_con_latch;
    $stage: verify_tuf_roots_and_seed_join;
    $stage: group_commit_pipeline_raft_log;
    $stage: evaluate_witness_quorum_and_leases;
    $stage: serve_coalesced_read_index;
    $route <- verify_tuf_roots_and_seed_join |> group_commit_pipeline_raft_log |> evaluate_witness_quorum_and_leases |> serve_coalesced_read_index;
    $on_sig(loom_con_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_con_ppl";
    $schedule <- "adaptive";
    $fanout <- [ monitor_phi_accrual_swim, tune_slow_follower_flow_ctrl, protect_drain_quorum_minimums ];
    $join <- WaitAllQuorum;
    $route <- monitor_phi_accrual_swim ||> tune_slow_follower_flow_ctrl ||> protect_drain_quorum_minimums;
);
```

## 7.3 Shard / Partition / Rebalance Manager (`$std::loom::shard`)

> **Requirement Source**: `a shard / partition / rebalance manager needs:` (Catalog Entry **#26**, **14 requirement pillars**, Archetype Error: `E10776` / `ERR_LOOM_SHD_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(ln S) jump hash; O(N) HRW failure-domain spread

### 7.3.1 Requirement Pillar Traceability & Utility Coverage (14 / 14)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Partitioning Strategy** | Range, Hash, Consistent Hash, Virtual Nodes/Buckets, Composite/Tenant Keys | `LoomShardPartitionManager.route_jump_or_slot`, `ShardingPlacementStrategy`, `loom_shd_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 2 | **Routing Table & Epoch Versioning** | Immutable Snapshot Map, Monotonic Epoch Numbers, Client Redirect/Stale-Epoch Errors | `LoomShardPartitionManager.split_or_merge_hot_shard`, `ShardPartitionManagerExtension.execute_live_shard_cutover`, `LoomShardPartitionManagerConfig`, `ShardingPlacementStrategy`, `loom_shd_fsm`, `loom_shd_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 3 | **Dynamic Split, Merge & Rebalance** | Hot-Shard Detection, Split-by-Size/Load, Merge-Underutilized, Minimal Data Movement | `LoomShardPartitionManager.split_or_merge_hot_shard`, `ShardPartitionManagerExtension.execute_live_shard_cutover`, `ShardPartitionManagerExtension.force_release_stuck_partition`, `loom_shd_ppl::track_rebalance_eta_bytes`, `loom_shd_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Live Handover & State Transfer** | Dual-Write/Catch-Up Stream, Cutover Barrier, Zero-Downtime Ownership Transfer | `LoomShardPartitionManager.audit_under_replicated_vs_churn`, `ShardPartitionManagerExtension.execute_live_shard_cutover`, `loom_shd_fsm`, `$state_shd_repairing_degraded`, `loom_shd_pl::throttle_repair_below_live_qps`, `loom_shd_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 5 | **Replica Placement & Fault Domains** | Rack/Zone/Region Anti-Affinity, Primary/Secondary Role Assignment, Rack-Aware Reads | `LoomShardPartitionManager.route_jump_or_slot`, `ShardPartitionManagerExtension.place_replica_hrw_spread`, `loom_shd_ppl::tune_migration_concurrency_caps`, `@LoomShardPartitionManagerAttr`, `loom_shd_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **Throttling & Impact Control** | Rebalance Bandwidth Caps, Max Concurrent Migrations, Priority Below Live Traffic | `LoomShardPartitionManager.split_or_merge_hot_shard`, `ShardPartitionManagerExtension.execute_live_shard_cutover`, `ShardPartitionManagerExtension.force_release_stuck_partition`, `LoomShardPartitionManagerConfig`, `MaintenanceDrainMode`, `loom_shd_ppl::track_rebalance_eta_bytes` | `ASYNC` (`$tier2_dram`) |
| 7 | **Split-Brain & Ownership Guarantees** | Single-Primary-Per-Shard Lease, Fencing Tokens on Storage Writes | `LoomShardPartitionManager.split_or_merge_hot_shard`, `ShardPartitionManagerExtension.execute_live_shard_cutover`, `loom_shd_fsm`, `$state_shd_splitting_or_migrating`, `loom_shd_ppl::detect_hot_key_distributions`, `LoomShardPartitionManagerTicket` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 8 | **Failure & Recovery Automation** | Under-Replicated Shard Repair, Decommissioned-Node Drain, Auto-Failover | `LoomShardPartitionManager.split_or_merge_hot_shard`, `LoomShardPartitionManager.audit_under_replicated_vs_churn`, `ShardPartitionManagerExtension.execute_live_shard_cutover`, `loom_shd_fsm`, `$state_shd_noout_suppressed`, `loom_shd_ppl::tune_migration_concurrency_caps` | `ASYNC` (`$tier2_dram`) |
| 9 | **Co-Location & Affinity Groups** | Co-Locate Related Shards for Local Joins/Transactions | `LoomShardPartitionManager.split_or_merge_hot_shard`, `loom_shd_ppl::track_rebalance_eta_bytes`, `loom_shd_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Shard Observability** | Per-Shard QPS/Bytes/Skew, Hot-Key Identification, Rebalance Progress & ETA | `LoomShardPartitionManager.split_or_merge_hot_shard`, `ShardPartitionManagerExtension.execute_live_shard_cutover`, `ShardPartitionManagerExtension.force_release_stuck_partition`, `LoomShardPartitionManagerTelemetry`, `loom_shd_ppl::detect_hot_key_distributions`, `loom_shd_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Zero-State Jump Consistency Hash & Failure-Domain HRW Placement** | Unified Consistent Hashing Library Using Jump Hash for Fixed Bucket counts and Highest Random Weight Rendezvous Hashing Spread Across Host/Rack/Zone Failure Domains | `LoomShardPartitionManager.route_jump_or_slot`, `ShardPartitionManagerExtension.place_replica_hrw_spread`, `loom_shd_fsm`, `$state_shd_balanced`, `LoomShardPartitionManagerConfig`, `MaintenanceDrainMode` | `COMPUTE` (`$tier0_cache` / `$tier2_dram`) |
| 12 | **Placement-Epoch Fencing & Maintenance No-Out Windows** | Monotonic Placement Map Epochs Fencing Stale Writer Replicas; Explicit No-Out Flags Suppressing Unnecessary Rebalance Churn During Planned Maintenance and Node Drains | `LoomShardPartitionManager.set_maintenance_noout_window`, `LoomShardPartitionManager.audit_under_replicated_vs_churn`, `ShardPartitionManagerExtension.execute_live_shard_cutover`, `ShardPartitionManagerExtension.force_release_stuck_partition`, `loom_shd_fsm`, `$state_shd_splitting_or_migrating` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 13 | **Hash-Slot Affinity Pinning & Stuck-Repartition Force Release** | Ensuring Co-Located Key Groups Map Together While Exposing Admin Break-Glass Release of Hung Partition Locks | `LoomShardPartitionManager.route_jump_or_slot`, `ShardPartitionManagerExtension.force_release_stuck_partition`, `LoomShardPartitionManagerTelemetry`, `LoomShardPartitionManagerTicket`, `loom_shd_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 14 | **Under-Replicated Alerting & Throttled Background Recovery** | Distinguishing Transient Node Restarts from Sustained Under-Replication Before Triggering Heavy Data Migrations | `LoomShardPartitionManager.audit_under_replicated_vs_churn`, `loom_shd_fsm`, `$state_shd_repairing_degraded`, `LoomShardPartitionManagerConfig`, `MaintenanceDrainMode`, `LoomShardPartitionManagerTelemetry` | `ASYNC` (`$tier2_dram`) |

### 7.3.2 Vetra Standard Library Utilities (`$std::loom::shard`)

```vetra
$mod <- "$std::loom::shard";

$enum: ShardingPlacementStrategy : u16 {
    JUMPCONSISTENTFIXED = 0,
    RENDEZVOUSHRWWEIGHTED = 1,
    RANGEDYNAMICSPLIT = 2,
    HASHSLOTTAGPINNED = 3
};

$enum: MaintenanceDrainMode : u16 {
    AUTOREBALANCEACTIVE = 0,
    NOOUTSUPPRESSCHURN = 1,
    PLANNEDDECOMMISSIONDRAIN = 2
};

// Typed configuration blueprint for LoomShardPartitionManager (pinned in $tier2_dram)
$struct: LoomShardPartitionManagerConfig {
    ShardingPlacementStrategy mode;
    MaintenanceDrainMode policy;
    ShardingPlacementStrategy strategy; // Partition assignment solver
    MaintenanceDrainMode drain_mode; // Controlled rebalance suppression flag
    u64 placement_epoch; // Monotonic epoch rejecting stale shard writes
    bool anti_affinity_rack_zone; // Guarantee replicas span failure domains
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomShardPartitionManager
$struct: LoomShardPartitionManagerTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomShardPartitionManagerTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_shd_balanced {
    u64 placement_epoch;
    f64 skew_ratio;
};
$struct: $state_shd_splitting_or_migrating {
    u64 target_shard;
    u64 bw_cap_mbps;
};
$struct: $state_shd_noout_suppressed {
    u64 maint_node;
    i64 expires_ms;
};
$struct: $state_shd_repairing_degraded {
    u32 missing_replicas;
};
$struct: $state_shd_stuck_lock_escalated {
    u64 hung_part_id;
};

$sig: loom_shd_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomShardPartitionManager
$trait: ShardPartitionManagerExtension {
    // Select RF hosts across disjoint zones
    $fn: place_replica_hrw_spread(u64 shard_id, &NodeTopoList nodes, u8 rf) -> $list[u64];
    // Catch-up stream -> fence epoch -> swap owner
    $async $fn: execute_live_shard_cutover(u64 shard_id, u64 dst_node, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // Break hung rebalance lock safely
    $async $fn: force_release_stuck_partition(u64 part_id, Bytes admin_tkt, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
};

// Primary stdlib orchestrable component implementing 14 capability pillars
$class: "LoomShardPartitionManager" {
    $field: LoomShardPartitionManagerConfig config;
    $field: LoomShardPartitionManagerTelemetry metrics;
    $field: $state_shd_balanced fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ShardPartitionManagerExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomShardPartitionManagerConfig cfg, Option[Box[ShardPartitionManagerExtension]] ext) -> Result[LoomShardPartitionManager, LoomError] {
        $cslf.config = loom_shd_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [COMPUTE] Deterministic stateless jump hash
    $fn: route_jump_or_slot(u64 doc_or_msg_key, i32 shards) -> i32;
    // [ASYNC] Subdivide hot shard or pack cold shards
    $async $fn: split_or_merge_hot_shard(u64 shard_id, bool split, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[$list[u64], LoomError]];
    // [ASYNC] Pause spurious migration during maintenance
    $async $fn: set_maintenance_noout_window(u64 node_id, u64 ttl_s, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [COMPUTE] Filter brief restarts before triggering repair
    $fn: audit_under_replicated_vs_churn(u64 transient_ms) -> Result[$list[u64], LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomShardPartitionManagerTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomShardPartitionManagerConfig
$fn: loom_shd_validate_spec(LoomShardPartitionManagerConfig cfg) -> Result[LoomShardPartitionManagerConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_shd_route_hint(LoomShardPartitionManagerConfig cfg, LoomShardPartitionManagerTicket ticket) -> str {
    $ret $fmt("loom.shd.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomShardPartitionManagerAttr"(
    MaintenanceDrainMode policy = MaintenanceDrainMode::AUTOREBALANCEACTIVE,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_SHD_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_shd_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_shd_balanced, $struct:$state_shd_splitting_or_migrating, $struct:$state_shd_noout_suppressed, $struct:$state_shd_repairing_degraded, $struct:$state_shd_stuck_lock_escalated ];
    $init: $struct:$state_shd_balanced;
    $transitions: [
        $transition: (from: $state_shd_balanced, to: $state_shd_splitting_or_migrating, on: hot_shard_detected);
        $transition: (from: $state_shd_splitting_or_migrating, to: $state_shd_balanced, on: cutover_barrier_done);
        $transition: (from: $state_shd_noout_suppressed, to: $state_shd_balanced, on: maintenance_ended);
        $transition: (from: $state_shd_repairing_degraded, to: $state_shd_balanced, on: rf_restored);
        $transition: (from: $state_shd_stuck_lock_escalated, to: $state_shd_balanced, on: admin_released);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_shd_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_shd_latch;
    $stage: compute_jump_hash_or_hrw_spread;
    $stage: advance_placement_epoch_fence;
    $stage: stream_dual_write_live_handover;
    $stage: throttle_repair_below_live_qps;
    $route <- compute_jump_hash_or_hrw_spread |> advance_placement_epoch_fence |> stream_dual_write_live_handover |> throttle_repair_below_live_qps;
    $on_sig(loom_shd_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_shd_ppl";
    $schedule <- "adaptive";
    $fanout <- [ detect_hot_key_distributions, tune_migration_concurrency_caps, track_rebalance_eta_bytes ];
    $join <- WaitAllQuorum;
    $route <- detect_hot_key_distributions ||> tune_migration_concurrency_caps ||> track_rebalance_eta_bytes;
);
```

## 7.4 Time-synchronization / Authenticated-clock / Leap-smear & Fencing-oracle Engine (`$std::loom::timesync`)

> **Requirement Source**: `a time-synchronization / authenticated-clock / leap-smear & fencing-oracle engine needs:` (Catalog Entry **#74**, **12 requirement pillars**, Archetype Error: `E10777` / `ERR_LOOM_TIM_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier0_cache` | **Complexity**: O(S) Marzullo intersect; O(1) signed receipt

### 7.4.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Multi-Stratum Authenticated Reference Hierarchy** | Prioritizing Direct Hardware GNSS/PPS and IEEE-1588 PTP Grandmasters Backed by Authenticated RFC-8915 NTS Peer NTP Stratum-1/2 Ensembles | `LoomAuthenticatedTimeOracle.evaluate_and_drive_gate`, `AuthenticatedTimeOracleExtension.detect_gnss_spoofing_falseticker`, `AuthenticatedTimeOracleExtension.audit_peer_nts_chain`, `@LoomAuthenticatedTimeOracleAttr`, `loom_tim_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 2 | **Continuous Error-Bound & Root-Dispersion Calculation** | Computing Tight Plus/Minus Clock Uncertainty Envelopes from Peer Jitter, Asymmetric Path Delay, and Local Crystal Drift Rate | `LoomAuthenticatedTimeOracle.evaluate_and_drive_gate`, `AuthenticatedTimeOracleExtension.audit_peer_nts_chain`, `LoomAuthenticatedTimeOracleTelemetry`, `loom_tim_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 3 | **Hard Uncertainty-Threshold Fencing & Refuse-To-Serve Gates** | Automatically Closing Signing, Lease-Minting, Token-Issuance, and Consensus Voting Gates Whenever Offset or Dispersion Exceeds Strict Policy Thresholds | `LoomAuthenticatedTimeOracle.apply_signed_time_policy`, `loom_tim_fsm`, `$state_tim_holdover_counting`, `LoomAuthenticatedTimeOracleConfig`, `ClockSafetyGateStatus`, `loom_tim_ppl::coordinate_leap_smear_curves` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 4 | **Byzantine Falseticker & GNSS RF-Spoofing/Jamming Exclusion** | Applying Intersection Voting [Marzullo/TrueTime Style] and Signal-to-Noise/Jump Signatures to Quarantine Compromised GNSS or NTP Upstreams | `LoomAuthenticatedTimeOracle.force_gate_incident_override`, `AuthenticatedTimeOracleExtension.detect_gnss_spoofing_falseticker`, `loom_tim_pl::slam_fencing_gate_and_mint_receipts`, `@LoomAuthenticatedTimeOracleAttr`, `loom_tim_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 5 | **Crystal-Oscillator Holdover Modeling & Graceful Degradation** | Estimating Clock Drift Rate While Isolated from All References and Calculating Exact Time Remaining Before Fencing Gates Must Slam Shut | `LoomAuthenticatedTimeOracle.evaluate_and_drive_gate`, `LoomAuthenticatedTimeOracle.apply_signed_time_policy`, `LoomAuthenticatedTimeOracle.estimate_holdover_budget`, `AuthenticatedTimeOracleExtension.mint_signed_time_receipt`, `loom_tim_fsm`, `$state_tim_spoof_excluded` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 6 | **Cluster-Wide Coordinated Leap-Second Smearing Plans** | Distributing Signed Leap-Second Slew Schedules Ensuring All Nodes Apply Identical Step vs. Cosine Smear Curves Without Step Discontinuities | `LoomAuthenticatedTimeOracle.apply_signed_time_policy`, `AuthenticatedTimeOracleExtension.mint_signed_time_receipt`, `@LoomAuthenticatedTimeOracleAttr`, `loom_tim_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 7 | **Nonce-Chained Cryptographically Signed Time Receipts** | Minting Verifiable Signed Timestamps Bound to Caller Nonces Serving as Cryptographic Proof of Temporal Ordering in Audits and Oracles | `LoomAuthenticatedTimeOracle.apply_signed_time_policy`, `AuthenticatedTimeOracleExtension.mint_signed_time_receipt`, `LoomAuthenticatedTimeOracleTelemetry`, `@LoomAuthenticatedTimeOracleAttr`, `LoomAuthenticatedTimeOracleTicket`, `loom_tim_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 8 | **Cross-Peer Reference Chain Audits** | Periodically Verifying Upstream NTP/NTS Authentication Chains and Auditing Sync Consistency Across Availability Zones | `LoomAuthenticatedTimeOracle.apply_signed_time_policy`, `AuthenticatedTimeOracleExtension.audit_peer_nts_chain`, `LoomAuthenticatedTimeOracleTelemetry`, `loom_tim_pl::slam_fencing_gate_and_mint_receipts`, `@LoomAuthenticatedTimeOracleAttr`, `loom_tim_validate_spec` | `ASYNC` (`$tier0_cache`) |
| 9 | **Clean Privilege Separation Between Network Time Daemon and Gate Enforcer** | Supervising System Clock Discipline Processes via Local Unix Sockets While Enforcing Fencing Gates Independently | `LoomAuthenticatedTimeOracle.evaluate_and_drive_gate`, `LoomAuthenticatedTimeOracle.apply_signed_time_policy`, `LoomAuthenticatedTimeOracle.estimate_holdover_budget`, `LoomAuthenticatedTimeOracle.force_gate_incident_override`, `AuthenticatedTimeOracleExtension.mint_signed_time_receipt`, `loom_tim_fsm` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 10 | **Signed Policy Apply & Dry-Render Validation** | Applying Admin-Signed Reference Pools, Drift Limits, and Smear Curves Only After Checking Reachability and Sanity Bounds | `LoomAuthenticatedTimeOracle.apply_signed_time_policy`, `AuthenticatedTimeOracleExtension.mint_signed_time_receipt`, `AuthenticatedTimeOracleExtension.audit_peer_nts_chain`, `LoomAuthenticatedTimeOracleConfig`, `ClockSafetyGateStatus`, `@LoomAuthenticatedTimeOracleAttr` | `ASYNC` (`$tier0_cache`) |
| 11 | **Manual Incident Serving-Gate Override & Diagnostic Recovery** | Explicit Admin Controls to Isolate Suspected Clocks, Force Gate Closure During Anomalies, and Audit Recovery Before Re-Opening | `LoomAuthenticatedTimeOracle.evaluate_and_drive_gate`, `LoomAuthenticatedTimeOracle.estimate_holdover_budget`, `LoomAuthenticatedTimeOracle.force_gate_incident_override`, `AuthenticatedTimeOracleExtension.audit_peer_nts_chain`, `loom_tim_fsm`, `$state_tim_cold_unsynced` | `ASYNC` / `SYNC-GATE` (`$tier0_cache`) |
| 12 | **Time-Sync Telemetry** | Offset Nanoseconds, Estimated Error Bound, Stratum, Active Reference Count, Holdover Remaining Seconds, Falseticker Exclusions, and Gate State | `LoomAuthenticatedTimeOracle.evaluate_and_drive_gate`, `LoomAuthenticatedTimeOracle.apply_signed_time_policy`, `LoomAuthenticatedTimeOracle.estimate_holdover_budget`, `LoomAuthenticatedTimeOracle.force_gate_incident_override`, `AuthenticatedTimeOracleExtension.detect_gnss_spoofing_falseticker`, `AuthenticatedTimeOracleExtension.mint_signed_time_receipt` | `ASYNC` (`$tier0_cache`) |

### 7.4.2 Vetra Standard Library Utilities (`$std::loom::timesync`)

```vetra
$mod <- "$std::loom::timesync";

$enum: TimeReferenceTier : u16 {
    HARDWAREGNSSPPS = 0,
    IEEE1588PTPHARDWARE = 1,
    AUTHENTICATEDRFC8915NTS = 2,
    OSCILLATORHOLDOVER = 3
};

$enum: ClockSafetyGateStatus : u16 {
    GATEOPENSERVING = 0,
    WARNINGOFFSETDRIFT = 1,
    FENCEDREFUSINGSIGN = 2,
    MANUALOVERRIDECLOSED = 3
};

// Typed configuration blueprint for LoomAuthenticatedTimeOracle (pinned in $tier0_cache)
$struct: LoomAuthenticatedTimeOracleConfig {
    TimeReferenceTier mode;
    ClockSafetyGateStatus policy;
    TimeReferenceTier primary_ref; // Preferred hardware/network time source
    ClockSafetyGateStatus gate_status; // Downstream signing/voting permission gate
    i64 hard_fence_threshold_ms; // Max allowed dispersion/offset (e.g. 250ms/50ms)
    f64 crystal_drift_ppm; // Measured holdover drift rate per second
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomAuthenticatedTimeOracle
$struct: LoomAuthenticatedTimeOracleTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier0_cache / $tier0_cache atomic slice)
$struct: LoomAuthenticatedTimeOracleTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_tim_cold_unsynced {
    bool gate_open;
};
$struct: $state_tim_locked_open {
    i64 offset_ns;
    u64 error_bound_ns;
};
$struct: $state_tim_holdover_counting {
    u64 rem_holdover_s;
};
$struct: $state_tim_fenced_closed {
    str close_reason;
    bool signing_halted;
};
$struct: $state_tim_spoof_excluded {
    u32 quarantined_src_id;
};

$sig: loom_tim_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomAuthenticatedTimeOracle
$trait: AuthenticatedTimeOracleExtension {
    // Marzullo intersection + SNR jump filter
    $fn: detect_gnss_spoofing_falseticker(&$list[TimeSample] samples) -> $list[u32];
    // Bind nonce + interval + signature
    $async $fn: mint_signed_time_receipt(Bytes caller_nonce, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[SignedTimestampReceipt, LoomError]];
    // Cross-check AZ/zone reference sync integrity
    $async $fn: audit_peer_nts_chain(u64 peer_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomAuthenticatedTimeOracle" {
    $field: LoomAuthenticatedTimeOracleConfig config;
    $field: LoomAuthenticatedTimeOracleTelemetry metrics;
    $field: $state_tim_cold_unsynced fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[AuthenticatedTimeOracleExtension]] extension;

    // Construct & pre-warm arenas ($tier0_cache); COMPUTE validation prior to network I/O
    $fn: new(LoomAuthenticatedTimeOracleConfig cfg, Option[Box[AuthenticatedTimeOracleExtension]] ext) -> Result[LoomAuthenticatedTimeOracle, LoomError] {
        $cslf.config = loom_tim_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Compute error envelope -> open or slam shut
    $async $fn: evaluate_and_drive_gate(Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[ClockSafetyGateStatus, LoomError]];
    // [ASYNC] Validate upstream pools & smear curve
    $async $fn: apply_signed_time_policy(Bytes signed_policy, bool dry_run, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [COMPUTE] Return seconds remaining before gate closes
    $fn: estimate_holdover_budget(u64 isolated_ms) -> Result[u64, LoomError];
    // [ASYNC] Audited manual isolation or reopen
    $async $fn: force_gate_incident_override(bool open, str reason, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomAuthenticatedTimeOracleTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomAuthenticatedTimeOracleConfig
$fn: loom_tim_validate_spec(LoomAuthenticatedTimeOracleConfig cfg) -> Result[LoomAuthenticatedTimeOracleConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_tim_route_hint(LoomAuthenticatedTimeOracleConfig cfg, LoomAuthenticatedTimeOracleTicket ticket) -> str {
    $ret $fmt("loom.tim.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomAuthenticatedTimeOracleAttr"(
    ClockSafetyGateStatus policy = ClockSafetyGateStatus::GATEOPENSERVING,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_TIM_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_tim_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_tim_cold_unsynced, $struct:$state_tim_locked_open, $struct:$state_tim_holdover_counting, $struct:$state_tim_fenced_closed, $struct:$state_tim_spoof_excluded ];
    $init: $struct:$state_tim_cold_unsynced;
    $transitions: [
        $transition: (from: $state_tim_cold_unsynced, to: $state_tim_locked_open, on: strata_locked);
        $transition: (from: $state_tim_locked_open, to: $state_tim_fenced_closed, on: drift_exceeds_limit);
        $transition: (from: $state_tim_holdover_counting, to: $state_tim_fenced_closed, on: budget_exhausted);
        $transition: (from: $state_tim_fenced_closed, to: $state_tim_locked_open, on: sources_verified);
        $transition: (from: $state_tim_spoof_excluded, to: $state_tim_locked_open, on: healthy_quorum);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_tim_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_tim_latch;
    $stage: poll_gnss_ptp_nts_independently;
    $stage: reject_falsetickers_and_rf_spoofing;
    $stage: compute_holdover_plus_minus_bound;
    $stage: slam_fencing_gate_and_mint_receipts;
    $route <- poll_gnss_ptp_nts_independently |> reject_falsetickers_and_rf_spoofing |> compute_holdover_plus_minus_bound |> slam_fencing_gate_and_mint_receipts;
    $on_sig(loom_tim_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_tim_ppl";
    $schedule <- "adaptive";
    $fanout <- [ calibrate_local_crystal_drift, track_cross_az_skew, coordinate_leap_smear_curves ];
    $join <- WaitAllQuorum;
    $route <- calibrate_local_crystal_drift ||> track_cross_az_skew ||> coordinate_leap_smear_curves;
);
```

## 7.5 Bootstrap-seed / Tuf-network-map / Trust-root-rotator & Joiner-enrollment Relay (`$std::loom::bootstrap_seed`)

> **Requirement Source**: `a bootstrap-seed / tuf-network-map / trust-root-rotator & joiner-enrollment relay needs:` (Catalog Entry **#113**, **12 requirement pillars**, Archetype Error: `E10778` / `ERR_LOOM_SEED_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) static TUF serve; O(1) stateless challenge

### 7.5.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **TUF-Style Separation of Trust Roles: Root, Timestamp, Snapshot & Targets** | Distributing Initial Cluster Topologies Behind Threshold-Signed Maps Immune to Rollback, Freeze, or Mix-and-Match Attacks | `LoomBootstrapSeedRelay.push_threshold_signed_map`, `LoomBootstrapSeedRelay.rotate_trust_root_chained`, `BootstrapSeedRelayExtension.verify_tuf_map_offline`, `LoomBootstrapSeedRelayConfig`, `SeedHttpFrontKind`, `LoomBootstrapSeedRelayTelemetry` | `ASYNC` (`$tier2_dram`) |
| 2 | **Monotonic Map Revision Anti-Rollback Protection** | Enforcing Strictly Increasing Network-Map Version Numbers Across All Public Distribution Mirrors | `LoomBootstrapSeedRelay.drain_seed_public_ns`, `BootstrapSeedRelayExtension.verify_tuf_map_offline`, `LoomBootstrapSeedRelayConfig`, `TufMetadataRole`, `loom_seed_fsm`, `loom_seed_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 3 | **Dual-Signed Zero-Downtime Trust-Root Rotation Chains** | Publishing Overlap Documents Containing Old Root + New Root Signatures Enabling Offline Nodes to Upgrade Roots Safely Across Restarts | `LoomBootstrapSeedRelay.push_threshold_signed_map`, `LoomBootstrapSeedRelay.rotate_trust_root_chained`, `BootstrapSeedRelayExtension.verify_tuf_map_offline`, `@LoomBootstrapSeedRelayAttr`, `loom_seed_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **Stateless Challenged Joiner Enrollment Relay With Isolated Boundary Firewall** | Forwarding Unauthenticated Node Enrollment Requests Through Isolated DMZ Relays to Core Coordinators Without Persisting Credentials | `LoomBootstrapSeedRelay.drain_seed_public_ns`, `LoomBootstrapSeedRelay.render_seed_dmz_firewall`, `BootstrapSeedRelayExtension.relay_joiner_challenge`, `loom_seed_fsm`, `$state_seed_dos_throttled`, `@LoomBootstrapSeedRelayAttr` | `ASYNC` (`$tier2_dram`) |
| 5 | **Offline Trust-Root & Network-Map Verification Tooling** | Providing Self-Contained Verification Libraries Validating Signatures Against Pinned Bootstrap Roots Ahead of Serving Admission | `LoomBootstrapSeedRelay.rotate_trust_root_chained`, `BootstrapSeedRelayExtension.verify_tuf_map_offline`, `loom_seed_fsm`, `$state_seed_draining`, `@LoomBootstrapSeedRelayAttr`, `loom_seed_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 6 | **Read-Only Static Edge Serve Optimization** | Allowing Lightweight Dual HTTP Fronts [Caddy/Nginx] to Serve Cached Verified Public Maps Under Minimal Attack Surface | `LoomBootstrapSeedRelay.rotate_trust_root_chained`, `LoomBootstrapSeedRelay.drain_seed_public_ns`, `BootstrapSeedRelayExtension.verify_cross_seed_digest`, `LoomBootstrapSeedRelayConfig`, `SeedHttpFrontKind`, `loom_seed_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 7 | **Coordinated Seed-Drain & Public Namespace Isolation** | Isolating External Joiner Listeners Inside Dedicated Network Namespaces With Strict Per-IP Connection/Handshake Rate Limiting | `LoomBootstrapSeedRelay.push_threshold_signed_map`, `LoomBootstrapSeedRelay.drain_seed_public_ns`, `LoomBootstrapSeedRelay.render_seed_dmz_firewall`, `BootstrapSeedRelayExtension.relay_joiner_challenge`, `BootstrapSeedRelayExtension.verify_cross_seed_digest`, `loom_seed_fsm` | `ASYNC` (`$tier2_dram`) |
| 8 | **Multi-Region Public Seed Hostnames Without Topology Exposure** | Serving Bootstrap Discovery on Fixed Public Seed Endpoints Independently of Internal Dynamic Node Overlays | `LoomBootstrapSeedRelay.drain_seed_public_ns`, `LoomBootstrapSeedRelay.render_seed_dmz_firewall`, `BootstrapSeedRelayExtension.verify_cross_seed_digest`, `loom_seed_fsm`, `$state_seed_rotating_roots`, `LoomBootstrapSeedRelayTelemetry` | `ASYNC` (`$tier2_dram`) |
| 9 | **Coordinated Genesis Ceremony vs. Dynamic Map Publication Pipeline** | Separating Initial Trust Bootstrap From Ongoing Threshold-Signed Membership Map Refreshes | `LoomBootstrapSeedRelay.push_threshold_signed_map`, `LoomBootstrapSeedRelay.rotate_trust_root_chained`, `BootstrapSeedRelayExtension.verify_tuf_map_offline`, `loom_seed_fsm`, `$state_seed_dos_throttled`, `LoomBootstrapSeedRelayConfig` | `ASYNC` (`$tier2_dram`) |
| 10 | **DoS-Resistant Early-Handshake Dropping** | Verifying Initial Envelope Structure and Client Challenges Before Forwarding Any Payload Into Internal Mesh Coordinators | `LoomBootstrapSeedRelay.rotate_trust_root_chained`, `BootstrapSeedRelayExtension.relay_joiner_challenge`, `@LoomBootstrapSeedRelayAttr`, `loom_seed_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Cross-Seed Publication Consistency Verification** | Confirming All Active Seed Mirrors Advertise Identical Current Map Digests Prior to Rotating Coordinators | `LoomBootstrapSeedRelay.push_threshold_signed_map`, `LoomBootstrapSeedRelay.drain_seed_public_ns`, `LoomBootstrapSeedRelay.render_seed_dmz_firewall`, `BootstrapSeedRelayExtension.verify_cross_seed_digest`, `LoomBootstrapSeedRelayConfig`, `TufMetadataRole` | `ASYNC` (`$tier2_dram`) |
| 12 | **Bootstrap Seed Telemetry** | Network-Map Fetch QPS, Enrollment Relay Success/Deny Rate, Root Rotation Progress, Handshake Saturation, and Active Map Version Age | `LoomBootstrapSeedRelay.rotate_trust_root_chained`, `LoomBootstrapSeedRelay.drain_seed_public_ns`, `LoomBootstrapSeedRelay.render_seed_dmz_firewall`, `BootstrapSeedRelayExtension.verify_tuf_map_offline`, `BootstrapSeedRelayExtension.relay_joiner_challenge`, `BootstrapSeedRelayExtension.verify_cross_seed_digest` | `ASYNC` (`$tier2_dram`) |

### 7.5.2 Vetra Standard Library Utilities (`$std::loom::bootstrap_seed`)

```vetra
$mod <- "$std::loom::bootstrap_seed";

$enum: TufMetadataRole : u16 {
    ROOTTHRESHOLD = 0,
    TIMESTAMPFRESH = 1,
    SNAPSHOTMANIFEST = 2,
    TARGETSNETWORKMAP = 3
};

$enum: SeedHttpFrontKind : u16 {
    CADDYSTATIC = 0,
    NGINXSTATIC = 1,
    EMBEDDEDASYNCSERVE = 2
};

// Typed configuration blueprint for LoomBootstrapSeedRelay (pinned in $tier2_dram)
$struct: LoomBootstrapSeedRelayConfig {
    TufMetadataRole mode;
    SeedHttpFrontKind policy;
    u64 map_revision; // Monotonically increasing signed topology version
    bool stateless_joiner_relay; // Relay enrollment without storing credentials
    u32 ip_handshake_rate_cap; // DoS early-drop handshake limit per source IP
    bool dual_signed_overlap_active; // Serve old+new root during key rotation
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomBootstrapSeedRelay
$struct: LoomBootstrapSeedRelayTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomBootstrapSeedRelayTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_seed_verifying_genesis {
    Bytes pinned_root_hash;
};
$struct: $state_seed_serving_static {
    u64 map_rev;
    u64 fetch_qps;
};
$struct: $state_seed_rotating_roots {
    u32 root_epoch;
    bool dual_signed;
};
$struct: $state_seed_dos_throttled {
    u64 early_drops;
};
$struct: $state_seed_draining {
    bool reporting_draining;
};

$sig: loom_seed_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomBootstrapSeedRelay
$trait: BootstrapSeedRelayExtension {
    // Verify threshold sigs & anti-rollback version
    $fn: verify_tuf_map_offline(Bytes pinned_root, Bytes map_doc) -> Result[u64, LoomError];
    // Check challenge structure & proxy to coordinator
    $async $fn: relay_joiner_challenge(Bytes enc_csr, u128 src_ip, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // Ensure all regional seeds serve matching digests
    $async $fn: verify_cross_seed_digest($list[str] mirror_urls, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomBootstrapSeedRelay" {
    $field: LoomBootstrapSeedRelayConfig config;
    $field: LoomBootstrapSeedRelayTelemetry metrics;
    $field: $state_seed_verifying_genesis fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[BootstrapSeedRelayExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomBootstrapSeedRelayConfig cfg, Option[Box[BootstrapSeedRelayExtension]] ext) -> Result[LoomBootstrapSeedRelay, LoomError] {
        $cslf.config = loom_seed_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Enforce strict rev > current_rev + verify sigs
    $async $fn: push_threshold_signed_map(Bytes signed_map, u64 new_rev, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Verify dual sigs & transition root chain smoothly
    $async $fn: rotate_trust_root_chained(Bytes doc_n_plus_1, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Report DRAINING -> flush isolated DMZ listeners
    $async $fn: drain_seed_public_ns(u64 grace_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [COMPUTE] Build isolated DMZ rate-limited nftables rules
    $fn: render_seed_dmz_firewall(SeedNetSpec spec) -> Result[Bytes, LoomError];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomBootstrapSeedRelayTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomBootstrapSeedRelayConfig
$fn: loom_seed_validate_spec(LoomBootstrapSeedRelayConfig cfg) -> Result[LoomBootstrapSeedRelayConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_seed_route_hint(LoomBootstrapSeedRelayConfig cfg, LoomBootstrapSeedRelayTicket ticket) -> str {
    $ret $fmt("loom.seed.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomBootstrapSeedRelayAttr"(
    SeedHttpFrontKind policy = SeedHttpFrontKind::CADDYSTATIC,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_SEED_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_seed_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_seed_verifying_genesis, $struct:$state_seed_serving_static, $struct:$state_seed_rotating_roots, $struct:$state_seed_dos_throttled, $struct:$state_seed_draining ];
    $init: $struct:$state_seed_verifying_genesis;
    $transitions: [
        $transition: (from: $state_seed_verifying_genesis, to: $state_seed_serving_static, on: map_verified);
        $transition: (from: $state_seed_serving_static, to: $state_seed_rotating_roots, on: root_rotation_pushed);
        $transition: (from: $state_seed_rotating_roots, to: $state_seed_serving_static, on: mirrors_converged);
        $transition: (from: $state_seed_dos_throttled, to: $state_seed_serving_static, on: flood_abated);
        $transition: (from: $state_seed_draining, to: $state_seed_verifying_genesis, on: listener_stopped);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_seed_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_seed_latch;
    $stage: verify_tuf_role_signatures;
    $stage: enforce_early_challenge_dos_drop;
    $stage: relay_stateless_enrollment_in_dmz;
    $stage: confirm_all_mirrors_before_rotate;
    $route <- verify_tuf_role_signatures |> enforce_early_challenge_dos_drop |> relay_stateless_enrollment_in_dmz |> confirm_all_mirrors_before_rotate;
    $on_sig(loom_seed_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_seed_ppl";
    $schedule <- "adaptive";
    $fanout <- [ audit_map_revision_age, track_enrollment_accept_ratio, monitor_dmz_handshake_bursts ];
    $join <- WaitAllQuorum;
    $route <- audit_map_revision_age ||> track_enrollment_accept_ratio ||> monitor_dmz_handshake_bursts;
);
```

## 7.6 Consensus-witness / Log-less-arbiter / Vote-safety & Split-brain-prevention Engine (`$std::loom::witness`)

> **Requirement Source**: `a consensus-witness / log-less-arbiter / vote-safety & split-brain-prevention engine needs:` (Catalog Entry **#114**, **12 requirement pillars**, Archetype Error: `E10779` / `ERR_LOOM_WIT_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier5_storage` | **Complexity**: O(1) vote safety eval + fsync; O(1) lease track

### 7.6.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Dual-Mode Arbiter Architecture: Full Voting Member vs. Log-Less Vote Witness** | Participating Either as Passive Non-Data Consensus Member or Ultra-Lightweight Stateless Term/Vote Arbiter Without Replicating Logs | `LoomConsensusWitnessArbiter.request_prevote_or_real_vote`, `LoomConsensusWitnessArbiter.pause_or_resume_with_log_audit`, `ConsensusWitnessArbiterExtension.eval_vote_safety_strict_order`, `ConsensusWitnessArbiterExtension.fsync_append_vote_record`, `ConsensusWitnessArbiterExtension.step_down_etcd_if_leader`, `loom_wit_fsm` | `ASYNC` (`$tier5_storage`) |
| 2 | **Split-Brain-Impossible Strict Asymmetric Quorum Arithmetic** | Breaking Symmetric Partition Ties Across Even-Replica Datacenter Deployments by Adding One Independent Witness Vote | `LoomConsensusWitnessArbiter.request_prevote_or_real_vote`, `LoomConsensusWitnessArbiter.pause_or_resume_with_log_audit`, `LoomConsensusWitnessArbiter.apply_joint_voter_config`, `ConsensusWitnessArbiterExtension.eval_vote_safety_strict_order`, `ConsensusWitnessArbiterExtension.fsync_append_vote_record`, `LoomConsensusWitnessArbiterTelemetry` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 3 | **Strict Deterministic Vote Safety Evaluation Sequence** | Validating Candidate Term >= Stored Term, Absence of Conflicting Same-Term Vote, Lease Overlap Exclusion, and Clock-Fence State Before Granting | `LoomConsensusWitnessArbiter.request_prevote_or_real_vote`, `LoomConsensusWitnessArbiter.renew_active_leader_lease`, `LoomConsensusWitnessArbiter.pause_or_resume_with_log_audit`, `ConsensusWitnessArbiterExtension.eval_vote_safety_strict_order`, `ConsensusWitnessArbiterExtension.fsync_append_vote_record`, `loom_wit_fsm` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 4 | **Native Pre-Vote Protocol Support Preventing Disruptive Election Storms** | Checking Connectivity and Term Currency via Pre-Votes Before Incrementing Real Terms Under Asymmetric Network Drops | `LoomConsensusWitnessArbiter.request_prevote_or_real_vote`, `LoomConsensusWitnessArbiter.renew_active_leader_lease`, `LoomConsensusWitnessArbiter.pause_or_resume_with_log_audit`, `ConsensusWitnessArbiterExtension.eval_vote_safety_strict_order`, `ConsensusWitnessArbiterExtension.fsync_append_vote_record`, `LoomConsensusWitnessArbiterTelemetry` | `ASYNC` (`$tier5_storage`) |
| 5 | **Fsync-Verified Append-Only Local Vote Log & Self-Test on Boot/Resume** | Executing Storage Write/Fsync Integrity Probes on Cold Start and Pause-Resume Before Casting Safety-Critical Votes | `LoomConsensusWitnessArbiter.request_prevote_or_real_vote`, `LoomConsensusWitnessArbiter.pause_or_resume_with_log_audit`, `ConsensusWitnessArbiterExtension.eval_vote_safety_strict_order`, `ConsensusWitnessArbiterExtension.fsync_append_vote_record`, `loom_wit_fsm`, `$state_wit_fenced_clock` | `ASYNC` (`$tier5_storage`) |
| 6 | **Leader-Lease Holdover Tracking Preventing Dual Active Masters** | Tracking Current Leader Lease Bounds Explicitly so Witnesses Refuse Contending Votes Until Old Leader Guarantees Expiry | `LoomConsensusWitnessArbiter.renew_active_leader_lease`, `ConsensusWitnessArbiterExtension.eval_vote_safety_strict_order`, `ConsensusWitnessArbiterExtension.step_down_etcd_if_leader`, `LoomConsensusWitnessArbiterTicket`, `loom_wit_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 7 | **Safe Joint-Consensus Two-Phase Voter Reconfiguration** | Applying Membership Changes Across Old+New Quorums Simultaneously to Prevent Overlap Windows With Two Disjoint Majorities | `LoomConsensusWitnessArbiter.pause_or_resume_with_log_audit`, `LoomConsensusWitnessArbiter.apply_joint_voter_config`, `ConsensusWitnessArbiterExtension.eval_vote_safety_strict_order`, `loom_wit_fsm`, `$state_wit_arbiter_ready`, `LoomConsensusWitnessArbiterConfig` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 8 | **Administrative Witness Pause/Resume Gate With Evidence Requirement** | Allowing Safe Maintenance Isolation Followed by Mandatory Vote-Log Continuity Audits Before Re-Enabling Vote Grants | `LoomConsensusWitnessArbiter.request_prevote_or_real_vote`, `LoomConsensusWitnessArbiter.pause_or_resume_with_log_audit`, `ConsensusWitnessArbiterExtension.eval_vote_safety_strict_order`, `ConsensusWitnessArbiterExtension.fsync_append_vote_record`, `LoomConsensusWitnessArbiterTelemetry`, `loom_wit_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 9 | **Hard Clock-Drift Fencing Gate Halting Participation Under Uncertainty** | Closing Vote Participation Automatically Whenever Local Clock Dispersion Threatens Leader-Lease Time Margins | `LoomConsensusWitnessArbiter.request_prevote_or_real_vote`, `LoomConsensusWitnessArbiter.renew_active_leader_lease`, `LoomConsensusWitnessArbiter.pause_or_resume_with_log_audit`, `ConsensusWitnessArbiterExtension.eval_vote_safety_strict_order`, `ConsensusWitnessArbiterExtension.fsync_append_vote_record`, `ConsensusWitnessArbiterExtension.step_down_etcd_if_leader` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 10 | **Witness Etcd Leadership Avoidance Controls** | Ensuring Full-Member Witnesses Never Assume Active Read/Write Leadership Roles That Could Attract Application Traffic | `LoomConsensusWitnessArbiter.renew_active_leader_lease`, `ConsensusWitnessArbiterExtension.step_down_etcd_if_leader`, `LoomConsensusWitnessArbiterConfig`, `WitnessArbiterMode`, `loom_wit_fsm`, `loom_wit_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 11 | **Hardware Cryptsetup/LUKS2 + Isolated Firewall Footprint** | Running With Minimal Disk, Zero Tenant Data, and Strict Peer-Only Control Access | `LoomConsensusWitnessArbiter.pause_or_resume_with_log_audit`, `ConsensusWitnessArbiterExtension.eval_vote_safety_strict_order`, `ConsensusWitnessArbiterExtension.fsync_append_vote_record`, `ConsensusWitnessArbiterExtension.step_down_etcd_if_leader`, `LoomConsensusWitnessArbiterConfig`, `WitnessArbiterMode` | `ASYNC` (`$tier5_storage`) |
| 12 | **Witness Telemetry** | Votes Granted/Denied by Term, Pre-Vote Frequency, Active Leader Lease Remaining ms, Fsync Self-Test Duration, and Pause/Clock Gate Status | `LoomConsensusWitnessArbiter.request_prevote_or_real_vote`, `LoomConsensusWitnessArbiter.renew_active_leader_lease`, `LoomConsensusWitnessArbiter.pause_or_resume_with_log_audit`, `ConsensusWitnessArbiterExtension.eval_vote_safety_strict_order`, `ConsensusWitnessArbiterExtension.fsync_append_vote_record`, `ConsensusWitnessArbiterExtension.step_down_etcd_if_leader` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |

### 7.6.2 Vetra Standard Library Utilities (`$std::loom::witness`)

```vetra
$mod <- "$std::loom::witness";

$enum: WitnessArbiterMode : u16 {
    MODEAVOTINGMEMBERETCD = 0,
    MODEBLOGLESSVOTEARBITER = 1
};

$enum: WitnessVoteOutcome : u16 {
    VOTEGRANTED = 0,
    DENYSTALETERM = 1,
    DENYCONFLICTINGVOTE = 2,
    DENYLEASEHOLDOVER = 3,
    DENYCLOCKORPAUSED = 4
};

// Typed configuration blueprint for LoomConsensusWitnessArbiter (pinned in $tier5_storage)
$struct: LoomConsensusWitnessArbiterConfig {
    WitnessArbiterMode mode;
    WitnessVoteOutcome policy;
    WitnessArbiterMode mode; // Non-data consensus member vs. stateless vote log
    bool forbid_leader_promotion; // Ensure witness never holds R/W data leadership
    i64 leader_lease_expiry_ms; // Tracked active master bound blocking contenders
    bool require_fsync_log_on_boot; // Self-test storage durability before voting
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomConsensusWitnessArbiter
$struct: LoomConsensusWitnessArbiterTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier5_storage / $tier0_cache atomic slice)
$struct: LoomConsensusWitnessArbiterTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_wit_boot_selftest {
    bool luks_ok;
    bool fsync_ok;
};
$struct: $state_wit_arbiter_ready {
    u64 current_term;
    i64 lease_exp_ms;
};
$struct: $state_wit_evaluating_safety {
    u64 candidate_id;
    WitnessVoteOutcome res;
};
$struct: $state_wit_paused_admin {
    str pause_reason;
};
$struct: $state_wit_fenced_clock {
    i64 drift_ms;
};

$sig: loom_wit_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomConsensusWitnessArbiter
$trait: ConsensusWitnessArbiterExtension {
    // Check term, conflict, lease overlap, clock, pause
    $fn: eval_vote_safety_strict_order(&VoteReq req) -> WitnessVoteOutcome;
    // Sync vote durably to LUKS disk before reply
    $async $fn: fsync_append_vote_record(u64 term, u64 candidate_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Relinquish unintended data-plane leadership
    $async $fn: step_down_etcd_if_leader(Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomConsensusWitnessArbiter" {
    $field: LoomConsensusWitnessArbiterConfig config;
    $field: LoomConsensusWitnessArbiterTelemetry metrics;
    $field: $state_wit_boot_selftest fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[ConsensusWitnessArbiterExtension]] extension;

    // Construct & pre-warm arenas ($tier5_storage); COMPUTE validation prior to network I/O
    $fn: new(LoomConsensusWitnessArbiterConfig cfg, Option[Box[ConsensusWitnessArbiterExtension]] ext) -> Result[LoomConsensusWitnessArbiter, LoomError] {
        $cslf.config = loom_wit_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Break even-replica partition tie safely
    $async $fn: request_prevote_or_real_vote(bool is_prevote, &VoteReq req, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[WitnessVoteOutcome, LoomError]];
    // [ASYNC] Extend holdover lease blocking contending terms
    $async $fn: renew_active_leader_lease(u64 leader_id, u64 term, u64 ttl_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[i64, LoomError]];
    // [ASYNC] Verify vote-log continuity ahead of unpause
    $async $fn: pause_or_resume_with_log_audit(bool pause, Option[Bytes] proof, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Atomic two-phase quorum reconfiguration
    $async $fn: apply_joint_voter_config(u64 cfg_ver, $list[u64] old_v, $list[u64] new_v, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomConsensusWitnessArbiterTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomConsensusWitnessArbiterConfig
$fn: loom_wit_validate_spec(LoomConsensusWitnessArbiterConfig cfg) -> Result[LoomConsensusWitnessArbiterConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_wit_route_hint(LoomConsensusWitnessArbiterConfig cfg, LoomConsensusWitnessArbiterTicket ticket) -> str {
    $ret $fmt("loom.wit.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomConsensusWitnessArbiterAttr"(
    WitnessVoteOutcome policy = WitnessVoteOutcome::VOTEGRANTED,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_WIT_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_wit_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_wit_boot_selftest, $struct:$state_wit_arbiter_ready, $struct:$state_wit_evaluating_safety, $struct:$state_wit_paused_admin, $struct:$state_wit_fenced_clock ];
    $init: $struct:$state_wit_boot_selftest;
    $transitions: [
        $transition: (from: $state_wit_boot_selftest, to: $state_wit_arbiter_ready, on: log_verified);
        $transition: (from: $state_wit_arbiter_ready, to: $state_wit_evaluating_safety, on: vote_requested);
        $transition: (from: $state_wit_evaluating_safety, to: $state_wit_arbiter_ready, on: decision_fsynced);
        $transition: (from: $state_wit_paused_admin, to: $state_wit_arbiter_ready, on: vote_log_verified);
        $transition: (from: $state_wit_fenced_clock, to: $state_wit_arbiter_ready, on: clock_recovered);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_wit_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_wit_latch;
    $stage: self_test_fsync_and_luks_boot;
    $stage: check_clock_fence_and_pause_gate;
    $stage: eval_strict_term_conflict_lease;
    $stage: fsync_vote_before_wire_reply;
    $route <- self_test_fsync_and_luks_boot |> check_clock_fence_and_pause_gate |> eval_strict_term_conflict_lease |> fsync_vote_before_wire_reply;
    $on_sig(loom_wit_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_wit_ppl";
    $schedule <- "adaptive";
    $fanout <- [ audit_split_brain_impossible_quorum, track_prevote_churn, verify_etcd_never_leader ];
    $join <- WaitAllQuorum;
    $route <- audit_split_brain_impossible_quorum ||> track_prevote_churn ||> verify_etcd_never_leader;
);
```


## Container adapters

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `vote_request` | `loom_consensus_container_vote_request_encode` / `_decode` | term (uint), candidate (text), last_index (uint), last_term (uint) |
| `vote_reply` | `loom_consensus_container_vote_reply_encode` / `_decode` | term (uint), granted (uint) |
| `append_entry` | `loom_consensus_container_append_entry_encode` / `_decode` | term (uint), index (uint), prev_index (uint), prev_term (uint), commit (uint), payload (bytes) |
| `append_reply` | `loom_consensus_container_append_reply_encode` / `_decode` | term (uint), success (uint), match_index (uint) |
