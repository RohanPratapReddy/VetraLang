# UNIVERSAL STATEFUL NETWORK ADDRESS TRANSLATION & FLOW ROUTING LIBRARY ($lib::net::nat)

- **NOTE**: This specification defines the complete Universal Stateful Network Address Translation & Flow Routing Library (`$lib::net::nat`). It provides high-performance packet rewriting (SNAT / DNAT / masquerade / redirect / NETMAP / NAT64 / NPTv6), bi-directional hash flow routing, RFC 4787 / 5382 / 5508 mapping & filtering behaviours, TCP/UDP/ICMP connection tracking, port-block (CGN) allocation, PCP / NAT-PMP port forwarding, permission mask intersection, multi-domain translation, and interrupt-flagged session revocation.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model, round 2)**: Vetra is Hyper-Async. The per-packet fast path (`translate_forward`, `translate_reverse`, `lookup_by_flow`, `create_binding`, checksum adjustment, `compute_effective_permissions`) is **`COMPUTE`**: it runs inline on the calling `$nano_routine`/`$pico_routine`, touches only pre-allocated slab memory and atomics, and never parks. Management operations that talk to the kernel, to a peer, or to a NAT-control protocol (`revoke_session`, `PortMappingService::*`, `export_flows`, table resize) are **`ASYNC`** and return `$handle[Result[T, NatError]]`. The only synchronous part of any call here is the **top-half ISR acknowledge plus atomic pipeline-slot commit** performed by `nat-revoke` (`SYNC-GATE`, < 50 ns); the library adds no other gates.
- **NOTE (receivers)**: Method signatures carry no receiver parameter; the instance is reached through `$cslf` in bodies (owner receiver decision R3-1). Former `Result[T, string]` / `Option<T>` spellings are now `Result[T, NatError]` / `Option[T]`.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::net::nat`, package `"lib.net.nat"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.net.nat" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: edge ingress / firewall that fronts this engine: [`lib-net-edge-library.md`](lib-net-edge-library.md); socket/packet types: [`$std::net`](../../std/net/std-net-library.md); interrupt delivery for `nat-revoke`: [`std-interrupts-library.md`](../../std/systems/std-interrupts-library.md); network engine data path: [`network-engine.md`](../../engines/network-engine.md); sandbox/cluster use of per-tenant NAT scopes: [`lib-sys-cluster-library.md`](../sys/lib-sys-cluster-library.md), [`lib-virt-container-library.md`](../virt/lib-virt-container-library.md).

---

## Table of contents

1. Architecture & sub-namespace layout
2. The 8 universal NAT verbs (`verbs`)
3. Core structs & multi-key flow indexing (`table`)
4. NAT types, mapping/filtering behaviour & port allocation (`policy`)
5. The `StatefulNatEngine` class
6. Packet rewrite, checksums, fragments & ICMP (`rewrite`)
7. Connection tracking & timeouts
8. NAT64 / NPTv6 / hairpin / port forwarding (PCP, NAT-PMP)
9. Permission mask intersection & scope ladders
10. Formal state machine: NAT binding lifecycle (`$stmac`)
11. Pipelined packet rewrite & flow routing (`$pl` / `$tc`)
12. Export declarations (`$export`)
13. Practical ingestion & usage examples
14. Typed error model & edge cases
15. Thread-safety, ownership, execution class & complexity summary
16. Equivalent features in other languages / systems (migration table)
17. Performance & platform notes
18. Testing & benchmark guidance
19. Addendum export declarations (`$export`)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::net::nat` provides microsecond-level packet rewrite and bi-directional session state tracking:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::net::nat::verbs`** | 8 standard NAT translation verbs (create, translate, lookup, elevate, revoke, expire) | `$vmem.$tier0_cache` |
| **`$lib::net::nat::table`** | Lock-free bi-directional flow table indexing (FLOW, FORWARD, REVERSE hash keys), address/port pools, per-subscriber port blocks | `$vmem.$tier2_dram` |
| **`$lib::net::nat::rewrite`**| Zero-copy packet header rewriting, incremental checksum recalculation (IPv4/IPv6, TCP, UDP, ICMP), fragment & ICMP-error handling, NAT64 header translation | `$vmem.$tier0_cache` |
| **`$lib::net::nat::policy`** | NAT type selection (mapping/filtering behaviour), port allocation strategy, scope ladder enforcement, permission mask intersection, and domain rescoping | `$vmem.$tier2_dram` |
| **`$lib::net::nat::portmap`** | PCP (RFC 6887) / NAT-PMP (RFC 6886) port-forward service, static DNAT rules, hairpinning | `$vmem.$tier2_dram` |

---

# 2. THE 8 UNIVERSAL NAT VERBS ($lib::net::nat::verbs)

The stateful NAT engine is driven by 8 canonical verbs:

| Verb | Opcode | Role | Interrupt Flag | Exec class | Description |
| :--- | :--- | :--- | :---: | :-: | :--- |
| **`nat-nop`** | `0xA4000A00` | Keepalive | False | COMPUTE | Liveness check; refreshes timeout without state modification |
| **`nat-create-binding`** | `0xA40B0A01` | Allocation | False | COMPUTE | Allocates new internal <-> external session binding from memory pool |
| **`nat-translate-fwd`** | `0xA4080A02` | Egress | False | COMPUTE | Rewrites packet from internal source scope to external routed scope |
| **`nat-translate-rev`** | `0xA4030A03` | Ingress | False | COMPUTE | Rewrites reply packet from external source scope to internal destination scope |
| **`nat-lookup`** | `0xA4040A04` | Inspection | False | COMPUTE | Resolves FLOW/FORWARD/REVERSE keys without mutating binding state |
| **`nat-elevate`** | `0xA40A0A05` | Privilege | False | COMPUTE | Elevates session scope permissions subject to authorization gate |
| **`nat-revoke`** | `0xF4030A06` | Teardown | **True (CRITICAL)** | ASYNC (top half SYNC-GATE) | Immediate session revocation; triggers kernel interrupt dispatch |
| **`nat-expire`** | `0xA4030A07` | Reclamation | False | COMPUTE | Timeout expiration returning session structures back to pool |

- Verb dispatch is by opcode; an unknown opcode is rejected by the engine before any table access (`ERR_NAT_NOT_SUPPORTED`).
- `nat-nop` refreshes the idle timer exactly like a data packet in either direction (it is the sanctioned keepalive for long-idle but legitimate flows such as SSH or database sessions).

