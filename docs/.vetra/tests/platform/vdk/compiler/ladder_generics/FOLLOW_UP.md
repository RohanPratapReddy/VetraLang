# Follow-up of language level 7 (generics)

## Edits of earlier test files made by this change (the first unavailable level is 8)

| File | Edit |
| :--- | :--- |
| `ladder_options/run.sh` | `usage lang_four ... --lang 8`; `usage lang_last_value_wins_and_is_bad ... --lang 8`; `usage feat_other_family ... --feat F8.01`; `p4.vtra` is `$lang: 8;` |
| `ladder_options/selftest.sh` | the wrapper that drops `--lang 8` (two lines) |
| `ladder_levels/cases/level/reject_pragma_level_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available_even_with_option_two.vtra`, `level_selection_three/reject_pragma_four_is_not_available.vtra` | `$lang: 8;` |

## Not built

See `platform/vdk/compiler/spec/level_seven_generics.md` section 7: bounds (`[T: Trait]`, `$where`, `$requires`: the traits come with the traits rung), defaults of parameters, partial explicit arguments and `_`, method syntax on generic functions (`v.push(x)` finds no template), generic `$type` aliases, `$cls`, `$trait`, `$impl`, `$async`, variadics, `$spec`, higher-kinded parameters, lifetimes; inference from anything but literals, typed locals and parameters, `&name`, casts and instances of generic types (field accesses, calls of other functions, arithmetic are "cannot infer"); `$var: x <- e;` does not record a type for later inference; `Option` and `Result` are ordinary generic enums written by the program (the `@lang` prelude marker is dropped on instances, so the plain `Some(x)` spelling and `?` wait for a library type); the checks of a template body happen per instance (an unused template is never checked); constant arguments are compared as tokens (`4` and a `$const` that equals 4 are two instances).
