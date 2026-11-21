# Language level 2: typing, layout, evaluation, matching and lowering

Normative. Syntax: `level_two_grammar.md`. Messages: `level_two_diagnostics.md` (catalogue keys such as `match.missing`). Hooks named here are defined in `../parts/ladder/contracts/LADDER_INTERFACES_D.md`. Byte sequences use the rows of the tables of the lower levels (`ladder_templates_c.table` and earlier; level 2 adds no machine-code row, section 15) and the worked sequences of section 15 (each assembled with GNU `as` and read back with `objdump`). Statements about levels 0 to 1c were checked against the bootstrap compiler built by `sh build_chain.sh` (section 14). Decisions that the conventions leave open or in conflict are the rows `OS-nn` of `ladder_owner_decisions_d.md`.

## 1. Overview of the value model

Level 2 adds one value type and two front-end rules to level 1c. A **payload enum** is a tagged union and is an **aggregate by value** exactly like a struct (`level_one_c_semantics.md` section 1): `rax` holds its address, it is copied by assignment, passed by a private copy, returned through the hidden result pointer, and stored at natural alignment in structs, arrays and slices. `$match` is a statement that dispatches on the tag (or on a scalar) and binds copies of payload fields. **Method-call sugar** and **overloading** are resolved entirely in the front end: they rewrite a call to a call of one function and add no machine code, so a program that uses them compiles to the bytes of the written-out calls.

| Shape | Types | In registers | In the frame | In memory |
| :--- | :--- | :--- | :--- | :--- |
| scalar, fat, aggregate | as level 1c | as level 1c | as level 1c | as level 1c |
| aggregate (new member) | payload enum (`TY_SUM`) | `rax` = **address** of the bytes | `ceil(size / 8)` slots (a block) | `size` bytes: tag at offset 0, payload at offset 8 |

An enum without payload variants is the fieldless enum of level 1c (an integer; `E::V` is a constant; `==` and `$switch` work). Whether an enum is fieldless or a payload enum depends only on its declaration (section 2.1), never on the level or the feature mask once the declaration was accepted.

## 2. Types, layout and type words

### 2.1 Type kinds and type words

| Rule | Statement |
| :--- | :--- |
| `typ4.kinds` | One new type kind: `TY_SUM` (21), the type of a payload enum. Its type word is built like a struct's: the kind in the low half and `1 + index` of the enum's symbol record in the high half, so type equality is word equality; no type record is allocated. A fieldless enum keeps `TY_ENUM` (19). The kinds 17 to 20 of level 1c are unchanged. |
| `typ4.payload` | An enum is a **payload enum** when at least one of its variants has a tuple or named payload. The pre-scan decides it (it scans the declaration body for a `(` or `{` directly after a variant name) and marks the enum record, so a type name that is used before the declaration (a parameter of an earlier function, a field of an earlier struct, `&E` inside `E` itself) already has its final kind. A payload enum has no underlying type (`sum.underlying`) and no explicit discriminants (`sum.variant.value`). |
| `typ4.tag` | The tag of variant number `i` (declaration order, starting at 0) is `i`, stored as a `uint32`. The tag is not observable except through `$match`: a payload enum cannot be cast, compared or converted to an integer (section 3). |
| `typ4.names` | Variants are not global names: `E::V` is the only spelling, except the variants of a prelude enum (section 6). Two enums may use one variant name. A tuple payload field is named by its decimal position (`0`, `1`, ...) for the compiler's own tables; no source construct reads a payload field by name outside `$match` and the named constructor. |

### 2.2 Layout (`typ4.layout`; decisions `OS-01`, `OS-02`)

| Item | Rule |
| :--- | :--- |
| tag | `uint32` at byte offset 0; bytes 4 to 7 are padding (zero in every object the compiler builds) |
| payload | starts at byte offset 8 (`SUM_PAYLOAD_OFFSET`); the fields of one variant are laid out like struct fields (`level_one_c_semantics.md` 2.3): declaration order, natural alignment relative to offset 8, which is a multiple of every alignment (at most 8); the variants overlap (a union) |
| payload size of a variant | the end of its last field minus 8 (0 for a unit variant) |
| size | `8 + roundup(max payload size over all variants, 8)` bytes; at least 16 because a payload enum has at least one payload variant |
| alignment | 8 |
| access kind, shape | `AK_NONE`, `SH_ARRAY` (the aggregate shape of level 1c: value = address, copy by `rep movsb`) |

Worked layouts (the corpus category `payload_layout` checks them with `$sizeof`, `$alignof` and addresses):

