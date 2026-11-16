# arg_parser: interfaces and conventions

Facade `../arg_parser.vtra`, parts in this folder. Level `$lang: 3;`. Compile with `--root bt=<vetra>/bootstrap/lib --root stdlib=<vetra>/std/core/src` (`tests/cli/build_cli.sh` adds `sc` and `vbf` for the vbf command). Every part also imports on its own.

## Parts

| Part | Content | Prefix |
| :--- | :--- | :--- |
| `writer` | `Wr` byte writers over fixed buffers; standard output and error writers; JSON string writer; result record API (`cli_res_begin`, `cli_res_str`, `cli_res_u64`, `cli_res_bool`, `cli_res_end`); message and hint builders | `wr_`, `cli_res_`, `cli_msg_` |
| `errors` | ids `CLI_ERR_*`, `cli_err_name/number/exit`, `cli_fail`, `cli_fail_help`, `cli_warn`, `cli_not_implemented` | `cli_err_`, `cli_fail` |
| `model` | `CliCmd`, `CliOpt`, `CliCtx` records, the tables, `cli_cmd_add`, `cli_cmd_tail`, `cli_opt_add`, `cli_opt_range`, handler access (`cli_flag`, `cli_seen`, `cli_count`, `cli_text`, `cli_num`, `cli_rep_count`, `cli_rep_text`, `cli_pos_count`, `cli_pos_at`, `cli_app_count`, `cli_app_at`) | `cli_` |
| `values` | `cli_parse_u64`, `cli_parse_bool`, `cli_enum_index`, `cli_enum_text`, `cli_edit_distance`, `cli_parse_duration`, `cli_parse_size` | `cli_` |
| `parse` | `cli_args_set`, `cli_prescan`, `cli_parse`, suggestions | `cli_` |
| `usage` | `cli_help(cmd)` | `cli_help` |
| `config` | `cli_globals_register`, `cfg_*` layers, `cli_resolve` | `cfg_`, `cli_` |
| `inputs` | `cli_input_gate`, `cli_file_size` | `cli_` |

## Conventions

* One command line per process: the tables are static (192 commands, 640 options, 256 arguments).
* Handlers have the type `$fn(&CliCtx) -> int64` and return the exit status. A diagnostic is printed by `cli_fail` (which returns the exit status of its id), never by hand.
* Option kinds `OPT_FLAG`, `OPT_COUNT`, `OPT_STR`, `OPT_U64` (range through `cli_opt_range`, `OPTF_AUTO` accepts `auto`), `OPT_ENUM` (the `meta` text is the `|` list); flags `OPTF_REPEAT`, `OPTF_REQUIRED`. Long names are stored without the dashes.
* Command rows are named by their full words (`vbf inspect`); groups `GRP_PURE` (needs a subcommand), `GRP_MIXED` (subcommands or a positional, as `vetra seal <artifact>`), `GRP_LEAF`.
* Parsing: global flags and the flags of the resolved command can appear anywhere after the command words; `--key=value`, `--key value`, `-k value`, `-kvalue`, `-qv`, `--` (rest are APP_ARGS, `cli_app_at`). A flag given twice is an error except `OPT_COUNT` and `OPTF_REPEAT`. Unknown flags and commands are exit 2 with a distance suggestion.
* Resolution order (`config`, doc 5.1): flags and `--config key=value`, then `VETRA_*`, then `<workspace dir>/.vetra/config.yml`, then `$VETRA_HOME/config.yml` (or `$HOME/.vetra`), then the code defaults. `NO_COLOR` and `CLICOLOR_FORCE` apply when `--color` is absent.
* Output (doc 5.2): results are `key: value` lines or, with `--json`, one `{"kind":"result","command":...}` line on standard output; diagnostics are `[E9230 ERR_CLI_BAD_FLAG] message` plus an optional `  help:` line on standard error, or with `--json` one `{"kind":"diagnostic","code","name","severity","message","help","exit"}` line on standard output. A registry-less id (`ERR_CLI_NOT_IMPLEMENTED`) prints its name as the code.
* Exit statuses: ids map as in `errors.vtra`; 64 to 78 are never produced except 65 (`CLI_ERR_REJECTED`), 66 (`CLI_ERR_CONTAINER_UNREADABLE`).
