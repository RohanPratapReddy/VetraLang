# Language level 8: decisions for the owner

Same policy as `ladder_owner_decisions_i.md`: every row names a default that is already implemented; changing a default is a one-line edit in the named place.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| OJ-01 | Which level number | 8, features `F8.01` .. `F8.03` (bits 50 to 52); the row "8 and above" of `language_ladder.md` becomes "9 and above" | none | `language_ladder.md` 2 |
| OJ-02 | Receiver spelling | explicit first parameter `Self self` / `&Self self` (the level 2 method rule, so `x.m()` needs no new call path) | the conventions' receiver-less methods through `$cslf` (R3-1) | `trait_expander` |
| OJ-03 | Lambda spelling | `\|T x\| -> R expr` with a required result type | `$lambda(x): expr` of the conventions (needs a type pass to infer the types; the token pass cannot) | `closure_expander` `cx_lambda` |
| OJ-04 | Closure type spelling | `fn(A) -> R`, a struct `{code, env}` | reuse `$fn(A) -> R` (a bare pointer cannot carry an environment) | `closure_expander` `cx_type_index` |
| OJ-05 | Dispatch | static: an impl is a set of overloads, a bound is checked per instance | vtables for `dyn Trait` (deferred) | `trait_expander`, `generic_table` `gt_check_bounds` |
| OJ-06 | Capture | by reference only, environment in the frame (non-escaping) | by value or move for escaping closures | `closure_expander` |
| OJ-07 | Bounds on struct templates | allowed (`$struct: Holder[T: Get]`), checked at instantiation | rejected until the struct has methods | `generic_table` `gt_params` |
| OJ-08 | Limits | 64 traits, 16 methods, 512 impls, 256 closure types, 1024 closures, 32 captures | larger tables | `constants.tbl` section traits |