---

# 3. CORE STRUCTS & MULTI-KEY FLOW INDEXING

## 3.1 Flow Keys & Translated Field Descriptors
```vetra
$struct: FlowKey {
    u64 session_hash;           # Bi-directional invariant session identifier
}

$struct: ForwardKey {
    string internal_source_ip;
    u16 internal_source_port;
    string external_dest_ip;
    u16 external_dest_port;
    u8 protocol;
}

$struct: ReverseKey {
    string external_source_ip;
    u16 external_source_port;
    string mapped_public_ip;
    u16 mapped_public_port;
    u8 protocol;
}

$struct: PermissionMask {
    u64 allowed_operations;
    u32 security_domain;
    bool is_elevated;
}

$struct: NatBinding {
    u64 binding_id;
    FlowKey flow_key;
    ForwardKey forward_key;
    ReverseKey reverse_key;
    PermissionMask permission_mask;
    u64 created_timestamp;
    u64 last_active_timestamp;
    u64 lifetime_seconds;
    u32 ingress_scope;
    u32 egress_scope;
    u8 tcp_state;               # TcpTrackState ordinal (0 for non-TCP)
    u64 packets_fwd;
    u64 packets_rev;
    u64 bytes_fwd;
    u64 bytes_rev;
}
```

## 3.2 Flow table layout

- **`FlowKey.session_hash`** is `siphash13(key, canonical(5-tuple))` where the canonical form orders the two endpoints lexicographically, so the **same hash identifies both directions** (bi-directional invariant). The per-boot 128-bit `key` makes hash-flooding attacks infeasible.
- **Three indexes, one slab entry**: `FORWARD` (`ForwardKey` -> binding, used for egress lookup), `REVERSE` (`ReverseKey` -> binding, used for ingress), and `FLOW` (`session_hash` -> binding, used for control-plane lookup/revoke). Entries are inserted into all three or none (transactional publish by a single release-store of the slab slot generation counter).
- Hash table: open addressing with cuckoo/bucketized (`8` slots per cache line, 2 candidate buckets), grown only by explicit `resize_table` (ASYNC); the fast path never allocates. IPv4 addresses are stored as `u32`, IPv6 as `u128`, in the slab; the `string` fields in the keys above are the public API form and are parsed once at the boundary.
- Slab entries are `128 B` (two cache lines): line 0 holds the hot translation fields + `tcp_state` + `last_active`, line 1 holds counters and permission mask.

---

# 4. NAT TYPES, MAPPING/FILTERING BEHAVIOUR & PORT ALLOCATION ($lib::net::nat::policy)

```vetra
$enum: NatMode : u8 {
    Snat = 1,           # explicit source address/pool
    Masquerade = 2,     # SNAT to the egress interface's current address
    Dnat = 3,           # destination rewrite (port forward / VIP)
    Redirect = 4,       # DNAT to the local host address
    Netmap = 5,         # 1:1 prefix translation preserving host bits
    Nat64 = 6,          # IPv6 clients -> IPv4 servers (RFC 6146)
    Npt66 = 7           # IPv6-to-IPv6 prefix translation (RFC 6296), checksum-neutral
}

$enum: MappingBehavior {
    EndpointIndependent,      # RFC 4787 EIM: same internal (ip,port) -> same external (ip,port) for any destination ("cone")
    AddressDependent,         # ADM: mapping varies per destination IP
    AddressPortDependent      # APDM: per destination (ip,port) -> symmetric NAT
}

$enum: FilteringBehavior {
    EndpointIndependent,      # any external host may send to the mapped port (full cone)
    AddressDependent,         # only hosts the internal endpoint has sent to (restricted cone)
    AddressPortDependent      # only exact (ip,port) it has sent to (port-restricted)
}

$enum: PortAllocStrategy {
    PreserveThenRandom,       # try the same port first (RFC 4787 REQ-3), else random in range
    SequentialPerHost,        # next-free scan per internal host
    RandomizedRange,          # uniform random in [lo, hi] with retries (default; resists port prediction)
    PortBlock                 # deterministic per-subscriber block (RFC 7422), logging-free CGN
}

$struct: PortRange { u16 lo; u16 hi; }

$struct: NatPoolConfig {
    NatMode mode;
    $list[string] external_addresses;         # pool; "198.51.100.0/28" expands to /28 hosts
    PortRange ports;                          # default 1024..65535; 0..1023 never allocated unless explicit
    MappingBehavior mapping;                  # default EndpointIndependent
    FilteringBehavior filtering;              # default AddressPortDependent
    PortAllocStrategy alloc;                  # default RandomizedRange
    bool hairpinning;                         # RFC 4787 REQ-9: internal->external-mapped->internal, default true
    bool paired_pooling;                      # RFC 4787 REQ-2: one internal host keeps one external IP, default true
    u32 port_block_size;                      # PortBlock only, default 512
    u32 max_bindings_per_subscriber;          # quota, default 4096 (0 = unlimited)
    u32 udp_timeout_s;                        # default 120 (RFC 4787 REQ-5 min 120)
    u32 udp_stream_timeout_s;                 # default 300 once bidirectional
    u32 tcp_established_timeout_s;            # default 7440 (RFC 5382 REQ-5 min 7440 = 2h4m)
    u32 tcp_transitory_timeout_s;             # default 240 (RFC 5382 REQ-5)
    u32 icmp_timeout_s;                       # default 60 (RFC 5508)
}
```

## 4.1 Mapping x filtering = classic NAT classification

| Mapping | Filtering | Classic name (RFC 3489) | P2P hole punching | Used for |
| :--- | :--- | :--- | :--- | :--- |
| EIM | EIF (`EndpointIndependent`) | Full cone | trivial | servers with fixed forwards (DNAT) |
| EIM | ADF (`AddressDependent`) | Restricted cone | works with simultaneous open | friendly home-router profile |
| EIM | APDF (`AddressPortDependent`) | Port-restricted cone | works with simultaneous open | **default** for Vetra egress pools |
| ADM / APDM | any | Symmetric | requires relay (TURN) | maximum isolation / multi-tenant egress |

Port prediction note: with `APDM` + `RandomizedRange` an attacker cannot predict the mapped port of a new flow; with `SequentialPerHost` and `APDM` the allocated ports are guessable by +1 steps (documented trade-off; never the default).

