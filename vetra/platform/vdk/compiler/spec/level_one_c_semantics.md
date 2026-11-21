# Language level 1c: typing, layout, calling convention, evaluation and lowering

Normative. Syntax: `level_one_c_grammar.md`. Messages: `level_one_c_diagnostics.md` (catalogue keys such as `struct.empty`). Hooks named here are defined in `../parts/ladder/contracts/LADDER_INTERFACES_C.md`. Byte sequences are in `ladder_templates_c.table` (each row assembled with GNU `as` and decoded with `objdump`) and in the tables of the lower levels that are reused. Statements about levels 0, 1a and 1b were checked against the bootstrap compiler built by `sh build_chain.sh` (section 15). Decisions that the conventions leave open or in conflict are the rows `OC-nn` of `ladder_owner_decisions_c.md`.

## 1. Overview of the value model

Level 1c adds one value shape to the three of level 1b (scalar, fat, array): the **aggregate by value**. A struct and an array are aggregates; both are copied by assignment, passed by value and returned by value. Every value is still produced by the one-pass tree walk; the frame is still a row of 8-byte slots; the largest alignment of any type is 8, so the slot grid is enough for every object.

| Shape | Types | In registers | In the frame | In memory |
| :--- | :--- | :--- | :--- | :--- |
| scalar | integer kinds, `bool`, `ptr`, `&T`, `$fn` pointers, enums | `rax`, canonical | 1 slot | natural width |
| fat | `&[T]`, `str` | `rax` pointer, `rdx` count | 2 slots | 16 bytes |
| aggregate | struct, `Arr[T:N]` | `rax` = **address** of the bytes (an aggregate is never in registers) | `ceil(size / 8)` slots (a block), at least 1 | `size` bytes at natural offsets |

A struct is a **value type** when feature `structvalues` is on (`chg.structvalue`, section 14). With it off, a struct is the record pointer of levels 0 to 1b (8 bytes per field, no copy). Everything below about structs assumes F1.30 on unless stated.

## 2. Types, layout and type words

### 2.1 Type kinds and type words

| Rule | Statement |
| :--- | :--- |
| `typ3.kinds` | New type kinds: `TY_FNPTR` (17, function pointer), `TY_FNARGS` (18, an internal list node, never the type of a value), `TY_ENUM` (19), `TY_ARRLIT` (20, the pending type of an array literal, never interned). A struct stays `TY_STRUCT` (7): the type word carries `1 + index` of the struct's symbol record in its high half, as at level 0, so type equality is word equality for every kind. |
| `typ3.fnptr` | The type `$fn(P1, ..., Pn) -> R` is interned in the type table of level 1b with a chain of records: a record of kind `TY_FNARGS` has element = the type word of one parameter, length = the type word of the next `TY_FNARGS` record (0 at the end), size 0; the list is built from the last parameter backwards so equal lists intern to the same word; the `TY_FNPTR` record has element = the result type word (`TY_VOID` when the arrow is missing), length = the type word of the first `TY_FNARGS` record (0 for no parameters), size 8. Two spellings of one signature therefore have one type word. A parameter type is any non-void value type (aggregates and fat types included); `void` is `void is not a valid parameter type`. |
| `typ3.enum` | An enum has one record of kind `TY_ENUM`: element = the type word of the underlying integer type, length = the index of the enum's symbol record, size = size of the underlying type. Two enums with equal variants are different types. |
| `typ3.arrlit` | An array literal node has type `TY_ARRLIT` until a store site converts it (`typ3.convert` rule 6); a `TY_ARRLIT` anywhere else (an operator operand, an inferred `$var`, a condition, an index base) is `literal.array.context`. |

### 2.2 Size, alignment, access kind (extends level 1b section 2.2)

| Type | `$sizeof` | `$alignof` | Access kind |
| :--- | :-: | :-: | :--- |
| struct `S` (F1.30 on) | the natural size of section 2.3 | the largest field alignment | `AK_NONE` (the value is the address; a copy moves `$sizeof` bytes) |
| struct `S` (F1.30 off) | 8 * fields | 8 | `AK_WORD` (level 1b) |
| `$fn(...) -> R` | 8 | 8 | `AK_WORD` |
| enum with underlying type `T` | `$sizeof(T)` | `$alignof(T)` | the access kind of `T` |
| `&S`, `&[S]`, `Arr[S:N]`, `$buf[S:N]` | as for every `&T`, slice, array and buffer; the element size is the natural size of `S` | | |

`$sizeof(S)` and `$alignof(S)` are constant expressions once the layout of `S` is known (section 2.3: from the second pre-scan pass on; in the first pass a `$sizeof(S)` constant is left to the main pass, as level 1b does).

### 2.3 Natural layout of a struct (`typ3.layout`; decision `OC-02`)

