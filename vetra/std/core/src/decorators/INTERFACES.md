# decorators module: interfaces and conventions

Facade `../decorators.vtra`; import `$import: $sc::decorators;`. Level 1. The document needs generics, traits, closures or async (compiler gates not built), so this module holds the error band and the pure models listed below. Parts: `errors` (DecoratorError 14060 .. 14065, `DEC_E_*`), `policy` (Retry delay with the 30 s cap, token bucket with Reject and Wait, parameter checks).
Statuses: int64, 0 success, positive registered code, -38 (ENOSYS) for the stubs.

`wrappers` (level 8): `dec_retry`, `MemoTable` with `dec_memo_init/call`, `OnceCell` with `dec_once_call`, `Breaker` with `dec_breaker_init/call`, `dec_timed_call`, `dec_rate_limited_call`.
