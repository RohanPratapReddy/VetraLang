# Renamed identifiers of std/core/src/clib (owner decision)

The permanent naming rule (no milestone word and no ordinals inside vetra/, snake_case) outranks doc spellings. Default taken: code names equal the doc names, with the C prefix `c_` kept as the doc writes it. The linter does not read tests/, so the doc spelling is shown here where it differs.

| Doc name | Code name | Reason |
| :--- | :--- | :--- |
| `ERR_CLIB_001` .. `ERR_CLIB_012` (legacy ordinals of `ClibErrorKind`, doc 7.2) | not an identifier: `ClibErrorKind_legacy(code)` returns the text | ordinals in names (naming rule); the strings are data and are checked by `error_codes` |
| `$bool_true_false_are_defined` | not provided | a `$` name cannot be declared (GAPS.md) |
| `c_stdin`, `c_stdout`, `c_stderr` | `c_stdin_stream()`, `c_stdout_stream()`, `c_stderr_stream()` | global record variables need classes (GAPS.md) |
| `c_strtol(str, base) -> Result[i64, ClibError]` | `c_strtol(str, int32 base, &CStrtol out)` | no `Result` at this rung (INTERFACES.md) |
| `ckd_add`, `stdc_leading_zeros` ... (generic) | `ckd_add_i8` ... `ckd_add_u64`, `stdc_leading_zeros_u8` ... `stdc_leading_zeros_u64` | no generics; the suffixes are those of `stamp.list` |
| `stdc_bit_ceil`, `c_qsort[T]`, `c_bsearch[T]` | `stdc_bit_ceil_u8` .., `c_qsort_i8` .. `c_qsort_u64`, `c_bsearch_i8` .. | no generics |
| `snprintf_into(&mut [u8], str, *args) -> Result[usize, ClibError]` | `snprintf_into(&[uint8], str, &[FmtArg], &uint64 length) -> int64` | no `Result`, no variadics |