| Rule | Statement |
| :--- | :--- |
| `layout.fields` | Fields keep their declaration order. Field `k` has offset `round_up(end of field k-1, alignof(type k))` (the first at 0). The alignment of the struct is the largest field alignment; its size is the end of the last field rounded up to that alignment. A struct has at least one field (`struct.empty`) and is never smaller than 1 byte. |
| `layout.types` | Field types may be any type except `void`: scalars (natural width), `&T`, slices and `str` (16 bytes, alignment 8), arrays (`N * sizeof`, element alignment), structs by value (their size and alignment), function pointers, enums. A struct may not contain itself by value, directly or through other structs (`struct.recursive`); self-reference goes through `&S`. |
| `layout.padding` | Padding bytes between fields and at the end have no defined value, except that they are zero in objects created zero filled (`$var: S s;`, `$static`, `$buf`, aggregate literals, section 6). Copies move the padding. |
| `layout.size` | A struct larger than `OBJECT_MAX` is `struct.size` (`E1044`). |
| `layout.lazy` | The layout of a struct is computed on first demand, memoised in the struct's symbol record (`SM_SIZE` = size, `SM_ADDR` = alignment, flag `SYF_LAID`) and in the field records (`SM_ADDR` = byte offset; at level 0 it is 8 times the index). Demand is possible from the second pre-scan pass on (all structs and their field types are registered by the first pass); a struct whose field types are unreadable is left to the main pass, which reports the error in source order. |

Worked layouts (the oracle values of the category `struct_layout`; hand computed, each re-derived with the formulas above):

| Declaration | Offsets | Size | Align |
| :--- | :--- | :-: | :-: |
| `{ uint8 a; int32 b; int64 c; }` | 0, 4, 8 | 16 | 8 |
| `{ uint8 a; uint16 b; uint8 c; }` | 0, 2, 4 | 6 | 2 |
| `{ int64 x; uint8 y; }` | 0, 8 | 16 | 8 |
| `{ uint8 t; S s; }` with the first struct above as `S` | 0, 8 | 24 | 8 |
| `{ str name; int32 id; }` | 0, 16 | 24 | 8 |
| `{ $fn(int64) -> int64 f; uint8 k; }` | 0, 8 | 16 | 8 |
| `{ Arr[uint8:3] a; uint16 b; }` | 0, 4 | 6 | 2 |


### 2.4 Frame blocks of aggregates

| Rule | Statement |
| :--- | :--- |
| `frame.agg` | An aggregate local of size `n` is a block of `m = max(1, ceil(n / 8))` consecutive slots handed out together in tree order, as an array block of level 1b (`frame.block`): the address of the object is `cg_addr_of(k + m - 1)`. A block larger than 65536 bytes is `struct.frame` (`array.frame` for arrays). |
| `frame.temp` | Hidden temporaries are blocks allocated by the front end in tree order, never reused: one per aggregate literal, one per call with an aggregate result, one per by-value argument that is copied (section 8). Their slot is recorded in operand `d` of the node. |
| `frame.param` | A by-value aggregate parameter takes **one** argument slot holding the address of a private copy made by the caller (section 8); inside the callee the variable's address is the value of that slot (`cg_local_load(slot)`), not `lea`. A function with an aggregate result has the hidden result pointer in argument slot 0, so every declared parameter slot is one higher (`xb_param_slot`). |

## 3. Conversions and casts

| Rule | Statement |
| :--- | :--- |
| `typ3.convert` | The rule `typ2.convert` of level 1b gains these rules at a store site (initializer, assignment, `$ret`, argument, field initializer, store through a pointer, element store): **(1)** an aggregate converts only to the identical type word; the literal `0` no longer converts to a struct. **(2)** `$fn` types: identical word, or the literal `0` (the null function pointer, `OC-11`); a function pointer never converts to or from an integer, `ptr` or `&T` implicitly. **(3)** an enum converts only to the identical enum; no integer, not even a literal, converts to an enum. **(4)** a struct literal is its own struct type, converted by (1). **(5)** an array literal node (`TY_ARRLIT`) is converted element by element to the element type of the target array type (each element by this whole rule, so nested literals recurse), its length must equal `N` (`literal.array.length`), and the node is retyped in place to the target type. **(6)** everything else is `type.mismatch` (`E1000 type mismatch`). A mismatch involving a struct at an argument site is reported at the first token of the argument. |
| `typ3.cast` | `e as T` extends `typ2.cast`: enum source with an integer target: legal, the discriminant narrowed to `T`; any source with an enum target: `cast.invalid` (`invalid cast`); function pointer to or from an integer or `ptr`: legal, identity (`OC-11`); struct source or target: `cast.invalid`. |
| `typ3.null` | `p <- 0` and `p == 0` are accepted for a function pointer (a null pointer); calling it is the program's fault, no check is made. |

## 4. Typing of operators

