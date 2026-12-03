# 3. LEXICAL GRAMMAR, COERCIONS, EXPRESSIONS AND STATEMENTS

- **NOTE**: Status **DESIGN**, managed profile. Index: [`0-index.md`](0-index.md). Notation: `rt:name` is the runtime-support function `frt_js_name` (file 7); VBF mnemonics are those of [`../../../vbf/6-operation-set.md`](../../../vbf/6-operation-set.md). "Fast path" means an inline test on the tags of file 2 followed by operations, with the runtime call on the other edge.

# 3.1 Lexical grammar (handled entirely by the reader)

| Construct | Reader result |
| :--- | :--- |
| UTF-16 source semantics, BOM, hashbang | source positions are recorded in UTF-8 byte offsets (DCVBF) and in UTF-16 columns for diagnostics |
| comments, white space, line terminators | trivia; recorded only in the DCVBF block text |
| automatic semicolon insertion, restricted productions | applied by the reader exactly as ECMA-262; the judge (`node --check`) guarantees agreement on acceptance, the differential tests on meaning |
| division versus regular expression, template parts | context-driven lexing |
| numeric literals (decimal, `0x`, `0o`, `0b`, separators, legacy octal in sloppy code), `n` suffix | `fconst`, int32 tagged constant, or bigint constant built at module initialisation |
| string literals and escapes, lone surrogates | UTF-16 constant in `DATA` |
| identifiers with escapes | normalised name; names exist only in DCVBF and, where the program can observe them (property keys, `name`), as data |
| strict mode directive | per function flag that selects strict semantics at every affected site |

# 3.2 Abstract operations (coercion)

| Operation | Fast path in VBF | Slow path |
| :--- | :--- | :--- |
| ToBoolean | tag test; double: `fcmp one` against 0 (false for NaN); int32: `icmp.ne` | strings: length non-zero; objects: true, except the host object with `[[IsHTMLDDA]]` which does not exist here |
| ToNumber | double unchanged; int32 `sitofp`; booleans 0/1; `undefined` NaN; `null` +0 | `rt:to_number` (string grammar, objects through ToPrimitive; symbol and bigint throw) |
| ToNumeric | as ToNumber, bigint passes | `rt:to_numeric` |
| ToPrimitive | primitives unchanged | `rt:to_primitive(v, hint)`: `Symbol.toPrimitive`, then `valueOf`/`toString` in hint order; may run guest code |
| ToString | | `rt:to_string`; symbol throws |
| ToObject, ToPropertyKey | int32 index stays an integer key | `rt:to_object`, `rt:to_property_key` |
| ToInt32, ToUint32, ToUint8Clamp and the typed element conversions | int32 tag: `trunc`; double in range: `fcmp` guards then `fptosi` | `rt:to_int_wrap` (modulo 2^32); never `fptosi.sat`, whose result differs |
| ToIntegerOrInfinity, ToLength, ToIndex | | runtime support |

Evaluation order is the order of ECMA-262: the reader emits the reference evaluation, `GetValue`, coercions and the operation as an SSA sequence in that order, including the order in which `valueOf` calls can be observed.

# 3.3 Operators

| Source | Lowering |
| :--- | :--- |
| `+` | both int32: `add.wrap` in `i64` after `sext`, re-box as int32 if in range else `sitofp`; both double: `fadd`; otherwise `rt:add` (ToPrimitive both, string concatenation if either is a string, else numeric; mixed bigint and number throws `TypeError`) |
| `-` `*` | numeric fast path (`fsub`, `fmul`; int32 `mul` result converted through `i64` and checked for range and `-0`); else `rt:sub`, `rt:mul` |
| `/` | `fdiv` after conversion (never an integer divide) |
| `%` | double: `frem` (sign of the dividend, which is the language rule); int32 with a proven positive divisor and non-negative dividend: `srem` |
| `**` | `rt:pow` (the language differs from IEEE `pow` for `1 ** Infinity`, which is NaN) |
| unary `+` `-` | ToNumber; `fneg`; bigint through runtime |
| `++` `--` (prefix, postfix) | ToNumeric of the old value, add 1 of the same type, PutValue; postfix yields the converted old value |
| `~` `&` `\|` `^` `<<` `>>` `>>>` | ToInt32 or ToUint32, count masked with 31 (`and.i` 31, then `shl.def`, `ashr.def`, `lshr.def`); `>>>` yields a number of the unsigned value; bigint variants in the runtime (`>>>` on bigint throws) |
| `<` `>` `<=` `>=` | numeric fast path: `fcmp olt`, `ogt`, `ole`, `oge`; else `rt:compare` implementing `IsLessThan` with its operand order and `undefined` result (real: `"10" < "9"` is `true`, `10 < "9"` is `false`, `null >= 0` is `true`) |
| `===` `!==` | identical words, except: doubles compare with `fcmp oeq` (NaN unequal, `+0 == -0`), an int32 and a double compare numerically, strings and bigints by value (`rt:strict_equals`) |
| `==` `!=` | `rt:loose_equals`; inline test for `x == null` (tag special, payload below 2) |
| `Object.is`, SameValue, SameValueZero | runtime support |
| `&&` `\|\|` `??` | branches with a block parameter carrying the result; the right side is lowered only on its edge |
| `?:` | `brif` and block parameter; `select` only when both arms are constants or already evaluated pure values |
| `!` `typeof` `void` | tag tests; `typeof` yields a pre-interned string (`typeof null` is `"object"`); `typeof` of an unresolvable name yields `"undefined"` without throwing |
| `delete` | `rt:delete`; throws in strict code on a non-configurable property |
| `in`, `instanceof` | `rt:has_property` (throws on a non-object), `rt:instance_of` (`Symbol.hasInstance`, then the prototype chain) |
| `#x in obj` | private-name presence test |
| `,` | evaluate both, keep the second |
| assignment, compound and logical assignment (`&&=`, `\|\|=`, `??=`) | reference evaluated once; logical forms store only on their edge |
| optional chaining `?.` | one exit edge for the whole chain with block parameter `undefined` |
| `new`, `new.target` | file 4 Section 4.4 |
| spread `...x` in calls and literals | iterator protocol (`rt:iterate`), with a dense-array fast path only when the array iterator is unmodified (a realm flag) |
| destructuring (array, object, defaults, rest, computed keys) | sequence of iterator steps or property gets in specification order, iterator closed on early exit and on throw |
| literals: array (with holes), object (spread, computed, accessors, `__proto__:`), template, tagged template | runtime constructors; a tagged template's strings array is created once per site, frozen and cached in a data cell |
| regular expression literal | constant pattern and flags; object created per evaluation; matching in the runtime support's backtracking engine with a step budget (file 7) |