## 4.2 Port allocation rules

1. `PreserveThenRandom`: use the internal source port if free for `(ext_ip, proto)`; else fall back to random. Parity (even/odd) and the `< 1024` vs `>= 1024` class are preserved (RFC 4787 REQ-4).
2. Allocation draws from `NatPoolConfig.ports` for `(external_ip, protocol)`; a per-`(ip, proto)` bitmap (`8 KiB` for 65536 ports) with a rotating hint pointer is used, so a successful attempt is `O(1)` expected up to ~ 90% occupancy; beyond that, a word-wise `trailing_zeros` scan (`O(64 / 64)` per word).
3. The ICMP echo `identifier` is the "port" for ICMP queries (RFC 5508).
4. `PortBlock`: subscriber `i` of a `/N` internal prefix deterministically maps to `(external_ip[i / blocks_per_ip], block[i % blocks_per_ip])`; no per-flow log is needed (RFC 7422); exhausting the block returns `ERR_NAT_PORT_BLOCK_QUOTA_EXCEEDED` unless overflow blocks are enabled.
5. Exhaustion order: first try the same external IP, then other pool addresses (only if `paired_pooling == false`), then fail with `ERR_NAT_PORT_EXHAUSTED`.

---

# 5. THE `StatefulNatEngine` CLASS

Encapsulates lock-free session tables and hardware-accelerated packet rewriting:

```vetra
$struct: NatStats {
    u64 bindings_active;
    u64 bindings_created;
    u64 bindings_expired;
    u64 bindings_revoked;
    u64 translate_fwd_ok;
    u64 translate_rev_ok;
    u64 translate_miss;            # packets with no binding and no create-on-miss permission
    u64 port_exhaustion_events;
    u64 checksum_invalid;
    u64 table_load_permille;       # occupancy 0..1000
}

$struct: FlowExportRecord {         # IPFIX NAT events (RFC 8158 style): create / delete
    u64 binding_id;
    u64 timestamp_ns;
    u8  event;                     # 1 = create, 2 = delete, 3 = quota exceeded
    ForwardKey forward_key;
    string mapped_ip;
    u16 mapped_port;
}

$class: "StatefulNatEngine" {
    $field: u64 max_bindings;
    $field: u64 default_timeout_seconds;

    $fn:"new"(u64 max_bindings, u64 timeout_seconds) -> StatefulNatEngine;                          # COMPUTE: pre-allocates the slab in $tier2_dram
    $fn:"with_pool"(u64 max_bindings, NatPoolConfig pool) -> Result[StatefulNatEngine, NatError];   # COMPUTE: validates pools/port ranges/timeouts (ERR_NAT_INVALID_CONFIG)

    # Verb implementations
    $fn:"create_binding"(ForwardKey fwd_key, string mapped_ip, u16 mapped_port, PermissionMask mask) -> Result[NatBinding, NatError];  # COMPUTE: explicit mapping (static / DNAT / port-forward)
    $fn:"allocate_binding"(ForwardKey fwd_key, PermissionMask mask) -> Result[NatBinding, NatError];                                  # COMPUTE: mapped endpoint chosen by the pool policy (4.2)
    $fn:"translate_forward"(&mut $buf[u8] packet_bytes) -> Result[bool, NatError];                  # COMPUTE: Ok(false) = no binding & create-on-miss disabled (caller drops/forwards unchanged)
    $fn:"translate_reverse"(&mut $buf[u8] packet_bytes) -> Result[bool, NatError];                  # COMPUTE
    $fn:"lookup_by_flow"(FlowKey key) -> Option[NatBinding];                                        # COMPUTE
    $fn:"lookup_by_forward"(ForwardKey key) -> Option[NatBinding];                                  # COMPUTE
    $fn:"lookup_by_reverse"(ReverseKey key) -> Option[NatBinding];                                  # COMPUTE
    $fn:"elevate_session"(u64 binding_id, PermissionMask new_mask) -> Result[void, NatError];       # COMPUTE: nat-elevate; ERR_NAT_ELEVATION_DENIED unless the policy gate admits it
    $fn:"revoke_session"(u64 binding_id) -> $handle[Result[void, NatError]];                        # ASYNC (top half SYNC-GATE): CRITICAL interrupt
    $fn:"reap_expired_sessions"() -> u64;                                                           # COMPUTE: bounded work per call (budget parameter on reap_expired_budgeted)
    $fn:"reap_expired_budgeted"(u32 max_entries) -> u64;                                            # COMPUTE: for tick $pico_routine
    $fn:"stats"() -> NatStats;                                                                 # COMPUTE
    $fn:"export_flows"(u32 max_records) -> $handle[Result[$list[FlowExportRecord], NatError]];      # ASYNC: drains the event ring to a collector
    $fn:"resize_table"(u64 new_max_bindings) -> $handle[Result[void, NatError]];                    # ASYNC: allocates the new slab, rehashes incrementally, atomically swaps
    $fn:"flush"() -> $handle[Result[u64, NatError]];                                                # ASYNC: revokes every binding in the engine; returns count
}
```

- `create_binding` validates that `mapped_ip` belongs to a configured pool (else `ERR_NAT_INVALID_CONFIG`), that `(mapped_ip, mapped_port, protocol)` is free (`ERR_NAT_BINDING_COLLISION`), and that the slab is not full (`ERR_NAT_TABLE_FULL`).
- Create-on-miss: `translate_forward` on an outbound packet with no binding calls `allocate_binding` iff the packet is a legal opener for its protocol (TCP `SYN` without `ACK`, any UDP datagram, ICMP echo request). A mid-stream TCP packet with no binding is `ERR_NAT_TCP_STATE_INVALID` (a "mid-stream pickup" can be enabled with `lenient_tcp = true` for failover).
- `reap_expired_sessions` is amortised by the timing wheel (Section 7); it never scans the whole table.

---

# 6. PACKET REWRITE, CHECKSUMS, FRAGMENTS & ICMP ($lib::net::nat::rewrite)

## 6.1 Rewrite algorithm (per packet, `COMPUTE`)