| Rule | Statement |
| :--- | :--- |
| `typ3.struct.operand` | A struct operand of any unary or binary operator (including `==` and `!=`) is `struct.operand`. Whole-struct comparison does not exist (`OC-03`). |
| `typ3.fnptr.operator` | A function pointer takes `==` and `!=` against a function pointer of the same type or the literal 0, and conditions (non-null test); every other operator is `arith.pointer`. |
| `typ3.enum.operator` | An enum takes `==` and `!=` against the same enum only (result `bool`); every other operator or operand mix is `enum.operator`. In a condition position an enum is rejected the same way. |
| `typ3.field` | `s.f` has the declared type of the field. `s` is any expression of struct type (a variable, a parameter, a field, an element, a dereference, a call result, a literal) or of type `&S` (the pointer is followed once, `OC-06`). `p.f` where `p` is `&&S` is `field access on a value that is not a struct`. An unknown field is the level-0 `unknown struct field`. |
| `typ3.ref.struct` | `&s` for a struct variable, parameter, field or element has type `&S`; `&s.f` has type `&T` for any field type (a narrow field is addressable now: its memory has its natural width, so `address.narrow` is no longer raised for fields of value structs; it still applies to narrow locals and parameters). `&param` of an aggregate parameter is the address of the private copy. |

## 5. Expressions

### 5.1 Field selection and indexing

`b.f` evaluates `b` to the address of the aggregate (rax), then adds the field offset (`lea rax,[rax+off]`, omitted at offset 0, row `lea_rax_field_d8/d32`), then loads by the access kind of the field type (`xm_load`; `AK_NONE` leaves the address for an aggregate field, `AK_FAT` loads `rax:rdx`). For `&S` the pointer value is the address. A call result or literal base is the address of its hidden temporary. Indexing an element of an array of structs, `a[i]`, yields the element address (as an array element of array type in level 1b); `a[i].f` chains. The bounds check of level 1b applies unchanged to `Arr[S:N]` and `&[S]`.

### 5.2 Address-of, dereference

`*p` with `p: &S` is an lvalue of struct type whose value is `p` (`AK_NONE`: no load). `&*p` is `p`. `(*p).f` and `p.f` are the same node chain (`p.f` inserts the dereference). `&x` for a struct local is `cg_addr_of(k + m - 1)`; for a struct field `base ; lea_rax_field`. The pointer-to-record uses of level 1b (`ptr` holding a record) stay legal through `ptr`.

### 5.3 Function values and indirect calls (F1.33)

| Construct | Meaning |
| :--- | :--- |
| `&name` | the node `ND_FNADDR`: type `$fn(P...) -> R` derived from the signature of function `name`, value = the absolute code address. `mov rax, imm64` (row `address_imm64`) with the fix-up kind `FX_CODE` and the function's label; the final immediate is `0x4000B0 + code offset of the function` (`ELF_ENTRY + em_label_offset(label)`), resolved by `im_resolve` after layout. A function that was never defined is `function <name> is not defined` (tag 4, line of the `&`). No relocation exists in the output. |
| `v(a1, ..., an)` | `v` any postfix expression of function pointer type; the arguments are checked against the parameter types by `typ3.convert`, the count against the pointer type (`wrong number of arguments in call`); the result type is `R`. A value that is not a function pointer is `call.value`. |
| evaluation | **arguments first, left to right, then the callee expression, then the call** (`OC-10`). Lowering: each argument as a direct call (aggregate arguments copied, results by the hidden pointer, section 8); the callee value in `rax`; `mov r11, rax` (row `indirect_target`); the pops of the argument registers (`cg_pop_args`); the alignment pad rule of `cg_call` (the count of waiting temporaries after the pops); `call r11` (row `call_r11`); the pad removal. A call with more than six argument slots uses the stack area of level 1a (`xg_call_open` ... close) with the same sequence. `r11` is not an argument register and no pop touches it. |
| identity | `==` compares the code addresses; the compiler may place two functions at distinct addresses only; an inlined or merged function does not exist at this level. |
| calling convention | a call through a pointer is byte for byte the convention of a direct call (`frame.args`, `frame.push` of level 1b, the hidden result pointer of section 8). The value is the address of the function's first byte (the `push rbp` of the prologue). |

### 5.4 Enumerations (F1.34)

`Name::V` is an `ND_INT` of the enum type with the discriminant as value (`cg_int`, constant in `rax`, canonical for the underlying type: zero extended for unsigned, sign extended for signed). It is also a constant expression (`$const`, array lengths, `$case` labels). A `$const: Name C <- Name::V;` has the enum type. `x as uint8` etc. converts as `typ3.cast`. A variable of enum type occupies one 8-byte slot with the canonical value; a field or element of enum type has the natural width of the underlying type.

## 6. Aggregate literals (F1.31)

