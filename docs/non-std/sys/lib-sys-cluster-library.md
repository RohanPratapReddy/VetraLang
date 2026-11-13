# UNIVERSAL CLUSTER TOPOLOGY, OVERLAY ADDRESSING & DISCOVERY LIBRARY ($lib::sys::cluster)

- **NOTE**: This specification defines the complete Universal Cluster Topology, Overlay Addressing & Discovery Library (`$lib::sys::cluster`). It provides structured overlay address allocation (IPAM), hierarchical scope routing graphs, Ketama consistent hashing rings (plus Maglev, rendezvous/HRW, jump hash and bounded-load placement), and distributed service discovery with leases, watches, SWIM-style gossip membership and phi-accrual failure detection.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model)**: Vetra is Hyper-Async. Every operation in this library that talks to another node (lease registration/renewal, watches, gossip, quorum reads, address-band leases from the discovery quorum) is **`ASYNC`**: it returns `$handle[Result[T, ClusterError]]` and completes via `$intr` / `$intr_cycle`; it never blocks an OS thread. Pure in-memory operations (ring lookup, scope-graph checks, address arithmetic, hashing) are **`COMPUTE`** (non-blocking CPU work on the calling routine). This library owns **no `SYNC-GATE`**; the only gates touched indirectly are the engine-owned atomic `__pipeline__` slot commit when the rebalance pipeline (§6A) hands a batch to the next stage and the constant-time zeroization used when a gossip key is retired. Each API group below states its class in an `Exec` column or comment.
- **NOTE (receivers)**: method signatures keep the dominant `&self` / `&mut self` receiver spelling used by sibling std docs until the owner fixes a receiver notation (see `R2-A3-09`); generics follow `[T]`, containers keep the `$list<T>` / `$dict<K, V>` form used throughout this file.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::cluster`, package `"lib.sys.cluster"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.cluster" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: network transport for gossip/Raft RPC: [`std-net-library.md`](../../std/net/std-net-library.md); NAT traversal of overlay endpoints: [`lib-net-nat-library.md`](../net/lib-net-nat-library.md); edge load balancing in front of a ring: [`lib-net-edge-library.md`](../net/lib-net-edge-library.md); message-queue partition ownership: [`lib-sys-mq-streaming-library.md`](lib-sys-mq-streaming-library.md); replicated storage placement: [`lib-sys-storage-distrib-library.md`](lib-sys-storage-distrib-library.md); process placement: [`lib-sys-proc-sandbox-library.md`](lib-sys-proc-sandbox-library.md); error registry: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

---

## Table of Contents

1. Architecture & Sub-Namespace Layout
2. Overlay Address Planning (`address`)
3. Hierarchical Scope Graph & Routing (`scope`)
4. Consistent Hashing & Placement (`hashring`)
5. Distributed Service Discovery (`discovery`)
6. Formal State Machine: Cluster Node Membership (`$stmac`)
6A. Pipelined Ring Rebalancing (`$pl` / `$tc`)
7. Export Declarations (`$export`)
8. Practical Ingestion & Usage Examples
9. Typed Error Model & Edge Cases
10. Thread-Safety, Ownership, Execution Class & Complexity Summary
11. Equivalent Features in Other Languages / Systems (migration table)
12. Performance & Platform Notes
13. Testing & Benchmark Guidance
14. Addendum Export Declarations

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::cluster` organizes multi-node distributed fabrics into deterministic topological domains:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding | Exec |
| :--- | :--- | :--- | :--- |
| **`$lib::sys::cluster::address`** | Overlay IP address band allocation (stride-based node-type partitioning of a `/8`), CIDR arithmetic, reservations, conflict detection | `$vmem.$tier2_dram` | COMPUTE (band lease ASYNC) |
| **`$lib::sys::cluster::scope`** | Hierarchical scope routing graph (`Global`, `Cluster`, `SubCluster`, `Neutral` + isolated variants) | `$vmem.$tier2_dram` | COMPUTE |
| **`$lib::sys::cluster::hashring`**| Ketama consistent hashing with virtual nodes and minimal migration; Maglev table; rendezvous (HRW); jump hash; bounded-load placement | `$vmem.$tier0_cache` (hot ring snapshot) / `$vmem.$tier2_dram` (builder) | COMPUTE |
| **`$lib::sys::cluster::discovery`**| Distributed service registration, Raft consensus leader leases, heartbeats, watches, SWIM gossip, phi-accrual detector | `$vmem.$tier2_dram` | ASYNC |

Design invariants:

- **Determinism**: given the same ordered set of `(node_id, weight)` pairs, hash function and `vnodes_per_host`, every process builds a bit-identical ring. Ring construction sorts by `(hash_point, physical_node_id)` so ties are broken identically everywhere. This is what allows stateless client-side routing.
- **Immutable snapshots**: readers only ever see a fully built `RingSnapshot` (reference-counted, published with a single atomic pointer swap); membership changes build a new snapshot off to the side, so `lookup_node` is wait-free.
- **Fencing**: every lease and every leader term carries a monotonically increasing `fencing_token` (`u64`); consumers (storage, queues) reject writes carrying a stale token (`ERR_CLUSTER_FENCING_TOKEN_STALE`).
- **Hash functions**: the library never reaches for a dunder or a hidden global hasher; `RingHash` is an explicit `$enum` (§4.1) so ring layout is part of the configuration.

---

# 2. OVERLAY ADDRESS PLANNING ($lib::sys::cluster::address)

Provides deterministic loopback / overlay address allocation partitioning a `/8` address block (default `10.0.0.0/8` = 16,777,216 addresses; IPv6 mode uses a `/48` ULA prefix inside `fd00::/8`). The `/8` is divided into **bands** by node type: each node type owns a contiguous band whose size is `stride_octets` multiples of `2^8` addresses, so the band for a node type is derivable without any lookup table (`band_start = base + node_type_id * band_size`).

## 2.1 Types

```vetra
$struct: AddressBand {
    string band_name;
    string start_ip;
    string end_ip;
    u64 total_capacity;
    u32 stride_octets;
}

$enum: AddressFamily : u8 { V4 = 4, V6 = 6 }

$struct: OverlayCidr {
    AddressFamily family;
    string network;          # canonical text form, e.g. "10.0.0.0"
    u8 prefix_len;           # 0..=32 (V4) or 0..=128 (V6)
}

$struct: AddressReservation {
    string ip_address;
    string owner_instance_id;
    u64 fencing_token;
    u64 expires_at_ms;       # 0 = permanent (static infrastructure address)
}

