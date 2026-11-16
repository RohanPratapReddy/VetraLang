# command_registry: interfaces and conventions

Facade `../command_registry.vtra`, parts in this folder. Level `$lang: 3;`.

| Part | Content |
| :--- | :--- |
| `dispatch` | `cli_registry_init` (resets the tables, registers global flags, `help`, `version`, the seven command modules, the planned rows), `cli_dispatch(&CliCtx) -> int64` (handles `-h`, `-V`, calls the handler by function pointer), `cli_exit_ok(list, code)`, `cmd_help_run`, `cmd_version_run` |
| `planned` | `cli_planned_register`: the commands of the matrix whose owner module is not built (`build run exec checkpoint load_from debug profile new init pkg check fmt lint doc test bench fuzz translate cache bootstrap completions clean explain env metadata repl install uninstall vvm runtime tools image asm inspect`), `cli_version`, `cli_host` |

A command module exports `cmd_<name>_register()` that calls `cli_cmd_add` and `cli_opt_add` of `arg_parser`; the registry imports the module and calls it in `cli_registry_init`. The exit map of a row is the comma list in `CliCmd.exits`; it is printed by `help` and checked by `cli_exit_ok` (the dispatch does not rewrite statuses). `vetra help <words...>` joins the words with one space and looks the row up. Version text: `vetra 0.0.0 (unknown unknown) x86_64-unknown-linux-gnu`.