| Declaration | Tags | Field offsets | `$sizeof` | `$alignof` |
| :--- | :--- | :--- | :-: | :-: |
| `$enum: Shape { Dot, Circle(int64), Rect { int32 w; int32 h; } }` | `Dot` 0, `Circle` 1, `Rect` 2 | `Circle.0` 8; `Rect.w` 8, `Rect.h` 12 | 16 | 8 |
| `$enum: Small { None, One(uint8) }` | 0, 1 | `One.0` 8 | 16 | 8 |
| `$enum: Wide { A(int8, int64), B(int32, int32, int32) }` | 0, 1 | `A.0` 8, `A.1` 16; `B.0` 8, `B.1` 12, `B.2` 16 | 24 | 8 |
| `$struct:P { int32 x; int64 y; }` and `$enum: Boxed { Empty, Full(P) }` | 0, 1 | `Full.0` 8 (a `P` has alignment 8, size 16) | 24 | 8 |
| `$enum: Tree { Leaf(int64), Node(&Tree, &Tree) }` | 0, 1 | `Node.0` 8, `Node.1` 16 | 24 | 8 |

A payload enum nested by value in a struct, another payload enum, an array or a payload makes the container follow the size and alignment above; a cycle by value is `sum.recursive` (reported at the declaration the main pass reaches first, as `struct.recursive`); a cycle through `&Self` is the way to build a tree. The size limit is `OBJECT_MAX` (`sum.size`).

### 2.3 Frame blocks

`frame.agg` and `frame.temp` of level 1c apply: a payload enum local, constructor temporary, argument copy, result temporary or `$match` binding of aggregate type is a block of `m = ceil(size / 8)` slots handed out in tree order, never reused; a block larger than 65536 bytes is `sum.frame`. A `$match` has one more hidden slot for the scrutinee (section 7.5).

## 3. Conversions, casts and operators

| Rule | Statement |
| :--- | :--- |
| `typ4.convert` | A payload enum converts only to the identical type: stores, initialisers, arguments, results and constructor field values are accepted when the type words are equal and are `type.mismatch` otherwise (`$var: E e <- 0;`, `e <- other_enum;`, a struct for an enum, an integer for an enum). A constructor, a variable, a parameter, a field, an array element, a dereference and a call result are all values of the type. Array literals of payload enums work through the element type of the site (`literal.array.context` rules of level 1c). |
| `typ4.cast` | `as` with a payload enum on either side is `invalid cast` (the level-1c message): there is no integer tag to expose (`OS-15`). |
| `typ4.operator` | Every unary and binary operator, a compound assignment and a condition (`$if`, `$while`, `$assert`, `&&`, `||`, `!`) with a payload enum operand is `sum.operand` (`e == f`, `e != f`, `-e`, `!e`, `$if (e)`). The only things a payload enum value can do are to be stored, copied, passed, returned, addressed with `&`, indexed as an array element, selected by `$match`, and given to `$sizeof`/`$alignof`. |
| `typ4.address` | `&e`, `&a[i]`, `&s.f` (a payload enum field) give `&E`, a typed pointer to the whole object; `*p` is the aggregate. A pointer to a payload field has no spelling. |
| `typ4.foreach` | `$for (x in a)` over `Arr[E:N]` or `&[E]` needs the `&x` form (`foreach.element`), as for structs. |
| `typ4.switch` | `$switch` over a payload enum is `sum.switch`. |

## 4. Construction (F2.02)

`E::V(a, b)`, `E::V { f: a, g: b }` and `E::V` are expressions of type `E`. Each creates a hidden temporary (a block, section 2.3) and yields its address.

| Rule | Statement |
| :--- | :--- |
| `ctor.form` | The form must be that of the declaration: parentheses for a tuple variant, braces for a named variant, neither for a unit variant; anything else is `ctor.shape` (`E::Unit()`, `E::Tuple { 0: x }`, `E::Named(1)`, `E::Tuple` without values). For a **fieldless** enum `E::V` is the integer constant of level 1c and `E::V(...)` is the level-1c message (`called value is not a function pointer`). |
| `ctor.arity` | A tuple constructor has exactly as many values as the variant has fields: `ctor.arity` at the closing parenthesis. A named constructor sets every field exactly once: `ctor.field.missing` at the closing brace, `ctor.field.duplicate` at the second occurrence, `ctor.field.unknown` at an unknown name. |
| `ctor.value` | Each value is converted as a store into the field type (`mv_store`, `typ3.convert` of level 1c): integer literals adopt the field type, narrowing and sign extension apply at the store, aggregates must have the identical type, `&name` of a function converts to a function-pointer field, an array literal takes its element type from the field. `type.mismatch` otherwise. |
| `ctor.order` | Object construction order: zero fill of the whole block, store of the tag, then the values in **source order**, each evaluated and stored before the next (so `E::P { b: g(), a: f() }` calls `g` then `f`). The result is the address of the block. Zero fill makes padding and unset bytes zero (`OC-15` of level 1c). |
| `ctor.unit` | A unit variant is the same node with no values; the tag store is emitted for every variant including tag 0. |
| `ctor.const` | A constructor is not a constant expression (`$const` initialisers, array lengths, `$case` labels: `not a constant expression`); it is allowed in a `$static` initialiser (section 8). |

