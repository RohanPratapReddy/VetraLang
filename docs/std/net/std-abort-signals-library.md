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