1. Parse L3: IPv4 (`IHL >= 5`, total length consistent) or IPv6 (walk extension headers up to the transport header, max 8 headers); shorter-than-header buffers -> `ERR_NAT_MALFORMED_PACKET_HEADER`.
2. Parse L4 ports/ICMP identifier; unknown protocols (`!= 1, 6, 17, 58`) -> `ERR_NAT_UNSUPPORTED_PROTOCOL(proto)` (SCTP/DCCP need explicit support; `GRE`/`ESP` use the single-flow-per-address "protocol NAT" path when enabled).
3. Look up the binding (`FORWARD` for egress, `REVERSE` for ingress). Update `last_active_timestamp`, counters, and the TCP tracking state (Section 7).
4. Rewrite address and port fields in place; adjust IPv4 header checksum and L4 checksum **incrementally** (RFC 1624 Eq. 3: `HC' = ~(~HC + ~m + m')`) per changed 16-bit word, `O(1)` regardless of payload size. IPv6 has no header checksum; only the L4 pseudo-header delta is applied. UDP checksum `0` (IPv4 only) is left `0`; for IPv6 UDP a zero checksum is invalid and is recomputed.
5. Optional checksum verification (`verify_checksums = true`) of the *incoming* L3/L4 checksums happens *before* the rewrite (`ERR_NAT_CHECKSUM_INVALID`); with hardware offload (`CHECKSUM_PARTIAL`) the pseudo-header partial sum is adjusted instead.
6. Decrement TTL / hop limit only if the engine is configured as a router hop (`decrement_ttl = true`, default for gateway mode).

## 6.2 Fragments

- **IPv4**: only the first fragment carries L4 ports, so non-first fragments cannot be matched by 5-tuple. The engine keeps a small `(src, dst, id, proto) -> binding` fragment cache (default `4096` entries, `30 s`), populated from the first fragment. A non-first fragment with no entry is queued up to `3` fragments / `2 s` waiting for the first, then dropped with `ERR_NAT_FRAGMENT_REASSEMBLY_FAILED`. Optional full virtual reassembly is available for filters that must see the whole datagram.
- **IPv6**: only the Fragment extension header's first fragment contains the transport header; same cache applied on `(src, dst, fragment id)`.
- Path MTU: after NAT64 (Section 8.1) and when adding no headers, the engine does not change packet length for NAT44; for NAT64 where the IPv6 header is 20 B larger it emits ICMP `Fragmentation Needed` / `Packet Too Big` as appropriate.

## 6.3 ICMP

- **Query messages** (echo `8/0`, timestamp, `128/129` for ICMPv6) are tracked as flows using `identifier` as the port.
- **Error messages** (dest unreachable, time exceeded, parameter problem, packet too big) contain an embedded copy of the offending packet header: the engine looks up the **embedded** 5-tuple (reverse direction), rewrites the *outer* IP addresses **and** the embedded IP/L4 header, and fixes both checksums, per RFC 5508 §4.3 / RFC 3022 §4.3. An error whose embedded flow has no binding is dropped (`ERR_NAT_ICMP_ERROR_UNMATCHED`) — it is never forwarded with internal addresses (information leak).

---

# 7. CONNECTION TRACKING & TIMEOUTS

```vetra
$enum: TcpTrackState : u8 {
    None = 0,
    SynSent = 1,        # outbound SYN seen
    SynRecv = 2,        # simultaneous open (SYN from outside before SYN/ACK)
    Established = 3,    # three-way handshake complete
    FinWait = 4,        # first FIN seen
    CloseWait = 5,      # FIN from the other side acknowledged
    LastAck = 6,
    TimeWait = 7,
    Close = 8           # RST observed
}
```

| Protocol / state | Timeout (default) | Source |
| :--- | :--- | :--- |
| TCP `SynSent` / `SynRecv` | `tcp_transitory_timeout_s` (240 s; 6 s after first `SYN` unanswered when `fast_syn_expire`) | RFC 5382 REQ-5 |
| TCP `Established` | `tcp_established_timeout_s` (7440 s) | RFC 5382 REQ-5 |
| TCP `FinWait`/`CloseWait`/`LastAck` | 240 s | RFC 5382 |
| TCP `TimeWait` | 120 s (2 x MSL), shortened to `tcp_time_wait_s` when the port pair cannot be reused | RFC 793 / 5382 |
| TCP `Close` (after RST) | 10 s | Linux `nf_conntrack_tcp_timeout_close` |
| UDP unidirectional | `udp_timeout_s` (120 s) | RFC 4787 REQ-5 |
| UDP bidirectional ("stream") | `udp_stream_timeout_s` (300 s) | Linux-style assured timeout |
| UDP DNS (dst port 53) | 30 s, binding dropped on first reply | RFC 4787 REQ-5 note |
| ICMP query | `icmp_timeout_s` (60 s); closed on first reply for echo | RFC 5508 §3.2 (timeout <= 60 s) |

- **TCP window tracking**: the engine tracks per-direction `end` (highest ACKed + window) and `maxwin` with SACK-aware scaling (window-scale option learned from the handshake) to reject out-of-window segments (`ERR_NAT_TCP_STATE_INVALID`) — blocks blind RST/SYN injection.
- **Timer structure**: hierarchical timing wheel with `1 s` resolution and `4` levels (`64 x 64 x 64 x 64`); `last_active` is *lazy*: a data packet just stores the new timestamp, and the wheel re-queues the entry only when its slot fires and `now < last_active + timeout` (refresh without per-packet wheel operations).
- `reap_expired_sessions` returns the count of bindings moved `$state_nat_translating_active -> $state_nat_expired -> $state_nat_unbound`; expired bindings' `(ip, port)` become allocatable again after the `quarantine_ms` interval (default `0` for UDP, `2 x MSL / 4` for TCP) to prevent late-segment misdelivery.

---

# 8. NAT64 / NPTv6 / HAIRPIN / PORT FORWARDING

## 8.1 NAT64 (RFC 6146 / 6052)

IPv6-only clients reach IPv4 servers via the well-known prefix `64:ff9b::/96` or a network-specific prefix (`/32, /40, /48, /56, /64, /96`); the engine embeds/extracts the IPv4 address by the RFC 6052 layout (skipping bits 64..71 for `/40..`/`/56`), translates headers per RFC 7915 (SIIT: TTL/hop limit, traffic class <-> TOS, flow label dropped, fragment header <-> DF/MF/ID, ICMPv4 <-> ICMPv6 type/code mapping, MTU handling), and keeps a stateful binding per flow for port multiplexing. `ERR_NAT_TRANSLATION64_FAILED` signals an address that cannot be embedded (e.g. private IPv4 destination when `block_rfc1918_nat64 = true`) or an unmappable ICMP type.
464XLAT (RFC 6877) uses the same engine in `Siit` (stateless) mode for the CLAT and `Nat64` for the PLAT.

