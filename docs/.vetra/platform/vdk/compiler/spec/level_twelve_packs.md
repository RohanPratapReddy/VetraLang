# Language level 12: packs, splat calls, lockstep for, pop and untyped declarations (features `F12.01` packs, `F12.02` varinit)

Source: `docs/conventions/struct,classes-and-functions.md` section 30.7 (variadic parameter packs), 30.7.6 (`=` and `<-`, untyped `$var`). The pass `pk_run` (part `pack_expander`) is the port of `platform/vdk/frontend/packs/expand.vtra` to the token stream of the compiler. This file states only what the bootstrap compiler implements; everything else is in the follow-up list at the end.

Level and features: `--lang 12` or `$lang: 12;`; `--feat F12.01,F12.02` (names `packs varinit`, bits 58 and 59). `$idx` is a keyword only at level 12 with `packs` on (token kind `PK_WORD`). The pass runs before the callable pass (`callable_expander`), the machine, async, trait and generic expanders; callable variables of an instance are `$callable` parameters that level 11 lowers (`--lang 12` turns on every feature, so level 11 is on).

## 1. Packs (`F12.01`)

| Rule | Statement |
| :--- | :--- |
| `pack.template` | A top level `$fn:"name"(fixed..., pack...)` with a pack parameter `$var *name`, `$callable *name` or `$var **name` is a template: it is not compiled by itself and is removed by the last pass. Fixed parameters come first (`pack.kind` otherwise); `$callable **name` is `pack.kind`; at most 8 parameters. |
| `pack.call` | A call `name(fixed..., {..}, {..})` has one brace group per pack parameter (`pack.shape` otherwise); a group holds elements: a value pack element is an expression or a group `{e, e}`, a callable pack element is the name of a function of the unit or of a callable variable (`pack.callable` otherwise), a keyword pack element is a group `{k <- v, ...}` (`{}` is empty). |
| `pack.instance` | The call is rewritten to the call of the instance `<fn>__<shape>`; the shape text is the one of 30.7.5 (`c_b_b_c_sin_like_cos_like_c_b_b_c_a_a_`); equal shapes share one instance. An instance name longer than the 60 bytes of an identifier keeps its first 40 bytes and ends in `__h` and the 16 hex digits of the FNV-1a hash of the whole name (a limit of the compiler, not of the language). The instance takes the fixed parameters, then `float64 pack_E_J` per value (`pack_E_name` for keyword packs) and `$callable pack_E` per callable variable; the result is the declared one, else `float64` when the body has `$ret expr;`. |
| `pack.rounds` | A call inside an argument group of another template call is expanded first; a template body may call another template (the instance is expanded in the next round); 16 rounds at most (`pack.limit`). |
| `pack.lockstep` | `for ({a, b} <- {*p, **q}) { body }` and `$for (...)` visit the packs in lockstep, unrolled; each copy sits in its own `$if (1) { ... }` block; lengths must be equal (`pack.length`); the loop must be well formed (`pack.lockstep`) and name packs (`pack.name`). |
| `pack.use` | A loop variable or `pack[n]` is an element: a callable element is called (`f(..)`) or named, a value element of one value is that value, a group is spliced with `*ag` and a keyword group with `**kag`. A callable call may carry `*ag, **kag` splats; the keyword entries fill the parameters of the callee after the positional ones, by name (`pack.keyword` otherwise). Anything else that names a pack or an element is `pack.value`. |
| `pack.pop` | `pack.pop($idx:n);` removes element n for the rest of the body; `pack[n]` and `pop` need an integer literal inside the pack (`pack.position`). |

## 2. Untyped declarations (`F12.02`)

`=` is lexed as the assignment `<-` at the levels that have the enumeration feature. In the last pass `$var name` followed by `,` or `)` is the parameter `float64 name`; `$var name <- 3;` (an integer literal, also negative) is `$var: float64 name <- 3.0;`; `$var name;` is `float64`; any other initializer gives the inferred declaration `$var: name <- e;`.

## 3. Diagnostics

Tag `ERR_BOOT_001`; rows in `ladder_messages_n.table`, the texts of the front end: `pack.length pack.position pack.callable pack.shape pack.keyword pack.value pack.lockstep pack.name pack.limit pack.kind` (`E2113` .. `E2118`; dynamic index and group-as-value are `pack.position` and `pack.value`). The line is the line of the call or template. Limits: 16 templates, 8 parameters, 32 elements per pack, 1,024 expressions per call, 128 instances, 64 loop bindings, 16 rounds.

## 4. Code

Token text, no byte template; the instances are ordinary functions that the later passes and the code generator see.

## 5. Not built (follow-up)

Typed value packs `$var: T *name`, packs in methods, classes, generics and exported units, `len` and slicing of a pack, a keyword group passed to a callable variable, lambdas and closures as callable elements, a pack passed whole to another template (splat the group into the inner call), untyped `$var` whose initializer is a float call gets the inferred type (no conversion of other integer expressions), the line numbers inside an instance are those of the call.
