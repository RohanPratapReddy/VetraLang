# VNDI: ERRORS AND STATUS CODES

- **NOTE**: Status **DESIGN**. The scheme, the `@error_band` syntax and the value form are those of [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8. The band below is **claimed in this document only**; neither the convention's band table nor any `err.vrg` source has been edited (**R17-VNDI-16**).

## Table of Contents

1. [Band](#1-band)
2. [Fault Record](#2-fault-record)
3. [The Enum](#3-the-enum)
4. [Meaning, Retry and Java Equivalent](#4-meaning-retry-and-java-equivalent)
5. [Mapping from Lower Layers](#5-mapping-from-lower-layers)
6. [Rules](#6-rules)
7. [Cross-Links](#7-cross-links)

---

# 1. Band

`vndi_error` claims `E1-1200..E1-1279` (namespace 1, 80 slots; 1200 to 1257 assigned, 1258 to 1279 free). At the time of writing namespace 1 shows claims at `E1-1000..E1-1079` and `E1-1100..E1-1139`; the 1200 block showed none. The binary registry format reads the namespace field as a module identifier, which does not agree with the numbered namespaces of the convention for namespaces of 1 and above; that conflict is recorded as **R17-VNDI-17**. The library codes (`ERR_DIR_*` 1 to 3, `NAMING_ERR_*` locals 4 to 30 of `std/net/directory_services`) are unchanged and stay separate.

# 2. Fault Record

```vetra
$struct: naming_fault {
    vndi_error             code;
    Option[composite_name] resolved_prefix;     # how far resolution got
    Option[composite_name] remaining_name;
    Option[uint32]         library_status;      # NAMING_ERR_* local when one caused it
    Option[uint32]         provider_status;     # protocol result code
    Option[untrusted_text] remote_text;         # at most 256 bytes, escaped, marked remote
    $list[untrusted_url]   referrals;           # for ERR_VNDI_REFERRAL
    Option[str]            mount;               # mount prefix text
    uint32                 attempts;
}
$impl: naming_fault { $static $fn:"of"(vndi_error code) -> naming_fault; $fn:"retryable"() -> bool; }
```

This record carries what `NamingException` carries (`getResolvedName`, `getRemainingName`, `getResolvedObj` as a prefix instead of an object, `getExplanation`, root cause).

# 3. The Enum

```vetra
@error_band("E1-1200..E1-1279")
$enum: vndi_error : uint64 {
    ERR_VNDI_NAME_INVALID               = E1-1200,
    ERR_VNDI_NAME_NOT_FOUND             = E1-1201,
    ERR_VNDI_ALREADY_BOUND              = E1-1202,
    ERR_VNDI_NOT_CONTEXT                = E1-1203,
    ERR_VNDI_CONTEXT_NOT_EMPTY          = E1-1204,
    ERR_VNDI_VERSION_CONFLICT           = E1-1205,
    ERR_VNDI_LINK_LOOP                  = E1-1206,
    ERR_VNDI_LINK_INVALID               = E1-1207,
    ERR_VNDI_SCHEMA_MISMATCH            = E1-1208,
    ERR_VNDI_ATTRIBUTE_INVALID          = E1-1209,
    ERR_VNDI_ATTRIBUTE_NOT_FOUND        = E1-1210,
    ERR_VNDI_SCHEMA_VIOLATION           = E1-1211,
    ERR_VNDI_FILTER_INVALID             = E1-1212,
    ERR_VNDI_SEARCH_CONTROLS_INVALID    = E1-1213,
    ERR_VNDI_CAPABILITY_DENIED          = E1-1214,
    ERR_VNDI_PERMISSION_DENIED          = E1-1215,
    ERR_VNDI_AUTHENTICATION_FAILED      = E1-1216,
    ERR_VNDI_AUTHENTICATION_UNSUPPORTED = E1-1217,
    ERR_VNDI_TRANSPORT_SECURITY_REQUIRED = E1-1218,
    ERR_VNDI_SCHEME_UNKNOWN             = E1-1219,
    ERR_VNDI_PROVIDER_UNKNOWN           = E1-1220,
    ERR_VNDI_CONFIGURATION_INVALID      = E1-1221,
    ERR_VNDI_OPERATION_UNSUPPORTED      = E1-1222,
    ERR_VNDI_COMMUNICATION_FAILED       = E1-1223,
    ERR_VNDI_SERVICE_UNAVAILABLE        = E1-1224,
    ERR_VNDI_PROTOCOL_VIOLATION         = E1-1225,
    ERR_VNDI_TIME_LIMIT                 = E1-1226,
    ERR_VNDI_SIZE_LIMIT                 = E1-1227,
    ERR_VNDI_RESOURCE_EXHAUSTED         = E1-1228,
    ERR_VNDI_CANCELLED                  = E1-1229,
    ERR_VNDI_REFERRAL                   = E1-1230,
    ERR_VNDI_REFERRAL_LOOP              = E1-1231,
    ERR_VNDI_PARTIAL_RESULT             = E1-1232,
    ERR_VNDI_BOUNDARY_REFUSED           = E1-1233,
    ERR_VNDI_MOUNT_INVALID              = E1-1234,
    ERR_VNDI_CONTROL_UNSUPPORTED        = E1-1235,
    ERR_VNDI_SESSION_CLOSED             = E1-1236,
    ERR_VNDI_REENTRANT                  = E1-1237,
    ERR_VNDI_WATCH_LOST                 = E1-1238,
    ERR_VNDI_CURSOR_EXPIRED             = E1-1239,
    ERR_VNDI_LEASE_EXPIRED              = E1-1240,
    ERR_VNDI_PROVIDER_FAULT             = E1-1241,
    ERR_VNDI_RESERVED_NAME              = E1-1242,
    ERR_VNDI_OUTCOME_UNKNOWN            = E1-1243,
    ERR_VNDI_INTERNAL                   = E1-1244,
    ERR_VNDI_NAME_UNSAFE                     = E1-1245,
    ERR_VNDI_PROVIDER_UNTRUSTED              = E1-1246,
    ERR_VNDI_ADDRESS_REFUSED                 = E1-1247,
    ERR_VNDI_SIGNATURE_INVALID               = E1-1248,
    ERR_VNDI_SIGNER_UNTRUSTED                = E1-1249,
    ERR_VNDI_RECORD_EXPIRED                  = E1-1250,
    ERR_VNDI_ROLLBACK_DETECTED               = E1-1251,
    ERR_VNDI_REVOKED                         = E1-1252,
    ERR_VNDI_RECORD_QUARANTINED              = E1-1253,
    ERR_VNDI_IMPORT_REFUSED                  = E1-1254,
    ERR_VNDI_ANSWER_REJECTED                 = E1-1255,
    ERR_VNDI_EXECUTION_FORBIDDEN             = E1-1256,
    ERR_VNDI_INTEGRITY_REQUIRED              = E1-1257,
}
```

# 4. Meaning, Retry and Java Equivalent

Retry: `read` = reads retried automatically; `no` = never; `caller` = the program may decide.

| Code | Meaning | Retry | Java |
| :--- | :--- | :-: | :--- |
| `NAME_INVALID` | name, url or distinguished name text refused | no | `InvalidNameException` |
| `NAME_NOT_FOUND` | a component does not resolve | no | `NameNotFoundException` |
| `ALREADY_BOUND` | target name is bound | no | `NameAlreadyBoundException` |
| `NOT_CONTEXT` | a context was required | no | `NotContextException` |
| `CONTEXT_NOT_EMPTY` | destroy or unbind of a context with children | no | `ContextNotEmptyException` |
| `VERSION_CONFLICT` | expectation not met | caller | none |
| `LINK_LOOP` | link depth exceeded | no | `LinkLoopException`, `LinkException` |
| `LINK_INVALID` | link target refused | no | `MalformedLinkException` |
| `SCHEMA_MISMATCH` | record schema differs from the requested type, or verification failed | no | replaces `ClassCastException` at the caller |
| `ATTRIBUTE_INVALID` | bad identifier, value, duplicate or modification | no | `InvalidAttributeIdentifierException`, `InvalidAttributeValueException`, `InvalidAttributesException`, `AttributeInUseException`, `AttributeModificationException` |
| `ATTRIBUTE_NOT_FOUND` | attribute or value absent where required | no | `NoSuchAttributeException` |
| `SCHEMA_VIOLATION` | directory schema or structure rule broken | no | `SchemaViolationException` |
| `FILTER_INVALID` | filter text or template refused | no | `InvalidSearchFilterException` |
| `SEARCH_CONTROLS_INVALID` | controls out of range | no | `InvalidSearchControlsException` |
| `CAPABILITY_DENIED` | refused locally by grant or policy; nothing was contacted | no | none (`SecurityException`) |
| `PERMISSION_DENIED` | refused by the service | no | `NoPermissionException`, `NamingSecurityException` |
| `AUTHENTICATION_FAILED` | credentials rejected | no | `AuthenticationException` |
| `AUTHENTICATION_UNSUPPORTED` | mechanism not available | no | `AuthenticationNotSupportedException` |
| `TRANSPORT_SECURITY_REQUIRED` | cleartext refused or TLS failed | no | `CommunicationException` |
| `SCHEME_UNKNOWN` | url scheme outside the table | no | `NoInitialContextException` |
| `PROVIDER_UNKNOWN` | no such provider or interface version | no | `NoInitialContextException` |
| `CONFIGURATION_INVALID` | unknown key, bad value, widening | no | `ConfigurationException` |
| `OPERATION_UNSUPPORTED` | provider lacks the feature | no | `OperationNotSupportedException` |
| `COMMUNICATION_FAILED` | transport failure before an answer | read | `CommunicationException` |
| `SERVICE_UNAVAILABLE` | service refuses or is busy | read | `ServiceUnavailableException` |
| `PROTOCOL_VIOLATION` | malformed or inconsistent answer | no | `CommunicationException` |
| `TIME_LIMIT` | deadline expired or server time limit | caller | `TimeLimitExceededException` |
| `SIZE_LIMIT` | count, byte or administrative limit | caller | `SizeLimitExceededException`, `LimitExceededException` |
| `RESOURCE_EXHAUSTED` | local bound reached | caller | `InsufficientResourcesException` |
| `CANCELLED` | cancelled by the caller | no | `InterruptedNamingException` |
| `REFERRAL` | a referral was returned and not followed | no | `ReferralException`, `LdapReferralException` |
| `REFERRAL_LOOP` | depth or repetition | no | `LinkLoopException` family |
| `PARTIAL_RESULT` | incomplete result used where a complete one is required | caller | `PartialResultException` |
| `BOUNDARY_REFUSED` | operation would cross mounts or move a context under itself | no | `CannotProceedException`, `InvalidNameException` |
| `MOUNT_INVALID` | mount table rejected | no | `ConfigurationException` |
| `CONTROL_UNSUPPORTED` | critical control not supported | no | `OperationNotSupportedException` |
| `SESSION_CLOSED` | session or context closed | no | `NamingException` |
| `REENTRANT` | change from inside a synchronous provider callback | no | none |
| `WATCH_LOST` | watch cannot continue | caller | `NamingExceptionEvent` |
| `CURSOR_EXPIRED` | page cursor no longer valid | caller | none |
| `LEASE_EXPIRED` | lease lapsed | caller | none |
| `PROVIDER_FAULT` | provider or broker broke its contract | no | `NamingException` |
| `RESERVED_NAME` | name reserved by zone or mount | no | `NoPermissionException` |
| `OUTCOME_UNKNOWN` | mutation sent, result unknown | caller, after reading | `CommunicationException` |
| `INTERNAL` | invariant broken inside VNDI | no | `NamingException` |
| `NAME_UNSAFE` | name or untrusted text fails the identifier rules | no | none |
| `PROVIDER_UNTRUSTED` | provider manifest unsigned, unlisted, or peer mismatch | no | none |
| `ADDRESS_REFUSED` | resolved address not permitted | no | none |
| `SIGNATURE_INVALID` | signature, digest, name or mount binding fails | no | none |
| `SIGNER_UNTRUSTED` | signer not allowed for this mount and prefix | no | none |
| `RECORD_EXPIRED` | signed record outside its validity | no | none |
| `ROLLBACK_DETECTED` | older sequence, or same sequence with other content | no | none |
| `REVOKED` | signer, key or record revoked, or revocation data stale | no | none |
| `RECORD_QUARANTINED` | digest is quarantined | no | none |
| `IMPORT_REFUSED` | import file refused | no | none |
| `ANSWER_REJECTED` | reply or record does not answer the question asked | no | none |
| `EXECUTION_FORBIDDEN` | a setting or directive tried to introduce code, a factory or a codebase | no | none |
| `INTEGRITY_REQUIRED` | unsigned record where a signature is mandatory | no | none |

# 5. Mapping from Lower Layers

| Library status | `vndi_error` |
| :--- | :--- |
| `NAMING_ERR_SYNTAX`, `INVALID_TEXT` | `NAME_INVALID` (name or url input) or `FILTER_INVALID` (filter input) |
| `FULL`, `LIMIT` | `RESOURCE_EXHAUSTED` (tables), `SIZE_LIMIT` (result limits) |
| `END` | not a fault: end of a page |
| `NOT_FOUND` | `NAME_NOT_FOUND` |
| `ALREADY_BOUND`, `NOT_CONTEXT`, `CONTEXT_NOT_EMPTY`, `SCHEMA_MISMATCH`, `SCHEME_UNKNOWN` | same name |
| `AUTHORITY_DENIED` | `CAPABILITY_DENIED` |
| `TLS_REQUIRED` | `TRANSPORT_SECURITY_REQUIRED` |
| `REFERRAL`, `REFERRAL_LOOP`, `LINK_LOOP`, `PROVIDER_UNKNOWN` | same name |
| `PROPERTY_UNKNOWN` | `CONFIGURATION_INVALID` |
| `WIRE_MALFORMED`, `DNS_MALFORMED`, `PROTOCOL` | `PROTOCOL_VIOLATION` |
| `WIRE_UNSUPPORTED`, `NOT_SUPPORTED` | `OPERATION_UNSUPPORTED` |
| `TRANSPORT` | `COMMUNICATION_FAILED` |
| `REENTRANT` | `REENTRANT` |
| `ATTRIBUTE` | `ATTRIBUTE_INVALID` |
| `SERVER_RESULT` | by the table below, from the client's last result code |

| Directory protocol result | `vndi_error` |
| :--- | :--- |
| 3 | `TIME_LIMIT` |
| 4, 11 | `SIZE_LIMIT` |
| 7 | `AUTHENTICATION_UNSUPPORTED` |
| 8, 13 | `TRANSPORT_SECURITY_REQUIRED` |
| 10 | `REFERRAL` |
| 12 | `CONTROL_UNSUPPORTED` |
| 16 | `ATTRIBUTE_NOT_FOUND` |
| 17, 18, 19, 20, 21 | `ATTRIBUTE_INVALID` |
| 32 | `NAME_NOT_FOUND` |
| 33, 36, 54 | `LINK_INVALID`, `LINK_INVALID`, `LINK_LOOP` |
| 34 | `NAME_INVALID` |
| 48, 49 | `AUTHENTICATION_FAILED` |
| 50 | `PERMISSION_DENIED` |
| 51, 52 | `SERVICE_UNAVAILABLE` |
| 53 | `OPERATION_UNSUPPORTED` |
| 64, 65, 67, 69 | `SCHEMA_VIOLATION` |
| 66 | `CONTEXT_NOT_EMPTY` |
| 68 | `ALREADY_BOUND` |
| 71 | `BOUNDARY_REFUSED` |
| 118 | `CANCELLED` |
| 1, 2, 80, any other | `PROVIDER_FAULT` (2: `PROTOCOL_VIOLATION`) |

# 6. Rules

| Id | Rule |
| :--- | :--- |
| E1 | every fallible operation returns `Result[t, naming_fault]`; there is no exception and no sentinel value |
| E2 | the denial codes are decided before resolution and do not disclose existence |
| E3 | the lower status is preserved; the code never depends on remote text |
| E4 | codes are append only; a retired code is not reused |
| E5 | warnings (dropped non-critical control, stale answer) are fields of results, not codes; no `W` code is claimed |

# 7. Cross-Links

[`3-sessions-contexts-and-operations.md`](3-sessions-contexts-and-operations.md) · [`15-command-line-interface.md`](15-command-line-interface.md) · [`../vre/10-error-registry-vrg-format.md`](../vre/10-error-registry-vrg-format.md) · [`19-open-questions-compiler-needs-and-status.md`](19-open-questions-compiler-needs-and-status.md)
