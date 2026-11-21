# Language level 1c: diagnostics

The messages that exist only at language level 1c (aggregates). Text, tag and key are the rows of `ladder_messages_c.table` (the machine-readable copy; the generator turns a table key `diag_x` into the constant `MSG_X`; ids 160 to 184 after the rows of level 1b). All are single-error, one line `[ERR_BOOT_0nn] <message> (<source>:<line>)`; the source is the unit that contains the offending token. Every message of the lower levels that a level-1c construct can also raise keeps its text and line rule (examples: `unknown name`, `unknown struct field`, `field access on a value that is not a struct`, `called name is not a function`, `wrong number of arguments in call`, `void is not a valid variable type`, `void is not a valid parameter type`, `void is not a valid field type`, `duplicate struct field`, `name is already declared`, `name is a reserved type name`, `declarations are not allowed inside a function body`, `a struct name is not a value`, `a function name is not a value (call it with arguments)`, `E1000 type mismatch`, `invalid cast`, `not a constant expression`, `arith.pointer`, `more than 255 parameters`, `nesting too deep`, `function <name> is not defined`, `$for over this element type needs the &name form`, the duplicate `$case` label message of level 1a).

Gating: a construct whose feature is off raises the message of the lower level, never one below (section 15 of the semantics). `E1044` is the registry code of `docs/conventions/error-handling-and-diagnostics.md` section 3.2 used by level 1b. No registry code is assigned to the enum and literal messages (PENDING: the conventions name the `E4000` range for enums without allocating numbers).

| Key | Tag | Table key | Message | Line |
| :--- | :-: | :--- | :--- | :--- |
| `struct.empty` | 1 | `diag_struct_empty` | a struct needs at least one field | the struct's name |
| `struct.recursive` | 1 | `diag_struct_recursive` | a struct cannot contain itself by value; use a typed pointer | the type token of the field that closes the cycle |
| `struct.size` | 1 | `diag_struct_too_large` | E1044 struct is larger than the maximum object size | the struct's name |
| `struct.frame` | 1 | `diag_struct_frame_size` | a struct in a function frame is limited to 65536 bytes; declare a $static | the name of the variable (for a temporary: the first token of the expression) |
| `struct.operand` | 1 | `diag_struct_operand` | a struct cannot be an operand of this operator | the operator token (a unary operator: the operator; `op=`: the operator token; a condition: the first token of the condition) |
| `literal.field.missing` | 1 | `diag_literal_field_missing` | struct literal does not set every field | the closing brace |
| `literal.field.duplicate` | 1 | `diag_literal_field_duplicate` | struct literal sets a field twice | the name of the second occurrence |
| `literal.array.length` | 1 | `diag_literal_array_length` | array literal length does not match the array type | the opening bracket of the literal |
| `literal.array.context` | 1 | `diag_literal_array_context` | an array literal needs a declared array type | the opening bracket of the literal |
| `literal.repeat.element` | 1 | `diag_literal_repeat_element` | a repeated array literal needs a scalar element | the opening bracket |
| `literal.repeat.count` | 1 | `diag_literal_repeat_count` | repeat count must be a constant of at least 1 | the first token of the count |
| `static.initializer` | 1 | `diag_static_initializer` | a static initializer must be a constant | the first token of the offending expression |
| `static.initializer.size` | 1 | `diag_static_initializer_size` | static initializer is too large | the static's name |
| `call.value` | 1 | `diag_call_value` | called value is not a function pointer | the opening parenthesis |
| `main.result` | 1 | `diag_main_result` | main cannot return a struct or array | the result type token |
| `enum.empty` | 1 | `diag_enum_empty` | an enum needs at least one variant | the enum's name |
| `enum.variant.duplicate` | 1 | `diag_enum_duplicate_variant` | duplicate enum variant | the second occurrence of the name |
| `enum.value.duplicate` | 1 | `diag_enum_duplicate_value` | enum variants must have distinct values | the variant with the repeated value |
| `enum.value.range` | 1 | `diag_enum_value_range` | enum value does not fit the underlying type | the first token of the value |
| `enum.underlying` | 1 | `diag_enum_underlying` | enum underlying type must be an integer type | the type token after the colon |
| `enum.variant.unknown` | 1 | `diag_enum_unknown_variant` | unknown enum variant | the variant name after `::` |
| `enum.operator` | 1 | `diag_enum_operator` | an enum value takes only == and !=; cast it with as to use another operator | the operator token |
| `enum.name.value` | 1 | `diag_enum_name_value` | an enum name is not a value | the name |
| `switch.enum.label` | 1 | `diag_switch_enum_label` | case label is not a variant of the switched enum | the first token of the label |
| `switch.enum.missing` | 1 | `diag_switch_enum_missing` | the switch does not cover every variant and has no else | the closing brace of the switch |

