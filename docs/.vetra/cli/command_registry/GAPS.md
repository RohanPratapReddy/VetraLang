# command_registry: gaps

| Section (docs/cli architecture) | State |
| :--- | :--- |
| 2 command matrix | rows registered for every command; built tables: `help version vbf make build check fmt lint doc bootstrap run exec new init pkg test bench fuzz debug profile load_from checkpoint vvm` (bindings blocked, see each GAPS.md); planned rows remain for `translate cache completions clean explain env metadata repl install uninstall runtime tools image asm inspect`; the option table is near its capacity (CLI_MAX_OPTS 640) |
| 3.6 `explain`, `env`, `clean`, `metadata`, `repl`, `install` | planned rows only |
| external subcommands (`vetra-<name>` on `$PATH`) | not built (needs `execve`) |
| `vetrac` alias, `vvm` and `vre` as separate executables | not built: `vetra vre` is a row, `vvm` is planned |
| `--version` text | the commit and date fields are `unknown` (no build stamp) |
| built-in alias commands (`alias.*` of the config) | not built |

Rigorous tests still to write: help output per row against the tables, the exit-map check of every row, a row-count and duplicate-name audit, suggestions over the whole command list.

| typed handler interface | done in `cli_handlers` (trait, Result exit mapping, closures); bodies remain blocked |