$struct: AddressPlanConfig {
    OverlayCidr block;                 # default 10.0.0.0/8
    u32 band_size_log2;                # addresses per node type = 2^band_size_log2 (default 16 -> 65,536)
    u64 reservation_ttl_ms;            # soft reservations auto-expire (default 300_000)
    bool reserve_network_and_broadcast;# skip .0 and last address of every /24 (default false for overlay IPs)
}
```

## 2.2 `OverlayAddressPlan`

```vetra
$class: "OverlayAddressPlan" {
    $field: $list<AddressBand>: bands;

    $static $fn:"new"() -> OverlayAddressPlan;                                            # COMPUTE; default 10.0.0.0/8, 256 bands of 65,536
    $static $fn:"with_config"(AddressPlanConfig cfg) -> Result[OverlayAddressPlan, ClusterError];     # COMPUTE; ERR_CLUSTER_INVALID_CIDR
    $fn:"allocate_node_address"(&mut self, u32 node_type_id, u32 instance_index) -> Result[string, string];   # COMPUTE (original signature; see allocate_checked)
    $fn:"allocate_checked"(&mut self, u32 node_type_id, u32 instance_index) -> Result[AddressReservation, ClusterError];  # COMPUTE; deterministic: same (type, index) -> same address
    $fn:"allocate_next_free"(&mut self, u32 node_type_id) -> Result[AddressReservation, ClusterError];  # COMPUTE; first-fit via bitmap scan with trailing-zero count
    $fn:"lease_band"(&mut self, u32 node_type_id, u64 ttl_ms) -> $handle[Result[AddressBand, ClusterError]];  # ASYNC; band ownership is agreed through the discovery quorum
    $fn:"release_node_address"(&mut self, string ip_address) -> void;                    # COMPUTE; idempotent
    $fn:"get_band_for_ip"(&self, string ip_address) -> Option[string];                   # COMPUTE; O(1) arithmetic, no table
    $fn:"contains"(&self, string ip_address) -> bool;                                    # COMPUTE
    $fn:"utilization"(&self, u32 node_type_id) -> f64;                                   # COMPUTE; used/total in 0.0..=1.0
    $fn:"detect_conflict"(&self, &$list<string> observed_ips) -> $list<string>;          # COMPUTE; addresses claimed by more than one instance
    $fn:"snapshot"(&self) -> $buf[u8];                                                   # COMPUTE; canonical binary form (bitmaps + reservations) for Raft log / checkpoint
    $static $fn:"restore"(&$buf[u8] snap) -> Result[OverlayAddressPlan, ClusterError];   # COMPUTE; ERR_CLUSTER_INVALID_CONFIG on version mismatch
}
```

Semantics and invariants:

1. `allocate_node_address(t, i)` maps to `band_start(t) + i`; it fails with `ERR_CLUSTER_ADDRESS_BAND_EXHAUSTED` when `i >= band_capacity(t)` (default `65_536 - 2` when `reserve_network_and_broadcast` is true). `release_node_address` clears the bitmap bit; the address becomes immediately reusable (no quarantine) unless `reservation_ttl_ms > 0`, in which case it is held in `Released` state for that TTL so stale routes cannot be hijacked.
2. Bitmap storage: one bit per address, 8 KiB per default band, held in `$tier2_dram`; `allocate_next_free` scans 64-bit words (`O(band/64)` worst case, `O(1)` amortised with a per-band "first free word" hint).
3. `allocate_checked` is idempotent for the same `(owner_instance_id, node_type_id, instance_index)` triple and returns the existing reservation; a different owner claiming the same slot yields `ERR_CLUSTER_ADDRESS_CONFLICT`.
4. IPv4 mode never hands out `0.0.0.0/8`, `127.0.0.0/8`, `169.254.0.0/16`, `224.0.0.0/4` or `255.255.255.255`; `with_config` rejects a base block overlapping them (`ERR_CLUSTER_INVALID_CIDR`).

---

# 3. HIERARCHICAL SCOPE GRAPH & ROUTING ($lib::sys::cluster::scope)

Represents topological authorization boundaries across multi-tenant nodes. The scope graph is a **forest** (each scope has at most one parent); cycles are rejected at insertion (`ERR_CLUSTER_SCOPE_CYCLE`).

## 3.1 Types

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
    Option[string] parent_scope_id;
}

$struct: NodeInstance {
    string instance_id;
    u32 node_type;
    string scope_id;
    string overlay_ip;
    u16 service_port;
}

$enum: RouteVerdict : u8 {
    Permitted = 0,
    DeniedIsolation = 1,        # an *Isolated scope separates the endpoints
    DeniedNoCommonAncestor = 2, # different trees of the forest
    DeniedUnknownInstance = 3
}

$struct: RouteExplanation {
    RouteVerdict verdict;
    Option[string] common_ancestor;   # scope id of the lowest common ancestor
    $list<string> path;               # scope ids from src up to the LCA and down to dst
    Option[string] blocking_scope;    # the isolated scope that denied the route
}
```

## 3.2 Routing rules (normative)

| Source scope kind | Destination scope kind | Permitted? | Rule |
| :--- | :--- | :-: | :--- |
| any | same scope id | yes | intra-scope traffic is always permitted |
| `Global` | `Global`, `Cluster`, `SubCluster`, `Neutral` | yes | `Global` is the root of non-isolated space |
| `GlobalIsolated` | anything other than itself and its descendants | no | isolation: only the isolated scope and its own descendants route among themselves |
| `Cluster` | `Cluster` sibling | yes | siblings under the same `Global` ancestor |
| `ClusterIsolated` | sibling `Cluster` / `Neutral` | no | denied even to `Neutral`; only explicit parent-child hierarchy permits it |
| `SubCluster` | another `SubCluster` | yes iff the lowest common ancestor is not isolated | |
| `Neutral` | any non-isolated scope | yes | `Neutral` is a pass-through relay scope (shared services such as DNS, NTP, discovery) |

An isolated scope is **transparent downwards**: a `ClusterIsolated` scope still routes to its own `SubCluster` children and to its parent chain's explicitly peered scopes; it denies everything else.

## 3.3 `ScopeGraph`

```vetra
$class: "ScopeGraph" {
    $field: $dict<string, ScopeNode>: scopes;
    $field: $dict<string, NodeInstance>: instances;

    $static $fn:"new"() -> ScopeGraph;
    $fn:"add_scope"(&mut self, ScopeNode scope) -> Result[void, string];                  # COMPUTE; original signature
    $fn:"add_scope_checked"(&mut self, ScopeNode scope) -> Result[void, ClusterError];     # COMPUTE; ERR_CLUSTER_DUPLICATE_SCOPE_ID / UNKNOWN_PARENT_SCOPE / SCOPE_CYCLE
    $fn:"remove_scope"(&mut self, string scope_id) -> Result[void, ClusterError];          # COMPUTE; refuses while the scope has children or instances
    $fn:"register_instance"(&mut self, NodeInstance instance) -> Result[void, string];     # COMPUTE; original signature
    $fn:"deregister_instance"(&mut self, string instance_id) -> bool;                      # COMPUTE
    $fn:"is_route_permitted"(&self, string src_instance_id, string dst_instance_id) -> bool;   # COMPUTE; O(H)
    $fn:"explain_route"(&self, string src_instance_id, string dst_instance_id) -> RouteExplanation;  # COMPUTE; for audit logs and `$test` oracles
    $fn:"ancestors"(&self, string scope_id) -> $list<string>;                              # COMPUTE; nearest-first
    $fn:"descendants"(&self, string scope_id) -> $list<string>;                            # COMPUTE; BFS order
    $fn:"instances_in"(&self, string scope_id, bool recursive) -> $list<NodeInstance>;     # COMPUTE
    $fn:"peer"(&mut self, string scope_a, string scope_b) -> Result[void, ClusterError];   # COMPUTE; explicit exception that lets two isolated scopes route (symmetric)
}
```

