# Follow-up of language level 13 (the std profile for floats)

## Edits of earlier test files made by the change of levels 13 to 15 (the first unavailable level is 16)

| File | Edit |
| :--- | :--- |
| `ladder_options/run.sh` | `usage lang_four ... --lang 16`; `usage lang_last_value_wins_and_is_bad ... --lang 16`; `usage feat_other_family ... --feat F16.01`; `p4.vtra` is `$lang: 16;`; new lines for `--profile`, `F13.02`, `F14.01`, `F15.01` and the invalid `F14.02` and `F15.02` |
| `ladder_options/selftest.sh` | the wrapper that drops `--lang 16` (two lines) |
| `ladder_levels/cases/level/reject_pragma_level_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available_even_with_option_two.vtra`, `level_selection_three/reject_pragma_four_is_not_available.vtra` | `$lang: 16;` |

## Not built

See `platform/vdk/compiler/spec/level_thirteen_float_constants.md` section 5.
