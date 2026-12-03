# VNDI: FEDERATION, MOUNTS, REFERRALS AND URL RESOLUTION

- **NOTE**: Status **DESIGN**. The library federates only by the url scheme and states that a binding never carries a provider or a class (library section 13); mount points between providers are deferred there (section 22). This file defines them.
- **NOTE (normative security)**: an implementation of this file MUST satisfy EP1 to EP8, UT4, UT5 of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md); no option disables them.

## Table of Contents

1. [Federation in JNDI and in VNDI](#1-federation-in-jndi-and-in-vndi)
2. [The Mount Table](#2-the-mount-table)
3. [Resolution](#3-resolution)
4. [Boundaries](#4-boundaries)
5. [Url Resolution](#5-url-resolution)
6. [Referrals](#6-referrals)
7. [Cross-Links](#7-cross-links)

---

# 1. Federation in JNDI and in VNDI

In JNDI a provider that reaches the end of its own naming system throws `CannotProceedException` with the resolved object and the remaining name, and `NamingManager.getContinuationContext` builds a context for the next system, possibly from a reference stored in the first. In VNDI the boundaries are **configuration**: the session holds a table from name prefixes to provider roots. Stored data cannot add a row, so a name can never lead from one provider into another that the configuration did not name.

# 2. The Mount Table

```vetra
$enum: mount_mode : uint8 { read_only = 0, read_write = 1 }
$enum: record_protection : uint8 { signed = 0, signed_and_encrypted = 1 }   # no unsigned mode; memory and local carry process provenance

$struct: mount_entry {
    composite_name        prefix;             # 1 to 8 components
    naming_url            url;                # scheme selects the provider from the closed table
    Option[provider_id]   provider;           # set for brokered providers
    mount_mode            mode       <- mount_mode::read_only;
    Option[str]           credential_id;
    authentication        authentication <- authentication::anonymous;
    record_protection     protect    <- record_protection::signed;
    duration              connect_deadline <- 3s;
    $list[naming_url]     fallbacks;          # same scheme, tried in order
    provider_options      options;            # typed per provider, file 11
}
```

```yaml
naming:
  mounts:
    - { prefix: "application", url: "file:///", mode: read_only, options: { root: "/var/lib/app/names" } }
    - { prefix: "corporate/people", url: "ldaps://directory.internal.example:636/", authentication: simple,
        credential_id: directory-reader, options: { base: "ou=people,dc=example,dc=com" } }
    - { prefix: "session", url: "memory://session/" , mode: read_write }
    - { prefix: "services", url: "registry:///" }
```

| Rule | Statement |
| :--- | :--- |
| M1 | at most 64 mounts; two equal prefixes are `ERR_VNDI_MOUNT_INVALID`; nested prefixes are allowed and the longest wins |
| M2 | every endpoint, fallbacks included, must pass the policy and the grant at `open_session` |
| M3 | the table is immutable for the life of the session; `restrict` may remove mounts or make them read only |
| M4 | name levels above a mount (`corporate` in the example) are synthetic read-only contexts that list the mount points they lead to |
| M5 | a binding in an outer provider that equals or lies below a deeper mount prefix is hidden by the mount; creating one through the session is `ERR_VNDI_RESERVED_NAME` |

# 3. Resolution

```text
resolve(name):
    check grant on name
    m := mount with the longest prefix of name
    if none: if name is a proper prefix of some mount prefix, return the synthetic context
             else ERR_VNDI_NAME_NOT_FOUND
    rest := name without m.prefix
    translated := provider(m).translate(m.base, rest)      # composite components to provider compound name
    perform the operation on provider(m) with translated, following links inside m
```

Translation is component by component: one composite component becomes exactly one level of the provider name (one DNS label, one relative distinguished name written as `type=value`, one path segment). A component is never split on the provider's separator; it is escaped, or refused when the syntax cannot carry it. JNDI's weak and strong separation styles for composite names are thereby fixed to strong separation.

A fault from a provider carries `resolved_prefix` and `remaining_name` in composite form, the information of `getResolvedName` and `getRemainingName`.

# 4. Boundaries

| Operation across mounts | Behaviour |
| :--- | :--- |
| `rename` | `ERR_VNDI_BOUNDARY_REFUSED` |
| link target | `ERR_VNDI_LINK_INVALID` |
| `search` with scope `subtree` | stops at deeper mounts; with `cross_mounts` it also searches them, each under its own grant, limits shared; a failing mount makes the page `partial` |
| `list` | shows a deeper mount point as a child context without contacting it |
| `watch` subtree | does not cross mounts |
| `destroy_subcontext` of a context that contains a mount point | `ERR_VNDI_CONTEXT_NOT_EMPTY` |

# 5. Url Resolution

Url contexts of JNDI become one explicit call:

```vetra
$struct: resolved_url { context ctx; composite_name remaining; }

$async $fn:"resolve_url"(&naming_url url, operation_options opt) -> Result[resolved_url, naming_fault];   # on naming_session
```

| Rule | Statement |
| :--- | :--- |
| U1 | the scheme selects a provider from the closed table; there is no factory search |
| U2 | host and port must be listed by the grant and policy; otherwise `ERR_VNDI_CAPABILITY_DENIED` and nothing is contacted (no name resolution of the host either) |
| U3 | credentials of mounts are used only when the url's scheme, host and port equal the mount's; otherwise the connection is anonymous |
| U4 | no other operation accepts or detects urls |
| U5 | a url that came from untrusted input should be refused by the program; if it is passed anyway, U2 limits it to listed endpoints |

# 6. Referrals

A referral is data: urls returned by a server.

| Mode | Behaviour |
| :--- | :--- |
| `report` (default) | search pages carry `referrals`; other operations fail `ERR_VNDI_REFERRAL` with the urls in the fault; nothing is contacted |
| `follow_same_authority` | followed only when scheme, host and port equal the connection that returned it, grant and policy accept it, depth below `referral_depth` (at most 8) and the target was not visited in this operation (`ERR_VNDI_REFERRAL_LOOP`); the same connection is used |

Following a referral to another authority is an explicit program act: inspect the url and call `resolve_url`, which applies U2 and U3. This replaces `ReferralException.getReferralContext`, `skipReferral` and `retryReferral`.

# 7. Cross-Links

[`2-names-parsing-and-urls.md`](2-names-parsing-and-urls.md) · [`4-environment-and-configuration.md`](4-environment-and-configuration.md) · [`11-standard-providers.md`](11-standard-providers.md) · [`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md)
