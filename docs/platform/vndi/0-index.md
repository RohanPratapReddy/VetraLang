# VNDI: VETRA NAMING AND DIRECTORY INTERFACE (INDEX)

- **NOTE**: **VNDI** is the naming and directory platform of Vetra, the analogue of the Java Naming and Directory Interface (JNDI). It gives a program one typed, asynchronous, capability-checked interface to look up, bind, list, search and watch names in naming and directory services (process memory, a host service registry, a directory tree on disk, DNS, LDAP, and brokered third-party services). Status of this set: **DESIGN**. The `vetra/vdk/vre/vlib/vndi/` folder (present and empty) of the scaffolding ([`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md) Section 0, `vndi.var` / `vetra.naming`) holds no code.
- **NOTE (relation to the standard library)**: the name syntax, attribute sets, search filter evaluation, binding schemas, event rows, the in-memory context, the DNS and directory wire codecs and the `NAMING_ERR_*` statuses belong to `$std::net::directory_services` ([`../../std/net/std-directory-services-library.md`](../../std/net/std-directory-services-library.md), sections 1 to 22), part of which is built, but **only on branch `dev`**: on `staging`, where libraries live under `vetra/vdk/vre/vlib/{_base, stdlib}`, its sources are absent ([`22-existing-code-assessment.md`](22-existing-code-assessment.md); status table `docs/.vetra/std/net/directory_services/GAPS.md`). VNDI is the layer above it and redefines none of it. Where the two documents could be read differently, the library document wins for the library functions and this set wins for the `$std::naming` surface.
- **NOTE (one rule)**: a name resolves to **data**. No operation of VNDI, in any configuration, loads, instantiates, evaluates or calls code that a name, an attribute, a server answer or a configuration text selects, and everything ingested is untrusted. The normative statement is [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md), which wins over any more permissive text.
- **NOTE (rules)**: `vetra` fences hold Vetra with `$xxx` syntax and `#` comments; identifiers are snake_case, types included (default of `R11-NAME-01` to `03`, [`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md) Section 13); prelude names (`Result`, `Option`, `Ok`, `Err`, `Some`, `None`) keep their documented spelling. Undecided items are **PENDING CONVENTION** with ids `R17-VNDI-nn` ([`19-open-questions-compiler-needs-and-status.md`](19-open-questions-compiler-needs-and-status.md)). Language or compiler features that the design needs and that do not exist are marked **NEEDS (VC-nn)** and listed in the same file.

## Table of Contents

1. [Documents](#1-documents)
2. [Reading Order](#2-reading-order)
3. [Terms](#3-terms)
4. [Cross-Links](#4-cross-links)

---

# 1. Documents

| File | Content |
| :--- | :--- |
| [`0-index.md`](0-index.md) | this file |
| [`1-overview-goals-and-architecture.md`](1-overview-goals-and-architecture.md) | purpose, goals, non-goals, layers, module tree, decisions taken by default |
| [`2-names-parsing-and-urls.md`](2-names-parsing-and-urls.md) | composite, compound and relative names, name syntax and parsers, urls |
| [`3-sessions-contexts-and-operations.md`](3-sessions-contexts-and-operations.md) | session (initial context), context operations, binding values, versions, links, paging |
| [`4-environment-and-configuration.md`](4-environment-and-configuration.md) | typed configuration, environment keys, configuration files and layers |
| [`5-directory-attributes-schema-and-search.md`](5-directory-attributes-schema-and-search.md) | directory contexts, attributes, modifications, schema, search filters and controls |
| [`6-typed-bindings-service-references-and-codecs.md`](6-typed-bindings-service-references-and-codecs.md) | the replacement of references, object factories and state factories |
| [`7-asynchronous-semantics-consistency-and-caching.md`](7-asynchronous-semantics-consistency-and-caching.md) | execution classes, deadlines, cancellation, retries, consistency, caching |
| [`8-events-and-watches.md`](8-events-and-watches.md) | events, watches, ordering, overflow, provider mapping |
| [`9-federation-mounts-and-url-resolution.md`](9-federation-mounts-and-url-resolution.md) | mount table, boundaries, referrals, url resolution |
| [`10-provider-interface.md`](10-provider-interface.md) | the service provider interface, provider table, brokered providers |
| [`11-standard-providers.md`](11-standard-providers.md) | `memory`, `local`, `registry`, `file`, `dns`, `ldap` / `ldaps` |
| [`12-directory-protocol-extensions.md`](12-directory-protocol-extensions.md) | distinguished names, controls, extended operations, authentication, TLS |
| [`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md) | threat model, JNDI injection lessons, capabilities, privilege levels, security rules |
| [`14-errors-and-status-codes.md`](14-errors-and-status-codes.md) | `vndi_error` `E1-1200..E1-1279`, fault record, mappings |
| [`15-command-line-interface.md`](15-command-line-interface.md) | `vetra naming ...` |
| [`16-observability.md`](16-observability.md) | metrics, traces, logs, audit, diagnostics |
| [`17-testing-and-conformance.md`](17-testing-and-conformance.md) | conformance profiles, test layers, provider conformance kit |
| [`18-jndi-mapping.md`](18-jndi-mapping.md) | every public JNDI type, method group and property mapped to VNDI |
| [`19-open-questions-compiler-needs-and-status.md`](19-open-questions-compiler-needs-and-status.md) | status, pending ids with defaults, missing language features, conflicts, sources |
| [`20-requirement-ledger.md`](20-requirement-ledger.md) | requirement ledger |
| [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md) | normative: no execution path, untrusted ingestion, signed records, attack table, Log4Shell chain |
| [`22-existing-code-assessment.md`](22-existing-code-assessment.md) | report on existing code and differences from this design |

# 2. Reading Order

| Reader | Path |
| :--- | :--- |
| knows JNDI | 1, 18, 13, then by interest |
| application author | 1, 2, 3, 4, 5, 6, 7, 14 |
| provider author | 10, 11, 7, 8, 17 |
| security reviewer | 21, 22, 13, 6, 9, 10, 4, 17 |
| operator | 4, 15, 16, 11 |

# 3. Terms

| Term | Meaning |
| :--- | :--- |
| binding | the association of a name in a context with a value and optionally attributes |
| context | a node of a namespace that holds bindings; operations are relative to it |
| directory context | a context whose entries also carry attributes and can be searched |
| composite name | `/`-separated components, the namespace-independent form |
| compound name | a name inside one naming system with that system's syntax (for LDAP: a distinguished name) |
| session | the root handle of a program into VNDI: configuration, grant, mount table; the analogue of `InitialContext` |
| provider | the code that implements contexts for one kind of service; chosen from a closed table |
| mount | a configuration entry that places a provider root under a name prefix of the session |
| record | a binding value: schema number plus value-container bytes |
| service reference | a record that describes how to reach a service, as data |
| grant | the unforgeable capability value that limits what a session may do |
| watch | an asynchronous subscription to changes below a name |

# 4. Cross-Links

[`../0-index.md`](../0-index.md) · [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) · [`../../std/net/std-directory-services-library.md`](../../std/net/std-directory-services-library.md) · [`../vre/5-runtime-configuration-system.md`](../vre/5-runtime-configuration-system.md) · [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md) · [`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md) · [`../vvm/36-function-addresses-and-callable-transport.md`](../vvm/36-function-addresses-and-callable-transport.md)
