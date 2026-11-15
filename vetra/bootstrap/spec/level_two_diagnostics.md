# Language level 2: diagnostics

The messages that exist only at language level 2 (sum types). Text, tag and key are the rows of `ladder_messages_d.table` (the machine-readable copy; the generator turns a table key `diag_x` into the constant `MSG_X`; ids 185 to 224 after the rows of level 1c). All are single-error, one line `[ERR_BOOT_0nn] <message> (<source>:<line>)`; the source is the unit that contains the offending token. Every message of the lower levels that a level-2 construct can also raise keeps its text and line rule (examples: `unknown name`, `unknown enum variant`, `an enum name is not a value`, `unknown struct field`, `called value is not a function pointer`, `wrong number of arguments in call`, `void is not a valid field type`, `duplicate enum variant`, `E1000 type mismatch`, `invalid cast`, `not a constant expression`, `a static initializer must be a constant`, `static initializer is too large`, `function is defined twice`, `function name is already declared as something else`, `redefinition of a parameter or local variable in the same function`, `declarations are not allowed inside a function body`, `nesting too deep`, `more than 255 parameters`, `$for over this element type needs the &name form`, `expected ':'`, `expected ','`, `expected '=>'`, `expected '{'`, `expected '}'`).

Gating: a construct whose feature is off raises the message of the level below, never one below that (section 14 of the semantics). `E1044` is the registry code of `docs/conventions/error-handling-and-diagnostics.md` section 3.2 used by levels 1b and 1c. No registry code is assigned to the other messages (the conventions name `NonExhaustiveMatch` in the `E1000` range without a number: PENDING).

## 1. Catalogue

| Key | Tag | Table key | Message | Line |
| :--- | :-: | :--- | :--- | :--- |
| `sum.variant.value` | 1 | `diag_sum_variant_value` | a payload enum cannot give its variants values | the `=` or `<-` of the first variant that has a value, reported after the closing brace of the enum |
| `sum.underlying` | 1 | `diag_sum_underlying` | a payload enum cannot have an underlying integer type | the type token after the colon (reported after the closing brace, when the enum is known to carry a payload) |
| `sum.recursive` | 1 | `diag_sum_recursive` | an enum cannot contain itself by value; use a typed pointer | the type token of the field that closes the cycle |
| `sum.size` | 1 | `diag_sum_too_large` | E1044 enum is larger than the maximum object size | the enum's name |
| `sum.frame` | 1 | `diag_sum_frame_size` | an enum in a function frame is limited to 65536 bytes; declare a $static | the name of the variable or binding (for a temporary: the first token of the expression) |
| `sum.variants.many` | 1 | `diag_sum_variants_many` | a payload enum has at most 255 variants | the name of the 256th variant |
| `sum.payload.empty` | 1 | `diag_sum_payload_empty` | a payload variant needs at least one field; write the variant without a payload | the `(` or `{` that opens the empty payload |
| `sum.payload.many` | 1 | `diag_sum_payload_many` | a variant has at most 255 payload fields | the type token of the 256th field |
| `sum.operand` | 1 | `diag_sum_operand` | a payload enum cannot be an operand of this operator; use $match | the operator token (a unary operator: the operator; `op=`: the operator token; a condition: the first token of the condition) |
| `sum.switch` | 1 | `diag_sum_switch` | $switch cannot test a payload enum; use $match | the first token of the scrutinee |
| `ctor.shape` | 1 | `diag_ctor_shape` | payload form does not match the variant (tuple payloads use parentheses, named payloads braces, unit variants neither) | the `(` or `{` that was written; for a missing payload, the variant name |
| `ctor.arity` | 1 | `diag_ctor_arity` | wrong number of payload values for this variant | the closing parenthesis |
| `ctor.field.missing` | 1 | `diag_ctor_field_missing` | variant constructor does not set every field | the closing brace |
| `ctor.field.duplicate` | 1 | `diag_ctor_field_duplicate` | variant constructor sets a field twice | the name of the second occurrence |
| `ctor.field.unknown` | 1 | `diag_ctor_field_unknown` | unknown payload field | the field name |
| `match.position` | 1 | `diag_match_position` | $match is a statement, not an expression | the `$match` token |
| `match.scrutinee` | 1 | `diag_match_scrutinee` | $match needs an enum, an integer or a bool value | the first token of the scrutinee |
| `match.empty` | 1 | `diag_match_empty` | a $match needs at least one arm | the closing brace |
| `match.arms.many` | 1 | `diag_match_arms_many` | a $match has at most 4096 arms | the first token of the 4097th arm |
| `match.pattern.type` | 1 | `diag_match_pattern_type` | pattern does not match the type of the matched value | the first token of the pattern |
| `match.pattern.shape` | 1 | `diag_match_pattern_shape` | pattern does not match the payload of the variant | the token after the variant name (the `=>` when nothing follows) |
| `match.pattern.field` | 1 | `diag_match_pattern_field` | unknown payload field in pattern | the field name |
| `match.pattern.incomplete` | 1 | `diag_match_pattern_incomplete` | pattern does not name every payload field; end it with .. to ignore the rest | the closing brace of the pattern |
| `match.pattern.duplicate` | 1 | `diag_match_pattern_duplicate` | payload field named twice in a pattern | the second occurrence |
| `match.binding.duplicate` | 1 | `diag_match_binding_duplicate` | a name is bound twice in one pattern | the second occurrence |
| `match.duplicate` | 1 | `diag_match_duplicate` | this arm repeats an earlier pattern | the first token of the pattern |
| `match.unreachable` | 1 | `diag_match_unreachable` | this arm can never run | the first token of the pattern (for an arm after `_`: that arm) |
| `match.missing` | 1 | `diag_match_missing` | the match does not cover every case and has no _ arm; missing: *list* | the closing brace of the match |
| `match.literal.range` | 1 | `diag_match_literal_range` | pattern literal does not fit the matched type | the literal token (for `-5`: the minus) |
| `match.pattern.unsupported` | 1 | `diag_match_pattern_unsupported` | this pattern form is not provided; use a variant, a literal or _ | the first token that cannot continue a pattern of the grammar |
| `attribute.unsupported` | 1 | `diag_attribute_unsupported` | only the @lang attribute is provided, and only after an enum name | the `@` token |
| `prelude.unknown` | 1 | `diag_prelude_unknown` | unknown @lang marker; use "option" or "result" | the string token |
| `prelude.shape` | 1 | `diag_prelude_shape` | this enum does not have the shape its @lang marker requires | the string token |
| `prelude.duplicate` | 1 | `diag_prelude_duplicate` | a second enum carries the same @lang marker | the string token of the second enum |
| `method.none` | 1 | `diag_method_none` | no function matches this method call | the method name |
| `method.ambiguous` | 1 | `diag_method_ambiguous` | this method call matches more than one function | the method name |
| `method.receiver.lvalue` | 1 | `diag_method_receiver_lvalue` | this method takes its receiver by reference and the receiver cannot be addressed | the method name |
| `overload.noparam` | 1 | `diag_overload_noparam` | a function without parameters cannot share its name with another function | the name of the later function |
| `overload.none` | 1 | `diag_overload_none` | no function of this name accepts the type of the first argument | the function name at the call |
| `overload.address` | 1 | `diag_overload_address` | an overloaded function name cannot be used as a value | the name after `&` |

