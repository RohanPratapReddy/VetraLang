# vdk_pipeline: interfaces and conventions

Facade `../vdk_pipeline.vtra`, parts in this folder. Import: `$import: $vdk::vdk_pipeline;` with `--root vdk=<vetra>/platform/vdk/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| constant tables of records | one `$switch` function per table returning a bar separated row, a count function, lookups by loop; fields read with `vdk_field` | constant arrays of str rows (compiler request in `tests/tools/compiler_requests.table`) |
| `Result[T, Error]` | `int64` status, 0 success, else the registry number (or the negative `VDK_ERR_NOT_IMPLEMENTED`), with out parameters | payload enums and generics |
| argument vectors | one line of space separated tokens (no quoting); records hold offsets into the line | a list of str and str fields in records |

## Exports

`steps`: `vdk_step_count vdk_step_row vdk_step_find vdk_steps_for vdk_mode_count vdk_mode_row`.
`targets`: `VdkTriple`, `vdk_target_count vdk_target_row vdk_target_find vdk_target_known vdk_target_page_bytes vdk_target_gate_ns vdk_target_seed vdk_triple_parse vdk_target_check vdk_target_seed_check`.
`options`: `vdk_emit_kind_count vdk_emit_kind_row vdk_emit_kind_find vdk_emit_check vdk_codegen_check vdk_print_key_known vdk_lang_row_count vdk_lang_row vdk_lang_select`.
`driver`: `VdkJob`, `vdk_job_init vdk_job_parse vdk_job_check vdk_front_end_run vdk_back_end_run vdk_bytecode_generate`; the three run functions validate the job and answer `VDK_ERR_NOT_IMPLEMENTED`.
