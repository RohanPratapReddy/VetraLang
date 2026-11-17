# Vetra System Design Mesh, Hub Node Fleet & Process Control Engines

> **Scope:** Authoritative engine runtime specification for `SystemDesignMeshEngine` (`0xFB02`) and `SwarmProcessControlEngine` (`0xFB03`), implementing all **21 classic system-design components** mapped onto the Sentinel/Swarm distributed mesh, the **40 canonical Hub node roles**, all **31+ custom `swarm-*d` daemons** + **12 Sentinel `sen*d`/`sfsd` daemon bridges**, **UUIDv7 + 64-bit Snowflake + 20 Universal IDs across 7 scopes**, the **Dual Orchestrator Control Planes** (`swarm-orchestratord` Network Plane vs. `swarm-processd` `PROCESS-LAYER` 189+6 PostgreSQL 18 tables), and **`.shs` Simulation / `.sscl` Pipeline** execution kernels.
> **Vetra Compliance:** Phase-0 engine dunders (`__xxx__`) appear strictly at top-level pre-AST engine declarations; internal kernel symbols use `$_..._$`, `$_`, and `_$`. Methods use implicit `$cslf` (`Rule R3-1`), square-bracket generics/arrays (`Arr[dtype:size]`, `Type[T]`), 6-tier `$vmem`, Hyper-Async (`COMPUTE` / `ASYNC` / `SYNC-GATE`), and 12-component `$stmac` v2 (`$state:: $struct: { ... };` + `* -> *`).

---

## 1. Engine Identity & Top-Level Phase-0 Declarations

### 1.1 `SystemDesignMeshEngine` (`0xFB02`)

```vetra
$engine:: SystemDesignMeshEngine {
    __engine_id__        : uint16 = 0xFB02;
    __engine_version__   : Arr[uint8:3] = [1, 0, 0];
    __hardware_targets__ : Arr[$str:4] = ["x86_64", "aarch64", "riscv64", "nvme-cxl-cluster"];
    __memory_tiers__     : Arr[$vmem_tier:6] = [
        $tier0_cache, $tier1_ram, $tier2_vram,
        $tier3_nvme, $tier4_cxl, $tier5_storage
    ];

    $prv: $_snowflake_epoch_ms_$   : uint64 = 1767225600000; // 2026-01-01T00:00:00Z
    $prv: $_valkey_slot_count_$    : uint16 = 16384;
    $prv: $_cdn_shield_port_$      : uint16 = 9443;
    $prv: $_cdn_pop_port_$         : uint16 = 8444;
    $prv: $_dns_stub_addr_$        : $str   = "127.0.0.53";
    $prv: $_wire_contract_ports_$  : Arr[uint16:6] = [7443, 8443, 8200, 9464, 9465, 23790];

    __init_engine__ :: $fn() -> $res[bool, uint32] {
        $_init_swarm_hash_xxh64_hrw_jump_$();
        $_init_universal_id_snowflake_etcd_lease_$();
        $_init_client_side_lb_p2c_wrr_hrw_$();
        $_init_three_layer_rate_limiter_$();
        $_init_three_tier_kv_router_$();
        $_init_universal_mesh_daemons_$();
        $ret $ok(true);
    };

    __shutdown_engine__ :: $fn() -> $res[bool, uint32] {
        $_drain_client_side_lb_outliers_$();
        $_flush_otlp_telemetry_9464_$();
        $_release_snowflake_worker_lease_$();
        $ret $ok(true);
    };

    __dispatch_kernel__ :: $fn(
        component_id : uint8,
        payload_ptr  : $ptr[uint8],
        tier_hint    : $vmem_tier
    ) -> $handle[$res[uint64, uint32]] {
        $ret $_dispatch_sysdesign_component_$(component_id, payload_ptr, tier_hint);
    };
}
```

### 1.2 `SwarmProcessControlEngine` (`0xFB03`)

