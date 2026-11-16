# Language level 4: lexical and syntactic specification

Normative. Level 4 is the language level above level 3 (`language_ladder.md`): the constant time and secure memory rung. It adds three keywords, one qualifier, one function attribute, one operator-like form and six intrinsics, and nothing else (no new type, no new declaration form, no run time trap). It extends `level_three_grammar.md`; every rule of the earlier documents that is not mentioned here is unchanged. The decisions that were open are the rows `OF-nn` of `ladder_owner_decisions_f.md`.

## 1. Features

The ids start a new series (`F4.01` .. `F4.03`). A feature that is off behaves exactly as level 3 for the constructs it governs (`lev.feat`).

| Id | Name (for `--feat`) | Feature bit | Construct |
| :--- | :--- | :-: | :--- |
| F4.01 | `secrets` | 39 | the qualifier `$secret`, the attribute `$const_time`, the form `$declassify(x)` and the compile time checks of `level_four_semantics.md` sections 3 to 6 |
| F4.02 | `ctintrinsics` | 40 | `ct_select`, `ct_mask_eq`, `ct_mask_lt`, `ct_mask_nonzero` |
| F4.03 | `securezero` | 41 | `secure_zero`, `compiler_barrier` |

The default feature mask of level 4 becomes bits 1 to 41 (`LV_ALL_FEATURES` = 4398046511102). `LV_MAX` is 4: `--lang 4` and `$lang: 4;` select level 4, `$lang: 5;` is `lang.unavailable`. `--feat` ids `F4.01` .. `F4.03` map to the ids 39 .. 41 (`F4.00` and `F4.04` are not features). The three features are independent: the checks of `secrets` apply to the values and calls of the other two whether or not they are on, and the intrinsics work without any `$secret`.

## 2. New tokens

Three keywords, produced only when the effective level is at least 4 and `secrets` is on (below, the lexer reports `unknown $-keyword` exactly as before):

| Kind | Spelling | Dump name |
| :--- | :--- | :--- |
| `KW_SECRET` | `$secret` | `KW_SECRET` |
| `KW_CONST_TIME` | `$const_time` | `KW_CONST_TIME` |
| `KW_DECLASSIFY` | `$declassify` | `KW_DECLASSIFY` |

Spelling decision (OF-01): the documents spell the function tag `$const_time` and the qualifier `$secret`; the compiler has no `@` attribute form (the token `@` exists only for the paths of `@cfg`, which no level implements), so the attribute is the keyword `$const_time` in front of the declaration, not `@const_time`.

## 3. Grammar

```text
declaration    += "$const_time" function ;                          (* the keyword directly before $fn *)
param          := [ "$secret" ] type IDENT ;                        (* extends the parameter of level 1a *)
local          := "$var" ":" [ "$secret" ] type IDENT "<-" expr ";" ;   (* the explicit form only: an inferred local takes its mark from its initializer *)
field          := [ "$secret" ] type IDENT ";" ;                    (* a struct field *)
primary        += "$declassify" "(" expr ")" ;
primary        += INTRINSIC "(" [ expr { "," expr } ] ")" ;         (* INTRINSIC: a name of section 4 *)
```

`$secret` qualifies the whole declared type: for a scalar the value, for an array or slice the elements (the length and the address stay public). It is not part of the type: two types that differ only in the qualifier are the same type, so no conversion or overload rule changes. `$const_time` before anything but `$fn` is `const_time must be followed by a function declaration` (at the token after the keyword).

## 4. The names of the intrinsics

Ordinary identifiers, **reserved** exactly while their feature is on at level 4 (a function of that name is `function name is reserved for an intrinsic`; with the feature off, or below level 4, the name is an ordinary identifier again).

| Feature | Names |
| :--- | :--- |
| `ctintrinsics` | `ct_select` `ct_mask_eq` `ct_mask_lt` `ct_mask_nonzero` |
| `securezero` | `secure_zero` `compiler_barrier` |

A name that merely starts like one (`ct_select_u64`, `secure_zero_u8`, `ct_mask`) is no intrinsic.
