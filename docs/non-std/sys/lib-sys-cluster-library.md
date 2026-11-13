# UNIVERSAL CLUSTER TOPOLOGY, OVERLAY ADDRESSING & DISCOVERY LIBRARY ($lib::sys::cluster)

- **NOTE**: This specification defines the complete Universal Cluster Topology, Overlay Addressing & Discovery Library (`$lib::sys::cluster`). It provides structured overlay address allocation, hierarchical scope routing graphs, Ketama consistent hashing rings, and distributed service discovery.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::cluster`, package `"lib.sys.cluster"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.cluster" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::cluster` organizes multi-node distributed fabrics into deterministic topological domains:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::sys::cluster::address`** | Overlay IP address band allocation (stride-based node-type partitioning) | `$vmem.$tier2_dram` |
| **`$lib::sys::cluster::scope`** | Hierarchical scope routing graph (`Global`, `Cluster`, `SubCluster`, `Neutral`) | `$vmem.$tier2_dram` |
| **`$lib::sys::cluster::hashring`**| Ketama consistent hashing with virtual nodes and minimal migration | `$vmem.$tier0_cache` |
| **`$lib::sys::cluster::discovery`**| Distributed service registration, Raft consensus leader leases, and heartbeats | `$vmem.$tier2_dram` |

---

# 2. OVERLAY ADDRESS PLANNING ($lib::sys::cluster::address)

Provides deterministic loopback / overlay address allocation partitioning a `/8` address block:

```vetra
$struct: AddressBand {
    string band_name;
    string start_ip;
    string end_ip;
    u64 total_capacity;
    u32 stride_octets;
}

$class: "OverlayAddressPlan" {
    $field: $list<AddressBand>: bands;

    $fn:"new"() -> OverlayAddressPlan;
    $fn:"allocate_node_address"(u32 node_type_id, u32 instance_index) -> Result[string, string];
    $fn:"release_node_address"(string ip_address) -> void;
    $fn:"get_band_for_ip"(string ip_address) -> Option<string>;
}
```

---

# 3. HIERARCHICAL SCOPE GRAPH & ROUTING ($lib::sys::cluster::scope)

Represents topological authorization boundaries across multi-tenant nodes:

```vetra
$enum: ScopeKind {
    Global,
    GlobalIsolated,
    Cluster,
    ClusterIsolated,
    SubCluster,
    Neutral
}

$struct: ScopeNode {
    string scope_id;
    ScopeKind kind;
    Option<string> parent_scope_id;
}

$struct: NodeInstance {
    string instance_id;
    u32 node_type;
    string scope_id;
    string overlay_ip;
    u16 service_port;
}

$class: "ScopeGraph" {
    $field: $dict<string, ScopeNode>: scopes;
    $field: $dict<string, NodeInstance>: instances;

    $fn:"new"() -> ScopeGraph;
    $fn:"add_scope"(ScopeNode scope) -> Result[void, string];
    $fn:"register_instance"(NodeInstance instance) -> Result[void, string];
    $fn:"is_route_permitted"(string src_instance_id, string dst_instance_id) -> bool;
}
```

---

# 4. KETAMA CONSISTENT HASH RING ($lib::sys::cluster::hashring)

Enables stateless, deterministic routing of keys to nodes with minimal redistribution on cluster scaling:

```vetra
$struct: VirtualNode {
    u64 hash_point;
    string physical_node_id;
}

$class: "ConsistentHashRing" {
    $field: u32 virtual_nodes_per_node;
    $field: $list<VirtualNode>: ring;

    $fn:"new"(u32 vnodes_per_host) -> ConsistentHashRing;
    $fn:"add_node"(string physical_node_id) -> void;
    $fn:"remove_node"(string physical_node_id) -> void;
    $fn:"lookup_node"(string key) -> Option<string>;
    $fn:"lookup_n_replicas"(string key, u32 n) -> $list<string>;
}
```

---

# 5. DISTRIBUTED SERVICE DISCOVERY ($lib::sys::cluster::discovery)