```vetra
$engine:: SwarmProcessControlEngine {
    __engine_id__        : uint16 = 0xFB03;
    __engine_version__   : Arr[uint8:3] = [1, 0, 0];
    __hardware_targets__ : Arr[$str:3] = ["x86_64", "aarch64", "pg18-patroni-cluster"];
    __memory_tiers__     : Arr[$vmem_tier:4] = [$tier0_cache, $tier1_ram, $tier3_nvme, $tier5_storage];

    $prv: $_pg_schema_name_$       : $str   = "process";         // 189 tables + process_link (6 tables)
    $prv: $_pg_role_rw_$           : $str   = "process_rw";
    $prv: $_redis_proc_prefix_$    : $str   = "mp:proc:*";
    $prv: $_mongo_mirror_ttl_d_$   : uint16 = 90;
    $prv: $_process_daemons_$      : Arr[$str:4] = [
        "swarm-process-defd", "swarm-process-rund",
        "swarm-process-eventd", "swarm-process-humand"
    ];

    __init_engine__ :: $fn() -> $res[bool, uint32] {
        $_verify_network_plane_isolation_fr100_$();
        $_init_pg18_process_layer_pool_$();
        $_load_redis_lua_claim_step_unlock_pop_$();
        $_elect_epoch_fenced_lane_leaders_$();
        $ret $ok(true);
    };

    __shutdown_engine__ :: $fn() -> $res[bool, uint32] {
        $_checkpoint_inflight_node_executions_$();
        $_release_process_lane_etcd_leases_$();
        $ret $ok(true);
    };

    __dispatch_kernel__ :: $fn(
        lane_id   : uint8,
        cmd_ptr   : $ptr[uint8],
        tier_hint : $vmem_tier
    ) -> $handle[$res[uint64, uint32]] {
        $ret $_dispatch_process_control_plane_$(lane_id, cmd_ptr, tier_hint);
    };
}
```

---

## 2. All 21 Classic System-Design Components Mapped to Swarm Kernel Mechanics

Every classic distributed system building block maps directly to dedicated Hub node owners, existing Sentinel kernels (`BIN/sensysd`), and shared `swarm-node-runtime` libraries without adding redundant chokepoints:

