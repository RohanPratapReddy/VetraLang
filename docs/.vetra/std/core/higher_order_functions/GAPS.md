# Higher order functions: status of every section of the two documents

## Functional and data model part (former functional and data classes document): sections 1 to 13

Rigorous tests still to write: every error code of the band produced by its real operation once the gates exist, edge cases of the models below.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 dataclasses | blocked | derive, attributes |
| 3 enum and flags | subset (`function_flags`) | FlagBoundary arithmetic built and tested against the reference enum: `FLAG_STRICT`, `FLAG_CONFORM`, `FLAG_EJECT`, `FLAG_KEEP`, `ft_flag_check`, `ft_flag_complement`, `ft_flag_contains`, `ft_flag_members` (show_flag_values), `ft_flag_auto_next`; enum classes themselves (`Enum`, `IntEnum`, `StrEnum`, `Flag` as types) need classes and derive |
| 4 functools | subset (`function_combinators`, level 8) | `ft_reduce[T]`, `ft_partial_call`, `ft_compose_call`, LRU cache `ft_lru_*`; `singledispatch`, `cached_property` blocked (classes) |
| 5 itertools | subset | `ft_next_combination` index generator; lazy iterators blocked |
| 6 contextlib, abc, copy, weakref, inspect | blocked | closures, classes, reflection |
| 11 FunctoolsError | done | numbers and names |

## Decorators part (former decorators document): sections 14 and up of the merged document (former section k is 14 + k)

Rigorous tests still to write: every error code of the band produced by its real operation once the gates exist, edge cases of the models below.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 15 to 19 `$dec` syntax, builders, hook phases | blocked | compile time expansion, closures, classes |
| 29 Retry, RateLimit, Memoize, Once, CircuitBreaker, Timed | done (`decorator_wrappers`) | higher order functions over closures: `dec_retry` (delay arithmetic, no jitter), `dec_memo_call` (32 slots), `dec_once_call`, `dec_breaker_call`, `dec_timed_call` (clock closure), `dec_rate_limited_call`; jitter through `dec_retry_delay_jitter_ms` with a caller uniform closure |
| 21 state machines | blocked | `$stmac` |
| 27.2 DecoratorError | done | numbers and names |