```vetra
$struct: ServiceLease {
    string service_name;
    string instance_id;
    string endpoint;
    u64 lease_ttl_ms;
    u64 last_renewed_timestamp;
}

$class: "ServiceDiscoveryClient" {
    $fn:"register_service"(ServiceLease lease) -> Result[void, string];
    $fn:"renew_lease"(string service_name, string instance_id) -> Result[void, string];
    $fn:"discover"(string service_name) -> $list<ServiceLease>;
}
```

---

# 6. FORMAL STATE MACHINE: CLUSTER NODE MEMBERSHIP ($stmac)

The lifecycle of a cluster node registering into the topology is governed by **`cluster_node_membership_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_cluster_node_registering {
    $id: 0;
    $name: "NODE_REGISTERING";
    $desc: "Node contacting discovery service; requesting address band lease";
}

$struct: $state_cluster_lease_granted {
    $id: 1;
    $name: "LEASE_GRANTED";
    $desc: "Overlay IP assigned; scope graph entry validated";
}

$struct: $state_cluster_ring_synchronized {
    $id: 2;
    $name: "RING_SYNCHRONIZED";
    $desc: "Consistent hash ring virtual nodes updated across cluster";
}

$struct: $state_cluster_heartbeat_healthy {
    $id: 3;
    $name: "HEARTBEAT_HEALTHY";
    $desc: "Node operational; emitting periodic health check telemetry";
}

$struct: $state_cluster_node_evicted {
    $id: 4;
    $name: "NODE_EVICTED";
    $desc: "Heartbeat failed; node evicted from hash ring and discovery pool";
}

$struct: $state_cluster_node_draining {
    $id: 5;
    $name: "NODE_DRAINING";
    $desc: "Graceful maintenance drain; virtual nodes migrating to healthy peers";
}

# State machine declaration
$stmac: ($name <- "cluster_node_membership_fsm"; $model <- "cluster-topology") {
    $current_state: &$state_cluster_node_registering;

    $transition: ($from <- &$state_cluster_node_registering, $to <- &$state_cluster_lease_granted, $guard <- (lease_ok == true)) {
        $current_state <- &$state_cluster_lease_granted;
    }

    $transition: ($from <- &$state_cluster_lease_granted, $to <- &$state_cluster_ring_synchronized, $guard <- (vnodes_inserted == true)) {
        $current_state <- &$state_cluster_ring_synchronized;
    }

    $transition: ($from <- &$state_cluster_ring_synchronized, $to <- &$state_cluster_heartbeat_healthy, $guard <- (active == true)) {
        $current_state <- &$state_cluster_heartbeat_healthy;
    }

    $transition: ($from <- &$state_cluster_heartbeat_healthy, $to <- &$state_cluster_node_draining, $guard <- (drain_requested == true)) {
        $current_state <- &$state_cluster_node_draining;
    }

    $transition: ($from <- &$state_cluster_heartbeat_healthy, $to <- &$state_cluster_node_evicted, $guard <- (heartbeat_missed == true)) {
        $current_state <- &$state_cluster_node_evicted;
    }
}
```

---

# 6A. PIPELINED CONSISTENT HASH RING REBALANCING (`$pl` / `$tc`)

```vetra
$pl: ClusterRingRebalancePipeline ($mode: $parallel, $topology: $SIME, $tc: "cluster_ring_tc") {
    $stage: LeaseVerifyStage ($routine: $nano_routine) -> ServiceLease;
    $stage: KetamaVnodeStage ($routine: $micro_routine) -> $list<VirtualNode>;
    $stage: GossipBroadcastStage ($routine: $routine) -> bool;
}
```

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        OverlayAddressPlan,
        ScopeGraph,
        ConsistentHashRing,
        ServiceDiscoveryClient,
        ClusterRingRebalancePipeline
    };
    $struct: {
        AddressBand,
        ScopeNode,
        NodeInstance,
        VirtualNode,
        ServiceLease,
        $state_cluster_node_registering,
        $state_cluster_lease_granted,
        $state_cluster_ring_synchronized,
        $state_cluster_heartbeat_healthy,
        $state_cluster_node_evicted,
        $state_cluster_node_draining
    };
    $enum: {
        ScopeKind
    };
    $stmac: {
        cluster_node_membership_fsm
    }
}
```

---

# 8. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Consistent Hash Ring Partitioning
```vetra
at $env:$path::$installed <- "lib.sys.cluster" get { "ConsistentHashRing" }

