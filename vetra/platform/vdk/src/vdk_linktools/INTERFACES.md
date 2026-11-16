# vdk_linktools: interfaces and conventions

Facade `../vdk_linktools.vtra`, parts in this folder. Import: `$import: $vdk::vdk_linktools;` with `--root vdk=<vetra>/platform/vdk/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| constant tables of records | one `$switch` function per table returning a bar separated row, a count function, lookups by loop; fields read with `vdk_field` | constant arrays of str rows (compiler request in `tests/tools/compiler_requests.table`) |
| `Result[T, Error]` | `int64` status, 0 success, else the registry number (or the negative `VDK_ERR_NOT_IMPLEMENTED`), with out parameters | payload enums and generics |
| argument vectors | one line of space separated tokens (no quoting); records hold offsets into the line | a list of str and str fields in records |

## Exports

`formats`: `vdk_format_count vdk_format_row vdk_format_find vdk_format_status vdk_format_creatable vdk_format_implemented_count`.
`imagetools`: `vdk_imgtool_count vdk_imgtool_row vdk_imgtool_find vdk_imgtool_platform vdk_imgtool_arity_ok vdk_imgtool_exit_meaning vdk_caps_list_ok vdk_image_run`.
`linker`: `VdkLink`, `vdk_link_parse vdk_link_check vdk_link_run vdk_link_section_rank vdk_link_section_perm vdk_link_page_align vdk_reloc_count vdk_reloc_row vdk_reloc_number vdk_link_duty_count vdk_link_duty_row`; `vdk_link_run` answers `VDK_ERR_NOT_IMPLEMENTED` after the argument check.
