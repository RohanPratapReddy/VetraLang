# ABORT SIGNALS LIBRARY ($std::net::abort_signals)

- **NOTE**: One function module for cooperative cancellation. Source libraries merged: web `AbortController`/`AbortSignal` (`abort`, `signal.aborted`, `signal.reason`, `throwIfAborted`, `AbortSignal.timeout`, `AbortSignal.any`, the `abort` event), Go `context` (`WithCancel`, `WithTimeout`, `WithDeadline`, `Done`, `Err`, `Cause`, `AfterFunc`), C++ `<stop_token>` (`stop_source`, `stop_token`, `stop_callback`, `request_stop`, `stop_requested`), Rust `tokio_util::sync::CancellationToken` (`child_token`, `cancel`, `is_cancelled`), Java `CancellationException` and interruption, Python `asyncio` cancellation and `anyio` cancel scopes. Pure `COMPUTE` over a caller table; the clock is an input to `abort_tick`.
- **NOTE**: Snake_case, no brand names in identifiers.

## 1. Purpose and internals
A signal is a node in a tree. Cancelling a node cancels every descendant; a node is aborted when it or any ancestor is. The first reason sticks. Deadlines are checked against a supplied clock (the sources arm a timer; here `abort_tick(now)` is called by the event loop). One callback per signal runs once at the moment of cancellation; registering on an already aborted signal runs it immediately (the web `abort` event and `stop_callback` rule).

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `new AbortController()`, `context.WithCancel(parent)`, `CancellationToken::new/child_token`, `std::stop_source` | `abort_new(&table, parent, &id)` (`ABORT_NONE` for a root) |
| `controller.abort(reason)`, `cancel()`, `request_stop()`, `token.cancel()` | `abort_cancel(&table, id, reason)` |
| `signal.aborted`, `ctx.Err() != nil`, `is_cancelled()`, `stop_requested()` | `abort_is_aborted(&table, id)` |
| `signal.reason`, `context.Cause(ctx)` | `abort_reason(&table, id)` |
| `signal.throwIfAborted()` | `abort_throw_if_aborted` -> `ERR_ABORT_ABORTED` |
| `AbortSignal.timeout(ms)`, `WithTimeout`, `WithDeadline`, `tokio::time::timeout` cancellation | `abort_set_deadline` + `abort_tick(now, reason)` |
| `signal.addEventListener("abort", f)`, `stop_callback`, `context.AfterFunc` | `abort_on_cancel(&table, id, callback, arg)` |
| `AbortSignal.any([a, b])` | `abort_any(&table, a, b, &id)` |
| `ctx.Done()` channel, `signal.onabort`, `Value(key)` of contexts, `cancelled()` futures (awaitable forms), `anyio.CancelScope`, `asyncio.CancelledError` | stubs: channels and futures belong to the async rung; context values to `std-concurrency-library.md` |
## 3. Error band
`ERR_ABORT_FULL` 1, `ERR_ABORT_BAD_ID` 2, `ERR_ABORT_ABORTED` 3.
## 4. Design in Vetra code format
```vetra
$struct:AbortSlot { uint64 parent; bool aborted; int64 reason; int64 deadline; bool has_deadline; bool has_callback; $fn(int64, int64) -> int64 callback; int64 callback_arg; }
$fn:"abort_cancel"(&AbortTable t, uint64 id, int64 reason) -> int64;
```
## 5. Edge cases and notes
Cancelling twice keeps the first reason and does not rerun callbacks. A callback must not call `abort_new`. Ids are table indexes and are not reused (the table is bounded; reset by `abort_init`). Cancellation is cooperative: nothing is interrupted, callers poll `abort_is_aborted` at safe points.
## 6. Test plan
`tests/stdlib/misc_modules/abort_signals_basic`: tree propagation, reason inheritance, first reason kept, deadline tick, late callback, any, bad ids. Later: wide and deep trees, 10000 signals, callbacks that cancel siblings.

---

## 7. EVENT STREAMS LIBRARY ($std::net::event_streams)

- **NOTE**: One function module for the `text/event-stream` (server-sent events) wire format. Source libraries merged: browser `EventSource` (`onmessage`, `event`, `data`, `lastEventId`, `retry`, `readyState`), Python `sseclient`, `httpx-sse`, `sse-starlette`, Go and Rust SSE crates, Java `SseEmitter`, Node `eventsource`, and the streaming response parsers of HTTP clients. Pure `COMPUTE`; transport is `std-net-library.md`.
- **NOTE**: Snake_case, no brand names in identifiers.

## 8. Purpose and internals
Reference algorithm (WHATWG HTML section 16.2): split the stream into lines (LF, CR or CRLF); a blank line dispatches the event; a line starting with `:` is a comment; otherwise the part before the first `:` is the field and the rest, minus one leading space, the value. `data` appends the value and a LF to the data buffer (the last LF is removed at dispatch); `event` sets the type (default `message`); `id` sets the last event id; `retry` sets the reconnection time when all digits; other fields are ignored. An event with an empty data buffer and no type is not dispatched. The writer is the inverse: one `data:` line per LF.