| # | Component | Primary Hub Node Owner(s) | Daemon / Kernel Implementation | Key Invariant & Wire / Data Path |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **Message Queues** | `Broker` (`Message_Queue`) | `senbrd-any` (`NATS JetStream`), `senbrd-kafka` (`Kafka`), `sendbd-avro` (`Apicurio`), `swarm-messagequeue-bridge` | Jump consistent hash across partitions; ISR acks; DLQ & replay |
| **2** | **Cache Stores** | `Cache` | `sendbd-redis` (`Valkey`), `swarm-cache-invalidator` | **16384** hash slots; volatile TTL-bound (`persistence=off`); single-flight request coalescing |
| **3** | **Task Scheduler** | `Scheduler` (`Manager`), `Operations` (`Operator`) | `swarm-managerd`, `swarm-operatord`, `dcompute.Scheduler` | Cron, priority work queues, DAG dependency triggers, resource-aware placement |
| **4** | **Scaling Servicer** | `Operations` (`Operator`), `Reconciler` | `swarm-operatord`, `senvirtd` | Pool utilization & queue-depth autoscaling; requests scale-up/graceful `DRAINING` |
| **5** | **CDN** | `CDN` (`ROLE_CDN_NODE=28`, `CDN_EDGE=24`), `Edge` | `swarm-cdnd`, `Edge` origin shield `:9443`, PoP `:8444` | Signed URL validation, HRW PoP selection, cache-control hierarchical shield |
| **6** | **Consistent Hashing** | Shared Kernel (all nodes) | `swarm-hash` (`xxh64` seed `0`, `jump_consistent_hash`, `hrw_select`, `BloomFilter`) | Vector-verified deterministic routing across NATS, Search, Cache, Electorate |
| **7** | **Service Management** | `Orchestrator`, `Directory`, `Operations` | `swarm-orchestratord`, `etcd` `:23790`, `swarm-operatord` | `/swarm/<level-path>/services/<service>/<instanceId>` lease-backed liveness + OR-Set CRDT |
| **8** | **DNS Resolver** | `Orchestrator` (internal), `Egress` (external), `DNS`/`Registrar` (public) | CoreDNS + `swarm-mesh-agentd` stub `127.0.0.53`, `Unbound` egress allow-list, Knot DNSSEC | Split-horizon: `.swarm.internal` vs external recursion vs public authoritative DNSSEC |
| **9** | **Load Balancer** | `Edge` (external), `swarm-node-runtime::lb` (internal client-side) | External: `Envoy` L4/L7 + BGP anycast; Internal: **P2C**, **WRR**, **HRW**, outlier ejection | Zero internal LB chokepoint node; direct WireGuard `wg0` `:7443` mTLS calls |
| **10** | **API Gateway** | `Edge` (`Edge_Gateway`) | `swarm-ingress-xd`, `Envoy`, `snetd` | API key auth, route versioning, per-tenant quota, JSON/Proto schema transform |
| **11** | **Database** | `Storage` | `sendbd-pg` (PostgreSQL 18 / Patroni), YugabyteDB distributed SQL | Sync/async Patroni standby or per-tablet Raft consensus; strict owner schemas (`PROCESS-LAYER`) |
| **12** | **Object Storage** | `Storage` | Ceph RGW S3 API, CRUSH placement groups | `3x` replication or Reed-Solomon Erasure Coding (`4+2` / `8+3`) |
| **13** | **Sharding** | Data-Plane Owners (`Storage`, `Cache`, `Broker`, `Search`) | Ceph CRUSH, Yugabyte tablets, Valkey `16384` slots, NATS/Search jump hash + HRW | Shard metadata localized to data engine; no cross-plane manual sharding |
| **14** | **Replication** | Data-Plane Owners (`Storage`, `Cache`, `Broker`) | Patroni WAL, Yugabyte Raft, Ceph OSD, JetStream/Kafka ISR, Valkey async replica | **Cache is never a DB replica**; each system owns its own replication invariant |
| **15** | **Observability & Monitoring** | `Telemetry` | `swarm-telemetryd`, OpenTelemetry OTLP `:9464`/`:9465`, Prometheus + Thanos, Alertmanager | Golden signals, `senvpud`/node saturation metrics feeding `senbilld` & `Reconciler` |
| **16** | **Key-Value Stores** | `Orchestrator` (T1), `Cache` (T2), `Storage` (T3) | Tier 1: `etcd` Raft CP KV; Tier 2: `Valkey` volatile KV; Tier 3: Postgres `jsonb` / Yugabyte | Strictly separated durability/consistency semantics per tier |
| **17** | **Rate Limiters** | `Edge` (L1), `swarm-node-runtime::ratelimit` (L2), Engines (L3) | Envoy + Valkey sliding window (L1); governor token bucket per mTLS caller (L2); quota (L3) | Emits `ERR_RATE_LIMITED` / HTTP `429` with `Retry-After` header |
| **18** | **Universal ID Generators** | Local node runtime + `Orchestrator`/`Identity` | `UUIDv7` RFC 9562 (`msg_id`), 64-bit `Snowflake` (`2026-01-01T00:00:00Z`), 20 semantic IDs | `[1 sign(0) | 41ms | 10 workerId (etcd lease) | 12 seq]` = 4096 IDs/ms/worker |
| **19** | **Search Services** | `Search` (`Search_Index`, role `27`) | `swarm-searchd` (inverted + HNSW vector index) | Fed by `Broker` CDC stream & `Storage` reindex snapshots; jump hash + HRW |
| **20** | **Logging Service** | `Telemetry` | `swarm-telemetryd`, OTLP logs -> `OpenSearch` | Correlation via W3C `trace_id`/`span_id` & `msg_id` (`UUIDv7`) |
| **21** | **Proxy Server** | `Edge` (reverse), `Egress` (forward), `CDN` (cache), `Relay` (bounce) | `swarm-ingress-xd`, `swarm-egress-policyd`+`snatd`, `swarm-cdnd`, `swarm-derp-relayd` | `Relay` (`Relay_Neutral`) is **ciphertext-only** STUN/TURN/DERP bounce, never a TLS-terminating proxy |

