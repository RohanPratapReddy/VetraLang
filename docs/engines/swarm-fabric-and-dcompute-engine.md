# Vetra Swarm Fabric (`swarm.common.v1`) & Distributed Compute (`dcompute.v1`) Execution Engines

> **Scope:** Authoritative engine runtime specification for the 7-layer **Swarm Fabric** (`swarm.common.v1`, `SwarmFabricEngine`, `0xFB00`), the **9×9 Pairwise Interaction Matrix** across all system entities (`agent`, `data`, `store`, `endpoint`, `node`, `distributed`, `workflow`, `pipeline`, `model`), polyglot **`hub-ipc`** / **`swarm-codec`** / **`swarm-payload`** / **`swarm-templates`**, and the **Distributed Compute** (`dcompute.v1`, `DComputeEngine`, `0xFB01`) fat-binary execution, epoch-fenced leases, 4-way handoff (`CRIU` + `cuda-checkpoint`), and 14-message wire protocol.
> **Vetra Compliance:** Phase-0 engine dunders (`__xxx__`) are restricted strictly to top-level pre-AST engine declarations; internal kernel symbols use `$_..._$`, `$_`, and `_$`. Methods use implicit `$cslf` (`Rule R3-1`), square-bracket generics/arrays (`Arr[dtype:size]`, `Type[T]`), 6-tier `$vmem`, Hyper-Async (`COMPUTE` / `ASYNC` / `SYNC-GATE`), and 12-component `$stmac` v2 (`$state:: $struct: { ... };` + `* -> *`).

---

## 1. Engine Identity & Top-Level Phase-0 Declarations

### 1.1 `SwarmFabricEngine` (`0xFB00`)

```vetra
$engine:: SwarmFabricEngine {
    __engine_id__        : uint16 = 0xFB00;
    __engine_version__   : Arr[uint8:3] = [1, 0, 0];
    __hardware_targets__ : Arr[$str:6] = ["x86_64", "aarch64", "riscv64", "mcu-cortex-m", "cuda-gpu", "rocm-gpu"];
    __memory_tiers__     : Arr[$vmem_tier:6] = [
        $tier0_cache, $tier1_ram, $tier2_vram,
        $tier3_nvme, $tier4_cxl, $tier5_storage
    ];

    $prv: $_fabric_magic_$       : Arr[uint8:2] = [0x53, 0x57]; // "SW"
    $prv: $_fabric_proto_ver_$   : uint8  = 0x01;
    $prv: $_default_hop_limit_$  : uint8  = 16;
    $prv: $_hlc_max_drift_ms_$   : uint64 = 500;                  // DEFAULT_MAX_DRIFT_MS
    $prv: $_replay_skew_sec_$    : int64  = 30;                   // +/- 30s envelope replay window
    $prv: $_dedup_capacity_$     : uint64 = 1048576;              // DedupWindow capacity
    $prv: $_quic_udp_port_$      : uint16 = 7700;
    $prv: $_wg_hub_grpc_port_$   : uint16 = 7443;
    $prv: $_etcd_port_$          : uint16 = 23790;
    $prv: $_auth_port_$          : uint16 = 8443;
    $prv: $_kms_port_$           : uint16 = 8200;
    $prv: $_telemetry_port_$     : uint16 = 9464;

    __init_engine__ :: $fn() -> $res[bool, uint32] {
        $_init_codec_jcs_and_hpke_$();
        $_init_l1_transport_listeners_$();
        $_init_l2_mtls_and_biscuit_verifier_$();
        $_init_l4_hlc_and_dedup_window_$();
        $_init_hub_ipcd_memfd_arena_$();
        $ret $ok(true);
    };

    __shutdown_engine__ :: $fn() -> $res[bool, uint32] {
        $_drain_l6_credit_streams_$();
        $_flush_l3_frame_queues_$();
        $_unmap_hub_ipcd_memfd_arena_$();
        $ret $ok(true);
    };

    __dispatch_kernel__ :: $fn(
        op_code : uint16,
        frame_ptr : $ptr[uint8],
        tier_hint : $vmem_tier
    ) -> $handle[$res[uint64, uint32]] {
        $ret $_dispatch_fabric_l1_l7_pipeline_$(op_code, frame_ptr, tier_hint);
    };
}
```

