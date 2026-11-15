# std-exceptions-library: coverage by `std/core/src/exceptions` (language level 1c)

Status values: `done`, `subset` (implemented with the deviations named), `blocked-by-rung` (needs the rung; nothing invented), `informative`. Section ids from `tests/tools/doc_sections.awk`.

| Section id | Status | Notes |
| :--- | :--- | :--- |
| std-exceptions-library#1 | informative | architecture and sub-namespace layout |
| std-exceptions-library#1.1 | informative | execution classes |
| std-exceptions-library#1.2 | informative | choosing between exceptions and Result |
| std-exceptions-library#2 | subset | the exception runtime and capture |
| std-exceptions-library#2.1 | subset | ExceptionObject: what, location, cause, notes, suppressed, with_cause, code; NestedException is the kind of a wrapper object; `type_info` is `Exception_is_a` over kinds; the lazily captured backtrace is the errors module sentinel |
| std-exceptions-library#2.2 | subset | ExceptionPtr (clone, release, is_null, type_kind), make_exception_ptr, current_exception, rethrow_exception (null pointer and baremetal codes), uncaught_exceptions, terminate, set_terminate, get_terminate; `panicking` is in the errors module |
| std-exceptions-library#2.3 | subset | terminate: the installed handler runs, a returning handler and the recursion guard end in status 134; `set_terminate(null)` is `clear_terminate`; the `ERR_EXC_TERMINATE_HANDLER_NULL` code exists in the enum and is returned by no function (a null function pointer cannot be passed) |
| std-exceptions-library#2.4 | subset | throw_with_nested, rethrow_if_nested, error_code_equiv, ExceptionGroup split (with pool), leaf_exceptions; `subgroup` is split with the rest discarded; closures G6 |
| std-exceptions-library#3 | done | the class table: 47 classes with parents, derivation closure over all 2209 pairs checked against the doc tables by an independent extraction |
| std-exceptions-library#3.1 | done | `$catch` matching by the pre-order interval test and by the parent walk (both implemented and compared); payload fields for the classes that carry them |
| std-exceptions-library#4 | informative | system error categories |
| std-exceptions-library#4.1 | done | Errc is defined once in the errors module (88 values) |
| std-exceptions-library#4.2 | done | ErrorCategory, ErrorCode, ErrorCondition, SystemError (SystemError_new), the six categories: errors module |
| std-exceptions-library#4.3 | done | last_os_error, from_errno, from_win32_error, from_ntstatus (errors module), errno_to_errc and win32_to_errc (here); the 78 portable conditions are the Errc values, checked over 0..200 |
| std-exceptions-library#5 | blocked-by-rung | the `$stmac` (G7); `exc_fsm_next` implements the transitions and is tested over all 30 (state, event) pairs; the `$state_exc_*` structs are the six state ids |
| std-exceptions-library#6 | blocked-by-rung | `$export` lists (G4a); the facade uses `export: $all` |
| std-exceptions-library#7 | informative | interop examples |
| std-exceptions-library#7.1 | blocked-by-rung | Errc through Result (G3b); the same flow is `make_error_code` with a status |
| std-exceptions-library#7.2 | blocked-by-rung | portable condition matching across categories (generic Result); `ErrorCode_equals_condition` is the test |
| std-exceptions-library#7.3 | blocked-by-rung | wrapping a low level failure and carrying it across routines (G8) |
| std-exceptions-library#7.4 | blocked-by-rung | `uncaught_exceptions` guard in `$drop` (G5b); the counter is `uncaught_exceptions()` |
| std-exceptions-library#8 | informative | extended API reference |
| std-exceptions-library#8.1 | done | the summary table of signatures: all listed functions exist (the generic and non returning forms in status or bool form) |
| std-exceptions-library#8.2 | subset | edge cases: null ExceptionPtr, nesting without a current exception, double fault in unwind (`exc_throw_in_drop`), baremetal; slicing and `Send` checks are static, the emergency pool is not modelled |
| std-exceptions-library#8.3 | done | ExceptionError with its 6 codes and legacy ordinals, generated from the doc, tested against an independent extraction |
| std-exceptions-library#8.4 | informative | thread safety and parity |
| std-exceptions-library#8.5 | informative | parity with other languages |
| std-exceptions-library#8.6 | informative | migration table |
| std-exceptions-library#8.7 | subset | test guidance: the derivation and runtime cases of `tests/stdlib/exceptions`; benchmarks need `$bench` (G6) |

## Name map

Symbols of the `$export` block that live in the errors module and are available through this facade: Errc, ErrorCategory, ErrorCode, ErrorCondition, from_errno, from_ntstatus, from_win32_error, future_category, generic_category, iostream_category, last_os_error, make_error_code, make_error_condition, panicking, system_category. ExceptionGroup is an ExceptionObject used as a group (functions ExceptionGroup_*). The `$stmac` exception_unwind_and_recover_fsm and its states $state_exc_normal_exec, $state_exc_raised, $state_exc_stack_unwinding, $state_exc_caught_handled, $state_exc_terminate_abort and $state_exc_rethrow_nested are G7; the transition function exc_fsm_next is the implementation. The exception classes themselves are the kinds of ExcKind.

Renamed identifiers (owner decision): code names differ from the doc in one place where the permanent naming rule forces it; the table is in tests/stdlib/exceptions/RENAMES.md.
