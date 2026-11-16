# concurrency module: interfaces and conventions

Facade `../concurrency.vtra`; import `$import: $sc::concurrency;`. Level 1. The document needs generics, traits, closures or async (compiler gates not built), so this module holds the error band and the pure models listed below. Parts: `errors` (ConcError 14400 .. 14419, `CONC_E_*`), `coord` (semaphore, latch and round barrier counting; thread and executor stubs answer ENOSYS).
Statuses: int64, 0 success, positive registered code, -38 (ENOSYS) for the stubs.
