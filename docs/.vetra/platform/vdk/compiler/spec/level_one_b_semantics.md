# Language level 1b: typing, layout, evaluation and lowering

Normative. Syntax: `level_one_b_grammar.md`. Messages: `level_one_b_diagnostics.md` (keys such as `index.base` are catalogue keys). Hooks named here are defined in `../parts/ladder/contracts/LADDER_INTERFACES_B.md`. Byte sequences are in `ladder_templates_b.table` (each row assembled with GNU `as` and decoded with `objdump`) and in `ladder_templates.table` (level 1a rows that are reused). Statements about levels 0 and 1a were checked against the bootstrap compiler built by `sh build_chain.sh` (section 14). Decisions that the conventions leave open or in conflict are the rows `OB-nn` of `ladder_owner_decisions_b.md`.

## 1. Overview of the value model

Level 1b adds the memory types. Every value is still produced by the one-pass tree walk of levels 0 and 1a; the frame is still a row of 8-byte slots. The rung adds three value shapes next to the 64-bit scalar:

| Shape | Types | In registers | In the frame | In memory (buffers, arrays, pointees) |
| :--- | :--- | :--- | :--- | :--- |
| scalar | every integer kind, `bool`, `ptr`, struct (a record pointer), `&T` | `rax`, canonical (zero- or sign-extended) | 1 slot | natural width of the element type (section 2) |
| fat | `&[T]` and `str` | `rax` = pointer, `rdx` = length (elements) | 2 slots (a block) | 16 bytes: `{ ptr @ 0, len @ 8 }` |
| array | `Arr[T:N]` | `rax` = **address** of the array (an array is never copied into registers) | `ceil(bytes / 8)` slots (a block) | `N * sizeof(T)` bytes, element `i` at `i * sizeof(T)` |

Scalar locals, parameters and struct fields keep the level-0 and level-1a rule: one 8-byte slot holding the canonical value (`typ1.canon`). Natural widths apply only to **memory reached through a pointer, array, slice or buffer**. Struct layout is unchanged at this rung (every field is one 8-byte slot, a struct value is a pointer to its record): by-value structs and natural field layout arrive with the next rung.

## 2. Types, type words and layout

### 2.1 Type kinds and type words (F1.20 .. F1.24)

| Rule | Statement |
| :--- | :--- |
| `typ2.kinds` | Three new type kinds: `TY_REF` (14, typed pointer `&T`), `TY_ARRAY` (15, `Arr[T:N]`), `TY_SLICE` (16, `&[T]` and `str`). The kinds 1 to 13 keep their numbers. A new kind never denotes a scalar of level 0 or 1a, so every rule keyed on a level-0 kind (`TY_PTR`, `TY_STRUCT`, `sz_signed`, `sz_is_sized`, `at_is_pointer`) is false for the new kinds unless a rule below says otherwise. |
| `typ2.word` | A type word of a new kind is `kind \| ((1 + index) <&s 32)`, where `index` is the position of the type's record in the type table (`RG_TYPE`). A record is four words: kind, element type word, length (arrays; 0 otherwise), byte size. `ty_kind(tw)` takes the low half as before; `ty_struct` is meaningful only for `TY_STRUCT`. |
| `typ2.intern` | Types are interned: the type table is searched (hash over kind, element, length, in the region `RG_INTERN`, linear probing) before a record is added, so two spellings of one type have the same type word and **type equality is word equality**. Record indexes are assigned in creation order (the pre-scan creates them in token order, then the main pass), so the numbers are deterministic. |
| `typ2.str` | `str` is not a distinct type: it resolves to the record of `&[uint8]` (kind `TY_SLICE`, element `uint8`). `&[uint8]` and `str` therefore have the same type word and are interchangeable everywhere. |
| `typ2.element` | The element type of `&T`, `&[T]`, `Arr[T:N]` and `$buf[T:N]` is a scalar kind (any integer kind, `bool`, `ptr`), a typed pointer, a slice or string, or an array. `void` is `type.element.void`; a struct type is `type.element.struct` (struct values are record pointers at this rung, so a pointer to one is ambiguous; a pointer-to-record is written `ptr` or as the struct name itself; `OB-05`). Nested arrays are allowed (`Arr[Arr[int32:3]:2]`, row-major, `sizeof` = product). |
| `typ2.mut` | `&mut T` is the type `&T` and `&mut [T]` is `&[T]`: the marker is skipped, borrows are not checked (`OB-15`). |
| `typ2.array.length` | `N` is a constant expression of level 1a (`cexpr`, forward references to constants allowed); `N` of 0 is `array.length.zero`; `N * sizeof(T)` above 4294967295 is `array.size` (`E1044`). |

### 2.2 Size, alignment, access kind

| Type | `$sizeof` | `$alignof` | Access kind (`AK_*`, load/store of a pointee or element) |
| :--- | :-: | :-: | :--- |
| `uint8`, `bool` | 1 | 1 | `AK_UINT8` (load zero-extending, store the low byte) |
| `int8` | 1 | 1 | `AK_INT8` (load sign-extending) |
| `uint16` / `int16` | 2 | 2 | `AK_UINT16` / `AK_INT16` |
| `uint32` / `int32` | 4 | 4 | `AK_UINT32` / `AK_INT32` |
| `int64`, `uint64`, `usize`, `isize`, `ptr`, `&T` | 8 | 8 | `AK_WORD` |
| struct `S` | 8 * fields (the record the pointer points to) | 8 | `AK_WORD` (the value is the record pointer; `OB-18`) |
| `&[T]`, `str` | 16 | 8 | `AK_FAT` (load `{ptr,len}` into `rax:rdx`, store both) |
| `Arr[T:N]` | `N * sizeof(T)` | `alignof(T)` | `AK_NONE` (the value is the address; a copy moves `sizeof` bytes) |
| `void` | none (`sizeof.void`) | none | |

`$sizeof(T)` and `$alignof(T)` have the type `uint64`. They are constant expressions (usable in `$const`, `$buf` sizes, array lengths and case labels). They are not folded in ordinary expressions (`lad.nofold`): outside a constant expression they are `cg_int(value)`.

`bool` memory holds 0 or 1 (stores are narrowed by `bool` before the store); loading a `bool` is the zero-extending byte load.

### 2.3 Frame blocks