`is_route_permitted` is defined as `explain_route(...).verdict == Permitted`. Complexity: lowest-common-ancestor by depth equalisation, `O(H)` with `H` = max scope depth (typically `<= 4`), no allocation on the fast path.

---

# 4. CONSISTENT HASHING & PLACEMENT ($lib::sys::cluster::hashring)

Enables stateless, deterministic routing of keys to nodes with minimal redistribution on cluster scaling. When a node is added to or removed from an `N`-node ring only about `1/N` of the keys move (versus `(N-1)/N` for `hash(key) % N`).

## 4.1 Ring construction and hash selection

```vetra
$enum: RingHash : u8 {
    KetamaMd5 = 0,     # libketama compatible: 4 x 32-bit points per MD5 digest of "<node>-<i>" (40 digests/host -> 160 points)
    Xxh3_64 = 1,       # default: 64-bit points, fastest
    Blake3_64 = 2,     # keyed-hash capable, resists adversarial key flooding
    Fnv1a_64 = 3       # legacy interop only
}

$struct: VirtualNode {
    u64 hash_point;
    string physical_node_id;
}

$struct: RingNode {
    string node_id;
    u32 weight;            # relative capacity; vnodes = vnodes_per_host * weight / 100 (weight 100 = 1.0x)
    string zone;           # optional failure-domain label ("" = none), used by lookup_n_replicas_zoned
}

$struct: RingSnapshot {
    u64 revision;          # increments on every membership change
    u32 node_count;
    u64 point_count;       # node_count * vnodes (weighted)
}

$struct: RingConfig {
    u32 vnodes_per_host;   # default 160
    RingHash hash;         # default Xxh3_64
    u64 hash_seed;         # mixed into every hash; 0 = unkeyed
    f64 bounded_load_c;    # 0.0 = disabled; typical 1.25 (see 4.3)
}
```

`KetamaMd5` reproduces libketama points exactly: for virtual index `i` in `0..vnodes_per_host/4`, `digest = MD5("<host>-<i>")`, and each of the four little-endian 32-bit words of the digest is one ring point. Points are stored as `u64` (zero-extended) so a single ring type serves every hash.

## 4.2 `ConsistentHashRing`

```vetra
$class: "ConsistentHashRing" {
    $field: u32 virtual_nodes_per_node;
    $field: $list<VirtualNode>: ring;

    $static $fn:"new"(u32 vnodes_per_host) -> ConsistentHashRing;                          # COMPUTE; Xxh3_64, unweighted
    $static $fn:"with_config"(RingConfig cfg) -> ConsistentHashRing;                       # COMPUTE
    $fn:"add_node"(&mut self, string physical_node_id) -> void;                            # COMPUTE; weight 100
    $fn:"add_node_weighted"(&mut self, RingNode node) -> Result[void, ClusterError];       # COMPUTE; ERR_CLUSTER_INVALID_WEIGHT when weight == 0
    $fn:"remove_node"(&mut self, string physical_node_id) -> void;                         # COMPUTE; idempotent
    $fn:"lookup_node"(&self, string key) -> Option[string];                                # COMPUTE; None only when the ring is empty
    $fn:"lookup_n_replicas"(&self, string key, u32 n) -> $list<string>;                    # COMPUTE; distinct physical nodes, clockwise from the key
    $fn:"lookup_n_replicas_zoned"(&self, string key, u32 n) -> $list<string>;              # COMPUTE; prefers distinct zones first, then distinct nodes
    $fn:"lookup_checked"(&self, string key) -> Result[string, ClusterError];               # COMPUTE; ERR_CLUSTER_RING_EMPTY
    $fn:"lookup_hash"(&self, u64 key_hash) -> Option[string];                              # COMPUTE; skips re-hashing when the caller already has a stable 64-bit key
    $fn:"snapshot"(&self) -> RingSnapshot;                                                 # COMPUTE; O(1) Arc-style clone
    $fn:"diff"(&self, &ConsistentHashRing other) -> RingDelta;                             # COMPUTE; fraction of the keyspace that changes owner
    $fn:"node_count"(&self) -> u32;                                                        # COMPUTE
    $fn:"load_report"(&self, u64 sample_keys) -> $list<(string, f64)>;                     # COMPUTE; share of the keyspace per node (analytic from arc lengths when sample_keys == 0)
}

$struct: RingDelta {
    f64 moved_fraction;                 # 0.0..=1.0
    $list<(string, string, f64)> flows; # (from_node, to_node, keyspace fraction)
}
```

Algorithm: `add_node_weighted` generates `vnodes_per_host * weight / 100` points, inserts them into the sorted `ring` (`O(V log(NV))`, amortised by batching through a `RingBuilder`), and republishes the snapshot. `lookup_node` computes `h = hash(key)` and binary-searches the first `hash_point >= h`, wrapping to index 0 (`O(log(N*V))`, no allocation). `lookup_n_replicas` walks clockwise collecting distinct `physical_node_id`s and stops after `min(n, node_count)` distinct nodes.

## 4.3 Alternative placement strategies

All strategies implement the common trait so callers can switch strategies without touching call sites:

