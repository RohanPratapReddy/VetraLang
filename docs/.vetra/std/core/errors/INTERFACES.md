# $std::errors at the concrete rung: interface conventions

Facade `std/core/errors/vpi.vtra`, parts in this folder; import with `$import: $stdlib::errors;` (or `$sc::errors`) and `--root stdlib=<vetra/std/core>`. Language level 1c. The library holds errors, exceptions and diagnostics: the exception parts (`exception_hierarchy`, `exception_runtime`) and the diagnostic parts (`diagnostic_*`) are parts of this one module.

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
Generated files of the exception parts: `exception_hierarchy.vtra` (`gen_exception_hierarchy.sh`), with the drift checks of `gen_exception_cases.sh` in the same gate.

## Exception parts (sections 16 to 24 of the document)

Parts `exception_hierarchy` and `exception_runtime` (language level 1c). The error codes, categories, `Errc`, `ErrorCode` and `ErrorCondition` are those of the other parts of this module (single definition in the doc), which the exception parts import.

| Doc spelling | Concrete spelling | Removal condition |
| :--- | :--- | :--- |
| the class tree (`$cls ... $parent`) | enum `ExcKind` (47 classes of both documents, ids by first appearance) with `ExcKind_name`, `ExcKind_parent`, `ExcKind_depth` and the O(1) pre-order interval test `exc_is_derived_from` (section 3.1); `exception_hierarchy.vtra` is generated from the doc tables by `tests/stdlib/errors/gen_exception_hierarchy.sh` | classes (rung G5b) |
| exception objects with fields | `ExceptionObject` (kind, message, location, code, cause, notes, suppressed list, payload words and two texts); typed constructors for the payload classes (`BadAlloc_new`, `TimeoutError_new`, `SystemError_new`, `FilesystemError_new`, `ParseError_new`, `KeyNotFound_new`); caller owned storage | classes |
| `ExceptionPtr` (atomic reference count) | `ExceptionPtr { &ExceptionObject }` with a plain count in the object (one thread); `clone`, `release`, `is_null`, `type_kind` | atomics (rung G8) |
| `$throw`, `$catch`, unwinding | the bookkeeping only: `exc_throw`, `exc_enter_catch`, `exc_leave_catch`, `current_exception`, `uncaught_exceptions`, `rethrow_exception` (status) | rung G6 and the unwinder |
| `ExceptionGroup` | an ExceptionObject whose payload marks a group (16 members): `ExceptionGroup_new`, `_add`, `_split` (with a caller supplied pool for nested halves), `_leaf_exceptions` | closures (G6) for the predicate form |
| `set_terminate` returning the previous handler | `set_terminate(handler) -> bool` (a handler existed), `get_terminate(&slot)`, `clear_terminate`; the default and a returning handler end in the abort status 134 | none |
| `Result[..., ExceptionError]` | `int64` status, 0 or 13365..13370 | rung G3b |
| `Option[Errc]` of `errno_to_errc` | `bool` and an out parameter | rung G3b |
| the zero cost unwind `$stmac` | `exc_fsm_next(state, event)` and `exc_fsm_state_name` over the six states and five events | rung G7 |

Renamed identifiers (owner decision): code names differ from the doc in one place where the permanent naming rule forces it; the table is in tests/stdlib/errors/RENAMES.md.

## Diagnostic parts (sections 25 to 34 of the document)

Parts `diagnostic_errors`, `diagnostic_warnings`, `diagnostic_traceback`, `diagnostic_faulthandler`, `source_line`, `frame_tables`, `warn_emit`, `print_exception`, `fault_injection` (sub-module `diagnostic`, see diagnostic/GAPS.md). Level 1, no allocation, storage is the caller's.

| Spelling in the document | Spelling here |
| :--- | :--- |
| `Result[T, DiagnosticsError]` | status `int64`, 0 success, else `DIAG_E_*` |
| Warning category types | ids `DIAG_W_*` (base id zero) |
| `filters`, `FilterEntry` | `DiagFilter` table with `DiagState` counters |
| `warn_explicit` | `diag_warn_decide` returns the action; printing is the caller's |
| `FrameSummary`, `TracebackException` | `DiagFrame`, `DiagExc` tables; output to a `DebugTx` |
| `faulthandler.*` | `diag_fault_*` |

Detail of each signature: header comment of its part.
