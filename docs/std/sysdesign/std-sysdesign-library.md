# Vetra Standard Library: `$std::sysdesign` (`$std::swarm`) — Master Umbrella Specification

> **Package:** `$std::sysdesign` (alias `$std::swarm`)  
> **Directory:** `/root/projects/Vetra/docs/std/sysdesign/`  
> **Backing Engines:** `SwarmFabricEngine` (`0xFB00`), `DComputeEngine` (`0xFB01`), `SystemDesignMeshEngine` (`0xFB02`), `SwarmProcessControlEngine` (`0xFB03`)  
> **Conventions Enforced:** `$struct` + `$impl` + `$cls` composition (`Rule R3-1`: implicit `$cslf` receiver, zero explicit `self` parameters), square-bracket arrays (`Arr[dtype:size]`) and generics (`Type[T]`), 6-tier `$vmem`, Hyper-Async (`COMPUTE` / `ASYNC` / `SYNC-GATE`), and 12-component `$stmac` v2 (`$state:: $struct: { ... };` + `* -> *`).

---

## 1. Sub-Namespace Architecture & Package Map

`$std::sysdesign` is Vetra's unified standard library for constructing, simulating, hardening, and orchestrating distributed systems, cloud-scale infrastructure components, federated swarm meshes, and fault-tolerant compute planes.