```vetra
$trait: "Placement" {
    $fn:"place"(&self, string key) -> Option[string];
    $fn:"place_n"(&self, string key, u32 n) -> $list<string>;
    $fn:"set_nodes"(&mut self, $list<RingNode> nodes) -> void;
    $fn:"strategy_name"(&self) -> string;
}

$class: "MaglevTable" implements "Placement" {
    # Google Maglev: permutation-based lookup table of prime size M (default 65_537); lookup is a single array index (O(1)),
    # minimal-disruption property is weaker than Ketama (~1-2% extra churn) but load is within 1.0x +- 1/M.
    $static $fn:"new"(u32 table_size_prime) -> Result[MaglevTable, ClusterError];          # ERR_CLUSTER_INVALID_CONFIG when not prime
    $fn:"table"(&self) -> &$buf[u32];
}

$class: "RendezvousHash" implements "Placement" {
    # Highest-Random-Weight: score(node, key) = hash(node, key) ^ weight; O(N) per lookup, perfect balance, ideal for N <= 64.
    $static $fn:"new"(RingHash hash) -> RendezvousHash;
}

$class: "JumpHash" {
    # Lamping & Veach: O(ln N) time, zero memory, but nodes can only be added/removed at the end of a dense 0..N-1 bucket numbering.
    $static $fn:"bucket"(u64 key_hash, u32 num_buckets) -> u32;                              # COMPUTE
}

$class: "BoundedLoadRing" implements "Placement" {
    # Mirrokni-Thorup-Zadimoghaddam: no node may hold more than ceil(c * average_load) keys; overflow keys walk clockwise.
    $static $fn:"new"(ConsistentHashRing base, f64 c) -> Result[BoundedLoadRing, ClusterError];   # ERR_CLUSTER_BOUNDED_LOAD_UNSATISFIABLE when c < 1.0
    $fn:"acquire"(&mut self, string key) -> Result[string, ClusterError];                    # COMPUTE; increments the chosen node's load counter
    $fn:"release"(&mut self, string key, string node_id) -> void;                            # COMPUTE
}
```

| Strategy | Lookup | Memory | Churn on add/remove | Balance | Best for |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ConsistentHashRing` (Ketama) | `O(log NV)` | `O(NV)` | `~1/N` | std-dev `< 5%` at 160 vnodes | caches, sharded stores |
| `MaglevTable` | `O(1)` | `O(M)` | `~1/N` + small extra | `1 +- 1/M` | L4 load balancers |
| `RendezvousHash` | `O(N)` | `O(N)` | exactly `1/N` | perfect in expectation | small clusters, replica sets |
| `JumpHash` | `O(ln N)` | `O(1)` | exactly `1/N` | perfect | dense shard ids |
| `BoundedLoadRing` | `O(log NV + walk)` | `O(NV + N)` | `~1/N` | hard cap `c x avg` | hot-key mitigation |

---

# 5. DISTRIBUTED SERVICE DISCOVERY ($lib::sys::cluster::discovery)

Service discovery is built on a Raft-replicated registry (the same lease model as etcd v3 and Consul sessions): a `ServiceLease` is attached to a registry entry and the entry disappears when the lease expires. **All network-facing calls are `ASYNC`.**

## 5.1 Types

```vetra
$struct: ServiceLease {
    string service_name;
    string instance_id;
    string endpoint;
    u64 lease_ttl_ms;
    u64 last_renewed_timestamp;
}

$struct: ServiceInstanceMeta {
    ServiceLease lease;
    $dict<string, string> tags;       # e.g. {"zone": "eu-1a", "version": "2.4.1"}
    u32 weight;                       # for weighted ring/placement
    u64 fencing_token;                # monotonically increasing per registration
    u64 registry_revision;            # Raft log index at which the entry was last modified
}

$enum: HealthStatus : u8 { Passing = 0, Warning = 1, Critical = 2, Unknown = 3 }

$struct: HealthCheckSpec {
    string check_id;
    string kind;                      # "tcp", "http", "grpc", "ttl", "udp-ping"
    string target;
    u64 interval_ms;
    u64 timeout_ms;
    u32 failures_before_critical;     # default 3
    u32 successes_before_passing;     # default 2
    u64 deregister_critical_after_ms; # 0 = never auto-deregister
}

$enum: WatchEventKind : u8 { Put = 0, Delete = 1, LeaseExpired = 2, HealthChanged = 3 }

$struct: WatchEvent {
    WatchEventKind kind;
    ServiceInstanceMeta instance;
    u64 revision;
}

$struct: LeaderTerm {
    string leader_instance_id;
    u64 term;                         # Raft term
    u64 fencing_token;
    u64 lease_expires_at_ms;
}

$struct: DiscoveryConfig {
    $list<string> seed_endpoints;     # Raft peers / gossip seeds
    u64 request_timeout_ms;           # default 1_500
    u32 max_inflight;                 # default 256
    u64 gossip_interval_ms;           # default 200 (SWIM protocol period)
    u32 gossip_fanout;                # default 3 (indirect probes k)
    f64 phi_threshold;                # phi-accrual suspicion threshold, default 8.0
    Option[$buf[u8, 32]] gossip_key;  # 256-bit symmetric key; zeroized on drop
}
```

## 5.2 `ServiceDiscoveryClient`

```vetra
$class: "ServiceDiscoveryClient" {
    $static $fn:"connect"(DiscoveryConfig cfg) -> $handle[Result[ServiceDiscoveryClient, ClusterError]];      # ASYNC
    $fn:"register_service"(&self, ServiceLease lease) -> Result[void, string];                                  # original synchronous-looking signature; see register_async
    $fn:"register_async"(&self, ServiceInstanceMeta meta, Option[HealthCheckSpec] check) -> $handle[Result[ServiceInstanceMeta, ClusterError]];  # ASYNC (quorum write)
    $fn:"renew_lease"(&self, string service_name, string instance_id) -> Result[void, string];                  # original signature; see renew_async
    $fn:"renew_async"(&self, string service_name, string instance_id) -> $handle[Result[u64, ClusterError]];   # ASYNC; returns the new expiry; ERR_CLUSTER_LEASE_EXPIRED / LEASE_NOT_OWNED
    $fn:"deregister_async"(&self, string service_name, string instance_id) -> $handle[Result[void, ClusterError]];   # ASYNC
    $fn:"discover"(&self, string service_name) -> $list<ServiceLease>;                                          # COMPUTE: answered from the local watch-fed cache (stale-by-at-most one heartbeat)
    $fn:"discover_consistent"(&self, string service_name) -> $handle[Result[$list<ServiceInstanceMeta>, ClusterError]];  # ASYNC linearizable read (ReadIndex); ERR_CLUSTER_DISCOVERY_QUORUM_LOST
    $fn:"watch"(&self, string service_name, u64 from_revision) -> $stream[WatchEvent];                          # ASYNC stream (PENDING R2-F3-07); ERR_CLUSTER_WATCH_COMPACTED surfaces as a terminal stream error
    $fn:"elect"(&self, string election_name, string candidate_id, u64 ttl_ms) -> $handle[Result[LeaderTerm, ClusterError]];  # ASYNC; resolves when this candidate becomes leader
    $fn:"resign"(&self, string election_name, LeaderTerm term) -> $handle[Result[void, ClusterError]];          # ASYNC
    $fn:"health"(&self, string service_name) -> $handle[Result[$list<(string, HealthStatus)>, ClusterError]];   # ASYNC
    $fn:"ring_for"(&self, string service_name) -> ConsistentHashRing;                                           # COMPUTE: builds a ring from the cached healthy instance set (weights from ServiceInstanceMeta.weight)
}
```

Semantics:

1. **Lease renewal cadence**: callers must renew at `<= lease_ttl_ms / 3`. With a three-times margin one lost heartbeat plus one Raft leader election (typically `150..500 ms`) still leaves a full period before expiry. The built-in `KeepAlive` helper (a `$routine`) does this automatically with jitter `+-10%`.
2. **Local cache**: `discover` reads an `$tier2_dram` map kept consistent by a background `watch` stream; reads never touch the network. `discover_consistent` pays one quorum round trip.
3. **Elections** follow the etcd/Chubby model: candidates create a key under `election_name` bound to their lease; the lowest revision wins; the term and `fencing_token` are returned, and every downstream write must carry the token.
4. **Quorum loss**: when a majority of seed endpoints is unreachable, writes complete with `ERR_CLUSTER_DISCOVERY_QUORUM_LOST`; reads from the local cache still succeed (marked stale through `ServiceInstanceMeta.registry_revision` not advancing).

## 5.3 SWIM gossip membership & phi-accrual failure detection

Large clusters (> 100 nodes) use the SWIM protocol (Das, Gupta, Motivala) with the Lifeguard extensions (as in HashiCorp memberlist) to complement or replace Raft-based registration.

```vetra
$enum: MemberState : u8 { Alive = 0, Suspect = 1, Dead = 2, Left = 3 }

