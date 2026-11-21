# concurrency module: interfaces and conventions

Facade `../concurrency.vtra`; import `$import: $sc::concurrency;`. Level 9 (futures part); the others need none. The document needs generics, traits, closures or async (compiler gates not built), so this module holds the error band and the pure models listed below. Parts: `errors` (ConcError 14400 .. 14419, `CONC_E_*`), `coord` (semaphore, latch and round barrier counting; thread and executor stubs answer ENOSYS).
Statuses: int64, 0 success, positive registered code, -38 (ENOSYS) for the stubs.

`futures` (level 9): see GAPS.md. A future is any struct with `poll(&F) -> int64` (0 pending, 1 ready) and `take`.

## Container adapters

Part `container` (`concurrency_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: task_message, future_result. First two children: schema name (text) and version (uint 1).
