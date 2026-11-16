# DIAGNOSTICS LIBRARY SPECIFICATION ($std::diagnostics)

- **NOTE**: Covers the public variables, functions and classes of Python `traceback`, `warnings` and `faulthandler`. Conventions follow `$xxx`; identifiers are snake_case with no digits or hyphens.
- **NOTE (float gate)**: `dump_traceback_later` timeouts use `Duration` (integer ns); no float API is exposed.
- **NOTE (execution classes)**: extraction and formatting are `COMPUTE`; printing to a `TextIO` is `ASYNC`; `dump_traceback*` are async-signal-safe `COMPUTE` writing to a raw fd with no allocation.

## 1. Purpose and dependencies

Capturing, walking and rendering call stacks and error chains; the warning category hierarchy, filter list and once-per-location registry; crash and watchdog dumps of every routine's stack.

| Depends on | Used for |
| :--- | :--- |
| `std-debug-library.md` | stack unwinding source (`Frame` walk), `install_crash_handler`, dump files (faulthandler maps onto `CrashPolicy`) |
| `std-exceptions-library.md`, `std-errors-and-exceptions-library.md` | error values, causes and contexts, exception groups |
| `std-io-library.md`, `std-streams-library.md` | `TextIO` targets |
| `std-time-library.md` | `Duration` timers for `dump_traceback_later` |
| `std-logging-lib-library.md` | `showwarning` hook via `capture_warnings` |
| `std-lint-and-analysis-library.md` | warning categories overlap with lint severities (decision section 5) |

## 2. `traceback`: constants, functions

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `extract_tb(tb, limit=None)` | `extract_tb` | `(TracebackRef tb, Option[int32] limit) -> StackSummary` | |
| `extract_stack(f=None, limit=None)` | `extract_stack` | `(Option[Frame] f, Option[int32] limit) -> StackSummary` | |
| `format_list(extracted_list)` | `format_list` | `(FrameSummary[] items) -> str[]` | |
| `print_list(extracted_list, file=None)` | `print_list` | `(FrameSummary[] items, Option[TextIO] file) -> $handle[Result[$void, DiagnosticsError]]` | |
| `format_tb(tb, limit=None)` | `format_tb` | `(TracebackRef tb, Option[int32] limit) -> str[]` | |
| `print_tb(tb, limit=None, file=None)` | `print_tb` | `(TracebackRef tb, Option[int32] limit, Option[TextIO] file) -> $handle[...]` | |
| `format_stack(f=None, limit=None)` | `format_stack` | `(Option[Frame] f, Option[int32] limit) -> str[]` | |
| `print_stack(f=None, limit=None, file=None)` | `print_stack` | as above | |
| `format_exception_only(exc, value=_sentinel)` | `format_exception_only` | `(ErrorValue exc, Option[bool] show_group) -> str[]` | `show_group` flag per 3.13 |
| `format_exception(exc, value, tb, limit=None, chain=True)` | `format_exception` | `(ErrorValue exc, Option[int32] limit, bool chain) -> str[]` | |
| `print_exception(exc, value, tb, limit=None, file=None, chain=True)` | `print_exception` | `(ErrorValue exc, Option[int32] limit, Option[TextIO] file, bool chain) -> $handle[...]` | |
| `format_exc(limit=None, chain=True)` | `format_exc` | `(Option[int32] limit, bool chain) -> str` | current handled error, empty `"NoneType: None\n"` equivalent: `"None\n"` |
| `print_exc(limit=None, file=None, chain=True)` | `print_exc` | `(Option[int32] limit, Option[TextIO] file, bool chain) -> $handle[...]` | |
| `print_last(limit=None, file=None, chain=True)` | `print_last` | `(Option[int32] limit, Option[TextIO] file, bool chain) -> Result[$void, DiagnosticsError]` | last unhandled error saved by `sys_runtime` (`last_exc`); `ERR_DIAG_NO_LAST_ERROR` |
| `walk_stack(f)` | `walk_stack` | `(Option[Frame] f) -> Iterator[(Frame, int32 lineno)]` | |
| `walk_tb(tb)` | `walk_tb` | `(TracebackRef tb) -> Iterator[(Frame, int32 lineno)]` | |
| `clear_frames(tb)` | `clear_frames` | `(TracebackRef tb) -> $void` | drops local snapshots; running frames skipped silently |
| `linecache` use | `source_line` | `(str file, uint32 lineno) -> Option[str]` | via `lang_services` linecache |
| `__all__` | export list | | all names above plus classes |

Variables: none public beyond the exported names; `_sentinel`, `_RECURSIVE_CUTOFF`, `_some_str`, `_safe_string`, `_parse_value_tb`, `_byte_offset_to_character_offset`, `_extract_caret_anchors_from_line_segment`, `_display_width`, `_ANSIColors`/`_colorize` are internal and not exposed (colored output is the `color` option of the printers, section 3).