| Rule | Statement |
| :--- | :--- |
| `lit.struct` | `S { f: e, g: e }` builds the struct in a hidden temporary of type `S` and has the value (address) of that temporary. Every field must appear **exactly once** (`literal.field.missing`, `literal.field.duplicate`; an unknown name is `unknown struct field`); the order in the literal is free. |
| `lit.order` | The temporary is zero filled first (`lea rdi` ; `xor eax, eax` ; `mov ecx, m` ; `rep stosq`, so padding is zero), then the field expressions are evaluated and stored **in source order**, each converted by `typ3.convert` to the field type, narrowed by the field's kind and stored at its offset with the width of the field (scalar, fat or aggregate store, `xm_store_open` / `xm_store_close`). Side effects therefore happen in the written order, regardless of the declaration order of the fields. |
| `lit.array` | `[a, b, c]` builds an array temporary the same way, element `i` at `i * sizeof`; the target type is known only at the converting site (`typ3.convert` rule 5). Its length must be `N` (`literal.array.length`). The zero fill happens when the literal is converted and lowered, not at parse time. |
| `lit.repeat` | `[v; N]` evaluates `v` once, converts it, and fills `N` elements: zero fill of the temporary, then `v` in `rax`, `lea rdi, [temporary]` ; `mov ecx, N` ; `rep stosb|stosw|stosd|stosq` by element size (`xa_rep_stosb` .. `rep_stosq`). The element type must be a scalar (`literal.repeat.element`); `N` is a constant of at least 1 (`literal.repeat.count`) that equals the array length. |
| `lit.copy` | A literal is stored into its destination by the ordinary aggregate copy (`$var: S s <- S { ... };` allocates `s`, evaluates the literal into the temporary, then copies; no copy elision, so the bytes are the same whether or not the destination is read by the literal's fields: `s <- S { a: s.b, b: s.a }` swaps correctly). |

## 7. Statements

### 7.1 Declarations

| Form | Meaning |
| :--- | :--- |
| `$var: S s;` | zero filled block (`xm_zero_fill`), no initializer (accepted for structs now; `$var: T x;` stays `expected '<-'` for scalars, pointers, function pointers and enums) |
| `$var: S s <- e;` | `e` converted by `typ3.convert` (identical struct), its address evaluated, the bytes copied (`xm_copy_open`, `cg_addr_of`, `xm_copy_close(size)`): level 1b `xy_var` generalised from arrays to every aggregate |
| `$var: x <- e;` with `e` of struct type | infers the struct type; a struct local initialised by copy; an array literal cannot be inferred (`literal.array.context`) |
| declarations in loops | re-executed each iteration (zero fill or copy again) |

### 7.2 Assignment

`s <- e;` copies `sizeof` bytes from the address of `e` to the address of `s` (self-assignment is harmless: `rep movsb` with equal pointers). `s.f <- e;`, `a.b.c <- e;`, `a[i].f <- e;`, `p.f <- e;`, `*p <- e;`, `a[i] <- s;` store through the address with the width of the target's type; an aggregate target is a copy. **Evaluation order (as level 1b, `OB-26`): the right side first (its value, or for an aggregate its source address), then the address of the target (base, index, check), then the store/copy.** For an aggregate the source bytes are read when the copy runs, after the target address was computed; so `a[g()] <- b` where `g` modifies `b` copies the modified `b`. A bounds trap or a null dereference happens after the right side's side effects. Compound assignment `s.f op= e;` is level 1b's rule with the field as the target: address once, first; scalar fields only (`operand.notscalar` or `struct.operand` otherwise).

### 7.3 `$ret` and the hidden result pointer

`$ret e;` in a function whose result type is an aggregate converts `e` (identical type), evaluates it to an address in `rax` and copies it to the caller's result object: `lea`/load the source ; `mov rsi, rax` (`mov_rsi_rax`) ; `mov rdi, [rbp+sret slot]` (`load_rdi_slot_d8/d32`) ; `mov ecx, size` ; `rep movsb` ; `mov rax, [rbp+sret slot]` (the callee returns the pointer it was given) ; the jump to the epilogue. A function with a non-void result must still end in `$ret` (`cp.return.rule`). `main` may not return an aggregate (`main.result`).

### 7.4 `$switch` over enums and the collection loop

`$switch (e)` with an enum scrutinee: every `$case` label is `Name::V` of the same enum (`switch.enum.label` for anything else, ranges included); the labels are distinct (the level-1a duplicate-label message); the code is the integer switch of level 1a over the discriminants. **A switch with no `else:` must cover every variant** (`switch.enum.missing`); with `else:` any subset is allowed. A value that matches no label (only possible for an enum object that holds a number that is no variant, such as a zero filled field of an enum without variant 0) leaves the switch without executing an arm, as level 1a does for integers. `$for (x in e)` over an array of structs needs the `&x` form (`foreach.element`, `OC-13`).

## 8. Calls: by-value arguments and the hidden result pointer

| Rule | Statement |
| :--- | :--- |
| `call.args` | Argument slots as level 1b (`frame.args`): scalar and function pointer 1, fat 2, **aggregate 1** (a pointer to a private copy), plus **1 for the hidden result pointer, which is slot 0, when the callee returns an aggregate**. The arithmetic of 6 register slots and slots above 6 on the stack, the limit of 255 declared parameters and 510 slots, and `xg_call_open(slots)` take the slot count including the hidden slot. |
| `call.copy` | An aggregate argument that is an lvalue (a variable, parameter, field, element, dereference) is wrapped by the front end in an `ND_AGG_COPY` node: its address is evaluated, `push rax`, the address of a hidden temporary of the argument's type (`cg_addr_of`), `mov rdi, rax ; pop rsi`, `mov ecx, size`, `rep movsb`, then the temporary's address is the argument value. An aggregate argument that is already a literal, a call result or an `ND_AGG_COPY` is passed as it is (it owns a temporary). The callee may mutate its copy; the caller never observes it (`call.private`). Arguments are evaluated and copied left to right, so `f(s, g(&s))` copies `s` before `g` runs. |
| `call.result` | A call with an aggregate result has a hidden temporary of the result type (operand `d` of the node). Lowering: `lea rax, [temporary]` ; `push rax` as argument 0 ; the declared arguments ; `cg_call(label, slots)`. The value of the call expression is the callee's `rax`, which is the temporary's address. The result is **always** built in a fresh temporary and copied by the consumer (`$var: S r <- h();` copies from the temporary; no direct construction in the destination), so `r <- h(r)` is correct. |
| `call.prologue` | The callee spills argument slot `j` into frame slot `j` as in level 1b; an aggregate parameter's slot holds the copy's address; slot 0 of an aggregate-returning function is the result pointer. `xg_param`, `cg_fn_param` and `xm_param_fat` keep their meaning with the shifted slots. |
| `call.unused` | The value of a call with an aggregate result that is not used is discarded (the temporary exists, nothing reads it). |
| `call.recursion` | Frames hold the temporaries, so recursion through aggregates is safe; a deep recursion with large aggregates is bounded by the stack (8 MiB default), not checked. |

## 9. Static data (F1.32)

| Rule | Statement |
| :--- | :--- |
| `static.decl` | `$static: T name;` and `$static: T name <- init;` at the top level. `T` is any type except `void` (including `Arr`, struct, `str`, function pointer, enum, `&T`). The name is global (one namespace); a name clash is the level-0 `name is already declared`. A `$static` is **mutable**; its address is constant (`&name` has type `&T` and is a constant for initializers). A static of fat or array type has no `$var` bare restriction. |
| `static.place` | Statics live in the writable segment after every `$buf`, in declaration order (the order of the merged unit stream), each aligned to 16 (the alignment rule of `$buf`) and occupying `$sizeof(T)` bytes. Offsets are assigned after the pre-scan (`sd_layout`: statics need struct sizes, which exist from the second pre-scan pass on); the end of the last static raises the segment size `S` (`SL_IM_BSS_END`) used by the image layout `M`. A program without a static has the segment of level 1b unchanged. |
| `static.zero` | A static without initializer, and every byte not covered by an initializer, is zero (the writable segment is zero filled by the loader). |
| `static.init` | A constant initializer is evaluated **at compile time** into a list of scalar leaf stores `{offset in segment, width 1/2/4/8, kind, value}` (record region `RG_SPARE_C`, 32 bytes each, in declaration order and, inside one initializer, in offset order); leaves whose value is zero are dropped. Leaf kinds: **integer** (constant expression, character, bool, enum variant, discriminant; narrowed to the width), **data address** (a string literal for `ptr`/`&uint8`, and the two words of a `str`: pointer then length), **code address** (`&function`), **static address** (`&other_static`, `&static.field`, `&static[i]` with a constant index: the segment offset plus the field/element offset). Aggregates flatten: struct literal fields at their offsets, array literal elements at `i * sizeof`, repeats expanded (counted against `STATIC_LEAF_MAX`). Anything else is `static.initializer`; too many leaves is `static.initializer.size`. A `$static` initializer does not read other statics' values (only their addresses). |
| `static.hook` | **Start-up initialisation.** If at least one leaf exists, the compiler emits the stub `static_entry` after all other stubs (`rs_emit_all` tail hook): for each leaf in record order `mov rax, imm64` (row `address_imm64`, fix-up `FX_BSS`, the leaf's segment offset) ; `mov rcx, imm64` (row `mov_rcx_imm64`; the value; fix-up `FX_DATA`, `FX_CODE` or `FX_BSS` for the address kinds, none for an integer) ; the store `mov [rax], cl|cx|ecx|rcx` (rows `static_store_byte|half|dword|word`) ; finally `jmp rel32` to `main` (`static_enter_main`). The call in the 93-byte prelude (`call main`, `rel32` at code offset 10) is re-pointed to the stub: its `rel32` becomes `stub offset - 14`; **no prelude byte other than that rel32 changes.** The stub is entered like a function (rsp congruent to 8 modulo 16), clobbers only `rax` and `rcx` (so `rdi` = argc and `rsi` = argv reach `main`), and jumps to `main`, whose return address is the prelude's `mov rdi, rax`. The initializers therefore run once, in declaration order, before the first instruction of `main`, and before any other user code. A program without a leaf is byte-identical to the same program without statics apart from the larger segment size. |
| `static.limits` | `$static` inside a function body is `declarations are not allowed inside a function body`. A static of type `void` is `void is not a valid variable type`. |

## 10. Evaluation order (summary)

| Construct | Order |
| :--- | :--- |
| `b.f` | `b` (address), offset, load |
| `S { f: e, g: e }` | zero fill, then each `e` in source order with its store |
| `[a, b]`, `[v; N]` | zero fill, elements in source order; `v` once |
| `s <- e;`, `s.f <- e;`, `a[i] <- e;` | `e`, target base, index, check, then the store or copy |
| `$var: S s <- e;` | slots, `e`, copy |
| call with aggregates | result temporary address (argument 0), arguments left to right with copies, call |
| `v(a, b)` | `a`, `b`, `v`, call |
| `$ret e;` (aggregate) | `e`, copy into the caller's object, jump to the epilogue |
| statics | all leaf stores in declaration order, then `main` |
| `$switch` over an enum | the integer switch of level 1a |

## 11. Lowering: node kinds and hook sequences

New node kinds (layouts in `LADDER_INTERFACES_C.md` section 6.3). `A(T)` is the access kind of section 2.2; `blk(k, m)` is `cg_addr_of(k + m - 1)`. Existing hooks are reused wherever the bytes equal the written-out lower form.

| Node | Hook sequence |
| :--- | :--- |
| `ND_LOCAL` (struct) | `blk(k, m)` |
| `ND_PARAM` (aggregate) | `cg_local_load(slot)` |
| `ND_SFIELD` | `base` ; `xm_field_address(offset)` (nothing at offset 0) ; `xm_load(A(field type))` |
| `ND_ADDRESS` (struct field or element) | the same without the load |
| `ND_VAR` / `ND_ASSIGN` (struct) | as the array case of level 1b (`xy_var`): zero fill, or `cg_slot_new()` `m` times, `init`, `xm_copy_open()`, `blk`, `xm_copy_close(size)` |
| `ND_MEM_STORE` (target `ND_SFIELD`, `ND_INDEX`, `ND_DEREF`; any shape) | `e` ; `cg_narrow(K)` ; `xm_store_open(shape)` ; target address ; `xm_store_close(shape, A or size)` (a struct source is shape `SH_ARRAY`) |
| `ND_AGG_LIT` | `cg_slot_new()` `m` times ; `xm_zero_fill(k, m)` ; per `ND_AGG_ITEM`: `value` ; `cg_narrow(K)` ; `xm_store_open(shape)` ; `blk` ; `xm_field_address(offset)` ; `xm_store_close(shape, ...)` ; finally `blk` |
| `ND_ARRAY_LIT` | as `ND_AGG_LIT` with the element offsets |
| `ND_ARRAY_REPEAT` | slots ; `xm_zero_fill` ; `value` ; `cg_narrow(K)` ; `xc_repeat(k, m, count, size)` (`lea rdi` ; `mov ecx, count` ; `rep stos` by size) ; `blk` |
| `ND_AGG_COPY` | `source` ; `xm_copy_open()` ; `blk(temp)` ; `xm_copy_close(size)` ; `blk(temp)` |
| `ND_CALL` with aggregate arguments or result | `xz_call`: `blk(result temp)` ; `cg_call_arg()` (hidden argument 0) ; arguments as `xy_call_args` ; `cg_call` or `xg_call` with the slot count |
| `ND_RET` (aggregate) | `e` ; `xc_return_copy(sret slot, size)` ; the jump of `cg_ret` |
| `ND_FNADDR` | `xc_code_address(label)` (`mov rax, imm64` + `FX_CODE`) |
| `ND_CALL_INDIRECT` | arguments as `ND_CALL` ; callee ; `xc_call_pointer(slots)` |
| `ND_INT` of an enum | `cg_int(value)` |
| enum `==`/`!=` | the integer comparison (`cg_binary_begin`/`cg_binary_end`) |

## 12. Limits (summary)

See grammar section 5. Additional run-time facts: no operation of this rung allocates; each aggregate temporary is a frame block for the whole function, so a function with many literals or aggregate calls grows its frame (`function frame too large` at the level-0 limit).

## 13. Library surfaces written in this rung

The libraries `fmt` and `diag` (module stems `fmt_`, `diag_`; files `../lib/fmt.vtra`, `../lib/diag.vtra`, imported as `$import: $bt::fmt;` and `$import: $bt::diag;`) are the acceptance programs of the rung. They use by-value structs, struct parameters and results, and `&S` pointers. The library `mem` is migrated to the value meaning of structs (`OC-01`): `Arena` is declared `$struct:Arena { &uint8 base; uint64 cap; uint64 used; }` and its functions take `&Arena`.

| Module | Surface |
| :--- | :--- |
| `fmt` | `$struct:Fmt { &uint8 buf; uint64 cap; uint64 len; int64 fd; }`; `fmt_init(&Fmt f, &uint8 buf, uint64 cap, int64 fd)`; `fmt_str(&Fmt f, str s)`; `fmt_u64(&Fmt f, uint64 v)`; `fmt_i64(&Fmt f, int64 v)`; `fmt_hex(&Fmt f, uint64 v)` (lowercase, no prefix, no leading zeros, `0` for 0); `fmt_byte(&Fmt f, uint8 b)`; `fmt_nl(&Fmt f)`; `fmt_flush(&Fmt f) -> int64` (writes the pending bytes with `$sys_write`, loops on short writes, retries `-4`, returns 0 or `-errno`, resets `len`). An append that does not fit first flushes; a `fmt_str` longer than `cap` is written directly. |
| `diag` | `$struct:Diag { uint32 code; uint32 line; uint32 file; str msg; }` (size 32, `msg` at offset 16); `diag_make(uint32 code, uint32 line, uint32 file, str msg) -> Diag` (a result by value); `diag_report(Diag d, str file)` prints to descriptor 2 exactly `[ERR_BOOT_` + the code with at least 3 digits + `] ` + `d.msg` + ` (` + `file` + `:` + the line in decimal + `)` + LF, through a `Fmt` over a 512 byte frame array. |

Known answers (oracles independent of the compiler: `printf` and awk): decimal, signed decimal and hexadecimal of `0`, `1`, `255`, `2^32`, `2^63`, `2^64-1`, `-1`, `-2^63`; the report line for codes 1, 12, 123, 1000 and for messages of 0, 1 and 300 bytes (longer than the buffer: written in pieces, the bytes identical).

## 14. Interaction with levels 0, 1a and 1b

Everything valid at level 1b with `structvalues` **off** keeps its meaning, its bytes and its diagnostics with the other features of this rung on, with these listed exceptions:

| Id | Case | Reason |
| :--- | :--- | :--- |
| `chg.structvalue` | with `structvalues` on, a struct is a value: `$var: S s <- 0;` and `$var: S s <- buffer;` are `type.mismatch`; a struct parameter is a copy; `$var: S t <- s;` copies; struct operands are `struct.operand`; `$sizeof(S)` is the natural size; an empty struct is `struct.empty`; the library and corpus programs written for the record-pointer meaning are compiled with `--feat` without F1.30 (`OC-01`) | the deliberate split of value semantics (pointer semantics at level 0 and with the feature off) |
| `chg.c.keywords` | `$static`, `$enum` are keywords; the token `::` exists with `enumerations` on | the new constructs |
| `chg.c.names` | none: enum, variant and static names follow the global namespace rules of level 0 | |
| `chg.c.syntax` | `S { ... }`, `[..]`, `$fn(..)` types, `&name`, `Name::V`, `v(args)`, `$static`, `$enum`, a bare `$var: S s;`, arrays as parameters, results and fields, `&S` and `Arr[S:N]` are accepted where lower levels reported an error | the new constructs |

Level 0 never changes: with `--lang 0` or no level, the compiler reads the primitive language exactly as before; the struct is the record pointer; no hook of this rung is reached other than the guards. A function or program that uses no construct of this rung compiles to the same bytes as with the features off. The differential layer, the category `level_zero_twins` (with the pinning of `OC-01` for the programs that use structs), `level_one_a_unchanged`, the new `level_one_b_unchanged` and the category `pointer_record_semantics` check this. With a feature off, its constructs raise the message of the lower level (examples in section 15).

## 15. Verified current behaviour

All checked with the compiler built by `sh build_chain.sh` at `--lang 1` (the rung is not implemented yet, so these are the behaviours the features replace and the `feature off` expectations):

| Program (one function `main` unless noted) | Result |
| :--- | :--- |
| `$struct:S { int64 a; int64 b; }` and `$var: S s <- 0;` | accepted (a record pointer) |
| `$static: int64 x <- 1;` | `unknown $-keyword` |
| `$enum: E { A, B }` | `unknown $-keyword` |
| `$var: $fn(int64) -> int64 p <- 0;` | `expected identifier` |
| `$var: S s <- S { a: 1 };` | `a struct name is not a value` |
| `$var: Arr[int64:2] a <- [1, 2];` | `expected an expression` |
| `$var: x <- &f;` with a function `f` | `a function name is not a value (call it with arguments)` |
| `$var: x <- E::A;` | `unknown name` |
| `$var: &S p <- 0;` with a struct `S` | `a struct type cannot be a pointer, array or slice element type` |
| `$struct:S { Arr[int64:2] a; }` | `a struct field cannot hold a slice, string or array` |
| `$struct:S { int64 a; } $struct:T { S s; int64 b; }` and `$ret $sizeof(T);` | 16 (a nested struct is one 8-byte slot) |
| `$var: int64 p <- 0; $ret p(3);` | `called name is not a function` |
| `$struct:S { int64 a; } ... $var: S s;` | `expected '<-'` |
| `$struct:S { int64 a; } $var: S s <- 0; $var: S t <- s; $ret s == t;` | accepted, 1 (pointer equality) |
| `$struct:S { }` | accepted (empty structs exist at level 0) |

## 16. Worked byte sequences

Each listing was produced by assembling the instructions with GNU `as` (Intel syntax) and reading the bytes back; frame displacements assume the slots stated. `A` marks a hole filled by the fix-up resolver.

**C1: `$struct:S { uint8 a; int32 b; int64 c; }` (offsets 0, 4, 8, size 16) and `$fn:"f"(int64 i) -> int32 { $var: S s; $ret s.b; }`** (`i` in slot 0, `s` in slots 1 and 2, base `rbp-24`): `488d7de8` `lea rdi,[rbp-24]` ; `31c0` ; `b902000000` `mov ecx,2` ; `f348ab` `rep stosq` ; `488d45e8` `lea rax,[rbp-24]` ; `488d4004` `lea rax,[rax+4]` ; `486300` `movsxd rax, dword ptr [rax]`. Hex: `488d7de831c0b902000000f348ab488d45e8488d4004486300`.

**C2: struct copy `$var: S t <- s;`** (`s` at `rbp-24`, `t` block at `rbp-40`): `488d45e8` ; `50` ; `488d45d8` ; `4889c7` `mov rdi,rax` ; `5e` `pop rsi` ; `b910000000` ; `f3a4`. Hex: `488d45e850488d45d84889c75eb910000000f3a4`.

**C3: by-value argument `g(s)`** (copy temporary at `rbp-56`): the sequence of C2 with `488d45c8` for the temporary, then `488d45c8` `lea rax,[rbp-56]` ; `50` `push rax` ; the call pops `5f` `pop rdi` and calls. Hex up to the pop: `488d45e850488d45c84889c75eb910000000f3a4488d45c8505f`.

**C4: aggregate result.** Callee `h(int64 n) -> S { ... $ret s; }` (result pointer slot 0 = `[rbp-8]`, `n` slot 1, `s` block at `rbp-32`): `488d45e0` `lea rax,[rbp-32]` ; `4889c6` `mov rsi,rax` ; `488b7df8` `mov rdi,[rbp-8]` ; `b910000000` ; `f3a4` ; `488b45f8` `mov rax,[rbp-8]`. Hex: `488d45e04889c6488b7df8b910000000f3a4488b45f8`. Caller `h(5)` with the result temporary at `rbp-48`: `488d45d0` `lea rax,[rbp-48]` ; `50` ; `b805000000` ; `50` ; the pops `5e` `pop rsi` (5), `5f` `pop rdi` (result pointer) ; `call`. Hex: `488d45d050b805000000505e5f`.

**C5: `$struct:P { int32 x; int64 y; }` and `P { x: 3, y: 9 }`** (temporary at `rbp-48`, 2 slots): `488d7dd0 31c0 b902000000 f348ab` zero fill ; `b803000000` `mov eax,3` ; `4863c0` `movsxd rax,eax` ; `50` ; `488d45d0` ; `4889c1` `mov rcx,rax` ; `58` ; `8901` `mov [rcx],eax` ; `b809000000` ; `50` ; `488d45d0` ; `488d4008` `lea rax,[rax+8]` ; `4889c1` ; `58` ; `488901` `mov [rcx],rax` ; `488d45d0` (the value). Hex: `488d7dd031c0b902000000f348abb8030000004863c050488d45d04889c1588901b80900000050488d45d0488d40084889c158488901488d45d0`.

**C6: indirect call `p(5)`** with `p` a local function pointer in slot 0: `b805000000` `mov eax,5` ; `50` ; `488b45f8` `mov rax,[rbp-8]` ; `4989c3` `mov r11,rax` ; `5f` `pop rdi` ; `41ffd3` `call r11`. Hex: `b80500000050488b45f84989c35f41ffd3`.

**C7: `&f`** with `f` at code offset 93: `48b8` + `0d01400000000000` (address `0x40010D` = `0x4000B0 + 93`).

**C8: the static entry stub for `$static: int32 a <- 7;` at segment offset 16 and `$static: int64 b <- &f;` at offset 32** (segment addresses are shown as offsets that the `FX_BSS` fix-up completes; the code address of `f` is shown in its final form, which the `FX_CODE` fix-up writes): `48b8 imm64(a)` ; `48b9 0700000000000000` ; `8908` `mov [rax],ecx` ; `48b8 imm64(b)` ; `48b9 imm64(f)` ; `488908` `mov [rax],rcx` ; `e9 rel32 main`. With the offsets as immediates the bytes are `48b8100000000000000048b90700000000000000890848b8200000000000000048b90d01400000000000488908`.

**C9: `[7; 5]` as `Arr[int32:5]`** (temporary at `rbp-40`, 3 slots): `488d7dd8 31c0 b903000000 f348ab` zero fill ; `b807000000` `mov eax,7` ; `488d7dd8` ; `b905000000` `mov ecx,5` ; `f3ab` `rep stosd`. Hex: `488d7dd831c0b903000000f348abb807000000488d7dd8b905000000f3ab`.
