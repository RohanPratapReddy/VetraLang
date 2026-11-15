# $std::errors at the concrete rung: interface conventions

Facade `std/core/src/errors.vtra`, parts in this folder; import with `$import: $stdlib::errors;` and `--root stdlib=<vetra/std/core/src>`. Language level 1c. The exceptions module (`exceptions.vtra`) imports this one.

| Doc spelling | Concrete spelling | Removal condition |
| :--- | :--- | :--- |
| `$trait: Error`, `AnyError`, `&dyn Error` | one value struct `ErrorValue` (code, message, error_id, severity, category, transient, location, source pointer, depth); `AnyError` is a wrapper of it; node storage belongs to the caller | traits (rung G5a) |
| `Result[T, E]`, `Option[T]` | `Result_<type>` (is_ok, value, err as an int64 code) and `Option_<type>` per integer type, generated from `algebraic.stamp`; combinators take function pointers; `try` is the status form of `?` | `Result`, `Option`, `?` (rungs G2a, G3a, G3b) |
| `String`, `Vec[...]` payloads | `str` views and caller supplied arrays | collections module |
| enumerations with registered codes | real `$enum` types in `enums.vtra` (generated from the doc by `tests/stdlib/errors/gen_enums.sh`) with `Enum_name(code)` and `Enum_valid(code)`; an integer cannot be cast to an enum | none |
| the 97 diagnostic error structs of sections 13 and 14 | `diag_registry.vtra` (generated): `diag_registry_name(code)`, `diag_registry_id(code)`, `diag_registry_code_at(i)`, `diag_registry_family(code)`; the structs carry `float64` members and are rung G2f | floats (rung G2f) |
| `ErrorCategory` as a class | a static record `ErrorCategory {id, name}`; identity is the address; `generic_category()` ... `net_category()` | classes (G5b) |
| `$defer`, `$try`/`$catch`, `$panic`/`$recover` | library state only: `DeferStack`, `at_exit`, the panic counters and hook, `PanicInfo`; the constructs are language features | G6, G7 |
| time and randomness of retry, breaker, limiter | explicit parameters: `now_ms` or `now_ns`, a sleep function, an operation function, a `ResRng` | none |
| `f32 ratio` of RetryBudget | `ratio_permille` (integer) | floats (G2f) |
| atomics of the breaker, limiter and bulkhead | plain integers; correct for one thread | atomics (G8) |

Status codes: the module functions return `int64`, 0 on success, otherwise a registered code of `ErrorsLibError` (14120..14132), `ResilienceError` (14140..14149) or the code of the failing operation (the retry runner passes a non transient code through unchanged). Names that collide with level 0 intrinsics are not provided.
Generated files: `enums.vtra` (gen_enums.sh), `diag_registry.vtra` (gen_registry.sh), `algebraic.vtra` (stamp from `algebraic.stamp` and `stamp.list`); each has a drift check in `tests/stdlib/errors/run.sh`.