$struct: GossipMember {
    string node_id;
    string endpoint;
    MemberState state;
    u64 incarnation;                  # refuted by the member itself bumping its incarnation
    $dict<string, string> meta;
}

$class: "GossipMembership" {
    $static $fn:"join"(DiscoveryConfig cfg, GossipMember self_member) -> $handle[Result[GossipMembership, ClusterError]];  # ASYNC
    $fn:"members"(&self) -> $list<GossipMember>;                                       # COMPUTE: local view
    $fn:"leave"(&self, u64 broadcast_timeout_ms) -> $handle[Result[void, ClusterError]]; # ASYNC; broadcasts Left and waits for propagation
    $fn:"on_change"(&self) -> $stream[GossipMember];                                   # ASYNC stream
    $fn:"update_meta"(&self, $dict<string, string> meta) -> $handle[Result[void, ClusterError]];
}

$class: "PhiAccrualDetector" {
    # Hayashibara et al.: phi = -log10(P(heartbeat later than now)), estimated from a sliding window of inter-arrival times.
    $static $fn:"new"(u32 window, f64 min_std_dev_ms, u64 acceptable_pause_ms) -> PhiAccrualDetector;
    $fn:"heartbeat"(&mut self, u64 now_ms) -> void;                                    # COMPUTE
    $fn:"phi"(&self, u64 now_ms) -> f64;                                               # COMPUTE; 0.0 until two heartbeats were seen
    $fn:"is_available"(&self, u64 now_ms, f64 threshold) -> bool;                      # COMPUTE; phi < threshold
}
```

Protocol parameters: one direct probe per period, then `gossip_fanout` indirect probes through random peers, then `Suspect` with a suspicion timeout of `suspicion_mult * log10(N+1) * period` (default `suspicion_mult = 4`). Messages are AEAD-encrypted (ChaCha20-Poly1305) with `gossip_key`; a message that fails authentication yields `ERR_CLUSTER_GOSSIP_AUTH_FAILED` (counted and dropped, never answered).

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

    $transition: ($from <- &$state_cluster_node_draining, $to <- &$state_cluster_node_evicted, $guard <- (drain_complete == true || drain_timeout == true)) {
        $current_state <- &$state_cluster_node_evicted;
    }

    $transition: ($from <- &$state_cluster_node_evicted, $to <- &$state_cluster_node_registering, $guard <- (rejoin_requested == true)) {
        $current_state <- &$state_cluster_node_registering;
    }
}
```

Transition table (guards are plain booleans set by the owning routine; every transition is an ordinary state write, no gate):

| From | To | Guard | Side effects |
| :--- | :--- | :--- | :--- |
| `registering` | `lease_granted` | `lease_ok` | band/address reserved (`OverlayAddressPlan.allocate_checked`), `ScopeGraph.register_instance` |
| `lease_granted` | `ring_synchronized` | `vnodes_inserted` | `ConsistentHashRing.add_node_weighted` published as new snapshot |
| `ring_synchronized` | `heartbeat_healthy` | `active` | `KeepAlive` routine started |
| `heartbeat_healthy` | `draining` | `drain_requested` | node removed from `lookup_*` for new keys; existing keys handed off (§6A) |
| `heartbeat_healthy` | `evicted` | `heartbeat_missed` | lease expired or phi `>= phi_threshold`; node removed from ring and discovery pool |
| `draining` | `evicted` | `drain_complete` or `drain_timeout` | resources released; address reservation enters TTL quarantine |
| `evicted` | `registering` | `rejoin_requested` | a rejoining node gets a fresh `fencing_token`; its old token is permanently stale |

---

# 6A. PIPELINED CONSISTENT HASH RING REBALANCING (`$pl` / `$tc`)

Membership change triggers a three-stage pipeline: verify the joining lease, generate the new virtual nodes, then broadcast the resulting snapshot through gossip. Stages run as `$parallel` over the `$SIME` topology under the dedicated traffic controller.

```vetra
$pl: ClusterRingRebalancePipeline ($mode: $parallel, $topology: $SIME, $tc: "cluster_ring_tc") {
    $stage: LeaseVerifyStage ($routine: $nano_routine) -> ServiceLease;
    $stage: KetamaVnodeStage ($routine: $micro_routine) -> $list<VirtualNode>;
    $stage: GossipBroadcastStage ($routine: $routine) -> bool;
}
```

Stage contracts: `LeaseVerifyStage` (`$nano_routine`, `COMPUTE` + one cache lookup) rejects stale `fencing_token`s; `KetamaVnodeStage` (`$micro_routine`, `COMPUTE`, `O(V log(NV))`) produces the points and the `RingDelta`; `GossipBroadcastStage` (`$routine`, `ASYNC`) disseminates the snapshot revision. Back-pressure is applied by the `cluster_ring_tc` traffic controller: at most one rebalance batch is in flight per ring (batches coalesce while one runs), so a flapping node cannot cause a rebalance storm; the pipeline hand-off between stages is the engine's atomic slot commit (a `SYNC-GATE` owned by the engine, not by this library).

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        OverlayAddressPlan,
        ScopeGraph,
        ConsistentHashRing,
        MaglevTable,
        RendezvousHash,
        JumpHash,
        BoundedLoadRing,
        ServiceDiscoveryClient,
        GossipMembership,
        PhiAccrualDetector,
        ClusterRingRebalancePipeline
    };
    $trait: {
        Placement
    };
    $struct: {
        AddressBand,
        OverlayCidr,
        AddressReservation,
        AddressPlanConfig,
        ScopeNode,
        NodeInstance,
        RouteExplanation,
        VirtualNode,
        RingNode,
        RingConfig,
        RingDelta,
        ServiceLease,
        ServiceInstanceMeta,
        HealthCheckSpec,
        WatchEvent,
        LeaderTerm,
        DiscoveryConfig,
        GossipMember,
        ClusterErrorDetail,
        $state_cluster_node_registering,
        $state_cluster_lease_granted,
        $state_cluster_ring_synchronized,
        $state_cluster_heartbeat_healthy,
        $state_cluster_node_evicted,
        $state_cluster_node_draining
    };
    $enum: {
        ScopeKind,
        AddressFamily,
        RouteVerdict,
        RingHash,
        HealthStatus,
        WatchEventKind,
        MemberState
    };
    $stmac: {
        cluster_node_membership_fsm
    }
}
```

(`ClusterError`, `RingSnapshot` and the helper functions are exported by the additive block in §14.)

---

# 8. PRACTICAL INGESTION & USAGE EXAMPLES

## 8.1 Consistent Hash Ring Partitioning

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

## 8.2 Weighted, zone-aware replica placement with a diff report

```vetra
at $env:$path::$installed <- "lib.sys.cluster" get { "ConsistentHashRing", "RingConfig", "RingNode", "RingHash" }

