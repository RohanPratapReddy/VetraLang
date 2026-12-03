# VNDI: STATUS, OPEN QUESTIONS, COMPILER NEEDS AND SOURCES

## Table of Contents

1. [Status](#1-status)
2. [Open Questions and Chosen Defaults](#2-open-questions-and-chosen-defaults)
3. [Language and Compiler Needs](#3-language-and-compiler-needs)
4. [Library and Platform Needs](#4-library-and-platform-needs)
5. [Conflicts and Notes Found While Writing](#5-conflicts-and-notes-found-while-writing)
6. [Sources](#6-sources)
7. [Cross-Links](#7-cross-links)

---

# 1. Status

| Item | State |
| :--- | :--- |
| `$std::naming` and `vetra/vdk/vre/vlib/vndi/` | partly built: type checks, and memory, local and signed file paths (records and links) pass local tests; network, registry and broker paths not executed; features needing TLS, authenticated encryption, a key store or runtime capabilities are refused |
| library foundation `$std::net::directory_services` | partly built on `dev`; absent on `staging` (file 22) |
| `LdapV3BerDirectoryClient` in `vetra/vdk/vre/vlib/stdlib/net/mq_ldap_ssh_webplatform.vtra` | an older stub; not part of VNDI; to be removed or redirected when the `ldap` provider is built |
| error band, configuration keys, capability kind, command group | claimed or proposed here only |

# 2. Open Questions and Chosen Defaults

| Id | Question | Default taken |
| :--- | :--- | :--- |
| R17-VNDI-01 | import root and std family name | `$std::naming` (the scaffolding names the API `vetra.naming` and the image `vndi.var`) |
| R17-VNDI-02 | multi-valued relative names compare as sets, unlike the library today | sets in `$std::naming`; change the library later |
| R17-VNDI-03 | add `naming.*` keys and `conf/policy/naming.yml` to the VRE catalog | add them; unknown `naming` keys are errors |
| R17-VNDI-04 | editing directory schema on a server | not in version 1 |
| R17-VNDI-05 | allocation authority for binding schema numbers | none; unique per session, name verified with number |
| R17-VNDI-06 | byte schemas of broker messages | fix with the first implementation |
| R17-VNDI-07 | third-party linked providers and new url schemes | not offered; use a broker |
| R17-VNDI-08 | registry across hosts | one host only |
| R17-VNDI-09 | who runs the registry daemon, socket path | a host service under `sysd`; path chosen at build |
| R17-VNDI-10 | `dns` without a named server (host resolver) | server mandatory |
| R17-VNDI-11 | encrypted DNS transports | later; plain DNS needs the cleartext allowance |
| R17-VNDI-12 | object identifiers of the record attributes | request real assignments before any interoperable release |
| R17-VNDI-13 | caller-supplied raw controls | refused |
| R17-VNDI-14 | GSSAPI | not offered |
| R17-VNDI-15 | capability kind `naming` in the VVM grammar | add it |
| R17-VNDI-16 | registration of band `E1-1200..E1-1279` | register in the convention table and the registry sources |
| R17-VNDI-17 | `err.vrg` namespace field versus numbered namespaces | keep `E1-` in source; the registry owner decides the mapping |
| R17-VNDI-18 | command group `vetra naming` | add to the CLI document |
| R17-VNDI-19 | scaffolding document counts and target rows for this set | the scaffolding owner adds them; not edited by this set |
| R17-VNDI-20 | snake_case type names in this set versus existing PascalCase examples | snake_case (default of `R11-NAME-01`) |
| R17-VNDI-21 | profile for non-ASCII names outside authority identifiers | `single_script`, form C |
| R17-VNDI-22 | byte schemas of record statement, revocation list, trust state, quarantine, provider manifest; signing key management | Ed25519 and SHA-512 over the unified value container; fix bytes with the first implementation |
| R17-VNDI-23 | where the library lands on `staging` | `vetra/vdk/vre/vlib/stdlib/net/directory_services/`; port from `dev` before VNDI |
| R17-VNDI-24 | referral depth default (library code 3, its text and this set 8) | 3; the `naming.limits.referral_depth` default is 3 |
| R17-VNDI-25 | mandatory signatures make existing unsigned stores unreadable as records | keep mandatory; unsigned directories remain usable for attributes with `transport_authenticated` provenance |

# 3. Language and Compiler Needs

"Not verified" means the construct appears in the conventions but no check was made that the compiler `compl` accepts it in the form used here.

| Id | Need | Used by | State | Fallback until then |
| :--- | :--- | :--- | :--- | :--- |
| VC-01 | `$async $fn` declared in `$trait` and implemented in `$impl` | files 3, 5, 10, 12 | not verified | inherent methods on the handle types |
| VC-02 | static trait methods and a way to name the implementing type in a trait signature (`$self_type` above is a placeholder) | file 6 | does not exist as written | generic functions that take explicit codec function values |
| VC-03 | user-definable `$@derive(naming_record)` with `@schema(number, version)`; an empty derived `$impl` | files 1, 6 | does not exist | hand-written codec |
| VC-04 | a parameter that must be a compile-time constant; compile-time validated name and filter literals | files 2, 5 | does not exist | run-time parse of program text |
| VC-05 | build-time provider registration from the package manifest into a generated closed table | file 10 | does not exist | brokers |
| VC-06 | `$dyn` trait objects for provider connections | file 10 | only word-table entries seen in `compl` | closed `$enum` of connections |
| VC-07 | capability kind `naming` in the VVM capability grammar | file 13 | does not exist | map to `net`, `fs` plus in-library checks |
| VC-08 | module lint: no `$dynamic`, `$lang`, process or code-loading import under `$std::naming` | file 13 | does not exist | review and a build script test |
| VC-09 | types constructible only inside their package, enforced (unforgeable capabilities) | file 13 | not verified | grant checked again at the VVM bridge |
| VC-10 | generic methods with trait bounds on handle types (`lookup_as[t: naming_record]`) | files 3, 6 | not verified | free generic function |
| VC-11 | `cancel_token`, deadline values and handle cancellation | file 7 | names pending (R2-A3-19) | channel plus `$timeout` in `$select` |
| VC-12 | default values for parameters and struct fields; array and list literals as arguments | many | not verified | explicit builders |
| VC-13 | the names-from-data check (`E_NAME_FROM_DATA` proposal) | file 1 | proposed in conventions, not built | review |
| VC-14 | borrow checking of `&mut` record writers and handles | file 6 | not enforced today | convention |
| VC-15 | static taint tracking of text from outside the program | file 21 | does not exist | typed `untrusted_text` for what VNDI returns |
| VC-16 | Unicode normalization, script and default-ignorable tables in the std library | file 21 | presence not verified | ASCII only names |

Async routines, channels and `$select` have been built recently; their combination with traits and generics is part of VC-01 and VC-10.

# 4. Library and Platform Needs

| Need | For |
| :--- | :--- |
| the library itself on `staging`; DNS answer owner and type checks; address checks at connect | file 22 |
| socket and TLS transport for `directory_client` and `dns_wire` | `ldap`, `ldaps`, `dns` |
| controls, SASL, extensible filters, modify DN, compare, multi-change modify on the wire | files 5, 12 |
| compaction of the memory context byte store; versions per binding | `memory`, expectations |
| directory schema types and a strict schema text parser | file 5 |
| registry daemon; file provider | file 11 |
| secure key store access | credentials |

# 5. Conflicts and Notes Found While Writing

| Note | Detail |
| :--- | :--- |
| library location | the std document describes the library; on `staging` libraries live under `vetra/vdk/vre/vlib/{_base, stdlib}` and the directory services sources exist only on `dev` (file 22) |
| namespace meaning | the registry file format reads the namespace field as a module identifier; the error convention uses numbered namespaces (R17-VNDI-17) |
| federation | the library federates by url scheme only; VNDI adds mounts above it and keeps the rule that bindings carry no provider |
| events | the library delivers synchronously and refuses changes inside a listener; VNDI delivers through channels, so its consumers are free to change |
| search `count_limit` | JNDI uses 0 for unlimited; VNDI has no unlimited |
| DNS retries | VNDI default 2, JDK provider 4 |
| "VNDI lookups" | the request names lookups; this set covers the whole interface because lookup cannot be specified without names, security and providers |

# 6. Sources

Java facts were taken from the official documentation: the `java.naming`, `jdk.naming.dns` and `jdk.naming.rmi` module and package pages under `docs.oracle.com/en/java/javase/25/docs/api/`, and the JNDI tutorial on federation under `docs.oracle.com/javase/jndi/tutorial/`. Log4Shell facts: `logging.apache.org/security.html`. The JDK hardening history is summarized without release numbers where no primary page could be read; check the JDK release notes before quoting versions. Protocol identifiers and result codes: RFC 2696, 2891, 3062, 3296, 3909, 4511, 4513, 4514, 4515, 4532, 4533, 7677, cited from knowledge of those documents and to be checked by implementers.

# 7. Cross-Links

[`0-index.md`](0-index.md) · [`14-errors-and-status-codes.md`](14-errors-and-status-codes.md) · [`20-requirement-ledger.md`](20-requirement-ledger.md)
