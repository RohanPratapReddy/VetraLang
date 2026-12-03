# VNDI: SECURITY, CAPABILITIES AND PRIVILEGE LEVELS

- **NOTE**: Status **DESIGN**. The threat model of the library (section 7) and its rules `NS-1` to `NS-14` (section 15) apply unchanged; this file adds the authority model of the platform. The normative execution and ingestion requirements are in [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md).

## Table of Contents

1. [Threat Model](#1-threat-model)
2. [The Lessons of JNDI Injection](#2-the-lessons-of-jndi-injection)
3. [Security Rules](#3-security-rules)
4. [Capabilities](#4-capabilities)
5. [Privilege Levels and Zones](#5-privilege-levels-and-zones)
6. [Secrets and Information Flow](#6-secrets-and-information-flow)
7. [Residual Risks](#7-residual-risks)
8. [Cross-Links](#8-cross-links)

---

# 1. Threat Model

| Adversary | Can | Must not achieve |
| :--- | :--- | :--- |
| author of input text that reaches a name, filter or log line | choose any bytes | contact an endpoint, change a filter's structure, run code |
| hostile or compromised directory, name server, registry or broker | return any bytes, delay, drop, redirect | run code, escape limits, reach another provider, widen a grant |
| network attacker | read, modify, redirect traffic | read credentials, forge authenticated answers |
| unprivileged local program | use the registry socket | take another program's names, write platform zones |
| library inside the program | call VNDI with the handles it was given | gain authority beyond those handles |

Out of scope: a hostile host, kernel or compiler; the program's own misuse of data it decoded correctly.

# 2. The Lessons of JNDI Injection

| Event | Facts |
| :--- | :--- |
| Log4Shell, `CVE-2021-44228` (CVSS 10.0) | Log4j 2 evaluated lookup expressions such as `${jndi:ldap://...}` found in logged data; the JNDI lookup contacted an attacker's endpoint and could load and run code. First fixed in 2.15.0 |
| `CVE-2021-45046` | the first fix was incomplete for some configurations; fixed in 2.16.0 |
| `CVE-2021-45105` | self-referential lookups recursed without bound (denial of service); fixed in 2.17.0 |
| JDK hardening over several releases | remote codebase loading for RMI and LDAP references was disabled by default and later the switches that re-enabled it were removed; deserialization from LDAP attributes was disabled by default (`com.sun.jndi.ldap.object.trustSerialData`); object factory filters (`jdk.jndi.object.factoriesFilter` and per-protocol filters) were added |

| Lesson | VNDI answer |
| :--- | :--- |
| a lookup string built from data is an execution primitive when lookup can construct objects | lookup returns data only; there is nothing to construct (file 6) |
| a default that is off but switchable gets switched on, and gadgets remain on the local class path even when remote loading is off | no switch exists; no local factory selection by data either |
| a name that selects its own protocol turns any name into an outbound request | plain names never select a protocol (file 2 Section 5) |
| expression expansion inside data is the entry point | no component of VNDI expands anything (VN-N1) |
| deny lists of classes and protocols lag behind | closed allow lists: schemes, providers, schemas, controls, endpoints |
| unbounded recursion is its own vulnerability | depth, count, step, byte and time bounds on every operation |
| outbound authority was ambient | explicit grant plus listed endpoints |

# 3. Security Rules

| Id | Rule | Enforced by |
| :--- | :--- | :--- |
| VN-S1 | **no code from names**: no operation loads, links, instantiates, evaluates, translates or calls code selected by a name, record, attribute, control, referral, event or configuration value. No option, profile, privilege level or provider can enable it | absence of the mechanism; conformance level N0 |
| VN-S2 | no serialization of objects, closures or addresses; records are decoded only by the receiver's compiled codec | types |
| VN-S3 | `$std::naming` and its providers use no `$dynamic` or `$lang` import, no foreign call chosen by data and no process creation | build check on the module imports (**NEEDS (VC-08)** as a lint) |
| VN-S4 | remote schemes are denied unless policy and grant list the exact scheme, host and port; checked before any packet, including host resolution | session |
| VN-S5 | transport security required; certificate verification cannot be disabled | provider |
| VN-S6 | referrals and discovered endpoints never extend authority | session |
| VN-S7 | every input from outside is bounded and strictly decoded; a violation closes the connection | provider |
| VN-S8 | filters and names built from untrusted input go through typed constructors | types |
| VN-S9 | the cache is partitioned by principal and grant | session |
| VN-S10 | every denial and every mutation is auditable | observe |
| VN-S11 | the default of every security-relevant setting is the strictest value, and higher layers only tighten | config |
| VN-S12 | a failure is never turned into success: no fallback to cleartext, to anonymous, to another endpoint class or to cached data after a denial | session, provider |

# 4. Capabilities

Capability strings follow the grammar of the sandbox, `kind[:action[:scope]]` ([`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md) Section 5.2). The kind `naming` is new there (**NEEDS (VC-07)**, **R17-VNDI-15**).

```text
naming:<action>:<scheme>://<authority>/<name prefix>
```

| Action | Allows |
| :--- | :--- |
| `lookup` | lookup, lookup_link, get_attributes, compare, schema reads, extended who am I |
| `list` | list, list_bindings |
| `search` | search, search_matching |
| `watch` | watches |
| `bind` | bind, rebind, unbind, create and destroy of contexts, links, rename |
| `modify` | attribute modification, password modify |
| `read_secret` | secret attributes |
| `administer` | acting on bindings owned by others in the registry, platform zones |

Scope matching is on whole components after mount translation; there are no wildcards in host or port; the name prefix is a composite name (`/` alone is the whole mount). `rename` needs `bind` on both names. A subtree search needs `search` on the base; entries under a narrower denial are omitted.

A remote provider additionally needs the network capability `net:connect:host:port`; `file` needs `fs:read` (and `fs:write`) on the root. Both layers are checked: VNDI first, the VVM bridge again.

```vetra
$struct: naming_grant { }                        # unforgeable: constructible only inside $std::naming::security (NEEDS (VC-09))

$impl: naming_grant {
    $static $fn:"from_runtime"() -> Result[naming_grant, naming_fault];     # the frozen capability set of this VM instance
    $static $fn:"local_only"() -> naming_grant;                             # memory and local, no remote, no file
    $fn:"restrict"(&grant_restriction narrow) -> naming_grant;              # intersection only
    $fn:"permits"(naming_action action, &naming_target target) -> bool;
}
```

Libraries receive a restricted grant or, better, a `context` handle, which already embodies one. `naming_grant::from_runtime` is the analogue of what Java permissions and `jndi` system properties tried to express globally. The grant is also what builds the library's `AuthorityPolicy` value (library rule NS-5); there is no global policy variable.

# 5. Privilege Levels and Zones

```vetra
$enum: naming_privilege : uint8 { guest = 0, application = 1, administrator = 2, platform = 3 }
```

| Level | Who | May hold |
| :--- | :--- | :--- |
| `guest` | `$strict` sandbox profile, untrusted code | `local_only`, restricted further; no remote, no file |
| `application` | ordinary programs | what policy grants; own zone in the registry |
| `administrator` | operator tools run with that authority | `administer`, `system` zone |
| `platform` | the VRE itself | `runtime` zone |

| Zone (first component in `registry`) | Write | Read |
| :--- | :--- | :--- |
| `runtime` | platform | all with `lookup` |
| `system` | administrator | granted programs |
| `application/<program identity>` | that program, administrator | owner and those granted |
| `shared` | application (owner of the binding) | granted programs |

The level comes from the VRE policy (image identity and sandbox profile), never from a call argument. In a sandbox profile `$strict` the level is `guest`; `$device` programs are `application` with no remote naming.

**Ring separation**: `$std::naming` is user-layer code. Modules marked `$privilege: ring0;` (the engine kernels) can neither call it nor be called by it (the compiler's privilege lattice). Engine dunders, the offset table of `__vetragot__` and controller state are not entries of any namespace, and no provider may expose them.

# 6. Secrets and Information Flow

| Item | Rule |
| :--- | :--- |
| credentials | opaque, from a key store or handed in; zeroized; never in urls, configuration, logs, faults, cache keys (a digest of the principal identity, not of the secret) |
| secret attributes | returned only with `read_secret`; never cached |
| faults | a denial does not reveal whether the name exists: the grant check precedes resolution |
| server messages | diagnostic text from servers is truncated, control bytes escaped, marked as remote text, never interpreted |
| records at rest | sealed or encrypted where the mount demands it |
| dumps | VNDI buffers holding secrets use secure memory (`$secure_zero`), excluded from crash dumps |

# 7. Residual Risks

| Risk | Statement |
| :--- | :--- |
| a trusted directory returns wrong data | the program reaches a wrong but listed endpoint; authenticate the service itself |
| plain DNS | spoofable; treat as untrusted hints; no security decision on it |
| denial of service by a slow server | bounded by deadlines and in-flight limits, not eliminated |
| application-level injection after decoding | outside VNDI |
| a broker with bugs | confined to its mount by BK2; it can still lie |

# 8. Cross-Links

[`6-typed-bindings-service-references-and-codecs.md`](6-typed-bindings-service-references-and-codecs.md) · [`4-environment-and-configuration.md`](4-environment-and-configuration.md) · [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md) · [`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md) · [`../../engines/memory-safety.md`](../../engines/memory-safety.md)
