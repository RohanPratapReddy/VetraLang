# `$std::loom` part 9: Messaging Brokers, Hybrid Search, Oracles, Hardware/IoT Bridges, Transactional Mail & Webhooks

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-reference-tables-library.md) | [15](./std-loom-reference-tables-library.md) | [16](./std-loom-reference-tables-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 9. Messaging Brokers, Hybrid Search, Oracles, Hardware/IoT Bridges, Transactional Mail & Webhooks

Fieldbus/IoT hardware adapters, threshold quorum/randomness oracles, BM25+HNSW hybrid search engines, JetStream/Kafka delivery-token brokers, DKIM/DMARC/MIME mail gateways, and SSRF-safe webhook dispatchers.

## 9.1 Hardware-bridge / Peripheral-adapter / Fieldbus & Iot-protocol Gateway (`$std::loom::hwbridge`)

> **Requirement Source**: `a hardware-bridge / peripheral-adapter / fieldbus & iot-protocol gateway needs:` (Catalog Entry **#61**, **12 requirement pillars**, Archetype Error: `E10794` / `ERR_LOOM_HWB_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(1) exclusive bus lock & frame op; O(spool) store-fwd

### 9.1.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Multi-Transport Physical Peripheral Abstraction** | Unified Protocol Adapters Over UART/Serial, USB, Bluetooth LE, I2C/SPI, GPIO, Modbus RTU/TCP, CAN Bus, IPP Printers, SANE Scanners, and Scientific Instruments | `LoomHardwareFieldbusBridge.approve_or_revoke_device`, `HardwareFieldbusBridgeExtension.on_safe_idle_outputs`, `PeripheralBusTransport`, `loom_hwb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 2 | **Plug-and-Play Hardware Discovery & Explicit Enrollment Approval** | Automatic Bus Enumeration Placed into Pending Quarantine State Until Explicitly Approved or Revoked Under Operator Policy | `LoomHardwareFieldbusBridge.approve_or_revoke_device`, `LoomHardwareFieldbusBridge.execute_idempotent_device_op`, `LoomHardwareFieldbusBridge.spool_or_forward_telemetry`, `LoomHardwareFieldbusBridge.drain_and_quiesce_bridge`, `HardwareFieldbusBridgeExtension.on_safe_idle_outputs`, `loom_hwb_fsm` | `ASYNC` (`$tier2_dram`) |
| 3 | **Command Serialization Queues & Idempotent Operation Tracking** | Deduplicating Physical Operations by Operation ID, Enforcing Exclusive Bus Locks, Configurable Framing, and Deterministic Timeouts | `LoomHardwareFieldbusBridge.execute_idempotent_device_op`, `HardwareFieldbusBridgeExtension.on_bus_execute_op`, `HardwareFieldbusBridgeExtension.on_safe_idle_outputs`, `LoomHardwareFieldbusBridgeConfig`, `DeviceEnrollmentState`, `loom_hwb_pl::gate_physical_writes_and_fw_sigs` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 4 | **Crash-Safe Long-Running Device Operation Recovery** | Journaled Progress States Supporting Safe Cancellation or Crash Resumption for Physical Jobs Such as Multi-Page Prints, Captures, or Calibrations | `LoomHardwareFieldbusBridge.approve_or_revoke_device`, `LoomHardwareFieldbusBridge.execute_idempotent_device_op`, `LoomHardwareFieldbusBridge.drain_and_quiesce_bridge`, `HardwareFieldbusBridgeExtension.on_safe_idle_outputs`, `loom_hwb_fsm`, `$state_hwb_spooling_offline` | `ASYNC` (`$tier2_dram`) |
| 5 | **Dual-Control & Policy Approval Gates for Actuation Writes** | Requiring Explicit Policy or Human Approval Before State-Mutating Physical Writes, Setpoint Changes, or Firmware Flash Operations | `LoomHardwareFieldbusBridge.approve_or_revoke_device`, `LoomHardwareFieldbusBridge.execute_idempotent_device_op`, `LoomHardwareFieldbusBridge.drain_and_quiesce_bridge`, `HardwareFieldbusBridgeExtension.on_verify_firmware_signer`, `HardwareFieldbusBridgeExtension.on_safe_idle_outputs`, `loom_hwb_fsm` | `ASYNC` (`$tier2_dram`) |
| 6 | **Firmware Signature Verification & Secure Update Supervision** | Validating Hardware Vendor/Internal Firmware Digests and Signer Policies Prior to Flashing Microcontrollers or Peripherals | `LoomHardwareFieldbusBridge.execute_idempotent_device_op`, `HardwareFieldbusBridgeExtension.on_verify_firmware_signer`, `@LoomHardwareFieldbusBridgeAttr`, `loom_hwb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 7 | **Disconnected Store-and-Forward Telemetry Spooling** | Bounded Local Disk Spooling of High-Rate Sensor/MCU Streams When Upstream Brokers Are Unreachable, with Priority/FIFO Retention | `LoomHardwareFieldbusBridge.spool_or_forward_telemetry`, `LoomHardwareFieldbusBridgeTelemetry`, `loom_hwb_pl::gate_physical_writes_and_fw_sigs`, `loom_hwb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Bridge Adapter Process Isolation & Rate-Limit Policies** | Dedicated Per-Protocol Worker Adapters Enforcing Per-Device Command Rates and Access Control Lists | `LoomHardwareFieldbusBridge.approve_or_revoke_device`, `LoomHardwareFieldbusBridge.execute_idempotent_device_op`, `LoomHardwareFieldbusBridge.drain_and_quiesce_bridge`, `LoomHardwareFieldbusBridgeConfig`, `DeviceEnrollmentState`, `loom_hwb_ppl::monitor_offline_spool_backlog` | `ASYNC` (`$tier2_dram`) |
| 9 | **Device Link-Health Heartbeats & Hardware Watchdog Monitoring** | Continuous Serial/Bus Error-Frame Counting, Voltage/Link-Drop Detection, and Stale Device Eviction | `LoomHardwareFieldbusBridge.approve_or_revoke_device`, `LoomHardwareFieldbusBridge.execute_idempotent_device_op`, `LoomHardwareFieldbusBridgeTelemetry`, `loom_hwb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Live Telemetry Topic Binding & Consumer AuthZ Verification** | Publishing Structured Device Readings to Authorized Stream Topics After Verifying Both Device Approval Status and Subscriber Rights | `LoomHardwareFieldbusBridge.approve_or_revoke_device`, `LoomHardwareFieldbusBridge.execute_idempotent_device_op`, `LoomHardwareFieldbusBridge.spool_or_forward_telemetry`, `LoomHardwareFieldbusBridgeTelemetry`, `loom_hwb_pl::serialize_bus_ops_with_idemp_id`, `@LoomHardwareFieldbusBridgeAttr` | `ASYNC` (`$tier2_dram`) |
| 11 | **Graceful Safe-State Output Drain on Eviction or Shutdown** | Returning Controlled Physical Actuators/Relays to Safe Idle States While Completing In-Flight Operations Before Bridge Exit | `LoomHardwareFieldbusBridge.drain_and_quiesce_bridge`, `HardwareFieldbusBridgeExtension.on_verify_firmware_signer`, `HardwareFieldbusBridgeExtension.on_safe_idle_outputs`, `loom_hwb_fsm`, `$state_hwb_discovered_unapproved`, `loom_hwb_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 12 | **Hardware Bridge Telemetry** | Attached vs. Approved Devices, Bus Transfer Errors, Spool Backlog Bytes, Operation Latency/Retry Counts, and Firmware Compliance | `LoomHardwareFieldbusBridge.spool_or_forward_telemetry`, `LoomHardwareFieldbusBridge.drain_and_quiesce_bridge`, `HardwareFieldbusBridgeExtension.on_verify_firmware_signer`, `LoomHardwareFieldbusBridgeTelemetry`, `@LoomHardwareFieldbusBridgeAttr`, `loom_hwb_validate_spec` | `ASYNC` (`$tier2_dram`) |

### 9.1.2 Vetra Standard Library Utilities (`$std::loom::hwbridge`)

```vetra
$mod <- "$std::loom::hwbridge";

$enum: PeripheralBusTransport : u16 {
    SERIALUART = 0,
    USBRAWIPPSANE = 1,
    BLUETOOTHLE = 2,
    MODBUSRTUTCP = 3,
    CANBUS = 4,
    SPII2CGPIO = 5
};

$enum: DeviceEnrollmentState : u16 {
    DISCOVEREDQUARANTINED = 0,
    OPERATORAPPROVED = 1,
    ACTIVESTREAMING = 2,
    REVOKEDDRAINED = 3
};

// Typed configuration blueprint for LoomHardwareFieldbusBridge (pinned in $tier2_dram)
$struct: LoomHardwareFieldbusBridgeConfig {
    PeripheralBusTransport mode;
    DeviceEnrollmentState policy;
    PeripheralBusTransport transport; // Physical peripheral or bus driver
    DeviceEnrollmentState enrollment; // Mandatory discovery -> approval gate
    bool require_actuation_approval; // Gate state-mutating writes/flashes behind policy
    u64 offline_spool_max_bytes; // Local store-and-forward disk spool cap
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomHardwareFieldbusBridge
$struct: LoomHardwareFieldbusBridgeTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomHardwareFieldbusBridgeTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_hwb_discovered_unapproved {
    u64 bus_addr;
    bool quarantined;
};
$struct: $state_hwb_enrolled_idle {
    bool fw_verified;
    u32 err_frames;
};
$struct: $state_hwb_executing_bus_op {
    u64 op_id;
    bool write_gated;
};
$struct: $state_hwb_spooling_offline {
    u64 spool_bytes;
    bool broker_down;
};
$struct: $state_hwb_safe_drained {
    bool outputs_idle;
};

$sig: loom_hwb_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomHardwareFieldbusBridge
$trait: HardwareFieldbusBridgeExtension {
    // Verify signature & signer whitelist before flash
    $async $fn: on_verify_firmware_signer(Bytes fw_blob, Bytes policy, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
    // Exclusive bus lock + idempotent op execution
    $async $fn: on_bus_execute_op(u64 op_id, Bytes framed_cmd, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // Put physical actuators into safe idle on drain
    $async $fn: on_safe_idle_outputs(Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomHardwareFieldbusBridge" {
    $field: LoomHardwareFieldbusBridgeConfig config;
    $field: LoomHardwareFieldbusBridgeTelemetry metrics;
    $field: $state_hwb_discovered_unapproved fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[HardwareFieldbusBridgeExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomHardwareFieldbusBridgeConfig cfg, Option[Box[HardwareFieldbusBridgeExtension]] ext) -> Result[LoomHardwareFieldbusBridge, LoomError] {
        $cslf.config = loom_hwb_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Admit newly plugged bus device under policy
    $async $fn: approve_or_revoke_device(u64 dev_id, bool approve, Bytes approval, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[DeviceEnrollmentState, LoomError]];
    // [ASYNC] Dedup + check write approval + crash-journal op
    $async $fn: execute_idempotent_device_op(u64 dev_id, u64 op_id, Bytes cmd, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [ASYNC] Forward to approved topic or bounded disk spool
    $async $fn: spool_or_forward_telemetry(u64 dev_id, Bytes reading, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Finish in-flight ops -> safe-state relays -> exit
    $async $fn: drain_and_quiesce_bridge(u64 grace_ms, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomHardwareFieldbusBridgeTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomHardwareFieldbusBridgeConfig
$fn: loom_hwb_validate_spec(LoomHardwareFieldbusBridgeConfig cfg) -> Result[LoomHardwareFieldbusBridgeConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_hwb_route_hint(LoomHardwareFieldbusBridgeConfig cfg, LoomHardwareFieldbusBridgeTicket ticket) -> str {
    $ret $fmt("loom.hwb.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomHardwareFieldbusBridgeAttr"(
    DeviceEnrollmentState policy = DeviceEnrollmentState::DISCOVEREDQUARANTINED,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_HWB_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_hwb_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_hwb_discovered_unapproved, $struct:$state_hwb_enrolled_idle, $struct:$state_hwb_executing_bus_op, $struct:$state_hwb_spooling_offline, $struct:$state_hwb_safe_drained ];
    $init: $struct:$state_hwb_discovered_unapproved;
    $transitions: [
        $transition: (from: $state_hwb_discovered_unapproved, to: $state_hwb_enrolled_idle, on: operator_approved);
        $transition: (from: $state_hwb_enrolled_idle, to: $state_hwb_executing_bus_op, on: op_queued);
        $transition: (from: $state_hwb_executing_bus_op, to: $state_hwb_enrolled_idle, on: op_acked);
        $transition: (from: $state_hwb_spooling_offline, to: $state_hwb_enrolled_idle, on: broker_restored);
        $transition: (from: $state_hwb_safe_drained, to: $state_hwb_discovered_unapproved, on: evicted);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_hwb_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_hwb_latch;
    $stage: quarantine_until_operator_approved;
    $stage: serialize_bus_ops_with_idemp_id;
    $stage: gate_physical_writes_and_fw_sigs;
    $stage: spool_offline_and_safe_idle_on_drain;
    $route <- quarantine_until_operator_approved |> serialize_bus_ops_with_idemp_id |> gate_physical_writes_and_fw_sigs |> spool_offline_and_safe_idle_on_drain;
    $on_sig(loom_hwb_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_hwb_ppl";
    $schedule <- "adaptive";
    $fanout <- [ count_serial_crc_err_frames, monitor_offline_spool_backlog, enforce_per_device_rate_acl ];
    $join <- WaitAllQuorum;
    $route <- count_serial_crc_err_frames ||> monitor_offline_spool_backlog ||> enforce_per_device_rate_acl;
);
```

## 9.2 Oracle / External-truth / Quorum-aggregator & Verifiable-randomness Bridge (`$std::loom::oracle`)

> **Requirement Source**: `an oracle / external-truth / quorum-aggregator & verifiable-randomness bridge needs:` (Catalog Entry **#62**, **12 requirement pillars**, Archetype Error: `E10795` / `ERR_LOOM_ORC_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier2_dram` | **Complexity**: O(S) outlier trim/median; O(M) threshold/FROST sign

### 9.2.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Multi-Source Declarative External Feed Definitions** | Configuring Upstream HTTP/API/On-Chain/Telemetry Sources, Fetch Cadence, Schema Parsers, Aggregation Math, TTL, and Quorum Rules | `LoomOracleQuorumBridge.define_feed_declarative`, `LoomOracleQuorumBridge.read_verified_drand_round`, `LoomOracleQuorumBridge.subscribe_fact_stream`, `OracleQuorumBridgeExtension.verify_signed_fact_offline`, `LoomOracleQuorumBridgeConfig`, `OracleSignatureScheme` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 2 | **Two-Phase Consensus Round Protocol** | Leader Aggregation Observation Tick -> Proposal Broadcast -> Independent Member Verification and Signature Collection -> Certified Publication | `LoomOracleQuorumBridge.drive_two_phase_oracle_round`, `LoomOracleQuorumBridge.read_verified_drand_round`, `OracleQuorumBridgeExtension.participate_member_round`, `loom_orc_fsm`, `$state_orc_observing_sources`, `LoomOracleQuorumBridgeTelemetry` | `ASYNC` (`$tier2_dram`) |
| 3 | **Byzantine Outlier Rejection & Robust Statistical Aggregation** | Median, Trimmed-Mean, Deviation-Bound Filtering, and Minimum-Source Thresholds Protecting Against Stale or Manipulated Upstreams | `LoomOracleQuorumBridge.subscribe_fact_stream`, `OracleQuorumBridgeExtension.filter_byzantine_outliers`, `LoomOracleQuorumBridgeConfig`, `OracleSignatureScheme`, `loom_orc_pl::collect_frost_or_mn_quorum_sigs`, `loom_orc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 4 | **M-of-N Multi-Sig & FROST Threshold Schnorr Fact Signing** | Cryptographically Binding Feed ID, Monotonic Sequence, Observation Timestamp, and Normalized Value Under Configurable Quorum Schemes | `LoomOracleQuorumBridge.define_feed_declarative`, `LoomOracleQuorumBridge.drive_two_phase_oracle_round`, `LoomOracleQuorumBridge.subscribe_fact_stream`, `OracleQuorumBridgeExtension.verify_signed_fact_offline`, `LoomOracleQuorumBridgeConfig`, `OracleSignatureScheme` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 5 | **Hard Deviation, Staleness & Clock-Trust Circuit Breakers** | Halting Fact Publication on Extreme Percentage Jumps Between Rounds or Whenever Local Clock Uncertainty Violates Signing Bounds | `LoomOracleQuorumBridge.subscribe_fact_stream`, `OracleQuorumBridgeExtension.filter_byzantine_outliers`, `OracleQuorumBridgeExtension.verify_signed_fact_offline`, `@LoomOracleQuorumBridgeAttr`, `loom_orc_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 6 | **Monotonic Sequence & Replay-Resistant Fact Verification** | Supporting Offline and Downstream Cryptographic Proof Verification Checking Threshold Signatures, Quorum Count, Freshness TTL, and Lineage | `LoomOracleQuorumBridge.define_feed_declarative`, `LoomOracleQuorumBridge.drive_two_phase_oracle_round`, `LoomOracleQuorumBridge.subscribe_fact_stream`, `OracleQuorumBridgeExtension.verify_signed_fact_offline`, `LoomOracleQuorumBridgeConfig`, `OracleSignatureScheme` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 7 | **Verifiable Randomness Beacon Integration** | Fetching and Cryptographically Verifying External Distributed Randomness Protocol [drand] Public/Private Rounds for Unpredictable Fair Selection | `LoomOracleQuorumBridge.read_verified_drand_round`, `@LoomOracleQuorumBridgeAttr`, `OracleAggregationMath`, `loom_orc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 8 | **Push Subscription Streams & Pull Provenance Queries** | Routing Signed Facts via Durable Broker Topics or Direct Low-Latency Streams on Deviation Thresholds or Heartbeat Cadences | `LoomOracleQuorumBridge.subscribe_fact_stream`, `OracleQuorumBridgeExtension.verify_signed_fact_offline`, `LoomOracleQuorumBridgeConfig`, `OracleSignatureScheme`, `loom_orc_pl::enforce_deviation_stale_clock_breakers`, `@LoomOracleQuorumBridgeAttr` | `ASYNC` (`$tier2_dram`) |
| 9 | **Scoped External Egress Coupling** | Executing External Origin Fetches Strictly Through Audited Egress Policies with Isolated Origin Credentials | `LoomOracleQuorumBridge.define_feed_declarative`, `LoomOracleQuorumBridgeTelemetry`, `loom_orc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 10 | **Round History Audit Trail & Member Misbehavior Attribution** | Recording Per-Member Responses, Slow/Absent Rounds, and Outlier Deviations for Oracle Operator Scoring | `LoomOracleQuorumBridge.drive_two_phase_oracle_round`, `LoomOracleQuorumBridge.read_verified_drand_round`, `OracleQuorumBridgeExtension.participate_member_round`, `LoomOracleQuorumBridgeTelemetry`, `@LoomOracleQuorumBridgeAttr`, `loom_orc_validate_spec` | `ASYNC` (`$tier2_dram`) |
| 11 | **Deterministic Feed Configuration Reloading & Validation** | Atomic Feed Updates Without Dropping Sequence Monotonicity Across Active Oracle Committee Members | `LoomOracleQuorumBridge.define_feed_declarative`, `LoomOracleQuorumBridge.drive_two_phase_oracle_round`, `LoomOracleQuorumBridge.subscribe_fact_stream`, `LoomOracleQuorumBridgeConfig`, `OracleSignatureScheme`, `@LoomOracleQuorumBridgeAttr` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |
| 12 | **Oracle Bridge Telemetry** | Round Convergence Time, Source Disagreement Variance, Outlier Rejections, Quorum Participation Rate, and Signature Gate Health | `LoomOracleQuorumBridge.define_feed_declarative`, `LoomOracleQuorumBridge.drive_two_phase_oracle_round`, `LoomOracleQuorumBridge.read_verified_drand_round`, `OracleQuorumBridgeExtension.participate_member_round`, `OracleQuorumBridgeExtension.verify_signed_fact_offline`, `LoomOracleQuorumBridgeTelemetry` | `ASYNC` / `SYNC-GATE` (`$tier2_dram`) |

### 9.2.2 Vetra Standard Library Utilities (`$std::loom::oracle`)

```vetra
$mod <- "$std::loom::oracle";

$enum: OracleAggregationMath : u16 {
    MEDIAN = 0,
    TRIMMEDMEAN = 1,
    WEIGHTEDQUORUMMODE = 2,
    MINMAXBOUNDED = 3
};

$enum: OracleSignatureScheme : u16 {
    MULTISIGMOFN = 0,
    FROSTTHRESHOLDSCHNORR = 1,
    DRANDVRFBEACON = 2
};

// Typed configuration blueprint for LoomOracleQuorumBridge (pinned in $tier2_dram)
$struct: LoomOracleQuorumBridgeConfig {
    OracleAggregationMath mode;
    OracleSignatureScheme policy;
    OracleAggregationMath agg_math; // Byzantine-resistant source combiner
    OracleSignatureScheme sig_scheme; // Quorum/threshold attestation mode
    f64 max_round_jump_pct; // Deviation circuit breaker halting extreme spikes
    u64 max_fact_staleness_ms; // Reject stale observations at sign/consume gate
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomOracleQuorumBridge
$struct: LoomOracleQuorumBridgeTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier2_dram / $tier0_cache atomic slice)
$struct: LoomOracleQuorumBridgeTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_orc_idle_scheduled {
    u64 feed_id;
    u64 last_seq;
};
$struct: $state_orc_observing_sources {
    u32 responded;
    u32 outlier_drops;
};
$struct: $state_orc_collecting_quorum {
    u8 sigs_got;
    u8 needed;
};
$struct: $state_orc_circuit_broken_halt {
    str break_reason;
    bool clock_bad;
};
$struct: $state_orc_published {
    u64 monotonic_seq;
    i64 ts_ms;
};

$sig: loom_orc_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomOracleQuorumBridge
$trait: OracleQuorumBridgeExtension {
    // Drop extreme/stale feeds -> compute aggregate
    $fn: filter_byzantine_outliers($list[f64] vals, u32 min_sources) -> Result[f64, LoomError];
    // Independently observe & emit member partial sig
    $async $fn: participate_member_round(u64 feed_id, u64 seq, f64 proposal, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // Check quorum sig, monotonic seq, TTL & clock
    $fn: verify_signed_fact_offline(Bytes fact_env, Bytes committee_pk) -> Result[bool, LoomError];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomOracleQuorumBridge" {
    $field: LoomOracleQuorumBridgeConfig config;
    $field: LoomOracleQuorumBridgeTelemetry metrics;
    $field: $state_orc_idle_scheduled fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[OracleQuorumBridgeExtension]] extension;

    // Construct & pre-warm arenas ($tier2_dram); COMPUTE validation prior to network I/O
    $fn: new(LoomOracleQuorumBridgeConfig cfg, Option[Box[OracleQuorumBridgeExtension]] ext) -> Result[LoomOracleQuorumBridge, LoomError] {
        $cslf.config = loom_orc_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Register sources, cadence, math, egress & quorum
    $async $fn: define_feed_declarative(OracleFeedSpec spec, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Observe -> propose -> collect threshold sigs -> pub
    $async $fn: drive_two_phase_oracle_round(u64 feed_id, u64 next_seq, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[SignedFact, LoomError]];
    // [ASYNC] Fetch & verify verifiable randomness beacon
    $async $fn: read_verified_drand_round(u64 round_num, bool private_grp, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [ASYNC] Push updates on deviation or heartbeat cadence
    $async $fn: subscribe_fact_stream(u64 feed_id, f64 dev_pct, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[FactSubscription, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomOracleQuorumBridgeTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomOracleQuorumBridgeConfig
$fn: loom_orc_validate_spec(LoomOracleQuorumBridgeConfig cfg) -> Result[LoomOracleQuorumBridgeConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_orc_route_hint(LoomOracleQuorumBridgeConfig cfg, LoomOracleQuorumBridgeTicket ticket) -> str {
    $ret $fmt("loom.orc.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomOracleQuorumBridgeAttr"(
    OracleSignatureScheme policy = OracleSignatureScheme::MULTISIGMOFN,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_ORC_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_orc_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_orc_idle_scheduled, $struct:$state_orc_observing_sources, $struct:$state_orc_collecting_quorum, $struct:$state_orc_circuit_broken_halt, $struct:$state_orc_published ];
    $init: $struct:$state_orc_idle_scheduled;
    $transitions: [
        $transition: (from: $state_orc_idle_scheduled, to: $state_orc_observing_sources, on: refresh_tick);
        $transition: (from: $state_orc_observing_sources, to: $state_orc_collecting_quorum, on: proposal_formed);
        $transition: (from: $state_orc_collecting_quorum, to: $state_orc_published, on: quorum_signed);
        $transition: (from: $state_orc_circuit_broken_halt, to: $state_orc_idle_scheduled, on: deviation_cleared);
        $transition: (from: $state_orc_published, to: $state_orc_idle_scheduled, on: next_tick);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_orc_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_orc_latch;
    $stage: fetch_external_via_audited_egress;
    $stage: reject_outliers_compute_trimmed_agg;
    $stage: collect_frost_or_mn_quorum_sigs;
    $stage: enforce_deviation_stale_clock_breakers;
    $route <- fetch_external_via_audited_egress |> reject_outliers_compute_trimmed_agg |> collect_frost_or_mn_quorum_sigs |> enforce_deviation_stale_clock_breakers;
    $on_sig(loom_orc_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_orc_ppl";
    $schedule <- "adaptive";
    $fanout <- [ score_member_latency_outliers, monitor_source_disagreement_var, track_quorum_round_convergence ];
    $join <- WaitAllQuorum;
    $route <- score_member_latency_outliers ||> monitor_source_disagreement_var ||> track_quorum_round_convergence;
);
```

## 9.3 Search / Inverted-vector-hybrid Index & Ranking Engine (`$std::loom::search`)

> **Requirement Source**: `a search / inverted-vector-hybrid index & ranking engine needs:` (Catalog Entry **#63**, **12 requirement pillars**, Archetype Error: `E10796` / `ERR_LOOM_SRCH_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier4_nvme` | **Complexity**: O(log N) BM25+HNSW; O(1) CAS alias swap

### 9.3.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Unified Hybrid Lexical + Vector + Structured Index Core** | Simultaneous BM25/Inverted Keyword Posting Lists, Dense/Sparse ANN Vector Graphs [HNSW/IVF], Prefix/Facet Filters, and Structured Field Predicates | `LoomHybridSearchIndexEngine.upsert_mapping_cas`, `LoomHybridSearchIndexEngine.hybrid_query_tenant`, `LoomHybridSearchIndexEngineConfig`, `HybridRetrievalMode`, `loom_srch_fsm`, `loom_srch_validate_spec` | `ASYNC` (`$tier4_nvme`) |
| 2 | **Multi-Stage Retrieval & Reciprocal Rank Fusion** | RRF) Pipeline (Merging Lexical Candidates and Approximate Nearest-Neighbor Vectors via Weighted Scoring, Linear Combination, RRF, and Optional Reranking | `LoomHybridSearchIndexEngine.reindex_and_swap_alias_cas`, `HybridSearchIndexEngineExtension.fuse_rrf_and_rerank`, `LoomHybridSearchIndexEngineConfig`, `IndexAliasState`, `loom_srch_pl::ingest_version_fenced_cdc_batches`, `loom_srch_validate_spec` | `ASYNC` (`$tier4_nvme`) |
| 3 | **Change-Data-Capture** | CDC) Stream Ingestion & Freshness Watermarks (Subscribing to Strictly-Ordered Broker CDC Topics with Partition-Ownership Leases and Per-Document Version Fencing | `LoomHybridSearchIndexEngine.upsert_mapping_cas`, `HybridSearchIndexEngineExtension.on_cdc_ingest_record`, `loom_srch_fsm`, `$state_srch_yellow_degraded`, `loom_srch_pl::fuse_bm25_hnsw_rrf_under_quotas`, `LoomHybridSearchIndexEngineTicket` | `ASYNC` / `SYNC-GATE` (`$tier4_nvme`) |
| 4 | **Zero-Downtime Zero-Lock Reindexing & Atomic Alias Swaps** | Creating Background Shadow Generations from Export Snapshots/Logs and Atomically Flipping Query Aliases Guarded by Expected Current Generation CAS | `LoomHybridSearchIndexEngine.reindex_and_swap_alias_cas`, `LoomHybridSearchIndexEngine.hybrid_query_tenant`, `LoomHybridSearchIndexEngineTelemetry`, `@LoomHybridSearchIndexEngineAttr`, `loom_srch_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier4_nvme`) |
| 5 | **Deterministic Jump-Hash Sharding & Failure-Domain HRW Copies** | Fixed Shard Routing via Jump Hashing Paired with Primary/Replica Copy Placement via Highest Random Weight Across Failure Domains | `LoomHybridSearchIndexEngine.upsert_mapping_cas`, `HybridSearchIndexEngineExtension.place_shard_hrw`, `LoomHybridSearchIndexEngineConfig`, `IndexAliasState`, `loom_srch_ppl::monitor_segment_merge_pressure`, `loom_srch_validate_spec` | `ASYNC` (`$tier4_nvme`) |
| 6 | **Raft Metadata Coordination & Fast Primary Shard Failover** | Separating Lightweight Cluster Metadata Consensus from High-Throughput Local Segment Indexing and Synchronous/Quorum Replica Writes | `LoomHybridSearchIndexEngine.reindex_and_swap_alias_cas`, `HybridSearchIndexEngineExtension.place_shard_hrw`, `loom_srch_fsm`, `$state_srch_green_serving`, `LoomHybridSearchIndexEngineConfig`, `IndexAliasState` | `ASYNC` / `SYNC-GATE` (`$tier4_nvme`) |
| 7 | **Compare-and-Set Schema/Mapping Evolution** | Version-Checked Mapping Updates Protecting Analyzer, Tokenizer, Vector-Dimension, and Field-Type Definitions | `LoomHybridSearchIndexEngine.upsert_mapping_cas`, `HybridSearchIndexEngineExtension.on_cdc_ingest_record`, `LoomHybridSearchIndexEngineTicket`, `loom_srch_validate_spec` | `ASYNC` (`$tier4_nvme`) |
| 8 | **Object-Store Shard Snapshots & Verified Index Restoration** | Periodic Point-in-Time Shard Segment Snapshots Pushed/Pulled from Durable Object Storage with Manifest Digest Verification | `LoomHybridSearchIndexEngine.control_cdc_ingest`, `HybridSearchIndexEngineExtension.place_shard_hrw`, `loom_srch_ppl::monitor_segment_merge_pressure`, `loom_srch_validate_spec` | `ASYNC` (`$tier4_nvme`) |
| 9 | **Ingest Backpressure, Pause, Resume & Offset Rewind Controls** | Admin Controls Enabling Safe Rewind/Replay After Analyzer Fixes or Storage Saturation Without Dropping Indexed State | `LoomHybridSearchIndexEngine.control_cdc_ingest`, `HybridSearchIndexEngineExtension.on_cdc_ingest_record`, `loom_srch_fsm`, `$state_srch_ingest_paused`, `loom_srch_pl::shard_docs_with_jump_hash`, `loom_srch_validate_spec` | `ASYNC` (`$tier4_nvme`) |
| 10 | **Multi-Tenant Index, Shard, Document & Query Rate Quotas** | Isolating Tenant Workloads via Document/Storage Ceilings, Per-Tenant Query Concurrency Caps, and Query-Complexity Timeouts | `LoomHybridSearchIndexEngine.hybrid_query_tenant`, `HybridSearchIndexEngineExtension.place_shard_hrw`, `LoomHybridSearchIndexEngineConfig`, `IndexAliasState`, `loom_srch_ppl::track_cdc_freshness_lag_s`, `@LoomHybridSearchIndexEngineAttr` | `ASYNC` (`$tier4_nvme`) |
| 11 | **Topology-Hiding Public Query Gateways & API-Key Scoping** | Exposing Safe Filtered Search Endpoints via Public Gateways Using Scoped API Keys While Masking Internal Shard Placement | `LoomHybridSearchIndexEngine.hybrid_query_tenant`, `HybridSearchIndexEngineExtension.place_shard_hrw`, `LoomHybridSearchIndexEngineTelemetry`, `loom_srch_ppl::monitor_segment_merge_pressure`, `loom_srch_validate_spec` | `ASYNC` (`$tier4_nvme`) |
| 12 | **Search Engine Telemetry** | Query Latency P50/P99, Recall/Fusion Metrics, Segment Merge/Refresh Rate, CDC Ingest Lag, and Shard Primary/Replica Green/Yellow/Red Health | `LoomHybridSearchIndexEngine.hybrid_query_tenant`, `LoomHybridSearchIndexEngine.control_cdc_ingest`, `HybridSearchIndexEngineExtension.fuse_rrf_and_rerank`, `HybridSearchIndexEngineExtension.on_cdc_ingest_record`, `HybridSearchIndexEngineExtension.place_shard_hrw`, `LoomHybridSearchIndexEngineTelemetry` | `ASYNC` (`$tier4_nvme`) |

### 9.3.2 Vetra Standard Library Utilities (`$std::loom::search`)

```vetra
$mod <- "$std::loom::search";

$enum: HybridRetrievalMode : u16 {
    BM25LEXICALONLY = 0,
    VECTORANNHNSW = 1,
    WEIGHTEDLINEARCOMBINE = 2,
    RECIPROCALRANKFUSIONRRF = 3
};

$enum: IndexAliasState : u16 {
    ACTIVEPRIMARY = 0,
    SHADOWREINDEXING = 1,
    SWAPPINGCAS = 2,
    RESTORINGSNAPSHOT = 3
};

// Typed configuration blueprint for LoomHybridSearchIndexEngine (pinned in $tier4_nvme)
$struct: LoomHybridSearchIndexEngineConfig {
    HybridRetrievalMode mode;
    IndexAliasState policy;
    HybridRetrievalMode retrieval_mode; // Lexical, dense/sparse ANN, or RRF fusion
    u32 fixed_shards; // Jump-hash shard count across cluster
    bool cdc_freshness_fencing; // Fence out-of-order CDC docs by doc version
    u64 query_timeout_ms; // Tenant query-complexity execution bound
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomHybridSearchIndexEngine
$struct: LoomHybridSearchIndexEngineTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier4_nvme / $tier0_cache atomic slice)
$struct: LoomHybridSearchIndexEngineTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_srch_green_serving {
    u64 alias_gen;
    u64 cdc_watermark;
};
$struct: $state_srch_shadow_reindexing {
    u64 new_gen;
    f64 progress_pct;
};
$struct: $state_srch_yellow_degraded {
    u32 unassigned_replicas;
};
$struct: $state_srch_ingest_paused {
    i64 paused_offset;
};
$struct: $state_srch_restoring_snap {
    Bytes snap_manifest;
};

$sig: loom_srch_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomHybridSearchIndexEngine
$trait: HybridSearchIndexEngineExtension {
    // Reciprocal Rank Fusion + second-stage rerank
    $fn: fuse_rrf_and_rerank($list[SearchHit] lex, $list[SearchHit] vec, u32 k) -> $list[SearchHit];
    // Apply only if version > stored version
    $async $fn: on_cdc_ingest_record(u32 part_id, u64 doc_ver, Bytes doc, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // Place shard replicas via Rendezvous across zones
    $fn: place_shard_hrw(u32 shard_id, u8 rf) -> $list[u64];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomHybridSearchIndexEngine" {
    $field: LoomHybridSearchIndexEngineConfig config;
    $field: LoomHybridSearchIndexEngineTelemetry metrics;
    $field: $state_srch_green_serving fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[HybridSearchIndexEngineExtension]] extension;

    // Construct & pre-warm arenas ($tier4_nvme); COMPUTE validation prior to network I/O
    $fn: new(LoomHybridSearchIndexEngineConfig cfg, Option[Box[HybridSearchIndexEngineExtension]] ext) -> Result[LoomHybridSearchIndexEngine, LoomError] {
        $cslf.config = loom_srch_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Version-checked schema/vector dim update
    $async $fn: upsert_mapping_cas(str index, u64 exp_map_ver, Bytes mapping, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Zero-downtime background rebuild + atomic CAS swap
    $async $fn: reindex_and_swap_alias_cas(str alias, u64 exp_gen, u64 new_gen, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Check tenant quotas -> fuse BM25+ANN+filters
    $async $fn: hybrid_query_tenant(str alias, HybridQuery q, u64 tenant_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[SearchResult, LoomError]];
    // [ASYNC] Pause/resume/rewind without dropping segments
    $async $fn: control_cdc_ingest(str index, str op, Option[i64] rewind_seq, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomHybridSearchIndexEngineTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomHybridSearchIndexEngineConfig
$fn: loom_srch_validate_spec(LoomHybridSearchIndexEngineConfig cfg) -> Result[LoomHybridSearchIndexEngineConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_srch_route_hint(LoomHybridSearchIndexEngineConfig cfg, LoomHybridSearchIndexEngineTicket ticket) -> str {
    $ret $fmt("loom.srch.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomHybridSearchIndexEngineAttr"(
    IndexAliasState policy = IndexAliasState::ACTIVEPRIMARY,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_SRCH_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_srch_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_srch_green_serving, $struct:$state_srch_shadow_reindexing, $struct:$state_srch_yellow_degraded, $struct:$state_srch_ingest_paused, $struct:$state_srch_restoring_snap ];
    $init: $struct:$state_srch_green_serving;
    $transitions: [
        $transition: (from: $state_srch_green_serving, to: $state_srch_shadow_reindexing, on: reindex_triggered);
        $transition: (from: $state_srch_shadow_reindexing, to: $state_srch_green_serving, on: cas_alias_swapped);
        $transition: (from: $state_srch_yellow_degraded, to: $state_srch_green_serving, on: hrw_copy_recovered);
        $transition: (from: $state_srch_ingest_paused, to: $state_srch_green_serving, on: resumed_caught_up);
        $transition: (from: $state_srch_restoring_snap, to: $state_srch_green_serving, on: segments_verified);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_srch_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_srch_latch;
    $stage: shard_docs_with_jump_hash;
    $stage: ingest_version_fenced_cdc_batches;
    $stage: fuse_bm25_hnsw_rrf_under_quotas;
    $stage: swap_index_aliases_zero_downtime_cas;
    $route <- shard_docs_with_jump_hash |> ingest_version_fenced_cdc_batches |> fuse_bm25_hnsw_rrf_under_quotas |> swap_index_aliases_zero_downtime_cas;
    $on_sig(loom_srch_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_srch_ppl";
    $schedule <- "adaptive";
    $fanout <- [ track_cdc_freshness_lag_s, monitor_segment_merge_pressure, enforce_per_tenant_query_caps ];
    $join <- WaitAllQuorum;
    $route <- track_cdc_freshness_lag_s ||> monitor_segment_merge_pressure ||> enforce_per_tenant_query_caps;
);
```

## 9.4 Message-broker / Stream-queue-bridge / Delivery-token & Dlq-replay Engine (`$std::loom::msg_broker`)

> **Requirement Source**: `a message-broker / stream-queue-bridge / delivery-token & dlq-replay engine needs:` (Catalog Entry **#97**, **12 requirement pillars**, Archetype Error: `E10797` / `ERR_LOOM_MQ_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier5_storage` | **Complexity**: O(1) publish/fetch/settle; O(R) DLQ dry-run replay

### 9.4.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Pluggable Dual-Engine Abstraction: Lightweight JetStream & High-Scale Kafka** | Translating Uniform Spec-Level Topics, Partitions, Retention, and Consumer Groups Across Broker Backends | `LoomMessageBrokerBridge.declare_topic_with_guards`, `MessageBrokerBridgeExtension.release_stuck_partitions`, `LoomMessageBrokerBridgeConfig`, `MessageFlowControl`, `LoomMessageBrokerBridgeTelemetry`, `loom_mq_pl::verify_acl_bundle_and_subject_schema` | `ASYNC` (`$tier5_storage`) |
| 2 | **Single-Use Signed Delivery-Settlement Tokens** | Issuing Scoped Cryptographic Tokens Upon Fetch Ensuring Only the Exact Lease-Holding Worker Identity May Ack, Nack, Extend, or Terminate | `LoomMessageBrokerBridge.publish_signed_idempotent`, `LoomMessageBrokerBridge.fetch_and_settle_with_token`, `LoomMessageBrokerBridge.rotate_delivery_token_keys`, `LoomMessageBrokerBridgeConfig`, `MessageFlowControl`, `loom_mq_ppl::isolate_slow_tenant_producers` | `ASYNC` (`$tier5_storage`) |
| 3 | **Jump-Hash Deterministic Partitioning & Access-Guarded CDC Topics** | Coordinating Ordered Sharded Streams With Explicit REJECT_ON_FULL Flow Control Forbidding Silent Message Drops on CDC | `LoomMessageBrokerBridge.declare_topic_with_guards`, `LoomMessageBrokerBridge.publish_signed_idempotent`, `LoomMessageBrokerBridge.fetch_and_settle_with_token`, `loom_mq_pl::enforce_discard_new_for_cdc`, `loom_mq_ppl::audit_dlq_ingress_spikes`, `@LoomMessageBrokerBridgeAttr` | `ASYNC` (`$tier5_storage`) |
| 4 | **Inline Schema Registry Validation & Evolution Compatibility Gates** | Binding Subjects to Avro/Protobuf/JSON Schemas Inside Publishers/Brokers to Block Malformed Payload Poisoning | `LoomMessageBrokerBridge.declare_topic_with_guards`, `MessageBrokerBridgeExtension.check_schema_subject_compat`, `LoomMessageBrokerBridgeConfig`, `BrokerEngineBackend`, `loom_mq_fsm`, `loom_mq_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 5 | **Dry-Run Audited Dead-Letter Queue** | DLQ) Range Replay (Exposing Safe Peek, Approval-Required Filtered Re-Drive, and Idempotency Preservation Across Quarantined Poison Messages | `LoomMessageBrokerBridge.declare_topic_with_guards`, `MessageBrokerBridgeExtension.release_stuck_partitions`, `LoomMessageBrokerBridgeTelemetry`, `loom_mq_pl::verify_acl_bundle_and_subject_schema`, `LoomMessageBrokerBridgeTicket`, `loom_mq_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 6 | **Offline Broker ACL & Tenant Quota Bundle Signature Verification** | Checking Admin-Signed Security Policies Offline Prior to Live Push Against Broker Clusters | `LoomMessageBrokerBridge.publish_signed_idempotent`, `MessageBrokerBridgeExtension.verify_offline_acl_quota_bundle`, `LoomMessageBrokerBridgeConfig`, `MessageFlowControl`, `@LoomMessageBrokerBridgeAttr`, `loom_mq_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 7 | **Stuck Partition-Ownership Lease Watchdog & Force-Release Controls** | Detecting Rebalance Deadlocks Where Consumers Fail to Yield Partitions and Executing Audited Force-Reassignments | `LoomMessageBrokerBridge.fetch_and_settle_with_token`, `MessageBrokerBridgeExtension.release_stuck_partitions`, `LoomMessageBrokerBridgeTelemetry`, `@LoomMessageBrokerBridgeAttr`, `LoomMessageBrokerBridgeTicket`, `loom_mq_validate_spec` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 8 | **Per-Message End-to-End Publisher Signing & Idempotent Deduplication** | Dropping Retried Publications Deterministically via Bounded Message-ID Dedup Windows | `LoomMessageBrokerBridge.publish_signed_idempotent`, `LoomMessageBrokerBridgeConfig`, `MessageFlowControl`, `@LoomMessageBrokerBridgeAttr`, `LoomMessageBrokerBridgeTicket`, `loom_mq_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 9 | **Point-In-Time Stream Snapshot Export & Restoration Into Durable Object Stores** | Archiving Full JetStream/Log States Before Cluster Migrations With Verification Checksums | `LoomMessageBrokerBridge.declare_topic_with_guards`, `LoomMessageBrokerBridge.fetch_and_settle_with_token`, `loom_mq_fsm`, `$state_mq_repartition_stuck`, `LoomMessageBrokerBridgeTelemetry`, `loom_mq_pl::verify_acl_bundle_and_subject_schema` | `ASYNC` (`$tier5_storage`) |
| 10 | **Slow-Consumer Isolation & Multi-State Flow Control Telemetry** | Throttling Backlogged Producers Individually Per Topic and Scope Before Exhausting Shared Broker Memory | `LoomMessageBrokerBridge.declare_topic_with_guards`, `loom_mq_fsm`, `$state_mq_snapshotting_dr`, `LoomMessageBrokerBridgeConfig`, `MessageFlowControl`, `LoomMessageBrokerBridgeTelemetry` | `ASYNC` (`$tier5_storage`) |
| 11 | **Rotating Delivery-Token Signing Keys Without Interrupting In-Flight Leases** | Publishing Key Sets Supporting Grace Overlap During Broker Signing Key Rotation | `LoomMessageBrokerBridge.fetch_and_settle_with_token`, `LoomMessageBrokerBridge.rotate_delivery_token_keys`, `@LoomMessageBrokerBridgeAttr`, `LoomMessageBrokerBridgeTicket`, `loom_mq_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 12 | **Broker Bridge Telemetry** | Consumer Pending Backlog, Redelivery Spike Rate, Rebalance Duration, CDC Reject-New Triggers, and DLQ Ingress Velocity | `LoomMessageBrokerBridge.rotate_delivery_token_keys`, `MessageBrokerBridgeExtension.release_stuck_partitions`, `LoomMessageBrokerBridgeTelemetry`, `loom_mq_validate_spec` | `ASYNC` (`$tier5_storage`) |

### 9.4.2 Vetra Standard Library Utilities (`$std::loom::msg_broker`)

```vetra
$mod <- "$std::loom::msg_broker";

$enum: BrokerEngineBackend : u16 {
    NATSJETSTREAM = 0,
    KAFKAPARTITIONED = 1,
    INMEMORYTESTRING = 2
};

$enum: MessageFlowControl : u16 {
    FLOWHEALTHY = 0,
    BACKLOGPRESSURED = 1,
    DISCARDNEWREJECTCDC = 2,
    CONSUMERREBALANCEPAUSED = 3
};

// Typed configuration blueprint for LoomMessageBrokerBridge (pinned in $tier5_storage)
$struct: LoomMessageBrokerBridgeConfig {
    BrokerEngineBackend mode;
    MessageFlowControl policy;
    BrokerEngineBackend backend; // Pluggable broker runtime adapter
    MessageFlowControl flow_state; // Per-topic/scope backpressure status
    bool require_schema_registry_subject; // Validate payloads before commit
    bool strict_delivery_token_identity; // Reject settlement by non-fetching worker
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomMessageBrokerBridge
$struct: LoomMessageBrokerBridgeTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier5_storage / $tier0_cache atomic slice)
$struct: LoomMessageBrokerBridgeTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_mq_booting_bridge {
    bool offline_bundle_ok;
};
$struct: $state_mq_serving_topics {
    u64 msg_rate;
    u32 pending;
};
$struct: $state_mq_rejecting_cdc_new {
    u64 rejected_count;
};
$struct: $state_mq_repartition_stuck {
    u32 held_parts;
};
$struct: $state_mq_snapshotting_dr {
    Bytes dst_bucket;
};

$sig: loom_mq_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomMessageBrokerBridge
$trait: MessageBrokerBridgeExtension {
    // Verify Admin sig prior to pushing live
    $async $fn: verify_offline_acl_quota_bundle(Bytes policy_bundle, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[bool, LoomError]];
    // Validate Avro/Protobuf/JSON compat
    $fn: check_schema_subject_compat(str subj, Bytes payload) -> Result[bool, LoomError];
    // Audited force-release on stalled rebalance
    $async $fn: release_stuck_partitions(str group_id, $list[i32] parts, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomMessageBrokerBridge" {
    $field: LoomMessageBrokerBridgeConfig config;
    $field: LoomMessageBrokerBridgeTelemetry metrics;
    $field: $state_mq_booting_bridge fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[MessageBrokerBridgeExtension]] extension;

    // Construct & pre-warm arenas ($tier5_storage); COMPUTE validation prior to network I/O
    $fn: new(LoomMessageBrokerBridgeConfig cfg, Option[Box[MessageBrokerBridgeExtension]] ext) -> Result[LoomMessageBrokerBridge, LoomError] {
        $cslf.config = loom_mq_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Enforce DLQ guard + schema + retention + ACL
    $async $fn: declare_topic_with_guards(TopicSpec spec, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
    // [ASYNC] Verify sig + dedup window + jump-hash lane
    $async $fn: publish_signed_idempotent(str topic, u128 msg_id, Bytes payload, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Mint single-use tokens bound to caller
    $async $fn: fetch_and_settle_with_token(str topic, str grp, u32 n, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[$list[DeliveryLease], LoomError]];
    // [ASYNC] Overlap old+new keys during active leases
    $async $fn: rotate_delivery_token_keys(Bytes new_key, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomMessageBrokerBridgeTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomMessageBrokerBridgeConfig
$fn: loom_mq_validate_spec(LoomMessageBrokerBridgeConfig cfg) -> Result[LoomMessageBrokerBridgeConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_mq_route_hint(LoomMessageBrokerBridgeConfig cfg, LoomMessageBrokerBridgeTicket ticket) -> str {
    $ret $fmt("loom.mq.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomMessageBrokerBridgeAttr"(
    MessageFlowControl policy = MessageFlowControl::FLOWHEALTHY,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_MQ_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_mq_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_mq_booting_bridge, $struct:$state_mq_serving_topics, $struct:$state_mq_rejecting_cdc_new, $struct:$state_mq_repartition_stuck, $struct:$state_mq_snapshotting_dr ];
    $init: $struct:$state_mq_booting_bridge;
    $transitions: [
        $transition: (from: $state_mq_booting_bridge, to: $state_mq_serving_topics, on: engine_ready);
        $transition: (from: $state_mq_serving_topics, to: $state_mq_rejecting_cdc_new, on: cdc_buffer_full);
        $transition: (from: $state_mq_rejecting_cdc_new, to: $state_mq_serving_topics, on: consumers_caught_up);
        $transition: (from: $state_mq_repartition_stuck, to: $state_mq_serving_topics, on: force_released);
        $transition: (from: $state_mq_snapshotting_dr, to: $state_mq_serving_topics, on: snapshot_verified);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_mq_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_mq_latch;
    $stage: verify_acl_bundle_and_subject_schema;
    $stage: route_partition_via_jump_hash;
    $stage: enforce_discard_new_for_cdc;
    $stage: mint_identity_bound_delivery_tokens;
    $route <- verify_acl_bundle_and_subject_schema |> route_partition_via_jump_hash |> enforce_discard_new_for_cdc |> mint_identity_bound_delivery_tokens;
    $on_sig(loom_mq_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_mq_ppl";
    $schedule <- "adaptive";
    $fanout <- [ track_consumer_pending_backlog, isolate_slow_tenant_producers, audit_dlq_ingress_spikes ];
    $join <- WaitAllQuorum;
    $route <- track_consumer_pending_backlog ||> isolate_slow_tenant_producers ||> audit_dlq_ingress_spikes;
);
```

## 9.5 Transactional-mail / Outbound-notification & Inbound-ticket-parsing Gateway (`$std::loom::mail_gateway`)

> **Requirement Source**: `a transactional-mail / outbound-notification & inbound-ticket-parsing gateway needs:` (Catalog Entry **#98**, **12 requirement pillars**, Archetype Error: `E10798` / `ERR_LOOM_MAL_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier5_storage` | **Complexity**: O(1) suppression check; O(M) sandboxed MIME parse

### 9.5.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Strict Outbound Notification Separation** | `noreply@`) From Inbound (`contact-us@`) (Isolating High-Deliverability Transactional Relay Pipelines From Untrusted External MIME Ingestion Parsers | `LoomTransactionalMailGateway.send_transactional_audited`, `LoomTransactionalMailGateway.ingest_inbound_support_mail`, `LoomTransactionalMailGateway.render_escaped_locale_template`, `TransactionalMailGatewayExtension.sandbox_parse_inbound_mime`, `TransactionalMailGatewayExtension.sign_outbound_dkim_envelope`, `loom_mal_pl::separate_noreply_outbound_vs_inbound` | `ASYNC` (`$tier5_storage`) |
| 2 | **Full Outbound Authentication: DKIM Signing, SPF Alignment & DMARC Compliance** | Generating Rotating KMS-Backed DKIM Signatures, Dedicated Envelope Senders, and Verified MX/TLS Paths | `LoomTransactionalMailGateway.ingest_inbound_support_mail`, `TransactionalMailGatewayExtension.sign_outbound_dkim_envelope`, `@LoomTransactionalMailGatewayAttr`, `loom_mal_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 3 | **Per-Tenant Rate Limiting, Bounce Classification & Auto-Suppression Lists** | Parsing Hard Bounces and Complaints Deterministically to Suppress Invalid Recipients and Protect Domain Reputation | `LoomTransactionalMailGateway.send_transactional_audited`, `LoomTransactionalMailGateway.process_bounce_or_complaint`, `LoomTransactionalMailGatewayConfig`, `BounceOutcomeKind`, `loom_mal_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 4 | **Zero-Execve Sandboxed Inbound MIME, HTML & Attachment Parsing** | Stripping Active Content, Disarming URLs, Bounding Nesting Depth, and Scanning Attachments Before Creating Internal Events | `LoomTransactionalMailGateway.ingest_inbound_support_mail`, `TransactionalMailGatewayExtension.sandbox_parse_inbound_mime`, `LoomTransactionalMailGatewayConfig`, `MailLaneKind`, `loom_mal_fsm`, `loom_mal_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 5 | **Idempotent Thread Correlation & Reply-To Address Tagging** | Matching Inbound Support Emails Deterministically to Open Support/Incident Threads via Cryptographic Thread Headers | `LoomTransactionalMailGateway.ingest_inbound_support_mail`, `TransactionalMailGatewayExtension.sandbox_parse_inbound_mime`, `TransactionalMailGatewayExtension.correlate_ticket_thread`, `LoomTransactionalMailGatewayTicket`, `loom_mal_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 6 | **Abuse, Spam, Malware & Prompt-Injection Inbound Quarantining** | Evaluating Inbound Senders Against DKIM/DMARC/Auth, Quarantine Thresholds, and Sandboxed Payload Detonation | `LoomTransactionalMailGateway.ingest_inbound_support_mail`, `TransactionalMailGatewayExtension.sandbox_parse_inbound_mime`, `TransactionalMailGatewayExtension.sign_outbound_dkim_envelope`, `LoomTransactionalMailGatewayConfig`, `BounceOutcomeKind`, `@LoomTransactionalMailGatewayAttr` | `ASYNC` (`$tier5_storage`) |
| 7 | **Auditable Outbound Delivery Saga With Receipt Verification** | Tracking Enqueue -> SMTP TLS Accepted -> Bounce/Complaint Webhooks Instead of Blind Fire-and-Forget Dispatch | `LoomTransactionalMailGateway.send_transactional_audited`, `LoomTransactionalMailGateway.process_bounce_or_complaint`, `TransactionalMailGatewayExtension.sign_outbound_dkim_envelope`, `LoomTransactionalMailGatewayTelemetry`, `loom_mal_pl::sandbox_mime_without_execve`, `LoomTransactionalMailGatewayTicket` | `ASYNC` (`$tier5_storage`) |
| 8 | **Egress-Gated Relay & Credential Custody Isolation** | Routing External SMTP Hops Strictly Through Approved Egress Policies With Vault-Held Relay Credentials | `LoomTransactionalMailGateway.send_transactional_audited`, `TransactionalMailGatewayExtension.sign_outbound_dkim_envelope`, `LoomTransactionalMailGatewayConfig`, `MailLaneKind`, `loom_mal_fsm`, `loom_mal_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 9 | **Templated Locale-Aware Rendering With Strict XSS/Injection Escaping** | Rendering Signed Notification Templates Safely From Pre-Approved Asset Libraries | `LoomTransactionalMailGateway.render_escaped_locale_template`, `TransactionalMailGatewayExtension.correlate_ticket_thread`, `@LoomTransactionalMailGatewayAttr`, `loom_mal_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 10 | **Dead-Letter Queuing & Manual Inspection for Failed Deliveries** | Surfacing Persistent Soft-Bounce Expirations and Inbound Parse Failures Into Operations Queues | `LoomTransactionalMailGateway.process_bounce_or_complaint`, `LoomTransactionalMailGateway.ingest_inbound_support_mail`, `TransactionalMailGatewayExtension.sandbox_parse_inbound_mime`, `loom_mal_pl::check_suppression_and_sign_dkim`, `loom_mal_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 11 | **PII-Redacted Mail Audit Logs & Legal Hold Retention** | Separating Envelope Delivery Proofs From Sensitive User Message Bodies Under Privacy Retention Limits | `LoomTransactionalMailGateway.ingest_inbound_support_mail`, `TransactionalMailGatewayExtension.sign_outbound_dkim_envelope`, `LoomTransactionalMailGatewayConfig`, `BounceOutcomeKind`, `LoomTransactionalMailGatewayTelemetry`, `loom_mal_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 12 | **Mail Gateway Telemetry** | SMTP Accept/Bounce Rate, DKIM/DMARC Pass %, Inbound Malware/Spam Blocks, Suppression List Growth, and Delivery Latency P99 | `LoomTransactionalMailGateway.send_transactional_audited`, `LoomTransactionalMailGateway.process_bounce_or_complaint`, `LoomTransactionalMailGateway.ingest_inbound_support_mail`, `TransactionalMailGatewayExtension.sandbox_parse_inbound_mime`, `TransactionalMailGatewayExtension.sign_outbound_dkim_envelope`, `LoomTransactionalMailGatewayTelemetry` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |

### 9.5.2 Vetra Standard Library Utilities (`$std::loom::mail_gateway`)

```vetra
$mod <- "$std::loom::mail_gateway";

$enum: MailLaneKind : u16 {
    OUTBOUNDNOREPLYTRANSACTIONAL = 0,
    INBOUNDCONTACTUSSUPPORT = 1,
    QUARANTINEDHOLD = 2
};

$enum: BounceOutcomeKind : u16 {
    DELIVEREDACCEPTED = 0,
    SOFTBOUNCETRANSIENT = 1,
    HARDBOUNCESUPPRESSED = 2,
    COMPLAINTSPAMAUTOSUPPRESS = 3
};

// Typed configuration blueprint for LoomTransactionalMailGateway (pinned in $tier5_storage)
$struct: LoomTransactionalMailGatewayConfig {
    MailLaneKind mode;
    BounceOutcomeKind policy;
    MailLaneKind lane_kind; // Segregated outbound vs. inbound pipeline
    bool forbid_execve_mime_parser; // Sandboxed pure MIME/HTML extraction
    bool enforce_dkim_spf_dmarc; // Rotate vault DKIM keys & verify DMARC
    bool redact_body_from_audit_meta; // Keep delivery proofs distinct from PII body
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomTransactionalMailGateway
$struct: LoomTransactionalMailGatewayTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier5_storage / $tier0_cache atomic slice)
$struct: LoomTransactionalMailGatewayTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_mal_ready_segregated {
    u32 suppressed_addrs;
};
$struct: $state_mal_signing_sending {
    bool dkim_signed;
    bool egress_ok;
};
$struct: $state_mal_awaiting_feedback {
    u64 msg_id;
};
$struct: $state_mal_auto_suppressed {
    str recipient_hash;
};
$struct: $state_mal_inbound_sandboxing {
    bool scripts_stripped;
};

$sig: loom_mal_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomTransactionalMailGateway
$trait: TransactionalMailGatewayExtension {
    // Strip scripts, bound depth, scan attachments
    $fn: sandbox_parse_inbound_mime(Bytes raw_rfc5322) -> Result[ParsedMailTicket, LoomError];
    // Match cryptographic thread headers safely
    $async $fn: correlate_ticket_thread(Bytes msg_headers, Bytes subj, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Option[u64], LoomError]];
    // Compute KMS/vault DKIM signature & route egress
    $async $fn: sign_outbound_dkim_envelope(Bytes msg, u64 key_ver, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomTransactionalMailGateway" {
    $field: LoomTransactionalMailGatewayConfig config;
    $field: LoomTransactionalMailGatewayTelemetry metrics;
    $field: $state_mal_ready_segregated fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[TransactionalMailGatewayExtension]] extension;

    // Construct & pre-warm arenas ($tier5_storage); COMPUTE validation prior to network I/O
    $fn: new(LoomTransactionalMailGatewayConfig cfg, Option[Box[TransactionalMailGatewayExtension]] ext) -> Result[LoomTransactionalMailGateway, LoomError] {
        $cslf.config = loom_mal_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Check suppression + render escaped + SMTP receipt
    $async $fn: send_transactional_audited(MailSendReq req, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[MailDeliverySaga, LoomError]];
    // [ASYNC] Update per-tenant suppression lists atomically
    $async $fn: process_bounce_or_complaint(Bytes feedback_report, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[BounceOutcomeKind, LoomError]];
    // [ASYNC] Verify SPF/DMARC -> sandbox MIME -> thread ticket
    $async $fn: ingest_inbound_support_mail(Bytes raw_email, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Strict XSS-escaped template substitution
    $async $fn: render_escaped_locale_template(str tpl_id, str locale, &Bytes vars, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomTransactionalMailGatewayTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomTransactionalMailGatewayConfig
$fn: loom_mal_validate_spec(LoomTransactionalMailGatewayConfig cfg) -> Result[LoomTransactionalMailGatewayConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_mal_route_hint(LoomTransactionalMailGatewayConfig cfg, LoomTransactionalMailGatewayTicket ticket) -> str {
    $ret $fmt("loom.mal.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomTransactionalMailGatewayAttr"(
    BounceOutcomeKind policy = BounceOutcomeKind::DELIVEREDACCEPTED,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_MAL_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_mal_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_mal_ready_segregated, $struct:$state_mal_signing_sending, $struct:$state_mal_awaiting_feedback, $struct:$state_mal_auto_suppressed, $struct:$state_mal_inbound_sandboxing ];
    $init: $struct:$state_mal_ready_segregated;
    $transitions: [
        $transition: (from: $state_mal_ready_segregated, to: $state_mal_signing_sending, on: outbound_queued);
        $transition: (from: $state_mal_signing_sending, to: $state_mal_awaiting_feedback, on: smtp_250_accepted);
        $transition: (from: $state_mal_awaiting_feedback, to: $state_mal_auto_suppressed, on: hard_bounce_received);
        $transition: (from: $state_mal_auto_suppressed, to: $state_mal_ready_segregated, on: cleared);
        $transition: (from: $state_mal_inbound_sandboxing, to: $state_mal_ready_segregated, on: ticket_threaded);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_mal_pl";
    $threading <- "MIME";
    $rob <- 64;
    $latch: loom_mal_latch;
    $stage: separate_noreply_outbound_vs_inbound;
    $stage: check_suppression_and_sign_dkim;
    $stage: sandbox_mime_without_execve;
    $stage: correlate_thread_and_audit_receipts;
    $route <- separate_noreply_outbound_vs_inbound |> check_suppression_and_sign_dkim |> sandbox_mime_without_execve |> correlate_thread_and_audit_receipts;
    $on_sig(loom_mal_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_mal_ppl";
    $schedule <- "adaptive";
    $fanout <- [ track_bounce_and_dmarc_pass_pct, monitor_smtp_receipt_latency, audit_malware_quarantine_rate ];
    $join <- WaitAllQuorum;
    $route <- track_bounce_and_dmarc_pass_pct ||> monitor_smtp_receipt_latency ||> audit_malware_quarantine_rate;
);
```

## 9.6 Webhook-dispatcher / Event-subscription & Signature-verification Engine (`$std::loom::webhook`)

> **Requirement Source**: `a webhook-dispatcher / event-subscription & signature-verification engine needs:` (Catalog Entry **#99**, **12 requirement pillars**, Archetype Error: `E10799` / `ERR_LOOM_WBH_FAULT`)  
> **Runtime Profile**: Send: yes, Sync: yes | **Arena Tier**: `$tier5_storage` | **Complexity**: O(1) HMAC/Ed25519 sign + SSRF check; O(1) breaker

### 9.6.1 Requirement Pillar Traceability & Utility Coverage (12 / 12)

| # | Requirement Pillar | Generalized Mechanism & Edge-Case Scope | Mapped `$std::loom` Utilities | Exec Class / `$vmem` |
|---|---|---|---|---|
| 1 | **Declarative Event-Subscription Filters & Endpoint Registry** | Matching Typed Domain/Lifecycle Events to Subscriber Callback URLs With Configurable Payload Versions and Event Masks | `LoomWebhookDispatchEngine.register_subscription`, `LoomWebhookDispatchEngine.dispatch_with_pacing`, `LoomWebhookDispatchEngine.rotate_signing_secret_overlap`, `loom_wbh_fsm`, `$state_wbh_active`, `LoomWebhookDispatchEngineConfig` | `ASYNC` (`$tier5_storage`) |
| 2 | **Dual-Algorithm Request Envelope Signing** | Attaching Timestamped Cryptographic HMAC/Ed25519 Signatures Over Canonical Header+Body Digests With Dual Active Keys for Zero-Downtime Rotation | `LoomWebhookDispatchEngine.register_subscription`, `LoomWebhookDispatchEngine.dispatch_with_pacing`, `LoomWebhookDispatchEngine.rotate_signing_secret_overlap`, `@LoomWebhookDispatchEngineAttr`, `WebhookSigAlg`, `loom_wbh_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 3 | **Per-Subscription Token-Bucket Pacing & Destination Circuit Breakers** | Preventing Slow or Broken Consumer Endpoints From Backing Up Shared Dispatch Worker Queues | `LoomWebhookDispatchEngine.register_subscription`, `LoomWebhookDispatchEngine.dispatch_with_pacing`, `LoomWebhookDispatchEngine.redrive_dlq_cursor_range`, `WebhookDispatchEngineExtension.verify_consumer_webhook`, `LoomWebhookDispatchEngineTelemetry`, `loom_wbh_pl::pace_per_sub_token_bucket_breaker` | `ASYNC` (`$tier5_storage`) |
| 4 | **Bounded Exponential Backoff + Jitter & Honest Delivery Ledgers** | Recording Exact HTTP Status, Timing, and Retry Schedule Inside Auditable Subscription State Machines Prior to Dead-Lettering | `LoomWebhookDispatchEngine.register_subscription`, `LoomWebhookDispatchEngine.dispatch_with_pacing`, `loom_wbh_fsm`, `$state_wbh_redriving_cursor`, `LoomWebhookDispatchEngineTelemetry`, `@LoomWebhookDispatchEngineAttr` | `ASYNC` (`$tier5_storage`) |
| 5 | **Consumer-Side SSRF & Private-IP Blocklist Defenses on Target URLs** | Resolving Subscriber Domains and Blocking RFC-1918, Loopback, Link-Local, and Internal Overlay IP Addresses Strictly | `LoomWebhookDispatchEngine.register_subscription`, `LoomWebhookDispatchEngine.redrive_dlq_cursor_range`, `WebhookDispatchEngineExtension.verify_target_no_ssrf`, `WebhookDispatchEngineExtension.verify_consumer_webhook`, `LoomWebhookDispatchEngineConfig`, `WebhookSigAlg` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |
| 6 | **Standard Consumer Verification Primitives: Signature, Skew & Replay Window** | Bundling Reusable Verification Code Rejecting Stale Timestamps, Unverified Signatures, and Replayed Event IDs | `LoomWebhookDispatchEngine.rotate_signing_secret_overlap`, `LoomWebhookDispatchEngine.redrive_dlq_cursor_range`, `WebhookDispatchEngineExtension.verify_consumer_webhook`, `LoomWebhookDispatchEngineConfig`, `WebhookSubStatus`, `@LoomWebhookDispatchEngineAttr` | `ASYNC` (`$tier5_storage`) |
| 7 | **Dry-Run Webhook Dispatch & Sample Payload Testing** | Simulating Event Serialization and Policy Checks Without Performing External Network Mutations | `LoomWebhookDispatchEngine.dispatch_with_pacing`, `WebhookDispatchEngineExtension.verify_consumer_webhook`, `LoomWebhookDispatchEngineConfig`, `WebhookSubStatus`, `loom_wbh_pl::pace_per_sub_token_bucket_breaker`, `loom_wbh_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 8 | **Automated Subscription Auto-Disable & Owner Notification on Prolonged Failure** | Suspending Consumed Endpoints Exceeding Consecutive Failure Thresholds While Preserving Missed Event Cursors | `LoomWebhookDispatchEngine.register_subscription`, `WebhookDispatchEngineExtension.on_auto_disable_notify`, `LoomWebhookDispatchEngineConfig`, `WebhookSubStatus`, `loom_wbh_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 9 | **Secret Lifecycle Management With Grace Overlap During Rotation** | Supporting Seamless Cutover When Consumers Request Webhook Signing-Secret Rotations | `LoomWebhookDispatchEngine.register_subscription`, `LoomWebhookDispatchEngine.dispatch_with_pacing`, `LoomWebhookDispatchEngine.rotate_signing_secret_overlap`, `WebhookDispatchEngineExtension.verify_consumer_webhook`, `loom_wbh_fsm`, `$state_wbh_redriving_cursor` | `ASYNC` (`$tier5_storage`) |
| 10 | **Strict Outbound Timeout & Response-Size Caps** | Refusing Slow-Loris Connections and Unbounded Consumer Response Bodies Inside Worker Dispatch Pools | `LoomWebhookDispatchEngine.dispatch_with_pacing`, `LoomWebhookDispatchEngine.redrive_dlq_cursor_range`, `WebhookDispatchEngineExtension.verify_consumer_webhook`, `LoomWebhookDispatchEngineTelemetry`, `loom_wbh_pl::sign_canonical_ts_and_id_envelope`, `loom_wbh_ppl::track_dispatch_lag_seconds` | `ASYNC` (`$tier5_storage`) |
| 11 | **Dead-Letter Re-Drive & Cursor Rewind Controls** | Enabling Authenticated Subscribers or Admins to Replay Missed Event Ranges Cleanly After Consumer Maintenance | `LoomWebhookDispatchEngine.redrive_dlq_cursor_range`, `WebhookDispatchEngineExtension.verify_consumer_webhook`, `WebhookDispatchEngineExtension.on_auto_disable_notify`, `@LoomWebhookDispatchEngineAttr`, `loom_wbh_validate_spec` | `ASYNC` (`$tier5_storage`) |
| 12 | **Webhook Dispatcher Telemetry** | Deliveries/Sec by Status Class, Circuit-Open Subscriptions, SSRF Blocks, Dispatch Lag Seconds, and DLQ Event Count | `LoomWebhookDispatchEngine.register_subscription`, `LoomWebhookDispatchEngine.dispatch_with_pacing`, `WebhookDispatchEngineExtension.verify_target_no_ssrf`, `WebhookDispatchEngineExtension.verify_consumer_webhook`, `LoomWebhookDispatchEngineTelemetry`, `loom_wbh_pl::record_ledger_and_preserve_cursor` | `ASYNC` / `SYNC-GATE` (`$tier5_storage`) |

### 9.6.2 Vetra Standard Library Utilities (`$std::loom::webhook`)

```vetra
$mod <- "$std::loom::webhook";

$enum: WebhookSigAlg : u16 {
    HMACSHA256TIMESTAMPED = 0,
    ED25519DETACHEDENVELOPE = 1,
    DUALKEYROTATIONOVERLAP = 2
};

$enum: WebhookSubStatus : u16 {
    ACTIVEDELIVERING = 0,
    CIRCUITTRIPPEDBACKOFF = 1,
    AUTODISABLEDFAILED = 2,
    DRYRUNTESTING = 3
};

// Typed configuration blueprint for LoomWebhookDispatchEngine (pinned in $tier5_storage)
$struct: LoomWebhookDispatchEngineConfig {
    WebhookSigAlg mode;
    WebhookSubStatus policy;
    WebhookSigAlg sig_alg; // Signing scheme for canonical envelopes
    WebhookSubStatus sub_status; // Subscription breaker & disable state
    bool block_ssrf_rfc1918_loopback; // Deny private, link-local & overlay targets
    u64 replay_skew_window_ms; // Max clock skew & event ID dedup window
    Duration default_deadline_ms;
    u64 max_inflight_permits;
    bool strict_fencing_enabled;
};

// Linear correlation lease, fencing token & completion ticket for LoomWebhookDispatchEngine
$struct: LoomWebhookDispatchEngineTicket {
    u128 correlation_id;
    u64 fencing_epoch;
    u64 lease_expiry_unix_ns;
    bytes[32] idempotency_digest;
    SpanId trace_parent;
};

// Zero-allocation ring-buffered metrics & SLO counters ($tier5_storage / $tier0_cache atomic slice)
$struct: LoomWebhookDispatchEngineTelemetry {
    AtomicU64 ops_submitted;
    AtomicU64 ops_succeeded;
    AtomicU64 ops_failed;
    AtomicU64 backpressure_stalls;
    AtomicU64 p99_latency_us;
    AtomicU64 current_epoch;
    bytes[8] crc32c_tag;
};

$struct: $state_wbh_active {
    u64 sent_count;
    f64 rps;
};
$struct: $state_wbh_retrying_backoff {
    u32 attempt;
    i64 next_retry_ms;
};
$struct: $state_wbh_disabled_preserving_cursor {
    u64 missed_cursor_seq;
};
$struct: $state_wbh_redriving_cursor {
    u64 replay_seq;
};
$struct: $state_wbh_secret_rotating {
    bool dual_keys_active;
};

$sig: loom_wbh_sig {
    u64 seq_no;
    u16 reason_code;
    bool urgent_drain;
};

// Composable policy/storage/transport hook trait for LoomWebhookDispatchEngine
$trait: WebhookDispatchEngineExtension {
    // Reject RFC-1918/127.0.0.1/169.254/overlay IPs
    $fn: verify_target_no_ssrf(str url, $list[u128] resolved_ips) -> Result[bool, LoomError];
    // SDK helper checking sig + skew + dedup
    $fn: verify_consumer_webhook(Bytes hdr_sig, i64 ts, Bytes id, Bytes body) -> Result[bool, LoomError];
    // Preserve missed cursor & alert owner
    $async $fn: on_auto_disable_notify(u64 sub_id, u32 fail_streak, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[void, LoomError]];
};

// Primary stdlib orchestrable component implementing 12 capability pillars
$class: "LoomWebhookDispatchEngine" {
    $field: LoomWebhookDispatchEngineConfig config;
    $field: LoomWebhookDispatchEngineTelemetry metrics;
    $field: $state_wbh_active fsm_state;
    $field: u64 active_epoch;
    $field: Option[Box[WebhookDispatchEngineExtension]] extension;

    // Construct & pre-warm arenas ($tier5_storage); COMPUTE validation prior to network I/O
    $fn: new(LoomWebhookDispatchEngineConfig cfg, Option[Box[WebhookDispatchEngineExtension]] ext) -> Result[LoomWebhookDispatchEngine, LoomError] {
        $cslf.config = loom_wbh_validate_spec(cfg)?;
        $cslf.extension = ext;
        $cslf.active_epoch = 1;
        $ret Ok($cslf);
    };

    // [ASYNC] Check SSRF safety + dual rotation secrets
    $async $fn: register_subscription(WebhookSubSpec spec, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u64, LoomError]];
    // [ASYNC] Sign header -> check breaker -> HTTP POST bounded
    $async $fn: dispatch_with_pacing(u64 sub_id, Bytes event_json, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[DeliveryLedgerRow, LoomError]];
    // [ASYNC] Sign with dual active keys during transition window
    $async $fn: rotate_signing_secret_overlap(u64 sub_id, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[Bytes, LoomError]];
    // [ASYNC] Safe dry-run or replay after consumer outage
    $async $fn: redrive_dlq_cursor_range(u64 sub_id, u64 from_seq, bool dry_run, Option[Deadline] deadline, Option[CancelToken] cancel) -> $handle[Result[u32, LoomError]];

    // [COMPUTE] Snapshot zero-copy telemetry counters without blocking workers
    $fn: telemetry() -> LoomWebhookDispatchEngineTelemetry { $ret $cslf.metrics; };
};

// [COMPUTE] Pure deterministic invariant & configuration validator for LoomWebhookDispatchEngineConfig
$fn: loom_wbh_validate_spec(LoomWebhookDispatchEngineConfig cfg) -> Result[LoomWebhookDispatchEngineConfig, LoomError] {
    $if (cfg.max_inflight_permits == 0) { $ret Err(LoomError::ERR_LOOM_INVALID_CONFIG); };
    $ret Ok(cfg);
};

// [COMPUTE] Pure routing / placement affinity explainer for observability
$fn: loom_wbh_route_hint(LoomWebhookDispatchEngineConfig cfg, LoomWebhookDispatchEngineTicket ticket) -> str {
    $ret $fmt("loom.wbh.epoch={}:corr={}", ticket.fencing_epoch, ticket.correlation_id);
};

// Declarative aspect wrapper enforcing deadline, fencing, audit & backpressure around user targets
$dec: "LoomWebhookDispatchEngineAttr"(
    WebhookSubStatus policy = WebhookSubStatus::ACTIVEDELIVERING,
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
        $ctx.emit_error_metric(LoomError::ERR_LOOM_WBH_FAULT);
        $ret $err;
    };
    $on_transition($from_state, $to_state) {
        $ctx.record_fsm_edge($from_state, $to_state);
    };
};

// Strict E4001 compile-time-verified finite state machine
$stmac: (
    $name <- "loom_wbh_fsm";
    $model <- finite-state-machines;
    $states: [ $struct:$state_wbh_active, $struct:$state_wbh_retrying_backoff, $struct:$state_wbh_disabled_preserving_cursor, $struct:$state_wbh_redriving_cursor, $struct:$state_wbh_secret_rotating ];
    $init: $struct:$state_wbh_active;
    $transitions: [
        $transition: (from: $state_wbh_active, to: $state_wbh_retrying_backoff, on: ssrf_or_timeout_err);
        $transition: (from: $state_wbh_retrying_backoff, to: $state_wbh_disabled_preserving_cursor, on: breaker_threshold_hit);
        $transition: (from: $state_wbh_disabled_preserving_cursor, to: $state_wbh_redriving_cursor, on: owner_re_enabled);
        $transition: (from: $state_wbh_redriving_cursor, to: $state_wbh_active, on: caught_up);
        $transition: (from: $state_wbh_secret_rotating, to: $state_wbh_active, on: grace_elapsed);
    ];
);

// Bounded serial execution pipeline with explicit backpressure $latch & $sig preemption
$pl: (
    $name <- "loom_wbh_pl";
    $threading <- "SISE";
    $rob <- 64;
    $latch: loom_wbh_latch;
    $stage: enforce_ssrf_private_ip_blocklist;
    $stage: sign_canonical_ts_and_id_envelope;
    $stage: pace_per_sub_token_bucket_breaker;
    $stage: record_ledger_and_preserve_cursor;
    $route <- enforce_ssrf_private_ip_blocklist |> sign_canonical_ts_and_id_envelope |> pace_per_sub_token_bucket_breaker |> record_ledger_and_preserve_cursor;
    $on_sig(loom_wbh_sig) -> checkpoint_and_quiesce;
);

// Work-stealing parallel fanout pipeline with deterministic scatter-gather barrier
$ppl: (
    $name <- "loom_wbh_ppl";
    $schedule <- "adaptive";
    $fanout <- [ track_dispatch_lag_seconds, monitor_ssrf_block_attempts, audit_dlq_redrive_volumes ];
    $join <- WaitAllQuorum;
    $route <- track_dispatch_lag_seconds ||> monitor_ssrf_block_attempts ||> audit_dlq_redrive_volumes;
);
```


## Container adapters

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `message` | `loom_messaging_container_message_encode` / `_decode` | topic (text), key (bytes), payload (bytes), sequence (uint), attempt (uint) |
| `webhook_delivery` | `loom_messaging_container_webhook_delivery_encode` / `_decode` | url (text), event (text), body (bytes), timestamp (uint), attempt (uint) |
| `mail_envelope` | `loom_messaging_container_mail_envelope_encode` / `_decode` | sender (text), recipient (text), subject (text), body (bytes) |
