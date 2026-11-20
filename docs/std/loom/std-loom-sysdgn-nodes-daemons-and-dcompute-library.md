# Vetra Standard Library: `$std::sysdesign::nodes`, `::fabric`, `::dcompute`, `::process`, & `::sim_pipeline`

> **Package:** `$std::sysdesign::{nodes, fabric, dcompute, process, sim_pipeline}`  
> **Parent Umbrella:** [std-loom-sysdgn-library.md](file:///root/projects/Vetra/docs/std/loom/std-loom-sysdgn-library.md)  
> **Backing Engines:** `SwarmFabricEngine` (`0xFB00`), `DComputeEngine` (`0xFB01`), `SystemDesignMeshEngine` (`0xFB02`), `SwarmProcessControlEngine` (`0xFB03`)  
> **Conventions Enforced:** `$struct` + `$impl` + `$cls` composition (`Rule R3-1`: implicit `$cslf` receiver, zero explicit `self` parameters), square-bracket arrays (`Arr[dtype:size]`) and generics (`Type[T]`), 6-tier `$vmem`, Hyper-Async (`COMPUTE` / `ASYNC` / `SYNC-GATE`), and 12-component `$stmac` v2.

---

## 1. Hub Node Roles (All 40 Roles) & Daemon Specifications (`$std::sysdesign::nodes`)

### 1.1 Canonical 40 Hub Node Role Enumeration & Daemon Binding

```vetra
$enum: HubNodeRole : uint8 {
    // Control & Placement (6)
    ROLE_ORCHESTRATOR = 1;  ROLE_DIRECTORY   = 2;  ROLE_RECONCILER  = 3;
    ROLE_SCHEDULER    = 4;  ROLE_OPERATIONS  = 5;  ROLE_WITNESS     = 6;
    // Compute & AI Execution (7)
    ROLE_WORKER       = 7;  ROLE_COMPUTE     = 8;  ROLE_BUILDER     = 9;
    ROLE_APP          = 10; ROLE_AGENTS      = 11; ROLE_INFERENCE   = 12; ROLE_DEVICES = 13;
    // Network Edge & Connectivity (7)
    ROLE_EDGE         = 14; ROLE_EGRESS      = 15; ROLE_RELAY       = 16;
    ROLE_CDN          = 17; ROLE_DNS         = 18; ROLE_ORACLE      = 19; ROLE_CLIENT  = 20;
    // Security, Identity & Compliance (6)
    ROLE_IDENTITY     = 21; ROLE_KMS         = 22; ROLE_VAULT       = 23;
    ROLE_BASTION      = 24; ROLE_AUDIT       = 25; ROLE_DECOY       = 26;
    // State, Messaging & Catalog (7)
    ROLE_STORAGE      = 27; ROLE_CACHE       = 28; ROLE_BROKER      = 29;
    ROLE_REGISTRY     = 30; ROLE_RELEASE     = 31; ROLE_SEARCH      = 32; ROLE_STANDBY = 33;
    // Platform, Seed & Operations (7)
    ROLE_TELEMETRY    = 34; ROLE_TIME        = 35; ROLE_SEED        = 36;
    ROLE_SERVICES     = 37; ROLE_INVENTORY   = 38; ROLE_CLOUD       = 39; ROLE_BILLING = 40;
}

@vmem($tier1_ram)
$struct: HubNodeDescriptorData {
    $pub: node_id         : $str; // NODE-ID (UUIDv7)
    $pub: role            : HubNodeRole;
    $pub: short_name      : $str; // Canonical name ("Edge", "Oracle", "Broker", ...)
    $pub: spiffe_uri      : $str; // spiffe://<swarm>/node/<id>/<role>
    $pub: wg0_ip          : $str; // WireGuard wg0 :7443 overlay IP
    $pub: role_daemon     : $str; // e.g., "swarm-orchestratord", "swarm-workerd", "swarm-cdnd", ...
    $pub: mesh_daemon     : $str; // "swarm-mesh-agentd" (universal)
    $pub: operator_daemon : $str; // "swarm-operator-agentd" (universal)
    $pub: sentinel_bridges : $vec[$str]; // e.g., ["sendbd-pg", "snetd", "senvpud"]
}

$impl: HubNodeDescriptorData {
    @vmem($tier0_cache)
    COMPUTE $fn resolve_default_port() -> uint16 {
        $if $cslf.role == HubNodeRole.ROLE_IDENTITY  { $ret 8443; }
        $if $cslf.role == HubNodeRole.ROLE_KMS       { $ret 8200; }
        $if $cslf.role == HubNodeRole.ROLE_TELEMETRY { $ret 9464; }
        $if $cslf.role == HubNodeRole.ROLE_CDN       { $ret 8444; }
        $if $cslf.role == HubNodeRole.ROLE_EDGE      { $ret 9443; }
        $ret 7443; // Default WireGuard wg0 mTLS gRPC port
    };

    ASYNC $fn reconcile_host_daemons() -> $handle[$res[bool, uint32]] {
        // Verifies swarm-mesh-agentd + swarm-operator-agentd + role_daemon + sentinel_bridges
        $ret $async_ready($ok($cslf.mesh_daemon == "swarm-mesh-agentd" &&
                              $cslf.operator_daemon == "swarm-operator-agentd" &&
                              $cslf.role_daemon != ""));
    };
}

$cls: HubNodeDescriptor {
    $compose: [HubNodeDescriptorData];
}
```

### 1.2 Complete Role-to-Daemon Mapping Registry

- **Core Control & Mesh:** `swarm-orchestratord` (`Orchestrator`), `swarm-operatord` (`Operations`), `swarm-witnessd` (`Witness`), `swarm-seedd` (`Seed`), `swarm-managerd` (`Scheduler`), `swarm-process-defd` / `swarm-process-rund` / `swarm-process-eventd` / `swarm-process-humand` (`PROCESS-LAYER`).
- **Execution & Build:** `swarm-workerd` (`Worker`/`Compute`), `swarm-builderd` (`Builder`/`Release`), `swarm-runtimed` (`App`), `swarm-agentd` (`Agents`), `swarm-modeld` (`Inference`), `swarm-devbridged` (`Devices`).
- **Network, Proxy & Edge:** `swarm-ingress-xd` (`Edge`), `swarm-egress-policyd` (`Egress` + `snatd`), `swarm-derp-relayd` (`Relay`), `swarm-cdnd` (`CDN`), `swarm-registrard` (`DNS`), `swarm-oracled` (`Oracle`).
- **Security & Access:** `swarm-bastiond` (`Bastion` + `ssshd`/`ssessd`/`sshwire`), `swarm-authd` (`Identity` + `sentineld`/`senauthd`), `swarm-enclaved` (`KMS`/`Vault`), `swarm-decoyd` (`Decoy`).
- **Storage, Search & Telemetry:** `swarm-storaged` (`Storage` + `sendbd-pg`/`sfsd`/`sfmsd`), `swarm-backupd` (`Standby`), `swarm-cache-invalidator` (`Cache` + `sendbd-redis`), `swarm-artifactd` (`Registry`), `swarm-telemetryd` (`Telemetry` + `senbilld`), `swarm-messagequeue-bridge` (`Broker` + `senbrd-any`/`senbrd-kafka`/`sendbd-avro`), `swarm-chronyd` (`Time`), `swarm-searchd` (`Search`).

---

## 2. Dual Orchestrator Control Planes (`$std::sysdesign::process`)

```vetra
@vmem($tier1_ram)
$struct: ProcessControlPlaneData {
    $pub: pg_schema           : $str; // "process" (189 tables) + "process_link" (6 tables)
    $pub: pg_role             : $str; // "process_rw"
    $pub: redis_key_prefix    : $str; // "mp:proc:*"
    $pub: redis_stream_fmt    : $str; // "mp:proc:queue:{shard}"
    $pub: mongo_mirror_coll   : $str; // "process_layer.workflow_def" / "workflow_run" (TTL 90d)
    $pub: leader_epoch        : uint64;
    $pub: closed_enum_count   : uint8; // 19 closed enums
}

$impl: ProcessControlPlaneData {
    // Dispatches Redis Lua claim_step.lua with PG18 SKIP LOCKED fallback (FR-099) & optimistic version fence (FR-088)
    @vmem($tier1_ram)
    ASYNC $fn claim_node_execution(
        execution_id     : $str,
        def_version_id   : $str,
        expected_version : uint64,
        attempt_number   : uint32,
        tenant_scope     : ScopeKind
    ) -> $handle[$res[uint64, uint32]] {
        $if def_version_id == "" { $ret $async_ready($err(0x00F0_0002)); } // ERR_RUN_ORPHAN (FR-086)
        $if tenant_scope == ScopeKind.SCOPE_NEUTRAL { $ret $async_ready($err(0x00F0_0003)); } // ERR_CROSS_TENANT
        $ret $async_ready($ok(expected_version + 1));
    };

    SYNC-GATE $fn append_state_history(execution_id : $str, seq : uint64, next_state : $str) -> $res[uint64, uint32] {
        // UNIQUE(execution_id, sequence) invariant (FR-089)
        $ret $ok(seq + 1);
    };
}

$cls: ProcessControlPlane {
    $compose: [ProcessControlPlaneData];
}
```

---

## 3. Swarm Fabric (`swarm.common.v1`) & 9×9 Pairwise Interaction (`$std::sysdesign::fabric`)

```vetra
$enum: EntityClass9 : uint8 {
    ENT_AGENT       = 1; ENT_DATA        = 2; ENT_STORE    = 3;
    ENT_ENDPOINT    = 4; ENT_NODE        = 5; ENT_DISTRIBUTED = 6;
    ENT_WORKFLOW    = 7; ENT_PIPELINE    = 8; ENT_MODEL    = 9;
}

@vmem($tier0_cache)
$struct: FabricFrameCodecData {
    $pub: magic_sw       : Arr[uint8:2]; // [0x53, 0x57]
    $pub: version        : uint8;        // 0x01
    $pub: flags          : uint8;        // ZSTD/LZ4/SIGNED/PRIORITY/FIN/RST/ACK/EXT
    $pub: hop_limit      : uint8;        // default 16
    $pub: max_drift_ms   : uint64;       // DEFAULT_MAX_DRIFT_MS = 500
    $pub: replay_skew_s  : int64;        // +/- 30s
    $pub: hlc_wall_ms    : uint64;
    $pub: hlc_logical    : uint32;
    $pub: hlc_node_hash  : uint32;
}

$impl: FabricFrameCodecData {
    @vmem($tier0_cache)
    COMPUTE $fn encode_10byte_header(hdr_len : uint16, body_len : uint32) -> Arr[uint8:10] {
        $let out : Arr[uint8:10] = [0; 10];
        out[0] = $cslf.magic_sw[0];
        out[1] = $cslf.magic_sw[1];
        out[2] = $cslf.version;
        out[3] = $cslf.flags;
        out[4] = ((hdr_len >> 8) & 0xFF) : uint8;
        out[5] = (hdr_len & 0xFF) : uint8;
        out[6] = ((body_len >> 24) & 0xFF) : uint8;
        out[7] = ((body_len >> 16) & 0xFF) : uint8;
        out[8] = ((body_len >> 8)  & 0xFF) : uint8;
        out[9] = (body_len & 0xFF) : uint8;
        $ret out;
    };

    COMPUTE $fn check_hlc_and_replay(remote_wall_ms : uint64, local_wall_ms : uint64) -> $res[bool, uint32] {
        $let delta : int64 = (remote_wall_ms : int64) - (local_wall_ms : int64);
        $if delta > ($cslf.replay_skew_s * 1000) || delta < -($cslf.replay_skew_s * 1000) {
            $ret $err(0x00F0_0006); // ERR_REPLAY_SKEW
        }
        $ret $ok(true);
    };
}

$cls: FabricFrameCodec {
    $compose: [FabricFrameCodecData];
}

// -----------------------------------------------------------------------------

@vmem($tier1_ram)
$struct: PairwiseInteractionSpecData {
    $pub: interaction_type    : $str;         // "<src>-><dst>" across all 9x9 pairs
    $pub: source              : EntityClass9; // agent..model
    $pub: destination         : EntityClass9; // agent..model
    $pub: direction           : $str;         // "UNI" | "BI"
    $pub: transport_protocol  : $str;         // "QUIC/7700" | "gRPC-WG/7443" | "UDS/hub-ipc" | "SHM-memfd"
    $pub: execution_engine    : $str;         // "agent.Runtime" | "flow.Engine" | "pipe.Manager" | "dcompute.Scheduler" | "model.Registry"
    $pub: async_support       : bool;
    $pub: sync_support        : bool;
    $pub: parallel_support    : bool;
    $pub: concurrent_support  : bool;
    $pub: distributed_support : bool;
    $pub: threading_model     : $str;
}

$impl: PairwiseInteractionSpecData {
    COMPUTE $fn is_valid_edge() -> bool {
        $ret ($cslf.async_support || $cslf.sync_support) && $cslf.transport_protocol != "";
    };
}

$cls: PairwiseInteractionSpec {
    $compose: [PairwiseInteractionSpecData];
}
```

---

## 4. Distributed Compute (`dcompute.v1`) & All 14 Messages (`$std::sysdesign::dcompute`)

```vetra
$enum: DComputeMsgType : uint8 {
    MSG_01_SUBMIT          = 1;  // 01-submit (TaskSubmit)
    MSG_02_ACK             = 2;  // 02-ack (TaskAck)
    MSG_03_HEARTBEAT       = 3;  // 03-heartbeat (LeaseHeartbeat)
    MSG_04_CHECKPOINT      = 4;  // 04-checkpoint (CheckpointCommit)
    MSG_05_HANDOFF_PROPOSE = 5;  // 05-handoff-propose (HandoffPropose)
    MSG_06_HANDOFF_READY   = 6;  // 06-handoff-ready (HandoffReady)
    MSG_07_HANDOFF_COMMIT  = 7;  // 07-handoff-commit (HandoffCommit)
    MSG_08_RESULT          = 8;  // 08-result (TaskResult)
    MSG_09_ERROR           = 9;  // 09-error (TaskError)
    MSG_10_CANCEL          = 10; // 10-cancel (TaskCancel)
    MSG_11_LEASE_CLAIM     = 11; // 11-lease-claim (LeaseClaim)
    MSG_12_LEASE_VOTE      = 12; // 12-lease-vote (LeaseVote)
    MSG_13_HANDSHAKE       = 13; // 13-handshake (NodeHandshake)
    MSG_14_NODE_STATUS     = 14; // 14-node-status (NodeStatus)
}

$enum: LeaseAuthorityMode : uint8 {
    LEASE_AUTH_CENTRAL    = 1;
    LEASE_AUTH_SHARD_RAFT = 2;
    LEASE_AUTH_QUORUM     = 3; // SWIM + HRW electorate
}

$enum: HandoffKind : uint8 {
    HANDOFF_PLANNED = 1;
    HANDOFF_FAILURE = 2;
    HANDOFF_STEAL   = 3;
    HANDOFF_GANG    = 4;
}

@vmem($tier2_vram)
$struct: FatBinaryBundleData {
    $pub: task_id      : $str;
    $pub: targets      : $vec[$str]; // "wasm32-wasi", "python-wheel", "container-oci", "llvm-bitcode", "native-elf-x86_64", "native-elf-aarch64", "cuda-ptx", "rocm-hsaco"
    $pub: jcs_sha256   : Arr[uint8:32];
    $pub: ed25519_sig  : Arr[uint8:64];
}

$impl: FatBinaryBundleData {
    COMPUTE $fn supports_target(target_triple : $str) -> bool {
        $for t $in $cslf.targets {
            $if t == target_triple { $ret true; }
        }
        $ret false;
    };
}

$cls: FatBinaryBundle {
    $compose: [FatBinaryBundleData];
}

// -----------------------------------------------------------------------------

@vmem($tier1_ram)
$struct: DComputeCoordinatorData {
    $pub: lease_mode       : LeaseAuthorityMode;
    $pub: current_epoch    : uint64;
    $pub: criu_enabled     : bool;
    $pub: cuda_ckpt_enabled : bool; // cuda-checkpoint for GPU state
}

$impl: DComputeCoordinatorData {
    @vmem($tier1_ram)
    ASYNC $fn execute_four_way_handoff(
        kind          : HandoffKind,
        src_node      : $str,
        dst_node      : $str,
        incoming_epoch : uint64
    ) -> $handle[$res[uint64, uint32]] {
        $if incoming_epoch < $cslf.current_epoch {
            $ret $async_ready($err(0x00F0_0004)); // ERR_FENCED_EPOCH
        }
        $cslf.current_epoch = incoming_epoch + 1;
        $ret $async_ready($ok($cslf.current_epoch));
    };

    SYNC-GATE $fn build_wire_message(msg_type : DComputeMsgType, task_id : $str) -> $res[uint8, uint32] {
        $if task_id == "" { $ret $err(0x00F0_0005); }
        $ret $ok(msg_type : uint8);
    };
}

$cls: DComputeCoordinator {
    $compose: [DComputeCoordinatorData];
}
```

---

## 5. Polyglot `hub-ipc`, `swarm-templates`, `.shs` Simulation & `.sscl` Pipeline Builders (`$std::sysdesign::sim_pipeline`)

```vetra
@vmem($tier4_cxl)
$struct: HubIpcClientData {
    $pub: uds_path      : $str;   // "/run/swarm/hub-ipc.sock"
    $pub: memfd_bytes   : uint64; // Zero-copy memfd arena across Rust/Go/Python lanes
}

$impl: HubIpcClientData {
    ASYNC $fn zero_copy_pass_fd(plane_tag : $str, offset : uint64, len : uint64) -> $handle[$res[uint64, uint32]] {
        $ret $async_ready($ok(offset + len));
    };
}

$cls: HubIpcClient { $compose: [HubIpcClientData]; }

// -----------------------------------------------------------------------------

@vmem($tier1_ram)
$struct: SwarmTemplateEngineData {
    $pub: askama_hot_path : bool; // compile-time typed Rust templates
    $pub: tera_runtime_ok : bool; // runtime operator/config templates
}

$impl: SwarmTemplateEngineData {
    COMPUTE $fn render_config(template_name : $str, is_hot_path : bool) -> $str {
        $if is_hot_path && $cslf.askama_hot_path { $ret "ASKAMA:" + template_name; }
        $ret "TERA:" + template_name;
    };
}

$cls: SwarmTemplateEngine { $compose: [SwarmTemplateEngineData]; }

// -----------------------------------------------------------------------------

// Compiles & executes .shs simulation files ([META], [ TOPOLOGY ], [ SCENARIO ], [ FAILURE_SCHEDULE ], [ ASSERTIONS ])
@vmem($tier1_ram)
$struct: SwarmSimulationRunnerData {
    $pub: sim_meta         : $str;
    $pub: topology_nodes   : $vec[HubNodeRole];
    $pub: scenarios        : $vec[$str];
    $pub: failure_schedule : $vec[$str];
    $pub: assertions       : $vec[$str];
}

$impl: SwarmSimulationRunnerData {
    @vmem($tier1_ram)
    ASYNC $fn run_shs_simulation() -> $handle[$res[bool, uint32]] {
        $let ok_all : bool = $cslf.sim_meta != "" &&
                             $cslf.topology_nodes.len() > 0 &&
                             $cslf.assertions.len() > 0;
        $ret $async_ready($ok(ok_all));
    };
}

$cls: SwarmSimulationRunner { $compose: [SwarmSimulationRunnerData]; }

// -----------------------------------------------------------------------------

// Compiles & executes .sscl pipeline files ([ PIPELINE ], [ STAGES ], [ ARTIFACT_FLOW ], [ GATES ], [ ROLLBACK ])
@vmem($tier1_ram)
$struct: SwarmPipelineCompilerData {
    $pub: pipeline_name : $str;
    $pub: stages        : $vec[$str];
    $pub: artifact_flow : $vec[$str];
    $pub: gates         : $vec[$str];
    $pub: rollback_plan : $vec[$str];
}

$impl: SwarmPipelineCompilerData {
    @vmem($tier1_ram)
    ASYNC $fn compile_and_execute_sscl() -> $handle[$res[bool, uint32]] {
        $let ok_pipe : bool = $cslf.pipeline_name != "" &&
                              $cslf.stages.len() > 0 &&
                              $cslf.rollback_plan.len() > 0;
        $ret $async_ready($ok(ok_pipe));
    };
}

$cls: SwarmPipelineCompiler { $compose: [SwarmPipelineCompilerData]; }
```

---

## 6. Package `$export` Surface

```vetra
$export:: {
    $classes: [
        HubNodeDescriptor, ProcessControlPlane, FabricFrameCodec, PairwiseInteractionSpec,
        FatBinaryBundle, DComputeCoordinator, HubIpcClient, SwarmTemplateEngine,
        SwarmSimulationRunner, SwarmPipelineCompiler
    ];
    $enums: [HubNodeRole, EntityClass9, DComputeMsgType, LeaseAuthorityMode, HandoffKind];
}
```


## Container adapters

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses `ERR_VALUE_CONTAINER_*`; seal or encrypt the written bytes with `seal_value` / `encrypt_value` of `secure_transport`. The 10 byte `sd_frame_write` header stays the external frame format.

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `sysdgn_frame` | `sysdgn_container_frame_encode` / `_decode` | flags (uint, at most 255), header (bytes, at most 65535), body (bytes) |
| `sysdgn_dc_message` | `sysdgn_container_dc_message_encode` / `_decode` | message code (uint, 1 to 14), lease epoch (uint), hop count (uint), timestamp in milliseconds (uint), payload (bytes) |