## 9. Mapping
| Source | Vetra |
| :--- | :--- |
| `EventSource` message parsing, `sseclient.SSEClient.events()`, `httpx_sse.iter_sse`, `eventsource` | `sse_next(text, &pos, out, &event)` over a complete buffer |
| event fields `event.type`, `event.data`, `event.id`, `event.retry` | `SseEvent` ranges `type_off/len`, `data_off/len`, `id_off/len`, `retry` (`SSE_NO_RETRY` when absent) |
| server writers `sse-starlette.EventSourceResponse`, `SseEmitter.send`, Go `fmt.Fprintf(w, "data: %s\n\n")` | `sse_write(type, data, id, out, &len)` |
| `readyState`, `withCredentials`, `close()`, automatic reconnect with `Last-Event-ID` | stubs: connection state machine over the http client; the parser exposes id and retry |
| incremental feed of partial chunks | `sse_next` answers `ERR_SSE_NONE` and leaves `pos` unchanged: the caller appends more bytes and calls again |
## 10. Error band
`ERR_SSE_FULL` 4, `ERR_SSE_NONE` 5 (local numbers continue after the abort signal ones in the merged web platform module).
## 11. Design in Vetra code format
```vetra
$fn:"sse_next"(&[uint8] text, &uint64 pos, &[uint8] out, &SseEvent ev) -> int64;
$class: "EventSource" { $fn:"open"(str url) -> Result[EventSource, NetError]; $method: "next"() -> Result[SseEvent, NetError]; }   # later, over the http client
```
## 12. Edge cases and notes
A line `data` with no colon appends an empty line to data. A bad `retry` value is ignored. A UTF-8 BOM at the stream start is the caller's to strip. Event size is bounded by the caller's `out` buffer (untrusted servers cannot grow memory).
## 13. Test plan
`tests/stdlib/misc_modules/event_streams_basic`: the specification examples (multi-line data, comments, fields, CRLF and CR, blank lines, bad retry), incomplete input, full buffer, writer. Later: chunk boundary fuzzing (every split point of a stream gives the same events).

---

## 14. BROWSER STORAGE LIBRARY ($std::net::browser_storage)

- **NOTE**: One function module for the Web Storage key value model. Source libraries merged: `localStorage`, `sessionStorage` (`getItem`, `setItem`, `removeItem`, `clear`, `key`, `length`), the Cache API key value part, and the small embedded stores used the same way (Node `node-localstorage`, Python `shelve`-style dict stores for config). IndexedDB is a transactional object store and is mapped to the db/nosql documents, not here. Pure `COMPUTE`.
- **NOTE**: Snake_case, no brand names in identifiers.

## 15. Purpose and internals
Reference behaviour (HTML Standard, Web Storage): an ordered list of key and value strings; `setItem` replaces the value of an existing key (keeping its position) or appends; when the result would exceed the quota (browsers: about 5 MiB of UTF-16 code units per origin) it throws `QuotaExceededError` and leaves the storage unchanged; `key(n)` indexes the insertion order; `removeItem` of an absent key does nothing. This port counts the quota in bytes of keys plus values.

## 16. Mapping
| Source | Vetra |
| :--- | :--- |
| `localStorage.length` | `wstore_length(&s)` |
| `key(n)` | `wstore_key(&s, n, out)` |
| `getItem(k)` (null when absent) | `wstore_get(&s, key, out, &len)` -> `ERR_WSTORE_NONE` |
| `setItem(k, v)`, `QuotaExceededError` | `wstore_set(&s, key, value)` -> `ERR_WSTORE_QUOTA` |
| `removeItem(k)` | `wstore_remove(&s, key)` |
| `clear()` | `wstore_clear(&s)` |
| (usage) `navigator.storage.estimate()` | `wstore_used(&s)` |
| `storage` events across tabs, `sessionStorage` per-tab lifetime, `IndexedDB`, Cache API request/response pairs, persistence (`navigator.storage.persist`) | stubs: events need the event loop; persistence is the file backed store of `std-fs-library.md` |
## 17. Error band
`ERR_WSTORE_QUOTA` 6, `ERR_WSTORE_FULL` 7, `ERR_WSTORE_NONE` 8 (local numbers continue after the event stream ones in the merged web platform module).
## 18. Design in Vetra code format
```vetra
$fn:"wstore_set"(&WebStorage s, &[uint8] key, &[uint8] value) -> int64;
```
## 19. Edge cases and notes
Replacing a value appends the new bytes (the old ones become garbage until `wstore_clear`): `ERR_WSTORE_FULL` reports the physical buffer, `ERR_WSTORE_QUOTA` the logical quota. Keys and values are binary safe here (the web requires strings). Security: storage is readable by any script of the origin; never keep secrets in it.
## 20. Test plan
`tests/stdlib/misc_modules/browser_storage_basic`: set, get, missing, order, replace, quota at the boundary, replacement growth, remove, clear. Later: compaction under repeated replacement, 1000 keys.

## Container adapters

The unified value container (`docs/conventions/unified-value-container-format.md`) is the common format for sending and storing the messages of this module. Part `container` adds adapters; the public API above is unchanged. Each record is one sequential struct: schema name (text), version (uint 1), then the fields. Decoding verifies the whole value with the limits of the receiver first; wrong schema, wrong field kind, truncation and trailing children are refused. Sealing and encryption use the envelope of the container (`seal_value`, `open_value`, `encrypt_value`, `decrypt_value` in `std/crypto/secure_transport`).

| Functions | Schema | Fields in order |
| :--- | :--- | :--- |
| `web_platform_container_sse_event_encode` / `_decode` | `web_platform_sse_event` version 1 | event_type (text), data (text), event_id (text), has_id (uint), retry (int) |
| `web_platform_container_storage_item_encode` / `_decode` | `web_platform_storage_item` version 1 | key (text), value (text) |
