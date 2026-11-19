# vdk_catalog: interfaces and conventions

Facade `../vdk_catalog.vtra`, parts in this folder. Import: `$import: $vdk::vdk_catalog;` with `--root vdk=<vetra>/platform/vdk/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| constant tables of records | one `$switch` function per table returning a bar separated row, a count function, lookups by loop; fields read with `vdk_field` | constant arrays of str rows (compiler request in `tests/tools/compiler_requests.table`) |
| `Result[T, Error]` | `int64` status, 0 success, else the registry number (or the negative `VDK_ERR_NOT_IMPLEMENTED`), with out parameters | payload enums and generics |
| argument vectors | one line of space separated tokens (no quoting); records hold offsets into the line | a list of str and str fields in records |

## Exports

`commands`: `vdk_cmd_count vdk_cmd_row vdk_cmd_find vdk_cmd_group vdk_cmd_status vdk_cmd_in_binary vdk_cmd_ready`.
`subcommands`: `vdk_family_count vdk_family_row vdk_family_find vdk_sub_valid vdk_sub_sync`.
`flags`: `vdk_flag_count vdk_flag_row vdk_flag_find vdk_profile_known vdk_color_mode_known vdk_message_format_known vdk_vmem_tier_parse vdk_threads_parse`, `VDK_SRC_*`.
`arguments`: `VdkArgs`, `vdk_args_init vdk_args_parse vdk_args_value vdk_args_has vdk_args_command vdk_args_sub`; the flag order is `--workspace --profile --target --mcpu --vmem-tier --threads --json --sarif --color --quiet --verbose --very-verbose --cwd --offline --locked --frozen --config --message-format --manifest-path --help --version --`.
`exits`: `vdk_exit_count vdk_exit_row vdk_exit_meaning vdk_exit_group_count vdk_exit_group_row vdk_exit_allowed vdk_exit_combine vdk_list_has_num vdk_registry_family`.
`tools`: `vdk_tool_count vdk_tool_row vdk_tool_find vdk_tool_exit_ok vdk_jdk_count vdk_jdk_row`.

The parser needs `vdk_pipeline::targets` for the `--target` check (imported by `arguments`).

## `pkg_facades`

The command `vetra pkg facades [--to-vpi] [--check] [--path=<dir>]` (vpi.vtra directory packages; the spelling is pending owner confirmation). `facades` is a `pkg` subcommand (asynchronous). `VdkPkgFacades` (`to_pk check path_off path_len`), `vdk_pkgfac_flag_count vdk_pkgfac_flag_row`, `vdk_pkgfac_parse(line, &VdkArgs, &VdkPkgFacades)` reading the tokens behind the subcommand (`ERR_CLI_BAD_FLAG` for an unknown or repeated flag, a missing path or a bare word), `vdk_pkgfac_mode` (`list`, `rewrite`, `verify`, `dry_run`), `vdk_pkgfac_writes` (only the rewrite mode), `vdk_pkgfac_exit` (1 under `--check` when there are findings or a rewrite is needed). Test: `tests/platform/vdk/package_facades_vectors`.
