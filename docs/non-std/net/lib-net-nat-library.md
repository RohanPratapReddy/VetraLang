# UNIVERSAL STATEFUL NETWORK ADDRESS TRANSLATION & FLOW ROUTING LIBRARY ($lib::net::nat)

- **NOTE**: This specification defines the complete Universal Stateful Network Address Translation & Flow Routing Library (`$lib::net::nat`). It provides high-performance packet rewriting, bi-directional hash flow routing, permission mask intersection, multi-domain translation, and interrupt-flagged session revocation.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::net::nat`, package `"lib.net.nat"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.net.nat" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::net::nat` provides microsecond-level packet rewrite and bi-directional session state tracking:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::net::nat::verbs`** | 8 standard NAT translation verbs (create, translate, lookup, elevate, revoke, expire) | `$vmem.$tier0_cache` |
| **`$lib::net::nat::table`** | Lock-free bi-directional flow table indexing (FLOW, FORWARD, REVERSE hash keys) | `$vmem.$tier2_dram` |
| **`$lib::net::nat::rewrite`**| Zero-copy packet header rewriting, checksum recalculation (IPv4/IPv6, TCP, UDP) | `$vmem.$tier0_cache` |
| **`$lib::net::nat::policy`** | Scope ladder enforcement, permission mask intersection, and domain rescoping | `$vmem.$tier2_dram` |

---

# 2. THE 8 UNIVERSAL NAT VERBS ($lib::net::nat::verbs)

The stateful NAT engine is driven by 8 canonical verbs:

| Verb | Opcode | Role | Interrupt Flag | Description |
| :--- | :--- | :--- | :---: | :--- |
| **`nat-nop`** | `0xA4000A00` | Keepalive | False | Liveness check; refreshes timeout without state modification |
| **`nat-create-binding`** | `0xA40B0A01` | Allocation | False | Allocates new internal <-> external session binding from memory pool |
| **`nat-translate-fwd`** | `0xA4080A02` | Egress | False | Rewrites packet from internal source scope to external routed scope |
| **`nat-translate-rev`** | `0xA4030A03` | Ingress | False | Rewrites reply packet from external source scope to internal destination scope |
| **`nat-lookup`** | `0xA4040A04` | Inspection | False | Resolves FLOW/FORWARD/REVERSE keys without mutating binding state |
| **`nat-elevate`** | `0xA40A0A05` | Privilege | False | Elevates session scope permissions subject to authorization gate |
| **`nat-revoke`** | `0xF4030A06` | Teardown | **True (CRITICAL)** | Immediate session revocation; triggers kernel interrupt dispatch |
| **`nat-expire`** | `0xA4030A07` | Reclamation | False | Timeout expiration returning session structures back to pool |

---

# 3. CORE STRUCTS & MULTI-KEY FLOW INDEXING

## 1. Flow Keys & Translated Field Descriptors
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
}
```

---

# 4. THE `StatefulNatEngine` CLASS

Encapsulates lock-free session tables and hardware-accelerated packet rewriting:

```vetra
$class: "StatefulNatEngine" {
    $field: u64 max_bindings;
    $field: u64 default_timeout_seconds;

    $fn:"new"(u64 max_bindings, u64 timeout_seconds) -> StatefulNatEngine;
    
    # Verb implementations
    $fn:"create_binding"(ForwardKey fwd_key, string mapped_ip, u16 mapped_port, PermissionMask mask) -> Result[NatBinding, string];
    $fn:"translate_forward"(&mut $buf[u8] packet_bytes) -> Result[bool, string];
    $fn:"translate_reverse"(&mut $buf[u8] packet_bytes) -> Result[bool, string];
    $fn:"lookup_by_flow"(FlowKey key) -> Option<NatBinding>;
    $fn:"elevate_session"(u64 binding_id, PermissionMask new_mask) -> Result[void, string];
    $fn:"revoke_session"(u64 binding_id) -> Result[void, string]; # CRITICAL interrupt
    $fn:"reap_expired_sessions"() -> u64;
}
```

---

# 5. PERMISSION MASK INTERSECTION & SCOPE LADDERS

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

---

# 6. FORMAL STATE MACHINE: NAT BINDING LIFECYCLE ($stmac)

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

---

# 6A. PIPELINED PACKET REWRITE & FLOW ROUTING (`$pl` / `$tc`)

```vetra
$pl: NatPacketRewritePipeline ($mode: $serial, $topology: $SISE, $tc: "nat_rewrite_tc") {
    $stage: FlowLookupStage ($routine: $pico_routine) -> FlowKey;
    $stage: HeaderRewriteStage ($routine: $nano_routine) -> bool;
    $stage: ChecksumStage ($routine: $pico_routine) -> u16;
}
```

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        StatefulNatEngine,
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
        $state_nat_unbound,
        $state_nat_binding_allocated,
        $state_nat_translating_active,
        $state_nat_elevated_privileged,
        $state_nat_revoking_critical,
        $state_nat_expired
    };
    $stmac: {
        nat_binding_lifecycle_fsm
    }
}
```