## 8.2 NPTv6 (RFC 6296)

`Npt66` swaps the /48 (or other) prefix with a checksum-neutral adjustment of the lowest nonzero 16-bit subnet word, so **no L4 checksum rewrite** is required and the mapping is stateless and reversible; transport protocols embedding addresses (rare) are unsupported.

## 8.3 Hairpinning

With `hairpinning = true`, an internal host that connects to another internal host's *external mapped* address is translated twice: DNAT to the internal target and SNAT of the source to the pool address (so the reply returns through the NAT, RFC 4787 REQ-9 "external source IP address and port"). If the resulting source equals the destination of the loop, the packet is dropped with `ERR_NAT_HAIRPIN_LOOP`.

## 8.4 Port forwarding service (`$lib::net::nat::portmap`)

```vetra
$struct: PortMappingRequest {
    string internal_ip;
    u16 internal_port;
    u8 protocol;
    Option[u16] suggested_external_port;
    u32 lifetime_seconds;                 # PCP/NAT-PMP lifetime; 0 = delete
    Option[string] third_party_ip;        # PCP THIRD_PARTY option
}

$struct: PortMappingGrant {
    u16 external_port;
    string external_ip;
    u32 granted_lifetime_seconds;
    u64 binding_id;
}

$class: "PortMappingService" {
    $fn:"new"(&StatefulNatEngine engine, u32 max_lifetime_seconds) -> PortMappingService;               # COMPUTE
    $fn:"map"(PortMappingRequest req) -> $handle[Result[PortMappingGrant, NatError]];                    # ASYNC: PCP MAP / NAT-PMP map; installs a DNAT binding via create_binding
    $fn:"unmap"(u64 binding_id) -> $handle[Result[void, NatError]];                                      # ASYNC
    $fn:"serve_udp"(u16 port) -> $handle[Result[void, NatError]];                                        # ASYNC: PCP on 5351/udp (RFC 6887), NAT-PMP legacy opcode 0/1/2 compatibility
}
```

Authorization: a mapping request is bounded by the requester's `PermissionMask` (Section 9) and `max_bindings_per_subscriber`; rejections use PCP result codes mapped to `ERR_NAT_PCP_REJECTED(code)` (`NOT_AUTHORIZED=2`, `NO_RESOURCES=8`, `EXCESSIVE_REMOTE_PEERS=13`, ...). UPnP IGD (SSDP/SOAP) is **not provided** (security history of the protocol; PCP supersedes it).

---

# 9. PERMISSION MASK INTERSECTION & SCOPE LADDERS

To guarantee absolute security boundaries, permissions across scopes are computed via deterministic bitwise intersection:

```vetra
$fn:"compute_effective_permissions"(PermissionMask ingress, PermissionMask egress, PermissionMask policy) -> PermissionMask {
    $ret PermissionMask(
        allowed_operations: ingress.allowed_operations & egress.allowed_operations & policy.allowed_operations,
        security_domain: policy.security_domain,
        is_elevated: ingress.is_elevated & egress.is_elevated & policy.is_elevated
    );
}
```

- `allowed_operations` bit assignments (one bit per verb, shared by all scopes):

| Bit | Verb | Bit | Verb |
| :-: | :--- | :-: | :--- |
| 0 | `nat-nop` | 4 | `nat-lookup` |
| 1 | `nat-create-binding` | 5 | `nat-elevate` |
| 2 | `nat-translate-fwd` | 6 | `nat-revoke` |
| 3 | `nat-translate-rev` | 7 | `nat-expire` |

  Bits 8..15 are reserved for engine extensions, 16..63 are tenant-defined. The mask is monotone: intersection can only *remove* rights, never add; `elevate_session` is the single controlled way to widen, and only up to the `policy` mask (never beyond the ceiling).
- **Scope ladder**: `ingress_scope` and `egress_scope` are integers ordered by trust (larger = less trusted). A translation that crosses from a more-trusted to a less-trusted scope needs `nat-translate-fwd`; the inverse needs `nat-translate-rev`; both are checked against the effective mask on the *first* packet and cached in the binding.
- Constant-time property: the intersection is branch-free and independent of mask values.

---

# 10. FORMAL STATE MACHINE: NAT BINDING LIFECYCLE ($stmac)

The lifecycle of an active NAT session binding is governed by **`nat_binding_lifecycle_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_nat_unbound {
    $id: 0;
    $name: "NAT_UNBOUND";
    $desc: "Session entry in pool; no active flow association";
}

$struct: $state_nat_binding_allocated {
    $id: 1;
    $name: "BINDING_ALLOCATED";
    $desc: "FLOW, FORWARD, and REVERSE keys assigned; entry bound";
}

$struct: $state_nat_translating_active {
    $id: 2;
    $name: "TRANSLATING_ACTIVE";
    $desc: "Active bi-directional packet traversal and header rewriting";
}

$struct: $state_nat_elevated_privileged {
    $id: 3;
    $name: "ELEVATED_PRIVILEGED";
    $desc: "Session permissions elevated via authorized policy gate";
}

$struct: $state_nat_revoking_critical {
    $id: 4;
    $name: "REVOKING_CRITICAL";
    $desc: "Interrupt-flagged emergency teardown; packets blocked and purged";
}

$struct: $state_nat_expired {
    $id: 5;
    $name: "NAT_EXPIRED";
    $desc: "Idle timeout reached; binding reclaimed back to free pool";
}

# State machine declaration
$stmac: ($name <- "nat_binding_lifecycle_fsm"; $model <- "network-nat") {
    $current_state: &$state_nat_unbound;

    $transition: ($from <- &$state_nat_unbound, $to <- &$state_nat_binding_allocated, $guard <- (create_binding_called == true)) {
        $current_state <- &$state_nat_binding_allocated;
    }

    $transition: ($from <- &$state_nat_binding_allocated, $to <- &$state_nat_translating_active, $guard <- (first_packet_translated == true)) {
        $current_state <- &$state_nat_translating_active;
    }

    $transition: ($from <- &$state_nat_translating_active, $to <- &$state_nat_elevated_privileged, $guard <- (elevate_authorized == true)) {
        $current_state <- &$state_nat_elevated_privileged;
    }

    $transition: ($from <- &$state_nat_translating_active, $to <- &$state_nat_revoking_critical, $guard <- (revoke_signal_received == true)) {
        $current_state <- &$state_nat_revoking_critical;
    }

    $transition: ($from <- &$state_nat_elevated_privileged, $to <- &$state_nat_revoking_critical, $guard <- (revoke_signal_received == true)) {
        $current_state <- &$state_nat_revoking_critical;
    }

    $transition: ($from <- &$state_nat_translating_active, $to <- &$state_nat_expired, $guard <- (timeout_elapsed == true)) {
        $current_state <- &$state_nat_expired;
    }

    $transition: ($from <- &$state_nat_expired, $to <- &$state_nat_unbound, $guard <- (reclaimed_to_pool == true)) {
        $current_state <- &$state_nat_unbound;
    }

    $transition: ($from <- &$state_nat_revoking_critical, $to <- &$state_nat_unbound, $guard <- (purge_completed == true)) {
        $current_state <- &$state_nat_unbound;
    }
}
```