A constructor used as a statement (`E::A(1);`) is evaluated and discarded, like any expression statement the compiler accepts at level 1c.

## 5. Method-call sugar and overloading (F2.06, F2.07)

### 5.1 Heads (`head.def`)

The **head** of a type is a 64-bit word. `flat(T)` is the type word of `T` for a scalar, struct, fieldless enum, payload enum or function pointer type (so `flat` distinguishes `int32` from `int64` and one struct from another, but sees `usize` as `uint64`), and only the kind code for `&U`, `&[U]`, `str` (the slice of `uint8`) and `Arr`. Then:

| Type | Head |
| :--- | :--- |
| scalar, struct, enum, payload enum, `$fn` pointer | `flat(T)` |
| `&U` | `HD_REF` + `flat(U)` (one level of pointee, never deeper) |
| `&[U]` and `str` | `HD_SLICE` + `flat(U)` |
| `Arr[U:N]` | `HD_ARRAY` + `flat(U)` (the length is ignored) |

`HD_REF`, `HD_SLICE`, `HD_ARRAY` are the constants of `LADDER_INTERFACES_D.md` section 3 (high byte of the word). An integer literal used as a receiver or first argument has the head of `int64` (`OS-22`). The head is recomputed from the parameter type table whenever it is needed; no new symbol word stores it.

### 5.2 Declaring overloads (`over.declare`)

With feature `overloads` on, a second `$fn` whose name equals the name of an existing **function** is accepted when both functions have at least one parameter and the heads of their first parameters are different. Then the name denotes an **overload set**: its members are the functions of that name, each with its own symbol record, code label and body; the set is found through the first declared member, which carries the flag `SYF_OVERLOADED` once the set has two members. Everything else keeps its level-1 meaning:

| Case | Result |
| :--- | :--- |
| equal first-parameter heads (`f(int64 a)` and `f(int64 a, int64 b)`, or two identical declarations) | `function is defined twice` (the level-0 text, reported as before at the second definition) |
| a function without parameters and any other function of the same name (in either order) | `overload.noparam` at the later name |
| a name that is already a struct, buffer, constant, static, enum or prelude variant | the level-0 clash message `function name is already declared as something else`, or the clash message of the later declaration |
| `main` | has no parameters, so any second `main` is `overload.noparam` |
| feature `overloads` off, or level 1 | the level-1 behaviour (`function is defined twice` for every repetition) |

The pre-scan registers every member with its signature (as it registers every function today), so calls that precede the definition resolve. Members are emitted in declaration order: the label numbers and the code are those of the same program with the members renamed to distinct names (the corpus relies on this for byte-identical twins).

### 5.3 Resolving a call of a set (`over.call`)

A direct call `f(a, ...)` of a name that denotes a set is resolved after its arguments were parsed: the member whose first parameter head equals the head of the type of the first argument is the callee. No member matches (including a call with no arguments) is `overload.none` at the name. The usual checks then run against the chosen member (`wrong number of arguments in call`, `type.mismatch` per argument). A call of a name that is not a set is not changed. `&f` of a set is `overload.address` (a set has one name for all its members, so the value would be ambiguous). The first argument is evaluated exactly once, as part of the argument list, whichever member is chosen.

### 5.4 Resolving a method call (`method.resolve`; algorithm of the ladder text 3.8.1 with the rules pinned)

For `x.f(args)` (the postfix `.` `IDENT` followed by `(`), with `X` the static type of `x` (an integer literal is typed `int64`):

1. **Field first.** If `X` is a struct, or `&S` with `S` a struct, and `S` has a field named `f`, or if `X` is an array, slice or `str` and `f` is `len` or `ptr`, the construct is not a method call: it is the field access and call of level 1c (`s.cb(args)` through a function-pointer field; `call.value` when the field is not one; `s.len()` is `call.value`). A hit by name decides: the compiler never looks for a function named `f` in this case (`OS-21`).
2. **Candidates.** Collect the functions named `f` (all members of the set, or the single function) that have at least one parameter and whose first parameter `P` satisfies one of:
   - (a) exact: `head(P) = head(X)`; the receiver is passed as it is;
   - (b) auto-reference: `head(P) = HD_REF + flat(X)` (the parameter is `&X`); the receiver is passed as `&x`;
   - (c) auto-dereference: `X` is `&T` and `head(P) = flat(T)`; the receiver is passed as the value `*x` (a copy for an aggregate).
