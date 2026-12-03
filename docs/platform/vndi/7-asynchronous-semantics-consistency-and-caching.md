# VNDI: ASYNCHRONOUS SEMANTICS, CONSISTENCY AND CACHING

- **NOTE**: Status **DESIGN**. Handle semantics are those of [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 6.3; the handle-lifecycle names `JoinError`, `cancel` and deadlines used by the conventions are themselves pending there (R2-A3-19).
- **NOTE (normative security)**: an implementation of this file MUST satisfy PI10 (no hit without a fresh expiry and revocation check, no entry past a record's expiry), PI11, SG1 of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md); no option disables them.

## Table of Contents

1. [Execution Classes](#1-execution-classes)
2. [Operation Options](#2-operation-options)
3. [Deadlines and Cancellation](#3-deadlines-and-cancellation)
4. [Retries and Unknown Outcomes](#4-retries-and-unknown-outcomes)
5. [Ordering and Consistency](#5-ordering-and-consistency)
6. [Cache](#6-cache)
7. [Back Pressure and Resource Bounds](#7-back-pressure-and-resource-bounds)
8. [Examples](#8-examples)
9. [Cross-Links](#9-cross-links)

---

# 1. Execution Classes

| Work | Class |
| :--- | :--- |
| name, url, filter parsing; record encode and decode; filter evaluation | `COMPUTE`, bounded by limits |
| every context, directory, watch and session operation | `ASYNC`: returns `$handle[Result[...]]`; the awaiting routine parks, no thread blocks |
| publication of a new slot in a `memory` provider, cache entry publication, once-only connection establishment | `SYNC-GATE`: one atomic commit |

No operation has a blocking variant. A `$main` that wants synchronous style writes `$await`.

# 2. Operation Options

```vetra
$struct: operation_options {
    Option[duration]          deadline    <- None;      # None: configured default
    Option[cancel_token]      cancel      <- None;
    Option[read_consistency]  consistency <- None;
    $list[request_control]    controls;                 # file 12
    Option[idempotency_key]   key         <- None;      # 16 random bytes, mutations
    Option[trace_context]     trace       <- None;
}
```

Options are values passed per call. They are not stored on a context and are not inherited. This replaces `addToEnvironment`, `setRequestControls` and `getResponseControls` (response controls are fields of the results).

# 3. Deadlines and Cancellation

| Rule | Statement |
| :--- | :--- |
| T1 | every operation has a finite deadline; it covers queueing, connect, TLS, authentication, retries, referral follows and link follows |
| T2 | expiry is `ERR_VNDI_TIME_LIMIT`; a search returns a partial page when it already holds entries |
| T3 | cancellation is cooperative at every await point; the result is `ERR_VNDI_CANCELLED`. A directory protocol request in flight is abandoned or cancelled (RFC 3909) when supported |
| T4 | dropping the handle without awaiting cancels reads; it does **not** cancel a mutation already sent, whose error is reported once as an unawaited-error diagnostic |
| T5 | cancelling or timing out one operation never closes a connection shared with others |

# 4. Retries and Unknown Outcomes

```vetra
$struct: retry_policy { uint32 attempts <- 3; duration first_backoff <- 100ms; duration max_backoff <- 2s; bool jitter <- true; }
```

| Operation | Automatic retry |
| :--- | :--- |
| reads | yes, on `ERR_VNDI_COMMUNICATION_FAILED` and `ERR_VNDI_SERVICE_UNAVAILABLE`, within the deadline, trying the next endpoint of the mount |
| mutation not yet written to the transport | yes |
| mutation written, no answer | **no**: `ERR_VNDI_OUTCOME_UNKNOWN`. Retried automatically only when the provider has feature `idempotency` and `opt.key` is set |
| authentication failure, denial, syntax, conflict | never |

A program resolves an unknown outcome by reading with `read_consistency::authoritative` and comparing versions or content.

# 5. Ordering and Consistency

| Level | Meaning |
| :--- | :--- |
| `cached` | a cache entry within its time to live may answer |
| `revalidate` | the provider is asked whether the version changed; where it cannot answer that cheaply, this equals `authoritative` |
| `authoritative` | the cache is bypassed and the provider must use its most authoritative source (primary replica, authoritative name server); a provider that cannot guarantee it returns `ERR_VNDI_OPERATION_UNSUPPORTED` |

| Guarantee | Scope |
| :--- | :--- |
| operations awaited in sequence by one routine take effect in that order | one mount, one session |
| read-your-writes: after an awaited successful mutation, reads of that session through the same mount see it at level `cached` or higher | provided by cache invalidation and, for replicated providers, by sticking to the written endpoint |
| unawaited concurrent operations have no order | all |
| single-binding mutations are atomic; `rename` is atomic in `memory`, `local`, `registry`, `file` (same volume) and server-defined for `ldap` (modify DN) | per provider descriptor |
| no atomicity across bindings or mounts | all |

Every `lookup_result` states how it was obtained:

```vetra
$enum: freshness { live, cache_fresh(duration), cache_revalidated, cache_stale(duration) }
```

`cache_stale` can appear only with `stale_on_error`.

# 6. Cache

JNDI defines no cache. VNDI has one, per session, in `$vmem.$tier2_dram`.

| Item | Rule |
| :--- | :--- |
| key | provider instance, authority, **principal identity digest**, canonical name or search, attribute selection, controls, languages. Entries are never shared between principals or grants |
| cached | lookups, attribute reads, `dns` answers, negative (not found) answers |
| not cached | search pages, list pages, secret attributes, credentials, anything under a control marked uncacheable, results of `authoritative` reads are stored but never served to an `authoritative` read |
| time to live | provider value (DNS record time to live, registry lease remaining) capped by `ttl_max`; `file` uses revalidation by file identity; `memory` and `local` are not cached |
| negative entries | `ttl_negative`, default 5 s, maximum 30 s; DNS also honours the zone minimum |
| bounds | entries and bytes; least recently used eviction |
| invalidation | own mutations (name and parent listing), watch events (including `lost`, which drops the watched subtree), authentication change (new session), mount removal |
| single flight | identical concurrent misses share one provider request; each waiter keeps its own deadline and cancellation |
| stale | off by default; when on, only on communication failures, never after a denial, authentication failure or not-found |
| integrity | records are verified against their schema at every read, cached or not |

```vetra
$struct: cache_policy { bool enable <- true; uint32 entries <- 4096; uint64 bytes <- 16777216; duration ttl_max <- 300s; duration ttl_negative <- 5s; bool stale_on_error <- false; }

$impl: naming_session {
    $fn:"invalidate"(&composite_name prefix) -> uint64;        # entries dropped
}
```

# 7. Back Pressure and Resource Bounds

| Resource | Bound | At the bound |
| :--- | :--- | :--- |
| operations in flight per mount | `max_in_flight` | further operations queue; the queue is at most four times the bound, then `ERR_VNDI_RESOURCE_EXHAUSTED` |
| connections per endpoint | 4 | multiplexed |
| response size | `max_response_bytes` | connection closed, `ERR_VNDI_SIZE_LIMIT` |
| watches | `naming.watch.max` | `ERR_VNDI_RESOURCE_EXHAUSTED` |
| referral and link depth | configured | `ERR_VNDI_REFERRAL_LOOP`, `ERR_VNDI_LINK_LOOP` |

# 8. Examples

```vetra
$async $fn:"two_lookups"(context ctx, composite_name a, composite_name b) -> Result[void, naming_fault] {
    $var: operation_options opt <- operation_options::default();
    opt.deadline <- Some(500ms);
    $var: $handle[Result[lookup_result, naming_fault]] ha <- ctx.lookup(a, opt);     # both started
    $var: $handle[Result[lookup_result, naming_fault]] hb <- ctx.lookup(b, opt);
    $var: lookup_result ra <- $await ha?;
    $var: lookup_result rb <- $await hb?;
    consume(ra, rb);
    $ret Ok();
}
```

# 9. Cross-Links

[`3-sessions-contexts-and-operations.md`](3-sessions-contexts-and-operations.md) · [`8-events-and-watches.md`](8-events-and-watches.md) · [`10-provider-interface.md`](10-provider-interface.md) · [`../../conventions/caching-and-model-state-cache-conventions.md`](../../conventions/caching-and-model-state-cache-conventions.md) · [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md)