$fn:"plan_replicas_after_scale_out"(string key) -> Result[$list<string>, ClusterError] {
    $var: ConsistentHashRing before <- ConsistentHashRing.with_config(RingConfig(
        vnodes_per_host: 160, hash: RingHash::Xxh3_64, hash_seed: 0u64, bounded_load_c: 0.0));
    before.add_node_weighted(RingNode(node_id: "kv-a1", weight: 100, zone: "eu-1a"))?;
    before.add_node_weighted(RingNode(node_id: "kv-b1", weight: 100, zone: "eu-1b"))?;
    before.add_node_weighted(RingNode(node_id: "kv-c1", weight: 200, zone: "eu-1c"))?;   # twice the capacity

    $var: ConsistentHashRing after <- ConsistentHashRing.with_config(RingConfig(
        vnodes_per_host: 160, hash: RingHash::Xxh3_64, hash_seed: 0u64, bounded_load_c: 0.0));
    after.add_node_weighted(RingNode(node_id: "kv-a1", weight: 100, zone: "eu-1a"))?;
    after.add_node_weighted(RingNode(node_id: "kv-b1", weight: 100, zone: "eu-1b"))?;
    after.add_node_weighted(RingNode(node_id: "kv-c1", weight: 200, zone: "eu-1c"))?;
    after.add_node_weighted(RingNode(node_id: "kv-a2", weight: 100, zone: "eu-1a"))?;    # scale-out

    $var: RingDelta delta <- before.diff(&after);
    # Adding one 100-weight node to a 400-weight cluster should move ~100/500 = 20% of the keyspace.
    assert(delta.moved_fraction > 0.15 && delta.moved_fraction < 0.25);

    $ret Ok(after.lookup_n_replicas_zoned(key, 3));      # three replicas in three different zones when possible
}
```

## 8.3 Register, keep alive, watch, and elect (all ASYNC)

```vetra
at $env:$path::$installed <- "lib.sys.cluster" get {
    "ServiceDiscoveryClient", "DiscoveryConfig", "ServiceInstanceMeta", "ServiceLease", "HealthCheckSpec", "WatchEventKind"
}

$async $fn:"run_worker"(string instance_id, string endpoint) -> Result[void, ClusterError] {
    $var: ServiceDiscoveryClient sd <- $await ServiceDiscoveryClient.connect(DiscoveryConfig(
        seed_endpoints: ["10.0.1.1:2380", "10.0.1.2:2380", "10.0.1.3:2380"],
        request_timeout_ms: 1500u64, max_inflight: 256u32, gossip_interval_ms: 200u64,
        gossip_fanout: 3u32, phi_threshold: 8.0, gossip_key: None))?;

    $var: ServiceInstanceMeta me <- $await sd.register_async(
        ServiceInstanceMeta(
            lease: ServiceLease(service_name: "ingest", instance_id: instance_id, endpoint: endpoint,
                                lease_ttl_ms: 9000u64, last_renewed_timestamp: 0u64),
            tags: {"zone": "eu-1a"}, weight: 100u32, fencing_token: 0u64, registry_revision: 0u64),
        Some(HealthCheckSpec(check_id: "ingest-tcp", kind: "tcp", target: endpoint, interval_ms: 2000u64,
                             timeout_ms: 500u64, failures_before_critical: 3u32, successes_before_passing: 2u32,
                             deregister_critical_after_ms: 60000u64)))?;

    # Renew at ttl/3 = 3000 ms; one missed heartbeat and one Raft election still fit inside the TTL.
    $var: $stream[WatchEvent] events <- sd.watch("ingest", me.registry_revision);
    $for: ev in events {
        $match: ev.kind {
            WatchEventKind::LeaseExpired => $std::io::println("peer {ev.instance.lease.instance_id} expired"),
            _ => {}
        }
        $await sd.renew_async("ingest", instance_id)?;
    }
    $ret Ok(());
}
```

> **PENDING CONVENTION (R2-F3-07)**: `$stream[T]` and `$for: x in stream` (async iteration) are used as proposed in that gap; `$async $fn` follows the dominant sibling form (see follow-up A5 "unverified identifiers").

---

# 9. TYPED ERROR MODEL & EDGE CASES (`$lib::sys::cluster`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ClusterError` -> `@error_band("E10700..E10719")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10700..E10719")
$enum: ClusterError : u16 {
    ERR_CLUSTER_ADDRESS_BAND_EXHAUSTED  = 10700,   # node_type_id exhausted stride capacity (was ErrAddressBandExhausted(u32))
    ERR_CLUSTER_DUPLICATE_SCOPE_ID      = 10701,   # (was ErrDuplicateScopeId)
    ERR_CLUSTER_UNKNOWN_PARENT_SCOPE    = 10702,   # (was ErrUnknownParentScope)
    ERR_CLUSTER_ROUTE_DENIED_BY_SCOPE   = 10703,   # (was ErrRouteDeniedByScope)
    ERR_CLUSTER_RING_EMPTY              = 10704,   # lookup on a ring with zero nodes (was ErrRingEmpty)
    ERR_CLUSTER_LEASE_EXPIRED           = 10705,   # (was ErrLeaseExpired)
    ERR_CLUSTER_DISCOVERY_QUORUM_LOST   = 10706,   # majority of seed endpoints unreachable (was ErrDiscoveryQuorumLost)
    ERR_CLUSTER_SCOPE_CYCLE             = 10707,   # inserting the scope would create a parent cycle
    ERR_CLUSTER_ADDRESS_NOT_ALLOCATED   = 10708,   # release/lookup of an address that is not allocated
    ERR_CLUSTER_ADDRESS_CONFLICT        = 10709,   # slot already owned by a different instance
    ERR_CLUSTER_INVALID_CIDR            = 10710,   # unparsable, overlapping reserved ranges, or prefix out of range
    ERR_CLUSTER_UNKNOWN_NODE            = 10711,   # node_id not present in ring / scope graph
    ERR_CLUSTER_INVALID_WEIGHT          = 10712,   # weight == 0 or vnodes_per_host * weight / 100 == 0
    ERR_CLUSTER_FENCING_TOKEN_STALE     = 10713,   # token lower than the registry's current token
    ERR_CLUSTER_WATCH_COMPACTED         = 10714,   # from_revision older than the compacted revision; resync required
    ERR_CLUSTER_SERVICE_NOT_FOUND       = 10715,
    ERR_CLUSTER_LEASE_NOT_OWNED         = 10716,   # renew/deregister by an instance that does not own the lease
    ERR_CLUSTER_BOUNDED_LOAD_UNSATISFIABLE = 10717,# c < 1.0, or every node is at its cap
    ERR_CLUSTER_GOSSIP_AUTH_FAILED      = 10718,   # AEAD tag mismatch on a gossip datagram
    ERR_CLUSTER_INVALID_CONFIG          = 10719    # non-prime Maglev size, empty seed list, snapshot version mismatch, ...
}

$struct: ClusterErrorDetail {      # payload that the original variants carried (enum variants with explicit discriminants cannot hold payloads)
    ClusterError code;
    string subject;                # scope id / ip / node id / service name
    u64 a;                         # e.g. node_type_id, acked replicas, stale token
    u64 b;                         # e.g. required majority, current token
}

$fn:"cluster_error_message"(ClusterError err) -> string;
$fn:"cluster_error_detail_message"(&ClusterErrorDetail d) -> string;
$fn:"cluster_error_is_retryable"(ClusterError err) -> bool;     # true for QUORUM_LOST, WATCH_COMPACTED (after resync), LEASE_EXPIRED (after re-register)
```