---

## 3. Complete Roster of 40 Hub Node Roles, 31+ Daemons, & Sentinel Integrations

### 3.1 Canonical 40 Hub Node Roles & Domains

- **Control & Placement (6):** `Orchestrator`, `Directory`, `Reconciler`, `Scheduler` (`Manager`), `Operations` (`Operator`), `Witness`.
- **Compute & AI Execution (7):** `Worker`, `Compute`, `Builder` (`Build_Runner`), `App` (`Runtime`), `Agents` (`Agent`), `Inference` (`Model`), `Devices` (`Device_Bridge`).
- **Network Edge & Connectivity (7):** `Edge` (`Edge_Gateway`), `Egress` (`Egress_Gateway`), `Relay` (`Relay_Neutral`), `CDN`, `DNS` (`Registrar`), `Oracle` (`Oracle_Bridge`), `Client`.
- **Security, Identity & Compliance (6):** `Identity` (`Auth`), `KMS` (`KMS_HSM`), `Vault`, `Bastion` (`Admin`), `Audit`, `Decoy`.
- **State, Messaging & Catalog (7):** `Storage`, `Cache`, `Broker` (`Message_Queue`), `Registry` (`Registry_Artifact`), `Release`, `Search` (`Search_Index`), `Standby` (`Backup`).
- **Platform, Seed & Operations (7):** `Telemetry`, `Time` (`Time_NTP`), `Seed` (`Bootstrap_Seed`), `Services`, `Inventory`, `Cloud`, `Billing`.

### 3.2 Complete Daemon Inventory

- **Universal Host Daemons (present on every node):** `swarm-mesh-agentd` (WireGuard `wg0`, nftables `swarm_*`, stub DNS `127.0.0.53`), `swarm-operator-agentd` (host reconciliation, health & drain hook).
- **Hub Role Daemons (29 role daemons + 4 process-plane daemons):**
  `swarm-orchestratord`, `swarm-process-defd`, `swarm-process-rund`, `swarm-process-eventd`, `swarm-process-humand`, `swarm-operatord`, `swarm-witnessd`, `swarm-seedd`, `swarm-managerd`, `swarm-workerd`, `swarm-builderd`, `swarm-ingress-xd`, `swarm-egress-policyd`, `swarm-derp-relayd`, `swarm-bastiond`, `swarm-authd`, `swarm-enclaved`, `swarm-decoyd`, `swarm-storaged`, `swarm-backupd`, `swarm-cache-invalidator`, `swarm-artifactd`, `swarm-telemetryd`, `swarm-messagequeue-bridge`, `swarm-chronyd`, `swarm-oracled`, `swarm-searchd`, `swarm-cdnd`, `swarm-registrard`, `swarm-runtimed`, `swarm-agentd`, `swarm-modeld`, `swarm-devbridged`.
- **Existing Sentinel Daemon Bridges (`BIN/sensysd` / `BIN/drivers`):**
  `sendbd-pg` (Patroni/pgBackRest), `senbrd-any` (NATS), `senbrd-kafka` (Kafka), `sendbd-avro` (Apicurio), `sendbd-redis` (Valkey), `snetd` + `sfwdd` (nftables), `snatd` (Egress pool SNAT), `ssshd`/`ssessd`/`sshwire` (break-glass SSH certs), `sentineld`/`senauthd` (identity/ABAC), `senbilld` (metering), `senmcpd` (MCP gateway), `senvpud` (VPU/GPU accelerator plane), `senvirtd` (VM sandboxes), `sfsd`/`sfmsd`/`fs-engine` (POSIX/WebDAV shared storage).

