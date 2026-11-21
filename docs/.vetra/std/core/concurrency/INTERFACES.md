# concurrency module: interfaces and conventions

Facade `../concurrency.vtra`; import `$import: $sc::concurrency;`. Level 9 (futures part); `threads` and `exec` are level 3. Parts: `errors`, `coord` (plain counting models), `threads` (clone threads), `exec` (thread pool), `futures`, `container`. Classes, traits and closures with captures are not built, so threads and the pool take a function pointer `$fn(uint64) -> int64` and one 64 bit argument (a pointer to a record fits).
Statuses: int64, 0 success, positive registered code (no stub answers remain). A `ConcThread` and a `ConcPool` are caller owned records; shared words must be 8 byte aligned (buffers are 16 byte aligned, statics are not: put shared cells in `$buf`).

`futures` (level 9): see GAPS.md. A future is any struct with `poll(&F) -> int64` (0 pending, 1 ready) and `take`.

## Container adapters

Part `container` (`concurrency_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: task_message, future_result. First two children: schema name (text) and version (uint 1).