---

# 8. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Dynamic NAT Session Binding Allocation
```vetra
at $env:$path::$installed <- "lib.net.nat" get { "StatefulNatEngine", "ForwardKey", "PermissionMask" }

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

    $var: Result[NatBinding, string] binding_res <- nat.create_binding(fwd, "203.0.113.5", 10045, mask);
    $match (binding_res) {
        Ok(binding) -> $std::io::println("Allocated NAT Binding #{binding.binding_id}"),
        Err(err)    -> $std::io::println("NAT allocation error: {err}")
    }
}
```

---

# 9. TYPED ERROR MODEL & EDGE CASES (`$lib::net::nat`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `NatError` -> `@error_band("E10680..E10699")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10680..E10699")
$enum: NatError {
    ErrBindingTableFull,        # Active bindings == max_bindings
    ErrBindingCollision,        # Duplicate 5-tuple ForwardKey or ReverseKey
    ErrBindingNotFound(u64),    # Unknown binding_id
    ErrMalformedPacketHeader,   # Packet shorter than IPv4/IPv6 + L4 header
    ErrChecksumInvalid,         # L3/L4 checksum verification failed before rewrite
    ErrElevationDenied,         # PermissionMask gate rejected nat-elevate
    ErrSessionRevoked(u64)      # Critical nat-revoke interrupt already tore down session
}

$fn:"nat_error_message"(NatError err) -> string;
```

**Edge cases**:
- `translate_forward` and `translate_reverse` incrementally update the IPv4 header checksum and TCP/UDP pseudo-header checksum using RFC 1624 incremental checksum adjustment (`O(1)`) rather than recomputing over the entire payload.
- `revoke_session` (`0xF4030A06`, `Interrupt Flag = True`) atomically marks the binding `$state_nat_revoking_critical`, raises the kernel interrupt, and drops any in-flight packets matching `FlowKey` before returning the slot to the free pool.
- `reap_expired_sessions` scans the timing-wheel / LRU tail in `O(E)` expired entries rather than `O(max_bindings)` full-table scan.

---

# 10. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `StatefulNatEngine` | yes | yes (lock-free partitioned hash table) | Owns pre-allocated `NatBinding` slab | `O(1)` create/translate/lookup/revoke |
| `NatBinding` | yes | yes (value/atomic timestamps) | Owned by engine slab | `O(1)` |
| `PermissionMask` | yes | yes (`Copy` value) | Plain value | `O(1)` bitwise intersection |

---

# 11. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C (Linux Netfilter / DPDK) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Stateful NAT + conntrack | `nf_conntrack` / `nft_nat` | none in STL | `scapy` (offline) | `etherparse` + custom table | none | `StatefulNatEngine` |
| Incremental L3/L4 csum | `inet_proto_csum_replace4` | none | none | `internet_checksum` | none | `ChecksumStage` |
| Permission mask gate | `secmark` / `ctmark` | none | none | custom | none | `compute_effective_permissions` |

---

# 12. PERFORMANCE & PLATFORM NOTES

- **Cache-Line Slab**: Pre-allocating `max_bindings` `NatBinding` entries in `$vmem.$tier2_dram` at `StatefulNatEngine.new()` eliminates malloc/free jitter on the packet fastpath (`< 80 ns` per `NatPacketRewritePipeline` traversal).
- **RSS Sharding**: Partition `StatefulNatEngine` tables per NIC RX queue (Receive-Side Scaling) for linear multi-core scaling with zero cross-core lock contention.

---

# 13. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) TCP/UDP/ICMP forward + reverse translation with RFC 1624 checksum verification, (2) `ErrBindingTableFull` at `max_bindings`, (3) `nat-revoke` critical interrupt teardown, (4) `compute_effective_permissions` bitwise intersection, (5) `reap_expired_sessions` timing-wheel expiry.
- Benchmark Mpps (million packets per second) and p99 per-packet rewrite latency (ns) on 64-byte and 1500-byte frames.

---

# 14. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { NatError };
    $fn: { nat_error_message }
}
```
