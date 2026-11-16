# decorators: status of std-decorators-library.md

Rigorous tests still to write: every error code of the band produced by its real operation once the gates exist, edge cases of the models below.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 to 5 `$dec` syntax, builders, hook phases | blocked | compile time expansion, closures, classes |
| 15 Retry, RateLimit, Memoize, Once, CircuitBreaker, Timed | done (`wrappers`) | higher order functions over closures: `dec_retry` (delay arithmetic, no jitter), `dec_memo_call` (32 slots), `dec_once_call`, `dec_breaker_call`, `dec_timed_call` (clock closure), `dec_rate_limited_call`; jitter through `dec_retry_delay_jitter_ms` with a caller uniform closure |
| 7 state machines | blocked | `$stmac` |
| 13.2 DecoratorError | done | numbers and names |