3. **Choice.** No candidate: `method.none` at the method name. More than one candidate (it happens only when members of a set differ in reference shape: `f(S)` and `f(&S)` for a receiver `S`): `method.ambiguous` at the method name. Exactly one: rewrite `x.f(args)` to `f(adjusted x, args)` where the adjustment is the identity (a), `&x` (b) or `*x` (c).
4. **Receivers.** Case (b) needs `x` to be an lvalue (a variable, parameter, field of an lvalue, array or slice element, dereference): otherwise `method.receiver.lvalue` at the method name (raised only when the unique candidate is of kind (b)). A call result, a constructor or an array literal is not an lvalue. The chain `a.f().g()` is legal when `g` takes its receiver by value or by exact match.
5. **After the rewrite** the call is an ordinary direct call: count and type checks, aggregate argument copies, the result temporary, and the order of evaluation of `f(x, args)` (the receiver is evaluated first, as the first argument).

Method sugar works on every type: `n.abs()` for an `int64` with `$fn:"abs"(int64 v)`, `s.size()` for a struct, `e.name()` for an enum or payload enum, `v.sum()` for `&[int64]`, `p.f()` for `&S` with `f(&S)`. Since the check is on the head only, the argument conversions of an ordinary call (an `int32` receiver for an `int64` parameter) do not apply to the receiver: `(x as int64).f()` is how a program converts (`OS-20`).

## 6. The prelude attribute (F2.05)

`$enum: Name @lang("option") { None, Some(T) }` and `$enum: Name @lang("result") { Ok(T), Err(E) }` mark an enum as the program's option or result type. The shapes are fixed at level 2 (the types are concrete; the generic spellings of level 3 reuse the same markers): option has exactly the variants `None` (unit) then `Some` (one tuple field); result exactly `Ok` then `Err`, each with one tuple field; anything else is `prelude.shape`. The tags are therefore `None` 0, `Some` 1, `Ok` 0, `Err` 1. At most one enum carries each marker in a program including its imports (`prelude.duplicate`).

The variants of a marked enum are registered as **global names**: `None`, `Some`, `Ok` and `Err` mean `Name::None` and so on in expressions and patterns, in addition to the qualified spelling, wherever the lookup of a name reaches the globals. A local or parameter of the same name hides the global (variables are looked up first, as for every global name). The registration is made by the pre-scan, so a use before the declaration resolves. Clashes with functions, structs, buffers, constants, statics and enums are the level-0 clash messages. A program that declares no marked enum has no prelude names.

## 7. The `$match` statement (F2.03, F2.04)

### 7.1 Scrutinee

`$match: e { ... }` evaluates `e` **once**. The type of `e` selects the kind of match:

| Type of `e` | Patterns | Coverage required (F2.04) |
| :--- | :--- | :--- |
| payload enum `E` | variant patterns of `E`, `_` | every variant once, or `_` |
| `&E` with `E` a payload enum | as above; `e` is dereferenced once (`OS-12`) | as above |
| fieldless enum `F` (level 1c) | `F::V`, `_` (a variant pattern has no payload) | every variant once, or `_` |
| integer type (`int8` to `uint64`, `usize`, `isize`) | integer and character literals, `_` | `_` is required |
| `bool` | `true`, `false`, `_` | both literals, or `_` |
| anything else (struct, array, slice, `str`, `ptr`, other pointers, function pointers, `void`) | none | `match.scrutinee` at the first token of `e` |

An integer literal as the scrutinee is typed `int64` (`$match: 1 { ... }` is legal). The scrutinee is parsed with brace constructors disabled (grammar note 2).

### 7.2 Patterns and arms

| Rule | Statement |
| :--- | :--- |
| `match.pattern.type` | A variant pattern of another enum, a variant pattern on an integer or `bool` scrutinee, a literal pattern on an enum, `true`/`false` on an integer and an integer literal on a `bool` are `match.pattern.type` at the first token of the pattern. An unknown variant of the right enum is `unknown enum variant` (level 1c), an unknown enum name `unknown name`. |
| `match.pattern.shape` | The pattern's shape must equal the variant's: tuple variants bind exactly their number of positions (`E::V(a)` for `V(int64, int64)` is a shape error, `E::V(a, b)` for a named variant too), named variants use braces, unit variants use neither, and a payload variant written bare (`E::V =>`) is a shape error at the token after the name (the `=>` token when nothing follows). |
| `match.pattern.field` | In a named pattern an unknown field name is `match.pattern.field`; a field named twice is `match.pattern.duplicate`; a pattern that neither names every field nor ends with `..` is `match.pattern.incomplete` at the closing brace. |
| `match.literal` | An integer or character literal pattern must fit the scrutinee type (`int8`: -128 to 127, `uint16`: 0 to 65535, and so on; a negative literal for an unsigned type fails): `match.literal.range` at the literal. |
| `match.arm` | An arm is `pattern => block`; the arms are separated by commas, a comma after the last arm is optional, a missing comma is `expected ','`, a missing arrow `expected '=>'`, a missing block `expected '{'`. At most 4096 arms (`match.arms.many`, reported at the first arm past the limit). An empty arm list is `match.empty` at the closing brace. |
| `match.unsupported` | Any pattern form of the set F2.08 (grammar section 8): `match.pattern.unsupported` at the first offending token. |

