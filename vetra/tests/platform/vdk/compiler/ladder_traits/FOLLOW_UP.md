# Follow-up of language level 8 (traits, methods and closures)

## Edits of earlier test files made by this change (the first unavailable level is 9)

| File | Edit |
| :--- | :--- |
| `ladder_options/run.sh` | `usage lang_four ... --lang 9`; `usage lang_last_value_wins_and_is_bad ... --lang 9`; `usage feat_other_family ... --feat F9.01`; `p4.vtra` is `$lang: 9;` |
| `ladder_options/selftest.sh` | the wrapper that drops `--lang 9` (two lines) |
| `ladder_levels/cases/level/reject_pragma_level_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available_even_with_option_two.vtra`, `level_selection_three/reject_pragma_four_is_not_available.vtra` | `$lang: 9;` |

## Not built

See `platform/vdk/compiler/spec/level_eight_traits.md` section 5: dynamic dispatch (`dyn Trait`, vtables), supertraits, generic traits, blanket and generic impls, associated constants and types, static trait functions, impls for generic instances and non-name types, receiver-less `$cslf` methods, `$derive`; escaping closures and a check that closures do not outlive their frame, closure struct fields called as `s.cb(x)`, nested closures, statement-body lambdas and the `$lambda` spelling, inference of closure result types, parameter types and untyped captured locals, `fn` values of named functions, `$match` bindings as captures; closure expressions as arguments of generic calls without explicit arguments (`generic.infer`).
