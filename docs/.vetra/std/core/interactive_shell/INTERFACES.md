# Interactive shell module: interfaces and conventions

Facade `../interactive_shell.vtra`, parts here. Import `$import: $sc::interactive_shell;` or `$stdlib::interactive_shell`. Level 1, no allocation, storage is the caller's.

| Spelling in the document | Spelling here |
| :--- | :--- |
| `Result[T, ShellError]` | status `int64`, 0 success, else `SH_E_*` |
| `Cmd` with `do_<name>` | `ShCmd` table, `sh_onecmd` returns the table index; calling the handler is the caller's |
| `cmd.columnize`, `print_topics`, `do_help` | `sh_columnize`, `sh_print_topics`, `sh_do_help` writing to a `DebugTx` |
| `codeop.compile_command`, `InteractiveConsole.push` | `sh_compile_command`, `sh_console_push` |
| `readline` history | `ShHistory` byte store plus `ShHEnt` table, `sh_hist_*` |
| `LineEditor`, `parse_and_bind`, `insert_text` | `ShEditor`, `sh_parse_binding`, `sh_insert_text`, `sh_edit_apply` |
| `rlcompleter.Completer` | `sh_rlc_*` over a `ShItem` name table |

Detail of each signature: header comment of its part.
