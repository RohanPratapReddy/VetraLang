# vgr_gradient_store: interfaces and conventions

The hot path store (`.vgsh`) and the cold path store (`.vgsc`) of the derivative catalog. Format specification: [`docs/adv-math-calc/calculus/grad/gradient-stores.md`](../../../../../docs/adv-math-calc/calculus/grad/gradient-stores.md) (byte layouts, tiering rules, hostile input rules, error band). Facade `vpi.vtra` (directory package of nested modules, level 8). Import `$import: $ps::vgr_gradient_store;` with roots `ps=<vetra>/platform sc=<vetra>/std/core stdlib=<vetra>/std/core vvm=<vetra>/platform/vvm bt=<vetra>/platform/vdk/lib cr=<vetra>/std/crypto`.

Stores only: no autograd, no gradient shadow tree, no rule compilation, no regex matching. The engines (autograd-engine.md, gradient-shadow-tree-engine.md) read through this API.

## Conventions

* Statuses are `int64`: 0 success, else `ERR_GS_*` (band `E12560..E12579`, registered in `platform/vre/registry/err.vrg`); frame statuses `ERR_CMP_*` are folded into `ERR_GS_SECTION_CHECK` at the open and group load boundary.
* Nothing allocates: every function takes slices (caller owned) and writes through out parameters. Mounts borrow the image bytes.
* An image is a header (128 bytes), a section table and sections; every section but the grid blob is one sealed compression frame (CRC32C) whose payload is 64 (hot) or 4096 (cold) byte aligned. Cell text lives in the row group grid (128 rows per group frame, `raw` or `zstd`).
* Row `r` of an entry row is its catalog ordinal in both stores. Cold rows continue with the `@domain` rows and the `@set` rows in source order.
* The module order of `mount/vpi.vtra` (verify before open) is the one the compile order of the compression facade accepts; keep it.
* Scratch: group reads need a scratch slice of 1,049,088 bytes for packed groups; `gs_set_cache` gives a mount a decode cache of one packed group so repeated reads of one group decode it once (reads then answer `src` 2).
* Not reentrant: `tiering/migrate` keeps three 1 MiB module scratch buffers.

## Modules and names

`layout` (`codes`, `bytes`, `columns`, `header`, `writer`): `ERR_GS_*`, `GS_*` constants, `gs_get_byte/half/word/quad`, `gs_put_*`, `gs_frame_start`, `gs_popcount`, `gs_checksum`, `gs_fnv_update`, `gs_bounded`, `gs_copy`, `gs_same`, `gs_zero`, `gs_is_zero`, `gs_header_line_ok`, `gs_col_in`, `gs_col_slot`, `GsHeader`, `gs_header_put`, `gs_header_get`, `gs_table_put`, `gs_table_get`, `GsImgW`, `gs_img_begin`, `gs_img_frame_begin`, `gs_img_frame_end`, `gs_img_seal`, `gs_img_blob_begin`, `gs_img_blob_put`, `gs_img_blob_end`, `gs_img_finish`.
`csv` (`scan`, `stage`): `gs_scan_row`, `gs_cell_decode`, `gs_cell_needs_quote`, `GsStage`, `gs_stage_count_rows`, `gs_stage_build`, `gs_stage_get`, `gs_stage_class`.
`grid` (`group`, `directory`): `gs_group_build`, `gs_group_pack`, `gs_group_load`, `gs_group_cell`, `gs_group_register_codecs`, `GsGroupView`, `gs_dir_set`, `gs_dir_field`, `gs_dir_check`, `gs_dir_index`.
`tables` (`text`, `sort_rows`, `domain_tables`, `row_records`, `index_tables`, `set_tables`, `tree_tables`): number parse and format (`gs_parse_dec`, `gs_parse_sdec`, `gs_parse_hex`, `gs_fmt_dec`, `gs_fmt_sdec`, `gs_fmt_hex`), string tables (`gs_strtab_*`), the typed builders of every section.
`build` (`grid_blob`, `hot_image`): `GsBuild` (declare `$static:`, about 6 MB), `gs_build_prepare(&GsBuild, src, cells, mem)`, `gs_build_hot`, `gs_build_cold(&GsBuild, dst, pack, &CmpRes)`, `gs_build_size_hint`. `cells` holds rows x 44 words, `mem` holds `gs_work_words(rows_entry)` words.
`mount` (`open`, `verify`): `GsMount`, `gs_open`, `gs_set_cache`, `gs_sec_*`, `gs_verify_sections`, `gs_verify_source`.
`lookup` (`cell`, `by_id`, `iterate`, `formula_cells`): `gs_cell_get`, `gs_cell_copy`, `gs_cell_bytes`, `gs_find_word`, `gs_find_pid`, `gs_row_get`, `gs_find_key`, `gs_key_at`, `gs_head_find`, `gs_head_run`, `gs_head_row_at`, `gs_domain_*`, `gs_scan_pids`, `gs_scan_ordinals`, `gs_shard_get`, `gs_set_get`, `gs_set_text`, `gs_set_pid`, `gs_branch_get`, `gs_branch_name`, `gs_leaf_branch`, `gs_formula_cell`, `gs_formula_tag`, `gs_hot_cell_text`, `gs_hot_domain_text`, `gs_hot_set_text`.
`verify` (`tables`, `pair`): `gs_verify_tables`, `gs_verify_deep`, `gs_verify_pair`, `gs_verify_work_bytes`.
`export` (`csv_rows`): `gs_export_header`, `gs_export_group` (mode 0 source lines, mode 1 cell dump), `gs_export_work_bytes`.
`tiering` (`probe`, `placement`, `policy`, `migrate`): `gs_base_block_name`, `gs_classify_storage`, `gs_mount_device`, `gs_probe_storage`, `gs_class_rule`, `GsPlacement`, `gs_place_sections`, `gs_tier_present`, `gs_core_sizes`, `gs_pressure`, `gs_touch`, `gs_decay`, `gs_decide_level`, `gs_demote_group`, `gs_promote_group`, `gs_hot_seal`, `gs_hot_compact`, `gs_hot_free`, `gs_sweep`.
`tool` (`io_util`, `commands`, `store_tool_main`, `gradient_store.sh`): the command line tool, not part of the facade.

