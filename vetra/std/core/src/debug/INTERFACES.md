# Debug module: interfaces and conventions

Facade `../debug.vtra`, parts in this folder. Import `$import: $sc::debug;` or `$stdlib::debug` (parts also import alone, e.g. `$stdlib::debug::textout`). Level 1 sources; no allocation, all storage is the caller's.

| Final spelling in the document | Spelling here |
| :--- | :--- |
| `Result[T, DebugLibError]` | status `int64`, 0 success, otherwise the registered code (`DEBUG_E_*` constants) |
| `show(expr)` intrinsic with span table | `debug_show_int/uint/bool/text(tx, cfg, file, line, expr_text, value) -> value` |
| `$sink` kinds | `DebugTx` bounded writer (never traps, `over` flag) and `TraceRing` (drop new or drop old) |
| `RedactRule` payload enum | `Redactor` with `kind[]` and `pat[]` tables (`REDACT_BY_TYPE/NAME/VALUE/REGION`) |
| value trees | flat `DbgNode` table (`first`, `next`), `debug_pretty_render` |
| `$stmac` trace session | `TraceSession`, `debug_session_step(input) -> 0 or 1` |

Parts and exports: `errors` (`DebugLibError`, `DEBUG_E_*`), `textout` (`DebugTx`, `debug_tx_*`, also used by profiler and testing), `redact` (`debug_redact_*`), `show` (`debug_show_*`, `debug_assert_*`), `pretty` (`debug_pretty_*`), `sink` (`debug_ring_*`, `debug_filter_*`, `debug_ratelimit_*`, `debug_session_*`), `postmortem` (`debug_crash_*`, `debug_dump_name`), `replay` (`debug_replay_*`).
Detail of every signature is the header comment of its part.
