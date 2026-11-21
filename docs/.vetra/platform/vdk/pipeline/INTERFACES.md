# vdk_pipeline: interfaces and conventions

Facade `../pipeline.vtra`, parts in this folder. Import: `$import: $vdk::pipeline;` with `--root vdk=<vetra>/platform/vdk --root sc=<vetra>/std/core` (add `--root bt=<vetra>/platform/vdk/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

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

## `cachekey`

Hash inputs of directory packages as data, no digest computed (modules document section 10.7). Tree hash: `vdk_tree_path_ok vdk_tree_check vdk_tree_count vdk_tree_facades vdk_tree_input_len vdk_bytes_cmp` over `path|file_hash` lines (bytewise sorted, unique, relative `/` paths; `vpi.vtra` is an ordinary entry). Interface hash: `vdk_iface_inputs vdk_iface_input_child` (re-exported children in `$module` declaration order). Build-rule cache key: `vdk_cachekey_pk_count vdk_cachekey_pk_inputs` (every `vpi.vtra` of the import closure, bytewise order). Test: `tests/platform/vdk/package_facades_vectors`.

## `chain` (the compiler chain driver, package `chain/`, root program `build_main.vtra`)

`.vtra` units -> front end convert -> VBF listing -> lowering through the dictionary rows -> x86_64 ELF, in one process. `chain/` is a directory package that the facade does not re-export (it carries the front end and lowering state; roots `vdk fe vbf sc bt`); import it from a unit in this folder as `$import: ./chain;`.

| Item | Contents |
| :-- | :-- |
| `errors` | `ERR_PIPE_FRONT_END_REFUSED` 9350 (message `vdk_pipe_msg[0..vdk_pipe_st[2])`, line `vdk_pipe_st[1]`), `ERR_PIPE_INPUT_MALFORMED` 9351; lowering failures keep E9344 to E9349 (text in `lw_emsg`) |
| `build` | `vdk_pipeline_build(stream, cat, tab, bind) -> int64` (stream: units for `cv_convert_stream`, the program last; cat `catalog.table`; tab `dictionary.table`; bind the bindings text of `bind.awk`), `vdk_pipeline_image_size`, `vdk_pipeline_image_part(k)` (0 header, 1 padded data, 2 code) |
| `build_main.vtra` | command line driver: stdin `PB cat tab bind stream` header and bytes, stdout the ELF, stderr `err CODE LINE MESSAGE`, status 1 |

Scripts: `vdk_pipeline_build.sh [-t TARGET] SOURCE OUTPUT` (flat import closure by `frontend/units/resolve.sh`, bindings by `bind.awk`, exit 0, 1 front end refusal, 2 lowering or driver failure); `vdk_pipeline_census.sh` (which files of the compiler, front end and VBF sources the chain compiles; run and compare with the bootstrap compiler where a file has a `main`); `vdk_pipeline_blockers.sh SOURCE` (every refused function, by stubbing the refused ones one by one). Tests: `tests/platform/vdk/pipeline/run.sh`.

## `transport` (not in the facade; roots vdk vbf sc cr)

`transport.vtra`: `vdk_pipeline_send`, `vdk_pipeline_receive`, `vdk_pipeline_result` on byte buffers (length prefixed messages: job, manifest, frames); `transport_main.vtra`: driver over standard input and output (`PT send ...` / `PT receive ...` header line). Design: `docs/platform/vbf/28-transport-over-the-value-container.md`. Tests: `tests/platform/vbf/run.sh` (`transport_cli.sh`).