### 1.2 `DComputeEngine` (`0xFB01`)

```vetra
$engine:: DComputeEngine {
    __engine_id__        : uint16 = 0xFB01;
    __engine_version__   : Arr[uint8:3] = [1, 0, 0];
    __hardware_targets__ : Arr[$str:5] = ["x86_64", "aarch64", "wasm32-wasi", "cuda-gpu", "rocm-gpu"];
    __memory_tiers__     : Arr[$vmem_tier:6] = [
        $tier0_cache, $tier1_ram, $tier2_vram,
        $tier3_nvme, $tier4_cxl, $tier5_storage
    ];

    $prv: $_dcompute_proto_tag_$ : $str = "dcompute.v1";
    $prv: $_default_quorum_f_$   : uint8 = 1;                     // 2f+1 = 3 voters
    $prv: $_lease_ttl_ms_$       : uint64 = 15000;
    $prv: $_heartbeat_ms_$       : uint64 = 3000;
    $prv: $_criu_bin_path_$      : $str = "/usr/sbin/criu";
    $prv: $_cuda_ckpt_bin_$      : $str = "/usr/bin/cuda-checkpoint";

    __init_engine__ :: $fn() -> $res[bool, uint32] {
        $_init_fat_binary_loader_$();
        $_init_epoch_lease_table_$();
        $_init_criu_and_cuda_checkpoint_drivers_$();
        $_init_swim_hrw_electorate_$();
        $ret $ok(true);
    };

    __shutdown_engine__ :: $fn() -> $res[bool, uint32] {
        $_trigger_planned_handoff_all_$();
        $_persist_final_checkpoints_$();
        $ret $ok(true);
    };

    __dispatch_kernel__ :: $fn(
        msg_code : uint8,
        task_ptr : $ptr[uint8],
        tier_hint : $vmem_tier
    ) -> $handle[$res[uint64, uint32]] {
        $ret $_dispatch_dcompute_v1_msg_$(msg_code, task_ptr, tier_hint);
    };
}
```

---

## 2. Swarm Fabric (`swarm.common.v1`) 7-Layer Stack Mechanics

| Layer | Name | Wire / Kernel Mechanisms | Engine Component |
| :--- | :--- | :--- | :--- |
| **L1** | **Transport** | `QUIC/UDP :7700`, `TLS 1.3/TCP :7700`, `WSS :443`, `UDS /run/swarm/swarmd.sock`, `Named Pipe \\.\pipe\swarmd`, `Serial/UART (SLIP/COBS+CRC32C)`, `BLE GATT`, `CoAP/UDP :5683/5684`, `MQTT 5.0 :1883/8883`, `WireGuard wg0 :51820` (hub gRPC `:7443`) | `$_l1_transport_mux_$` |
| **L2** | **Session** | `mTLS 1.3` (`spiffe://<swarm_id>/node/<node_id>/<role>`), OS `SO_PEERCRED` IPC, PSK + `HMAC-SHA256` MCU session, `HPKE` (`X25519-HKDF-SHA256` + `ChaCha20Poly1305`) end-to-end sealed payload | `$_l2_session_guard_$` |
| **L3** | **Framing** | 10-byte binary frame header (`magic 0x53 0x57`, `ver 0x01`, `flags uint8`, `hdr_len uint16`, `body_len uint32`) + Protobuf `Envelope` + payload + optional 64-byte `Ed25519` signature | `$_l3_frame_codec_$` |
| **L4** | **Envelope** | `msg_id` (`UUIDv7` 16B), `corr_id`, `causation_id`, `stream_id`, `seq`, `msg_type`, `src`/`dst` `Address`, `hlc` (`wall_ms`, `logical`, `node_hash`, `max_drift_ms=500`), `deadline_ms`, `hop_limit=16`, `priority`, `content_type`, `schema_uri`, W3C `trace_id`/`span_id`, `Biscuit` token, `headers` | `$_l4_envelope_router_$` |
| **L5** | **Addressing & Discovery** | `node://<swarm>/<node_id>`, `svc://<swarm>/<service>[/<op>]`, `sub://<swarm>/<topic>`, `cell://<swarm>/<cell_id>/<role>`, `local://<endpoint>`; `etcd/Raft :23790` + `SWIM` gossip + `OR-Set CRDT` registry | `$_l5_addr_resolver_$` |
| **L6** | **Interaction Patterns** | `Request/Reply`, `Pub/Sub` (`*`, `>` wildcards), `Durable Streams`, `Work Queues` (`lease + ACK/NACK + DLQ`), `Replicated KV` (`CAS`, `watch`, `TTL`), `Credit Flow Control` (`FlowCredit`) | `$_l6_pattern_sched_$` |
| **L7** | **Services & Polyglot IPC** | `dcompute.v1`, `flow.Engine`, `pipe.Manager`, `agent.Runtime`, `data.Catalog`, `model.Registry`, `fabric.Control`; `hub-ipc` (`/run/swarm/hub-ipc.sock` + `memfd` zero-copy) | `$_l7_service_bus_$` |

