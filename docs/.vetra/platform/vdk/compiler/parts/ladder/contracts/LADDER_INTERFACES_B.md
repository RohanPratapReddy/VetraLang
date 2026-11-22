# Interfaces of language level 1b: the extension points of the bootstrap compiler for typed memory

This file is the contract that four implementers use **concurrently** to add language level 1b (`../../spec/level_one_b_grammar.md`, `level_one_b_semantics.md`, `level_one_b_diagnostics.md`, `ladder_owner_decisions_b.md`) on top of level 1a (`LADDER_INTERFACES.md`, which stays valid; this file never repeats it). It names the new part files, what each owns, the hook calls the existing parts make into them, the constants reserved in `constants.tbl`, and, for **every existing file, the single person who may edit it** and exactly what the edit is. Nothing outside the tables below may be edited. The older contracts (`INTERFACES.md`, `FRONTEND_INTERFACES.md`, `BACKEND_INTERFACES.md`, `LADDER_INTERFACES.md`) are not edited by this rung; this file is append-only after it is accepted (additions only, announced here first, section 13).

## 1. Rules

The rules `lad.noop`, `lad.forward`, `lad.style`, `lad.owner`, `lad.test`, `lad.edit0` of `LADDER_INTERFACES.md` section 1 apply unchanged (with "level 1b" for "level 1a"), plus:

| Rule | Statement |
| :--- | :--- |
| `lad.b.guard` | Every hook is one line (at most three) that calls a function of a new part; the first statement of that function tests the feature (`lv_on(FT_x)`) or the level and returns the "not mine" value (0, or -1 where 0 is a value) when the level is 0, below 1, or the feature is off. A program that uses no construct of this rung therefore compiles to the same bytes as at level 1a, with the same diagnostics and dumps. |
| `lad.b.prefix` | The prefixes of the new parts are `mt_ mv_ xr_ xq_ xb_ xv_ xm_ xy_`; none is used by an existing part (checked by `tools/amalgam.sh`). Constants of a part are `MT_`, `MV_`, `XR_`, `XQ_`, `XB_`, `XV_`, `XM_`, `XY_` prefixed or shared names of section 3. |
| `lad.b.onefile` | A change that two roles need in one existing file is made by its single editor on request, in section 8 first. No role edits a file of another role. |
| `lad.b.nolevel0` | A level-0 compile must not reach any function of a new part except its guard (the tree walker hooks, the type parse hooks and the keyword lookup are the only calls reachable from level 0, each returning before it reads anything but the level slot). |
| `lad.b.fixed` | The exact byte sequences are the rows of `../../spec/ladder_templates_b.table` and `../../spec/ladder_templates.table`; no part emits an instruction byte that is not a row (immediates and displacements are the holes of the rows). |

## 2. Roles

| Role | Short | Owns (new parts) | Edits (existing files) |
| :--- | :-: | :--- | :--- |
| Integrator | I | none | `order.txt`, `constants.tbl` (Edit 0 only: structure and the shared values), `messages_extra.table`, `../../tools/generate_templates.sh` (second table), `README.md` (one table row block, last), the docs of section 9 (last) |
| Lexer, levels, libraries | L | the library files `../../lib/mem.vtra`, `str.vtra`, `hash.vtra` | `levels`, `token_extensions`, `../../lib/README.md` |
| Types | T | `memory_types`, `memory_conversions` | `types`, `prescan`, `constants_evaluator` |
| Parser and attribution | P | `memory_expressions`, `memory_statements`, `memory_declarations` | `expression_parser`, `expression_extensions`, `statement_parser`, `statement_extensions`, `declaration_parser`, `declaration_extensions` |
| Back end | B | `memory_templates` (generated), `memory_codegen`, `memory_walker` | `codegen_extensions`, `runtime_stubs`, `tree_emitter`, `tree_extensions` |

Not edited by anybody in this rung: `state`, `strings`, `syscalls`, `hashing`, `messages` (generated), `diagnostics`, `regions`, `nodes`, `symbols`, `intrinsics`, `attribution`, `sized_integers`, `lexer`, `lexer_extensions`, `units_loader`, `tokens`, `token_dump`, `token_cursor`, `emitter`, `templates` (generated), `template_extensions` (generated), `image`, `codegen`, `driver`, `driver_check`. In particular the lexer, the loader, the driver and `codegen` need no change (the keywords are table entries; the back end hooks live in the new parts), and `attribution` and `sized_integers` are bypassed by the new functions `xr_binary_type`, `xr_unary_type` and `mv_store` (section 6) rather than edited.

## 3. Reserved constants (all are new names except four values; none collides with level 1a)

Values the integrator writes in Edit 0: four new sections `memory lexer`, `memory types`, `memory front`, `memory back` are created empty in `constants.tbl` after `section ladder driver end`, in this order, and the owners fill only their own (L: `memory lexer`; T: `memory types`; P: `memory front`; B: `memory back`). Constants shared across roles are written by I from this table.

**Four existing constants change value** (all are table or mask sizes of level 1a, none is reachable from level 0): `LV_ALL_FEATURES` 8190 becomes 1048574 (bits 1..19), `XK_COUNT` 14 becomes 17, `XK_TABLE_BYTES` 448 becomes 544, `STUB_COUNT` 2 becomes 4.

