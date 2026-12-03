# VNDI: SESSIONS, CONTEXTS AND NAMING OPERATIONS

- **NOTE**: Status **DESIGN**. The reference behaviour of the operations is the library `memory_context` (library section 9, built on branch `dev`, absent on `staging`); every provider passes the same conformance cases.
- **NOTE (normative security)**: an implementation of this file MUST satisfy NX1, UT1, UT4, PI2, PI12 (writes authorised and audited), SG4 of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md); no option disables them.

## Table of Contents

1. [Sessions](#1-sessions)
2. [Bound Values](#2-bound-values)
3. [The Context Contract](#3-the-context-contract)
4. [Operation Semantics](#4-operation-semantics)
5. [Versions and Expectations](#5-versions-and-expectations)
6. [Links](#6-links)
7. [Listing and Paging](#7-listing-and-paging)
8. [Lifecycle and Sharing](#8-lifecycle-and-sharing)
9. [Examples](#9-examples)
10. [Cross-Links](#10-cross-links)

---

# 1. Sessions

A `naming_session` is the analogue of `InitialContext`. It is created from two explicit values and nothing else: a `naming_config` ([`4-environment-and-configuration.md`](4-environment-and-configuration.md)) and a `naming_grant` ([`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md)).

```vetra
$async $fn:"open_session"(naming_config cfg, naming_grant grant) -> Result[naming_session, naming_fault];

$impl: naming_session {
    $fn:"root"() -> context;                                   # root of the mount table
    $fn:"directory_root"() -> Result[directory_context, naming_fault];
    $async $fn:"resolve_url"(&naming_url url, operation_options opt) -> Result[resolved_url, naming_fault];
    $fn:"restrict"(&grant_restriction narrow) -> naming_session;   # attenuation only
    $async $fn:"authenticate"(&composite_name mount, credential cred) -> Result[naming_session, naming_fault];
    $fn:"close"() -> void;                                     # idempotent
}
```

| Rule | Statement |
| :--- | :--- |
| S1 | there is no default session, no global initial context and no static `doLookup` helper without a grant |
| S2 | `open_session` validates configuration, policy and mount table completely; it contacts no endpoint (connections open on first use). Configuration faults therefore appear at open, availability faults at the operation |
| S3 | a session without a mount is valid and empty; its `root` lists nothing. There is no `NoInitialContextException` state |
| S4 | closing a session closes its connections, cancels its watches and fails later operations of every context derived from it with `ERR_VNDI_SESSION_CLOSED` |
| S5 | `authenticate` returns a **new** session whose mount uses the credential; the old session is unchanged |

# 2. Bound Values

JNDI binds `Object`. VNDI binds one of a closed set:

```vetra
$enum: bound_value {
    record(record_value),          # schema number and value-container bytes (file 6)
    context(context),              # a subcontext
    link(composite_name)           # a link inside the same mount
}

$struct: record_value {
    uint32      schema_number;     # non zero, row of the frozen schema table
    uint32      schema_version;
    $list[uint8] bytes;            # unified value container, verified at every read
}

$struct: binding_version { uint64 generation; uint64 incarnation; }

$struct: lookup_result {
    bound_value     value;
    binding_version version;
    freshness       freshness;     # file 7
    provenance      provenance;    # file 21 Section 6
}
```

No variant holds an object, a closure, a function address, a memory address or a provider.

# 3. The Context Contract

`context` is a handle value. Its operations (declared as a `$trait` that `context` implements; `$async` methods in traits are **NEEDS (VC-01)** verification):

```vetra
$trait: naming_operations {
    $async $fn:"lookup"(composite_name name, operation_options opt) -> Result[lookup_result, naming_fault];
    $async $fn:"lookup_link"(composite_name name, operation_options opt) -> Result[lookup_result, naming_fault];
    $async $fn:"bind"(composite_name name, record_value value, operation_options opt) -> Result[binding_version, naming_fault];
    $async $fn:"rebind"(composite_name name, record_value value, expectation expect, operation_options opt) -> Result[binding_version, naming_fault];
    $async $fn:"unbind"(composite_name name, expectation expect, operation_options opt) -> Result[bool, naming_fault];
    $async $fn:"rename"(composite_name old_name, composite_name new_name, operation_options opt) -> Result[binding_version, naming_fault];
    $async $fn:"list"(composite_name name, page_request page, operation_options opt) -> Result[name_page, naming_fault];
    $async $fn:"list_bindings"(composite_name name, page_request page, operation_options opt) -> Result[binding_page, naming_fault];
    $async $fn:"create_subcontext"(composite_name name, operation_options opt) -> Result[context, naming_fault];
    $async $fn:"destroy_subcontext"(composite_name name, operation_options opt) -> Result[bool, naming_fault];
    $async $fn:"bind_link"(composite_name name, composite_name target, operation_options opt) -> Result[binding_version, naming_fault];
    $fn:"name_parser"(composite_name name) -> Result[name_parser, naming_fault];
    $fn:"compose"(composite_name name, composite_name prefix) -> Result[composite_name, naming_fault];
    $fn:"name_in_namespace"() -> Result[compound_name, naming_fault];
    $fn:"features"() -> provider_features;
}

# convenience over lookup, generic over the record trait (file 6)
$impl: context {
    $async $fn:"lookup_as"[t: naming_record](composite_name name, operation_options opt <- operation_options::default()) -> Result[t, naming_fault];
}
```

Every operation also has the short form without `opt`, which means `operation_options::default()`.

# 4. Operation Semantics

Names are relative to the context. A failed operation changes nothing that a later operation can observe.

| Operation | Success | Failures (principal) |
| :--- | :--- | :--- |
| `lookup` | value of the name; the empty name returns this context; links are followed | `NAME_NOT_FOUND`, `NOT_CONTEXT` (an intermediate), `LINK_LOOP`, `CAPABILITY_DENIED` |
| `lookup_link` | like `lookup`, but a terminal link is returned as `link` | same |
| `bind` | new binding | `ALREADY_BOUND`, `NAME_NOT_FOUND` (missing parent), `NOT_CONTEXT`, `SCHEMA_MISMATCH` |
| `rebind` | binding replaced or, with `expect: any`, created; attributes kept (file 5) | `VERSION_CONFLICT`, `NOT_CONTEXT`, `SCHEMA_MISMATCH` |
| `unbind` | `true` removed, `false` there was nothing (not an error) | `NAME_NOT_FOUND` when an **intermediate** is missing, `VERSION_CONFLICT`, `CONTEXT_NOT_EMPTY` |
| `rename` | binding and attributes move; both names relative to this context | `NAME_NOT_FOUND`, `ALREADY_BOUND` (target), `BOUNDARY_REFUSED` (different mounts or a move under itself) |
| `list` | child names with kind and schema number | `NOT_CONTEXT`, `NAME_NOT_FOUND` |
| `list_bindings` | child names with values and versions | same |
| `create_subcontext` | new empty context; intermediates must exist | `ALREADY_BOUND`, `NAME_NOT_FOUND` |
| `destroy_subcontext` | `true` destroyed, `false` was absent | `CONTEXT_NOT_EMPTY`, `NOT_CONTEXT` |
| `bind_link` | link created | `LINK_INVALID`, `ALREADY_BOUND` |

(Names in the table are `ERR_VNDI_*` of [`14-errors-and-status-codes.md`](14-errors-and-status-codes.md).) A context that holds children is destroyed only by `destroy_subcontext`; `unbind` of a non-empty context is `CONTEXT_NOT_EMPTY`. There is no recursive destroy in the API; the CLI composes one from `list` and `destroy_subcontext` (file 15).

# 5. Versions and Expectations

JNDI has no compare-and-set. VNDI adds it:

```vetra
$enum: expectation {
    any,                          # unconditional (rebind creates or replaces)
    absent,                       # must not be bound
    present,                      # must be bound
    version(binding_version)      # must be exactly this version
}
```

`incarnation` changes when a name is unbound and bound again, so an old version never matches a new binding. A provider without versions reports feature `versions` absent; then `expectation::version` is `ERR_VNDI_OPERATION_UNSUPPORTED` and returned versions are zero. A provider never emulates compare-and-set by read then write.

# 6. Links

A link binds a name to a **composite name inside the same mount** (library section 9). It is data created only by `bind_link`. At most `link_depth` follows per operation (default 8, maximum 32): `ERR_VNDI_LINK_LOOP`. A url, `..`, or a target that leaves the mount is `ERR_VNDI_LINK_INVALID`. The grant is checked against the **target** name as well as the written name, so a link never widens authority. A dangling link is legal to store; `lookup` of it is `NAME_NOT_FOUND` with `resolved_prefix` naming the link.

# 7. Listing and Paging

`NamingEnumeration` is replaced by pages with an opaque cursor.

```vetra
$struct: page_request { uint32 size; Option[cursor] after; }      # size 0 means the configured batch size, maximum 4096
$struct: name_entry { composite_name name; value_kind kind; uint32 schema_number; }
$struct: name_page { $list[name_entry] entries; Option[cursor] next; completeness completeness; }
$enum: completeness : uint8 { complete = 0, more = 1, partial = 2 }   # partial: limit, referral or boundary stopped it
```

| Rule | Statement |
| :--- | :--- |
| P1 | a cursor is valid only for the session, context, name and request that produced it; otherwise `ERR_VNDI_CURSOR_EXPIRED`. A provider may expire it by time |
| P2 | entries present during the whole enumeration appear exactly once in `memory`, `local`, `registry`; entries added or removed meanwhile may or may not appear. Remote providers state their guarantee in the descriptor |
| P3 | nothing stays open on the client between pages; abandoning a cursor needs no close (an LDAP paged cursor is released by deadline or session close) |
| P4 | `partial` is never silent: the page carries the cause (`naming_fault`) |

A streaming helper returns a bounded channel fed page by page:

```vetra
$fn:"entries"(context ctx, composite_name name, operation_options opt) -> $chan[Result[name_entry, naming_fault]];
```

The channel closes after the last entry or after one `Err`. Closing it from the consumer side cancels the enumeration.

# 8. Lifecycle and Sharing

`context` and `naming_session` are immutable handles: any number of routines may use one concurrently. This replaces JNDI's rule that a `Context` instance is not synchronized. Dropping a context releases nothing but the handle; connections belong to the session.

# 9. Examples

```vetra
$import: $std::naming::{ context, composite_name, expectation, naming_fault, record_value };
$import: $std::naming::status::{ vndi_error };

# publish once, then update only if nobody else did
$async $fn:"publish"(context apps, record_value first, record_value second) -> Result[void, naming_fault] {
    $var: composite_name name <- composite_name::parse("inventory/settings")?;
    $var: binding_version v <- $await apps.bind(name, first)?;
    $match ($await apps.rebind(name, second, expectation::version(v))) {
        case Ok(_):  { $ret Ok(); }
        case Err(f): {
            if (f.code == vndi_error::ERR_VNDI_VERSION_CONFLICT) { $ret Ok(); }   # somebody newer won
            $ret Err(f);
        }
    }
}

$async $fn:"count_children"(context ctx, composite_name name) -> Result[uint64, naming_fault] {
    $var: uint64 total <- 0;
    $var: page_request page <- page_request { size: 256, after: None };
    while (true) {
        $var: name_page got <- $await ctx.list(name, page)?;
        total += got.entries.len();
        $match (got.next) {
            case Some(c): { page.after <- Some(c); }
            case None:    { $ret Ok(total); }
        }
    }
}
```

# 10. Cross-Links

[`2-names-parsing-and-urls.md`](2-names-parsing-and-urls.md) · [`5-directory-attributes-schema-and-search.md`](5-directory-attributes-schema-and-search.md) · [`7-asynchronous-semantics-consistency-and-caching.md`](7-asynchronous-semantics-consistency-and-caching.md) · [`14-errors-and-status-codes.md`](14-errors-and-status-codes.md)
