# VNDI: TESTING AND CONFORMANCE

- **NOTE**: Status **DESIGN**. No VNDI test exists. Library tests are described in section 19 of [`../../std/net/std-directory-services-library.md`](../../std/net/std-directory-services-library.md).

## Table of Contents

1. [Conformance Profiles](#1-conformance-profiles)
2. [Test Layers](#2-test-layers)
3. [Provider Conformance Kit](#3-provider-conformance-kit)
4. [Security Tests](#4-security-tests)
5. [Determinism and Test Doubles](#5-determinism-and-test-doubles)
6. [Planned Layout](#6-planned-layout)
7. [Cross-Links](#7-cross-links)

---

# 1. Conformance Profiles

| Profile | Requires |
| :--- | :--- |
| `inert` | rules VN-S1 to VN-S12, VN-N1 to VN-N5 and every requirement of file 21, with the attack table cases of its Section 9; mandatory for every claim of conformance |
| `naming` | `inert`, files 2, 3, 6, 7, 14 with the `memory` provider |
| `directory` | `naming`, file 5 |
| `events` | `naming`, file 8 |
| `federation` | `naming`, file 9 |
| `protocol` | `directory`, file 12 and the `ldap` provider |
| `provider` | the kit of Section 3 for every feature the descriptor claims |

An implementation states the profiles it passes. A partly built feature is reported `OPERATION_UNSUPPORTED`, never simulated.

# 2. Test Layers

| Layer | Content |
| :--- | :--- |
| unit | name, url and filter parsers against accept and refuse vectors; record codecs; error mapping tables, each row once |
| model | context operations against a reference model over random operation sequences, including versions and links |
| concurrency | shared handles, single flight, cancellation at each await point, close during operations, watch overflow |
| fault | transport doubles: truncate, delay, reorder, duplicate, disconnect before and after a mutation is written |
| interoperation | directory and name servers in disposable containers; skipped with a stated reason where the host cannot run them |
| fuzz | every decoder fed from outside: urls, names, filters, wire messages, container records, broker messages, schema text, configuration text |
| bounds | each limit at the limit and one past it |
| command line | every command, both output forms, each exit code |

# 3. Provider Conformance Kit

The kit is a library that takes a provider setup and a descriptor and runs the cases of each claimed feature: operation table of file 3 Section 4, modification table of file 5 Section 3, search scopes and limits, cursor rules `P1` to `P4`, expectations, link rules, watch rules `W1` to `W8`, obligations `PV1` to `PV9`, broker rules `BK1` to `BK5` for brokered providers. Features not claimed are tested to return `ERR_VNDI_OPERATION_UNSUPPORTED`. The `memory` provider is the reference; any difference not allowed by a descriptor feature is a failure.

# 4. Security Tests

| Case | Expectation |
| :--- | :--- |
| names and values containing `${jndi:ldap://host/x}`, `$(...)`, `%24%7B`, backticks | stored and returned byte for byte or refused by name rules; no connection, no expansion |
| lookup of a component `ldap:` or `rmi:` | ordinary component; no network traffic |
| entry with `javaClassName`, `javaCodeBase`, `javaSerializedData`, `javaFactory`, `javaReferenceAddress` | attributes returned as bytes; nothing else happens |
| record with unknown schema number, wrong version, trailing bytes, oversize field | `SCHEMA_MISMATCH` |
| url with unlisted host; listed host with another port | `CAPABILITY_DENIED`, zero packets including host resolution |
| referral to another authority, in both modes | not followed |
| filter template fed `*)(objectClass=*` and NUL bytes | structure unchanged |
| link whose target is outside the grant | `CAPABILITY_DENIED` |
| two principals, same name, shared session cache | no cross hit |
| StartTLS refused or certificate wrong | closed, nothing sent in clear |
| simple bind with empty password | refused before sending |
| higher configuration layer widening a ceiling key | `CONFIGURATION_INVALID` |
| process observation during the whole suite | no process created, no library loaded after start, no file opened outside declared roots |
| faults, logs, metrics, audit after authenticated runs | contain no secret |

The attack table of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md) Section 9 names one further case per attack; each is mandatory.

# 5. Determinism and Test Doubles

| Double | Purpose |
| :--- | :--- |
| in-memory transport (library `directory_client` transport interface) | scripted servers |
| virtual clock injected into session | deadlines, time to live, leases without sleeping |
| seeded jitter | reproducible retries |
| fault provider | returns any chosen fault at any point |
| `local_only` grant | proves that application tests need no network |

# 6. Planned Layout

Planned test paths (none exist): `tests/platform/vndi/name/`, `tests/platform/vndi/context/`, `tests/platform/vndi/directory/`, `tests/platform/vndi/record/`, `tests/platform/vndi/consistency/`, `tests/platform/vndi/events/`, `tests/platform/vndi/mount/`, `tests/platform/vndi/provider/`, `tests/platform/vndi/security/`, `tests/platform/vndi/command_line/`. Paths and case names carry no digits, no hyphens and no phase wording.

# 7. Cross-Links

[`10-provider-interface.md`](10-provider-interface.md) · [`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md) · [`20-requirement-ledger.md`](20-requirement-ledger.md)
