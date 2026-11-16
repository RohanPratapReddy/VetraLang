# command_registry: gaps

| Section (docs/cli architecture) | State |
| :--- | :--- |
| 2 command matrix | rows registered for every command; built: `help`, `version`, `vbf verify`, `make` (subset); the families `seal keys vc dcvbf vre` and the rest answer `ERR_CLI_NOT_IMPLEMENTED` (see their GAPS.md); owners of the planned rows: `cmd_compile`, `cmd_execute`, `cmd_debug`, `cmd_checkpoint_load`, `cmd_pkg`, `cmd_test_bench`, `cmd_translate`, `completions` (none exists) |
| 3.6 `explain`, `env`, `clean`, `metadata`, `repl`, `install` | planned rows only |
| external subcommands (`vetra-<name>` on `$PATH`) | not built (needs `execve`) |
| `vetrac` alias, `vvm` and `vre` as separate executables | not built: `vetra vre` is a row, `vvm` is planned |
| `--version` text | the commit and date fields are `unknown` (no build stamp) |
| built-in alias commands (`alias.*` of the config) | not built |

Rigorous tests still to write: help output per row against the tables, the exit-map check of every row, a row-count and duplicate-name audit, suggestions over the whole command list.