### 2.1 L3 10-Byte Frame & L4 Flag Layout

```vetra
// L3 Frame Flag Bits (uint8 bitmask)
// bit 0 (0x01): FLAG_COMPRESSED_ZSTD
// bit 1 (0x02): FLAG_COMPRESSED_LZ4
// bit 2 (0x04): FLAG_SIGNED          -> appends 64B Ed25519 signature over RFC 8785 JCS
// bit 3 (0x08): FLAG_PRIORITY_HIGH
// bit 4 (0x10): FLAG_STREAM_FIN
// bit 5 (0x20): FLAG_STREAM_RST
// bit 6 (0x40): FLAG_ACK_REQ
// bit 7 (0x80): FLAG_EXT_HEADER

@vmem($tier0_cache)
$struct: $_RawFabricHeader_$ {
    $pub: magic    : Arr[uint8:2]; // [0x53, 0x57] ("SW")
    $pub: ver      : uint8;        // 0x01
    $pub: flags    : uint8;
    $pub: hdr_len  : uint16;       // big-endian Envelope protobuf length
    $pub: body_len : uint32;       // big-endian payload length
}

@vmem($tier0_cache)
$struct: $_HlcTimestamp_$ {
    $pub: wall_ms   : uint64;
    $pub: logical   : uint32;
    $pub: node_hash : uint32;
}
```

### 2.2 `swarm-codec`, `swarm-payload`, `swarm-templates`, and `hub-ipc` Kernels

1. **`swarm-codec`:**
   - `jcs::canonicalize` (RFC 8785 deterministic JSON canonicalization prior to `Ed25519` signing/verification).
   - `sig::verify` (Ed25519 verification + ±30s replay skew window check).
   - `pipeline::DedupWindow` (lock-free sliding ring in `$tier0_cache` / `$tier1_ram` rejecting duplicate `msg_id` within `INITIAL_HOPS=16`).
   - `seal::hpke_open` / `seal::hpke_seal` (HPKE `X25519-HKDF-SHA256` + `ChaCha20Poly1305` for E2E sealed payloads passing through untrusted `Relay_Neutral` hops).
2. **`swarm-payload` & `swarm-templates`:**
   - Dual-mode template rendering: compile-time `Askama` typed templates for hot Rust data-plane envelopes, runtime `Tera` templates for operator/policy definitions (`sendbd-redis` config gen, `snetd` `swarm_*` nftables rulesets).
3. **`hub-ipc` / `hub-ipcd`:**
   - Connects Rust daemons (`swarmd`, `swarm-mesh-agentd`, `swarm-node-runtime`), Go workers (`swarm-worker` over `WorkerHostService`), and Python L7 engines (`flow.Engine`, `pipe.Manager`, `agent.Runtime`, `dcompute.Scheduler`, `data.Catalog`, `model.Registry`, `fabric.Control`) via `/run/swarm/hub-ipc.sock` control messages + `memfd_create` shared memory arenas in `$tier1_ram` / `$tier4_cxl` for zero-copy tensor/blob handoff.

---

## 3. The 9×9 Pairwise Interaction Matrix Kernel (`$_l6_matrix_$`)

Every communication edge in `swarm.common.v1` is compiled into a validated descriptor across the **9 architectural entity classes**:
`agent`, `data`, `store`, `endpoint`, `node`, `distributed`, `workflow`, `pipeline`, `model`.

