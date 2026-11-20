# contextvars: interfaces

Facade `vpi.vtra`; import `$import: $sc::contextvars;`. Level 1, no allocation. Variables are `int64` ids, values `int64`, storage in caller buffers; the current context is passed explicitly.

* Statuses: 0 ok, 1 `ERR_CTXVAR_FULL`, 2 `_LOOKUP`, 3 `_TOKEN_USED`, 4 `_TOKEN_FOREIGN`.
* `context`: `ctx_init`, `ctx_get`, `ctx_set`, `ctx_reset`, `ctx_copy`, `ctx_contains`, `ctx_len`, `ctx_key_at`, `ctx_value_at`, `ctx_token_old_value`, `ctx_token_was_missing`.
