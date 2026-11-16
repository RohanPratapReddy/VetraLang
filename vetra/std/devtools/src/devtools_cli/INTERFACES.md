# devtools_cli module: interfaces and conventions

Facade `../devtools_cli.vtra`, parts in this folder. Import `$import: $sd::devtools_cli;` (compile with `--root sd=<vetra>/std/devtools/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, typed error enum with payloads | status `int64` (0 success, else the band code `ERR_*` of `errors.vtra`) and out parameters | payload enums and generics |
| classes, builders, traits, async handles | records and `*_` functions; operating system parts are stubs | classes, async, OS access |

Functions: `cli_error_to_exit_code`, `cli_classify_token`, `cli_edit_distance`, `cli_display_width`, stubs `open_pager`, `cli_prompt_confirm`, `cli_repl_read_line`, `cli_terminal_size`.