# 3.4 Statements

| Statement | Lowering |
| :--- | :--- |
| block, `let`, `const`, `var` | scopes of file 2 Section 2.5 |
| empty, expression | direct; completion values of scripts are not observable without `eval` and are dropped |
| `if` | `brif` |
| `while`, `do`, `for(;;)` | loop header block with parameters for loop-carried SSA values; poll on the back edge (file 2 Section 2.7) |
| `for (x in o)` | `rt:for_in_open`, `rt:for_in_next`: the enumeration semantics (own and inherited enumerable string keys, deleted keys skipped); order follows the reference for ordinary objects and arrays |
| `for (x of it)` | iterator protocol; `return` called on `break`, `return`, outer `continue` and throw; array fast path as for spread |
| `for await (x of it)` | in async functions only (or module top level); each step is a suspension point |
| `switch` | case expressions evaluated in order with `===` (a chain); the VBF `switch` terminator is used only when every case is a distinct int32 literal and the discriminant is proven int32 |
| `break`, `continue`, labels | `br` to the target block; `finally` blocks in between are run first |
| `return` | through enclosing `finally` blocks, then `ret` |
| `throw v` | `frt_js_exc_new(v)` returns the exception record pointer; `resume` of that pointer, or a branch to the local pad when the `try` is in the same function (VBF 32 Section 9: `throw` -> `resume`) |
| `try`/`catch` | every call inside the `try` that can throw is `invoke` or `invoke.ind`; the pad block's single pointer parameter is converted with `rt:exc_value`; catch without binding discards it |
| `finally` | one copy of the finally body entered with a block parameter "completion kind and value", ending in a `switch` that continues the original completion; a completion produced inside `finally` overrides |
| `using`, `await using` (next edition) | a per-scope disposal list; every exit edge runs disposal in reverse order; errors aggregate into `SuppressedError` |
| `debugger` | no operation; a DCVBF span only |
| labelled function and Annex B block functions (sloppy) | the reader applies the Annex B hoisting rules |

# 3.5 Exceptions on the VBF level

| Rule | Statement |
| :--- | :--- |
| feature | `EH`; a module with `try` or any throwing call inside a handler declares it |
| exception object | a pointer to a runtime record `struct { i64 value; ptr stack }`; never the value itself |
| functions without handlers | use plain `call`; unwinding passes through (VBF derives unwind tables from the CFG) |
| boundary | an uncaught guest exception at a Vetra boundary becomes `Err(ForeignError::Js{type_name, message})` (engine Section 7) |
| uncaught at the loop | the host profile `node` behaviour: print to the error stream, exit status 1 |

# 3.6 Features of the next edition

| Feature | Default |
| :--- | :--- |
| explicit resource management | accepted (TypeScript has emitted it since 5.2 and users write it) |
| `Temporal` | refused until the runtime library exists (`ERR_JSL_FEATURE_NOT_YET`) |
| iterator chunking, includes, join, joint iteration, `Atomics.pause` | accepted when the pinned reference implements them, otherwise refused |
| unfinished proposals (decorators of the standards process, pattern matching, ...) | refused, except TypeScript constructs described in file 6 |
