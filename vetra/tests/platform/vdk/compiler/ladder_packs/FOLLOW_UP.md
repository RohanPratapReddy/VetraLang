# Follow-up of language level 12 (packs and untyped declarations)

## Edits of earlier test files made by the change of levels 11 and 12 (the first unavailable level is 13)

| File | Edit |
| :--- | :--- |
| `ladder_options/run.sh` | `usage lang_four ... --lang 13`; `usage lang_last_value_wins_and_is_bad ... --lang 13`; `usage feat_other_family ... --feat F13.01`; `p4.vtra` is `$lang: 13;` |
| `ladder_options/selftest.sh` | the wrapper that drops `--lang 13` (two lines) |
| `ladder_levels/cases/level/reject_pragma_level_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available_even_with_option_two.vtra`, `level_selection_three/reject_pragma_four_is_not_available.vtra` | `$lang: 13;` |

## Not built

See `platform/vdk/compiler/spec/level_twelve_packs.md` section 5.
