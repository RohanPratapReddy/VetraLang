# Logging module: interfaces and conventions

Facade `../logging_lib.vtra`, parts here. Import `$import: $sc::logging_lib;` or `$stdlib::logging_lib`. Level 1, no allocation, storage is the caller's.

| Spelling in the document | Spelling here |
| :--- | :--- |
| `Result[T, LoggingError]` | status `int64`, 0 success, else `LOG_E_*` |
| `get_logger`, `Logger`, `Manager` | `log_get_logger` over a `LogLogger` table plus `LogManager`; slot zero is the root |
| `Handler` family | `LogHandler` with kind `LOG_H_STREAM`, `LOG_H_NULL`, `LOG_H_MEMORY`; output goes to a `DebugTx` |
| `Formatter` (percent style) | `log_format_record(tx, rec, fmt)` |
| `LogRecord`, `LogArgs` | `LogRecord`, `LogArg` |
| level and syslog constants | `LEVEL_*`, `LOG_EMERG`..`LOG_LOCAL7`, `log_level_name`, `log_level_value` |

Detail of each signature: header comment of its part.

`dispatch` (level 8): `log_emit[R]`, `log_emit_two[R]`: statuses 0 handled, 1 below level, 2 filtered.