## 3. `traceback`: classes

### 3.1 `FrameSummary` (`$struct`)

`FrameSummary(filename, lineno, name, lookup_line=True, locals=None, line=None, end_lineno=None, colno=None, end_colno=None)`

| Attribute | Type | Notes |
| :--- | :--- | :--- |
| `filename` | `str` | |
| `lineno`, `end_lineno` | `Option[uint32]` | |
| `colno`, `end_colno` | `Option[uint32]` | byte or character offsets; character offsets documented |
| `name` | `str` | function name |
| `line` | `str` | source line, loaded lazily |
| `locals` | `Option[Map[str, str]]` | repr strings |
| `_original_lines`, `_dedented_lines` | not exposed | internal |
| `_set_lines` | not exposed | internal |

Methods: `$index` (tuple-compat: 0 filename, 1 lineno, 2 name, 3 line), `$eq`, `$hash`, `$len` is 4, `$iter`, `_repr`-> `$repr`.

### 3.2 `StackSummary` (`$cls`, list of `FrameSummary`)

| Method | Signature |
| :--- | :--- |
| `extract` (static) | `(Iterator[(Frame, int32)] frame_gen, Option[int32] limit, bool lookup_lines, bool capture_locals) -> StackSummary` |
| `from_list` (static) | `(FrameSummary[] items) -> StackSummary` |
| `format_frame_summary` | `(FrameSummary fs, Option[bool] colorize) -> str` |
| `format` | `(Option[bool] colorize) -> str[]`; collapses 3+ identical consecutive frames to `[Previous line repeated N more times]` |

### 3.3 `TracebackException` (`$cls`)

`TracebackException(exc_type, exc_value, exc_traceback, limit=None, lookup_lines=True, capture_locals=False, compact=False, max_group_width=15, max_group_depth=10, save_exc_type=True, _seen=None)`; Vetra constructor takes `ErrorValue` (type, value, traceback in one).

| Member | Type or signature | Notes |
| :--- | :--- | :--- |
| `__cause__` | `Option[TracebackException]` | |
| `__context__` | `Option[TracebackException]` | |
| `exceptions` | `Option[TracebackException[]]` | group members |
| `__suppress_context__` | `bool` | |
| `__notes__` | `Option[str[]]` | |
| `stack` | `StackSummary` | |
| `exc_type`, `exc_type_str`, `_str` | `$type_id`, `str`, `str` | `exc_type_str` replaces removed `exc_type` retention when `save_exc_type` is false |
| `filename`, `lineno`, `end_lineno`, `text`, `offset`, `end_offset`, `msg` | syntax-error fields | filled for `lang_services` syntax errors |
| `from_exception` (static) | `(ErrorValue e, ...) -> TracebackException` | same options as constructor |
| `exc_type` property | deprecated alias; use `exc_type_str` | |
| `format` | `(bool chain, Option[bool] colorize) -> str[]` | |
| `format_exception_only` | `(Option[bool] show_group, uint32 _depth, Option[bool] colorize) -> str[]` | |
| `print` | `(Option[TextIO] file, bool chain, Option[bool] colorize) -> $handle[...]` | |
| `__eq__` | `$eq` | |
| `_load_lines` | `load_lines() -> $void` | public here (lazy line fetch) |
| `_format_syntax_error`, `_format_final_exc_line`, `_format_group` | not exposed | internal |

## 4. `warnings`

### 4.1 Variables and category hierarchy

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `Warning` | `Warning` | base `$struct` deriving `Error` kind `warning` |
| `UserWarning`, `DeprecationWarning`, `PendingDeprecationWarning`, `SyntaxWarning`, `RuntimeWarning`, `FutureWarning`, `ImportWarning`, `UnicodeWarning`, `BytesWarning`, `ResourceWarning`, `EncodingWarning` | same names, `$struct` deriving `Warning` | also `LintWarning`, `PerformanceWarning` as Vetra additions (decision section 5) |
| `filters` | `filters` | `FilterEntry[]`; `FilterEntry { action; Option[Regex] message; $type_id category; Option[Regex] module; uint32 lineno }` |
| `defaultaction` | `default_action` | `str`, `"default"` |
| `onceregistry` | `once_registry` | `Map[(str, $type_id), bool]` |
| `_filters_mutated`, `_filters_version` | `filters_version` | counter, `uint64`, read only |
| `_showwarnmsg_impl`, `_formatwarnmsg_impl`, `_showwarning_orig` | internal | not exposed |
| actions | `ACTION_DEFAULT`, `ACTION_ERROR`, `ACTION_IGNORE`, `ACTION_ALWAYS`, `ACTION_MODULE`, `ACTION_ONCE` | `str` constants `default error ignore always module once` |

### 4.2 Functions

