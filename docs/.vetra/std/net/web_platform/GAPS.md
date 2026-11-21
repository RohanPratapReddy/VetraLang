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

## Container adapters (part `container`)

| Topic | Status | Notes |
| :--- | :--- | :--- |
| adapters (sse_event, storage_item) | done | flat field lists over `value_container/record`; first children schema name and version |
| seal and encryption | done | through the value container envelope; tests flip every bit |
| adapters taking the offset based structs of this module directly | subset | the adapters take logical fields; callers pass slices of their buffers |
| streaming of bodies above the struct body limit (2^24 bits) | specified | refused with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED`; chunked bodies are for a later extension |