| Rule | Statement |
| :--- | :--- |
| `frame.block` | A value of `m` slots (`m` = `mt_slots(tw)`: 1 for every scalar kind, 2 for a slice or string, `ceil(sizeof / 8)` for an array, at least 1) is a **block**: the slots `k .. k+m-1` handed out together, in the order of the tree like every `$var`. The block's lowest address is `rbp - 8 * (k + m)` (the address of slot `k+m-1`), so its bytes read upward as the memory layout of the type: slot `k+m-1` holds the first 8 bytes. The address of the block is therefore `cg_addr_of(k + m - 1)` (`lea rax, [rbp+disp]`, `48 8D 45 d8` or `48 8D 85 d32`). |
| `frame.fat` | A slice or string at block `k`: the pointer is in slot `k+1` (`[rbp - 8*(k+2)]`), the length in slot `k` (`[rbp - 8*(k+1)]`). A fat load is `cg_local_load(k+1)` then `load_rdx_slot(k)`; a fat store is `cg_local_store(k+1)` then `store_rdx_slot(k)`. |
| `frame.array` | An array at block `k` of `m` slots has element 0 at the block's lowest address. Bytes beyond `sizeof` in the last slot are not part of the array and are zero from the zero fill. An array local is at most 65536 bytes (`array.frame`). |
| `frame.param` | Parameter slots are the **argument slots** (`frame.args`): the frame slot of a parameter is the sum of the slot counts of the earlier parameters (1 or 2), not its ordinal. `ND_PARAM` carries that slot; locals follow the last parameter slot. |

### 2.4 Memory blocks of a buffer

`$buf[T:N] name;` reserves `N * sizeof(T)` bytes (`cg_buf_declare`, 16-byte aligned, declaration order, zero-initialized) exactly as the level-0 buffer of that many bytes. The symbol record keeps `SM_SIZE` = bytes and `SM_TYPE` = the type word of `Arr[T:N]` (for a `uint8` buffer too; the word is 0 for buffers of level 0 and unrelated to the compiled bytes). A buffer name in a **value** context keeps the level-0 and level-1a rule for `uint8` (type `ptr`, so `b + 8` is the level-0 pointer addition and every level-1a program is unchanged) and has the type `&T` for every other element type (so `b + 1` is scaled, `*b` is the first element). In the contexts of `[` and `.` (index, slice and member forms; `$for (x in b)`) the name is the array view of the buffer, the array type `Arr[T:N]` (`OB-08`); `$sizeof` takes only types.

## 3. Conversions and casts