- Never-used bindings: a binding that stays in `$state_nat_binding_allocated` longer than `allocate_timeout_s` (default `10`) is released by the reaper through the same reclaim path as expiry (`reclaimed_to_pool`); it does not need a dedicated edge in the graph above because the guard `timeout_elapsed` is evaluated on the allocated state by the reaper before the first packet.
- Invariant: a binding in `$state_nat_revoking_critical` is *invisible* to `translate_*` (lookups miss, packets dropped) from the instant the top-half commit publishes the state; the purge of queued packets and index entries proceeds in the bottom half.

---

# 11. PIPELINED PACKET REWRITE & FLOW ROUTING (`$pl` / `$tc`)

```vetra
$pl: NatPacketRewritePipeline ($mode: $serial, $topology: $SISE, $tc: "nat_rewrite_tc") {
    $stage: FlowLookupStage ($routine: $pico_routine) -> FlowKey;
    $stage: HeaderRewriteStage ($routine: $nano_routine) -> bool;
    $stage: ChecksumStage ($routine: $pico_routine) -> u16;
}
```

- `$tc: "nat_rewrite_tc"` bounds queue depth between stages to the NIC RX burst size (default `32`); if `HeaderRewriteStage` falls behind, the traffic controller drops the *newest* unknown-flow packets first (new-flow admission is the cheapest thing to shed) while established flows keep priority.
- Per-queue (RSS) pipelines are independent instances; cross-queue state (the three indexes) is shared through the partitioned table (Section 17).

---

# 12. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        StatefulNatEngine,
        PortMappingService,
        NatPacketRewritePipeline
    };
    $fn: {
        compute_effective_permissions
    };
    $struct: {
        FlowKey,
        ForwardKey,
        ReverseKey,
        PermissionMask,
        NatBinding,
        PortRange,
        NatPoolConfig,
        NatStats,
        FlowExportRecord,
        PortMappingRequest,
        PortMappingGrant,
        $state_nat_unbound,
        $state_nat_binding_allocated,
        $state_nat_translating_active,
        $state_nat_elevated_privileged,
        $state_nat_revoking_critical,
        $state_nat_expired
    };
    $enum: {
        NatMode,
        MappingBehavior,
        FilteringBehavior,
        PortAllocStrategy,
        TcpTrackState
    };
    $stmac: {
        nat_binding_lifecycle_fsm
    }
}
```

---

# 13. PRACTICAL INGESTION & USAGE EXAMPLES

## 13.1 Dynamic NAT Session Binding Allocation
```vetra
at $env:$path::$installed <- "lib.net.nat" get { "StatefulNatEngine", "ForwardKey", "PermissionMask", "NatBinding", "NatError" }

$fn:"setup_cluster_egress_nat"() -> void {
    $var: StatefulNatEngine nat <- StatefulNatEngine.new(1000000, 300);

    $var: ForwardKey fwd <- ForwardKey(
        internal_source_ip: "10.244.1.45",
        internal_source_port: 49152,
        external_dest_ip: "198.51.100.10",
        external_dest_port: 443,
        protocol: 6 # TCP
    );

    $var: PermissionMask mask <- PermissionMask(
        allowed_operations: 0x0000FFFF,
        security_domain: 1,
        is_elevated: false
    );

    $var: Result[NatBinding, NatError] binding_res <- nat.create_binding(fwd, "203.0.113.5", 10045, mask);
    $match (binding_res) {
        Ok(binding) -> $std::io::println("Allocated NAT Binding #{binding.binding_id}"),
        Err(err)    -> $std::io::println("NAT allocation error: {nat_error_message(err)}")
    }
}
```

## 13.2 Cluster egress pool: masquerade with port blocks (CGN-style) and a PCP forward (ASYNC)
```vetra
at $env:$path::$installed <- "lib.net.nat" get {
    "StatefulNatEngine", "NatPoolConfig", "NatMode", "MappingBehavior", "FilteringBehavior", "PortAllocStrategy",
    "PortRange", "PortMappingService", "PortMappingRequest", "NatError"
}

$async $fn:"bring_up_egress_nat"() -> Result[StatefulNatEngine, NatError] {
    $var: NatPoolConfig pool <- NatPoolConfig(
        mode: NatMode.Snat,
        external_addresses: ["203.0.113.64/28"],
        ports: PortRange(lo: 1024, hi: 65535),
        mapping: MappingBehavior.EndpointIndependent,
        filtering: FilteringBehavior.AddressPortDependent,
        alloc: PortAllocStrategy.PortBlock,
        hairpinning: true,
        paired_pooling: true,
        port_block_size: 512,
        max_bindings_per_subscriber: 512,
        udp_timeout_s: 120, udp_stream_timeout_s: 300,
        tcp_established_timeout_s: 7440, tcp_transitory_timeout_s: 240, icmp_timeout_s: 60
    );
    $var: StatefulNatEngine nat <- StatefulNatEngine.with_pool(4000000, pool)?;

    $var: PortMappingService pcp <- PortMappingService.new(&nat, 3600);
    $var: PortMappingGrant g <- await pcp.map(PortMappingRequest(
        internal_ip: "10.244.9.7", internal_port: 8443, protocol: 6,
        suggested_external_port: Some(8443), lifetime_seconds: 1800, third_party_ip: None
    ))?;                                                          # ASYNC; Err(ERR_NAT_PCP_REJECTED(8)) when the pool has no resources
    $std::io::println("forward {g.external_ip}:{g.external_port} for {g.granted_lifetime_seconds}s");
    $ret Ok(nat);
}
```

## 13.3 Per-packet fast path (COMPUTE) with revoke handling
```vetra
$fn:"egress_packet"(&mut StatefulNatEngine nat, &mut $buf[u8] frame) -> bool {
    $match (nat.translate_forward(frame)) {
        Ok(true)  -> { $ret true; },                                   # rewritten in place; forward to wire
        Ok(false) -> { $ret false; },                                  # no binding, not an opener: drop
        Err(NatError::ERR_NAT_SESSION_REVOKED(id)) -> { $ret false; }, # revoked mid-flight, never forward
        Err(NatError::ERR_NAT_PORT_EXHAUSTED)      -> { $ret false; }, # surface via stats().port_exhaustion_events
        Err(other) -> { $ret false; }
    }
}
```

---

# 14. TYPED ERROR MODEL & EDGE CASES (`$lib::net::nat`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `NatError` -> `@error_band("E10680..E10699")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is full (20 of 20).

