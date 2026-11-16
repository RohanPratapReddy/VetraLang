# Language level 9: decisions for the owner

Same policy as `ladder_owner_decisions_j.md`: every row names a default that is already implemented; changing a default is a one-line edit in the named place.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| OK-01 | Which level number | 9, features `F9.01`, `F9.02` (bits 53, 54); the row "9 and above" of `language_ladder.md` becomes "10 and above" | none | `language_ladder.md` 2 |
| OK-02 | Spelling | `$async $fn:"f"(...) -> R` and prefix `$await x` as in the conventions; `$await` limited to statement forms | `$await` in any expression (needs expression splitting into temporaries) | `async_expander` `ay_await` |
| OK-03 | Future protocol | `poll(&F) -> int64` (0 pending, 1 ready) plus `take(&F) -> R`; static dispatch through overloads | an enum `Poll[T]` with a waker argument | `async_expander` `ay_function` |
| OK-04 | Where the state lives | one generated struct per async function, all `$var` locals saved (no liveness analysis) | save only locals live across an await | `async_expander` `ay_collect` |
| OK-05 | Spawn and join | library functions over the poll protocol, not keywords | `$spawn` keyword hooks into an executor | `ladder_async/cases` |
| OK-06 | Where the lowering runs | before the trait and generic expanders, so async code may use traits, generics and closures | after them | `driver` `dr_ladder_lex` |