| Group | Names and values |
| :--- | :--- |
| Keyword token kinds (`ladder_token_kinds`, distinct, inside the range 128..191 reserved by level 1a, numbers that level 1a left unused) | `TK_KW_SIZEOF 132, TK_KW_ALIGNOF 133, TK_KW_SLICE 138` |
| Type kinds (`type_kinds`) | `TY_REF 14, TY_ARRAY 15, TY_SLICE 16` |
| Node kinds (`node_kinds`, distinct; level 1a uses 40..49) | `ND_ADDRESS 50, ND_DEREF 51, ND_INDEX 52, ND_SLICE_RANGE 53, ND_MEMBER 54, ND_SLICE_MAKE 55, ND_MEM_STORE 56, ND_MEM_STORE_OP 57, ND_FOREACH 58`; `ND_MEM_FIRST 50`, `ND_MEM_END 64` |
| Feature ids (bit n of `SL_LV_FEATURES`) | `FT_POINTERS 13, FT_BUFFERS 14, FT_ARRAYS 15, FT_SLICES 16, FT_STRINGS 17, FT_SIZEOF 18, FT_FOREACH 19` |
| Access kinds (`access_kinds`) | `AK_NONE 0, AK_UINT8 1, AK_INT8 2, AK_UINT16 3, AK_INT16 4, AK_UINT32 5, AK_INT32 6, AK_WORD 7, AK_FAT 8` |
| Shapes (`memory_shapes`) | `SH_SCALAR 0, SH_FAT 1, SH_ARRAY 2` (the form of a stored value); `IB_ARRAY 0, IB_FAT 1` (the form of an index or slice base) |
| Stubs (`ladder_stubs`) | `STUB_BOUNDS 2, STUB_STRING_EQUAL 3`; `STUB_COUNT 4` |
| Limits | `MT_TYPE_MAX 65536`, `MT_RECORD_WORDS 4`, `MT_RECORD_BYTES 32`, `MT_TYPE_BYTES 2097152`, `MT_INTERN_SLOTS 131072`, `MT_INTERN_BYTES 1048576`, `ARRAY_FRAME_MAX 65536`, `ARRAY_COUNT_MAX 4294967295`, `OBJECT_MAX 4294967295`, `MAX_ARG_SLOTS 510`, `FOREACH_SLOTS 4`, `SCALE_MAX 2147483647`, `FAT_BYTES 16` |
| State slots | Lexer family: `SL_RANGE_LEXER + 71 .. 95` free for L (`SL_LV_FIRST + 7 .. 31`), `+ 224 .. 255` free (unused by this rung). Front range: `SL_RANGE_FRONT + 192 .. 223` types (`SL_MT_*`: `SL_MT_COUNT`, `SL_MT_TABLE`, `SL_MT_HASH`, `SL_MT_BUFTYPE`, `SL_MT_LINE`), `+ 224 .. 255` conversions (`SL_MV_*`), `+ 256 .. 287` expressions (`SL_XR_*`), `+ 288 .. 319` statements (`SL_XQ_*`), `+ 320 .. 351` declarations (`SL_XB_*`, among them `SL_XB_SLOTS`, the running slot of the parameter list being parsed). Back range: `SL_RANGE_BACK + 192 .. 255` memory code generation (`SL_XM_*`), `+ 256 .. 287` memory walker (`SL_XY_*`); the stub chain heads of the two new stubs are `SL_RS_HEAD + 2` and `SL_RS_HEAD + 3` (inside the level-1a range, unused by it: `SL_XG_FIRST + 34, + 35`). Driver range: nothing. |
| Regions | `RG_TYPE` (core region, "type table", 16 MiB, unused before this rung): type records, `MT_RECORD_BYTES` each (T). `RG_INTERN` ("intern table", 16 MiB, unused before): the type hash, `MT_INTERN_SLOTS` words of `record index + 1` (T). `RG_SPARE_B` stays the parameter type table of level 1a; `RG_TMP` is used by no new part; `RG_SPARE_C`, `RG_SPARE_D` unassigned. |
| Messages | the 24 rows of `../../spec/ladder_messages_b.table` (keys `diag_*`, constants `MSG_*` by the generator, ids 136 to 159 after the 45 rows of level 1a and the primitive rows) |
| Template functions | one `xv_<id>` per row of `../../spec/ladder_templates_b.table` (55 rows), emitted by the generator into `memory_templates` |
| Symbol words | `SM_TYPE` of a `$buf` record holds the type word of its `Arr[T:N]` (0 at level 0); no new word |
| Narrow kinds | none: `NK_NONE` for every new type kind |

## 4. New parts and `order.txt`

Final order (new parts in bold; level-1a new parts are plain). A new part may call every part above it and, by the hook rule, is called by the existing parts named in section 7.

```text
state strings syscalls hashing messages diagnostics regions levels tokens token_extensions lexer lexer_extensions units_loader
token_dump token_cursor nodes symbols sized_integers types attribution intrinsics constants_evaluator **memory_types** **memory_conversions**
prescan expression_parser expression_extensions **memory_expressions** statement_parser statement_extensions **memory_statements**
declaration_parser declaration_extensions **memory_declarations** emitter templates template_extensions **memory_templates** image codegen
codegen_extensions runtime_stubs **memory_codegen** tree_emitter tree_extensions **memory_walker** driver
```

| Part | Prefix | REQUIRES | Owner | Owns |
| :--- | :--- | :--- | :-: | :--- |
| `memory_types` | `mt_` | `state,strings,hashing,messages,diagnostics,regions,levels,tokens,token_cursor,nodes,symbols,sized_integers,types,constants_evaluator` | T | the type table and interning, layout (size, alignment, slots, access kind), the type grammar of `&T`, `&[T]`, `Arr[T:N]`, `str`, buffer heads and types, `$sizeof`/`$alignof` values, element and field checks |
| `memory_conversions` | `mv_` | `state,strings,messages,diagnostics,levels,token_cursor,nodes,symbols,sized_integers,types,attribution,constants_evaluator,memory_types` | T | the conversion rule, casts, operator typing for the new kinds, string literal retyping |
| `memory_expressions` | `xr_` | `state,diagnostics,levels,token_cursor,nodes,symbols,sized_integers,types,attribution,constants_evaluator,memory_types,memory_conversions,expression_parser,expression_extensions` | P | prefix and postfix forms, members, `$slice`, `$sizeof`, buffer names, operator type hooks |
| `memory_statements` | `xq_` | `state,strings,diagnostics,levels,token_cursor,nodes,symbols,sized_integers,types,attribution,constants_evaluator,memory_types,memory_conversions,expression_parser,expression_extensions,memory_expressions,statement_parser,statement_extensions` | P | stores through memory targets, memory declarations, the collection loop |
| `memory_declarations` | `xb_` | `state,strings,diagnostics,levels,token_cursor,nodes,symbols,sized_integers,types,attribution,constants_evaluator,memory_types,memory_conversions,expression_parser,expression_extensions,memory_expressions,statement_parser,statement_extensions,memory_statements,declaration_parser,declaration_extensions` | P | parameter slots, parameter and field type checks, buffer element types in the main pass |
| `memory_templates` | `xv_` | `state,emitter,templates` | B | one function per row of `ladder_templates_b.table` (generated, never edited) |
| `memory_codegen` | `xm_` | `state,diagnostics,levels,emitter,templates,template_extensions,memory_templates,codegen,codegen_extensions,runtime_stubs,memory_types` | B | the hooks of section 6.4 (loads, stores, index, slice, fat values, string compare, fill and copy) |
| `memory_walker` | `xy_` | `state,levels,symbols,types,nodes,memory_types,codegen,codegen_extensions,memory_codegen,tree_emitter,tree_extensions` | B | the walker for the new node kinds and for old nodes of the new types |

`runtime_stubs` (an existing part of level 1a, edited by B) gets `memory_templates` in its header `REQUIRES`. The six-parameter, 120-line and symbol rules apply; the unit stays far below the ceiling (2,490 live symbols of 32,768 before this rung, estimated 3,200 after).

