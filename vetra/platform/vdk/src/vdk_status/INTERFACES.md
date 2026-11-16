# vdk_status: interfaces and conventions

Facade `../vdk_status.vtra`, parts in this folder. Import: `$import: $vdk::vdk_status;` with `--root vdk=<vetra>/platform/vdk/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| constant tables of records | one `$switch` function per table returning a bar separated row, a count function, lookups by loop; fields read with `vdk_field` | constant arrays of str rows (compiler request in `tests/tools/compiler_requests.table`) |
| `Result[T, Error]` | `int64` status, 0 success, else the registry number (or the negative `VDK_ERR_NOT_IMPLEMENTED`), with out parameters | payload enums and generics |
| argument vectors | one line of space separated tokens (no quoting); records hold offsets into the line | a list of str and str fields in records |

## Exports

`components`: `vdk_comp_count vdk_comp_row vdk_comp_find vdk_comp_status vdk_comp_count_status vdk_comp_implemented`.
`gates`: `vdk_gate_count vdk_gate_row vdk_gate_find vdk_gate_available vdk_gate_cumulative vdk_wave_count vdk_wave_row vdk_wave_find vdk_wave_docs_total`.
`conformance`: `vdk_level_count vdk_level_row vdk_level_find vdk_level_met vdk_level_claim_ok vdk_relcheck_count vdk_relcheck_row vdk_relcheck_pending_count`.
`pending`: `vdk_pending_count vdk_pending_row vdk_pending_find vdk_pending_subject vdk_pending_open`.
