# VNDI: OVERVIEW, GOALS AND ARCHITECTURE

- **NOTE**: Status **DESIGN**. This file states what VNDI is, how it relates to JNDI, to the standard library and to the platform layers, and the decisions taken by default.

## Table of Contents

1. [Purpose](#1-purpose)
2. [Goals and Non-Goals](#2-goals-and-non-goals)
3. [Layers](#3-layers)
4. [Relation to Other Lookup Mechanisms](#4-relation-to-other-lookup-mechanisms)
5. [Module Tree](#5-module-tree)
6. [A First Program](#6-a-first-program)
7. [Decisions Taken by Default](#7-decisions-taken-by-default)
8. [Cross-Links](#8-cross-links)

---

# 1. Purpose

JNDI gives Java programs a uniform API over naming and directory services, with a provider interface so that new services can be plugged in. Its packages are `javax.naming` (names and contexts), `javax.naming.directory` (attributes, schema, search), `javax.naming.event` (change notification), `javax.naming.ldap` (LDAP version 3 controls and extended operations), `javax.naming.ldap.spi` (DNS lookups for LDAP) and `javax.naming.spi` (the service provider interface).

VNDI covers the same ground for Vetra. It keeps what makes JNDI useful (one context model, hierarchical and federated names, directory attributes and search, events, pluggable providers) and removes what made it dangerous (objects constructed from data returned by a server, factories chosen by class name, remote class loading, names that silently switch protocol, ambient global configuration).

# 2. Goals and Non-Goals

| # | Goal | Consequence |
| :-: | :--- | :--- |
| G1 | one interface over many naming services | one context model, closed provider table |
| G2 | results are typed data | records with schemas ([`6-typed-bindings-service-references-and-codecs.md`](6-typed-bindings-service-references-and-codecs.md)) |
| G3 | no code selected by data, under any configuration | there is no switch that enables it |
| G4 | no ambient authority | every session is built from an explicit grant; remote endpoints are listed |
| G5 | asynchronous by construction | every operation returns a `$handle`; deadlines and cancellation are part of the signature |
| G6 | safe to share | contexts are immutable handles; per-call options replace mutable context state |
| G7 | honest consistency | read consistency is chosen per call; mutations carry version expectations; unknown outcomes are reported as unknown |
| G8 | observable and testable | fixed metrics, audit records, a provider conformance kit |

| Non-goal | Reason |
| :--- | :--- |
| source or binary compatibility with JNDI | Vetra has no Java object model; the mapping is [`18-jndi-mapping.md`](18-jndi-mapping.md) |
| storing or transporting objects, closures or addresses | addresses never cross a process ([`../vvm/36-function-addresses-and-callable-transport.md`](../vvm/36-function-addresses-and-callable-transport.md)) |
| RMI, CORBA naming, or any remote stub protocol | stubs are remote code or remote dispatch; the `rmi` and `iiop` schemes do not exist in the library |
| transactions across providers | no provider offers them uniformly; version expectations cover single bindings |
| resolving `$import` statements | module resolution is compile-time and VRE work (Section 4) |
| a directory server | the server loop is a separate product; the library document defers it |

# 3. Layers

```text
+---------------------------------------------------------------------------------+
| application                                                                     |
+---------------------------------------------------------------------------------+
| $std::naming  (VNDI, this set)                                                  |
|   session, contexts, directory contexts, watches, typed records,                |
|   mount table, cache, grant and policy, provider interface, observability, CLI  |
+---------------------------------------------------------------------------------+
| providers: memory | local | registry | file | dns | ldap, ldaps | brokered      |
+---------------------------------------------------------------------------------+
| $std::net::directory_services  (names, attributes, filters, schemas, events,    |
|   memory context, dns and directory wire codecs, client state machine)          |
+---------------------------------------------------------------------------------+
| $std::core::value_container (sealed)   $std sockets and TLS   $std fs           |
+---------------------------------------------------------------------------------+
| VRE: configuration layers, policy files   VVM: capability checks at the bridge  |
+---------------------------------------------------------------------------------+
```

| Concern | Owner |
| :--- | :--- |
| composite and compound name text rules, limits | library, sections 8 and 15 |
| attribute set, filter parsing and evaluation | library, section 10 |
| binding schema table and record codec | library, section 14 |
| wire formats of `dns` and the directory access protocol | library, section 17 |
| handles, async operations, deadlines, cache, mounts, watches over queues | VNDI |
| provider interface, grant, policy file, configuration keys, CLI, metrics | VNDI |
| syscalls and capability enforcement | VVM native bridge with VRE policy |

# 4. Relation to Other Lookup Mechanisms

Vetra already has several name-to-thing mechanisms. VNDI replaces none of them and none of them consults VNDI.

| Mechanism | What it resolves | When | Relation to VNDI |
| :--- | :--- | :--- | :--- |
| `$import`, `$std::...`, `$installed`, `$lazy` ([`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md)) | modules and symbols | compile and link time | never a VNDI lookup; a VNDI result can never be the path or symbol of an import |
| `$import:$dynamic` (same, section 4.2) | a plugin path chosen at run time | run time, capability token | VNDI offers no bridge to it; see rule VN-S3 of file 13 |
| VRE module resolution ([`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md)) | verified images by lock and content hash | load time | separate namespace; no mount can shadow it |
| error registry `err.vrg` ([`../vre/10-error-registry-vrg-format.md`](../vre/10-error-registry-vrg-format.md)) | error code to row | tools and run time | VNDI codes are rows like any other |
| package registry (`registrar`) | published packages | build time | unrelated to the VNDI `registry` provider, which names running services on one host |
| `$obj`, `$ins`, `$callable` ([`../../conventions/struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) sections 30.3 to 30.8) | objects, classes, call targets | compile time, closed tables | a VNDI result is never an `$obj`, `$ins` or `$callable` |
| function catalog and callable transport ([`../vbf/31-function-catalog-and-identification.md`](../vbf/31-function-catalog-and-identification.md), [`../vvm/36-function-addresses-and-callable-transport.md`](../vvm/36-function-addresses-and-callable-transport.md)) | functions by catalog name or semantic hash | run time, receiver's closed table | a service reference may carry such a name or hash as data; the application passes it to its own closed table |
| `$vmem` logical coordinates and `__vetragot__` offset table | memory | run time, ring zero for the table | never exposed as names; VNDI stores no address and has no view of the sealed table |
| `__vctrl__`, `__pipeline__` and the other engine dunders | engine control | ring zero | not entries of any namespace; ring zero modules cannot call VNDI and VNDI cannot call them (privilege lattice) |
| `$std::net` host name resolution | host to address | run time | independent; the `dns` provider is for programs that want records as directory attributes |

# 5. Module Tree

Target layout under `vetra/vdk/vre/vlib/vndi/` (**planned**; the folder exists on `staging` and is empty; every folder is a directory package with a `vpi.vtra` facade, nested, no flat folder of parts). The import root is `$std::naming`; registering that std family name is **R17-VNDI-01**.

```text
vndi/
  vpi.vtra                  # facade of $std::naming
  status/                   # vndi_error, naming_fault, mapping from library statuses
  name/                     # composite, compound, relative names, syntax, parser, url
  session/                  # session, grant binding, close
  context/                  # context operations, bound values, versions, pages
  directory/
    attributes/  filter/  search/  schema/
  record/                   # record trait, codecs, service reference
  events/                   # watch, event, queue
  consistency/
    options/  retry/  cache/
  mount/                    # mount table, boundary rules, referral
  config/                   # typed configuration, files, layers
  security/
    capability/  policy/  credential/  zone/
  provider/
    contract/  table/  broker/
  providers/
    memory/  local/  registry/  file/  dns/
    ldap/
      names/  controls/  extended/  authentication/  transport/
  trust/
    signature/  provenance/  rollback/  quarantine/  revocation/
  ingest/
    untrusted_text/  identifier/  import/
  observe/
    metrics/  trace/  audit/
```

# 6. A First Program

```vetra
$import: $std::naming::{ naming_config, naming_session, composite_name, naming_fault, open_session };
$import: $std::naming::security::{ naming_grant };

$struct: database_settings {
    str    host;
    uint16 port;
    str    database;
}
$impl: naming_record for database_settings { }          # NEEDS (VC-03): derived codec; hand written form in file 6

$async $fn:"load_settings"(naming_grant grant) -> Result[database_settings, naming_fault] {
    $var: naming_config cfg <- naming_config::from_runtime()?;          # VRE layers, restrict-only
    $var: naming_session session <- $await open_session(cfg, grant)?;
    $defer { session.close(); }

    $var: composite_name name <- composite_name::parse("application/inventory/database")?;
    $ret $await session.root().lookup_as[database_settings](name);
}
```

The program names a record type. The bytes found under the name are checked against the schema of that type; a different schema is `ERR_VNDI_SCHEMA_MISMATCH`. Nothing in the stored bytes chooses the type.

# 7. Decisions Taken by Default

| Id | Decision | Alternative rejected |
| :-: | :--- | :--- |
| D1 | VNDI is a layer above `$std::net::directory_services` and reuses its syntax, filter, schema and codecs | a second implementation |
| D2 | no object factories, state factories, references with factory class names, remote codebases or serialization; typed records instead | a filtered or opt-in factory mechanism (the Java model after hardening) |
| D3 | a plain name never selects a protocol; urls go through a separate typed entry point | JNDI behaviour, where a string with a scheme is routed to a url context |
| D4 | providers come from a closed table fixed at build time; third parties plug in as brokered processes | run-time discovery and loading of provider code |
| D5 | federation is a configured mount table; data never creates a mount | next-naming-system references inside bindings |
| D6 | every operation is `$async` and returns a `$handle`, also for in-memory providers | two parallel APIs |
| D7 | contexts are immutable and shareable; timeouts, controls and consistency are per call | mutable environment on a context |
| D8 | referrals are reported by default, followed only to the same authority on opt-in | follow by default |
| D9 | remote schemes are denied unless grant and policy list the exact host and port; TLS required | allow by default |
| D10 | records outside `memory` and `local` must be signed, name bound and sequence protected | transport security alone |
| D11 | brokered providers are registered at install time in a signed manifest | declaration in session configuration |
| D12 | `vndi_error` takes `E1-1200..E1-1279` in namespace `1` | a classic band (no suitable free block) |

# 8. Cross-Links

[`0-index.md`](0-index.md) · [`2-names-parsing-and-urls.md`](2-names-parsing-and-urls.md) · [`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md) · [`18-jndi-mapping.md`](18-jndi-mapping.md) · [`19-open-questions-compiler-needs-and-status.md`](19-open-questions-compiler-needs-and-status.md)
