# Cli args module: interfaces and conventions

Facade `../cli_args.vtra`, parts here. Import `$import: $sc::cli_args;` or `$stdlib::cli_args`. Level 1, no allocation, storage is the caller's.

| Spelling in the document | Spelling here |
| :--- | :--- |
| `str[]` argument list | one text, arguments separated by a zero byte (`cli_argc`, `cli_argv_at`) |
| `Result[T, CliArgsError]` | status `int64`, 0 success, else `CLI_E_*` |
| `ArgumentParser`, `add_argument` | `CliParser`, `CliArg` table, `cli_add_argument` |
| `Namespace` | `CliSlot` table (one per argument) plus `CliVal` pool for lists |
| `parse_args`, `parse_known_args` | `cli_parse(..., known, ...)` |
| `format_usage`, `format_help`, `error` | `cli_format_usage`, `cli_format_help`, `cli_format_error` |
| `getopt`, `gnu_getopt` | `cli_getopt(..., gnu, ...)` |
| `ARG_*` types | `CLI_T_*`; actions `CLI_A_*`; nargs `CLI_N_*` |

Detail of each signature: header comment of its part.

`numbers` (level 6): `cli_parse_float`, `cli_float_to_scaled`, `cli_float_value`; `CLI_T_FLOAT` is accepted by add_argument and optparse checks.

Wave 1d parts (docs in GAPS.md): `file_type` (`cli_file_type_open(path, mode, &IoFile)`), `argument_files` (`cli_expand_argument_files(argv, prefix_chars, out, &n)`), `subcommands` (`cli_add_subparsers`, `cli_subcommand_name`, `cli_subcommand_rest`, `cli_subcommand_index`), `intermixed` (`cli_parse_intermixed`), `registry` (`cli_register`, `cli_registry_get`, `cli_resolve_action`), `groups` (`cli_group_nest_check`), `exit_process` (`cli_exit_status`, `cli_exit_process`), `color` (`cli_color_decide`, `cli_color_help`, `cli_color_help_text`). `CliResult` gained `sub_arg` and `sub_at` (the subcommand position, -1 none).