```vetra
@error_band("E10680..E10699")
$enum: NatError : uint16 {
    ERR_NAT_TABLE_FULL,                  # 10680: active bindings == max_bindings (legacy ErrBindingTableFull)
    ERR_NAT_BINDING_COLLISION,           # 10681: duplicate 5-tuple ForwardKey or ReverseKey (legacy ErrBindingCollision)
    ERR_NAT_BINDING_NOT_FOUND(u64),      # 10682: unknown binding_id (legacy ErrBindingNotFound)
    ERR_NAT_MALFORMED_PACKET_HEADER,     # 10683: shorter than IPv4/IPv6 + L4 header (legacy ErrMalformedPacketHeader)
    ERR_NAT_CHECKSUM_INVALID,            # 10684: L3/L4 checksum verification failed before rewrite (legacy ErrChecksumInvalid)
    ERR_NAT_ELEVATION_DENIED,            # 10685: PermissionMask gate rejected nat-elevate (legacy ErrElevationDenied)
    ERR_NAT_SESSION_REVOKED(u64),        # 10686: critical nat-revoke already tore the session down (legacy ErrSessionRevoked)
    ERR_NAT_PORT_EXHAUSTED,              # 10687: no free (ip, port) for the protocol in the pool
    ERR_NAT_UNSUPPORTED_PROTOCOL(u8),    # 10688: L4 protocol number not handled
    ERR_NAT_FRAGMENT_REASSEMBLY_FAILED,  # 10689: non-first fragment without a first-fragment entry
    ERR_NAT_HAIRPIN_LOOP,                # 10690: hairpin translation would loop
    ERR_NAT_INVALID_CONFIG(string),      # 10691: bad pool, port range, timeout, prefix length
    ERR_NAT_ADDRESS_POOL_EMPTY,          # 10692: pool has no usable address
    ERR_NAT_TCP_STATE_INVALID,           # 10693: segment illegal for the tracked TCP state/window
    ERR_NAT_TRANSLATION64_FAILED,        # 10694: NAT64/SIIT embedding or ICMP mapping failed
    ERR_NAT_PORT_BLOCK_QUOTA_EXCEEDED(u32), # 10695: per-subscriber quota (value = quota)
    ERR_NAT_PCP_REJECTED(u8),            # 10696: PCP/NAT-PMP result code
    ERR_NAT_NOT_SUPPORTED,               # 10697: unknown opcode / unsupported feature on host
    ERR_NAT_CANCELLED,                   # 10698: handle dropped
    ERR_NAT_ICMP_ERROR_UNMATCHED         # 10699: ICMP error with no matching embedded flow
}

$fn:"nat_error_message"(NatError err) -> string;
$fn:"nat_error_is_retryable"(NatError err) -> bool;       # PORT_EXHAUSTED, TABLE_FULL: true (after reap); policy/format errors: false
```

**Edge cases**:
- `translate_forward` and `translate_reverse` incrementally update the IPv4 header checksum and TCP/UDP pseudo-header checksum using RFC 1624 incremental checksum adjustment (`O(1)`) rather than recomputing over the entire payload.
- `revoke_session` (`0xF4030A06`, `Interrupt Flag = True`) atomically marks the binding `$state_nat_revoking_critical`, raises the kernel interrupt, and drops any in-flight packets matching `FlowKey` before returning the slot to the free pool.
- `reap_expired_sessions` scans the timing-wheel / LRU tail in `O(E)` expired entries rather than `O(max_bindings)` full-table scan.
- A TCP `RST` with a valid in-window sequence number moves the binding to `Close` (10 s) rather than deleting it immediately, so retransmitted reset packets are still translated and the peer sees consistent addresses.
- Mapping lifetime is **never shortened by a lookup**: `nat-lookup`/`lookup_by_*` do not refresh timers; only translated packets and `nat-nop` do.
- `0.0.0.0/8`, loopback, link-local and multicast destinations are never translated (`translate_forward` returns `Ok(false)`); RFC 1918 / RFC 6598 sources are translated normally.
- Table-full policy: when `table_load_permille >= 950`, new-flow admission switches to "established-only plus 1 new flow per `N` packets", and idle UDP bindings older than `udp_timeout_s / 2` are reaped first (graceful degradation before `ERR_NAT_TABLE_FULL`).

---

# 15. THREAD-SAFETY, OWNERSHIP, EXECUTION CLASS & COMPLEXITY SUMMARY

| Type | Send | Sync | Exec class | Ownership | Time Complexity |
| :--- | :-: | :-: | :-: | :--- | :--- |
| `StatefulNatEngine` | yes | yes (lock-free partitioned hash table) | COMPUTE fast path / ASYNC control | Owns pre-allocated `NatBinding` slab | `O(1)` create/translate/lookup/revoke |
| `NatBinding` | yes | yes (value/atomic timestamps) | COMPUTE | Owned by engine slab | `O(1)` |
| `PermissionMask` | yes | yes (`Copy` value) | COMPUTE | Plain value | `O(1)` bitwise intersection |
| `PortMappingService` | yes | yes | ASYNC | Borrows engine; owns UDP control socket | `O(1)` per request |

---

# 16. EQUIVALENT FEATURES IN OTHER LANGUAGES / SYSTEMS (MIGRATION TABLE)

