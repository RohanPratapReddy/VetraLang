# VNDI: THE PROVIDER INTERFACE

- **NOTE**: Status **DESIGN**. The analogue of `javax.naming.spi`. The library holds a closed compiled provider table (library section 13, part `provider_table`: `memory`, `directory_wire`, `dns` built; `registry`, `file` reserved).
- **NOTE (normative security)**: an implementation of this file MUST satisfy NX2, NX5, PM1 to PM4, PI14, PI15 of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md); no option disables them.

## Table of Contents

1. [Two Kinds of Provider](#1-two-kinds-of-provider)
2. [Provider Table and Descriptor](#2-provider-table-and-descriptor)
3. [The Contract](#3-the-contract)
4. [Obligations of a Provider](#4-obligations-of-a-provider)
5. [Brokered Providers](#5-brokered-providers)
6. [Registration](#6-registration)
7. [Cross-Links](#7-cross-links)

---

# 1. Two Kinds of Provider

| Kind | Where its code runs | How it is selected | Trust |
| :--- | :--- | :--- | :--- |
| linked | inside the program, compiled in | closed table, by url scheme | the program's own trust |
| brokered | a separate process reached over a local or listed network channel | `mount_entry.provider` naming an id of the **signed install-time manifest** ([`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md) Section 2.1) | untrusted data source |

There is no run-time discovery, no service loader, no class path scan, no `java.naming.factory.initial` and no provider shipped inside data. Replacing the construction policy for a whole process (`InitialContextFactoryBuilder`, `ObjectFactoryBuilder`) has no analogue.

# 2. Provider Table and Descriptor

```vetra
$struct: provider_id { uint32 number; }          # 1 memory, 2 local, 3 dns, 4 ldap, 5 ldaps, 6 file, 7 registry

$struct: provider_features {
    bool bind; bool subcontexts; bool rename; bool links; bool attributes; bool search; bool schema;
    bool versions; bool atomic_modify; bool atomic_rename; bool idempotency; bool authoritative;
    bool watch; bool watch_absent; bool resume; bool controls; bool extended;
}

$struct: provider_descriptor {
    provider_id        id;
    str                name;                    # snake_case
    uint32             interface_major;         # 1
    uint32             interface_minor;
    name_syntax        syntax;
    provider_features  features;
    enumeration_promise enumeration;            # file 3, rule P2
    naming_limits      maxima;
}
```

Numbers 1 to 7 are those of the library scheme table. Numbers 64 and above are for brokered providers registered at install time. A feature that is false makes the corresponding operation `ERR_VNDI_OPERATION_UNSUPPORTED`; a feature that is true commits the provider to the conformance cases of it ([`17-testing-and-conformance.md`](17-testing-and-conformance.md)).

# 3. The Contract

```vetra
$trait: naming_provider {
    $fn:"describe"() -> provider_descriptor;
    $async $fn:"connect"(provider_setup setup) -> Result[provider_connection, naming_fault];
}

$trait: provider_connection_operations {
    $fn:"translate"(&composite_name rest) -> Result[provider_name, naming_fault];
    $async $fn:"resolve"(provider_name name, call_budget budget) -> Result[resolution, naming_fault];
    $async $fn:"lookup"(provider_name name, bool follow_terminal_link, call_budget budget) -> Result[lookup_result, naming_fault];
    $async $fn:"mutate"(mutation change, call_budget budget) -> Result[mutation_result, naming_fault];
    $async $fn:"list_page"(provider_name name, bool with_values, page_request page, call_budget budget) -> Result[binding_page, naming_fault];
    $async $fn:"attributes"(provider_name name, attribute_selection pick, call_budget budget) -> Result[attribute_set, naming_fault];
    $async $fn:"search_page"(provider_name base, search_request request, call_budget budget) -> Result[search_page, naming_fault];
    $async $fn:"schema"(provider_name name, call_budget budget) -> Result[directory_schema, naming_fault];
    $async $fn:"watch"(provider_name name, watch_request request, $chan[naming_event] sink, call_budget budget) -> Result[provider_watch, naming_fault];
    $async $fn:"extended"(extended_request request, call_budget budget) -> Result[extended_response, naming_fault];
    $async $fn:"health"(call_budget budget) -> Result[provider_health, naming_fault];
    $async $fn:"close"() -> void;
}

$enum: mutation {
    bind(provider_name, Option[record_value], Option[attribute_set]),
    rebind(provider_name, Option[record_value], attribute_update, expectation),
    unbind(provider_name, expectation),
    rename(provider_name, provider_name, rename_options),
    create_context(provider_name, Option[attribute_set]),
    destroy_context(provider_name),
    bind_link(provider_name, composite_name),
    modify(provider_name, $list[attribute_change], expectation)
}
```

`provider_setup` carries the url, typed options, an already opened credential or none, the transport capability for exactly the listed endpoints, and the observation sink. It carries no grant: a provider cannot widen anything and cannot open other endpoints.

`call_budget` is the remaining deadline, cancel token, count, step, response-byte limits, consistency, controls and idempotency key of the operation.

`resolution` reports how far a name resolves (`resolved`, `remaining`, `kind`): the analogue of `Resolver.resolveToClass` and `ResolveResult`, without returning a live object.

The session, not the provider, performs: grant checks, mount selection, link depth accounting, referral policy, caching, retries, record schema verification, auditing. One `$enum` dispatch over the closed table is enough to call a linked provider; trait-object dispatch (`$dyn`) or generated closed dispatch is **NEEDS (VC-06)**.

# 4. Obligations of a Provider

| Id | Obligation |
| :--- | :--- |
| PV1 | honour `call_budget` limits and cancellation; never wait without a deadline |
| PV2 | return only data: records, attributes, names, referrals |
| PV3 | apply a mutation entirely or not at all, or return `ERR_VNDI_OUTCOME_UNKNOWN` |
| PV4 | never emulate `expectation::version` or atomicity |
| PV5 | map every failure to `vndi_error` and keep the lower status as the cause |
| PV6 | validate every inbound byte with bounded, exact-consumption decoders (library rule NS-8) |
| PV7 | put no secret into faults, logs or metrics |
| PV8 | never follow a referral, redirect or discovered endpoint on its own |
| PV9 | keep no global mutable state across connections |

# 5. Brokered Providers

A third party that cannot or should not be linked in runs as its own process. Host and broker exchange messages in the unified value container, sealed envelope required for network channels.

| Message | Direction | Fields |
| :--- | :--- | :--- |
| `vndi_broker_hello` version 1 | both | interface major and minor, descriptor (from broker), accepted limits (from host) |
| `vndi_broker_request` version 1 | host to broker | request number, operation code (one per contract method), name components, typed arguments, budget |
| `vndi_broker_reply` version 1 | broker to host | request number, status number, payload |
| `vndi_broker_event` version 1 | broker to host | watch number, event |
| `vndi_broker_cancel` version 1 | host to broker | request number |

| Rule | Statement |
| :--- | :--- |
| BK1 | the channel is a local socket whose peer identity the policy names, or TLS to a listed endpoint with a pinned trust anchor |
| BK2 | the host treats every reply as untrusted: schema checks, name containment (a reply cannot name anything outside the mount), limits |
| BK3 | status numbers outside `vndi_error` become `ERR_VNDI_PROVIDER_FAULT`; so does any violation of the descriptor |
| BK4 | a major version mismatch refuses the connection; minor versions add optional fields only |
| BK5 | the broker never receives the program's grant; it receives only translated requests |

The byte-level schemas are to be fixed with the first implementation (**R17-VNDI-06**).

# 6. Registration

| Step | Linked provider |
| :--- | :--- |
| 1 | a package implements the contract and exports a descriptor |
| 2 | the standard seven are compiled into `$std::naming` |
| 3 | adding an eighth linked provider needs a new url scheme in the library's closed table, therefore a change of the library, not of a configuration. A build-time registration from the package manifest into a generated closed table is **NEEDS (VC-05)** (**R17-VNDI-07**; default: not offered, use a broker) |

# 7. Cross-Links

[`11-standard-providers.md`](11-standard-providers.md) · [`7-asynchronous-semantics-consistency-and-caching.md`](7-asynchronous-semantics-consistency-and-caching.md) · [`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md) · [`17-testing-and-conformance.md`](17-testing-and-conformance.md)