| Python | Vetra | Signature |
| :--- | :--- | :--- |
| `warn(message, category=None, stacklevel=1, source=None, *, skip_file_prefixes=())` | `warn` | `(str|Warning message, Option[$type_id] category, uint32 stacklevel, Option[Any] source, str[] skip_file_prefixes) -> Result[$void, DiagnosticsError]`; action `error` returns the warning as `ERR_DIAG_WARNING_AS_ERROR` carrying the value |
| `warn_explicit(message, category, filename, lineno, module=None, registry=None, module_globals=None, source=None)` | `warn_explicit` | `(str|Warning message, $type_id category, str filename, uint32 lineno, Option[str] module, Option[Map[str, Any]] registry, Option[Map[str, Any]] module_globals, Option[Any] source) -> Result[$void, DiagnosticsError]` |
| `showwarning(message, category, filename, lineno, file=None, line=None)` | `showwarning` | `(Warning message, $type_id category, str filename, uint32 lineno, Option[TextIO] file, Option[str] line) -> $handle[...]` |
| `formatwarning(message, category, filename, lineno, line=None)` | `formatwarning` | `(...) -> str` |
| `filterwarnings(action, message="", category=Warning, module="", lineno=0, append=False)` | `filterwarnings` | `(str action, str message, $type_id category, str module, uint32 lineno, bool append) -> Result[$void, DiagnosticsError]` regexes compiled; bad action `ERR_DIAG_BAD_ACTION`, bad category `ERR_DIAG_BAD_CATEGORY` |
| `simplefilter(action, category=Warning, lineno=0, append=False)` | `simplefilter` | `(str action, $type_id category, uint32 lineno, bool append) -> Result[$void, DiagnosticsError]` |
| `resetwarnings()` | `resetwarnings` | `() -> $void` |
| `deprecated(msg, *, category=DeprecationWarning, stacklevel=1)` (decorator, 3.13) | `deprecated` | `$dec` with `(str msg, $type_id category, uint32 stacklevel)`; applies to functions, classes; attribute `__deprecated__` -> `deprecated_message` |
| `_warn_unawaited_coroutine` | `warn_unawaited_routine` | `($handle h) -> $void` (decision: kept, drives the same message for unawaited `$routine`) |
| `_setup_warnings`/`_processoptions`, `_is_internal_frame`, `_next_external_frame`, `_getcategory`, `_add_filter`, `_formatwarnmsg`, `_showwarnmsg`, `_setoption`, `_getaction`, `_OptionError`, `_is_filename_to_skip`, `_is_internal_filename` | internal, not exposed except `OptionError` as `ERR_DIAG_BAD_OPTION` |

### 4.3 Classes

| Class | Members |
| :--- | :--- |
| `WarningMessage` (`$struct`) | `message`, `category`, `filename`, `lineno`, `file`, `line`, `source`, `_category_name` -> `category_name`; `$repr` |
| `catch_warnings` (`$cls`, scoped guard) | `(record=False, module=None, action=None, category=Warning, lineno=0, append=False)`; `$enter` returns `Option[WarningMessage[]]` log when `record`; `$exit` restores `filters`, `showwarning` and `once_registry`, bumps `filters_version`; `_module` and `_entered` internal; thread-safety note: guard mutates process-wide state, documented as non-reentrant across routines (`ERR_DIAG_GUARD_REENTRY` when entered twice) |
| `_OptionError` | `OptionError` `$struct` for `-W` option parse |

CLI `-W` options: `vetra run -W <action>:<message>:<category>:<module>:<lineno>` and env `VETRA_WARNINGS`.

## 5. `faulthandler`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `enable(file=sys.stderr, all_threads=True)` | `enable` | `(Option[RawFd] file, bool all_routines, bool c_stack) -> Result[$void, DiagnosticsError]` | installs handlers for SIGSEGV, SIGFPE, SIGABRT, SIGBUS, SIGILL (Windows: SEH access violation, stack overflow, illegal instruction); chained with `install_crash_handler` of `std-debug-library.md`; `c_stack` option for 3.14 |
| `disable()` | `disable` | `() -> bool` | true if was enabled |
| `is_enabled()` | `is_enabled` | `() -> bool` | |
| `dump_traceback(file=sys.stderr, all_threads=True)` | `dump_traceback` | `(Option[RawFd] file, bool all_routines) -> $void` | async-signal-safe, no allocation |
| `dump_c_stack(file=sys.stderr)` | `dump_native_stack` | `(Option[RawFd] file) -> $void` | native frames via debug unwinder |
| `dump_traceback_later(timeout, repeat=False, file=sys.stderr, exit=False)` | `dump_traceback_later` | `(Duration timeout, bool repeat, Option[RawFd] file, bool exit) -> Result[$void, DiagnosticsError]` | watchdog `$routine` on a dedicated OS thread; `timeout <= 0` is `ERR_DIAG_BAD_TIMEOUT`; at most one active |
| `cancel_dump_traceback_later()` | `cancel_dump_traceback_later` | `() -> $void` | |
| `register(signum, file=sys.stderr, all_threads=True, chain=False)` | `register` | `(int32 signum, Option[RawFd] file, bool all_routines, bool chain) -> Result[$void, DiagnosticsError]` | not on Windows (`ERR_DIAG_PLATFORM_UNSUPPORTED`); forbidden signals SIGSEGV SIGFPE SIGABRT SIGBUS SIGILL |
| `unregister(signum)` | `unregister` | `(int32 signum) -> Result[bool, DiagnosticsError]` | |
| `_read_null`, `_sigsegv`, `_sigabrt`, `_sigfpe`, `_stack_overflow`, `_fatal_error*` | `inject_fault` family: `inject_segv`, `inject_abort`, `inject_fpe`, `inject_stack_overflow` | `() -> $never` | test-only, compiled only in `$test` profile; the Python underscore names are test hooks |