## 5. Level plumbing (owner L)

`levels` learns the seven new features: the table that maps `--feat` names and ids to feature bits (the ids `F1.20 .. F1.26` and the names `pointers buffers arrays slices strings sizeof foreach` to bits 13 to 19), and the default mask `LV_ALL_FEATURES` (constant, changed by I). `lv_on(id)` and `lv_option` keep their contracts. Nothing in `driver` changes. `token_extensions` gets three keyword entries (`$sizeof`, `$alignof` guarded by `FT_SIZEOF`; `$slice` by `FT_SLICES`) in its table (`XK_COUNT`, `XK_TABLE_BYTES` changed by I), with the names `KW_SIZEOF`, `KW_ALIGNOF`, `KW_SLICE` for dumps and the spellings `'$sizeof'` etc. for "expected X" messages. `xk_lookup` returns 0 for them at level 0 and with the feature off (so the primitive message `unknown $-keyword` is raised).

## 6. Contracts of the new parts

### 6.1 Types (T): `memory_types` (`mt_`)

| Function | Notes |
| :--- | :--- |
| `mt_ref(elem)`, `mt_slice(elem)`, `mt_array(elem, n)` | the interned type word (kinds `TY_REF`, `TY_SLICE`, `TY_ARRAY`); a new record on first sight (capacity: the region message, tag 2); `mt_str()` is `mt_slice(TY_UINT8)` |
| `mt_elem(tw)`, `mt_length(tw)`, `mt_size(tw)`, `mt_align(tw)` | record accessors and layout (semantics 2.2) for every type word including the scalar kinds and `TY_STRUCT` (`8 * fields`) |
| `mt_slots(tw)` | frame slots of a value of the type: 1 for every kind below 15 except `TY_SLICE`, 2 for `TY_SLICE`, `ceil(size / 8)` (at least 1) for `TY_ARRAY`; defined at every level (returns 1 for level-0 kinds) |
| `mt_access(tw)` | the access kind `AK_*` of a pointee or element type |
| `mt_is_fat(tw)`, `mt_is_array(tw)`, `mt_is_ref(tw)`, `mt_is_scalar(tw)` | kind predicates (`mt_is_scalar` is true for every kind that fits one register and false for slice and array) |
| `mt_parse()` | the type at the cursor when it is `&`, `&&`, `&mut`, `&[`, `Arr[` or the identifier `str` (features on), else 0 with nothing consumed; consumes the type; fatal: `type.element.void`, `type.element.struct`, `array.length.zero`, `array.size`; element types and `N` are parsed with `ty_parse` and `ce_expr` |
| `mt_lenient()` | as `mt_parse` for the pre-scan: never fatal; returns 0 when the type is not readable (the pre-scan then ignores the declaration) |
| `mt_reserved(name, len)` | 1 for `Arr` and `str` when the feature of the type is on |
| `mt_buf_head()` | pre-scan: at the `[` of a `$buf` with feature `buffers` on (or `uint8`): reads `[ T : cexpr ]`, leaves `SL_FE_BUFSZ` = `N * sizeof(T)` and `SL_MT_BUFTYPE` = the array type word; returns 2 when read, 3 when the head is not readable (the declaration is ignored), 0 when it is not mine |
| `mt_buf_type(rec)` | stores `SL_MT_BUFTYPE` in `SM_TYPE` of the buffer record the pre-scan or the main pass just created; no-op at level 0 |
| `mt_buf_element(tw, count, line)` | the main pass: the checks of a `$buf` head (element kinds, product against `OBJECT_MAX`, the level-0 buffer messages are left to `pd_buf`); returns the size in bytes |
| `mt_field_check(tw, line)` | fatal `field.type` for a slice, string or array field type; no-op otherwise |
| `mt_const_wanted()`, `mt_const_primary()` | the constants evaluator's hook: `$sizeof(type)` and `$alignof(type)` inside a constant expression (value returned, `SL_CE_TYPE` set to `TY_UINT64`) |
| `mt_size_value(kw, line)` | the value of `$sizeof`/`$alignof` for the type just parsed; fatal `sizeof.void` |

Record layout (`RG_TYPE`): four words per record: kind, element type word, length, byte size. The intern table (`RG_INTERN`) holds `index + 1`, linear probing, hash over the three key words with the FNV mix of `hashing`.

### 6.2 Types (T): `memory_conversions` (`mv_`)

| Function | Notes |
| :--- | :--- |
| `mv_store(dst, node, line)` | the rule `typ2.convert`: no-op returning 0 when no new kind is involved and the sized feature is off; otherwise a new kind is handled here (retyping a string literal node in place: `NF_TYPE` becomes the `str` type word) and every other pair is delegated to `sz_check_store`; fatal `type.mismatch` at `line` |
| `mv_param(callee, index, node, line)` | the same for argument `index` against `sz_param_get(callee, index)` |
| `mv_cast_ok(dst, src)` | `typ2.cast`: calls `sz_cast_ok` for pairs without a new kind |
| `mv_binary(op, left, right, line)` | for a binary operator over the nodes `left`, `right`: returns the result type word or -1 when neither operand has a new kind (level 0 and 1a rules then give the type); fatal `arith.pointer`, `operand.notscalar`, `compare.slice`; a string literal operand of `==`/`!=` against a string is retyped in place |
| `mv_unary(op, child, line)` | the result type of `- ! ~` over a child of a new kind, or -1; fatal `arith.pointer`/`operand.notscalar` for `-` and `~` |
| `mv_literal_zero(node)` | 1 when the node is the integer literal 0 (the null pointer rule) |
| `mv_index_ok(node)` | 1 for an integer-kind or literal node |
| `mv_types_on()` | 1 when any of the features `sized`, `pointers`, `arrays`, `slices` is on (the guard of the parameter type table) |

### 6.3 Parser and attribution (P): `memory_expressions` (`xr_`), `memory_statements` (`xq_`), `memory_declarations` (`xb_`)