All 20 codes of the band are now used; further variants require a second band to be claimed through `band-claims.txt`.


> **PENDING CONVENTION (R2-H1-04)**: conventions forbid mixing explicit discriminants with payloads (`oop-and-meta-programming.md` §enum rules), so the payload-carrying variants of the original draft keep their data in a structured error diagnostic attached to the returned `Err` (documented here as the `ClusterErrorDetail` struct); a normative `$diag` attachment API for error values is not yet defined.

**Edge cases**:
- `ConsistentHashRing.lookup_n_replicas(key, n)` skips duplicate virtual nodes belonging to the *same* `physical_node_id` so the `n` returned replicas are always `n` distinct physical nodes (or `min(n, physical_node_count)`). `lookup_n_replicas_zoned` first fills distinct zones, then distinct nodes in already-used zones.
- `ScopeGraph.is_route_permitted` enforces isolation: `GlobalIsolated` and `ClusterIsolated` scopes deny cross-scope routing even to `Neutral` or sibling `Cluster` nodes unless an explicit parent-child hierarchy permits it or an explicit `peer(a, b)` was recorded.
- `ServiceDiscoveryClient.renew_lease` must be called at `<= lease_ttl_ms / 3` to tolerate transient gossip/Raft leader election pauses without triggering `$state_cluster_node_evicted`.
- **Ring with one node**: every key maps to it; `lookup_n_replicas(key, 3)` returns a single-element list (no error).
- **Hash collisions**: two virtual nodes with the same `hash_point` are ordered by `physical_node_id`; the lexicographically smaller wins the point, deterministically on every process.
- **Clock skew**: lease expiry is evaluated on the registry leader's monotonic clock; clients never compare their wall clock with `expires_at_ms` (they compute `renew_at = now_monotonic + ttl/3`).
- **Split brain**: a minority partition cannot renew leases, so its members reach `$state_cluster_node_evicted` after `lease_ttl_ms`; their stale `fencing_token`s are rejected by every downstream service after the partition heals.
- **Address reuse race**: a released address stays in TTL quarantine (`reservation_ttl_ms`) so a late packet addressed to the old owner cannot reach the new one.
- **Maglev** with `M <= 100 * N` degrades balance; `with_config` warns (`INFO` diagnostic, not an error) when `M < 100 * N`.

---

# 10. THREAD-SAFETY, OWNERSHIP, EXECUTION CLASS & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity | Exec |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `OverlayAddressPlan` | yes | yes (mutex-guarded bitmap) | Owns allocated IP bands | `O(1)` allocate/release; `O(B/64)` first-fit | COMPUTE (`lease_band` ASYNC) |
| `ScopeGraph` | yes | yes (RwLock graph) | Owns scope & instance maps | `O(H)` hierarchy check (`H` depth) | COMPUTE |
| `ConsistentHashRing` | yes | yes (immutable sorted ring + RwLock; snapshots wait-free) | Owns sorted `VirtualNode` ring | `O(log(N * V))` lookup (`N` nodes, `V` vnodes); `O(V log(NV))` add/remove | COMPUTE |
| `MaglevTable` | yes | yes (immutable after build) | Owns `M`-entry `u32` table | `O(1)` lookup; `O(M * N)` build | COMPUTE |
| `RendezvousHash` / `JumpHash` | yes | yes | node list / none | `O(N)` / `O(ln N)` | COMPUTE |
| `BoundedLoadRing` | yes | yes (atomic per-node counters) | Owns counters | `O(log NV)` expected | COMPUTE |
| `ServiceDiscoveryClient` | yes | yes | Owns Raft/gossip RPC client | Network RTT (1 quorum round trip per write) | ASYNC |
| `GossipMembership` | yes | yes | Owns UDP/TCP gossip sockets + key (zeroized on drop) | `O(log N)` dissemination rounds | ASYNC |
| `PhiAccrualDetector` | yes | no (single-writer per peer) | Owns sample window | `O(1)` per heartbeat; `O(W)` phi | COMPUTE |

---