| Sub-Namespace | Document Location | Owned Capabilities |
| :--- | :--- | :--- |
| **`$std::sysdesign`** (root) | [std-sysdesign-library.md](file:///root/projects/Vetra/docs/std/sysdesign/std-sysdesign-library.md) | 7 Architectural Design Rules, **20 Universal Semantic IDs**, **7 Isolation Scopes**, `UUIDv7` & `Snowflake64`, Error Band `0x00F0_0001..0x00F0_00FF`, `$stmac` v2 umbrella orchestrator |
| **`$std::sysdesign::hash`** | [std-sysdesign-components-and-builders-library.md](file:///root/projects/Vetra/docs/std/sysdesign/std-sysdesign-components-and-builders-library.md) | `swarm-hash` (`xxh64`, `jump_consistent_hash`, `hrw_select`, `BloomFilter`) |
| **`$std::sysdesign::components`** | [std-sysdesign-components-and-builders-library.md](file:///root/projects/Vetra/docs/std/sysdesign/std-sysdesign-components-and-builders-library.md) | All **21 Classic System-Design Components** (MQ, Valkey Cache, Scheduler, Autoscaler, CDN, Consistent Hashing, etcd Service Registry, Split DNS, Client-Side P2C/WRR/HRW + Edge LB, API Gateway, PG18/YugabyteDB, Ceph RGW S3, Sharding, Replication, OTLP/Thanos Observability, 3-Tier KV, 3-Layer Rate Limiter, ID Gen, CDC+HNSW Search, OpenSearch Logging, Proxy Suite + Ciphertext Relay) |
| **`$std::sysdesign::fabric`** | [std-sysdesign-nodes-daemons-and-dcompute-library.md](file:///root/projects/Vetra/docs/std/sysdesign/std-sysdesign-nodes-daemons-and-dcompute-library.md) | `swarm.common.v1` L1–L7 Transport/Session/Frame/Envelope/HLC/Biscuit, `swarm-codec` (JCS/HPKE/`DedupWindow`), **9×9 Pairwise Interaction Builder** |
| **`$std::sysdesign::dcompute`** | [std-sysdesign-nodes-daemons-and-dcompute-library.md](file:///root/projects/Vetra/docs/std/sysdesign/std-sysdesign-nodes-daemons-and-dcompute-library.md) | `dcompute.v1` Fat-Binary Execution, Central Raft vs Decentralized SWIM+HRW Quorum Leases, 4-Way Handoff (`CRIU` + `cuda-checkpoint`), all **14 Wire Messages** (`01-submit`..`14-node-status`) |
| **`$std::sysdesign::nodes`** | [std-sysdesign-nodes-daemons-and-dcompute-library.md](file:///root/projects/Vetra/docs/std/sysdesign/std-sysdesign-nodes-daemons-and-dcompute-library.md) | All **40 Canonical Hub Node Roles**, **31+ Custom Daemons** (`swarm-mesh-agentd`..`swarm-devbridged`), **Sentinel Daemon Bridges** (`sendbd-pg`..`sfsd`) |
| **`$std::sysdesign::process`** | [std-sysdesign-nodes-daemons-and-dcompute-library.md](file:///root/projects/Vetra/docs/std/sysdesign/std-sysdesign-nodes-daemons-and-dcompute-library.md) | Orchestrator Dual Planes (`NetworkControlPlane` vs `ProcessControlPlane`, `PROCESS-LAYER` 189+6 PG18 tables, Redis `mp:proc:*` Lua claims, Mongo mirror) |
| **`$std::sysdesign::sim_pipeline`** | [std-sysdesign-nodes-daemons-and-dcompute-library.md](file:///root/projects/Vetra/docs/std/sysdesign/std-sysdesign-nodes-daemons-and-dcompute-library.md) | `hub-ipc` (`memfd` zero-copy), `swarm-templates` (Askama/Tera), `.shs` Chaos Simulations & `.sscl` Multi-Stage Pipelines |

---

## 2. The 7 Core Swarm Fabric & Mesh Design Rules

1. **No Internal LB Chokepoint:** Service-to-service mesh traffic uses client-side `swarm-node-runtime::lb` (P2C, WRR, HRW) over WireGuard `wg0` (`:7443`), never a centralized internal proxy bottleneck.
2. **Cache Is Never a Database Replica:** `Valkey` (`sendbd-redis`, `16384` slots, persistence off) holds volatile TTL-bound data only; authoritative durability belongs strictly to PG18/Patroni, YugabyteDB, or Ceph RGW.
3. **Relays Never Decrypt Payload:** `Relay` (`Relay_Neutral`, `swarm-derp-relayd`) forwards HPKE/mTLS ciphertext only (STUN/TURN/DERP); never terminates TLS or inspects envelopes.
4. **Dual Control-Plane Isolation (`FR-ORCHESTRATOR-100`):** `swarm-orchestratord` (networking/IPAM/leases) and `swarm-processd` (workflow/process runs) run in separate processes and cgroups so workflow storms cannot starve cluster heartbeats.
5. **Epoch-Fenced Ownership Everywhere:** Distributed task leases (`dcompute.v1`), process lanes (`PROCESS-LAYER`), and node states increment strictly monotonic epochs to reject stale zombie writers (`ERR_FENCED_EPOCH`).
6. **RFC 8785 JCS Canonical Signatures & Replay Bounds:** Wire envelopes `{ Address, Control, Metadata, Payload, Signature }` canonicalize via JCS, verify `Ed25519`, check `hop_limit <= 16`, and reject `±30s` clock skew violations.
7. **Uniform Universal Identification & Scope Isolation:** Every resource, message, secret, port, and hardware slice carries a typed Universal ID bound to one of the **7 Isolation Scopes**, blocking unauthorized crossing with `ERR_CROSS_TENANT`.

---

## 3. The 7 Isolation Scopes & 20 Universal Identifiers

### 3.1 Enumeration of Scopes & Identifiers

```vetra
$enum: ScopeKind : uint8 {
    SCOPE_GLOBAL             = 1; // "global"
    SCOPE_GLOBAL_ISOLATED    = 2; // "global-isolated"
    SCOPE_SWARM              = 3; // "swarm"
    SCOPE_SWARM_ISOLATED     = 4; // "swarm-isolated"
    SCOPE_SUB_SWARM          = 5; // "sub-swarm"
    SCOPE_SUB_SWARM_ISOLATED = 6; // "sub-swarm-isolated"
    SCOPE_NEUTRAL            = 7; // "neutral"
}

$enum: UniversalIdKind : uint8 {
    ID_COMMAND_ID       = 1;  // "COMMAND-ID"
    ID_NODE_ID          = 2;  // "NODE-ID"
    ID_TOKEN_ID         = 3;  // "TOKEN-ID"
    ID_API_ID           = 4;  // "API-ID"
    ID_GATHER_ID        = 5;  // "GATHER-ID"
    ID_QUEUE_ID         = 6;  // "QUEUE-ID"
    ID_AGENT_ID         = 7;  // "AGENT-ID"
    ID_MCP_ID           = 8;  // "MCP-ID"
    ID_CHECKPOINT_ID    = 9;  // "CHECKPOINT-ID"
    ID_DATASET_ID       = 10; // "DATASET-ID"
    ID_PIPELINE_ID      = 11; // "PIPELINE-ID"
    ID_SECRET_ID        = 12; // "SECRET-ID"
    ID_CONTEXT_ID       = 13; // "CONTEXT-ID"
    ID_STORAGE_ID       = 14; // "STORAGE-ID"
    ID_HARDWARE_ID      = 15; // "HARDWARE-ID"
    ID_NUMA_BIND_ID     = 16; // "NUMA-BIND-ID"
    ID_PORT_ID          = 17; // "PORT-ID"
    ID_SENTINEL_PORT_ID = 18; // "SENTINEL-PORT-ID"
    ID_COMMUNICATE_ID   = 19; // "COMMUNICATE-ID"
    ID_FILE_ID          = 20; // "FILE-ID"
}
```

### 3.2 `UniversalIdRecord`, `UUIDv7Generator`, & `Snowflake64Generator` (`$struct` + `$impl` + `$cls`)

```vetra
@vmem($tier0_cache)
$struct: UniversalIdRecordData {
    $pub: kind      : UniversalIdKind;
    $pub: scope     : ScopeKind;
    $pub: raw_u128  : Arr[uint8:16];
    $pub: canonical : $str; // e.g., "swarm::NODE-ID::0195f2c0-7a1b-7d22-9100-001122334455"
    $pub: tenant_id : $str;
}

$impl: UniversalIdRecordData {
    @vmem($tier0_cache)
    COMPUTE $fn validate_scope_crossing(dst_scope : ScopeKind, dst_tenant : $str) -> $res[bool, uint32] {
        // Isolated scopes ("global-isolated", "swarm-isolated", "sub-swarm-isolated") reject cross-tenant access
        $if (($cslf.scope == ScopeKind.SCOPE_GLOBAL_ISOLATED ||
              $cslf.scope == ScopeKind.SCOPE_SWARM_ISOLATED ||
              $cslf.scope == ScopeKind.SCOPE_SUB_SWARM_ISOLATED) &&
             ($cslf.tenant_id != dst_tenant)) {
            $ret $err(0x00F0_0003); // ERR_CROSS_TENANT
        }
        $ret $ok(true);
    };

    $fn format_canonical() -> $str {
        $ret $cslf.canonical;
    };
}

$cls: UniversalIdRecord {
    $compose: [UniversalIdRecordData];
}

// -----------------------------------------------------------------------------

@vmem($tier0_cache)
$struct: UuidV7AndSnowflakeData {
    $pub: snowflake_epoch_ms : uint64; // 2026-01-01T00:00:00Z = 1767225600000
    $pub: worker_id_10bit    : uint16; // leased via etcd (/swarm/<level>/leases/snowflake/<worker>)
    $prv: sequence_12bit     : uint16; // 0..4095 per millisecond
    $prv: last_ts_ms         : uint64;
    $prv: csprng_seed        : Arr[uint8:16];
}

$impl: UuidV7AndSnowflakeData {
    // 64-bit Snowflake: [1 sign(0) | 41-bit delta_ms | 10-bit worker_id | 12-bit sequence]
    @vmem($tier0_cache)
    COMPUTE $fn next_snowflake64(now_ms : uint64) -> $res[uint64, uint32] {
        $if (now_ms < $cslf.last_ts_ms) {
            $ret $err(0x00F0_0010); // ERR_CLOCK_SKEW_BACKWARD
        }
        $if (now_ms == $cslf.last_ts_ms) {
            $cslf.sequence_12bit = ($cslf.sequence_12bit + 1) & 0x0FFF;
            $if ($cslf.sequence_12bit == 0) {
                $ret $err(0x00F0_0011); // ERR_SNOWFLAKE_SEQ_EXHAUSTED
            }
        } $else {
            $cslf.sequence_12bit = 0;
            $cslf.last_ts_ms = now_ms;
        }
        $let delta_ms : uint64 = (now_ms - $cslf.snowflake_epoch_ms) & 0x01FF_FFFF_FFFF;
        $let id : uint64 = (delta_ms << 22)
                         | ((($cslf.worker_id_10bit & 0x03FF) : uint64) << 12)
                         | (($cslf.sequence_12bit : uint64) & 0x0FFF);
        $ret $ok(id);
    };

    // RFC 9562 UUIDv7: 48-bit unix_ts_ms | 4-bit ver(0b0111) | 12-bit rand_a | 2-bit var(0b10) | 62-bit rand_b
    @vmem($tier0_cache)
    COMPUTE $fn next_uuidv7(now_ms : uint64) -> Arr[uint8:16] {
        $let out : Arr[uint8:16] = $cslf.csprng_seed;
        out[0] = ((now_ms >> 40) & 0xFF) : uint8;
        out[1] = ((now_ms >> 32) & 0xFF) : uint8;
        out[2] = ((now_ms >> 24) & 0xFF) : uint8;
        out[3] = ((now_ms >> 16) & 0xFF) : uint8;
        out[4] = ((now_ms >> 8)  & 0xFF) : uint8;
        out[5] = (now_ms & 0xFF)         : uint8;
        out[6] = (out[6] & 0x0F) | 0x70; // version 7
        out[8] = (out[8] & 0x3F) | 0x80; // variant RFC 4122/9562
        $ret out;
    };

    @vmem($tier1_ram)
    ASYNC $fn mint_universal_id(
        kind      : UniversalIdKind,
        scope     : ScopeKind,
        tenant_id : $str,
        now_ms    : uint64
    ) -> $handle[$res[UniversalIdRecord, uint32]] {
        $let raw : Arr[uint8:16] = $cslf.next_uuidv7(now_ms);
        $ret $async_ready($ok(UniversalIdRecord {
            kind: kind,
            scope: scope,
            raw_u128: raw,
            canonical: tenant_id,
            tenant_id: tenant_id
        }));
    };
}

$cls: UniversalIdGenerator {
    $compose: [UuidV7AndSnowflakeData];
}
```

---

## 4. Standardized Error Band (`0x00F0_0001` – `0x00F0_00FF`)

| Hex Code | Symbolic Constant | gRPC / Wire Status | Trigger Condition & Mitigation |
| :--- | :--- | :--- | :--- |
| `0x00F0_0001` | `ERR_RATE_LIMITED` | `RESOURCE_EXHAUSTED` / HTTP `429` | 3-layer rate limiter tripped; returns `Retry-After` |
| `0x00F0_0002` | `ERR_RUN_ORPHAN` | `FAILED_PRECONDITION` | `PROCESS-LAYER` workflow run missing parent `definition_version` (`FR-086`) |
| `0x00F0_0003` | `ERR_CROSS_TENANT` | `PERMISSION_DENIED` | Attempted access across `*-isolated` scope or tenant boundary (`FR-098`) |
| `0x00F0_0004` | `ERR_FENCED_EPOCH` | `FAILED_PRECONDITION` | Stale `dcompute.v1` lease or process-lane epoch writer fenced out |
| `0x00F0_0005` | `ERR_UNAUTHENTICATED` | `UNAUTHENTICATED` | Missing/invalid mTLS SPIFFE cert, Ed25519 JCS sig, or Biscuit token |
| `0x00F0_0006` | `ERR_REPLAY_SKEW` | `UNAUTHENTICATED` | Envelope timestamp outside `±30s` replay window or duplicate `DedupWindow` `msg_id` |
| `0x00F0_0007` | `ERR_HOP_LIMIT_EXCEEDED` | `FAILED_PRECONDITION` | Fabric L4 `hop_limit` decremented past `0` (default initial `16`) |
| `0x00F0_0008` | `ERR_HLC_DRIFT_BOUND` | `UNAVAILABLE` | Hybrid Logical Clock exceeds `DEFAULT_MAX_DRIFT_MS = 500ms` |
| `0x00F0_0009` | `ERR_QUORUM_UNREACHABLE` | `UNAVAILABLE` | Fewer than `floor((2f+1)/2)+1` HRW voters responsive in `LEASE_AUTH_QUORUM` |
| `0x00F0_000A` | `ERR_DEADLINE_EXCEEDED` | `DEADLINE_EXCEEDED` | L4 `deadline_ms` expired before delivery or worker ack |

---

## 5. Master Umbrella `$stmac` v2 State Machine: `SysDesignStackOrchestratorFSM`

```vetra
$stmac:: SysDesignStackOrchestratorFSM {
    $state:: $struct: {
        stack_phase       : $str;    // "UNINITIALIZED" | "FABRIC_UP" | "ID_LEASE_READY" | "DATA_COMPONENTS_UP" | "MESH_ACTIVE" | "DEGRADED" | "DRAINING"
        active_nodes      : uint32;
        active_daemons    : uint32;
        snowflake_worker  : uint16;
        process_plane_ok  : bool;
        last_error_code   : uint32;
    };

    $events:: [
        "EV_INIT_FABRIC_ENGINES",
        "EV_LEASE_SNOWFLAKE_WORKER",
        "EV_COMPONENTS_HEALTHY",
        "EV_PROCESS_PLANE_READY",
        "EV_COMPONENT_DEGRADED",
        "EV_COMPONENT_RECOVERED",
        "EV_STACK_DRAIN"
    ];

    $transitions:: {
        "UNINITIALIZED"      + "EV_INIT_FABRIC_ENGINES"    -> "FABRIC_UP";
        "FABRIC_UP"          + "EV_LEASE_SNOWFLAKE_WORKER" -> "ID_LEASE_READY";
        "ID_LEASE_READY"     + "EV_COMPONENTS_HEALTHY"     -> "DATA_COMPONENTS_UP";
        "DATA_COMPONENTS_UP" + "EV_PROCESS_PLANE_READY"    -> "MESH_ACTIVE";
        "MESH_ACTIVE"        + "EV_COMPONENT_DEGRADED"     -> "DEGRADED";
        "DEGRADED"           + "EV_COMPONENT_RECOVERED"    -> "MESH_ACTIVE";
        "MESH_ACTIVE"        + "EV_STACK_DRAIN"            -> "DRAINING";
        "DEGRADED"           + "EV_STACK_DRAIN"            -> "DRAINING";
        * -> *;
    };

    $guards:: {
        "EV_PROCESS_PLANE_READY": $fn(st : $ref[$state]) -> bool {
            $ret st.active_nodes > 0 && st.snowflake_worker > 0;
        };
    };

    $actions:: {
        "act_mark_ready": $fn(st : $mut[$state]) -> void {
            st.process_plane_ok = true;
        };
        "act_record_degraded": $fn(st : $mut[$state]) -> void {
            st.process_plane_ok = false;
        };
    };

    $entry:: {
        "MESH_ACTIVE": "act_mark_ready";
        "DEGRADED": "act_record_degraded";
    };

    $exit:: {
        "DRAINING": "act_record_degraded";
    };

    $invariants:: [
        "All 4 engines (0xFB00..0xFB03) initialize before MESH_ACTIVE",
        "Cache Valkey remains volatile (persistence off) across all stack transitions"
    ];

    $timers:: {
        "health_reconcile_ms": 5000,
        "graceful_drain_ms": 60000
    };

    $history:: { "mode": "RING_BUFFER", "max_entries": 512 };

    $error_recovery:: {
        "on_etcd_partition": "FALLBACK_TO_LEASE_AUTH_QUORUM_SWIM_HRW",
        "on_redis_loss": "BYPASS_TO_PG18_SKIP_LOCKED_FR099"
    };

    $telemetry:: {
        "metrics_port": 9464,
        "emit_otlp_span": true,
        "labels": ["stack_phase", "active_nodes", "active_daemons"]
    };
}
```

---

## 6. Package `$export` Surface

```vetra
$export:: {
    $types:   [ScopeKind, UniversalIdKind, UniversalIdRecord, UniversalIdGenerator];
    $engines: [SwarmFabricEngine, DComputeEngine, SystemDesignMeshEngine, SwarmProcessControlEngine];
    $fsm:     [SysDesignStackOrchestratorFSM, DComputeTaskLeaseLifecycleFSM, SwarmNodeLifecycleFSM];
    $modules: [
        "$std::sysdesign::hash",
        "$std::sysdesign::components",
        "$std::sysdesign::fabric",
        "$std::sysdesign::dcompute",
        "$std::sysdesign::nodes",
        "$std::sysdesign::process",
        "$std::sysdesign::sim_pipeline"
    ];
}
```