## Tool

`sh platform/vgr_gradient_store/tool/gradient_store.sh build OUTPUT` compiles the tool; `build-stores CSV HOT COLD [raw]` builds both stores from the source. Commands take files as inherited descriptors: `tool build-both < source.csv > hot.vgsh 3> cold.vgsc`; `tool verify 3<hot.vgsh 4<cold.vgsc 5<source.csv`; `tool export-csv 3<cold.vgsc`; `tool dump-cold 3<cold.vgsc`; `tool dump-hot 3<hot.vgsh`; `tool lookup 0x00000000 0x0000008B 3<hot.vgsh`; `tool stats 3<hot.vgsh 4<cold.vgsc`; `tool migrate-check 3<hot.vgsh 4<cold.vgsc`; `tool probe PATH`.

## Tests

`vetra/tests/platform/vgr_gradient_store`: `run.sh` (small fixtures, ten cases, about 30 seconds) and `run_full.sh` (the whole catalog against the awk oracle `oracle/cell_dump.awk`, about 3.5 minutes). Fixtures: `fixtures/mini.csv` and `mini_banks.csv`, regenerated by `fixtures/make_fixtures.sh` from the catalog.

## Derivative metadata, incremental rebuild and atomic save (format version 2)

`meta` (`float_kernel`, `functions`, `lexer`, `pool`, `parser`, `differentiate`, `measure`, `evaluate`, `row`): `gs_mt_row(is_rule, tag, expr, en, deriv, dn, &GsMtRec)` classifies one row (`GsMtRec`: method, jac, n_in, n_out, rule, cost, tier, primary, affects, ops, mem, depth, flags, reason, fd_used, fd_probe, fd_h, fd_v, fd_b); the steps are `gs_mt_lex`, `gs_mt_parse`, `gs_mt_diff`, `gs_mt_rule_missing`, `gs_mt_measure`, `gs_mt_eval_all`, `gs_mt_central`; the kernel `gs_mt_exp ln sqrt cbrt sin cos atan atan_pair pow floor trunc`. Not reentrant: the node pool, token arrays and measure results are module buffers (about 3 MB). Section 25 of the document.
`tables/meta_tables`: `GsMeta` (inside `GsBuild`), `gs_meta_compute`, `gs_meta_branches`, `gs_meta_rows_put`, `gs_meta_numeric_put`, `gs_meta_branch_put`; `gs_work_words` now counts 16 words per row (4 for the packed records).
`lookup/meta_cells`: `GsMetaRow`, `GsMetaNumeric`, `GsMetaBranch`, `gs_meta_row_get`, `gs_meta_numeric_get`, `gs_meta_branch_get`. `verify/meta_check`: `gs_verify_meta` (also run by `gs_verify_tables`).
`build/grid_blob`: `GsReuse`, `gs_build_reuse(&GsBuild, image, dir_off, blob_off, blob_len, colmask, groups, rows)`, `gs_build_reuse_off`, `gs_reuse_try`. `update`: `gs_update_build`, `gs_update_same_source`, `GsUpdateStats`, `gs_diff_rows`, `GsDiff`, `gs_diff_work_words`. `persist`: `gs_save_files`, `gs_save_recover`, the file helpers `gs_fs_*`. Paths are NUL terminated slices.
Tool commands added: `dump-meta`, `build-files`, `update-files`, `recover-files`, `copy-save` (`tool/meta_commands`, `tool/update_commands`). Errors `ERR_GS_META_ABSENT`, `ERR_GS_JOURNAL`, `ERR_GS_SAVE_VERIFY`, `ERR_GS_UPDATE_BASE` (E12580 to E12583).
Tests: `oracle/meta_dump.awk` and `oracle/meta_compare.awk` (the metadata oracle), `check_files.sh` (small fixture: oracle, update, fault injection), cases `store_meta_rows` and `store_update_rebuild`.