| Function | Notes |
| :--- | :--- |
| `xr_prefix(kind, line)` | called by `pe_unary` when the token kind is `&` or `*` and feature `pointers` is on: returns the `ND_ADDRESS` or `ND_DEREF` node (operand parsed here with `pe_unary`); 0 when not mine |
| `xr_postfix(node)` | called on the result of `pe_primary`: applies `{ [ subscript ] | . member }`; builds `ND_INDEX`, `ND_SLICE_RANGE`, `ND_MEMBER`; a `.` after a value that is not fat or array is left unconsumed (level-0 `expected ';'`); the index and the bounds are attributed with `mv_index_ok` |
| `xr_member(hash, name, len, line)` | called at the top of `pe_field` (the identifier is already consumed; the variable is looked up here) before the struct check: a slice or array typed variable followed by `. len` or `. ptr` gives the `ND_MEMBER` node, 0 otherwise |
| `xr_buffer(rec, line)` | the node of a buffer name: with `[` or `.` next, an `ND_BUF` of the array type; otherwise an `ND_BUF` of type `ptr` (`uint8`) or `&T` |
| `xr_primary(kind, line)` | called from `xe_primary`: `$sizeof(type)`, `$alignof(type)` (an `ND_INT` of type `uint64`), `$slice(p, n)` (`ND_SLICE_MAKE`) |
| `xr_binary_type(op, left, right, line)` | the result type word of the binary node: `mv_binary` when it is not -1, else `at_binary`; also called by the synthesized binary node of compound assignment |
| `xr_unary_type(kind, child, line)` | likewise for `- ! ~` (`mv_unary`, else `at_unary`) |
| `xq_store(expr, line)` | called by `pt_expr_stmt` when the next token is `<-` or an assignment operator: builds `ND_MEM_STORE` or `ND_MEM_STORE_OP` when `expr` is `ND_DEREF` or `ND_INDEX` (the value converted by `mv_store`), 0 otherwise |
| `xq_member_assign(rec)` | called by `pt_field_assign` and `xs_assign_op` for `IDENT . IDENT` forms: fatal `member.assign` when `rec` is a slice or array variable, else 0 |
| `xq_var_init(tw)` | replaces the initializer of `pt_var`: for a type of a new kind reads the optional `<- expr` (a bare declaration is allowed for arrays and slices), converts it, checks `array.frame` against the variable name, returns the initializer node (0 for a bare declaration); for every other type it behaves as the level-0 text it replaces (expects `<-`, parses, `xe_store`) |
| `xq_foreach_amp()`, `xq_foreach(line, hash, name, len, collection, byref)` | called from `xs_for` after `(` and after the first expression when no `..` follows: the collection loop of section 6.3 of the semantics (4 slots, `ND_FOREACH`) |
| `xb_param_slot(count, tw)`, `xb_param_slots(count)` | called by `pd_params`: the frame slot of parameter `count` (running sum of `mt_slots`, kept in `SL_XB_SLOTS`, reset at `count` = 0) and the total slot count for `SL_FE_LOCALS` |
| `xb_param_check(tw)` | fatal `array.value` for an array parameter; `xb_return_check(tw)` for the return type in `pd_fn` |
| `xb_field_check(tw, line)` | `mt_field_check` for the fields of `pd_struct` |
| `xb_buf()` | the main pass of `pd_buf` at the `[` : reads `[ T : cexpr ]` (element type through `mt_parse`, count through `ce_expr`), checks it with `mt_buf_element`, leaves the cursor after `]` and returns the size in bytes; `pd_buf_known` and `pd_buf_lay_out` then call `mt_buf_type(rec)` |

Node operand layouts (the tables of `FRONTEND_INTERFACES.md` section 3 and `LADDER_INTERFACES.md` section 6.3 continue; `type` = `NF_TYPE`; "node" means the address of a node):

