# Follow-up of language level 10 (state machines)

## Edits of earlier test files made by this change (the first unavailable level is 11)

| File | Edit |
| :--- | :--- |
| `ladder_options/run.sh` | `usage lang_four ... --lang 11`; `usage lang_last_value_wins_and_is_bad ... --lang 11`; `usage feat_other_family ... --feat F11.01`; `p4.vtra` is `$lang: 11;` |
| `ladder_options/selftest.sh` | the wrapper that drops `--lang 11` (two lines) |
| `ladder_levels/cases/level/reject_pragma_level_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available_even_with_option_two.vtra`, `level_selection_three/reject_pragma_four_is_not_available.vtra` | `$lang: 11;` |

## Not built

See `platform/vdk/compiler/spec/level_ten_machines.md` section 4.