```vetra
$struct: $_PairwiseInteractionKernel_$ {
    $pub: interaction_type    : $str; // e.g., "agent->model", "pipeline->distributed"
    $pub: source_kind         : $str; // one of 9 classes
    $pub: destination_kind    : $str; // one of 9 classes
    $pub: direction           : $str; // "UNI" | "BI" | "FAN_OUT" | "FAN_IN"
    $pub: transport_protocol  : $str; // "QUIC/7700" | "gRPC-WG/7443" | "UDS/hub-ipc" | "SHM-memfd"
    $pub: execution_engine    : $str; // "agent.Runtime" | "flow.Engine" | "pipe.Manager" | "dcompute.Scheduler" | "model.Registry"
    $pub: async_support       : bool;
    $pub: sync_support        : bool;
    $pub: parallel_support    : bool;
    $pub: concurrent_support  : bool;
    $pub: distributed_support : bool;
    $pub: threading_model     : $str; // "ASYNC_REACTOR" | "WORKER_POOL" | "ACTOR_MAILBOX" | "GANG_SIMD"
}
```

| Source \ Dest | `agent` | `data` | `store` | `endpoint` | `node` | `distributed` | `workflow` | `pipeline` | `model` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`agent`** | Actor Handoff | RAG/Catalog Read | Memory Checkpoint | MCP/Tool Call | Node Placement | Task Submit (`dcompute`) | Step Trigger | Stage Emit | Inference Call |
| **`data`** | Context Inject | CDC Transform | Snapshot Write | Stream Push | Shard Rebalance | Partition Scatter | Data Trigger | Batch Feed | Tensor Batch |
| **`store`** | State Restore | Cursor Scan | Async Replicate | Signed URL Serve | Volume Attach | Checkpoint Fetch | Dur. State Load | Artifact Read | Weight Safetensors |
| **`endpoint`** | Ingress Prompt | Query Route | Cache Lookup | Proxy Forward | Health Probe | Remote Dispatch | Webhook Start | Ingest Push | Gateway Proxy |
| **`node`** | Sandbox Spawn | Local NVMe Map | Ceph/PG Client | Socket Bind | SWIM Gossip | Lease Heartbeat | Lease Event | Runner Exec | VPU/GPU Bind |
| **`distributed`** | Result Callback | Shuffle Shard | Checkpoint Commit | Edge Report | Work Steal | Quorum Vote | Fork/Join Sync | Stage Fan-out | Rank AllReduce |
| **`workflow`** | Delegate Task | Param Bind | History Append | Approval Hook | Drain Signal | DAG Task Submit | Subgraph Call | Pipe Launch | Eval Node |
| **`pipeline`** | Agent Stage | ETL Stage | Sink Flush | Webhook Sink | Worker Slot | Parallel Stage | Compensate Trigger | Sub-pipe Chain | Batch Infer |
| **`model`** | Tool/Think Out | Embed Vector | KV/State Pin | Stream Tokens | VRAM/VPU Status | Gang Sync | Eval Metric | Score Emit | Speculative Draft |

---

## 4. Distributed Compute (`dcompute.v1`) Engine Architecture

### 4.1 Fat-Binary Execution, Lease Fencing, & 4-Way Handoff

1. **8 Supported Portable & Fat-Binary Payloads:**
   - `wasm32-wasi`, `python-wheel`, `container-oci`, `llvm-bitcode`, `native-elf-x86_64`, `native-elf-aarch64`, `cuda-ptx`/`cubin`, `rocm-hsaco`.
2. **Dual Lease Authority Modes:**
   - `LEASE_AUTH_CENTRAL` / `LEASE_AUTH_SHARD_RAFT`: etcd/Raft linearizable lease grant keyed by `(task_id, epoch)`.
   - `LEASE_AUTH_QUORUM`: Partition-tolerant decentralized lease election using SWIM membership view + Rendezvous/HRW deterministic top-`(2f+1)` electorate + `LeaseClaim` (`11-lease-claim`) / `LeaseVote` (`12-lease-vote`).