| Kind | type | a | b | c | d |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ND_ADDRESS` | `&T` | operand node: `ND_LOCAL`, `ND_DEREF`, `ND_INDEX` or `ND_FIELD` | | | |
| `ND_DEREF` | pointee `T` | pointer-valued node | | | |
| `ND_INDEX` | element type | base node | index node | `IB_ARRAY` or `IB_FAT` | element count `N` (array and buffer), 0 for fat |
| `ND_SLICE_RANGE` | result slice type | base node | low node or 0 | high node or 0 | `IB_*` \| (`N` <&s 8) |
| `ND_MEMBER` | `uint64` (len) or `&T` (ptr) | base node | 0 len, 1 ptr | `IB_*` | `N` for arrays |
| `ND_SLICE_MAKE` | slice type | pointer node | count node | | |
| `ND_MEM_STORE` | type of the target | target node (`ND_DEREF` or `ND_INDEX`) | value node | | |
| `ND_MEM_STORE_OP` | type of the target | target node | right operand node | operator token kind | decision word (`at_flags`) |
| `ND_FOREACH` | type of the loop variable | collection node | body `ND_BLOCK` | flags: bit 0 by reference, bits 8..15 `IB_*` | slot of the variable (hidden: `d+1` pointer, `d+2` length, `d+3` index); the element count of an array collection is in `mt_length` of its type word |
| `ND_VAR`, `ND_ASSIGN` | declared type | first slot of the block | initializer node or 0 (zero fill) | | |
| `ND_LOCAL` | declared type | first slot of the block | | | |
| `ND_PARAM` | declared type | frame slot (not the ordinal) | | | |
| `ND_BUF` | `ptr`, `&T` or the array type | the buffer's symbol record | | | |
| `ND_STR` | `ptr`, or the `str` type word once retyped | decoded bytes | byte count | | |
| `ND_FUNCTION` | return type | | | | `NF_D` counts all slots including blocks |

### 6.4 Back end (B): `memory_templates`, `memory_codegen` (`xm_`), `memory_walker` (`xy_`), `runtime_stubs`

Hooks (all return 0 unless stated; the temporaries count `SL_CG_DEPTH` is adjusted by the hook that pushes or pops, so no caller counts). Byte sequences are the rows named (`xv_<row>`), the 1a rows keep their `xt_` functions.

| Hook | When | Effect |
| :--- | :--- | :--- |
| `xm_load(access)` | `rax` = address | `load_uint8` .. `load_word` rows; `load_fat` for `AK_FAT`; nothing for `AK_NONE` |
| `xm_store_open(shape)` | after the value | `push rax` (depth +1); for `SH_FAT` `push rax ; push rdx` (+2); for `SH_ARRAY` `push rax` (the source address) |
| `xm_store_close(shape, access_or_size)` | after the target address in `rax` | scalar: `store_prepare` (`mov rcx, rax ; pop rax`) then `store_byte/half/dword/word`; fat: `store_prepare_fat` then `store_fat`; array: `copy_prepare`, `mov_ecx_imm32` (the byte count), `rep_movsb`; depth -1 or -2 |
| `xm_index_open(kind)` | after the base | `IB_ARRAY`: `push rax` (+1); `IB_FAT`: `push rax ; push rdx` (+2) |
| `xm_index_close(kind, count, size)` | after the index in `rax` | `IB_ARRAY`: `cmp_rax_imm32` + `jae` when `count <= 2147483647`, else `mov_rcx_imm64` + `cmp_rax_rcx` + `jae`; `IB_FAT`: `pop_rdx`, `cmp_rax_rdx`, `jae_rel32`; the `jae` is `rs_use_jae(STUB_BOUNDS)`; then `scale_rax_imm32` (not for size 1), `pop_rcx`, `add_rax_rcx` |
| `xm_scale(size)` | after an integer operand of a pointer operation | `scale_rax_imm32` unless `size` is 1; `size` above `SCALE_MAX` is an internal error (the front end rejects it) |
| `xm_slice_open()` | after the fat base | `push_rax ; push_rdx` (+2) |
| `xm_slice_lo()` | after `lo` in `rax` | `push_rax` (+1) |
| `xm_slice_hi_default()` | in place of `hi` | `load_rax_stack_d8` with displacement 8 |
| `xm_slice_close(size)` | after `hi` in `rax` | `cmp_rax_stack_d8` (8), `ja_rel32` (`rs_use_ja(STUB_BOUNDS)`), `pop_rcx`, `cmp_rcx_rax`, `ja_rel32`, `sub_rax_rcx`, `mov_rdx_rax`, `drop_stack_word`, `pop_rax`, `scale_rcx_imm32` (not for size 1), `add_rax_rcx`; depth -3 |
| `xm_array_length(n)` | an array or a string literal in `rax` becomes fat | `mov_edx_imm32` with `n` (at most 4294967295) |
| `xm_member_length()` | a fat value | `mov_rax_rdx` |
| `xm_make_open()`, `xm_make_close()` | `$slice(p, n)` | `push_rax` (+1) ; `slice_new_finish` (-1) |
| `xm_fat_load(slot)`, `xm_fat_store(slot)` | fat local `slot` is the block's first slot | `cg_local_load(slot+1)` + `load_rdx_slot_d8/d32` of `slot`; `cg_local_store(slot+1)` + `store_rdx_slot_d8/d32` |
| `xm_zero_fill(slot, m)` | `$var` of an array without initializer | `zero_fill_lea_d8/d32` of slot `slot+m-1`, `zero_eax`, `mov_ecx_imm32` (m), `rep_stosq` |
| `xm_copy_open()`, `xm_copy_close(size)` | array copy into a local | `push_rax` ; (the destination `cg_addr_of`) ; `copy_prepare`, `mov_ecx_imm32`, `rep_movsb` |
| `xm_field_address(offset)` | a struct pointer in `rax` | `lea_rax_field_d8/d32` |
| `xm_call_arg_fat(index)` | a fat argument in `rax:rdx`, `index` the 1-based slot of its pointer | semantics section 9 (`frame.push`) using `push_rax`, `push_rdx`, `store_stack_arg_d8/d32`, `store_stack_arg_rdx_d8/d32` with the displacements of level 1a (`8*6 + 8*(slot-7)`) |
| `xm_param_fat(slot)` | prologue of a fat parameter at argument slots `slot`, `slot+1` | spills as `frame.prologue`; sets `SL_CG_SLOTS` to `slot + 2` |
| `xm_compare_open()`, `xm_compare_close(negate)` | string equality | `push_rax ; push_rdx` (+2) ; `string_compare_args` (-2), `call_rel32` threaded by `rs_use_call(STUB_STRING_EQUAL)`, `flip_low_bit` when `negate` |
| `rs_use_jae(stub)`, `rs_use_ja(stub)`, `rs_use_call(stub)` (in `runtime_stubs`) | | emit `jae_rel32`, `ja_rel32`, `call_rel32` and thread the site on the chain `SL_RS_HEAD + stub` as `rs_use` does for `jmp` |
| `rs_emit_all()` (existing, extended) | at the start of `cg_finish` | after panic and unreachable: the row `rt_trap_bounds` when its chain is not empty, then `rt_str_eq`; each chain is resolved to its stub |
| `xg_param(index, kind)` (existing, changed limit) | | the limit `MAX_PARAMS_LADDER` becomes `MAX_ARG_SLOTS` |

Walker (`xy_`): `xy_expr(node)` is called first in `te_expr` and returns 1 when it emitted the node: an `ND_LOCAL` of slice or array type, an `ND_STR` retyped to a slice, an `ND_BINARY` whose operand types make it a string comparison or a pointer operation, and every kind `ND_MEM_FIRST .. ND_MEM_END - 1` (also reached through `xw_expr`); `xy_stmt(node)` first in `te_stmt` for `ND_VAR` and `ND_ASSIGN` of slice or array type and for the new statement kinds (also through `xw_stmt`); `xy_param(par)` in the parameter loop of `te_function` returns 1 for a fat parameter; `xw_call(node)` (existing, extended) takes over every call that has a fat argument or more than six argument slots, using `xm_call_arg_fat`, `xg_call_open(slots)`, `xg_call(label, slots)`; the cases below `ND_MEM_FIRST` that `xy_` does not own fall through to the old code. The tables of the semantics (section 11) are the specification of each node.

Constraints for B: a level-0 or level-1a program must not reach any `xm_`/`xy_` function except the guard of `xy_expr`, `xy_stmt` and `xy_param`; `LABEL_MAX` and the function-label limit stay; the stubs use chains, not labels; every row of `ladder_templates_b.table` is checked against the table with `as` in the back end tests; `rt_str_eq` clobbers `rax rdx rsi rdi` and uses no stack, so the call needs no alignment pad.

## 7. Hook table: calls from existing parts into new parts

| File | Place | Hook line (summary) | Guard |
| :--- | :--- | :--- | :--- |
| `types` | first statement of `ty_parse` | `$var: int64 mt <- mt_parse(); $if (mt != 0) { $ret mt; }` | 0 at level 0 and with the features off |
| `types` | first statement of `ty_lenient` | the same with `mt_lenient()` | |
| `types` | `ty_is_typename` | `\|\| mt_reserved(name, len) != 0` | |
| `prescan` | first statement of `ps_buf_head` | `$var: int64 mt <- mt_buf_head(); $if (mt == 2) { $ret 1; } $if (mt == 3) { $ret 0; }` | |
| `prescan` | in `ps_buf` after the record of the buffer is created | `mt_buf_type(rec);` | |
| `constants_evaluator` | first statement of `ce_primary` | `$if (mt_const_wanted() != 0) { $ret mt_const_primary(); }` | |
| `expression_parser` | `pe_unary`: the prefix test and the final `$ret pe_primary();` | `$var: int64 mem <- xr_prefix(kind, line); $if (mem != 0) { $ret mem; }` before the prefix branch; `$ret xr_postfix(pe_primary());` | |
| `expression_parser` | `pe_field` first statement | `$var: int64 mem <- xr_member(hash, name, len, line); $if (mem != 0) { $ret mem; }` (the record is looked up inside) | |
| `expression_parser` | `pe_variable`, the `SK_BUF` branch | `$ret xr_buffer(rec, line);` | |
| `expression_parser` | `pe_combine`, the node construction | `at_binary(op, lt, rt)` becomes `xr_binary_type(op, left, right, line)` | |
| `expression_parser` | `pe_unary`, the unary node | `at_unary(kind, nd_get(child, NF_TYPE))` becomes `xr_unary_type(kind, child, line)` | |
| `expression_extensions` | `xe_primary` | the three keywords: `$var: int64 mem <- xr_primary(kind, line); $if (mem != 0) { $ret mem; }` | |
| `expression_extensions` | `xe_store`, `xe_arg_check` | bodies replaced by `$ret mv_store(dst, node, line);` and `$ret mv_param(callee, index, node, line);` (`mv_*` delegate to the level-1a checks) | |
| `expression_extensions` | `xe_cast` | `sz_cast_ok(tw, ...)` becomes `mv_cast_ok(tw, ...)` | |
| `statement_parser` | `pt_expr_stmt` | after the `<-` test is replaced: `$if (tc_kind() == TK_OP_ASSIGN \|\| xs_is_assop(tc_kind()) != 0) { $var: int64 st <- xq_store(expr, line); $if (st != 0) { $ret st; } }` before the level-0 error | |
| `statement_parser` | `pt_var` | the four statements from `tc_expect(TK_OP_ASSIGN)` through `xe_store(tw, init, iline)` become `init <- xq_var_init(tw);`; `st_add(SL_FE_LOCALS, 1)` becomes `st_add(SL_FE_LOCALS, mt_slots(tw))` | |
| `statement_parser` | `pt_field_assign` first statement | `xq_member_assign(rec);` | |
| `statement_extensions` | `xs_for` | `byref <- xq_foreach_amp();` after `tc_expect(TK_OP_LPAREN)`; the `..` test becomes `$if (byref != 0 \|\| (tc_kind() != TK_OP_DOTDOT && tc_kind() != TK_OP_DOTDOTEQ)) { $ret xq_foreach(line, hash, name, len, start, byref); }` | |
| `statement_extensions` | `xs_assign_op` first statement; the synthesized binary node | `xq_member_assign(rec);`; `at_binary` becomes `xr_binary_type` | |
| `declaration_parser` | `pd_params` | `sm_set(rec, SM_ADDR, count)` becomes `sm_set(rec, SM_ADDR, xb_param_slot(count, tw))`; the `ND_PARAM` slot argument `count` becomes `sm_get(rec, SM_ADDR)`; `st_set(SL_FE_LOCALS, count)` becomes `st_set(SL_FE_LOCALS, xb_param_slots(count))`; after the void test: `xb_param_check(tw);` | |
| `declaration_parser` | `pd_struct` (the field loop) | `xb_field_check(tw, line);` | |
| `declaration_parser` | `pd_buf` | the element-type test and the size read: `xb_buf` as section 6.3; `pd_buf_known`/`pd_buf_lay_out` call `mt_buf_type(rec)` | |
| `declaration_parser` | `pd_fn` return type | `xb_return_check(rtype);` | |
| `declaration_extensions` | `xd_param_types` | records the types for every parameter (no change of text: it already uses `sz_param_set` with the node's type word; the guard `lv_on(FT_SIZED) == 0` becomes `mv_types_on() == 0`) | |
| `codegen_extensions` | `xg_param` | the limit `MAX_PARAMS_LADDER` becomes `MAX_ARG_SLOTS` | |
| `runtime_stubs` | header `REQUIRES`; `rs_emit_all`; new `rs_use_jae`, `rs_use_ja`, `rs_use_call` | as section 6.4 | |
| `tree_emitter` | first statement of `te_expr` and of `te_stmt`; the parameter loop of `te_function` | `$if (xy_expr(node) != 0) { $ret 0; }`; `$if (xy_stmt(node) != 0) { $ret 0; }`; `$if (xy_param(par) == 0) { cg_fn_param(...); }` | |
| `tree_extensions` | `xw_expr`, `xw_stmt`, `xw_call`, `xw_params` | dispatch of the kinds `ND_MEM_FIRST .. ND_MEM_END - 1` to `xy_expr`/`xy_stmt`; `xw_call` extended as section 6.4 | |

## 8. Ownership of existing files: exact edit lists

| File | Editor | Edit (and nothing else) |
| :--- | :-: | :--- |
| `levels.vtra` | L | the feature name and id table (seven entries), nothing else |
| `token_extensions.vtra` | L | three keyword entries, their names and spellings |
| `../../lib/README.md` | L | one row per library (`mem`, `str`, `hash`) |
| `types.vtra` | T | three hook lines of section 7 |
| `prescan.vtra` | T | two hook lines |
| `constants_evaluator.vtra` | T | one hook line |
| `expression_parser.vtra` | P | the six hooks listed (prefix, postfix, member, buffer, binary type, unary type) |
| `expression_extensions.vtra` | P | `xe_primary`, `xe_store`, `xe_arg_check`, `xe_cast` |
| `statement_parser.vtra` | P | `pt_expr_stmt`, `pt_var`, `pt_field_assign` |
| `statement_extensions.vtra` | P | `xs_for`, `xs_assign_op` |
| `declaration_parser.vtra` | P | `pd_params`, `pd_struct`, `pd_buf` (and its helpers), `pd_fn` |
| `declaration_extensions.vtra` | P | the guard of `xd_param_types` |
| `codegen_extensions.vtra` | B | the limit in `xg_param` |
| `runtime_stubs.vtra` | B | header, `rs_emit_all`, three new functions |
| `tree_emitter.vtra` | B | the three hooks |
| `tree_extensions.vtra` | B | the dispatch and `xw_call` |
| `order.txt`, `messages_extra.table`, `constants.tbl` (structure and shared values), `../../tools/generate_templates.sh` | I | Edit 0 (section 9) |
| `README.md` (this folder) | I | one row block for the eight new parts, last |
| every other existing file | nobody | not edited |

Cross-role requests: a missing function or constant is asked of its owner by editing section 6 first (append-only). Conflicts between hunks are impossible by construction: each existing file has one editor; each new part has one owner.

## 9. Edit 0 (integrator, first)

1. `order.txt`: the order of section 4.
2. The eight new part files, empty (header only, `# LEVEL L0`, correct `REQUIRES` and `PROVIDES`); `memory_templates` is created by the generator (step 5); `sh tools/amalgam.sh --check` (after regenerating) must pass with the stubs.
3. `constants.tbl`: the three new sections `memory lexer`, `memory types`, `memory front`, `memory back` and the shared values of section 3 (including the four changed values); the unit and every level-0 and level-1a test must still pass.
4. `messages_extra.table`: append the rows of `../../spec/ladder_messages_b.table` after those of `ladder_messages.table`; run `sh tools/gen_messages.sh`.
5. `tools/generate_templates.sh`: a second ladder table: options `--memory-table FILE` (default `spec/ladder_templates_b.table`), `--memory-out FILE`, `--memory-stdout`, output `compiler/parts/features/memory/memory_templates.vtra` with functions `xv_<id>` (same row format, same checks); `--check` verifies it too. Run it.
6. `tests/platform/vdk/compiler/ladder_levels/FORMAT.md` (append-only): the categories of section 10; `cases/<category>/CATEGORY` files already exist.
7. Run the full suite: the unit is unchanged in behaviour.

