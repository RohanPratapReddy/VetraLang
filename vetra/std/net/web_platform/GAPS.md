# web_platform: gaps

## abort signals (parts `abort_signals`)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `AbortController`, `AbortSignal`, `CancellationToken`, `stop_source`, `context.WithCancel` | classes | built | table of `AbortSlot` |
| `abort`, `aborted`, `reason`, `throwIfAborted`, `is_cancelled`, `Cause` | functions | built | |
| `AbortSignal.timeout`, `WithTimeout`, `WithDeadline` | functions | built | clock driven by `abort_tick` |
| `AbortSignal.any` | function | subset | child of the first plus an immediate check of the second |
| abort event listeners, `stop_callback`, `AfterFunc` | functions | subset | one callback per signal |
| `ctx.Done()` channel, `Value`, awaitable cancellation, cancel scopes | functions | stub | async and channel rungs |

## event streams (parts `event_streams`)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| event stream parser (`EventSource`, sse client libraries) | function | built | `sse_next` |
| event stream writer (`EventSourceResponse`, `SseEmitter`) | function | built | `sse_write` |
| `EventSource` class (`readyState`, `close`, reconnect, `withCredentials`) | class | stub | over the http client |
| `Last-Event-ID` header handling, heartbeat comments | functions | stub | |

## browser storage (parts `browser_storage`)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `length`, `key`, `getItem`, `setItem`, `removeItem`, `clear` | functions | built | `wstore_*` |
| `Storage` class | class | built | `WebStorage` record |
| `QuotaExceededError` | class | built | `ERR_WSTORE_QUOTA` |
| `storage` event, `navigator.storage.estimate/persist` | functions | subset | `wstore_used`; events and persistence stubs |
| `IndexedDB` (`IDBDatabase`, `IDBTransaction`, `IDBObjectStore`), Cache API | classes | out-of-scope | mapped to the db nosql documents |
