# Hookup needs of wave one, part B (media_predict, wide_units, harness tests)

Status: the packages are importable by path now (`$vvm::compression::media_predict`, `$vvm::compression::wide_units`); the items below are what the shared files should still carry.

1. Facade exports (`compression/vpi.vtra`, owned by part A; there was no root facade file when part B finished): add `$pub $module: media_predict;` and `$pub $module: wide_units;` to its module list and describe them in its header comment. Nothing else is needed for imports.
2. Registry ids: none. `wide_units` emits ordinary codec 3 (rank_pack) frames; `media_predict` is not a codec.
3. Errors: none. Only existing `ERR_CMP_*` names are used (BAD_PARAMS, DST_TOO_SMALL, OUTPUT_LIMIT, BAD_FRAME, CHECKSUM_MISMATCH, OUT_OF_RANGE), so the band E8380..E8399 and `err.vrg` are unchanged.
4. Neural filter table (open, needs a frame format decision): media filters have ids `MP_FILTER_BASE + kind` = 65..71 (block 64..95 reserved) and need a 16 byte parameter record (`mp_spec_pack`) which does not fit the one byte filter argument of the neural frame. To use them as neural filters, the frame needs a params field (or a parameter side table) and `cmp_nf_valid/apply/invert` must dispatch ids 65..71 to `mp_apply/mp_restore`. Not done in part B (the filter table is a shared file).
5. `run.sh` lines (applied): `tests/platform/vvm/compression/run.sh` runs the sub-suites `media_predict`, `wide_units`, `harness` (each has its own `run.sh`) when no case names are given. `harness/cross_host_determinism.sh` and `harness/perf_report.sh` are documented tools outside the gate.
6. `build_registry.sh -w` and `error_registry_check` were run last and are clean (0 violations). `compression/GAPS.md` and `INTERFACES.md` (base) were not edited; per package GAPS and INTERFACES are in `media_predict/`, `wide_units/`, `harness/` beside this file.

## Closed in the gap closure round (2026-11-21, fifth)

Item 4 (neural filter table) is closed: the media filter ids 65..71 and the plane filter ids 4..9 are codec 56 filter ids through a frame extension (`base/neural/filter_ext.vtra`, design `docs/platform/vvm/43` section 1); `cmp_neural_encode_ext` takes the 16 byte record and the coefficients, `cmp_decode` dispatches every id, in place restore and the LPC search exist in `media_predict`. Items 1 to 3, 5 and 6 are unchanged.
