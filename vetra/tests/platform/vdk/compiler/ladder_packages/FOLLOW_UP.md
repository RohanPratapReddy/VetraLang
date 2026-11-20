# Follow-up of language level 5 (directory packages)

## Edits of earlier test files that level 5 makes stale (not applied; the full runner shows these 9 failures and no other)

`LV_MAX` is now 5, so `5` is no longer the first unavailable level; every expectation that uses `5` as the unavailable level moves to `6`:

| File | Edit |
| :--- | :--- |
| `ladder_options/run.sh` | line 71 `usage lang_four ... --lang 5` becomes `--lang 6`; line 86 `usage feat_other_family ... --feat F5.01` becomes `--feat F6.01`; line 259 (`p4.vtra`, used by the three `pragma_four_*` rejects) `$lang: 5;` becomes `$lang: 6;` |
| `ladder_options/selftest.sh` | the wrapper that drops `--lang 5` drops `--lang 6` (check) |
| `ladder_levels/cases/level/reject_pragma_level_not_available.vtra` | `$lang: 6;` |
| `ladder_levels/cases/level_selection_two/reject_pragma_four_is_not_available.vtra`, `..._even_with_option_two.vtra` | `$lang: 6;` |
| `ladder_levels/cases/level_selection_three/reject_pragma_four_is_not_available.vtra` | `$lang: 6;` |

`tests/platform/vdk/compiler/tools` (`lint_names/real_tree_is_clean`, `real_tree_prints_nothing`) fails only because of four banned-word lines in `std/science/electrical_powersystems/` (another change in flight); the layer ladder_packages adds none.

## Not built (from `platform/vdk/compiler/spec/level_five_packages.md` section 4)

orphan and outside-source-root warnings; `ERR_PKG_VPI_ROOT_NESTED_MANIFEST` and the manifest name check of `ERR_PKG_VPI_HEADER_MISMATCH`; `$pkg_init` and `ERR_PKG_VPI_INIT_CYCLE`; `$pub(pkg)`, `$pub(super)` and the `ERR_MOD_501` leak check; `ERR_MOD_001` for facade declarations that need a child; `src/lib.vtra` beside `src/vpi.vtra`; `$lazy`; interface and tree hashes; a warning facility with `--deny warnings`; numeric ids of the `ERR_PKG_VPI_*` family (PENDING in the conventions).