| Capability | C (Linux Netfilter / DPDK) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Stateful NAT + conntrack | `nf_conntrack` / `nft_nat` | none in STL | `scapy` (offline) | `etherparse` + custom table | none | `StatefulNatEngine` |
| SNAT/DNAT/MASQUERADE/REDIRECT/NETMAP | `nft nat` / iptables `-t nat` | none | `nftables` module | `rustables` | none | `NatMode` |
| Cone / symmetric classification (RFC 4787) | n/a (kernel is APDM/EIM mix) | `libnice` (client-side) | `pystun3` | `stunclient` | `ice4j` | `MappingBehavior`, `FilteringBehavior` |
| Incremental L3/L4 csum | `inet_proto_csum_replace4` | none | none | `internet_checksum` | none | `ChecksumStage` |
| Permission mask gate | `secmark` / `ctmark` | none | none | custom | none | `compute_effective_permissions` |
| NAT64 / 464XLAT | Jool, `tayga`, `clatd` | none | none | none | none | `NatMode.Nat64` |
| CGN deterministic port blocks | `nft` + `jool` bulk, A10 ADS | none | none | none | none | `PortAllocStrategy.PortBlock` |
| PCP / NAT-PMP server | `libnatpmp`, `miniupnpd` | none | `pcp` pkg | `natpmp` | `weupnp` (UPnP) | `PortMappingService` |
| UPnP IGD | `miniupnpd` | none | `miniupnpc` | `igd` | `weupnp` | **Not provided** |
| NAT event logging (RFC 8158 / IPFIX) | `conntrack -E`, ulogd2 | none | none | none | none | `export_flows` |
| Fast-path packet I/O | DPDK `rte_hash` + `rte_flow` | DPDK | none | `capsule` | none | `NatPacketRewritePipeline` |

Not provided: application-layer gateways (FTP/SIP/H.323/IRC ALGs — an ALG rewrites payload and is a standing security risk; use end-to-end protocols designed for NAT, e.g. FTP passive mode, SIP-over-TLS with ICE), `ESP`/`GRE` multi-flow per address NAT beyond protocol-NAT, and a userspace TCP proxy mode (the engine rewrites packets; it does not terminate connections).

---

# 17. PERFORMANCE & PLATFORM NOTES

- **Cache-Line Slab**: Pre-allocating `max_bindings` `NatBinding` entries in `$vmem.$tier2_dram` at `StatefulNatEngine.new()` eliminates malloc/free jitter on the packet fastpath (`< 80 ns` per `NatPacketRewritePipeline` traversal). Slab size = `max_bindings x 128 B` (1 M bindings = 128 MiB plus ~ 24 MiB indexes).
- **RSS Sharding**: Partition `StatefulNatEngine` tables per NIC RX queue (Receive-Side Scaling) for linear multi-core scaling with zero cross-core lock contention. Because hash symmetry matters for NAT (forward and reply must reach the same queue), configure the NIC with a *symmetric* Toeplitz key (`6D5A` repeated) or steer by `session_hash` using flow director.
- **Checksum offload**: on NICs with `NETIF_F_HW_CSUM` the engine only adjusts the pseudo-header partial sum; on `x86-64` the 16-bit one's-complement update vectorises over `AVX2` for the NAT64 header-conversion path, on ARM64 it uses `NEON` `uaddlv`-based folding.
- **Platforms**: Linux (netfilter/XDP offload hooks) and DPDK/AF_XDP data planes are first-class; on other hosts the engine runs in the library data path only (no kernel integration).
- **Lookup budget**: two cache-line fetches for a hit (bucket + slab line 0); a miss that creates a binding costs one extra bitmap word and one slab line write.

---

# 18. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) TCP/UDP/ICMP forward + reverse translation with RFC 1624 checksum verification, (2) `ERR_NAT_TABLE_FULL` at `max_bindings`, (3) `nat-revoke` critical interrupt teardown, (4) `compute_effective_permissions` bitwise intersection, (5) `reap_expired_sessions` timing-wheel expiry, (6) ICMP error with embedded header translates both headers, (7) RFC 4787 behaviour matrix (EIM/ADM/APDM x EIF/ADF/APDF) with a scripted STUN-like peer, (8) NAT64 `64:ff9b::/96` round trip incl. ICMP, (9) fragment cache: first fragment last, (10) TCP out-of-window RST rejected.
- Benchmark Mpps (million packets per second) and p99 per-packet rewrite latency (ns) on 64-byte and 1500-byte frames.

```vetra
$test: "udp_forward_reverse_roundtrip_keeps_checksum_valid" {
    $var: StatefulNatEngine nat <- StatefulNatEngine.new(1024, 120);
    $var: $buf[u8] out_pkt <- build_udp_v4("10.0.0.2", 5000, "198.51.100.9", 53, b"payload");
    $var: NatBinding b <- nat.allocate_binding(forward_key_of(&out_pkt), open_mask()).unwrap();
    assert_eq(nat.translate_forward(&mut out_pkt).unwrap(), true);
    assert(verify_checksums_v4(&out_pkt));
    $var: $buf[u8] reply <- build_udp_v4("198.51.100.9", 53, b.reverse_key.mapped_public_ip, b.reverse_key.mapped_public_port, b"answer");
    assert_eq(nat.translate_reverse(&mut reply).unwrap(), true);
    assert_eq(dst_ip_v4(&reply), "10.0.0.2");
    assert(verify_checksums_v4(&reply));
}

$test: "revoked_session_never_translates_again" {
    $var: StatefulNatEngine nat <- StatefulNatEngine.new(16, 60);
    $var: NatBinding b <- nat.allocate_binding(sample_forward_key(), open_mask()).unwrap();
    nat.revoke_session(b.binding_id).await_blocking_in_test().unwrap();
    assert_eq(nat.lookup_by_flow(b.flow_key), None);
}

$bench: "translate_forward_64b_udp"(iterations: 10000, warmup: 1000) {
    $var: StatefulNatEngine nat <- StatefulNatEngine.new(1000000, 300);
    $var: $buf[u8] pkt <- build_udp_v4("10.0.0.2", 5000, "198.51.100.9", 53, $buf[u8].new(18));
    black_box(nat.translate_forward(&mut pkt));
}
```

---

# 19. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { NatError };
    $fn: { nat_error_message, nat_error_is_retryable }
}
```