### 7.3 Bindings (`match.bind`; decision `OS-10`)

A variant pattern with bindings declares **locals** in the scope of the arm's block, in pattern order, one frame block per binding (`ceil(size / 8)` slots, at least one). Each is initialised at arm entry with a **copy** of the corresponding payload field, converted to nothing (the local has exactly the field's type; a field narrower than 64 bits is loaded with its access kind, so the local holds the canonical value). The bindings are ordinary mutable locals: assigning to one never changes the scrutinee; a payload field of aggregate type (a struct, a payload enum, an array) is copied into the binding's block. `_` binds nothing and reads nothing. The names obey the local rules: a name already declared in the function (a local, parameter, or a binding of an enclosing arm) is `redefinition of a parameter or local variable in the same function`; a name repeated in one pattern is `match.binding.duplicate` at the second occurrence; the bindings of different arms are in sibling scopes and may reuse names. A binding named like a global (function, struct, constant, prelude variant) is allowed (`OD-22` of level 1a).

### 7.4 Exhaustiveness and reachability (feature `exhaustiveness`; decision `OS-11`, `OS-13`)

Arms are examined in source order as each pattern has been parsed; a pattern covers: a variant pattern, one variant; a literal pattern, one value; `_`, everything not covered before it.

| Rule | Statement |
| :--- | :--- |
| `exh.duplicate` | A variant or literal pattern that equals an earlier arm's pattern is `match.duplicate` at its first token. (Two arms for one variant are an error even when their bindings differ; there are no guards.) |
| `exh.after` | An arm after a `_` arm is `match.unreachable` at the first token of that arm. |
| `exh.useless` | A `_` arm when every variant of the enum (or both `bool` literals) is already covered is `match.unreachable` at the `_`. For integers `_` is never useless. |
| `exh.missing` | After the last arm, a `$match` with no `_` that does not cover every variant (enum scrutinee), both literals (`bool`) or that has an integer scrutinee is `match.missing` at the closing brace. The message is the fixed text of the table followed by one space and the missing cases separated by `, `: the variant names in **declaration order**, `false` before `true`, or `_` for an integer scrutinee. The full message is cut at 300 bytes with the `...` marker of the diagnostics part, deterministically. |
| `exh.order` | Errors of one arm are raised in this order, all when its pattern has been read and before `=>`: pattern shape and field errors, `match.binding.duplicate`, `match.duplicate`, `match.unreachable`. |
| `exh.off` | With feature `exhaustiveness` off none of `match.duplicate`, `match.unreachable`, `match.missing` is raised; a value that matches no arm leaves the `$match` without executing an arm (as `$switch` without a matching label). The feature is a development switch and is on at level 2 by default. |

### 7.5 Evaluation and lowering (`match.eval`)

1. The scrutinee is evaluated once and stored in a hidden frame slot: for an aggregate (payload enum) its **address** (an lvalue is not copied: the address of the variable or of the dereferenced object is kept; a call result or constructor keeps the address of its temporary); for a scalar its canonical value.
2. The arms are tested in source order. A variant arm loads the tag (`mov eax, dword [rax]`, the row `load_uint32`), compares it with the arm's tag (`cmp rax, imm32`, the row `cmp_rax_imm32`) and jumps to the next arm's test when different (`jne rel32`). A literal arm compares the value in the slot with the literal (`cmp rax, imm32` when the literal fits a sign-extended 32 bits, else `mov rcx, imm64` and `cmp rax, rcx`) and jumps to the next test when different. A `_` arm has no test.
3. When an arm is chosen, its bindings are initialised in pattern order (address of the scrutinee plus the field offset, load by the field's access kind, store into the binding's slot; aggregate fields by `rep movsb`), then the block runs, then (except after the last arm) a jump to the end of the `$match`.
4. When no test succeeds (impossible when coverage was checked and the object holds a real tag; possible for memory that holds a tag that is no variant, written through pointer casts, or with `exhaustiveness` off) control continues after the `$match`.
5. The arms' blocks are ordinary blocks: `$ret`, `$break` and `$continue` act on the enclosing function and loops; there is no fall-through between arms. `$match` is not a loop and `$break` directly inside it with no enclosing loop is the level-0 message. No temporary stays on the machine stack across the arm bodies (the scrutinee lives in its slot), so the parity rules of level 1a hold unchanged.
6. The scrutinee address of an lvalue stays valid during the dispatch; since the bindings are copied before any arm statement runs, the body may freely modify or reassign the matched object.

