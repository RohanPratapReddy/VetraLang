# higher_order_functions module: interfaces and conventions

Facade `vpi.vtra`; import `$import: $sc::higher_order_functions;`. Level 1 error parts, level 8 function parts. The documents need generics, traits, closures or async (compiler gates not built), so this module holds the error bands and the pure models listed below.
Statuses: int64, 0 success, positive registered code, -38 (ENOSYS) for the stubs.

Parts of the function side (former `functional_dataclasses`): `function_errors` (FunctoolsError 14020 .. 14038, `FUNC_E_*`); `function_combinators` (level 8): `ft_reduce`, `ft_partial_call`, `ft_compose_call`, `LruCache` with `ft_lru_init/call`, `ft_next_combination`.

Parts of the decorator side (former `decorators`): `decorator_errors` (DecoratorError 14060 .. 14065, `DEC_E_*`); `decorator_policy` (Retry delay with the 30 s cap, token bucket with Reject and Wait, parameter checks); `decorator_wrappers` (level 8): `dec_retry`, `MemoTable` with `dec_memo_init/call`, `OnceCell` with `dec_once_call`, `Breaker` with `dec_breaker_init/call`, `dec_timed_call`, `dec_rate_limited_call`.
