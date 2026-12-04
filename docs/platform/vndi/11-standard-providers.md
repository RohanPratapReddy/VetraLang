# VNDI: STANDARD PROVIDERS

- **NOTE**: Status per provider below. `on dev (library)` means the library functionality exists on branch `dev` only; no `$std::naming` adapter is built for any provider.
- **NOTE (normative security)**: an implementation of this file MUST satisfy EP3, EP4, PI1, PI9, PI11, PI12; registry and file writers sign their records of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md); no option disables them.

## Table of Contents

1. [Summary](#1-summary)
2. [Memory and Local](#2-memory-and-local)
3. [Service Registry](#3-service-registry)
4. [File](#4-file)
5. [Domain Name System](#5-domain-name-system)
6. [Directory Protocol](#6-directory-protocol)
7. [What Is Not Provided](#7-what-is-not-provided)
8. [Cross-Links](#8-cross-links)

---

# 1. Summary

| Scheme | Features | Library state | JNDI analogue |
| :--- | :--- | :--- | :--- |
| `memory` | all except extended and controls | on dev (library `memory_context`) | in-memory providers of application servers |
| `local` | as `memory`, shared by the sessions of one process under one label | on dev (library), sharing is design | `java:` global namespace |
| `registry` | bind, subcontexts, versions, leases, watch | reserved row, not built | RMI registry, COS naming |
| `file` | bind, subcontexts, rename, links, attributes, search, versions, watch | reserved row, not built | file system service provider (a separate download, not part of the JDK) |
| `dns` | read only: lookup, list (zone transfer not offered), attributes | codec on dev (`dns_wire`), transport not built | `jdk.naming.dns` |
| `ldap`, `ldaps` | full directory | codec and client subset on dev (`directory_wire`, `directory_client`), socket transport not built | the JDK LDAP provider |

# 2. Memory and Local

| Item | Rule |
| :--- | :--- |
| url | `memory://label/`, `local://label/`; `memory` is private to the session, `local` is one namespace per process and label |
| storage | provider-owned bounded tables over the library context; limits `nodes` 65536, `bytes` 64 MiB per instance; full is `ERR_VNDI_RESOURCE_EXHAUSTED` |
| concurrency | readers proceed against the last published state; writers serialize per instance; publication is one atomic commit |
| compaction | the library byte store only grows today (library section 22); the VNDI adapter requires compaction before long-lived writable use |
| persistence | none |

# 3. Service Registry

Names running services on **one host**. It stores service references and records with leases. It stores no stubs and dispatches no calls.

| Item | Rule |
| :--- | :--- |
| url | `registry:///` (host default) or `registry://label/`; local socket only; no network listener in version 1 (**R17-VNDI-08**) |
| server | a host daemon speaking the broker messages of file 10; who starts it and its socket path are **R17-VNDI-09** |
| identity | the peer credential of the socket; no passwords |
| zones | first component is a privilege zone (file 13 Section 5): `runtime`, `system`, `application/<program identity>`, `shared`. The zones exist even while empty; below them a context exists only while a name is bound under it. A first bind may be at any depth: no operation creates a context; nothing is bound under a binding (`ERR_VNDI_NOT_CONTEXT`) and a name with bindings under it is not bound (`ERR_VNDI_ALREADY_BOUND`) |
| lease | every binding of a service has a lease, default 30 s, range 5 s to 3600 s, renewed by the owner; expiry removes the binding and emits `removed` |
| ownership | only the owner (or an administrator) rebinds or unbinds; a second owner binding the name gets `ERR_VNDI_ALREADY_BOUND` |
| limits | 10000 bindings per host, 64 KiB per record, 1000 per program identity |
| persistence | none across a registry restart; owners re-register; watchers get `lost` |
| signing | every binding is a signed record; the owner signs with its key handle, and readers verify as in file 21 |

```vetra
$async $fn:"announce"(context services, service_reference me) -> Result[lease, naming_fault] {
    $var: composite_name name <- composite_name::of(&["application", program_identity(), me.service_name])?;
    $ret $await lease::bind(services, name, &me, 30s);      # renews in a routine until the lease is dropped
}
```

An expired lease reports `ERR_VNDI_LEASE_EXPIRED` to its owner.

# 4. File

| Item | Rule |
| :--- | :--- |
| url | scheme `file` with an empty authority and an empty path; `options.root` must lie under a `file` root of the policy |
| mapping | context = directory; binding = one value container file; attributes in a sibling container file; component bytes are encoded into file names (lowercase letters, digits, `_` kept; others written as hexadecimal groups), so no component can form a path |
| containment | all access is relative to an opened root directory handle; symbolic links, device files and mount crossings below the root are refused |
| link calls | the provider never makes or follows a link. The host call list also has `symlinkat` and `readlinkat` for the runtime (`vndi_link_make`, `vndi_link_read`): one entry directly in an opened folder, never the working folder, and only a target that stays below that folder (no `..`, no leading `/`, so `bin/x -> ../current/x` is refused). The gate itself checks this; reading additionally withholds a planted target that leaves the folder |
| write | write to a temporary file, flush, atomic rename; version = generation stored in the container, worked out from the signed statement (file 21 Section 6.4); compare-and-set under an advisory lock file |
| crash | a leftover temporary file is ignored and removed by the next writer |
| records | records, links, contexts and all attributes are signed, name bound and verified at every read; a store without such statements is refused (file 21 Section 6.4, with the migration) |
| removals | signed and kept under `.removals` in the root (file 21, rule SS9) |
| search pages | the store is asked again for what verification and the filter took out of a page, at most 16 times; a page that is still short carries the cursor |

The Java file system provider returns `java.io.File` objects for entries; this provider returns records only. Reading arbitrary files is the job of the file system library, not of naming.

# 5. Domain Name System

| Item | Rule |
| :--- | :--- |
| url | `dns://server:port/zone.example` (the server is mandatory and listed; there is no implicit use of the host resolver in version 1, **R17-VNDI-10**) |
| names | composite components are labels, most significant first (`com/example/www` under an empty zone is `www.example.com`) |
| lookup | a context for the node; DNS has no record values, so `lookup` of a leaf returns a context with attributes |
| attributes | record types `A`, `AAAA`, `NS`, `CNAME`, `PTR`, `MX`, `SRV`, `TXT` as attribute identifiers (library `dns_wire_to_attributes`); values are inert text |
| options | `initial_timeout` 1 s, `retries` 2 (doubling), `recursion` true; the JDK provider defaults to 1000 ms and 4 retries |
| transport | cleartext only today: needs the cleartext allowance of the policy (library rule NS-6); encrypted DNS transports are **R17-VNDI-11** |
| validation | rule `PI9` of file 21: unpredictable id and source port, source address, question, answer owner and type; compression pointers strictly backwards; bounded counts (rule NS-9). A datagram that does not answer the question is passed over and the wait goes on (at most 32 in an attempt); when nothing else arrives the lookup ends with `ERR_VNDI_ANSWER_REJECTED`. The library codec does not yet check answer owners |
| authoritative | satisfied only when the reply has the authoritative bit and the configured server is queried without cache |
| writes | `ERR_VNDI_OPERATION_UNSUPPORTED`; dynamic update is not offered |
| `CNAME` | returned as data; never chased to another server |

# 6. Directory Protocol

| Item | Rule |
| :--- | :--- |
| url | `ldap://host:port/`, `ldaps://host:port/`; `options.base` is the distinguished name of the mount root |
| names | each composite component is one relative distinguished name `type=value`, escaped on translation |
| value | an entry is a directory context; its record, if bound by VNDI, is stored in attributes `vetra-record-schema` and `vetra-record` (binary), signed in `vetra-record-statement` and `vetra-record-signature` (attribute descriptions allow no underscore); their registered object identifiers are **R17-VNDI-12**. Entries without them have attributes only and `lookup` returns a context |
| operations | bind: add; unbind: delete; modify_attributes: modify; rename: modify DN; compare; search |
| transport security | `ldaps`, or `ldap` with StartTLS before any bind; cleartext only by policy |
| connection | pooled per mount and principal; reconnect with backoff; a connection never changes principal |
| server results | the protocol result code is kept in the fault field `provider_status`; mapping in file 14 Section 5 |
| version | protocol version 3 only |

Controls, extended operations and authentication: file 12.

# 7. What Is Not Provided

| Java provider | Reason | Vetra substitute |
| :--- | :--- | :--- |
| RMI registry | stubs and remote dispatch with references that name factories | `registry` with service references |
| CORBA COS naming | object references to remote dispatch | same |
| NIS and other legacy providers | no demand | a brokered provider |
| operating system user and group databases | belong to the process library | a brokered provider |

# 8. Cross-Links

[`10-provider-interface.md`](10-provider-interface.md) · [`12-directory-protocol-extensions.md`](12-directory-protocol-extensions.md) · [`9-federation-mounts-and-url-resolution.md`](9-federation-mounts-and-url-resolution.md) · [`../../std/net/std-directory-services-library.md`](../../std/net/std-directory-services-library.md)
