# loom_errors: interfaces

Import `$import: $sl::loom_errors;` (`--root sl=<vetra>/std/loom/src`). Status values are `int64`: 0 is success, else an `ERR_LOOM_*` constant (E10700 .. E10899, numbers as in the document). `Result[T, LoomError]` is spelled as an `int64` status plus out parameters until payload enums are used by the parts. Functions `loom_error_name`, `loom_error_category`, `loom_error_policy`, `loom_error_in_band`, `loom_error_retryable` read the matrix of section 13.1. Other loom parts import the constants only through this `vpi.vtra`.
