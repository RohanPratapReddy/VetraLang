# $std::except at the concrete rung: interface conventions

Facade `std/core/src/exceptions.vtra`, parts in this folder; import with `$import: $stdlib::exceptions;` and `--root stdlib=<vetra/std/core/src>`. Language level 1c. The error codes, categories, `Errc`, `ErrorCode` and `ErrorCondition` are those of the errors module (single definition in the doc) and are re-exported through the imports of this facade.

| Doc spelling | Concrete spelling | Removal condition |
| :--- | :--- | :--- |
| the class tree (`$cls ... $parent`) | enum `ExcKind` (47 classes of both documents, ids by first appearance) with `ExcKind_name`, `ExcKind_parent`, `ExcKind_depth` and the O(1) pre-order interval test `exc_is_derived_from` (section 3.1); `hierarchy.vtra` is generated from the doc tables by `tests/stdlib/exceptions/gen_hierarchy.sh` | classes (rung G5b) |
| exception objects with fields | `ExceptionObject` (kind, message, location, code, cause, notes, suppressed list, payload words and two texts); typed constructors for the payload classes (`BadAlloc_new`, `TimeoutError_new`, `SystemError_new`, `FilesystemError_new`, `ParseError_new`, `KeyNotFound_new`); caller owned storage | classes |
| `ExceptionPtr` (atomic reference count) | `ExceptionPtr { &ExceptionObject }` with a plain count in the object (one thread); `clone`, `release`, `is_null`, `type_kind` | atomics (rung G8) |
| `$throw`, `$catch`, unwinding | the bookkeeping only: `exc_throw`, `exc_enter_catch`, `exc_leave_catch`, `current_exception`, `uncaught_exceptions`, `rethrow_exception` (status) | rung G6 and the unwinder |
| `ExceptionGroup` | an ExceptionObject whose payload marks a group (16 members): `ExceptionGroup_new`, `_add`, `_split` (with a caller supplied pool for nested halves), `_leaf_exceptions` | closures (G6) for the predicate form |
| `set_terminate` returning the previous handler | `set_terminate(handler) -> bool` (a handler existed), `get_terminate(&slot)`, `clear_terminate`; the default and a returning handler end in the abort status 134 | none |
| `Result[..., ExceptionError]` | `int64` status, 0 or 13365..13370 | rung G3b |
| `Option[Errc]` of `errno_to_errc` | `bool` and an out parameter | rung G3b |
| the zero cost unwind `$stmac` | `exc_fsm_next(state, event)` and `exc_fsm_state_name` over the six states and five events | rung G7 |

Renamed identifiers (owner decision): code names differ from the doc in one place where the permanent naming rule forces it; the table is in tests/stdlib/exceptions/RENAMES.md.
