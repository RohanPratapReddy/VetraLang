# CONTEXT VARIABLES LIBRARY ($std::contextvars)

- **NOTE**: Covers Python `contextvars` (public constants, functions, classes only): `ContextVar`, `Token`, `Context`, `copy_context`. Pure `COMPUTE`.
- **NOTE**: Snake_case, no dunder names. Extends the short section 14.5 of `std-concurrency-library.md` and the `RoutineLocal` row of `std-sync-library.md`. Reference: CPython `Python/context.c` (an immutable HAMT per context; `set` creates a new mapping and a `Token`).

## 1. Purpose, layering, internals
Per-task ambient values that follow a routine across workers. Reference behaviour: each thread or task has a current `Context`, a mapping `ContextVar -> value`; `ContextVar.set` returns a `Token` remembering the previous value (or `MISSING`) and the context; `reset(token)` restores it, raising `RuntimeError` if the token was used and `ValueError` if it belongs to another context or variable; `copy_context()` is an O(1) snapshot (shared HAMT); `Context.run(f, *args)` makes the context current for the call (a context cannot be entered twice at once).

## 2. Python-to-Vetra mapping
### 2.1 Variables
`Token.MISSING` -> `ctx_token_was_missing(&tok)`. No other public module variable.
### 2.2 Classes and functions
| Python | Vetra (built, `int64` ids and values, caller buffers) | Notes |
| :--- | :--- | :--- |
| `ContextVar(name, default)` | the `int64` variable id; name and default stay with the caller | typed variables arrive with generics |
| `ContextVar.get(default)` | `ctx_get(&c, var, has_default, default, &out)` | `ERR_CTXVAR_LOOKUP` (LookupError) |
| `ContextVar.set(value)` | `ctx_set(&c, var, value, &tok)` | |
| `ContextVar.reset(token)` | `ctx_reset(&c, &tok)` | `ERR_CTXVAR_TOKEN_USED`, `ERR_CTXVAR_TOKEN_FOREIGN` |
| `ContextVar.name` | caller | |
| `Token.var`, `Token.old_value` | `tok.var`, `ctx_token_old_value` | |
| `Context()` | `ctx_init(&c, ids, vals)` | |
| `Context.copy()`, `copy_context()` | `ctx_copy(&src, &dst)` | O(n) copy into a buffer (HAMT sharing is a speed detail), new identity |
| `Context.get`, `__getitem__`, `__contains__`, `__len__` | `ctx_get`, `ctx_contains`, `ctx_len` | |
| `Context.keys/values/items`, `__iter__` | `ctx_key_at`, `ctx_value_at` | index iteration |
| `Context.run(callable, *args)` | stub: the context is the explicit parameter; no ambient current context | needs thread-local current context (routine-local storage of `std-sync`); listed in GAPS.md |
## 3. Error band
`ERR_CTXVAR_FULL` 1, `ERR_CTXVAR_LOOKUP` 2, `ERR_CTXVAR_TOKEN_USED` 3, `ERR_CTXVAR_TOKEN_FOREIGN` 4 (registry assigns).
## 4. Reverse engineered design in Vetra code format
```vetra
$class: "ContextVar"[T] { $fn:"new"(str name, Option[T] default) -> ContextVar[T];
    $method: "get"(Option[T] default) -> Result[T, ContextError]; $method: "set"(T v) -> Token[T]; $method: "reset"(&Token[T] t) -> Result[void, ContextError]; }
$class: "Context" { $fn:"current"() -> Context; $method: "run"(Closure f) -> Result[void, ContextError]; $method: "copy"() -> Context; }
```
## 5. Edge cases and notes
`set` on a full buffer fails without change. Reset of the variable after other sets restores only that variable. Tokens of a copied context are foreign. Security: values are plain ids/integers; no cross-context leakage because buffers are caller owned.
## 6. Test plan
`tests/stdlib/misc_modules/contextvars_basic`: lookup, default, set, reset, double reset, foreign token, removal, copy isolation. Later: many variables, nested resets in order, buffer-full.