## 8. Static data

A `$static` of a payload enum type may be initialised with a constructor whose values are constants of the static-initialiser grammar of level 1c (`static.init`): `$static: Shape s <- Shape::Circle(9);`, `<- Shape::Rect { w: 2, h: 3 }`, `<- Shape::Dot`. The initialiser is flattened to leaf records like a struct: one leaf for the tag (width 4, offset 0, omitted when the tag is 0 because zero words are not stored) and the leaves of the payload fields at their offsets from the object start; the limit `STATIC_LEAF_MAX` and the messages `static.initializer`, `static.initializer.size` are those of level 1c. A `$static` without initialiser is zero filled (tag 0 with every payload byte 0). A payload enum nested in a struct, array or other payload in an aggregate initialiser follows the same rules. `&Shape::Dot`-style addresses of temporaries are not constants.

## 9. Evaluation order (summary)

| Construct | Order |
| :--- | :--- |
| `E::V(a, b)` | zero fill, tag, then `a` with its store, then `b` |
| `E::V { f: a, g: b }` | zero fill, tag, then the values in the order written |
| `$match: e { ... }` | `e` once into the hidden slot, tests in arm order, bindings in pattern order, the block, the jump to the end |
| `x.f(a, b)` | `x` (adjusted), `a`, `b`, call (exactly `f(x, a, b)`) |
| overloaded `f(a, b)` | `a`, `b`, then the member is chosen (compile time), call |
| `$var: E e <- v;`, `e <- v;` | `v` then the copy, as every aggregate |
| `$ret v;` (payload enum) | `v` then the copy into the caller's object, as every aggregate |

## 10. Lowering: node kinds and hook sequences

New node kinds (layouts in `LADDER_INTERFACES_D.md` section 6.3). Existing hooks are reused wherever the bytes equal the written-out lower form.

| Node | Hook sequence |
| :--- | :--- |
| `ND_SUM_LIT` | `cg_slot_new()` `m` times (or the recorded block) ; `xm_zero_fill(k, m)` ; the tag store: `lea rax, [block]` ; `mov ecx, tag` (`mov_ecx_imm32`) ; `mov [rax], ecx` (`static_store_dword`) ; per `ND_AGG_ITEM`: `value` ; `cg_narrow(K)` ; `xm_store_open(shape)` ; `blk` ; `xm_field_address(offset)` ; `xm_store_close(shape, ...)` ; finally `blk` |
| `ND_MATCH` | `scrutinee` ; `cg_local_store(slot)` (hidden slot) ; per arm the tests and bindings of section 7.5 (`load_uint32` of the address held in the slot, `cmp_rax_imm32`, `jne_rel32`, binding loads with `xm_load` and stores with `cg_local_store`, aggregate bindings by `xm_copy_open`/`xm_copy_close`) ; the end jumps are a chain of pending jumps like the arm exits of `$switch` (`xg_switch_open`/`xg_switch_close` pattern, chain heads in `RG_TMP`, rewound at the end) |
| `ND_MATCH_ARM`, `ND_MATCH_BIND` | handled by `ND_MATCH` (never walked alone) |
| payload enum `ND_LOCAL`, `ND_PARAM`, `ND_VAR`, `ND_ASSIGN`, `ND_RET`, `ND_MEM_STORE`, `ND_AGG_COPY`, `ND_CALL` | exactly as for a struct (the walker tests `mt_is_aggregate`, which includes `TY_SUM`) |
| method call, overloaded call | `ND_CALL` of the chosen record; receivers adjusted with `ND_ADDROF`/`ND_DEREF` |

## 11. Limits (summary)

255 variants of a payload enum, 255 payload fields of a variant, `OBJECT_MAX` bytes per payload enum, 65536 bytes per payload enum in a frame, 4096 arms per `$match`, 255 parameters and arguments (the receiver counts), 65536 static leaves. Everything else is the limit of the lower levels.

## 12. Library surfaces

Level 2 adds none. The libraries of `../lib/` compile unchanged at level 2 (their pragma `$lang: 1;` is accepted in an imported unit when the root is at level 2, `unit.level` of section 13) and produce the same bytes. The option and result library types belong to level 3 (generic enums); a level-2 program that needs one declares its own concrete enum with `@lang`.

