# VNDI: EVENTS AND WATCHES

- **NOTE**: Status **DESIGN**. The in-memory event rows are the library part `naming_events` (library section 12, built on branch `dev`, absent on `staging`): synchronous function-value listeners. VNDI delivers asynchronously into bounded channels.
- **NOTE (normative security)**: an implementation of this file MUST satisfy NX1, PI10, PI14 (every event value passes the checks of a read before delivery) of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md); no option disables them.

## Table of Contents

1. [Model](#1-model)
2. [Types](#2-types)
3. [Delivery Rules](#3-delivery-rules)
4. [Loss, Failure and Resynchronization](#4-loss-failure-and-resynchronization)
5. [Provider Mapping](#5-provider-mapping)
6. [Example](#6-example)
7. [Cross-Links](#7-cross-links)

---

# 1. Model

A **watch** subscribes to changes at a name. Events arrive on a `$chan`; the program chooses the routine that handles them. There is no listener object, no callback thread chosen by the provider and no listener found by class name. A watch needs capability action `watch`.

```vetra
$impl: context {
    $async $fn:"watch"(composite_name target, watch_request request, operation_options opt) -> Result[watch, naming_fault];
}
```

# 2. Types

```vetra
$enum: watch_scope : uint8 { object = 0, one_level = 1, subtree = 2 }
$enum: event_kind : uint8 { added = 0, removed = 1, renamed = 2, changed = 3, lost = 4, closed = 5 }
$enum: watch_start : uint8 { new_changes = 0, snapshot_then_changes = 1 }

$struct: watch_request {
    watch_scope        scope   <- watch_scope::object;
    $list[event_kind]  kinds;                        # empty: added, removed, renamed, changed
    Option[filter]     matching;                     # directory watches
    watch_start        start   <- watch_start::new_changes;
    uint32             queue   <- 0;                 # 0: configured
    bool               with_values <- false;
    Option[resume_token] resume;
}

$struct: binding_snapshot { composite_name name; value_kind kind; Option[record_value] value; Option[attribute_set] attributes; binding_version version; provenance provenance; }

$struct: naming_event {
    event_kind               kind;
    uint64                   sequence;               # per watch, starting at 1, no gaps unless lost
    Option[binding_snapshot] before;                 # removed, renamed, changed
    Option[binding_snapshot] after;                  # added, renamed, changed
    Option[naming_fault]     cause;                  # lost, closed
    Option[resume_token]     resume;
}

$struct: watch { $chan[naming_event] events; }
$impl: watch { $fn:"cancel"() -> void; }             # idempotent; the channel closes
```

Names in snapshots are relative to the watching context. For `renamed`, `before` or `after` is `None` when that end lies outside the scope or the grant. `closed` is always the last event.

JNDI mapping: `OBJECT_ADDED`, `OBJECT_REMOVED`, `OBJECT_RENAMED`, `OBJECT_CHANGED` are the first four kinds; `NamespaceChangeListener` and `ObjectChangeListener` are choices of `kinds`; `NamingExceptionEvent` (after which JNDI deregisters the listener) is `closed` with a cause.

# 3. Delivery Rules

| Rule | Statement |
| :--- | :--- |
| W1 | a watch is established when its handle resolves; changes after that point are covered |
| W2 | events of one watch arrive in the provider's change order for each name; no order across watches or mounts |
| W3 | `memory` and `local`: exactly once per change, unless `lost`. Remote providers: at least once; duplicates are recognized by `after.version` |
| W4 | an event carries data copies; it holds no reference into the provider |
| W5 | the grant is applied to every event: a change under a name the grant does not allow is not delivered |
| W6 | a consumer may call any operation while handling events (delivery is asynchronous); the library refusal `NAMING_ERR_REENTRANT` applies only to its synchronous callbacks, which VNDI's memory provider uses solely to enqueue |
| W7 | `snapshot_then_changes` first emits `added` for every present match with no gap before the changes |
| W8 | registration on a name that does not exist is allowed when the provider has feature `watch_absent`; otherwise `ERR_VNDI_NAME_NOT_FOUND` |

# 4. Loss, Failure and Resynchronization

| Condition | Delivered | Consumer duty |
| :--- | :--- | :--- |
| queue full | the provider side drops, keeps one slot, then emits one `lost` | re-read the watched scope (or take a new watch with `snapshot_then_changes`) |
| connection broke and was re-established with a valid resume token | nothing; stream continues | none |
| re-established without continuity | `lost` | re-read |
| cannot be re-established within the retry policy, permission revoked, session closed, target removed under scope `object` where the provider cannot follow | `closed` with cause (`ERR_VNDI_WATCH_LOST`, `ERR_VNDI_CAPABILITY_DENIED`, `ERR_VNDI_SESSION_CLOSED`) | new watch if wanted |

A provider never blocks writers to wait for a slow watcher, and never grows a queue without bound.

# 5. Provider Mapping

| Provider | Source | Notes |
| :--- | :--- | :--- |
| `memory`, `local` | library `naming_events` listener that enqueues | all scopes |
| `registry` | broker notifications, lease expiry as `removed` | resume token = registry sequence number |
| `file` | host change notification where granted, otherwise polling at a configured interval | polling can merge several changes into one `changed` |
| `ldap` | content synchronization (RFC 4533) or the persistent search control where the server offers it; unsolicited notice of disconnection becomes connection failure | feature `watch` absent otherwise; there is no silent polling |
| `dns` | none (`ERR_VNDI_OPERATION_UNSUPPORTED`) | |
| brokered | broker event messages | broker declares its guarantees |

# 6. Example

```vetra
$async $fn:"follow_settings"(context apps) -> Result[void, naming_fault] {
    $var: watch_request req <- watch_request::default();
    req.scope <- watch_scope::one_level;
    req.start <- watch_start::snapshot_then_changes;
    req.with_values <- true;
    $var: watch w <- $await apps.watch(composite_name::parse("inventory")?, req)?;
    $defer { w.cancel(); }
    while (true) {
        $var: naming_event e <- <- w.events;
        $match (e.kind) {
            case event_kind::added, event_kind::changed, event_kind::renamed: { apply(&e); }
            case event_kind::removed: { retire(&e); }
            case event_kind::lost:    { $ret follow_settings_again(apps); }
            case event_kind::closed:  { $ret Err(e.cause.unwrap()); }
        }
    }
}
```

# 7. Cross-Links

[`7-asynchronous-semantics-consistency-and-caching.md`](7-asynchronous-semantics-consistency-and-caching.md) · [`10-provider-interface.md`](10-provider-interface.md) · [`12-directory-protocol-extensions.md`](12-directory-protocol-extensions.md)