All 40 are tag 1 (`ERR_BOOT_001`). Capacity messages of this level use the existing region and nesting messages (tag 2): `nesting too deep` (layout recursion through payload enums), the symbol table message (variants, payload fields, bindings and overload members are symbols), the type table message (none new: a payload enum type is a type word).

## 2. Which construct raises which message (selection rules)

| Situation | Key |
| :--- | :--- |
| `$enum: E { A = 1, B(int64) }`, `<- 1` on any variant of an enum that has a payload variant | `sum.variant.value` |
| `$enum: E : uint8 { A, B(int64) }` | `sum.underlying` |
| `$enum: E { A(E) }`, `A { E next; }`, `S { E e; }` with `E { A(S) }` | `sum.recursive` (or `struct.recursive` when the declaration reached first is the struct) |
| a payload enum whose size is over 4294967295 bytes (a payload of huge arrays) | `sum.size` |
| a local `$var: E e;`, a binding, a temporary larger than 65536 bytes | `sum.frame` |
| a 256th variant of a payload enum | `sum.variants.many` |
| `A()`, `A { }` in a declaration | `sum.payload.empty` |
| a variant with 256 payload fields | `sum.payload.many` |
| `e == f`, `e + 1`, `!e`, `$if (e)`, `e += 1`, `$assert(e, ...)` with a payload enum | `sum.operand` |
| `$var: E e <- 0;`, `e <- f;` with another enum or struct, an enum argument or result of another type | `type.mismatch` |
| `e as int64`, `x as E` | `invalid cast` |
| `$switch (e) { ... }` with a payload enum | `sum.switch` |
| `E::Unit()`, `E::Tuple { 0: x }`, `E::Named(1)`, `E::Tuple` without values | `ctor.shape` |
| `E::Tuple(1)` for `Tuple(int64, int64)`, `E::Tuple(1, 2, 3)` | `ctor.arity` |
| `E::Named { a: 1 }` missing a field; the same field twice; an unknown field | `ctor.field.missing`; `ctor.field.duplicate`; `ctor.field.unknown` |
| `E::Z` or `E::Z(1)` with no variant `Z` | `unknown enum variant` |
| `$var: x <- E::A(1);` (a value of the enum type) | accepted |
| `$const: int64 K <- E::A(1);`, a constructor as a `$case` label | `not a constant expression` |
| `$match` after `<-`, after `$ret`, as an argument | `match.position` |
| `$match: s {` with a struct, `Arr`, slice, `str`, `ptr`, function pointer, pointer to a non-enum | `match.scrutinee` |
| `$match: e { }` | `match.empty` |
| 4097 arms | `match.arms.many` |
| `E::Z =>` on the wrong enum; `1 =>` on an enum; `F::A =>` on `E` | `match.pattern.type` (an unknown variant of the matched enum: `unknown enum variant`) |
| `E::V =>` where `V` has fields; `E::V(a)` for two fields; `E::V { a }` for a tuple variant; `E::U(a)` for a unit variant | `match.pattern.shape` |
| `E::N { x, z: q }` with no field `z`; `E::N { x, x }`; `E::N { x }` for fields `x`, `y` without `..` | `match.pattern.field`; `match.pattern.duplicate`; `match.pattern.incomplete` |
| `E::V(a, a)`, `E::N { x: q, y: q }` | `match.binding.duplicate` |
| a binding named like a local or parameter already declared | `redefinition of a parameter or local variable in the same function` |
| two arms for one variant; two arms for one literal | `match.duplicate` |
| an arm after `_`; `_` after every variant (or both `bool` literals) | `match.unreachable` |
| enum `$match` without `_` missing variants | `match.missing` with the variants in declaration order |
| integer `$match` without `_` | `match.missing` (`... missing: _`) |
| `bool` `$match` with only `true` | `match.missing` (`... missing: false`) |
| `300 =>` on `uint8`, `-1 =>` on `uint32` | `match.literal.range` |
| guards, `1 \| 2 =>`, `1..5 =>`, `E::V(F::W) =>`, `x =>`, `(a, b) =>`, `"s" =>`, a named constant | `match.pattern.unsupported` |
| `@` anywhere but after an enum name; `@inline` and other attributes | `attribute.unsupported` |
| `@lang("x")` | `prelude.unknown` |
| `@lang("option")` on an enum that is not exactly `None`, `Some(T)` | `prelude.shape` |
| a second `@lang("option")` enum | `prelude.duplicate` |
| `x.f(a)` with no function that fits | `method.none` |
| `x.f()` where `f(S)` and `f(&S)` both fit | `method.ambiguous` |
| `make().f()` where the only fit is `f(&S)` | `method.receiver.lvalue` |
| `$fn:"f"()` and any other `f`, in either order | `overload.noparam` |
| the same first-parameter head twice | `function is defined twice` |
| `f(x)` where no member of the set accepts the head of `x`; `f()` of a set | `overload.none` |
| `&f` where `f` is a set | `overload.address` |

