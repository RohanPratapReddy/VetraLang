# Edits of earlier test files that language level 4 makes necessary (not applied)

`LV_MAX` is now 4 and the series `F4.nn` exists. Nine expectations in layers below this one still describe level 4 as unavailable; they were left untouched on the owner order (add category directories only). Edit list:

| File | Edit |
| :--- | :--- |
| `ladder_options/run.sh` | `usage lang_four ... --lang 4` becomes `--lang 5`; `usage feat_other_family ... --feat F4.01` becomes `--feat F5.01`; the file `p4.vtra` (`$lang: 4;`) of the three `pragma_four_*` rejects becomes `$lang: 5;` |
| `ladder_options/selftest.sh` | the wrapper that drops `--lang 4` drops `--lang 5` |
| `ladder_levels/cases/level/reject_pragma_level_not_available.vtra` | `$lang: 5;` |
| `ladder_levels/cases/level_selection_two/reject_pragma_four_is_not_available.vtra`, `..._even_with_option_two.vtra` | `$lang: 5;` (rename `four` to `five`) |
| `ladder_levels/cases/level_selection_three/reject_pragma_four_is_not_available.vtra` | `$lang: 5;` (rename `four` to `five`) |
| `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_F.md` section 4 (OF-13) | once the part lists of `frontend/run.sh`, `ladder_memory_front/run.sh` and the stubs of `aggregate_types/probes/forward_stubs.vtra` may change, the front end hooks can move to their own part |