Output format: `Fatal error: <name>` followed by `Current thread 0x<id> (most recent call first):` and indented `File "<f>", line <n> in <fn>`; Vetra uses `Routine <id> "<name>"` lines identical in structure; maximum 100 frames per routine, 100 routines.

## 6. Error band and names

Band `E14610..E14629` (**PENDING**; request `R13-DIAG-01`). `DiagnosticsError : uint16`:

| Name | Number | Meaning |
| :--- | :--- | :--- |
| `ERR_DIAG_NO_LAST_ERROR` | PENDING | `print_last` with no saved error |
| `ERR_DIAG_BAD_LIMIT` | PENDING | invalid limit |
| `ERR_DIAG_BAD_ACTION` | PENDING | warning action not in the six |
| `ERR_DIAG_BAD_CATEGORY` | PENDING | not a `Warning` subtype |
| `ERR_DIAG_BAD_OPTION` | PENDING | `-W` option text malformed |
| `ERR_DIAG_WARNING_AS_ERROR` | PENDING | action `error`; carries the warning value |
| `ERR_DIAG_GUARD_REENTRY` | PENDING | `catch_warnings` entered twice |
| `ERR_DIAG_BAD_TIMEOUT` | PENDING | `dump_traceback_later` timeout invalid |
| `ERR_DIAG_BAD_SIGNAL` | PENDING | `register` on a fatal-handled signal |
| `ERR_DIAG_ALREADY_ENABLED` | PENDING | reserved for strict mode |
| `ERR_DIAG_PLATFORM_UNSUPPORTED` | PENDING | `register` on Windows |
| `ERR_DIAG_WRITE_FAILED` | PENDING | print target failed |

## 7. Decisions

| Item | Decision |
| :--- | :--- |
| `LintWarning`, `PerformanceWarning` | Vetra additions; lint findings stay non-errors, but `lint --as-warnings` maps them to `warn` |
| `faulthandler` vs `install_crash_handler` | one chain: `enable` registers a `CrashPolicy` action `dump_stacks` ahead of the debug crash handler |
| tracebacks from native frames | shown as `[native] <symbol>`; no raw addresses unless `debug` profile |
| color output | follows `NO_COLOR`/`FORCE_COLOR` through `sys_runtime` |
| `traceback` for `$routine` stacks | `extract_stack` accepts a `RoutineRef` to show a parked routine's logical stack |

## 8. Examples

```vetra
$import: $std::diagnostics;
$fn:"main"() -> Result[$void, DiagnosticsError] {
    simplefilter("error", DeprecationWarning, 0u, false)?;
    $match warn("old api", DeprecationWarning, 1u, Option::None, []) {
        Err(e) -> { $var: str text <- format_exc(Option::None, true); },
        Ok(_) -> {}
    }
    $ret Ok($void);
}
```

## 9. Test list

| Area | Cases |
| :--- | :--- |
| extract/format | `extract_tb`, `extract_stack` limits positive and negative, `format_list`, repeated-frame collapse, `capture_locals` |
| exceptions | chain cause vs context, `suppress_context`, groups with width/depth caps, notes, syntax-error fields |
| `FrameSummary`/`StackSummary` | tuple compatibility, `from_list`, equality and hash |
| walk | `walk_stack`, `walk_tb`, `clear_frames` on live frame |
| warnings | each action, `once` and `module` registries, `stacklevel` and `skip_file_prefixes`, regex filters, `catch_warnings` restore and record, `deprecated` decorator, `-W` parse |
| faulthandler | `enable/disable/is_enabled`, `dump_traceback` output shape with two routines, `dump_traceback_later` fire and cancel with fake clock, `register` bad signals, fault injection in a child process |
| errors | each `ERR_DIAG_*` |