## 3. The dynamic part of `match.missing`

The table row holds the text up to the colon (`the match does not cover every case and has no _ arm; missing:`). The front end builds the list in a scratch buffer (names separated by `, `: variant names in declaration order, `false` then `true`, or the single character `_`) and raises the diagnostic with `dg_fail_join(1, row text, " ", list, line)` of the diagnostics part, so no part of `diagnostics` changes. A message longer than 300 bytes is cut and ends in `...` by the existing rule (`DG_MSG_MAX`); the line number and the tag are always present. The expected texts of the corpus are computed by the generator with awk from the enum declaration.

## 4. Precedence of detection

The detection order of the lower levels holds (lexical errors of a unit first, then the pre-scan silently, then the main pass in token order of the merged stream, `function main is not defined` last). Inside the main pass:

1. **Enum declarations**, in token order: `sum.payload.empty` at the `(` or `{`, `sum.payload.many`, `sum.variants.many`, `void is not a valid field type`, `duplicate struct field` (named payload fields repeat a name), `duplicate enum variant`; then at the closing brace and in this order `sum.variant.value`, `sum.underlying`, `sum.recursive`, `sum.size`; the attribute messages (`attribute.unsupported`, `prelude.unknown`) at their tokens while the header is read, `prelude.shape` and `prelude.duplicate` at the closing brace after the checks above.
2. **Constructors**: the variant is looked up first (`unknown enum variant`), then `ctor.shape` at the opening token, then the values (each converted as it is stored, `type.mismatch` in source order), then `ctor.arity` or `ctor.field.missing` at the closing token.
3. **`$match`**: `match.position` at the keyword; the scrutinee is parsed and typed, then `match.scrutinee` before the opening brace; `match.empty` at the closing brace; per arm, in source order and when its pattern has been read: `match.pattern.unsupported` at its token, `match.pattern.type`, `unknown enum variant`, `match.pattern.shape`, `match.pattern.field`, `match.pattern.duplicate`, `match.pattern.incomplete`, `match.literal.range`, binding redefinition, `match.binding.duplicate`, `match.duplicate`, `match.unreachable`; then `expected '=>'`; the arm body is parsed (its own errors in token order); `match.missing` after the closing brace is read.
4. **Method calls and overloads**: the receiver and the arguments are parsed first (their own errors first), then `method.none`, `method.ambiguous`, `method.receiver.lvalue`, `overload.none` at the name, then the argument checks (`wrong number of arguments in call`, `type.mismatch`).
5. **Overload declarations**: `overload.noparam` and `function is defined twice` surface when the main pass reaches the later declaration (the pre-scan is lenient and records the clash).
