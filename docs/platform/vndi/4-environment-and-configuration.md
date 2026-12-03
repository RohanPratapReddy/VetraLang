# VNDI: ENVIRONMENT AND CONFIGURATION

- **NOTE**: Status **DESIGN**. The library accepts a closed set of environment keys with inert text values (library section 13: `provider`, `referral`, `referral_depth`, `count_limit`, `step_limit`, `link_depth`, `tls`; any other key is `NAMING_ERR_PROPERTY_UNKNOWN`). VNDI has a typed configuration value; its text form is the VRE configuration mechanism ([`../vre/5-runtime-configuration-system.md`](../vre/5-runtime-configuration-system.md)).

## Table of Contents

1. [Principles](#1-principles)
2. [The Configuration Value](#2-the-configuration-value)
3. [Key Catalog](#3-key-catalog)
4. [The Policy File](#4-the-policy-file)
5. [Layering](#5-layering)
6. [Credentials](#6-credentials)
7. [JNDI Environment Properties](#7-jndi-environment-properties)
8. [Cross-Links](#8-cross-links)

---

# 1. Principles

| # | Principle |
| :-: | :--- |
| 1 | configuration is a typed value passed to `open_session`; there is no mutable per-context environment and no inheritance of changes |
| 2 | no source is read implicitly: no resource files on a search path (`jndi.properties`), no process environment variables, no system properties. `naming_config::from_runtime()` is an explicit call that reads the VRE layers |
| 3 | keys are a closed catalog; an unknown key in a `naming` file is `ERR_VNDI_CONFIGURATION_INVALID` (stricter than the generic VRE warning, because a misspelt security key must not be ignored) |
| 4 | values are data; no value names a class, a library, a path of code or a factory |
| 5 | security keys can only be tightened by higher layers |

# 2. The Configuration Value

```vetra
$enum: referral_mode : uint8 { report = 0, follow_same_authority = 1 }
$enum: tls_mode : uint8 { required = 0, cleartext_where_policy_allows = 1 }
$enum: read_consistency : uint8 { cached = 0, revalidate = 1, authoritative = 2 }

$struct: naming_limits {
    uint32 count_limit    <- 1000;       # entries per search or list; 0 is refused
    uint32 step_limit     <- 1000000;    # evaluation steps of memory providers
    uint32 link_depth     <- 8;
    uint32 referral_depth <- 3;
    uint32 batch_size     <- 256;
    uint32 max_in_flight  <- 64;         # per mount
    uint64 max_response_bytes <- 1048576;
}

$struct: naming_config {
    $list[mount_entry] mounts;                                 # file 9
    referral_mode      referral    <- referral_mode::report;
    tls_mode           tls         <- tls_mode::required;
    read_consistency   consistency <- read_consistency::cached;
    duration           deadline    <- 10s;                     # per operation, never unlimited
    naming_limits      limits      <- naming_limits::default();
    retry_policy       retry       <- retry_policy::default();  # file 7
    cache_policy       cache       <- cache_policy::default();  # file 7
    $list[str]         languages;                              # BCP 47 tags, preference order
    observe_config     observe     <- observe_config::default(); # file 16
}

$impl: naming_config {
    $static $fn:"empty"() -> naming_config;
    $static $fn:"from_runtime"() -> Result[naming_config, naming_fault];
    $static $fn:"from_text"(&str yaml) -> Result[naming_config, naming_fault];
    $fn:"validate"() -> Result[void, naming_fault];
}
```

`count_limit` and `deadline` differ from JNDI `SearchControls`, where 0 means unlimited: an unbounded operation does not exist here. The maxima are `count_limit` 1000000, `deadline` 1 h.

# 3. Key Catalog

Keys live under `naming.` in the VRE layer stack. Adding them to the VRE catalog is **R17-VNDI-03**.

| Key | Type | Default | Ceiling | Meaning |
| :--- | :--- | :--- | :-: | :--- |
| `naming.mounts` | list of mount maps | empty | yes | Section 4 of file 9 |
| `naming.referral` | `report\|follow_same_authority` | `report` | yes | referral handling |
| `naming.tls` | `required\|cleartext_where_policy_allows` | `required` | yes | transport security |
| `naming.consistency` | `cached\|revalidate\|authoritative` | `cached` | no | default read consistency |
| `naming.deadline` | duration | `10s` | no | default operation deadline |
| `naming.limits.count` | `u32` | `1000` | yes | `count_limit` |
| `naming.limits.steps` | `u32` | `1000000` | yes | `step_limit` |
| `naming.limits.link_depth` | `u32` (1..32) | `8` | yes | link follows |
| `naming.limits.referral_depth` | `u32` (0..8) | `3` | yes | referral chain length |
| `naming.limits.batch` | `u32` (1..4096) | `256` | no | page size |
| `naming.limits.in_flight` | `u32` | `64` | yes | concurrent operations per mount |
| `naming.limits.response_bytes` | size | `1M` | yes | bytes per response |
| `naming.retry.attempts` | `u32` (1..8) | `3` | no | read attempts |
| `naming.retry.backoff` | duration | `100ms` | no | first backoff, doubled, with jitter |
| `naming.cache.enable` | bool | `true` | no | file 7 |
| `naming.cache.entries` | `u32` | `4096` | yes | |
| `naming.cache.bytes` | size | `16M` | yes | |
| `naming.cache.ttl_max` | duration | `300s` | yes | cap over provider time to live |
| `naming.cache.ttl_negative` | duration | `5s` | yes | not-found entries; maximum `30s` |
| `naming.cache.stale_on_error` | bool | `false` | yes | serve expired data when the provider fails |
| `naming.watch.queue` | `u32` (1..65536) | `256` | yes | events buffered per watch |
| `naming.watch.max` | `u32` | `128` | yes | watches per session |
| `naming.languages` | list | empty | no | preferred languages |
| `naming.observe.audit` | `off\|mutations\|all` | `mutations` | yes | denials are always audited |

Text values use the strict decimal parser or fixed words (library section 13). There is no interpolation.

# 4. The Policy File

`conf/policy/naming.yml`, with the other VRE policy files; it is the ceiling for authority.

```yaml
version: 1
schemes:                       # a scheme not listed here is denied; memory and local are always permitted
  - scheme: ldaps
    endpoints: [ "directory.internal.example:636" ]      # exact host and port, no wildcard, no suffix
    addresses: [ "10.20.0.0/24" ]                       # required for private ranges (file 21, EP3)
  - scheme: dns
    endpoints: [ "192.0.2.53:53" ]
    cleartext: true
  - scheme: file
    roots: [ "/var/lib/app/names" ]
  - scheme: registry
trust_anchors:
  - { id: internal-ca, file: "conf/trust/internal-ca.pem" }
record_signers:
  - { id: acme-release, key_file: "conf/trust/acme-release.pub", mounts: [ "corporate" ] }
revocation: { file: "conf/trust/revoked.yml", max_age: "24h" }
trust_state: "/var/lib/vetra/naming/trust-state"
credentials:
  - { id: directory-reader, source: key-store, key: "naming/directory-reader" }
programs:
  - match: { signer: "acme-release" }
    grant: [ "naming:lookup:ldaps://directory.internal.example:636/", "naming:search:ldaps://directory.internal.example:636/" ]
deny: [ "naming:administer" ]
```

`deny` beats `grant`; evaluation order is that of the VRE policy files. An image without an entry receives no remote naming capability.

# 5. Layering

The effective configuration is: installation `conf/` (ceiling), then user, project, environment-selected file and command-line `--config` layers under the VRE merge rules, then the values the program sets on the `naming_config` it received. Each later step may narrow a ceiling key; an attempt to widen is `ERR_VNDI_CONFIGURATION_INVALID` at `validate`. `vetra naming policy show` prints every effective key with its source layer.

# 6. Credentials

Secrets are never configuration text, never part of a url and never an environment key.

```vetra
$enum: authentication { anonymous, simple, external_certificate, scram_sha_256 }

$struct: credential { }                       # opaque, zeroized on drop ($secure_zero)
$impl: credential {
    $static $fn:"from_store"(&naming_grant grant, &str credential_id) -> Result[credential, naming_fault];
    $static $fn:"password"(&str principal, secret_bytes password) -> Result[credential, naming_fault];  # empty password refused
    $static $fn:"client_certificate"(certificate_handle handle) -> credential;
}
```

A credential is not printable, not comparable and not serializable. A simple bind with a name and an empty password is refused (library rule NS-7).

# 7. JNDI Environment Properties

| JNDI property (constant) | VNDI |
| :--- | :--- |
| `java.naming.factory.initial` | none: providers are chosen by mount or url scheme from the closed table |
| `java.naming.factory.object` | none: [`6-typed-bindings-service-references-and-codecs.md`](6-typed-bindings-service-references-and-codecs.md) |
| `java.naming.factory.state` | none: same |
| `java.naming.factory.url.pkgs` | none: the scheme table is closed |
| `java.naming.factory.control` | none: controls are a closed typed set (file 12) |
| `java.naming.provider.url` | `mount_entry.url` |
| `java.naming.dns.url` | a `dns` mount |
| `java.naming.authoritative` | `read_consistency::authoritative` |
| `java.naming.batchsize` | `naming.limits.batch`, `page_request.size` |
| `java.naming.referral` (`follow`, `ignore`, `throw`) | `follow_same_authority`; the manage-referral control; `report` |
| `java.naming.security.protocol` | url scheme `ldaps`, or StartTLS on `ldap`; `naming.tls` |
| `java.naming.security.authentication` | `authentication` |
| `java.naming.security.principal` | principal inside a `credential` |
| `java.naming.security.credentials` | `credential` |
| `java.naming.language` | `naming.languages` |
| `java.naming.ldap.factory.socket` | none: transports are provider code; trust anchors come from policy |
| `java.naming.ldap.attributes.binary` | none: attribute values are always bytes |
| `java.naming.ldap.deleteRDN` | `rename_options.keep_old_level` (file 12) |
| `java.naming.ldap.derefAliases` | `search_controls.alias_mode` (file 5) |
| `com.sun.jndi.ldap.connect.timeout`, `read.timeout` | `mount_entry.connect_deadline`, operation deadline |
| `com.sun.jndi.ldap.tls.cbtype` | channel binding of `scram_sha_256` (file 12) |
| `com.sun.jndi.dns.timeout.initial`, `timeout.retries` | `dns` mount options (file 11) |
| `com.sun.jndi.ldap.object.trustSerialData`, `jdk.jndi.*.factoriesFilter`, former `trustURLCodebase` | none: the mechanisms they restrict do not exist |

# 8. Cross-Links

[`9-federation-mounts-and-url-resolution.md`](9-federation-mounts-and-url-resolution.md) · [`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md) · [`15-command-line-interface.md`](15-command-line-interface.md) · [`../vre/5-runtime-configuration-system.md`](../vre/5-runtime-configuration-system.md) · [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md)