$fn:"route_user_to_shard"(string user_id) -> string {
    $var: ConsistentHashRing ring <- ConsistentHashRing.new(160);
    ring.add_node("shard-primary-01");
    ring.add_node("shard-primary-02");
    ring.add_node("shard-primary-03");

    $ret ring.lookup_node(user_id).unwrap();
}
```

---

# 9. TYPED ERROR MODEL & EDGE CASES (`$lib::sys::cluster`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ClusterError` -> `@error_band("E10700..E10719")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10700..E10719")
$enum: ClusterError {
    ErrAddressBandExhausted(u32), # node_type_id exhausted stride capacity
    ErrDuplicateScopeId(string),
    ErrUnknownParentScope(string),
    ErrRouteDeniedByScope(string, string),
    ErrRingEmpty,
    ErrLeaseExpired(string),
    ErrDiscoveryQuorumLost
}

$fn:"cluster_error_message"(ClusterError err) -> string;
```

**Edge cases**:
- `ConsistentHashRing.lookup_n_replicas(key, n)` skips duplicate virtual nodes belonging to the *same* `physical_node_id` so the `n` returned replicas are always `n` distinct physical nodes (or `min(n, physical_node_count)`).
- `ScopeGraph.is_route_permitted` enforces isolation: `GlobalIsolated` and `ClusterIsolated` scopes deny cross-scope routing even to `Neutral` or sibling `Cluster` nodes unless an explicit parent-child hierarchy permits it.
- `ServiceDiscoveryClient.renew_lease` must be called at `<= lease_ttl_ms / 3` to tolerate transient gossip/Raft leader election pauses without triggering `$state_cluster_node_evicted`.

---

# 10. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `OverlayAddressPlan` | yes | yes (mutex-guarded bitmap) | Owns allocated IP bands | `O(1)` allocate/release |
| `ScopeGraph` | yes | yes (RwLock graph) | Owns scope & instance maps | `O(H)` hierarchy check (`H` depth) |
| `ConsistentHashRing` | yes | yes (immutable sorted ring + RwLock) | Owns sorted `VirtualNode` ring | `O(log(N * V))` lookup (`N` nodes, `V` vnodes) |
| `ServiceDiscoveryClient` | yes | yes | Owns Raft/gossip RPC client | Network RTT |

---

# 11. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Ketama Consistent Hash | `libketama` | `uhashring` | `consistent-hash` | Guava `consistentHash` | `ConsistentHashRing` |
| Service Discovery + Lease | `etcd-cpp` / Consul | `python-etcd3` | `etcd-client` | Curator / Consul | `ServiceDiscoveryClient` |
| Scope Topology Graph | custom | `networkx` | `petgraph` | JGraphT | `ScopeGraph` |

---

# 12. PERFORMANCE & PLATFORM NOTES

- **Virtual Nodes**: `vnodes_per_host = 160..256` balances key distribution (`std_dev < 5%`) while keeping `ConsistentHashRing` binary search (`O(log(N * V))`) under `~150 ns` for 100 nodes in L2 cache.

---

# 13. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) `lookup_n_replicas` distinct-node guarantee, (2) `GlobalIsolated` / `ClusterIsolated` cross-route denial, (3) `OverlayAddressPlan` exhaustion + release reuse, (4) `cluster_node_membership_fsm` heartbeat expiry -> eviction.
- Benchmark `ConsistentHashRing.lookup_node` latency (ns) at `10`, `100`, and `1_000` physical nodes.

---

# 14. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { ClusterError };
    $fn: { cluster_error_message }
}
```