3. **4-Way Checkpointed Handoff (`CRIU` + `cuda-checkpoint`):**
   - `HANDOFF_PLANNED` (graceful node drain / spot preemption)
   - `HANDOFF_FAILURE` (lease expiry / SWIM dead detection)
   - `HANDOFF_STEAL` (idle worker pulls queued/split shard)
   - `HANDOFF_GANG` (coordinated gang migration for multi-rank ML/MPI jobs)

### 4.2 Complete 14 `dcompute.v1` Wire Messages

| Code | Wire File / Message | Plane Direction | Purpose |
| :--- | :--- | :--- | :--- |
| `0x01` | `01-submit` (`TaskSubmit`) | Client/Scheduler -> Worker/Electorate | Submits fat-binary bundle, resource SLA, checkpoint policy |
| `0x02` | `02-ack` (`TaskAck`) | Worker -> Client/Scheduler | Confirms receipt, bound `worker_id`, initial `epoch` |
| `0x03` | `03-heartbeat` (`LeaseHeartbeat`) | Lease Holder -> Electorate/Raft | Renews `(task_id, epoch)` lease TTL (`3000ms` interval) |
| `0x04` | `04-checkpoint` (`CheckpointCommit`) | Worker -> Storage/Electorate | Commits `CRIU`/`cuda-checkpoint`/app delta digest & sequence |
| `0x05` | `05-handoff-propose` (`HandoffPropose`) | Source/Scheduler -> Target Worker | Initiates `PLANNED`/`FAILURE`/`STEAL`/`GANG` transfer |
| `0x06` | `06-handoff-ready` (`HandoffReady`) | Target Worker -> Coordinator | Confirms image pulled & VRAM/RAM staged (`tier2_vram`/`tier1_ram`) |
| `0x07` | `07-handoff-commit` (`HandoffCommit`) | Coordinator -> Old/New Holders | Atomically increments `epoch` (`epoch + 1`), fences old holder |
| `0x08` | `08-result` (`TaskResult`) | Final Holder -> Client/Collector | Returns JCS-signed completion digest & artifact URIs |
| `0x09` | `09-error` (`TaskError`) | Holder -> Client/Scheduler | Reports typed `dcompute` failure, retryability, exit code |
| `0x0A` | `10-cancel` (`TaskCancel`) | Client/Scheduler -> Holder | Terminates task tree cleanly and frees sandbox resources |
| `0x0B` | `11-lease-claim` (`LeaseClaim`) | Candidate -> HRW Electorate | Broadcasts claim for `(task_id, proposed_epoch)` |
| `0x0C` | `12-lease-vote` (`LeaseVote`) | Voter -> Candidate | Grants/denies quorum lease vote (`> floor(N/2)`) |
| `0x0D` | `13-handshake` (`NodeHandshake`) | Peer -> Peer | Exchanges supported targets (`wasm`, `cuda`, `criu`), SPIFFE ID |
| `0x0E` | `14-node-status` (`NodeStatus`) | Node -> SWIM/Scheduler | Advertises CPU, RAM, VRAM (`senvpud`), queue depth, drain flag |

---

## 5. `$stmac` v2 State Machine: `DComputeTaskLeaseLifecycleFSM`

