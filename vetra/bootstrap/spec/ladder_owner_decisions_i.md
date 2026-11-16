# Language level 7: decisions for the owner

Same policy as `ladder_owner_decisions_h.md`: every row names a default that is already implemented; changing a default is a one-line edit in the named place.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| OI-01 | Which level number | 7, features `F7.01` .. `F7.03` (bits 47 to 49); the placeholder row "7 and above" of `language_ladder.md` becomes "8 and above" | none | `language_ladder.md` 2 |
| OI-02 | Where monomorphization runs | on the token stream before parsing (instances are copies of template tokens), so no front or back end part changes | template ASTs and an instance worklist inside attribution (the design of the full compiler) | `generic_expander` |
| OI-03 | Bounds `[T: Trait]` | rejected (`generic.constraint`); the traits do not exist yet and ignoring a bound would accept programs the full compiler rejects | parse and ignore | `generic_table` `gt_params` |
| OI-04 | Constant parameters | `N: usize` with any integer type name; the argument is an integer token or a name, compared as tokens | evaluated `$const` expressions (needs the constant evaluator on tokens) | `generic_table` |
| OI-05 | Inference | simple cases only (literals, typed locals and parameters, `&name`, casts, instances); everything else is "cannot infer" | a type pass over expressions before parsing (the full compiler) | `generic_expander` `gx_expr_type` |
| OI-06 | `Option` and `Result` | ordinary generic enums of the program; variant paths spelled with the instance | built-in prelude with plain `Some(x)` and `?` | `level_seven_generics.md` 3 |
| OI-07 | Instance names | `Name__args` with the word map of `gen.mangle`, hash suffix beyond 44 bytes | `_V<len>...` of the object format (`docs`) at the object back end | `generic_table` `gt_mangle` |
| OI-08 | Limits | depth 64, 2048 instances, 8 parameters, 256 templates | larger tables | `constants.tbl` section generics |
