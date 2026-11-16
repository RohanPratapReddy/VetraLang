# vdk_workflow: interfaces and conventions

Facade `../vdk_workflow.vtra`, parts in this folder. Import: `$import: $vdk::vdk_workflow;` with `--root vdk=<vetra>/platform/vdk/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| constant tables of records | one `$switch` function per table returning a bar separated row, a count function, lookups by loop; fields read with `vdk_field` | constant arrays of str rows (compiler request in `tests/tools/compiler_requests.table`) |
| `Result[T, Error]` | `int64` status, 0 success, else the registry number (or the negative `VDK_ERR_NOT_IMPLEMENTED`), with out parameters | payload enums and generics |
| argument vectors | one line of space separated tokens (no quoting); records hold offsets into the line | a list of str and str fields in records |

## Exports

`flow`: `vdk_flow_count vdk_flow_row vdk_flow_find vdk_flow_next vdk_vmpath_count vdk_vmpath_row vdk_boot_count vdk_boot_row vdk_boot_find`.
`templates`: `vdk_template_count vdk_template_row vdk_template_find vdk_template_files vdk_template_runnable vdk_name_check vdk_new_options_check`.
`color`: `VDK_COLOR_*`, `vdk_color_resolve vdk_watch_debounce_ms vdk_interrupt_exit vdk_progress_enabled`.
`editor`: `vdk_editor_count vdk_editor_row vdk_editor_find vdk_editor_defined vdk_lsp_command vdk_lsp_tag vdk_gap_count vdk_gap_row`.
