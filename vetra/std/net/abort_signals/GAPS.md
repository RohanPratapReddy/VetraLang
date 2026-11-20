# abort_signals: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `AbortController`, `AbortSignal`, `CancellationToken`, `stop_source`, `context.WithCancel` | classes | built | table of `AbortSlot` |
| `abort`, `aborted`, `reason`, `throwIfAborted`, `is_cancelled`, `Cause` | functions | built | |
| `AbortSignal.timeout`, `WithTimeout`, `WithDeadline` | functions | built | clock driven by `abort_tick` |
| `AbortSignal.any` | function | subset | child of the first plus an immediate check of the second |
| abort event listeners, `stop_callback`, `AfterFunc` | functions | subset | one callback per signal |
| `ctx.Done()` channel, `Value`, awaitable cancellation, cancel scopes | functions | stub | async and channel rungs |