| Rule | Statement |
| :--- | :--- |
| `typ2.convert` | An implicit conversion of a source of type S to a target T at a store site (initializer, assignment, `$ret`, call argument, field assignment, store through a pointer, element store) is accepted iff: **(1)** S = T (same type word); or **(2)** one of S, T is `ptr` and the other is `&U` (any `U`): no code; or **(3)** T is `&U` and the source is the literal `0` (an `ND_INT` of value 0): the null pointer, no code; or **(4)** T is `str` and the source node is a string literal (`ND_STR`, plain or `b"..."`): the node is **retyped in place** to `str` and the walker appends `mov edx, len` after the address (`typ2.strlit`); or **(5)** neither S nor T is of a new kind and `typ1.convert` of level 1a accepts the pair. Everything else is `type.mismatch` (`E1000 type mismatch`). A `&T` is never converted implicitly to an integer, to another `&U` or to a slice; a slice never to a pointer (use `.ptr`); an array never to anything but an array of the same type (assignment copies). The check is skipped for compound assignment (its type is the target's, `typ1.convert`). |
| `typ2.strlit` | A string literal keeps its level-0 and level-1a typing: type `ptr`, value = address of the decoded bytes plus one NUL in the data pool (`lex.string.value`, appended in source order, no merging). It becomes a `str` only through rule (4) of `typ2.convert` or through the comparison rule of `typ2.compare`. `$var: x <- "abc";` therefore still declares a `ptr` (`OB-03`), and every program of level 1a keeps its bytes. `b"..."` has the same typing as `"..."` (`OB-04`); `c"..."` stays `ptr` and is never converted to `str` (use `$slice(p, n)`). The length given to the walker is the node's byte count (`NF_B`): embedded NUL bytes count, the final NUL does not. |
| `typ2.cast` | `e as T` (level 1a `typ1.cast`) is extended: a source of type `&U` or `ptr` and a target `&V`, `ptr` or any integer kind: legal, identity on the 64-bit value, followed by the narrowing of an integer target (`&int32 as uint32` truncates); an integer, bool or literal source and a target `&V`: legal, identity; `&U as &V`: legal. A source or target of kind `TY_SLICE` or `TY_ARRAY` is `cast.invalid` (`str as ptr` is written `s.ptr as ptr`). The result type is T. No range check. |
| `typ2.null` | Only the literal `0` converts implicitly to `&U` (`OB-17`); `p <- 0` and `p == 0` are accepted, `$var: &int32 p <- n` with an `int64` variable `n` is `type.mismatch`, write `n as &int32`. |

## 4. Typing of operators

| Rule | Statement |
| :--- | :--- |
| `typ2.pointer.add` | `&T + e`, `e + &T` and `&T - e` where `e` is an integer kind (a literal included; not `bool`) have the type `&T`; the integer operand is scaled by `$sizeof(T)` at run time (`imul rax, rax, size`, omitted for size 1; a size above 2147483647 is `arith.pointer`). `&T - &U`, `&T + &U`, `&T + ptr`, `ptr + &T` and `int - &T` are `arith.pointer`. A buffer name of element type `T` other than `uint8` is a `&T` in these rules; a `uint8` buffer and every `ptr` keep the unscaled level-0 rules (`OB-06`). |
| `typ2.pointer.other` | A `&T` operand of `* // % & \| ^ <&s >&s` or of unary `-` and `~` is `arith.pointer`. `==`, `!=`, `<`, `<=`, `>`, `>=` accept `&T` against `&U`, `ptr`, integer kinds and literals (64-bit comparison, **unsigned** for the relational operators because a pointer kind is not signed); `&&`, `\|\|`, `!` and conditions accept a pointer (non-null test). |
| `typ2.fat.operand` | A slice, string or array operand of any binary or unary operator is `operand.notscalar`, **except** `==` and `!=` between two `str` values (`typ2.compare`). In a scalar position that has no operator check (a condition, an intrinsic or `$sys_*` argument, a `$switch` scrutinee) a fat value contributes its pointer word and an array its address; the length in `rdx` is ignored. |
| `typ2.compare` | `s == t` and `s != t` compare **contents**: both operands of type `str` (`&[uint8]`), or one of them a string literal node (retyped in place to `str`, section 8). Result `bool`. Two slices of another element type are `compare.slice`; a fat operand against a scalar, and two arrays, are `operand.notscalar`. Two string literals compare as two `ptr` values (addresses; level-0 rule). There is no ordering, no `+`, no implicit NUL. |
| `typ2.index.type` | The index and the slice bounds must be integer kinds (a literal included; `bool` and every pointer or fat type is `index.integer`). They are compared **unsigned over the whole 64-bit register**, so a negative `int32` (sign-extended in the register) is out of range like a huge `uint64`. |
| `typ2.len` | `.len` has the type `uint64`; `.ptr` has the type `&T` where `T` is the element type (`&uint8` for a string, the address of element 0 for an array). Neither is assignable (`member.assign`). |

## 5. Expressions

### 5.1 Address-of `&lv` (F1.20)

`&x` takes the address of an lvalue and has the type `&T` where `T` is the type of the lvalue. Lvalues and their code:

| Operand | Type of `&lv` | Code | Rejected when |
| :--- | :--- | :--- | :--- |
| local or parameter of a 64-bit scalar type (`int64 uint64 ptr &U`) | `&T` | `cg_addr_of(slot)` | |
| local or parameter of type slice or string | `&&[U]` (pointer to the 2-slot block) | `cg_addr_of(k+1)` | |
| local of type array | `&Arr[U:N]` | `cg_addr_of(k + m - 1)` | |
| local, parameter or struct field narrower than 64 bits (`bool uint8 int8 int16 int32 uint16 uint32`) | | | `address.narrow` (the slot is canonical, a narrow store through the pointer would break it; `OB-16`) |
| struct variable or struct-typed field | | | `type.element.struct` |
| `*p` | the type of `p` | `p` itself (no load) | |
| element `b[i]` of an array, slice, string or buffer view | `&U` | everything of the index read except the final load | |
| struct field `s.f` of a 64-bit scalar type | `&T` | struct pointer, `lea rax, [rax+off]` (`lea_rax_field`) | narrow field type: `address.narrow` |
| anything else (a literal, a call, an arithmetic result, a buffer name, `addr_of`) | | | `address.operand` |

`&&x` is not an address-of (`lex2.andand`). The level-0 intrinsic `addr_of(x)` is unchanged (type `ptr`, any local or parameter).

### 5.2 Dereference `*p`

`*p` requires `p` of type `&T` (`deref.type` otherwise; `*ptr` is not provided, cast first). The type is `T`; the value is `xm_load(access kind of T)` applied to the address in `rax` (`AK_NONE` for an array: the value is the address). `*p` is an lvalue (`*p <- e`, `&*p`, `(*p)[i]`, `(*p).len`).

### 5.3 Index `b[i]` (F1.22, F1.23, F1.24)

`b` is an array, buffer view, slice or string value (`index.base` otherwise: a pointer, an integer, a struct). The type is the element type `T`. Evaluation: `b`, then `i`, then the bounds check, then the load. The check is `index >= length` unsigned, with `length` = the constant `N` for an array or buffer and the `rdx` half for a slice or string; failure jumps to `rt_trap_bounds` (section 7). Lowering, array base (`xm_index_open(0)`, index, `xm_index_close(0, N, size)`) :

`base` ; `push rax` ; `index` ; `cmp rax, imm32` (`N < 2^31`) or `mov rcx, imm64 ; cmp rax, rcx` ; `jae rt_trap_bounds` ; `imul rax, rax, size` (not when size is 1) ; `pop rcx` ; `add rax, rcx` ; load by access kind.

Slice base (`xm_index_open(1)`, index, `xm_index_close(1, 0, size)`): `base (rax:rdx)` ; `push rax ; push rdx` ; `index` ; `pop rdx` ; `cmp rax, rdx` ; `jae rt_trap_bounds` ; `imul` ; `pop rcx` ; `add rax, rcx` ; load.

A **constant index out of range is not an error at compile time**: it traps when executed (`OB-23`). An element of type array (nested arrays) yields its address (`AK_NONE`), so `m[i][j]` chains with two checks.

### 5.4 Slicing `b[lo:hi]` (F1.23)

Either bound may be omitted (`lo` defaults to 0, `hi` to the length). The base is an array, buffer view, slice or string; the result has the type `&[T]` (`str` for a string). The compiler converts an array base to the fat form first (`mov edx, N`, row `mov_edx_imm32`; the array address is already in `rax`). Checks, each unsigned: `hi <= len` and `lo <= hi`; either failure is `rt_trap_bounds`. Result: pointer `ptr + lo * size`, length `hi - lo`. Lowering (`xm_slice_open`, lo, `xm_slice_lo`, hi, `xm_slice_close(size)`; section 11 and the worked sequence in section 15):

`base` ; [array: `mov edx, N`] ; `push rax ; push rdx` ; `lo` (`cg_int(0)` when omitted) ; `push rax` ; `hi` (`mov rax, [rsp+8]` when omitted) ; `cmp rax, [rsp+8]` ; `ja rt_trap_bounds` ; `pop rcx` ; `cmp rcx, rax` ; `ja rt_trap_bounds` ; `sub rax, rcx` ; `mov rdx, rax` ; `add rsp, 8` ; `pop rax` ; `imul rcx, rcx, size` (not when 1) ; `add rax, rcx`.

An empty slice (`lo == hi`) keeps a pointer inside or one past the object and length 0; no trap.

### 5.5 `.len` and `.ptr`

On a fat value: `.len` is `mov rax, rdx`, `.ptr` is the value already in `rax` (no code; `rdx` is ignored). On an array or buffer view: `.len` is `cg_int(N)` (an array expression is a variable, a buffer view, a dereference or an element, so it has no side effect that could be skipped; its index and pointer sub-expressions are still evaluated when it is a dereference or an element), `.ptr` is the array address (`&T`).

### 5.6 `$slice(p, n)` (F1.23)

`p` must be `&T` (result `&[T]`) or `ptr` (result `str`); `n` an integer kind (a literal included). Anything else is `slice.make.pointer` / `slice.make.count`. No check is made (the contract is the caller's, as for every pointer). Lowering: `p` ; `push rax` ; `n` ; `mov rdx, rax ; pop rax`.

### 5.7 `$sizeof(T)`, `$alignof(T)` (F1.25)

Type words are parsed as types (`unknown type name` for anything else); the value is section 2.2. `$sizeof(Arr[int32:N])` parses `N` as a constant expression. Inside a constant expression the operand is evaluated by the constants evaluator; elsewhere the node is an `ND_INT` of type `uint64`.

## 6. Statements

### 6.1 Declarations (`$var`)

| Form | Meaning |
| :--- | :--- |
| `$var: T x <- e;` with `T` a scalar or `&U` | as level 1a (`typ2.convert` at the initializer, narrowing by `T` as before) |
| `$var: &[U] s <- e;` and `$var: str s <- e;` | `e` is converted (`typ2.convert`) and stored as a fat value in a 2-slot block (`xm_fat_store`) |
| `$var: Arr[U:N] a;` | zero fill of the block: `lea rdi, [block]` ; `xor eax, eax` ; `mov ecx, m` ; `rep stosq` (whole slots, so padding is zero) |
| `$var: Arr[U:N] a <- e;` | `e` must have the same array type (`type.mismatch`); the bytes are copied (`sizeof` bytes, `rep movsb`); a zero fill is not emitted |
| `$var: x <- e;` | the type of `e` (level 1a `typ1.infer`): an array expression gives an array local initialized by copy; a fat expression a fat local; a string literal a `ptr` |

Initializers are evaluated before the block is written; the declaration is executed each time it runs (a `$var` in a loop body is re-initialized, array locals re-zeroed).

### 6.2 Assignment

`x <- e;` to a local of fat type stores both halves; to an array local copies `sizeof` bytes (identical types only). `*p <- e;` and `b[i] <- e;` store through the address with the **element's width**: the value is narrowed by the element type (`cg_narrow(K)`, `bool` normalized) and stored by access kind. **Evaluation order of a plain assignment to memory: the right side first (as `eval.assign` of level 0), then the address of the target (base, index, bounds check), then the store.** A bounds trap therefore happens after the side effects of the right side.

Lowering of `target <- e` with a scalar element: `e` ; `cg_narrow(K)` ; `push rax` (`xm_store_begin`) ; `address of target` ; `mov rcx, rax ; pop rax` ; store (`mov [rcx], al/ax/eax/rax`) (`xm_store_end(access)`). For a fat element: `e (rax:rdx)` ; `push rax ; push rdx` ; address ; `mov rcx, rax ; pop rdx ; pop rax` ; `mov [rcx], rax ; mov [rcx+8], rdx`. For an array element or `*p` of array type: `e` (address of the source array) ; `push rax` ; address ; `mov rdi, rax ; pop rsi` ; `mov ecx, sizeof` ; `rep movsb`.

Compound assignment `target op= e;` (level 1a `F1.07`) for a memory target: **the address of the target is computed once, first, then the old value is loaded, then `e`**: `address` ; `push rax` ; load ; `push rax` (`cg_binary_begin`) ; `e` ; `cg_binary_end(op)` ; narrow by `K` ; `pop rcx` ; store. Operands must be scalars (`operand.notscalar` otherwise: `a[i] += 1` on an array of slices). Types follow `typ1.binary` with the element type as left operand.

`len` and `ptr` are not assignable (`member.assign`).

### 6.3 `$for (x in e)` and `$for (&x in e)` (F1.26)

`e` is evaluated **once**; its length is fixed at entry. `e` is an array, buffer view, slice or string (`foreach.base` otherwise). `x` is a new local visible in the body (the level-0 no-shadowing rule applies to its name; an ordinary local the body may assign, `OB-14`): in the plain form it holds a **copy** of the element and its type is the element type `T`, which must be a scalar kind, a pointer or any type of one slot (`foreach.element` for a slice, string or array element type: write the `&x` form); in the `&x` form it is the pointer `&T` to the element in place (any element type). Four consecutive frame slots are handed out in the tree order: `x` at `d`, the base pointer at `d+1`, the length at `d+2`, the index at `d+3` (hidden, full 64 bits).

Lowering (hooks of level 1a for the loop frame; `$continue` jumps to the index increment, `$break` leaves, as in the range loop): `e` ; [array: `mov edx, N`] ; `cg_local_store(d+1)` ; `mov rax, rdx` ; `cg_local_store(d+2)` ; `cg_int(0)` ; `cg_local_store(d+3)` ; `xg_for_open()` ; `cg_local_load(d+3)`, `cg_binary_begin()`, `cg_local_load(d+2)`, `cg_binary_end(BOP_LT, 0)` (unsigned) ; `xg_for_test()` ; element address (`cg_local_load(d+1)`, `cg_binary_begin()`, `cg_local_load(d+3)`, scale by size, `cg_binary_end(BOP_ADD, 0)`) ; plain form: load by access kind ; `cg_local_store(d)` ; the body ; `xg_for_next()` ; `cg_local_load(d+3)`, `cg_binary_begin()`, `cg_int(1)`, `cg_binary_end(BOP_ADD, 0)`, `cg_local_store(d+3)` ; `xg_for_close()`. The hidden index never exceeds the length, so no bounds check is needed inside the loop.

## 7. Bounds checks and the trap (rt_trap_bounds)

| Rule | Statement |
| :--- | :--- |
| `bounds.sites` | The checked operations are exactly: array, buffer-view, slice and string **indexing** (`index >= length`), and **slicing** (`hi > length`, then `lo > hi`), all comparisons unsigned over 64 bits. Pointer dereference, pointer arithmetic, `$slice`, `.ptr`, `.len`, `$for` iteration and `==` on strings are unchecked. |
| `bounds.trap` | A failed check jumps (a `jae` or `ja` with `rel32`) to the stub `rt_trap_bounds`, appended after the last function and after the other stubs, **only when the program has at least one checked operation** (a program without any is byte-identical to the same program at level 1a). The stub performs `write(2, "vetra: runtime trap (bounds)\n", 29)` then `exit_group(1)`. No source location is printed (the program's output is a pure function of its input). The stub is the row `rt_trap_bounds` (65 bytes: `mov edi, 2 ; lea rsi, [rip+msg] ; mov edx, 29 ; mov eax, 1 ; syscall ; mov edi, 1 ; mov eax, 231 ; syscall` and the 29 message bytes). |
| `bounds.order` | The stubs are emitted in the fixed order panic, unreachable, bounds, string compare (`STUB_*`), each only when referenced; every reference is a `rel32` threaded on the chain of its stub (`rs_use`), resolved when the stub is placed. |
| `bounds.status` | Exit status 1; standard error holds exactly the 29 bytes; standard output is whatever the program wrote before (no buffering exists). |
| `bounds.static` | There is no compile-time bounds diagnostic (`OB-23`). |

## 8. Strings (F1.24)

`str` is the borrowed slice `&[uint8]` (`typ2.str`): it owns nothing, has no terminator and may contain NUL. Operations: indexing and slicing as sections 5.3 and 5.4 (a byte of type `uint8`, a sub-string), `.len`, `.ptr`, `$slice(p, n)` from a `ptr`, and equality.

`s == t` and `s != t` (`typ2.compare`): the walker evaluates `s` (`rax:rdx`), `push rax ; push rdx`, evaluates `t` (`rax:rdx`), then emits `mov rcx, rdx ; mov rdx, rax ; pop rsi ; pop rdi` (row `string_compare_args`), `call rt_str_eq` (`E8 rel32` threaded on the chain of the stub), and for `!=` `xor eax, 1`. The stub (row `rt_str_eq`, 37 bytes) compares the lengths in `rsi` and `rcx`, then the bytes at `rdi` and `rdx`, and returns 1 or 0 in `eax`; it uses no stack and clobbers `rax rdx rsi rdi` only. The result has type `bool` (0 or 1). A string literal operand is converted by retyping it in place (`typ2.strlit`: `mov edx, len` after its address); comparing `s == "abc"` therefore costs one stub call.

## 9. Calls, parameters and results with fat values

| Rule | Statement |
| :--- | :--- |
| `frame.args` | The arguments of a call are flattened into **argument slots**: a scalar is one slot; a slice or string is two, **pointer first, then length**. Slots 1 to 6 travel in `rdi rsi rdx rcx r8 r9`, slot `k >= 7` is at `[rsp + 8*(k-7)]` of the stack area of level 1a (`F1.11`). A call may pass up to 255 arguments; the number of slots is the sum (at most 510), so a fat argument may straddle the sixth/seventh boundary (pointer in `r9`, length on the stack). An array is not passable (`array.value`). |
| `frame.push` | Arguments are evaluated left to right. A scalar is pushed by `cg_call_arg` (`push rax`); a fat argument by `xm_call_arg_fat(index)` where `index` is the 1-based slot of its pointer: both halves in registers (`index + 1 <= 6`): `push rax ; push rdx`; pointer in the sixth slot: `push rax` then `mov [rsp + 48], rdx`; both on the stack (`index >= 7`): `mov [rsp + 48 + 8*(index-7)], rax` and `mov [rsp + 48 + 8*(index-6)], rdx` (`rdx` form `store_stack_arg_rdx`). `xg_call_open(slots)` and `xg_call(label, slots)` of level 1a take the **slot count**. The pop order of `cg_call` (last pushed first into `rdi .. r9`) puts the pointer in the register of its slot and the length in the next. |
| `frame.prologue` | The callee spills the argument slots into its frame: a scalar slot `j` into frame slot `j` (`cg_fn_param` and `xg_param` as at level 1a); a fat parameter at argument slots `j, j+1` stores the pointer into frame slot `j+1` and the length into frame slot `j` (block layout, `frame.fat`): `mov [rbp-8*(j+2)], reg(j)` and `mov [rbp-8*(j+1)], reg(j+1)`, reading `[rbp + 16 + 8*(slot-6)]` first for a stack slot. |
| `frame.return` | A scalar result is returned in `rax`; a fat result in `rax:rdx`; an array cannot be returned (`array.value`). `$ret e;` evaluates `e` (converted by `typ2.convert` to the declared type) and jumps to the epilogue; `leave ; ret` does not touch `rdx`. The caller receives `rax:rdx` where the call expression is evaluated. A call whose fat result is unused discards it. |
| `frame.arity` | The arity check compares the number of arguments with `SM_NPARAM` (the number of parameters), not slots. The parameter type table of level 1a holds one type word per parameter; arguments are checked against it with `typ2.convert`. |
| `field.fat` | A struct field type is a scalar kind, `ptr` or `&T`; a slice, string or array field is `field.type` (struct layout is unchanged at this rung). |
| `array.value` | A parameter or result of array type, and an array passed as an argument, is `array.value`. |

## 10. Evaluation order (summary)

| Construct | Order |
| :--- | :--- |
| `b[i]` | `b`, `i`, check, load |
| `b[lo:hi]` | `b`, `lo`, `hi`, checks (`hi <= len` first, then `lo <= hi`) |
| `*p` | `p`, load |
| `$slice(p, n)` | `p`, `n` |
| `target <- e` (memory target) | `e`, narrow, then target base, index, check, store |
| `target op= e` | target address (base, index, check) once, load, `e`, operator, store |
| `$var: T x <- e` | `e` (zero fill or copy after it) |
| call | arguments left to right; a fat argument pushes pointer then length |
| `s == t` | `s`, `t`, call of the compare stub |
| `$for (x in e)` | `e` once, then per iteration: test, element, body, increment |
| pointer `+`/`-` | left, right, scale of the integer operand just before the operation |

## 11. Lowering: node kinds and hook sequences

New node kinds (layouts in `LADDER_INTERFACES_B.md` section 6.3). `K(tw)` is the narrow kind of a type word (`NK_*`, as at level 1a; `NK_NONE` for every new type kind). `A(T)` is the access kind of section 2.2. Existing hooks are reused wherever the byte sequence equals the written-out level-0 or level-1a form.

| Node | Hook sequence |
| :--- | :--- |
| `ND_ADDRESS` (local) | `cg_addr_of(slot)`; block: `cg_addr_of(k + m - 1)` |
| `ND_ADDRESS` (`*p`) | `p` |
| `ND_ADDRESS` (element) | the index address sequence without the load (`xm_index_open`, index, `xm_index_close`) |
| `ND_ADDRESS` (field) | `cg_local_load(slot)` ; `xm_field_address(offset)` |
| `ND_DEREF` | `p` ; `xm_load(A(T))` |
| `ND_INDEX` | `base` ; `xm_index_open(kind)` ; `index` ; `xm_index_close(kind, N, size)` ; `xm_load(A(T))` |
| `ND_SLICE_RANGE` | `base` ; [array or buffer: `xm_array_length(N)`] ; `xm_slice_open()` ; `lo` (`cg_int(0)`) ; `xm_slice_lo()` ; `hi` (or `xm_slice_hi_default()`) ; `xm_slice_close(size)` |
| `ND_MEMBER` | `base` ; length of a fat: `xm_member_length()`; pointer of a fat: nothing; length of an array: `cg_int(N)`; pointer of an array: nothing (the base is the address) |
| `ND_SLICE_MAKE` | `p` ; `xm_make_open()` ; `n` ; `xm_make_close()` |
| `ND_LOCAL` (slice, string) | `xm_fat_load(slot)` |
| `ND_LOCAL` (array) | `cg_addr_of(k + m - 1)` |
| `ND_STR` retyped to `str` | `cg_string(addr, len)` ; `xm_array_length(len)` (the row `mov_edx_imm32`) |
| `ND_BINARY` `==`/`!=` on strings | `left` ; `xm_compare_open()` ; `right` ; `xm_compare_close(negate)` |
| `ND_BINARY` `&T` with an integer | `&T` operand ; (`cg_binary_begin()`) ; integer operand ; `xm_scale(size)` ; `cg_binary_end(BOP_ADD or BOP_SUB, 0)`; for `int + &T`: integer ; `xm_scale(size)` ; `cg_binary_begin()` ; `&T` ; `cg_binary_end(BOP_ADD, 0)` |
| `ND_VAR` (fat) | `init` ; `cg_slot_new()` twice (the first result `k` is the block's first slot) ; `xm_fat_store(k)` |
| `ND_VAR` (array, no initializer) | `cg_slot_new()` `m` times ; `xm_zero_fill(slot, m)` |
| `ND_VAR` (array, initializer) | `cg_slot_new()` `m` times ; `init` (address) ; `xm_copy_open()` ; `cg_addr_of(k+m-1)` ; `xm_copy_close(sizeof)` |
| `ND_ASSIGN` (fat, array local) | as `ND_VAR` without the slot allocation |
| `ND_MEM_STORE` | `e` ; `cg_narrow(K)` ; `xm_store_open(shape)` ; target address ; `xm_store_close(shape, A or size)` |
| `ND_MEM_STORE_OP` | target address ; `push rax` (`xm_store_open(0)`) ; `xm_load(A)` ; `cg_binary_begin()` ; `e` ; `cg_binary_end(op, flag)` ; `cg_narrow(K)` ; `xm_store_close(0, A)` with the address popped |
| `ND_FOREACH` | section 6.3 |
| `ND_CALL` with a fat argument | section 9 (`xw_call` takes over) |
| `ND_PARAM` fat | `xm_param_fat(slot)` |

The stubs (`rs_`) are appended after the existing ones, only when referenced. The jumps to them are `jae`/`ja`/`call` with `rel32` threaded on the chains `SL_RS_HEAD + STUB_BOUNDS` and `SL_RS_HEAD + STUB_STRING_EQUAL`.

## 12. Limits (summary)

See grammar section 5. Additional run-time facts: no operation of this rung allocates; frame arrays are bounded by 65536 bytes each, so the 8 MiB default stack holds a recursion of depth about 100 with the largest arrays, a limit of the program, not a check of the compiler.

## 13. Interaction with levels 0 and 1a

Everything valid at level 1a keeps its meaning, its bytes and its diagnostics with the features of this rung on, with these listed exceptions (all are constructs that were errors, or names that become reserved):

| Id | Case | Reason |
| :--- | :--- | :--- |
| `chg.b.names` | a struct, buffer, function or constant named `str` or `Arr` is rejected (`name is a reserved type name`) while `strings` or `arrays` is on; at level 1a it was legal | the names become types (`OB-20`) |
| `chg.b.keywords` | `$sizeof`, `$alignof` and `$slice` are keywords instead of the unknown `$`-keyword | the new constructs |
| `chg.b.syntax` | prefix `&` and `*`, postfix `[` and `.`, the types `&T`, `&[T]`, `Arr[T:N]`, `str`, `$buf` with an element type other than `uint8`, `$var` of an array or slice without initializer and `$for (x in e)` are accepted where level 1a reported an error | the new constructs |

Not changed: a string literal is `ptr` and its bytes are those of level 1a (`typ2.strlit`); a `$buf[uint8:N]` name is a `ptr` in every value context; `$for (i in a..b)`, compound assignment on locals and fields, constants, `$switch` and the traps compile to the same bytes; a function or program without any construct of this rung is byte-identical to its level 1a compile (the only new code reachable from it is the hook guards). The differential layer, the `level_zero_twins` category and a new category that recompiles the level-1a corpus (`level_one_a_unchanged`) check this.

With a feature off (`--feat`) its constructs raise the level-0 message of the primitive compiler (examples at the end of section 14).

## 14. Verified current behaviour

All checked with the compiler built by `sh build_chain.sh` (first generation), at `--lang 0` and `--lang 1` (the rung is not implemented yet, so these are the behaviours the features replace; they are also the `feature off` expectations):

| Program (one function `main` unless noted) | Result at level 0 and at level 1a |
| :--- | :--- |
| `$var: &int64 p <- 0;` | `expected identifier` |
| `$var: Arr[int64:4] a;` and `$var: str s <- "x";` | `unknown type name` |
| `$var: ptr p <- &x;` and `$ret *x;` and `*s <- 2;` and `$ret **s;` and `$ret &&s;` | `expected an expression` |
| `$ret x[0];` and `s[0] <- 2;` (x, s locals) | `expected ';'` |
| `$ret b[0];` with `$buf[uint8:16] b;` | `expected ';'` |
| `$ret s.len;` with `int64 s` | `field access on a value that is not a struct` |
| `$buf[int32:4] b;` | `buffer element type must be uint8` |
| `$ret $sizeof(int64);`, `$alignof`, `$slice(s, 1)` | `unknown $-keyword` |
| `$var: &S s <- 0;` with a struct `S` | `expected identifier` |
| `$fn:"f"(&uint8 p)` | `expected identifier` |
| `$for (x in s) { }` with `int64 s` | level 0: `unknown $-keyword`; level 1a: `expected '..'` |
| `$var: x <- "abc";` | level 0: `unknown type name`; level 1a: accepted (a `ptr`) |
| `$struct:str { int64 a; }`, `$fn:"str"() -> int64`, a local `int64 str` | accepted at both levels (the first two become `name is a reserved type name`, section 13) |
| `$struct:int32 { int64 a; }` | `name is a reserved type name` at level 1a, accepted at level 0 (level 1a, for contrast) |
| `$var: x <- b; $ret x + 1;` with `$buf[uint8:16] b;` | level 1a: accepted (`x` is a `ptr`; unchanged by this rung) |

Feature-off expectations (`--feat` without the feature): the same level-0 message as the table for the construct (for example `--feat F1.01,F1.04` and `$var: &int64 p <- 0;` gives `expected identifier`).

## 15. Worked byte sequences

Each listing was produced by concatenating the table rows (hole values filled) and decoding the bytes with `objdump -D -b binary -mi386:x86-64 -M intel`; the decoded text is the right column. Frame displacements assume the slots stated. `rel32` holes are patched at the end of the compilation to the stub.

**W1: `$fn:"f"(int64 i) -> int64 { $var: Arr[int32:4] a; $ret a[i]; }`** (parameter `i` in slot 0, the array block in slots 1 and 2, `m` = 2, base `rbp-24`):

| Bytes | Instruction |
| :--- | :--- |
| `48 8D 7D E8` | `lea rdi, [rbp-0x18]` (`zero_fill_lea_d8`) |
| `31 C0` | `xor eax, eax` |
| `B9 02 00 00 00` | `mov ecx, 2` |
| `F3 48 AB` | `rep stosq` |
| `48 8D 45 E8` | `lea rax, [rbp-0x18]` (array address) |
| `50` | `push rax` |
| `48 8B 45 F8` | `mov rax, [rbp-8]` (`i`) |
| `48 3D 04 00 00 00` | `cmp rax, 4` |
| `0F 83 rel32` | `jae rt_trap_bounds` |
| `48 69 C0 04 00 00 00` | `imul rax, rax, 4` |
| `59` | `pop rcx` |
| `48 01 C8` | `add rax, rcx` |
| `48 63 00` | `movsxd rax, dword ptr [rax]` (`load_int32`) |

**W2: `s[i] <- v` with `s: &[uint8]` (argument slots 0 and 1: pointer in slot 1 = `[rbp-16]`, length in slot 0 = `[rbp-8]`), `v: uint8` in slot 2 (`[rbp-24]`), `i` in slot 3 (`[rbp-32]`)**:

`48 8B 45 E8` `mov rax,[rbp-24]` ; `0F B6 C0` `movzx eax, al` ; `50` `push rax` ; `48 8B 45 F0` `mov rax,[rbp-16]` ; `48 8B 55 F8` `mov rdx,[rbp-8]` ; `50` `push rax` ; `52` `push rdx` ; `48 8B 45 E0` `mov rax,[rbp-32]` ; `5A` `pop rdx` ; `48 39 D0` `cmp rax, rdx` ; `0F 83 rel32` `jae rt_trap_bounds` ; `59` `pop rcx` ; `48 01 C8` `add rax, rcx` ; `48 89 C1` `mov rcx, rax` ; `58` `pop rax` ; `88 01` `mov [rcx], al`.

Hex: `488b45e80fb6c050488b45f0488b55f85052488b45e05a4839d00f8300000000594801c84889c1588801` (decoded line by line above).

**W3: `s[a:b]` with `s: &[int32]` in slots 0 and 1 (`[rbp-16]`, `[rbp-8]`), `a` in slot 2 (`[rbp-24]`), `b` in slot 3 (`[rbp-32]`)**:

`48 8B 45 F0` `mov rax,[rbp-16]` ; `48 8B 55 F8` `mov rdx,[rbp-8]` ; `50` `push rax` ; `52` `push rdx` ; `48 8B 45 E8` `mov rax,[rbp-24]` (a) ; `50` `push rax` ; `48 8B 45 E0` `mov rax,[rbp-32]` (b) ; `48 3B 44 24 08` `cmp rax,[rsp+8]` ; `0F 87 rel32` `ja rt_trap_bounds` ; `59` `pop rcx` ; `48 39 C1` `cmp rcx, rax` ; `0F 87 rel32` `ja rt_trap_bounds` ; `48 29 C8` `sub rax, rcx` ; `48 89 C2` `mov rdx, rax` ; `48 83 C4 08` `add rsp, 8` ; `58` `pop rax` ; `48 69 C9 04 00 00 00` `imul rcx, rcx, 4` ; `48 01 C8` `add rax, rcx`.

Hex: `488b45f0488b55f85052488b45e850488b45e0483b4424080f8700000000594839c10f87000000004829c84889c24883c408584869c9040000004801c8`.

**W4: `s == t` then `!=` with `s` (`[rbp-16]`, `[rbp-8]`) and `t` (`[rbp-32]`, `[rbp-24]`)**:

`488b45f0 488b55f8 50 52 488b45e0 488b55e8 4889d1 4889c2 5e 5f e8 rel32 83f001` : `mov rax,[rbp-16]` ; `mov rdx,[rbp-8]` ; `push rax` ; `push rdx` ; `mov rax,[rbp-32]` ; `mov rdx,[rbp-24]` ; `mov rcx, rdx` ; `mov rdx, rax` ; `pop rsi` ; `pop rdi` ; `call rt_str_eq` ; `xor eax, 1` (the last instruction only for `!=`).

**W5: the function `f(&[uint8] s, int64 n)` and the call `f(s, 5)`** (`s` is a fat local at `[rbp-16]`, `[rbp-8]`):

Callee prologue (after `push rbp ; mov rbp, rsp ; sub rsp, ...`): `48 89 7D F0` `mov [rbp-16], rdi` (pointer, frame slot 1) ; `48 89 75 F8` `mov [rbp-8], rsi` (length, frame slot 0) ; `48 89 55 E8` `mov [rbp-24], rdx` (`n`, frame slot 2).

Caller: `48 8B 45 F0` `mov rax,[rbp-16]` ; `48 8B 55 F8` `mov rdx,[rbp-8]` ; `50` `push rax` ; `52` `push rdx` ; `B8 05 00 00 00` `mov eax, 5` ; `50` `push rax` ; then `cg_call` pops `5A` `pop rdx` (`n`), `5E` `pop rsi` (length), `5F` `pop rdi` (pointer) and `call`.

**W6: array copy `$var: Arr[int32:3] b <- a;`** (`a` at `rbp-24`, `b` block at `rbp-48`, 12 bytes): `48 8D 45 E8` `lea rax,[rbp-24]` ; `50` `push rax` ; `48 8D 45 D0` `lea rax,[rbp-48]` ; `48 89 C7` `mov rdi, rax` ; `5E` `pop rsi` ; `B9 0C 00 00 00` `mov ecx, 12` ; `F3 A4` `rep movsb`.

**W7: `$slice(p, n)`** (`p` at `[rbp-8]`, `n` at `[rbp-16]`): `48 8B 45 F8` ; `50` ; `48 8B 45 F0` ; `48 89 C2` `mov rdx, rax` ; `58` `pop rax`.

## 16. Interaction with the library ports (`platform/vdk/lib/`)

The first three libraries of the `$bt` root are written in this rung and are the acceptance programs of its features: memory, strings and hashes. They use only constructs of levels 0, 1a and 1b (no struct values, no array literals, no generics) and are compiled by the bootstrap compiler with `--root bt=<lib directory>`; their sources are imported as `$import: $bt::mem;`, `$import: $bt::str;`, `$import: $bt::hash;` (`OB-31`). Every function has the module-stem prefix (`OB-29`). Surfaces (the parameter types are the pinned spellings of this rung):

| Module (file) | Functions | Notes |
| :--- | :--- | :--- |
| `mem` | `$struct:Arena { &uint8 base; uint64 cap; uint64 used; }` (a record pointer at this rung); `mem_arena_init(Arena a, &uint8 base, uint64 cap)`, `mem_arena_alloc(Arena a, uint64 size, uint64 align) -> &uint8` (0 on exhaustion; `align` a power of two; alignment is applied to the address), `mem_arena_mark(Arena a) -> uint64`, `mem_arena_rewind(Arena a, uint64 mark)`, `mem_arena_used(Arena a) -> uint64`; `mem_copy(&[uint8] dst, str src)`, `mem_move(&[uint8] dst, str src)` (overlap-safe), `mem_set(&[uint8] dst, uint8 value)`, `mem_eq(str a, str b) -> bool` | `mem_copy` and `mem_move` require `dst.len >= src.len` and slice `dst[0:src.len]`, so a shorter destination traps (`bounds`) instead of overrunning; the arena never calls the operating system |
| `str` | `str_eq(str a, str b) -> bool`; `str_find_byte(str s, uint8 b) -> int64` (index or -1); `str_starts_with(str s, str prefix) -> bool`; `str_u64_to_dec(&[uint8] out, uint64 v) -> uint64` (digit count; traps when `out` is too short); `str_i64_to_dec(&[uint8] out, int64 v) -> uint64`; `str_dec_to_u64(str s, &uint64 out) -> int64` (`OB-30`); `str_hex_encode(str src, &[uint8] out) -> uint64` (lowercase, `2 * src.len` digits, traps when `out` is too short) | no allocation; every output goes into a caller buffer |
| `hash` | `hash_fnv1a64(str data) -> uint64`, `hash_fnv1a64_update(uint64 state, str data) -> uint64` (the initial state is the constant `0xCBF29CE484222325`, prime `0x100000001B3`), `hash_fnv1a32(str data) -> uint32`; `hash_sha256(str data, &Arr[uint8:32] out)` (FIPS 180-4; the constants table and the message schedule are work areas of the module: a `$buf[uint32:64]` filled on first use, a `$buf[uint8:1]` ready flag, and a frame `Arr[uint32:64]`) | the port of the level-0 SHA-256 of `platform/vdk/gate/`; `uint32` arithmetic uses the narrowing sites of level 1a |

Known answers (the oracle is independent of the compiler: published vectors and the host `sha256sum`): FNV-1a 64: `""` = `CBF29CE484222325`, `"a"` = `AF63DC4C8601EC8C`, `"foobar"` = `85944171F73967E8`; SHA-256: `""` = `e3b0c442 98fc1c14 9afbf4c8 996fb924 27ae41e4 649b934c a495991b 7852b855`, `"abc"` = `ba7816bf 8f01cfea 414140de 5dae2223 b00361a3 96177a9c b410ff61 f20015ad`, the 448-bit message `"abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"` = `248d6a61 d20638b8 e5c02693 0c3e6039 a33ce459 64ff2167 f6ecedd4 19db06c1`, and generated messages of every length from 0 to 200 bytes against `sha256sum` (the tests of the library categories). Decimal and hexadecimal conversions round-trip over generated values including `0`, `2^32`, `2^63` and `2^64-1`; arena allocations are checked against an awk model of the same call sequence.

## 17. In-place buffer shift and rotate (added 2026-11-21)

Normative text: `docs/conventions/constants,notations-and-operators.md` 15.10.3. Statements `buf <<&s= n;  buf >>&s= n;  buf <<&r= n;  buf >>&r= n;` and the identical form `buf <- buf OP n;` (the same variable on both sides, the count is the operand of the operator by its precedence, nothing after it but the semicolon). The receiver is a local array, a local or parameter of slice or `str` type (a parameter array by value moves its private copy), or a `$buf` name (when the `buffers` feature is on). Any other left operand (an element, a slice range, a struct, a scalar) and the expression form stay `buffer shift and rotate need a buffer variable as the left operand`; a count that is not an integer is `this operator needs integer operands`; a negative literal count (a unary minus or a subtraction of literals; a bare literal of 2^63 or more is not negative) is `a negative buffer count is not defined` at the count.
- Node (memory range, kind 59): `ND_BUF_MOVE` type = type of the receiver, `a` = receiver node, `b` = count, `c` = operation (0 `<<&s`, 1 `>>&s`, 2 `<<&r`, 3 `>>&r`), `d` = element size in bytes. Parser: `xq_buf_receiver`, `xq_buf_move` (memory_statements), called from `pt_ident` before the assignment forms; `pt_expr_stmt` reports the message for a buffer compound after an expression that is not a memory target.
- Code (`xy_buf_move`, memory_walker): the receiver as pointer in `rax` and length in `rdx` (an array gets its constant length) is pushed, the count is evaluated and read as unsigned of its own width (a signed 8, 16 or 32 bit count is zero extended: -1 of `int8` is 255), then `rdi` = pointer, `rsi` = length, `rdx` = count, `ecx` = element size and one of the rows `buffer_shift_left`, `buffer_shift_right`, `buffer_rotate_left`, `buffer_rotate_right` of `ladder_templates_b.table` (no hole). The moves are whole elements counted in bytes: a shift is a forward or backward `rep movsb` (an overlap is correct) plus `rep stosb` of zero bytes; a count of the length or more clears the buffer; a rotate reduces the count with `div` by the length (never executed for length 0, count 0 changes nothing) and rotates the bytes by three reversals. Aggregate elements of any size use the same rows. Every register of the rows (`rdi rsi rdx rcx rax r8 r9 r10 r11`) is free at a statement boundary of this compiler.
- Identity with the scalar operators (15.10.3) is a corpus program: `ladder/levels/cases/operator_family/buffer_bits_identity_with_scalar_rotates` (widths 8, 16, 32 and 64, counts 0 to 69, 24 pseudo random values each).
- Not built: the borrow and tier rules of 4.3c (no memory-safety layer in the bootstrap compiler); a secret count is refused as a secret loop bound.