## 13. Interaction with levels 0 to 1c, and the pinning rules

Level 0 and level 1 never change: with no level, `--lang 0` or `--lang 1` no feature of this document is on, no hook of level 2 is reached other than its guards, and every program, option, output, dump and diagnostic is what the compiler produced before. A program of level 1 compiled at `--lang 2` produces **the same bytes** (the corpus proves it, below). The only differences at level 2:

| Id | Case | Reason |
| :--- | :--- | :--- |
| `chg.match` | `$match` is a keyword; `=>` and `@` are tokens | the new constructs; at level 1 they were `unknown $-keyword`, `=`/`>` errors and `invalid character in source` |
| `chg.sum` | enum variants may have `(` or `{` after the name; `E::V(...)` and `E::V { ... }` build values; `E::V` of a payload enum is a value | at level 1 these were `expected '}'` and `called value is not a function pointer` |
| `chg.method` | `x.f(a)` where `f` is not a field is a method call (or `method.none`) | at level 1 it was `unknown struct field` or `field access on a value that is not a struct` |
| `chg.overload` | a second function of a name with a different first-parameter head is accepted | at level 1 it was `function is defined twice` |
| `chg.unitlevel` | an imported unit may carry a pragma that is **at most** the effective level (`unit.level` of `language_ladder.md` `lev.units` said: equal) | so that the libraries (`$lang: 1;`) import into a level-2 root; a pragma above the effective level, and a pragma on a unit imported by a level-1 root, are rejected as before |
| `chg.names` | the variants of a prelude enum are global names | the prelude |

Everything else keeps its meaning: the layout, the aggregate rules and the diagnostics of fieldless enums, structs, function pointers and statics; `$switch` over fieldless enums; the narrowing sites; the call convention.

**Pinning rules.**

1. No program of level 1 needs pinning: level 2 is opt-in by `--lang 2` or `$lang: 2;`. The harness runs the existing categories with the level their `.flags` name (default 1) as before.
2. The category `level_one_unchanged_at_level_two` compiles every accepted case of the categories of levels 1a, 1b and 1c with `--lang 2` replacing the level of the case and requires bytes identical to the `--lang 1` output; for rejected cases it requires the `--lang 1` diagnostic except for the cases of the table above (a short allow list of programs whose rejection is `chg.sum`, `chg.method` or `chg.overload`, each with its expected level-2 line).
3. The libraries `mem`, `str`, `hash`, `fmt`, `diag` are compiled at `--lang 2` by the category `library_at_level_two` and give the same bytes as at `--lang 1`.
4. A level-2 construct is written only in new corpus cases (categories of `LADDER_INTERFACES_D.md` section 10); no existing case is edited.
5. `--feat` lists keep selecting single features: a level-1 list (ids 1 to 24) at `--lang 2` turns off every level-2 feature, which then behave as at level 1.

## 14. Verified current behaviour

All checked with the compiler built by `sh build_chain.sh` at `--lang 1` (level 2 is not implemented yet, so these are the behaviours the features replace and the `feature off` expectations):

| Program (one function `main` unless noted) | Result |
| :--- | :--- |
| `$enum: E { A(int64), B }` | `expected '}'` |
| `$match: 1 { _ => { } }` | `unknown $-keyword` |
| `$var: int64 x <- 1; $ret x => 2;` | `expected ';'` |
| `$var: int64 x <- 1; $ret x @ 2;` | `invalid character in source` |
| `$fn:"f"(int64 x)`, `$var: int64 v <- 3; $ret v.f();` | `field access on a value that is not a struct` |
| `$struct:S { int64 a; }`, `$fn:"g"(S s) -> int64 { $ret s.f(); }` | `unknown struct field` |
| `$struct:S { int64 a; }`, `$var: S s; $ret s.len();` | `unknown struct field` |
| `$var: Arr[int64:2] q; $ret q.len();` | `called value is not a function pointer` |
| two functions `f(int64 x)` and `f(uint8 x)` | `function is defined twice` |
| `$struct:S { int64 a; }` and `$fn:"S"() -> int64 { ... }` | `function name is already declared as something else` |
| `$enum: E { A, B }` and `$ret E::A(1);` | `called value is not a function pointer` |
| `$enum: E { A, B }`, `$var: E e <- E::A; $ret e == E::B;` | accepted (a fieldless enum compares by value) |
| `$var: int64 x <- 1; $var: int64 x <- 2;` | `redefinition of a parameter or local variable in the same function` |
| `$var: int64 _ <- 4; $ret _;` | accepted (`_` is an identifier) |
| `$enum: E { A, B }` and a `$switch` over it with one `$case` and no `else:` | `the switch does not cover every variant and has no else` |
| `$lang: 1;` as the first statement of the root with the default level | accepted |

