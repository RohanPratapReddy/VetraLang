# Language level 11: decisions for the owner

Same policy as `ladder_owner_decisions_l.md`: every row names a default that is already implemented; changing a default is a one-line edit in the named place.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| OM-01 | Level split | level 11 = callable values and object and class references (two features, bits 56 and 57); level 12 = packs, splat, lockstep, pop, untyped `$var` | one level | `language_ladder.md` 2 |
| OM-02 | Lowering target of `$callable` | the function pointer of level 1 (`&name`, indirect call); no environment, so only named functions | a pair (address, environment) for closures | `callable_expander` `cb_callable` |
| OM-03 | Class descriptor | one 8 byte `$buf` per class (`ins__Name`), type `ptr` | constant data with the class name and size | `callable_expander` `cb_blobs` |
| OM-04 | Object reference | `&Struct` as a type, `&name` as a value (the L1 pointer to record) | a distinct reference type | `callable_expander` `cb_obj` |
| OM-05 | Signature of a bare `$callable` | argument count from the calls in the function, all `float64` (the `$var` default of 30.3) | integer default | `callable_expander` `cb_sig` |
| OM-06 | Where the lowering runs | before the machine, async, trait and generic expanders | after them | `driver` `dr_ladder_lex` |
