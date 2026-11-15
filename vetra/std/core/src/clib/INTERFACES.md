# Clib module at the concrete rung: interface conventions

Facade `../clib.vtra`, parts in this folder. Import `$import: $stdlib::clib;` (compile with `--root stdlib=<vetra>/std/core/src`). Every part also imports on its own. Language level 1c. The only operating system access is the six intrinsics. Delegation by import: `ctype` to `strings_format/ascii`, `memory` to `memory_ops_casting/bulk`, `stdio` to `strings_format/printf`, `checked` to `memory_ops_casting/bits`. Names are `c_*` (the doc spelling), helpers are `clib_*` and are not part of the surface.

| Doc spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `*const u8` NUL terminated strings, `*mut u8` | `&uint8` (a pointer to the first byte); a null result is the integer `0` | none |
| `*mut void` buffers | `&uint8` | none |
| `str` arguments (`c_strtol`, `c_getenv`, `c_strftime`, `snprintf`) | `str` (length carrying; a string literal is also NUL terminated) | none |
| `Result[T, ClibError]` | `int64`: 0 or a count on success, the negated registered code (`0 - 14424` ...) on failure; values through out parameters | `Result` (rung G3b) |
| `Option[StringView]` (getenv), `Option[str]` (setlocale) | `bool` found plus an out parameter, or the `bool` alone | `Option` (rung G3b) |
| `Fn[i32(*const void, *const void)]` comparator | `$fn(&uint8, &uint8) -> int32` | closures (rung G3a) |
| `c_strtol(str, base)` returning a result | `c_strtol(str, int32 base, &CStrtol out)`; `consumed` is the endptr offset, `status` and `errno_value` the errno-like channel | `Result` |
| `c_qsort`, `c_bsearch`, `ckd_*`, `stdc_*` generic over `T` | one function per integer width with the suffix of `stamp.list` (`c_qsort_i64`, `ckd_add_u8`, `stdc_count_ones_u32`), generated from `sort_typed.stamp` and `checked.stamp`; the function pointer forms `c_qsort` and `c_bsearch` are not stamped | generics (rung G3a): the templates become the generic source |
| `CFileStream` over `FILE*` | `CStream { fd, unget_valid, unget, eof, err }`, unbuffered; `c_stdin` `c_stdout` `c_stderr` are the functions `c_stdin_stream()` ... | classes and globals of record type (rungs G5b) |
| `*args`, `VaList` | the typed pack `&[FmtArg]` of `strings_format/printf` | variadics |
| `c_errno` per routine | one process wide `int32` (`c_errno`, `c_set_errno`) | async routines (rung 8) |
| `$type` aliases (`int32_t`, `size_t` ...) | not provided: the language has no `$type` at this level; use the underlying type (`size_t` is `uint64`, `ssize_t` is `int64`) | alias declarations |
| narrow integer out parameters | 64 bit slots (`&uint64`, `&int64`) | none |

Status values: `0 - 14420 .. 0 - 14439` are the negated `ClibErrorKind` codes; `0 - 22` and `0 - 12` are negated `EINVAL` and `ENOMEM`; `0 - 33` is negated `EDOM` (`c_div` by zero, a trap in the doc); a negated errno from the kernel is returned as is by the descriptor functions.

Termination: `c_abort` ends the process with status 134 (there is no signal delivery without a kill intrinsic); `c_exit` runs the registered hooks in reverse order and ends with `$sys_exit`.
Time: the zone is UTC (no zone database). Generated files: `sort_typed.vtra` and `checked.vtra` (from the `.stamp` templates and `stamp.list`, drift checked by the gate).
