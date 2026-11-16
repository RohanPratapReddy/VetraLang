# Diagnostics module: interfaces and conventions

Facade `../diagnostics.vtra`, parts here. Import `$import: $sc::diagnostics;` or `$stdlib::diagnostics`. Level 1, no allocation, storage is the caller's.

| Spelling in the document | Spelling here |
| :--- | :--- |
| `Result[T, DiagnosticsError]` | status `int64`, 0 success, else `DIAG_E_*` |
| Warning category types | ids `DIAG_W_*` (base id zero) |
| `filters`, `FilterEntry` | `DiagFilter` table with `DiagState` counters |
| `warn_explicit` | `diag_warn_decide` returns the action; printing is the caller's |
| `FrameSummary`, `TracebackException` | `DiagFrame`, `DiagExc` tables; output to a `DebugTx` |
| `faulthandler.*` | `diag_fault_*` |

Detail of each signature: header comment of its part.