All 25 are tag 1 (`ERR_BOOT_001`). Capacity messages of this rung use the existing region and nesting messages (tag 2): type table full (function pointer chains), `nesting too deep` (struct nesting by value during layout), symbol table full (variants and fields).

## Which construct raises which message (selection rules)

| Situation | Key |
| :--- | :--- |
| `$struct:S { }` with F1.30 on | `struct.empty` |
| `$struct:S { S next; }`, `A { B b; }` with `B { A a; }` | `struct.recursive` (reported at the declaration that the main pass reaches first, in source order) |
| a struct whose fields total over 4294967295 bytes | `struct.size` |
| a local `$var: S s;` with `S` larger than 65536 bytes, a literal or call temporary that large | `struct.frame` |
| `s + 1`, `-s`, `s == t`, `s < t`, `!s`, `s += 1` with a struct | `struct.operand` |
| `$var: S s <- 0;`, `s <- t` with another struct, a struct argument or result of another type | `type.mismatch` |
| `S { a: 1 }` missing a field; the same field twice; an unknown field | `literal.field.missing`; `literal.field.duplicate`; `unknown struct field` |
| `$var: Arr[int64:3] a <- [1, 2];` | `literal.array.length` |
| `$var: x <- [1, 2];`, `[1, 2][0]`, `f([1, 2])` with a non-array parameter, `[1, 2] + 1` | `literal.array.context` (a non-array parameter at an argument site is `type.mismatch`) |
| `[s; 4]` with a struct, slice or array `s` | `literal.repeat.element` |
| `[0; 0]`, `[0; n]` with a variable `n` | `literal.repeat.count` |
| `$static: int64 x <- f();`, `<- y` (a variable), `<- s.a`, an array literal with a non-constant element | `static.initializer` |
| a static initializer flattening to more than 65536 non-zero words | `static.initializer.size` |
| `x(3)` with a variable or field that is not a function pointer type (an integer, a struct) | `call.value` |
| `&g` with a struct name, `&1`, a name that is neither function nor variable | `a struct name is not a value` / `address.operand` / `unknown name` |
| `$fn:"main"() -> S` | `main.result` |
| `$enum: E { }` | `enum.empty` |
| `$enum: E { A, A }` | `enum.variant.duplicate` |
| `$enum: E { A = 1, B = 1 }` | `enum.value.duplicate` |
| `$enum: E : uint8 { A = 256 }` | `enum.value.range` |
| `$enum: E : bool`, `: S`, `: ptr`, `: void` | `enum.underlying` |
| `E::Z` with no variant `Z`; `Missing::A` with an unknown enum | `enum.variant.unknown`; `unknown name` |
| `e < f`, `e + 1`, `e == 1`, `e == F::A` (another enum) | `enum.operator` (a mismatch of two enums in `==` is `enum.operator`; a store of an integer into an enum is `type.mismatch`) |
| `$ret E;` (the enum name as a value) | `enum.name.value` |
| `$case F::A:` when switching over `E`; `$case 1:`; `$case E::A .. E::B:` | `switch.enum.label` |
| `$switch (e) { $case E::A: { } }` with more variants and no `else:` | `switch.enum.missing` |
| `x as E` with an integer `x` | `invalid cast` |

## Precedence of detection

The detection order of the lower levels holds (lexical errors of a unit first, then the pre-scan silently, then the main pass in token order of the merged stream, `function main is not defined` last). Inside the main pass: a struct's layout errors (`struct.recursive`, `struct.size`) surface when the main pass reaches the struct declaration (the pre-scan is lenient and records the failure); enum errors surface at the enum declaration in the order empty, duplicate variant, underlying type, value range, duplicate value; a literal's field errors surface after all its fields were parsed (`literal.field.missing` at the closing brace), the type of each field value is converted (`type.mismatch`) as it is stored, in source order; `static.initializer` surfaces at the first non-constant token; `call.value` surfaces at the parenthesis before the arguments are parsed.
