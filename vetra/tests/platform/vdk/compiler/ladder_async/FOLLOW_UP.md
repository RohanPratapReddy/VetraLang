# Follow-up of language level 9 (async functions and await)

## Edits of earlier test files made by this change (the first unavailable level is 10)

| File | Edit |
| :--- | :--- |
| `ladder_options/run.sh` | `usage lang_four ... --lang 10`; `usage lang_last_value_wins_and_is_bad ... --lang 10`; `usage feat_other_family ... --feat F10.01`; `p4.vtra` is `$lang: 10;` |
| `ladder_options/selftest.sh` | the wrapper that drops `--lang 10` (two lines) |
| `ladder_levels/cases/level/reject_pragma_level_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available_even_with_option_two.vtra`, `level_selection_three/reject_pragma_four_is_not_available.vtra` | `$lang: 10;` |

## Not built

See `platform/vdk/compiler/spec/level_nine_async.md` section 5: async traits and trait objects, async closures, cancellation (`CancelToken`, `$defer` on drop of a pending future), generic async functions, `$await` inside expressions and inside `$for`, `$switch` and `$match`, `$async` blocks, `$select`, `$handle[T]` and `$spawn` as keywords (the library hooks are ordinary functions), a scheduler or reactor, wakers (the protocol is a plain poll), saved locals declared without a type, name reuse across scopes of one async function, borrows across an await (not checked), recursion through boxed futures.