# 11. EQUIVALENT FEATURES IN OTHER LANGUAGES / SYSTEMS (migration table)

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Ketama Consistent Hash | `libketama` | `uhashring`, `hash_ring` | `consistent-hash`, `hashring` | Guava `Hashing.consistentHash` (jump hash) | `ConsistentHashRing` (`RingHash::KetamaMd5` is libketama compatible) |
| Maglev | Envoy `MaglevLoadBalancer` | none | none | none | `MaglevTable` |
| Rendezvous (HRW) | `libhrw` | `rendezvous` | `rendezvous-hash` | `HashingUtils` (custom) | `RendezvousHash` |
| Jump hash | Google `jump_consistent_hash` | `jump-consistent-hash` | `jump-consistent-hash` | Guava `consistentHash` | `JumpHash.bucket` |
| Bounded-load hashing | HAProxy `hash-balance-factor` | none | none | none | `BoundedLoadRing` |
| Service Discovery + Lease | `etcd-cpp-apiv3` / Consul | `python-etcd3`, `python-consul` | `etcd-client`, `rs-consul` | Curator / Consul / Eureka | `ServiceDiscoveryClient` |
| Leader election | `etcd` concurrency API | `etcd3.Lock`, `kazoo.Election` | `etcd-client` election | Curator `LeaderLatch` | `ServiceDiscoveryClient.elect` |
| SWIM gossip | `serf`/`memberlist` (Go C bindings) | `swim-protocol` | `memberlist`, `foca` | `jgroups`, `scalecube-cluster` | `GossipMembership` |
| Phi accrual | Akka (JVM) | none | `phi-accrual` | Akka `PhiAccrualFailureDetector`, Cassandra | `PhiAccrualDetector` |
| IPAM / CIDR math | `inet_pton`, `libipaddr` | `ipaddress`, `netaddr` | `ipnet`, `cidr` | `commons-net` `SubnetUtils` | `OverlayAddressPlan`, `OverlayCidr` |
| Scope / topology graph | custom | `networkx` | `petgraph` | JGraphT | `ScopeGraph` |
| Kubernetes EndpointSlice / Consul catalog | client-go (C bindings) | `kubernetes` | `kube-rs` | `fabric8` | `ServiceDiscoveryClient.watch` |

Not provided: ZooKeeper ZAB (Vetra uses Raft), DNS-SRV zone serving (see [`lib-net-edge-library.md`](../net/lib-net-edge-library.md)), hierarchical Chord/Kademlia DHT routing tables (Vetra's ring is full-membership, not logarithmic-hop).

---

# 12. PERFORMANCE & PLATFORM NOTES

- **Virtual Nodes**: `vnodes_per_host = 160..256` balances key distribution (`std_dev < 5%`) while keeping `ConsistentHashRing` binary search (`O(log(N * V))`) under `~150 ns` for 100 nodes in L2 cache. With `V = 160`, `N = 100` the ring holds 16,000 points = 256 KB (`u64 point` + `u32 node index`), which fits a 512 KB L2; above `N*V = 64K` points the ring should be pinned in `$tier0_cache`-resident huge pages or switched to `MaglevTable`.
- **Lookup fast path**: `lookup_hash(h)` with a pre-hashed key skips hashing (`~20 ns` saved for `Xxh3_64`); on x86-64 the binary search uses branchless `cmov` steps, on ARM64 `csel`.
- **Rebuild cost**: adding a node re-sorts only the new points (merge of two sorted runs, `O(NV)`); a 1,000-node ring with 160 vnodes rebuilds in `< 5 ms` and is published via a single pointer swap (no reader stalls).
- **Discovery**: one quorum write is one Raft round trip (`1 RTT` + fsync of the leader log; batch up to 64 entries per round). `discover` from the local cache is a hash-map hit. Gossip bandwidth is `O(1)` per node per period (one probe + piggybacked updates, ~512 B/datagram).
- **Platforms**: the library is pure Vetra over `$std::net`/`$std::time`; there is no platform-specific code. Hash kernels use AVX2/NEON accelerated `Xxh3_64` and BLAKE3 from `$std::hash` when available.

---

# 13. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) `lookup_n_replicas` distinct-node guarantee, (2) `GlobalIsolated` / `ClusterIsolated` cross-route denial, (3) `OverlayAddressPlan` exhaustion + release reuse, (4) `cluster_node_membership_fsm` heartbeat expiry -> eviction, (5) libketama known-answer vectors for `RingHash::KetamaMd5`, (6) minimal disruption (`moved_fraction ~ 1/N +- 5%`), (7) `PhiAccrualDetector` on recorded heartbeat traces, (8) fencing-token rejection after a partition heals.

```vetra
$test: "ring_adds_one_node_moves_about_one_nth" {
    $var: ConsistentHashRing a <- ConsistentHashRing.new(160);
    for (i in 0..9) { a.add_node("n{i}"); }
    $var: ConsistentHashRing b <- ConsistentHashRing.new(160);
    for (i in 0..10) { b.add_node("n{i}"); }
    $var: RingDelta d <- a.diff(&b);
    assert(d.moved_fraction > 0.07 && d.moved_fraction < 0.15);   # ~1/10 expected
}

$test: "isolated_cluster_denies_neutral" {
    $var: ScopeGraph g <- ScopeGraph.new();
    g.add_scope_checked(ScopeNode(scope_id: "root", kind: ScopeKind::Global, parent_scope_id: None)).unwrap();
    g.add_scope_checked(ScopeNode(scope_id: "c1", kind: ScopeKind::ClusterIsolated, parent_scope_id: Some("root"))).unwrap();
    g.add_scope_checked(ScopeNode(scope_id: "dns", kind: ScopeKind::Neutral, parent_scope_id: Some("root"))).unwrap();
    g.register_instance(NodeInstance(instance_id: "a", node_type: 1u32, scope_id: "c1", overlay_ip: "10.1.0.1", service_port: 80u16)).unwrap();
    g.register_instance(NodeInstance(instance_id: "d", node_type: 2u32, scope_id: "dns", overlay_ip: "10.2.0.1", service_port: 53u16)).unwrap();
    assert(g.explain_route("a", "d").verdict == RouteVerdict::DeniedIsolation);
    assert(g.explain_route("a", "d").blocking_scope == Some("c1"));
}

$test: "address_band_exhaustion_then_release_reuses_slot" {
    $var: OverlayAddressPlan p <- OverlayAddressPlan.with_config(AddressPlanConfig(
        block: OverlayCidr(family: AddressFamily::V4, network: "10.0.0.0", prefix_len: 8u8),
        band_size_log2: 2u32, reservation_ttl_ms: 0u64, reserve_network_and_broadcast: false)).unwrap();
    for (i in 0..4) { p.allocate_checked(7u32, i).unwrap(); }
    assert(p.allocate_checked(7u32, 4u32).unwrap_err() == ClusterError::ERR_CLUSTER_ADDRESS_BAND_EXHAUSTED);
    p.release_node_address("10.0.0.30");   # band 7 starts at 10.0.0.28 (7 * 2^2), index 2
    assert(p.allocate_next_free(7u32).is_ok());
}

$bench: "ring_lookup_node_100_nodes"(iterations: 1000000, warmup: 10000) {
    black_box(ring_100.lookup_node("user:424242"));
}
$bench: "ring_lookup_node_1000_nodes"(iterations: 1000000, warmup: 10000) {
    black_box(ring_1000.lookup_node("user:424242"));
}
```

- Benchmark `ConsistentHashRing.lookup_node` latency (ns) at `10`, `100`, and `1_000` physical nodes; `MaglevTable` build time at `M = 65_537`, `N = 1000`; gossip convergence rounds to infect `N = 1000` nodes (expect `~log2(N) + 3`).

---

# 14. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { ClusterError };
    $struct: { RingSnapshot };
    $fn: { cluster_error_message, cluster_error_detail_message, cluster_error_is_retryable }
}
```