```vetra
$stmac:: DComputeTaskLeaseLifecycleFSM {
    $state:: $struct: {
        current_phase     : $str;    // "IDLE" | "SUBMITTED" | "LEASE_ELECTING" | "RUNNING" | "CHECKPOINTING" | "HANDOFF_PROPOSED" | "HANDOFF_READY" | "STOLEN" | "SUCCEEDED" | "FAILED" | "CANCELLED"
        task_id           : $str;
        lease_epoch       : uint64;
        holder_node_id    : $str;
        lease_mode        : $str;    // "CENTRAL" | "SHARD_RAFT" | "QUORUM"
        handoff_kind      : $str;    // "NONE" | "PLANNED" | "FAILURE" | "STEAL" | "GANG"
        checkpoint_seq    : uint64;
        last_heartbeat_ms : uint64;
        quorum_votes      : uint16;
        quorum_required   : uint16;
    };

    $events:: [
        "EV_TASK_SUBMIT",          // 01-submit
        "EV_TASK_ACK",             // 02-ack
        "EV_LEASE_CLAIM",          // 11-lease-claim
        "EV_LEASE_QUORUM_GRANTED", // 12-lease-vote quorum met
        "EV_HEARTBEAT_OK",         // 03-heartbeat
        "EV_CHECKPOINT_START",
        "EV_CHECKPOINT_COMMIT",    // 04-checkpoint
        "EV_HANDOFF_PROPOSE",      // 05-handoff-propose
        "EV_HANDOFF_READY",        // 06-handoff-ready
        "EV_HANDOFF_COMMIT",       // 07-handoff-commit
        "EV_TASK_RESULT",          // 08-result
        "EV_TASK_ERROR",           // 09-error
        "EV_TASK_CANCEL",          // 10-cancel
        "EV_LEASE_EXPIRED"
    ];

    $transitions:: {
        "IDLE"             + "EV_TASK_SUBMIT"          -> "SUBMITTED";
        "SUBMITTED"        + "EV_TASK_ACK"             -> "RUNNING";
        "SUBMITTED"        + "EV_LEASE_CLAIM"          -> "LEASE_ELECTING";
        "LEASE_ELECTING"   + "EV_LEASE_QUORUM_GRANTED" -> "RUNNING";
        "RUNNING"          + "EV_HEARTBEAT_OK"         -> "RUNNING";
        "RUNNING"          + "EV_CHECKPOINT_START"     -> "CHECKPOINTING";
        "CHECKPOINTING"    + "EV_CHECKPOINT_COMMIT"    -> "RUNNING";
        "RUNNING"          + "EV_HANDOFF_PROPOSE"      -> "HANDOFF_PROPOSED";
        "HANDOFF_PROPOSED" + "EV_HANDOFF_READY"        -> "HANDOFF_READY";
        "HANDOFF_READY"    + "EV_HANDOFF_COMMIT"       -> "RUNNING";
        "RUNNING"          + "EV_LEASE_EXPIRED"        -> "LEASE_ELECTING";
        "RUNNING"          + "EV_TASK_RESULT"          -> "SUCCEEDED";
        "RUNNING"          + "EV_TASK_ERROR"           -> "FAILED";
        "CHECKPOINTING"    + "EV_TASK_ERROR"           -> "FAILED";
        * + "EV_TASK_CANCEL"                           -> "CANCELLED";
        * -> *;
    };

    $guards:: {
        "EV_LEASE_QUORUM_GRANTED": $fn(st : $ref[$state]) -> bool {
            $ret st.quorum_votes >= st.quorum_required;
        };
        "EV_HANDOFF_COMMIT": $fn(st : $ref[$state]) -> bool {
            $ret st.checkpoint_seq > 0;
        };
    };

    $actions:: {
        "act_bump_epoch": $fn(st : $mut[$state]) -> void {
            st.lease_epoch = st.lease_epoch + 1;
        };
        "act_record_ckpt": $fn(st : $mut[$state]) -> void {
            st.checkpoint_seq = st.checkpoint_seq + 1;
        };
    };

    $entry:: {
        "RUNNING": "act_bump_epoch";
        "CHECKPOINTING": "act_record_ckpt";
    };

    $exit:: {
        "HANDOFF_READY": "act_bump_epoch";
    };

    $invariants:: [
        "lease_epoch monotonic strictly increasing on every holder change",
        "stale epoch writes rejected with ERR_FENCED_EPOCH",
        "HLC drift never exceeds DEFAULT_MAX_DRIFT_MS (500ms)"
    ];

    $timers:: {
        "heartbeat_watchdog_ms": 3000,
        "lease_ttl_ms": 15000,
        "handoff_staging_timeout_ms": 30000
    };

    $history:: { "mode": "SHALLOW_EPOCH_LOG", "max_entries": 256 };

    $error_recovery:: {
        "on_stale_epoch": "FENCE_AND_ABORT_LOCAL_SANDBOX",
        "on_criu_cuda_mismatch": "FALLBACK_TO_APP_CHECKPOINT_AND_REQUEUE"
    };

    $telemetry:: {
        "metrics_port": 9464,
        "emit_otlp_span": true,
        "labels": ["task_id", "lease_epoch", "handoff_kind", "holder_node_id"]
    };
}
```

