# VNDI: DIRECTORY PROTOCOL EXTENSIONS (THE `javax.naming.ldap` ANALOGUE)

- **NOTE**: Status **DESIGN**. The library codec covers simple bind, unbind, search, add, delete, one-change modify and the extended request used for StartTLS; controls, SASL and extensible filters on the wire are not built (library sections 17 and 22). Protocol numbers below come from the cited RFCs and must be checked against them by the implementer.
- **NOTE (normative security)**: an implementation of this file MUST satisfy EP6, EP8, PI7, PI8 of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md); no option disables them.

## Table of Contents

1. [The Protocol Context](#1-the-protocol-context)
2. [Controls](#2-controls)
3. [Extended Operations](#3-extended-operations)
4. [Authentication and Transport Security](#4-authentication-and-transport-security)
5. [Notifications](#5-notifications)
6. [Endpoint Discovery](#6-endpoint-discovery)
7. [Example](#7-example)
8. [Cross-Links](#8-cross-links)

---

# 1. The Protocol Context

`directory_context.as_protocol_directory()` returns a `protocol_directory` for `ldap` and `ldaps` mounts (else `ERR_VNDI_OPERATION_UNSUPPORTED`).

```vetra
$trait: protocol_directory_operations {
    $async $fn:"extended"(extended_request request, operation_options opt) -> Result[extended_response, naming_fault];
    $async $fn:"rename_entry"(composite_name old_name, composite_name new_name, rename_options how, operation_options opt) -> Result[binding_version, naming_fault];
    $fn:"supported_controls"() -> $list[str];          # object identifiers from the root entry
    $fn:"supported_extensions"() -> $list[str];
}
$struct: rename_options { bool keep_old_level <- false; }
```

Distinguished names are `distinguished_name` and `relative_name` (file 2).

# 2. Controls

Controls are a **closed typed set**. There is no control factory and no control built from a class name.

```vetra
$struct: sort_key { str attribute_id; bool ascending <- true; Option[str] ordering_rule; }

$enum: control_kind {
    paged(uint32),                       # page size
    sort($list[sort_key]),
    manage_referral,
    content_sync(Option[resume_token]),
    persistent_search($list[event_kind], bool),
    password_policy
}
$struct: request_control { control_kind kind; bool critical; }

$enum: response_control {
    paged_result(Option[uint64], Option[cursor]),       # size estimate, next
    sort_result(uint32, Option[str]),                   # server result code, offending attribute
    sync_state(sync_action, resume_token),
    password_policy_state(Option[duration], Option[uint32], Option[uint32]),
    unknown(str, bool)                                  # identifier and criticality only; value discarded
}
```

| Control | Object identifier | Source | JNDI class | Use |
| :--- | :--- | :--- | :--- | :--- |
| simple paged results | `1.2.840.113556.1.4.319` | RFC 2696 | `PagedResultsControl`, `PagedResultsResponseControl` | normally implicit: `page_request` becomes this control; the cookie lives inside `cursor` |
| server side sort, request and response | `1.2.840.113556.1.4.473`, `.474` | RFC 2891 | `SortControl`, `SortKey`, `SortResponseControl` | critical sort that fails fails the search |
| manage referral objects | `2.16.840.1.113730.3.4.2` | RFC 3296 | `ManageReferralControl` | read and edit referral entries as entries |
| content synchronization | `1.3.6.1.4.1.4203.1.9.1.1` | RFC 4533 | none in the JDK | watches |
| persistent search | `2.16.840.1.113730.3.4.3` | vendor draft | none in the JDK | watches where RFC 4533 is absent |

| Rule | Statement |
| :--- | :--- |
| C1 | a critical control the server does not support is `ERR_VNDI_CONTROL_UNSUPPORTED`; a non-critical one is dropped and reported in the result |
| C2 | an unsolicited critical response control fails the operation; its value is never interpreted |
| C3 | arbitrary caller-supplied control bytes are not accepted in version 1 (**R17-VNDI-13**) |
| C4 | controls are per call (`operation_options.controls`); connection controls are part of the mount options and fixed for the session |

# 3. Extended Operations

```vetra
$enum: extended_request { who_am_i, password_modify(Option[distinguished_name], Option[secret_bytes], Option[secret_bytes]), cancel(uint32) }
$enum: extended_response { identity(str), password_changed(Option[secret_bytes]), cancelled }
```

| Operation | Object identifier | Source | Capability |
| :--- | :--- | :--- | :--- |
| StartTLS | `1.3.6.1.4.1.1466.20037` | RFC 4511 section 4.14, RFC 4513 | none; issued by the provider only, never by a program |
| who am I | `1.3.6.1.4.1.4203.1.11.3` | RFC 4532 | `lookup` |
| password modify | `1.3.6.1.4.1.4203.1.11.1` | RFC 3062 | `modify` and `read_secret` |
| cancel | `1.3.6.1.1.8` | RFC 3909 | issued by cancellation |

An unrecognised extended response is `ERR_VNDI_PROTOCOL_VIOLATION`. A response never constructs anything: `ExtendedRequest.createExtendedResponse` has no analogue.

# 4. Authentication and Transport Security

| Mechanism | `authentication` | Requirements |
| :--- | :--- | :--- |
| anonymous bind | `anonymous` | reads only if the server allows |
| simple bind | `simple` | TLS established; name and non-empty password |
| SASL EXTERNAL | `external_certificate` | TLS client certificate |
| SASL SCRAM-SHA-256 (RFC 7677) | `scram_sha_256` | TLS; channel binding `tls-server-end-point` when the server offers the `-PLUS` form |
| GSSAPI (Kerberos), DIGEST-MD5 | not offered | DIGEST-MD5 is obsolete; GSSAPI is **R17-VNDI-14** |

| Rule | Statement |
| :--- | :--- |
| X1 | certificates are verified against the policy trust anchors; the host name must match; there is no option to skip verification |
| X2 | nothing is sent before TLS is established on `ldap` with StartTLS; a failed StartTLS closes the connection (no downgrade) |
| X3 | TLS 1.2 minimum, 1.3 preferred |
| X4 | `stopTls` has no analogue: a session never returns to cleartext |
| X5 | a change of principal is a new session (`authenticate`) and a new connection; JNDI `reconnect` with new credentials maps to this |

# 5. Notifications

The notice of disconnection (`1.3.6.1.4.1.1466.20036`, RFC 4511 section 4.4.1) closes the connection: pending reads are retried by policy, pending mutations become `ERR_VNDI_OUTCOME_UNKNOWN`. Other unsolicited notifications are counted, reported to the observation sink with their identifier, and ignored. `UnsolicitedNotificationListener` therefore has no application callback in version 1.

# 6. Endpoint Discovery

`javax.naming.ldap.spi.LdapDnsProvider` lets a service-loaded provider turn an LDAP url into endpoints by DNS. VNDI offers discovery only as an explicit program step: read `SRV` attributes through a `dns` mount, filter them to endpoints that the policy already lists, and order them by priority and weight. Discovery never adds authority.

# 7. Example

```vetra
$async $fn:"sorted_members"(directory_context people) -> Result[uint64, naming_fault] {
    $var: search_controls c <- search_controls::default();
    c.scope <- search_scope::subtree;
    c.page <- page_request { size: 500, after: None };
    $var: operation_options opt <- operation_options::default();
    opt.controls.push(request_control { kind: control_kind::sort([sort_key { attribute_id: "sn" }]), critical: true });
    $var: filter query <- filter::parse("(objectClass=person)")?;
    $var: uint64 seen <- 0;
    while (true) {
        $var: search_page p <- $await people.search(composite_name::empty(), query, c, opt)?;
        seen += p.entries.len();
        $match (p.next) {
            case Some(n): { c.page.after <- Some(n); }
            case None:    { $ret Ok(seen); }
        }
    }
}
```

# 8. Cross-Links

[`5-directory-attributes-schema-and-search.md`](5-directory-attributes-schema-and-search.md) · [`11-standard-providers.md`](11-standard-providers.md) · [`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md) · [`../../std/crypto/std-crypto-secure-transport-library.md`](../../std/crypto/std-crypto-secure-transport-library.md)
