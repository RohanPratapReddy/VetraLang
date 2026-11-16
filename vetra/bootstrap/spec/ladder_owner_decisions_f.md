# Language level 4: decisions for the owner

Same policy as `ladder_owner_decisions_e.md`: every row names a default that is already implemented in the specification; the owner may override it; changing a default is a one-line edit in the named place.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| OF-01 | Spelling of the attribute and the qualifier | `$const_time` before `$fn`, `$secret` before the type, `$declassify(x)`: the spellings of `docs/conventions` | `@const_time` (the compiler has no `@` attribute form: the token exists only for `@cfg`) | grammar 2, 3 |
| OF-02 | One level or a series | level 4, features `F4.01` .. `F4.03`, feature bits 39 to 41 | the rung joins level 3 as `F3.08` .. | grammar 1 |
| OF-03 | Is the secret mark part of the type | no: a mark on the local slot, the field record and the function record; no conversion, overload or layout rule changes | a qualified type (`ty_secret`) with subtyping rules (a large change of every type part) | semantics 2 |
| OF-04 | Implicit flow into locals | a secret assigned to a plain local marks it (flow tracking); an explicit `$secret` is needed only to start a taint from public data (a load from memory) | reject the assignment to a plain local (explicit `$secret` everywhere) | semantics 2 |
| OF-05 | Memory behind pointers | untracked (public after a load); `$secret` arrays, slices and fields carry their mark | a tracked pointer qualifier (`$secret &T`) with a points-to pass | semantics 2, 9 |
| OF-06 | Calls | a secret argument needs a `$const_time` callee; the attribute is known before the definition (pre-scan) | an effect summary computed per callee | semantics 4 |
| OF-07 | Loop bounds | a secret `$for` bound is rejected; a `$while` condition is a branch | allow `$for` with a secret bound over a fixed count masked by the programmer | semantics 3 |
| OF-08 | Mask conventions | all ones or zero; `ct_mask_lt` is **unsigned**; operands are 64 bit | signed order; smaller widths by generics | semantics 7 |
| OF-09 | Result of the select with a malformed mask | bitwise mixing (`b ^ ((a ^ b) & mask)`), no trap | a trap on a mask that is neither 0 nor all ones (a branch, so not allowed) | semantics 7 |
| OF-10 | `secure_zero` lowering | `rep stosb` with the direction flag assumed clear | an unrolled store loop (needs the length at compile time) | semantics 8 |
| OF-11 | Compiler barrier lowering | a tree node with no machine code (the bootstrap compiler has no reordering pass); future passes treat it as a side effect on all memory | a `mfence` or an empty asm marker | semantics 8 |
| OF-12 | `$zero_on_free` and `Zeroizing` drop hooks | not built: they need destructors; owners call `secure_zero_*` (`std/crypto` `secret_zeroize`) on every exit path | a `$drop` hook of `$secret` locals | semantics 9 |
| OF-13 | Where the front end hooks live | in `intrinsic_expressions` (the test layers of the front end name their parts, so a new part could not be added to them in this rung); the checks and the lowering are the new parts `secret_check`, `secret_walker`, `secret_templates` | a part `secret_expressions` with the front end hooks, once the layer lists accept it | `LADDER_INTERFACES_F.md` 4 |
| OF-14 | Signatures that the pre-scan cannot read | the pre-scan skips `$secret` inside a parameter list, a struct field list and the attribute, so forward references to such functions and structs work; nothing else is needed | register the mark in the pre-scan record | `LADDER_INTERFACES_F.md` 6 |
| OF-15 | Crypto modules | `crypto_core` `ct` and `secret`, `math_rng` `bignum`, `field`, `chacha_rng` are `$lang: 4;`; so is every root that imports them (the test suites of the crypto modules) | keep the modules at level 1 and wrap the intrinsics in a separate level 4 unit | `std/crypto/src/crypto_core/INTERFACES.md` |
