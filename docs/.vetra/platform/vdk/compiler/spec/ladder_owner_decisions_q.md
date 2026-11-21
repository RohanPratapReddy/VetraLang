# Language level 15: decisions for the owner

Same policy as `ladder_owner_decisions_o.md`.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| `OQ-01` | Extend or fork the level 7 generics | extend: the same pass, the same mangling, the same limits; only the level floor of its guard moves, behind the std profile and its own feature | a second expander for the lowest level | `levels` `lv_on_seven` |
| `OQ-02` | Keep the old suffixed names of the std families | not in this change: the stamped families are untouched; the demonstration shows the template form | generate aliases `c_qsort_u8` for the instances | `level_fifteen_low_generics.md` 5 |
| `OQ-03` | Explicit instantiation | at call sites only (`name[args](...)`); a free standing instantiation statement is a follow-up | `$inst: name[args];` now | same |
| `OQ-04` | Bounds on the type parameter | none (level 8 `traits`); a template is checked when it is instantiated | a built in `Integer` bound | `level_seven_generics.md` 5 |