---

## 4. Dual Orchestrator Control Planes (`FR-ORCHESTRATOR-100`)

The Orchestrator separates networking from workflow execution into two strictly isolated processes sharing the `swarm.orchestrator.v1` envelope and `Auth`/`KMS` trust roots:

1. **Network Control Plane (`swarm-orchestratord` / `swarm-orchestrator-core`):** Identity, WireGuard IPAM, etcd leases, route negotiation, policy, leadership, and `Directory` feeds.
2. **Process Control Plane (`swarm-processd` family + Python `process` lane, owner of `["PROCESS-LAYER"]`):**
   - **Source of Truth (PG 18 / Patroni, role `process_rw`):** `process` schema (`189` tables) + `process_link` (`6` tables), `19` closed enums. Enforces `ERR_RUN_ORPHAN`, append-only `execution_state_history` (`UNIQUE(execution_id, sequence)`), optimistic `version` fencing, PostgreSQL `SKIP LOCKED` fallback, and `ERR_CROSS_TENANT`.
   - **Coordination (Redis `mp:proc:*`):** Lua scripts `claim_step.lua`, `unlock.lua`, `pop_due.lua` + stream `mp:proc:queue:{shard}`.
   - **Query Mirror (MongoDB):** `process_layer.workflow_def` (CP upsert) & `workflow_run` (PT, TTL `90d`).

---

## 5. Wire Contract, 20 Universal IDs, & `.shs` / `.sscl` Build Engines

1. **Wire Envelope Contract:** `{ Address, Control, Metadata, Payload, Signature }`, HTTP/2 + gRPC over WireGuard `wg0` (`:7443`), `mTLS 1.3`, RFC 8785 JCS signature, `±30s` replay skew window, `hop_limit = 16`.
2. **20 Universal Semantic IDs Across 7 Scopes:**
   - **IDs:** `COMMAND-ID`, `NODE-ID`, `TOKEN-ID`, `API-ID`, `GATHER-ID`, `QUEUE-ID`, `AGENT-ID`, `MCP-ID`, `CHECKPOINT-ID`, `DATASET-ID`, `PIPELINE-ID`, `SECRET-ID`, `CONTEXT-ID`, `STORAGE-ID`, `HARDWARE-ID`, `NUMA-BIND-ID`, `PORT-ID`, `SENTINEL-PORT-ID`, `COMMUNICATE-ID`, `FILE-ID`.
   - **Scopes:** `global`, `global-isolated`, `swarm`, `swarm-isolated`, `sub-swarm`, `sub-swarm-isolated`, `neutral`.
3. **Simulation (`.shs`) & Pipeline (`.sscl`) Kernels:**
   - **`.shs` (`hub/__SIMULATION__`):** Compiles `[META]`, `[ TOPOLOGY ]`, `[ SCENARIO ]`, `[ FAILURE_SCHEDULE ]`, `[ ASSERTIONS ]` blocks for chaos/failover verification.
   - **`.sscl` (`hub/__PIPELINE__`):** Compiles `[ PIPELINE ]`, `[ STAGES ]`, `[ ARTIFACT_FLOW ]`, `[ GATES ]`, `[ ROLLBACK ]` blocks for multi-stage CI/release/ML orchestration.

---

## 6. `$stmac` v2 State Machine: `SwarmNodeLifecycleFSM`