## 15. Worked byte sequences

Each listing was produced by assembling the instructions with GNU `as` (Intel syntax) and reading the bytes back (`objdump -D`); frame displacements assume the slots stated; `R` marks a `rel32` filled by label patching. The shape used: `$enum: Shape { Dot, Circle(int64), Rect { int32 w; int32 h; } }` (size 16, two slots). **Level 2 adds no machine-code row**: every sequence is composed from the rows of the lower tables (`mov_ecx_imm32`, `static_store_dword`, `load_uint32`, `cmp_rax_imm32`, `jne_rel32`, `mov_rcx_imm64`, `cmp_rax_rcx`, `address_imm64`, `rep_movsb`, `rep_stosq`, the frame rows and the field rows), so no table and no generator change is needed (`OS-25`).

**M1: `Shape::Circle(5)`** (temporary block at `rbp-32`, slots 1 and 2): `488d7de0 31c0 b902000000 f348ab` zero fill ; `488d45e0` `lea rax,[rbp-32]` ; `b901000000` `mov ecx,1` ; `8908` `mov [rax],ecx` (the tag) ; `b805000000` `mov eax,5` ; `50` ; `488d45e0` ; `488d4008` `lea rax,[rax+8]` ; `4889c1` ; `58` ; `488901` `mov [rcx],rax` ; `488d45e0` (the value). Hex: `488d7de031c0b902000000f348ab488d45e0b9010000008908b80500000050488d45e0488d40084889c158488901488d45e0`.

**M2: the test and binding of the arm `Shape::Circle(r) => ...`** (scrutinee address in the slot at `rbp-8`, binding `r` in the slot at `rbp-16`; the arm body follows): `488b45f8` `mov rax,[rbp-8]` ; `8b00` `mov eax,[rax]` ; `483d01000000` `cmp rax,1` ; `0f85 R` `jne next arm` ; `488b45f8` ; `488d4008` `lea rax,[rax+8]` ; `488b00` `mov rax,[rax]` ; `488945f0` `mov [rbp-16],rax`. Hex with a zero `rel32`: `488b45f88b00483d010000000f8500000000488b45f8488d4008488b00488945f0`.

**M3: the bindings of `Shape::Rect { w, h } => ...`** (`w` at `rbp-24`, `h` at `rbp-32`; both `int32`, offsets 8 and 12): `488b45f8` ; `488d4008` ; `486300` `movsxd rax, dword ptr [rax]` ; `488945e8` ; `488b45f8` ; `488d400c` `lea rax,[rax+12]` ; `486300` ; `488945e0`. Hex: `488b45f8488d4008486300488945e8488b45f8488d400c486300488945e0`. The test of this arm (tag 2) is `488b45f88b00483d020000000f85 R`.

**M4: an aggregate binding** (a payload field of a 16-byte struct type at offset 8, binding block at `rbp-40`): `488b45f8` ; `488d4008` ; `50` ; `488d45d8` ; `4889c7` ; `5e` ; `b910000000` ; `f3a4`. Hex: `488b45f8488d400850488d45d84889c75eb910000000f3a4`.

**M5: integer arms** (scrutinee value in the slot at `rbp-8`): literal 7: `488b45f8` `mov rax,[rbp-8]` ; `483d07000000` `cmp rax,7` ; `0f85 R`. Literal -1 (it fits a sign-extended 32 bits): `488b45f8 483dffffffff 0f85 R`. Literal `0x123456789` (it does not): `488b45f8` ; `48b9 8967452301000000` `mov rcx,imm64` ; `4839c8` `cmp rax,rcx` ; `0f85 R`. Hex of the last with a zero `rel32`: `488b45f848b989674523010000004839c80f8500000000`.

**M6: `$static: Shape s <- Shape::Circle(9);`** at segment offset 32 (the segment addresses are shown as offsets that the `FX_BSS` fix-up completes): the tag leaf, width 4, then the payload leaf, width 8 at offset 40: `48b8 2000000000000000` ; `48b9 0100000000000000` ; `8908` ; `48b8 2800000000000000` ; `48b9 0900000000000000` ; `488908`. Hex: `48b8200000000000000048b90100000000000000890848b8280000000000000048b90900000000000000488908`.

**M7: method sugar and overloads have no bytes of their own.** `x.f(a)` with `$fn:"f"(S s, int64 a)` is the sequence of `f(x, a)`; `s.f()` with `$fn:"f"(&S p)` is the sequence of `f(&s)`; `n.size()` with `size` overloaded for `int64` and `&[uint8]` is the sequence of the call of the member chosen. The corpus compares the bytes of such a program with the bytes of its written-out twin (same function order, renamed members).
