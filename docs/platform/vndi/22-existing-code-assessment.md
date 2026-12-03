# VNDI: ASSESSMENT OF EXISTING CODE (REPORT ONLY)

- **NOTE**: Snapshot of branch `staging` at commit `eda5d016`, with the library sources read from branch `dev`. Nothing was edited, built or run; findings come from reading the sources.

## Table of Contents

1. [Where the Code Is](#1-where-the-code-is)
2. [The vndi Folder](#2-the-vndi-folder)
3. [Stubs on Staging](#3-stubs-on-staging)
4. [Directory Services Library on Branch dev](#4-directory-services-library-on-branch-dev)
5. [Differences between that Library and this Design](#5-differences-between-that-library-and-this-design)
6. [Cross-Links](#6-cross-links)

---

# 1. Where the Code Is

| Path | Branch | Content |
| :--- | :--- | :--- |
| `vetra/vdk/vre/vlib/_base/` | staging | implicit prelude packages; no naming or directory code found |
| `vetra/vdk/vre/vlib/stdlib/` | staging | explicit std families; `net/` holds the stubs of Section 3 |
| `vetra/vdk/vre/vlib/vndi/` | staging, working tree only | empty directory, no file, not tracked by git |
| `vetra/std/net/directory_services/` and its tests | `dev` only | the library described by the std document; removed from `staging` with the other non-base trees (commit `dc2cb687`) |
| `docs/.vetra/std/net/directory_services/` | staging | its interface and status notes |

Consequence: wherever this set says the library is built, it means **built on `dev`, absent on `staging`**. Its natural place on `staging` is `vetra/vdk/vre/vlib/stdlib/net/directory_services/` (proposal, **R17-VNDI-23**).

# 2. The vndi Folder

There is no code in `vetra/vdk/vre/vlib/vndi/`, hence nothing in it violates or satisfies any requirement. The module tree of [`1-overview-goals-and-architecture.md`](1-overview-goals-and-architecture.md) Section 5 is placed there. The folder is a sibling of `_base` and `stdlib`, which have no registration for it: neither the prelude facade nor the stdlib facade lists a naming package, so `$std::naming` resolves to nothing today (R17-VNDI-01).

# 3. Stubs on Staging

None of these loads code or starts a process. All are placeholders that report success without doing the security work their names promise; they must not be presented as VNDI or used as its base.

| Symbol (file under `vlib/stdlib/net/`) | Finding | Violates |
| :--- | :--- | :--- |
| `LdapV3BerDirectoryClient` (`mq_ldap_ssh_webplatform.vtra`) | `simple_bind` marks the client bound with no credential, no transport, no TLS and no server answer; `encode_ber_tlv` is not an encoder | EP8, PI1, PI12 |
| `LdifRecordParser` (same) | accepts any `dn` and change type, no parsing, no limits | IM1, IM2, PI6, PI8 |
| `JavaJndiDirContext` (`net_polyglot.vtra`) | takes any provider url string; unbounded name list | EP1, UT1, PI4, PI6 |
| `PyLdap3Connection` (same) | `start_tls` returns true and records an upgrade without a handshake | EP8 |
| `DnsRecursiveResolver` (`sockets_dns_quic.vtra`) | `put_record` caches any name and value with any lifetime; unbounded cache; sequential transaction ids from a seed; empty string for a miss | PI9, PI10, PI6 |
| `DnssecRrsigVerifier` (same) | `verify_window_and_tag` checks tag, algorithm and time only and counts a "verification"; no signature is checked | PI1, SG1 (a name that claims verification that does not happen) |
| `SshV2TransportChannel.authenticate_pubkey` (`mq_ldap_ssh_webplatform.vtra`) | any non-empty fingerprint authenticates | outside VNDI; reported because it sits beside the directory stub |

Recommendation: remove the first four when the `ldap` provider lands, or rename and mark them so that nothing can take them for security components.

# 4. Directory Services Library on Branch dev

Read: `authority_policy`, `referral_policy`, `directory/client`, `dns_wire`, and the headers of `composite_name` and `binding_schema`. The library keeps the no-execution property: closed scheme and provider tables, data-only results, refusal of `$ { } %` in urls, no process or loading path was seen. Gaps against [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md):

| Part | Finding | Requirement | Severity |
| :--- | :--- | :--- | :--- |
| `dns_wire` | `dns_wire_response_decode` checks id and question but not the **owner name or type of answer records**; `dns_wire_to_attributes` attaches every answer to the requested owner. A reply can inject records for unrelated names | PI9 | high once a transport exists |
| `dns_wire` | transaction id is the caller's; no rule about randomness, source address or port | PI9 | transport duty, unspecified |
| `authority_policy` | hosts are matched as text; nothing checks resolved addresses, and no interface exists for it | EP3, EP4 | high once a transport exists |
| `authority_policy` | bytes of 128 and above are allowed in url paths without normalization or script checks | PI4, PI5 | medium |
| `composite_name` | utf8 and control characters are checked; normalization, bidirectional and zero width characters and mixed scripts are not mentioned | PI4, PI5 | medium |
| `directory/client` | transport security state and certificate verification are whatever the injected transport reports (`secure`, `upgrade`); StartTLS buffered-data injection **is** refused | EP8 | the transport must be owned and verified |
| `binding_schema` | the stored binding declares the schema number by which it is verified; no signature, name binding, sequence or expiry | PI2, SG1, and rule of file 6 | high for shared or remote stores |
| `binding_schema` with sealed values | sealing (integrity or encryption) is available but optional and does not bind the name or a sequence | SG1, 6.2 | high |
| whole library | no revocation, quarantine, provenance or audit | PI12, PI13, QR | not in its scope; VNDI must add |

Not read: `memory_context`, `directory/wire`, `filter_match`, `attribute_set`, `provider_table`, `names`; no claim is made about them beyond their documents.

# 5. Differences between that Library and this Design

| Topic | Library | VNDI |
| :--- | :--- | :--- |
| language level and style | `$lang: 1`, caller buffers, `int64` statuses | `$async`, typed values, `Result` |
| referral depth default | `referral_policy_default` sets `max_depth` 3, cap 8 (its documents also state 8) | configured default 8; must be reconciled (R17-VNDI-24, default: 3) |
| schema selection on read | by the stored schema number | by the receiver's type, number must match |
| record integrity | optional sealing | signature mandatory outside `memory` and `local` |
| unicode names | any non-control utf8 | normalization, script and invisible-character rules |
| DNS answers | all answers of known types | owner and type checked |
| event delivery | synchronous listener | bounded channel |
| mounts | none | configured mount table |

# 6. Cross-Links

[`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md) · [`19-open-questions-compiler-needs-and-status.md`](19-open-questions-compiler-needs-and-status.md) · [`../../std/net/std-directory-services-library.md`](../../std/net/std-directory-services-library.md)