```vetra
$stmac:: SwarmNodeLifecycleFSM {
    $state:: $struct: {
        current_phase     : $str;    // "BOOTING" | "ENROLLING" | "PENDING" | "ACTIVE" | "SUSPECT" | "DRAINING" | "DEREGISTERED" | "QUARANTINED" | "EVICTED"
        node_id           : $str;
        role_id           : uint8;
        spiffe_id         : $str;
        scope             : $str;    // one of 7 isolation scopes
        lease_epoch       : uint64;
        wg0_ip            : $str;
        missed_heartbeats : uint8;
        quarantine_reason : $str;
    };

    $events:: [
        "EV_DAEMONS_READY",
        "EV_SPIFFE_ATTESTED",
        "EV_QUORUM_ADMITTED",
        "EV_SWIM_PING_MISS",
        "EV_SWIM_PING_ACK",
        "EV_OPERATOR_DRAIN",
        "EV_DRAIN_COMPLETE",
        "EV_SECURITY_BREACH",
        "EV_WITNESS_EVICT",
        "EV_HARD_RESET"
    ];

    $transitions:: {
        "BOOTING"     + "EV_DAEMONS_READY"   -> "ENROLLING";
        "ENROLLING"   + "EV_SPIFFE_ATTESTED" -> "PENDING";
        "PENDING"     + "EV_QUORUM_ADMITTED" -> "ACTIVE";
        "ACTIVE"      + "EV_SWIM_PING_MISS"  -> "SUSPECT";
        "SUSPECT"     + "EV_SWIM_PING_ACK"   -> "ACTIVE";
        "ACTIVE"      + "EV_OPERATOR_DRAIN"  -> "DRAINING";
        "SUSPECT"     + "EV_OPERATOR_DRAIN"  -> "DRAINING";
        "DRAINING"    + "EV_DRAIN_COMPLETE"  -> "DEREGISTERED";
        "SUSPECT"     + "EV_WITNESS_EVICT"   -> "EVICTED";
        *             + "EV_SECURITY_BREACH" -> "QUARANTINED";
        "QUARANTINED" + "EV_HARD_RESET"      -> "BOOTING";
        "EVICTED"     + "EV_HARD_RESET"      -> "BOOTING";
        * -> *;
    };

    $guards:: {
        "EV_QUORUM_ADMITTED": $fn(st : $ref[$state]) -> bool {
            $ret st.role_id > 0 && st.wg0_ip != "";
        };
        "EV_WITNESS_EVICT": $fn(st : $ref[$state]) -> bool {
            $ret st.missed_heartbeats >= 5;
        };
    };

    $actions:: {
        "act_quarantine_nftables": $fn(st : $mut[$state]) -> void {
            st.lease_epoch = st.lease_epoch + 1;
        };
        "act_clear_suspect": $fn(st : $mut[$state]) -> void {
            st.missed_heartbeats = 0;
        };
    };

    $entry:: {
        "ACTIVE": "act_clear_suspect";
        "QUARANTINED": "act_quarantine_nftables";
    };

    $exit:: {
        "DRAINING": "act_quarantine_nftables";
    };

    $invariants:: [
        "QUARANTINED isolates wg0 via snetd swarm_* drop rules immediately",
        "DRAINING triggers dcompute HANDOFF_PLANNED for all pinned workloads",
        "No node enters ACTIVE without Auth SPIFFE cert and Time chronyd skew < 50ms"
    ];

    $timers:: {
        "enroll_timeout_ms": 30000,
        "suspect_grace_ms": 10000,
        "drain_grace_ms": 60000
    };

    $history:: { "mode": "AUDIT_LOG_RING", "max_entries": 1024 };

    $error_recovery:: {
        "on_clock_skew_violation": "BLOCK_ENROLLMENT_AND_SYNC_CHRONYD",
        "on_spiffe_expired": "DROP_TO_ENROLLING_AND_RENEW_WITH_AUTH"
    };

    $telemetry:: {
        "metrics_port": 9464,
        "emit_otlp_span": true,
        "labels": ["node_id", "role_id", "scope", "current_phase"]
    };
}
```