At the end (after B's last merge): the integrator updates `../../spec/language_ladder.md` (level table row 1b: state; `lev.feat` ids; the pinned spelling pointers), `../../spec/README.md` and `README.md` of this folder, and bumps nothing else.

## 10. Test and corpus ownership

`tests/platform/vdk/compiler/ladder_levels/` (harness and self-test already delivered; the new category directories with their `CATEGORY` files are delivered with this contract). The case author of a category is never its implementer; the rotation is L to T to P to B to L. Categories (directory names under `cases/`), implementer (`owner=` in `CATEGORY`) and author:

| Category | Features | Implementer | Author | Minimum hand cases | Oracle |
| :--- | :--- | :-: | :-: | :-: | :--- |
| `pointer_types` | F1.20 | P | T | 60 | hand values; level-0 twins with `load_i64`/`store_i64` for the 64-bit pointee cases |
| `buffers` | F1.21 | T | L | 30 | level-0 twins; byte identity of `$buf[uint8:N]` with the primitive compiler |
| `arrays` | F1.22 | B | P | 70 + about 5000 generated | awk model of index and bound cases; frame layout by hand |
| `slices` | F1.23 | B | L | 90 | hand values; level-0 twins using `load_u8`/`load_i64` over a buffer |
| `strings` | F1.24 | T | P | 60 | hand values; `printf` bytes |
| `bounds_checks` | F1.22, F1.23 | B | T | 40 | exact stderr (29 bytes) and status 1; stub bytes against `as`/`objdump` |
| `sizeof_alignof` | F1.25 | T | B | 30 | hand-computed layouts |
| `foreach` | F1.26 | P | B | 24 | level-0 twins with `$while` |
| `library_memory` | ports | L | B | 30 | awk model of the same call sequence |
| `library_strings` | ports | L | B | 40 | `printf` and awk conversions |
| `library_hashes` | ports | L | T | 40 | published vectors, host `sha256sum` over generated inputs, awk with `u64.awk` for FNV |
| `byte_templates_memory` | all | B | L | 40 | `as` and `objdump` over the text column of `ladder_templates_b.table` and the worked sequences |
| `level_one_a_unchanged` | all | I | I | 60 | the level-1a corpus programs compiled with the features of this rung on and with only the level-1a features: identical bytes |
| `memory_interactions` | all | I | I | 30 | interaction cases across features (constants and `$sizeof` in lengths, `uint16` elements, loops with `$break` inside memory code) |

Per feature at least: one positive case per documented behaviour, one rejected case per diagnostic of `level_one_b_diagnostics.md` that the feature can raise (exact tag, file, line, text), one boundary case (index at `N-1` and `N`, empty slice, length `0xFFFFFFFF` buffer view, 255 parameters with slices), one interaction case with each neighbouring feature, one hostile case (very long slice chains, deep array nesting), and one feature-off case (`--feat` without the feature expecting the level-0 message). A deliberately wrong expectation must fail the harness (`selftest.sh`).

## 11. Library ports (owner L)

`../../lib/mem.vtra`, `str.vtra`, `hash.vtra` with the surfaces of semantics section 16, imported by the corpus as `$import: $bt::mem;` with `.flags` entries `--root bt=<relative path to platform/vdk/lib>`. They contain only constructs of levels 0, 1a and 1b, carry `$lang: 1;`, are compiled by the bootstrap compiler (never by the primitive compiler), follow the naming rules of the repository (no numbers or ordinal words in names or text) and pass `tools/lint_names.sh`. The author of the library categories is not L (section 10). L may begin the ports against the spec before the compiler is complete and finishes them against the corpus.

## 12. Order of work and handshakes

1. Edit 0 (I). 2. In parallel: T (`memory_types` first, then `memory_conversions`; hooks in `types`, `prescan`, `constants_evaluator`), P (parsers against stub functions returning "not mine"; node layouts of section 6.3 are fixed), B (templates, stubs, hooks with unit tests that call the hooks from scripts; walker against hand-built trees), L (levels, keywords, then the library ports). 3. Handshake when `mt_parse` and `mv_store` work (P can then run its parser tests with typed programs) and when the walker handles the new nodes (the corpus categories of the features turn green in the order of the feature ids). 4. The first end-to-end target is the program `$fn:"main"() -> int64 { $var: Arr[uint8:4] a; a[1] <- 7; $ret a[1]; }` returning 7 and the program that indexes past the end and traps with the 29-byte message. 5. The level-0 layers, the level-1a corpus and the three generations stay green after every merge.

## 13. Additions announced during the rung, append-only

| Owner | Addition |
| :-: | :--- |
| T | `mt_size_of(kw, tw, line)`: `$sizeof` (kw `TK_KW_SIZEOF`) or `$alignof` of a type word; `sizeof.void` at the line. `mt_note_type(tw)` and `mt_size_value(kw, line)` remain for callers that cannot pass the type word. Other helpers: `mt_on()`, `mt_is_new(tw)`, `mt_reset()`, `mv_is_int(tw)`, `mv_strlit(node)`. |
| T | A string literal node of the form `c"..."` must carry 1 in `NF_C` (plain and `b"..."` carry 0): `mv_store` and `mv_binary` retype only a literal with `NF_C` 0 (rule `typ2.strlit`). |
| T | In the pre-scan a `$sizeof(S)` of a struct inside a constant is not evaluated (the field count may not be known yet): the constant, and a `$buf` size that uses it, are left to the main pass. |
| P | `xb_type_line()`, `xb_line()`: `declaration_parser` records the line of the first token of a type before `ty_parse` (in `pd_struct`, `pd_params`, the `pd_fn` result type) for the messages `array.value` and `field.type`; `xb_param_count(slots)` is the parameter count of the list just parsed (`SL_FE_LOCALS` holds slots after `xb_param_slots`, the count is kept in `SL_XB_COUNT`); `xb_buf_wanted()` selects `xb_buf` in `pd_buf` when feature `buffers` is on, else the level-1a text runs unchanged. |
| P | `xs_for`: `xq_foreach_amp()` also records the line of the loop variable's name (`SL_XQ_NAMELINE`, the line of `foreach.element`); the sixth argument of `xq_foreach` packs the by-reference flag (bits 0 to 7) and the line of the first token of the collection above bit 8 (the line of `foreach.base`). The collection loop is chosen when feature `foreach` is on and the token after the collection is `)` or the `&` form was used; every other shape keeps the level-1a message `expected '..'`, so level-1a diagnostics do not change. |
| P | `statement_extensions` `xs_var` takes `mt_slots(tw)` frame slots for the inferred declaration of an array or slice; `ND_MEM_STORE_OP` operand `c` is the binary operator token kind (`TK_OP_PLUS` for `+=`), as the walker's `te_binary_op` expects; `xe_store` and `xe_arg_check` return 0 at level 0 and call `mv_store` and `mv_param` otherwise. |
| B | `xm_store_pop(access)`: the store half of a compound assignment to memory. The new value is in `rax` and the target address waits on the stack (pushed by `xm_store_open(0)` before the old value was loaded): `pop_rcx`, then the store row of the access kind (`store_byte`, `store_half`, `store_dword` or `store_word`; no fat or array form, a compound assignment has a scalar target), and the temporaries count goes down by one. Unlike `xm_store_close` it does not use `store_prepare` (the address is already the pushed one, the value already in `rax`). Level and feature guard as every `xm_` hook: nothing is emitted at level 0 or without a memory feature. The hook script case `m_store_pop` of `tests/platform/vdk/compiler/backend/memory/cases.txt` and the listing `array_element_compound_assignment_computes_the_address_once` of `byte_templates_memory` fix the bytes. |
| B | `ND_MEMBER` base emission: `xy_member` always walks the base node first (`te_expr` of operand `a`) and only then emits the length: `xm_member_length()` for a fat base, `cg_int(N)` for an array or buffer view. For a local array the walk of the base is one `lea rax, [frame address]` that the `mov eax, N` overwrites; the semantics section 5.5 describes the length as a constant, the code keeps the base walk because the base of a `.len` may be a dereference, an element or a call whose side effects and bounds checks must run (`(*p).len`, `a[i].len`, `f(x).len`). `.ptr` of an array emits only the base walk (its value is the address in `rax`); `.ptr` of a fat value emits only the base walk too (the length in `rdx` is ignored). The listing `array_length_member_evaluates_the_base_then_loads_the_constant` of `byte_templates_memory` records the dead `lea`. |
| B | `xm_foreach_check(slot, declared)`: called by `xy_foreach` right after the first `cg_slot_new()` of a collection loop: the slot the back end handed out for the loop variable must equal the slot the front end recorded in operand `d` of the `ND_FOREACH` node (`NF_D`); the three hidden slots follow it. A difference is the internal error `internal error: loop slot differs from the front end` (tag 1, exit status 1). No-op at level 0 and without a memory feature. Hook script test `memory_foreach_slot/*` in `tests/platform/vdk/compiler/backend/memory_group.sh` (driver op `m_foreach_check slot declared`). |
| B | `tools/generate_templates.sh` checks the byte length of the memory stub rows like the level-1a stub rows: `rt_trap_bounds` must be 65 bytes and `rt_str_eq` 37 bytes, otherwise the generator exits 1 (`rt_trap_bounds is not 65 bytes`, `rt_str_eq is not 37 bytes`); tamper cases `generator_memory_tamper/short_trap_bounds`, `long_trap_bounds`, `short_string_compare`. |
| P | `xr_buffer(rec, line)` also returns the array view of a buffer when the name is the whole collection of a collection loop (`$for (x in b)`, feature `foreach` on): the helper `xr_after_in()` recognises it by the keyword `in` two tokens before the closing parenthesis; for every other use of a non-`uint8` buffer name without `[` or `.` after it the name is the pointer `&T`. |
| P | `xr_subscript(base)` treats a `:` as the separator of slice bounds only when feature `slices` is on (also for an omitted low bound). With the feature off the subscript is parsed as an index, so `a[1:3]` fails with the level-0 message `expected ']'` and `a[:3]` with `expected an expression`; before this addition slicing an array or buffer view was accepted with `slices` off. Corpus cases `feature_off_slicing_*` of the category `slices`. |
| P | Helpers behind documented hooks, listed so the amalgam symbol table can be read: `xr_subscript_check(base, isslice, bline, lo, hi)` (`index.base`/`slice.base` at the bracket, then `index.integer` at the first token of each bound, lines kept in `SL_XR_LOWLINE` and `SL_XR_HIGHLINE`), `xr_member_of(base)` (`len` and `ptr`, `member.unknown`), `xr_deref(child, line)`, `xr_address(child, line)` (`address.operand`, `address.narrow`, `type.element.struct`), `xr_size_of(kind, line)` (`$sizeof`/`$alignof`, an `ND_INT` of type `uint64`), `xr_slice_make(line)`, `xr_index_on()` and `xr_mem_on()` (feature guards: any of `arrays slices strings buffers`, respectively that or `pointers`), `xq_store_plain`, `xq_store_op`, `xq_prev_line`. |

### 13.x Added 2026-11-21 (in-place buffer shift and rotate; `docs/.vetra/platform/vdk/compiler/spec/level_one_b_semantics.md` section 17)

Constants: node kind `ND_BUF_MOVE` = 59 (memory range, `ND_MEM_END` stays 64), message `MSG_BUFFER_COUNT_NEGATIVE` = 312 (`ladder_messages_s.table`). New functions: `xq_buf_receiver(rec, line)`, `xq_buf_move(form, rec, line)` (memory_statements), `xy_buf_move(node)` (memory_walker). Hooks: `pt_ident` calls `xq_buf_move` for the forms `IDENT <-` and `IDENT assop` before `aq_assign`; `pt_expr_stmt` fails with `MSG_OPERATOR_BUFFER_OPERAND` when a buffer compound follows an expression that is no memory target; `sk_stmt` (secret_check) refuses a secret count. Rows of `ladder_templates_b.table` (4, no hole, functions `xv_buffer_shift_left`, `xv_buffer_shift_right`, `xv_buffer_rotate_left`, `xv_buffer_rotate_right`): inputs `rdi` pointer, `rsi` length, `rdx` count (unsigned), `ecx` element size (the caller emits `xv_mov_ecx_imm32` with the size patched in).
