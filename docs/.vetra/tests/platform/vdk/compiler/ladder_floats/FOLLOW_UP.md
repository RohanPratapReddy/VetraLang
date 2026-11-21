# Follow-up of language level 6 (floating-point numbers)

## Edits of earlier test files made by this change (the first unavailable level is 7)

| File | Edit |
| :--- | :--- |
| `ladder_options/run.sh` | `usage lang_four ... --lang 7`; `usage feat_other_family ... --feat F7.01`; `p4.vtra` is `$lang: 7;` |
| `ladder_options/selftest.sh` | the wrapper that drops `--lang 7` (two lines) |
| `ladder_levels/cases/level/reject_pragma_level_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available_even_with_option_two.vtra`, `level_selection_three/reject_pragma_four_is_not_available.vtra` | `$lang: 7;` |
| `ladder_secrets/allow_four.list`, `ladder_packages/allow_five.list` | the four rows for the pragma cases above are removed (the cases now reject identically at every level); a full, not sampled, run of `unchanged_four.sh` and `unchanged_five.sh` needed that |

## Not built

See `platform/vdk/compiler/spec/level_six_floats.md` section 6: aliases `float` and `double`, wider and narrower float types, `%` and `//` over floats, `**`, `/=`, float `$const` and `$static` and folding, literals beyond 53 bits of mantissa or a decimal exponent beyond 22, hexadecimal float literals, `inf` and `nan` constants, `fma` and the rounding functions, System V `xmm` argument passing, float conditions, the float32 literal double rounding in rare ties.
