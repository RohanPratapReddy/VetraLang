# vdk_layout: interfaces and conventions

Facade `../vdk_layout.vtra`, parts in this folder. Import: `$import: $vdk::vdk_layout;` with `--root vdk=<vetra>/platform/vdk/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| constant tables of records | one `$switch` function per table returning a bar separated row, a count function, lookups by loop; fields read with `vdk_field` | constant arrays of str rows (compiler request in `tests/tools/compiler_requests.table`) |
| `Result[T, Error]` | `int64` status, 0 success, else the registry number (or the negative `VDK_ERR_NOT_IMPLEMENTED`), with out parameters | payload enums and generics |
| argument vectors | one line of space separated tokens (no quoting); records hold offsets into the line | a list of str and str fields in records |

## Exports

`text`: `vdk_str_eq vdk_starts_with vdk_field vdk_field_is vdk_item_in vdk_parse_dec vdk_next_token`.
`errors`: `VDK_OK`, `VDK_ERR_NOT_IMPLEMENTED`, the `ERR_CLI_*` and `ERR_COMP_*` constants used by the six modules, `vdk_error_name vdk_error_number vdk_error_exit`.
`semver`: `VdkSemver`, `vdk_semver_parse vdk_semver_compare vdk_semver_bump vdk_bump_kind`, `VDK_BUMP_*`.
`release`: `VdkRelease`, `vdk_release_key_count vdk_release_key vdk_release_key_index vdk_release_key_required vdk_release_parse vdk_release_value vdk_release_validate`.
`directories`: `vdk_layout_count vdk_layout_row vdk_layout_find vdk_layout_immutable vdk_layout_required vdk_state_count vdk_state_row`.
`home`: `vdk_home_resolve vdk_home_from_exe vdk_host_count vdk_host_row vdk_host_find vdk_exe_name`, `VDK_HOME_*`.
`compat`: `vdk_runtime_accepts vdk_release_aligned vdk_edition_in_window vdk_lang_level_max vdk_lang_level_ok vdk_source_needs`.

## `vpi_errors`

`ERR_PKG_VPI_*` (9 errors, local values -101 to -109) and `WARN_PKG_VPI_*` (3 warnings, -201 to -203) as constants, plus `vdk_pkdiag_count vdk_pkdiag_row vdk_pkdiag_find vdk_pkdiag_name vdk_pkdiag_severity vdk_pkdiag_exit vdk_pkdiag_publish_id`. Rows `name|severity|local value|note printed`. Fatal ids exit 3; warnings exit 0 unless denied; `vetra pkg publish` reports the whole family as `ERR_PKG_016`. Registry ordinals are pending: the names are the contract and the negative local values never collide with registry numbers. `vdk_error_name` and `vdk_error_number` are unchanged (they know the registered statuses only).
