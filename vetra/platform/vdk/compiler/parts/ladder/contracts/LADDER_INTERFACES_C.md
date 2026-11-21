# Interfaces of language level 1c: the extension points of the bootstrap compiler for aggregates

This file is the contract that four implementers use **concurrently** to add language level 1c (`../../spec/level_one_c_grammar.md`, `level_one_c_semantics.md`, `level_one_c_diagnostics.md`, `ladder_owner_decisions_c.md`) on top of levels 1a and 1b (`LADDER_INTERFACES.md` and `LADDER_INTERFACES_B.md`, which stay valid; this file never repeats them). It names the new part files, what each owns, the hook calls the existing parts make into them, the constants reserved in `constants.tbl`, and, for **every existing file, the single person who may edit it** and exactly what the edit is. Nothing outside the tables below may be edited. The older contracts are not edited by this rung; this file is append-only after it is accepted (additions only, announced here first, section 13).

## 1. Rules

The rules `lad.noop`, `lad.forward`, `lad.style`, `lad.owner`, `lad.test`, `lad.edit0` of `LADDER_INTERFACES.md` section 1 and `lad.b.guard`, `lad.b.onefile`, `lad.b.nolevel0`, `lad.b.fixed` of `LADDER_INTERFACES_B.md` section 1 apply unchanged (with "level 1c" for "level 1a" or "1b"), plus:

| Rule | Statement |
| :--- | :--- |
| `lad.c.prefix` | The prefixes of the new parts are `ag_ ac_ ae_ aq_ ad_ xa_ xc_ xz_ sd_`; none is used by an existing part (checked by `tools/amalgam.sh`). Constants of a part are `AG_`, `AC_`, `AE_`, `AQ_`, `AD_`, `XA_`, `XC_`, `XZ_`, `SD_` prefixed or shared names of section 3. |
| `lad.c.struct` | **The struct meaning is decided by one predicate**, `ag_values()`: 1 when the level is at least 1 and feature `structvalues` is on. Every hook that changes behaviour for structs tests it first and returns "not mine" when it is 0, so a program with `structvalues` off (or at level 0) walks the old record-pointer paths unchanged. No other test of the struct meaning may be written. |
| `lad.c.shape` | A struct (with `ag_values()`) is an **aggregate** exactly as an array is: `mt_is_aggregate(tw)` (new, section 6.1) is true for `TY_ARRAY` and for `TY_STRUCT` with `ag_values()`; the walker treats every aggregate with the array shape `SH_ARRAY` (value = address in `rax`, copy by `rep movsb`, `AK_NONE`). Code that tested `mt_is_array` for these decisions in level 1b is changed to `mt_is_aggregate` by the editor of that file. |
| `lad.c.pin` | Programs written for the record-pointer meaning are pinned, never rewritten, except where listed in section 9 step 8 (`OC-01`). |

## 2. Roles

| Role | Short | Owns (new parts) | Edits (existing files) |
| :--- | :-: | :--- | :--- |
| Integrator | I | none | `order.txt`, `constants.tbl` (Edit 0 only: structure and the shared values), `messages_extra.table`, `../../tools/generate_templates.sh` (third table), the pinning files of section 9 step 8, `../../../../tests/platform/vdk/compiler/ladder_levels/FORMAT.md` (append), `README.md` (one table row block, last), the docs of section 9 (last) |
| Lexer, levels, libraries | L | the library files `../../lib/fmt.vtra`, `../../lib/diag.vtra` | `levels`, `token_extensions`, `lexer_extensions`, `../../lib/mem.vtra` (migration), `../../lib/README.md` |
| Types | T | `aggregate_types`, `aggregate_conversions` | `types`, `prescan`, `constants_evaluator`, `memory_types`, `memory_conversions` |
| Parser and attribution | P | `aggregate_expressions`, `aggregate_statements`, `aggregate_declarations` | `expression_parser`, `statement_parser`, `statement_extensions`, `declaration_parser`, `memory_expressions`, `memory_statements`, `memory_declarations` |
| Back end | B | `aggregate_templates` (generated), `aggregate_codegen`, `static_data`, `aggregate_walker` | `memory_walker`, `runtime_stubs`, `tree_emitter`, `tree_extensions`, `image` |

Not edited by anybody in this rung: `state`, `strings`, `syscalls`, `hashing`, `messages` (generated), `diagnostics`, `regions`, `nodes`, `symbols`, `sized_integers`, `attribution`, `intrinsics`, `lexer`, `units_loader`, `tokens`, `token_dump`, `token_cursor`, `emitter`, `templates`, `template_extensions`, `memory_templates` (generated), `memory_codegen`, `codegen`, `codegen_extensions`, `expression_extensions`, `declaration_extensions`, `driver`, `driver_check`. In particular the node and symbol machinery, the emitter and the code generator need no change: the new fix-up kind is resolved in `image`, the new hooks live in the new parts, and `xe_store`, `xe_arg_check` and `xe_cast` already delegate to `mv_*`.

## 3. Reserved constants (all are new names except those listed; none collides with levels 1a and 1b)

Edit 0 creates five new sections of `constants.tbl` after `section memory back end`, in this order, empty: `aggregate lexer`, `aggregate types`, `aggregate front`, `aggregate back`, `aggregate static`; each owner fills only their own (L: `aggregate lexer`; T: `aggregate types`; P: `aggregate front`; B: `aggregate back` and `aggregate static`). Shared values are written by I from this table.

**Three existing constants change value** (none reachable from level 0): `LV_ALL_FEATURES` 1048574 becomes 33554430 (bits 1..24), `XK_COUNT` 17 becomes 19, `XK_TABLE_BYTES` 544 becomes 608. `STUB_COUNT` stays 4 (the static entry stub is not a chain stub). `LV_MAX` stays 1.

| Group | Names and values |
| :--- | :--- |
| Token kinds (`ladder_token_kinds`, inside 128..191 and 160..183 reserved by level 1a; numbers left unused by 1a and 1b) | `TK_KW_STATIC 142, TK_KW_ENUM 143, TK_OP_SCOPE 162` |
| Type kinds (`type_kinds`) | `TY_FNPTR 17, TY_FNARGS 18, TY_ENUM 19, TY_ARRLIT 20` |
| Node kinds (`node_kinds`, distinct; 1a uses 40..49, 1b 50..58) | `ND_SFIELD 64, ND_AGG_LIT 65, ND_AGG_ITEM 66, ND_ARRAY_LIT 67, ND_ARRAY_REPEAT 68, ND_AGG_COPY 69, ND_FNADDR 70, ND_CALL_INDIRECT 71`; `ND_AGG_FIRST 64`, `ND_AGG_END 80` |
| Symbol kinds (`symbol_kinds`) | `SK_STATIC 8, SK_ENUM 9, SK_VARIANT 10`; flag `SYF_LAID 4096` (struct layout computed) |
| Declaration kinds (`declaration_kinds`) | `DK_STATIC 5, DK_ENUM 6` (returned by `pd_next`; the walker handles `DK_STATIC`, ignores `DK_ENUM`) |
| Feature ids (bit n of `SL_LV_FEATURES`) | `FT_STRUCTVALUES 20, FT_AGGREGATES 21, FT_STATICS 22, FT_FNPTRS 23, FT_ENUMS 24` (names for `--feat`: `structvalues aggregateliterals staticdata functionpointers enumerations`, ids `F1.30` .. `F1.34`) |
| Fix-up kinds (`fixup_kinds`) | `FX_CODE 4` (imm64 of a `mov rax, imm64`: final value `ELF_ENTRY + em_label_offset(label)`; the label is in bits 8.. of the record's word as for `FX_CALL`) |
| Shapes and access kinds | none new: a struct uses `SH_ARRAY` and `AK_NONE`; a function pointer and an enum use `SH_SCALAR`, `AK_WORD` or the access kind of the underlying integer |
| Limits | `STATIC_LEAF_MAX 65536`, `STATIC_REC_BYTES 32`, `FNPTR_PARAM_MAX 255`; the limits `ARRAY_FRAME_MAX 65536` and `OBJECT_MAX 4294967295` of level 1b apply to structs |
| State slots | Lexer family: `SL_RANGE_LEXER + 224 .. 255` for L (`SL_XL_FIRST + 64 ..` unused by L's other parts). Front range (`SL_RANGE_FRONT + k`, the range ends at 1023): `+ 352 .. 383` aggregate types (`SL_AG_*`: the layout depth counter, the lenient flag, the enum being declared), `+ 384 .. 415` conversions (`SL_AC_*`), `+ 416 .. 447` expressions (`SL_AE_*`), `+ 448 .. 479` statements (`SL_AQ_*`), `+ 480 .. 511` declarations (`SL_AD_*`, among them the running enum value and the result-pointer flag of the function being parsed). Back range (`SL_RANGE_BACK + k`, the range ends at 1535): `+ 288 .. 319` aggregate code generation (`SL_XC_*`), `+ 320 .. 351` aggregate walker (`SL_XZ_*`), `+ 352 .. 383` static data (`SL_SD_*`: record count, segment end of the statics, entry stub offset). Driver range: nothing. |
| Regions | `RG_SPARE_C` ("static initializer records", `STATIC_REC_BYTES` each, capacity `STATIC_LEAF_MAX` records; owner B in `static_data`): word 0 segment offset of the leaf, word 1 width (1, 2, 4 or 8) in bits 0..7 and the value kind in bits 8..15 (`0` integer, `1` data address, `2` code address, `3` segment address), word 2 the value (integer, data pool offset, label, or segment offset), words 3 unused. `RG_SPARE_D` stays unassigned. |
| Messages | the 25 rows of `../../spec/ladder_messages_c.table` (keys `diag_*`, constants `MSG_*` by the generator, ids 160 to 184 after the rows of levels 1a and 1b and the primitive rows) |
| Template functions | one `xa_<id>` per row of `../../spec/ladder_templates_c.table` (14 rows), emitted by the generator into `aggregate_templates` |
| Symbol words | struct record: `SM_SIZE` natural size and `SM_ADDR` alignment once `SYF_LAID` is set (level 0 meaning before: 8 per field; unused); field record: `SM_ADDR` natural byte offset once the struct is laid out; enum record (`SK_ENUM`): `SM_TYPE` the enum type word, `SM_NPARAM` the variant count; variant record (`SK_VARIANT`): `SM_ADDR` the discriminant (a 64-bit pattern), `SM_TYPE` the enum type word, key = `hs_` scope mix of the enum name and the variant name; static record (`SK_STATIC`): `SM_TYPE` the declared type word, `SM_ADDR` the segment offset (assigned by `sd_layout`), `SM_SIZE` the size in bytes |
| Narrow kinds | none: `NK_NONE` for every new type kind |

## 4. New parts and `order.txt`

Final order (new parts in bold):

```text
state strings syscalls hashing messages diagnostics regions levels tokens token_extensions lexer lexer_extensions units_loader
token_dump token_cursor nodes symbols sized_integers types attribution intrinsics constants_evaluator memory_types **aggregate_types**
memory_conversions **aggregate_conversions** prescan expression_parser expression_extensions memory_expressions **aggregate_expressions**
statement_parser statement_extensions memory_statements **aggregate_statements** declaration_parser declaration_extensions
memory_declarations **aggregate_declarations** emitter templates template_extensions memory_templates **aggregate_templates** image codegen
codegen_extensions runtime_stubs memory_codegen **aggregate_codegen** **static_data** tree_emitter tree_extensions memory_walker
**aggregate_walker** driver
```

| Part | Prefix | REQUIRES | Owner | Owns |
| :--- | :--- | :--- | :-: | :--- |
| `aggregate_types` | `ag_` | `state,strings,hashing,messages,diagnostics,regions,levels,tokens,token_cursor,nodes,symbols,sized_integers,types,constants_evaluator,memory_types` | T | `ag_values`, natural layout and the layout side effects on symbol records, function pointer types and enum types in the type table, the type grammar of `$fn(...)`, enum names and `&S`, the pre-scan of enums, the field checks |
| `aggregate_conversions` | `ac_` | `state,strings,messages,diagnostics,levels,token_cursor,nodes,symbols,sized_integers,types,attribution,constants_evaluator,memory_types,aggregate_types,memory_conversions` | T | the conversion rule for aggregates, function pointers and enums, casts, operator typing, array literal conversion, the constant `Name::V` |
| `aggregate_expressions` | `ae_` | `state,strings,diagnostics,levels,token_cursor,nodes,symbols,sized_integers,types,attribution,constants_evaluator,memory_types,aggregate_types,memory_conversions,aggregate_conversions,expression_parser,expression_extensions,memory_expressions` | P | struct and array literals, field selection on struct values, `&name`, `Name::V`, calls through values, aggregate argument wrapping |
| `aggregate_statements` | `aq_` | the `aggregate_expressions` list plus `aggregate_expressions,statement_parser,statement_extensions,memory_statements` | P | stores to struct targets, struct declarations, `$ret` of aggregates, the enum `$switch` checks |
| `aggregate_declarations` | `ad_` | the `aggregate_statements` list plus `aggregate_statements,declaration_parser,declaration_extensions,memory_declarations` | P | `$enum` and `$static` declarations, the static initializer evaluation, struct field and result checks, parameter slots with the hidden result pointer |
| `aggregate_templates` | `xa_` | `state,emitter,templates` | B | one function per row of `ladder_templates_c.table` (generated, never edited) |
| `aggregate_codegen` | `xc_` | `state,diagnostics,levels,emitter,templates,template_extensions,memory_templates,aggregate_templates,codegen,codegen_extensions,runtime_stubs,memory_codegen,memory_types,aggregate_types` | B | the hooks of section 6.4 (code addresses, indirect calls, returns of aggregates, repeats) |
| `static_data` | `sd_` | `state,diagnostics,levels,emitter,templates,aggregate_templates,image,codegen,memory_types,aggregate_types` | B | placement of statics, the leaf record region, the start-up entry stub |
| `aggregate_walker` | `xz_` | `state,levels,symbols,types,nodes,memory_types,aggregate_types,codegen,codegen_extensions,memory_codegen,aggregate_codegen,static_data,tree_emitter,tree_extensions,memory_walker` | B | the walker for the new node kinds and for old nodes of aggregate types |

`runtime_stubs` does not list the new parts in its `REQUIRES` (they come later in the order). The hook rule of `lad.forward` covers the call from `rs_emit_all` to `sd_emit_entry`, which appears later in the order; `runtime_stubs` lists nothing new. The six-parameter, 120-line and symbol rules apply; the unit stays far below the ceiling (about 3,200 live symbols before this rung, estimated 4,300 after).

## 5. Level plumbing (owner L)

`levels` learns the five new features (the table that maps `--feat` names and ids to the bits 20 to 24, and the default mask, constant changed by I). `token_extensions` gets two keyword entries (`$static` guarded by `FT_STATICS`, `$enum` by `FT_ENUMS`; names `KW_STATIC`, `KW_ENUM`; the spelling for "expected X" messages) and the operator name `OP_SCOPE` for dumps. `lexer_extensions` scans `::` as `TK_OP_SCOPE` only when `FT_ENUMS` is on and `SL_XL_PATHMODE` is 0 (two adjacent colons); otherwise the two colons are two `TK_OP_COLON` as before. `xk_lookup` returns 0 for the keywords at level 0 and with the feature off. Nothing in `driver` changes.

## 6. Contracts of the new parts

### 6.1 Types (T): `aggregate_types` (`ag_`) and the hooks of `memory_types`

| Function | Notes |
| :--- | :--- |
| `ag_values()` | 1 when level >= 1 and `FT_STRUCTVALUES` is on (the predicate of `lad.c.struct`) |
| `ag_owns(tw)` | 1 for a type word whose size, alignment, slots or access kind this part decides: a `TY_STRUCT` word with `ag_values()`, `TY_FNPTR`, `TY_ENUM`; 0 otherwise (and always 0 at level 0) |
| `ag_layout(srec)` | the natural layout of struct record `srec` (semantics 2.3): computes size and alignment of every field type (recursively through nested structs, memoised by `SYF_LAID`), writes the field offsets into the field records, `SM_SIZE`/`SM_ADDR` into the struct record; strict (main pass): fatal `struct.recursive`, `struct.size`; lenient (pre-scan, second pass on): returns 0 and records the failure, never fatal; the recursion counts against the nesting limit (`nesting too deep`) |
| `ag_size(tw)`, `ag_align(tw)`, `ag_slots(tw)`, `ag_access(tw)` | the answers for the types `ag_owns` accepts (`ag_slots` is `max(1, ceil(size / 8))` for a struct, 1 for the others; `ag_access` is `AK_NONE` for a struct, the access kind of the underlying type for an enum, `AK_WORD` for a function pointer) |
| `ag_field_offset(srec, index)`, `ag_field_find(srec, name, len)` | the byte offset and the field record by name (wrappers over `sm_field_find`) |
| `ag_fnptr(result, first)`, `ag_fn_result(tw)`, `ag_fn_first(tw)`, `ag_args_type(tw)`, `ag_args_next(tw)`, `ag_fn_count(tw)` | construction and inspection of function pointer types as the chain of `typ3.fnptr` (records in `RG_TYPE` through `mt_intern`) |
| `ag_enum_new(srec, under)`, `ag_enum_under(tw)`, `ag_enum_symbol(tw)` | enum type words |
| `ag_parse()` | at the cursor: `$fn (` types (parameters through `ty_parse`, result after `->`), an identifier that names an enum, and `&S`/`&[S]`/`Arr[S:N]`/`$buf[S:N]` element checks are done by `mt_elem_check` (below); returns the type word with the tokens consumed, 0 and nothing consumed when it is not mine (level 0, feature off); fatal: `void is not a valid parameter type`, `params.many` |
| `ag_lenient()` | as `ag_parse` for the pre-scan: never fatal, 0 when unreadable |
| `ag_prescan(pass)` | called by `ps_scan` at a `TK_KW_ENUM` or `TK_KW_STATIC` token: pass 1 registers enum names, variants and discriminants (leniently: unreadable declarations are skipped), pass 2 registers statics (`sd_ps_static`); consumes the declaration and returns 1, 0 when not mine |
| `ag_enum_value(rec)` | the discriminant of a variant record |
| `ag_check_fields(srec)` | after the struct declaration was parsed by the main pass: `ag_layout` strict (recursion, size); `struct.empty` is raised by the declaration parser (`ad_struct_open`) |
| `mt_is_aggregate(tw)` (added to `memory_types`) | 1 for `TY_ARRAY` and for `TY_STRUCT` with `ag_values()` |

Hooks in `memory_types` (editor T; each one line at the top of the function): `mt_size`, `mt_align`, `mt_slots`, `mt_access`, `mt_is_scalar` (false for a struct value) return `ag_size/ag_align/ag_slots/ag_access` when `ag_owns(tw)` is 1; `mt_elem_check(elem, line)` accepts a struct element when `ag_values()` (lifting `type.element.struct`); `mt_field_check(tw, line)` accepts every non-void type when `ag_values()` (lifting `field.type`); the array-by-value check `xb_param_check` is lifted in `memory_declarations` (section 7).

### 6.2 Types (T): `aggregate_conversions` (`ac_`)

| Function | Notes |
| :--- | :--- |
| `ac_store(dst, node, line)` | the rules `typ3.convert` 1 to 6; returns 1 when it handled the pair (including the conversion of an array literal node element by element and the retyping in place), 0 when no aggregate, function pointer, enum or `TY_ARRLIT` is involved; fatal `type.mismatch`, `literal.array.length`, `literal.array.context` |
| `ac_param(callee, index, node, line)` | the same for argument `index` |
| `ac_cast_ok(dst, src)` | `typ3.cast`: 1, 0 (`invalid cast`), or -1 when not mine |
| `ac_binary(op, left, right, line)` | result type word or -1 when not mine; fatal `struct.operand`, `enum.operator`, `arith.pointer` for function pointers |
| `ac_unary(op, child, line)` | likewise |
| `ac_pending(node)` | 1 when the node has the type `TY_ARRLIT`; used by the operator and inference sites to raise `literal.array.context` |
| `ac_const_wanted()`, `ac_const_primary()` | the constant evaluator's hook for `Name::V` (`SL_CE_TYPE` set to the enum type word) |
| `ac_const_type_ok(tw)` | the declared type of a `$const` may be an enum type (`OC-29`) |

Hooks in `memory_conversions` (editor T, first statement of each): `mv_store` → `$var: int64 ac <- ac_store(dst, node, line); $if (ac != 0) { $ret 0; }`; `mv_param`, `mv_cast_ok` (`ac_cast_ok` result 0 or 1 returned when not -1), `mv_binary` (`ac_binary` unless -1), `mv_unary` (`ac_unary` unless -1).

### 6.3 Parser and attribution (P)

`aggregate_expressions` (`ae_`):

| Function | Notes |
| :--- | :--- |
| `ae_primary(kind, hash, name, len, line)` | called from `pe_variable` (expression parser) for an identifier before the variable lookup when feature on: a struct name followed by `{` (struct literal), an enum name followed by `::` (variant, `enum.variant.unknown`; a bare enum name is `enum.name.value`), a variable of function pointer type followed by `(` (indirect call node); returns the node, 0 when not mine |
| `ae_array_literal(line)` | called by `xr_primary`'s level-1c line when the token is `[`: parses `[a, b]` and `[v; N]` into `ND_ARRAY_LIT` / `ND_ARRAY_REPEAT` of type `TY_ARRLIT` (`literal.repeat.element` and `literal.repeat.count` are checked when the node is converted, because the element type is known only then; `ac_store` calls `ae_literal_finish(node, tw)` which allocates the temporary and checks them) |
| `ae_selector(base)` | called by `xr_postfix` for `. IDENT` when the base type is a struct value or `&S` (with `ag_values()`): builds `ND_SFIELD` (inserting the implicit `ND_DEREF` for `&S`); `len` and `ptr` of slices and arrays stay with `xr_member_of` |
| `ae_call_postfix(base, line)` | `xr_postfix` for `(` after a value of function pointer type: parses the arguments, checks count and types, builds `ND_CALL_INDIRECT`; `call.value` for any other value |
| `ae_wrap_args(first, callee, line)` | after a call's arguments are parsed (direct and indirect): wraps each lvalue aggregate argument in `ND_AGG_COPY` and allocates the temporaries (slots from `SL_FE_LOCALS`), allocates the result temporary of an aggregate result and records it in operand `d` of the call node |
| `ae_address(child, line)` | the aggregate cases of `xr_address`: `&s`, `&s.f` (any field type, `typ3.ref.struct`), `&name` of a function giving `ND_FNADDR` |
| `ae_member_variable(rec)` | hook of `xr_member`: a variable of struct or `&S` type followed by `.` returns the variable's value node (`ND_LOCAL`/`ND_PARAM`) so that `xr_postfix` can apply the selector; 0 for everything else |

`aggregate_statements` (`aq_`):

| Function | Notes |
| :--- | :--- |
| `aq_store(expr, line)` | extends `xq_store`: the target kinds `ND_SFIELD` and aggregate-typed `ND_LOCAL`/`ND_PARAM`/`ND_INDEX`/`ND_DEREF` build `ND_MEM_STORE` or `ND_ASSIGN` with the converted value; `ND_MEM_STORE_OP` for scalar fields |
| `aq_field_assign(rec, line)` | `pt_field_assign`'s first statement: with `ag_values()` and a struct or `&S` variable, parses the whole target chain and the value and returns the store node (so `pt_field_assign` returns it); 0 otherwise |
| `aq_var_init(tw)` | extends `xq_var_init`: a bare struct declaration (zero fill), the initializer conversion and the `struct.frame` check; `ND_VAR` of an aggregate keeps `NF_B` = initializer or 0 |
| `aq_return(tw, node)` | `$ret e;` with an aggregate result: converts `e`, builds the `ND_RET` as before (the walker does the copy) |
| `aq_switch_enum(sw, kind)` | called by `xs_switch`: with an enum scrutinee labels are checked (`switch.enum.label`) and, after the last arm, coverage (`switch.enum.missing`); returns 1 when it was an enum switch (the integer lowering is unchanged) |
| `aq_operand_check(node, line)` | the condition and unchecked-position rule: an enum or struct value in a condition is `enum.operator` / `struct.operand` |

`aggregate_declarations` (`ad_`):

| Function | Notes |
| :--- | :--- |
| `ad_declaration()` | called by `pd_next` at `TK_KW_STATIC` and `TK_KW_ENUM`: the main pass of those declarations (returns `DK_STATIC` or `DK_ENUM`; 0 when not mine); the static's initializer is parsed against its declared type into leaf records (`sd_leaf(offset, width, kind, value)`), never into nodes |
| `ad_enum_body(srec)` | variants, values (`ce_expr`), the underlying type rule `OC-17`, the diagnostics of the enum rows; registers variant records |
| `ad_static_init(tw, base)` | the constant initializer grammar of `static.init`, recursive over aggregates; fatal `static.initializer`, `static.initializer.size`; a non-constant function result, a variable read or a non-constant index is `static.initializer` |
| `ad_struct_open(rec, line)` | called by `pd_struct` after the closing brace: `struct.empty`, then `ag_check_fields(rec)` |
| `ad_field_prefix()` | `pd_struct` field loop: skips an optional `$var:` before the field type |
| `ad_result_flag(rtype)` | `pd_fn`: records in `SL_AD_RESULT` whether the result is an aggregate (needs the hidden pointer) and raises `main.result` for `main` |
| `ad_param_slot(count, tw)` / `ad_param_slots(count)` | the running frame slot of a parameter: `xb_param_slot` calls it first; it adds one hidden slot when `SL_AD_RESULT` is 1 and counts an aggregate parameter as one slot |

Hooks in the existing parser parts (editor P): section 7 rows `expression_parser`, `statement_parser`, `statement_extensions`, `declaration_parser`, `memory_expressions`, `memory_statements`, `memory_declarations`.

Node operand layouts (the tables of `LADDER_INTERFACES_B.md` section 6.3 continue; `type` = `NF_TYPE`; "node" means the address of a node):

| Kind | type | a | b | c | d |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ND_SFIELD` | field type | base node (a struct value or a `ND_DEREF` of `&S`) | byte offset of the field | field index | |
| `ND_AGG_LIT` | the struct type | first `ND_AGG_ITEM` (chain by `NF_NEXT`, in source order) | item count | | first frame slot `k` of the temporary |
| `ND_AGG_ITEM` | field or element type | value node | byte offset | | |
| `ND_ARRAY_LIT` | the array type after conversion (`TY_ARRLIT` before) | first `ND_AGG_ITEM` | item count | | first frame slot `k` of the temporary |
| `ND_ARRAY_REPEAT` | the array type | value node | element count `N` | element size in bytes | first frame slot `k` |
| `ND_AGG_COPY` | the aggregate type | source node (an lvalue) | | | first frame slot `k` of the private copy |
| `ND_FNADDR` | the function pointer type | function symbol record | | | |
| `ND_CALL_INDIRECT` | result type | callee node (a value of function pointer type) | first argument | argument count (declared) | first frame slot `k` of the result temporary plus 1 (0 = no temporary) |
| `ND_CALL` (extended) | return type | callee record | first argument | argument count | first frame slot `k` of the result temporary plus 1 (0 = none) |
| `ND_PARAM` (extended) | declared type | argument slot (shifted by the hidden slot when the function returns an aggregate; for an aggregate parameter the slot holds the address of the copy) | | | |
| `ND_FUNCTION` (extended) | return type | function record | first `ND_PARAM` | first statement | slots; operand `c` of the root records the result-pointer slot as 1 when the function returns an aggregate (the slot is 0) |
| `ND_RET` (extended) | the function's return type | value node or 0 | | | |
| `ND_VAR`, `ND_ASSIGN`, `ND_LOCAL` (struct) | the struct type | first slot of the block | initializer node or 0 | | |
| `ND_MEM_STORE` (extended) | type of the target | target node (`ND_SFIELD`, `ND_INDEX`, `ND_DEREF`) | value node | | |

### 6.4 Back end (B): `aggregate_templates`, `aggregate_codegen` (`xc_`), `static_data` (`sd_`), `aggregate_walker` (`xz_`), `image`, `runtime_stubs`

Hooks (all return 0 unless stated; `SL_CG_DEPTH` is adjusted by the hook that pushes or pops). Byte sequences are the rows named (`xa_<row>`); rows of the lower levels keep their `xt_`/`xv_` functions.

| Hook | When | Effect |
| :--- | :--- | :--- |
| `xc_code_address(label)` | `&name` | `xa_address_imm64` with the immediate 0 and `em_fix_add(site, FX_CODE, label)` |
| `xc_call_open(slots)`, `xc_call_pointer(slots)` | indirect call: the callee value is in `rax` after the last argument | `xc_call_open` is `xg_call_open(slots)` (the area for more than six slots); `xc_call_pointer`: `xa_indirect_target` (`mov r11, rax`), `cg_pop_args(min(slots, 6))`, the pad `(SL_CG_DEPTH & 1)` with `tp_pad_sub`/`tp_pad_add`, `xa_call_r11`, then for more than six slots the close of `xg_call` (area freed, depth restored) |
| `xc_return_copy(sretslot, size)` | an aggregate in `rax` is to be returned | `xa_mov_rsi_rax`, `xa_load_rdi_slot_d8/d32` of the result-pointer slot, `xm`'s `mov_ecx_imm32` with `size`, `rep_movsb`, then `cg_local_load(sretslot)` |
| `xc_repeat(slot, m, count, size)` | `[v; N]`: the value (narrowed) is in `rax` | `zero_fill_lea_d8/d32` of slot `slot + m - 1` (the address), `mov_ecx_imm32` with `count`, then `rep_stosb`/`rep_stosw`/`rep_stosd`/`rep_stosq` by `size` 1, 2, 4, 8 |
| `xc_field_address(offset)` | a struct address in `rax` | nothing at offset 0, else `xm_field_address(offset)` |
| `xc_param_aggregate(slot)` | prologue of an aggregate parameter | nothing (the slot holds the pointer; the spill is the scalar spill) |
| `sd_layout()` | called by `ps_run` after the second pre-scan pass | places every `SK_STATIC` record after the end of the buffers (`SL_FE_BSS`), 16-byte aligned, declaration order; sets `SL_SD_END`; no-op without statics |
| `sd_ps_static(pass)` | pre-scan, pass 2 | registers the static record (name, type, size) leniently |
| `sd_leaf(offset, width, kind, value)` | the main pass (called from `ad_static_init`) | appends a leaf record to `RG_SPARE_C` unless the value is a zero integer; fatal `static.initializer.size` past `STATIC_LEAF_MAX` |
| `sd_emit_entry()` | at the end of `rs_emit_all` | with at least one leaf: emits the stub of semantics 9 (`static.hook`) at the current code offset, patches the prelude's `rel32` at code offset 10 to `stub offset - 14` with `em_put`, ends with `static_enter_main` threaded to main's code offset; raises the segment size (`SL_IM_BSS_END` becomes the maximum of itself and `SL_SD_END`) whether or not there are leaves, before `im_layout` |
| `sd_ref(rec)` | the address of a static in code | `cg_buf_ref(SM_ADDR)` (the existing `FX_BSS` path: a static is read and written through its address like a buffer) |

`image.im_resolve` (editor B): one more branch `kind == FX_CODE`: the record's label must be defined (`em_label_defined`), else `dg_fail_undefined(name, SL_CUR_LINE)` as for `FX_CALL`; the immediate becomes `ELF_ENTRY + em_label_offset(label)`; the site range check counts 8 bytes as for the other `imm64` kinds.

Walker (`xz_`): `xz_expr(node)` is called first in `te_expr` (and through `xw_expr`/`xy_expr`) and returns 1 when it emitted one of the node kinds `ND_AGG_FIRST .. ND_AGG_END - 1`, an `ND_LOCAL` or `ND_PARAM` of struct type, or an `ND_CALL` with an aggregate argument or result (an enum constant is an ordinary `ND_INT` and needs no hook); `xz_stmt(node)` handles `ND_VAR`/`ND_ASSIGN` of struct type (through `xy_var`, whose type test uses `mt_is_aggregate`), `ND_RET` of an aggregate and `ND_MEM_STORE` with an `ND_SFIELD` target; `xz_param(par)` is not needed (aggregate parameters are scalar slots); `xz_function(fn)` called by `te_function` before the parameter loop: when the function returns an aggregate, the hidden pointer is spilled first as parameter 0 (`cg_fn_param(0, NK_NONE)`) and the declared parameters follow with their shifted indexes; `xz_call(node)` takes over every direct or indirect call with an aggregate argument or result (the slot arithmetic of `call.args`, `xg_call_open`, `xg_call_stack_arg`, `xm_call_arg_fat` for fat arguments, `cg_call`/`xg_call`/`xc_call_pointer`); `xz_finish()` is not needed (the entry stub is emitted by `sd_emit_entry`). The cases below `ND_AGG_FIRST` that `xz_` does not own fall through to the old code.

Constraints for B: a program that uses no construct of this rung must not reach any `xc_`, `xz_` or `sd_` function except the guards of `xz_expr`, `xz_stmt`, `xz_function`, `xz_call`, `sd_layout` and `sd_emit_entry`; every row of `ladder_templates_c.table` is checked against the table with `as` in the back end tests; `static_entry` clobbers only `rax` and `rcx` and uses no stack.

## 7. Hook table: calls from existing parts into new parts

| File | Place | Hook line (summary) | Guard |
| :--- | :--- | :--- | :--- |
| `types` | after the `mt_parse` hook in `ty_parse`; the same in `ty_lenient` | `$var: int64 ag <- ag_parse(); $if (ag != 0) { $ret ag; }`; `ag_lenient()` | 0 at level 0 and with the features off |
| `prescan` | `ps_scan`, at the token dispatch | `$if (ag_prescan(pass) != 0) { <continue the scan loop> }` for `TK_KW_ENUM` and `TK_KW_STATIC` | |
| `prescan` | last statement of `ps_run` | `sd_layout();` | |
| `constants_evaluator` | first statement of `ce_primary`, after the level-1b hook | `$if (ac_const_wanted() != 0) { $ret ac_const_primary(); }`; the check of the declared type of a `$const` calls `ac_const_type_ok(tw)` | |
| `memory_types` | first statement of `mt_size`, `mt_align`, `mt_slots`, `mt_access`, `mt_is_scalar`; `mt_elem_check`, `mt_field_check` | as section 6.1; new function `mt_is_aggregate` | `ag_owns` is 0 when the feature is off |
| `memory_conversions` | first statement of `mv_store`, `mv_param`, `mv_cast_ok`, `mv_binary`, `mv_unary` | as section 6.2 | |
| `expression_parser` | `pe_variable`, before the variable lookup | `$var: int64 ag <- ae_primary(kind, hash, name, len, line); $if (ag != 0) { $ret ag; }` | |
| `expression_parser` | `pe_call` (after the arguments of a direct call are parsed) | `ae_wrap_args(first, callee, line);` | |
| `memory_expressions` | first statement of `xr_postfix`'s loop body for `.` and `(`; first statement of `xr_member`; `xr_address`; `xr_primary` for `[` | `ae_selector(node)`; `ae_call_postfix(node, line)`; `ae_member_variable(rec)`; `ae_address(child, line)`; `ae_array_literal(line)` | |
| `statement_parser` | first statement of `pt_field_assign`; `pt_var` initializer; `pt_ret` conversion | `aq_field_assign(rec, line)` (returns its node when not 0); `aq_var_init(tw)` (before `xq_var_init`); `aq_return(tw, node)` | |
| `statement_extensions` | `xs_switch`, after the scrutinee type is known and after the last arm | `aq_switch_enum(sw, kind)` | |
| `memory_statements` | `xq_store` for the new target kinds; `xq_foreach` element check | `aq_store(expr, line)`; the `foreach.element` test keeps rejecting aggregate elements | |
| `declaration_parser` | `pd_next` dispatch | `$var: int64 ad <- ad_declaration(); $if (ad != 0) { $ret ad; }` | |
| `declaration_parser` | `pd_struct` after the closing brace; the field loop | `ad_struct_open(rec, line);` `ad_field_prefix();` | |
| `declaration_parser` | `pd_fn` result type | `ad_result_flag(rtype);` | |
| `memory_declarations` | `xb_param_slot` first statement; `xb_param_slots`; `xb_param_check`; `xb_return_check` | `ad_param_slot(count, tw)` / `ad_param_slots(count)`; with `ag_values()` the array-by-value rejection is skipped | |
| `runtime_stubs` | last statement of `rs_emit_all` | `sd_emit_entry();` | |
| `image` | `im_resolve` | the `FX_CODE` branch (section 6.4) | |
| `tree_emitter` | first statement of `te_expr` and `te_stmt` after the level-1b hooks; `te_function` before the parameter loop; `te_return` for an aggregate | `$if (xz_expr(node) != 0) { $ret 0; }`; `$if (xz_stmt(node) != 0) { $ret 0; }`; `xz_function(fn);`; the return of an aggregate calls `xc_return_copy` through `xz_stmt` | |
| `tree_extensions` | `xw_expr`, `xw_stmt`, `xw_call` | dispatch of the kinds `ND_AGG_FIRST .. ND_AGG_END - 1` to `xz_expr`/`xz_stmt`; `xw_call` defers a call with aggregate arguments or result to `xz_call` | |
| `memory_walker` | `xy_shape`, `xy_base_kind`, `xy_var`, `xy_stmt`, `xy_address`, `xy_call` | `TY_STRUCT` with `ag_values()` gets `SH_ARRAY`; the tests of `TY_ARRAY` become `mt_is_aggregate`; `xy_address` learns `ND_SFIELD`; `xy_call` returns 0 for a call that has an aggregate argument or result (`xz_call` runs first) | |
| `levels`, `token_extensions`, `lexer_extensions` | | section 5 | |

## 8. Ownership of existing files: exact edit lists

| File | Editor | Edit (and nothing else) |
| :--- | :-: | :--- |
| `levels.vtra` | L | the feature name and id table (five entries) |
| `token_extensions.vtra` | L | two keyword entries and the operator name `OP_SCOPE` |
| `lexer_extensions.vtra` | L | the `::` scan |
| `../../lib/mem.vtra`, `../../lib/README.md` | L | the migration to `&Arena` (all functions) and one row per new library (`fmt`, `diag`) |
| `types.vtra` | T | the two hook lines of section 7 |
| `prescan.vtra` | T | the two hook lines |
| `constants_evaluator.vtra` | T | the hook line and the declared-type check |
| `memory_types.vtra` | T | the hook lines and `mt_is_aggregate` |
| `memory_conversions.vtra` | T | five hook lines |
| `expression_parser.vtra` | P | two hook lines |
| `memory_expressions.vtra` | P | the hook lines of section 7 |
| `statement_parser.vtra` | P | three hook lines |
| `statement_extensions.vtra` | P | `xs_switch` |
| `memory_statements.vtra` | P | `xq_store` |
| `declaration_parser.vtra` | P | `pd_next`, `pd_struct`, `pd_fn` |
| `memory_declarations.vtra` | P | the four functions of section 7 |
| `memory_walker.vtra` | B | the six functions of section 7 |
| `runtime_stubs.vtra` | B | one line in `rs_emit_all` |
| `image.vtra` | B | the `FX_CODE` branch |
| `tree_emitter.vtra` | B | the hooks of section 7 |
| `tree_extensions.vtra` | B | the dispatch and `xw_call` |
| `order.txt`, `messages_extra.table`, `constants.tbl` (structure and shared values), `../../tools/generate_templates.sh` | I | Edit 0 (section 9) |
| the `.flags` files of section 9 step 8 and `FORMAT.md` of the corpus | I | Edit 0 |
| `README.md` (this folder) | I | one row block for the nine new parts, last |
| every other existing file | nobody | not edited |

Cross-role requests: a missing function or constant is asked of its owner by editing section 6 first (append-only). Conflicts between hunks are impossible by construction: each existing file has one editor; each new part has one owner.

## 9. Edit 0 (integrator, first)

1. `order.txt`: the order of section 4.
2. The nine new part files, empty (header only, `# LEVEL L0`, correct `REQUIRES` and `PROVIDES`); `aggregate_templates` is created by the generator (step 5); `sh tools/amalgam.sh --check` (after regenerating) must pass with the stubs.
3. `constants.tbl`: the five new sections and the shared values of section 3 (including the changed values); the unit and every level-0, level-1a and level-1b test must still pass.
4. `messages_extra.table`: append the rows of `../../spec/ladder_messages_c.table` after those of level 1b; run `sh tools/gen_messages.sh`.
5. `tools/generate_templates.sh`: a third ladder table: options `--aggregate-table FILE` (default `spec/ladder_templates_c.table`), `--aggregate-out FILE`, `--aggregate-stdout`, output `compiler/parts/features/aggregates/aggregate_templates.vtra` with functions `xa_<id>` (same row format and checks); `--check` verifies it too. Run it.
6. `tests/platform/vdk/compiler/ladder_levels/FORMAT.md` (append-only): the categories of section 10; the directories with their `CATEGORY` files already exist.
7. Run the full suite: the unit is unchanged in behaviour (the new hooks are guards).
8. **Pinning of the record-pointer programs (`OC-01`).** After the compiler learns the feature mask but before `structvalues` is implemented, the integrator writes, for every corpus case that declares a `$struct` and does not import a library, `<name>.flags` (or appends to an existing one) the option `--feat F1.01,F1.02,F1.03,F1.04,F1.05,F1.06,F1.07,F1.08,F1.09,F1.10,F1.11,F1.12,F1.20,F1.21,F1.22,F1.23,F1.24,F1.25,F1.26` (every id of levels 1a and 1b); the list of cases is the output of `grep -l '\$struct' -r cases` minus the cases that import `$bt::`. The cases that import `$bt::mem` (library_memory and the others that build an `Arena`) are not pinned: their owner rewrites them once, mechanically, to the value form (`$var: Arena a;` and `&a` at the calls) when L has migrated the library; the rewrite keeps every expected output byte. The category `level_zero_twins` is pinned the same way for its struct programs. The first pinned run must be green before any implementer starts on `structvalues`.

At the end (after B's last merge): the integrator updates `../../spec/language_ladder.md` (level table row 1c: state; `lev.feat` ids; `chg.structvalue` in section 5; the pinned spelling pointers), `../../spec/README.md`, `README.md` of this folder and `../../README.md`.

## 10. Test and corpus ownership

`tests/platform/vdk/compiler/ladder_levels/` (harness and self-test exist; the new category directories with their `CATEGORY` files are delivered with this contract). The case author of a category is never its implementer; the rotation is L to T to P to B to L. Categories (directory names under `cases/`), implementer (`owner=` in `CATEGORY`) and author:

| Category | Features | Implementer | Author | Minimum hand cases | Oracle |
| :--- | :--- | :-: | :-: | :-: | :--- |
| `struct_values` | F1.30 | P | T | 110 | hand values; level-0 twins that desugar a value struct into a buffer with `load_i64`/`store_i64` per field |
| `struct_layout` | F1.30 | T | B | 40 | `$sizeof`/`$alignof` against hand-computed tables and against offsets read through `&uint8` arithmetic and `&T` field addresses |
| `struct_calls` | F1.30 | B | P | 50 | by-value arguments, results, private copies, 7 and 255 parameters with aggregates, the hidden result pointer, recursion; level-0 twins with explicit buffers and pointers; distinct power-of-two weights per field |
| `aggregate_literals` | F1.31 | P | L | 40 + about 200 generated | hand values; the generator `gen/aggregate_literals.sh` writes literal grids (field orders, nesting, repeats up to 1000) with awk-computed expected output |
| `static_data` | F1.32 | B | T | 36 | hand values; initial contents read back and compared with awk-computed tables; entry stub bytes against `as`/`objdump`; startup order (a program that reads statics before anything else) |
| `function_pointers` | F1.33 | B | P | 40 + a generated table of 200 handlers | level-0 twins with explicit `$if` chains; a generated dispatch table, recursion through pointers, pointers in structs and arrays, aggregate arguments through pointers |
| `enumerations` | F1.34 | T | B | 60 | hand values; `$switch` exhaustiveness rejects with exact tag, file, line; generated width and range grid (underlying type, boundary values) computed by awk |
| `library_format` | ports | L | B | 40 | `printf` and awk conversions |
| `library_diagnostics` | ports | L | T | 24 | exact bytes of the report line computed by `printf` |
| `byte_templates_aggregates` | all | B | L | 40 | `as` and `objdump` over the text column of `ladder_templates_c.table` and the worked sequences C1 to C9 |
| `pointer_record_semantics` | structvalues off | I | I | 30 | the pinned programs: the same sources as the `struct_values` twins of level 1b (record pointer meaning) compiled with `--feat` without F1.30: bytes and output equal to the level-1b results |
| `level_one_b_unchanged` | all | I | I | 60 | the level-1b corpus programs compiled with the default mask of level 1c with `structvalues` pinned off and with only the level-1b features: identical bytes |
| `aggregate_interactions` | all | I | I | 30 | interaction cases across features (a struct with an enum and a function pointer field in a `$static` table, `Arr[S:N]` slices, `$sizeof` in constants and array lengths, loops with `$break` inside aggregate code, `$switch` in a function returning a struct) |

Per feature at least: one positive case per documented behaviour, one rejected case per diagnostic of `level_one_c_diagnostics.md` that the feature can raise (exact tag, file, line, text), one boundary case (a 65536-byte struct local, 255 parameters with structs, an enum at the type's maximum, 65536 static leaves, a literal with 1000 elements), one interaction case with each neighbouring feature, one hostile case (very deep struct nesting, 200 handlers, long literal chains), and one feature-off case (`--feat` without the feature expecting the lower level's message of section 15 of the semantics). A deliberately wrong expectation must fail the harness (`selftest.sh`).

## 11. Library ports (owner L)

`../../lib/fmt.vtra`, `diag.vtra` with the surfaces of semantics section 13, and the migration of `mem.vtra`; imported by the corpus as `$import: $bt::fmt;` with `.flags` entries `--root bt=<relative path to platform/vdk/lib>`. They carry `$lang: 1;`, are compiled by the bootstrap compiler (never by the primitive compiler), use by-value structs and `&S`, follow the naming rules of the repository and pass `tools/lint_names.sh`. The author of the library categories is not L. L may begin against the spec before the compiler is complete and finishes against the corpus. The migrated `mem` is compiled with `structvalues` on; the other libraries use no struct.

## 12. Order of work and handshakes

1. Edit 0 (I) including the pinning of step 8. 2. In parallel: T (`aggregate_types` and the hooks of `memory_types` first, then `aggregate_conversions`; hooks in `types`, `prescan`, `constants_evaluator`), P (parsers against stub functions returning "not mine"; the node layouts of section 6.3 are fixed), B (templates, `static_data`, `FX_CODE`, hooks with unit tests that call the hooks from scripts; walker against hand-built trees), L (levels, keywords, `::`, then the library ports and the `mem` migration). 3. Handshakes: when `ag_layout` and `ac_store` work, P can run its parser tests on typed programs; when the walker handles `ND_SFIELD` and aggregate calls, the corpus categories turn green in the order of the feature ids; the static entry stub and `FX_CODE` come with F1.32 and F1.33. 4. First end-to-end targets: `$struct:P { int32 x; int64 y; } $fn:"main"() -> int64 { $var: P p <- P { x: 3, y: 9 }; $ret p.x + p.y; }` returning 12; a struct passed and returned by value; `$static: int64 x <- 7;` read by `main` returning 7; `&f` called through a local; `$enum: E { A, B }` with `$switch`. 5. The level-0 layers, the corpus of levels 1a and 1b (pinned) and the three generations stay green after every merge.

## 13. Additions announced during the rung, append-only

| Owner | Addition |
| :--- | :--- |
| B | `sd_ps_static(pass)`: the pre-scan stands on the `$static` token at entry; the function consumes the whole declaration including its semicolon (brackets are matched, so `[v; N]` is safe) and returns 0; pass 0 only skips, pass 1 registers the `SK_STATIC` record. `sd_ps_skip()` does the skipping and is free for other parts. The caller must not consume anything after it. |
| B | `xc_on()` is the guard of every `xc_` hook (level at least 1 and one of the feature bits 20 to 24, mask `XC_FEATURE_MASK`). `xz_agg(tw)` is `ag_values()` and `mt_is_aggregate(tw)`. Temporaries and aggregate locals are claimed by the slot number the front end recorded (operand `d`, `NF_A` of `ND_VAR`): the walker raises `SL_CG_SLOTS` to cover the block and never calls `cg_slot_new` for them, so the order in which the front end hands blocks out cannot matter. |
| B | A reference to an aggregate parameter must be an `ND_PARAM` node (slot in `NF_A`); a reference to an aggregate local is `ND_LOCAL`. `ND_ARRAY_REPEAT` narrows only a `bool` value (worked sequence C9 has no narrowing for `int32`). Static reads and writes go through an `ND_BUF` style node on the static record (`sd_ref`). |
| T | `aggregate_types` additions (all in `aggregate_types`, called by the parser and declaration owners where listed): `ag_any()`, `ag_lenient_now()`, `ag_fail(id, line)`, `ag_ready(tw)` (the size of the type is final), `ag_base(tw)`, `ag_round(value, align)`, `ag_skip_var()`; `ag_prescan_begin()` and `ag_prescan_end()` (two lines in `ps_run`, around the two scans: a layout failure inside the pre-scan is recorded, never fatal); `ag_struct_note(hash, name, len, line)` (the line of a struct's name, from `ps_struct`) and `ag_struct_done(srec)` (the closing brace was read, from `ps_fields`); `ag_field_note(srec, fld, line)` (chains a field record after its predecessors, remembers its index and the line of its type token; called by `ps_fields` and, **from `pd_struct` (owner P) right after `sm_set(fld, SM_TYPE, tw)`**, with the line of the field's type token, so that a struct the pre-scan could not read still gets a layout); `ag_field_line(fld)`, `ag_field_index(fld)`. Layout words (a refinement of the section 3 row, nothing there changes): struct record `SM_TYPE` is the first field record (the fields are chained through the `SM_SIZE` word of the field records, in declaration order, so `ag_field_offset` and the writers of `ND_SFIELD` can walk them), `SM_SIZE` and `SM_ADDR` are the size and alignment once `SYF_LAID` is set; field record `SM_ADDR` is the natural offset once laid out. New flags `SYF_FIELDSDONE`, `SYF_LAYING` (constants.tbl, aggregate types). **Request to P (`pd_struct`)**: the test `sm_get(fld, SM_ADDR) != index * 8` that detects a repeated field name is wrong for natural offsets (the pre-scan may already have laid the struct out); with `ag_values()` use `ag_field_index(fld) != index` instead (the field is chained by `ag_field_note`, which the pre-scan did when it could read the struct). |
| T | `aggregate_types`, enums (for `ad_enum_body` and the pre-scan of enums, both written against this one set): `ag_enum_find(hash, name, len)` (the `SK_ENUM` record), `ag_variant_find(erec, hash, name, len)`, `ag_variant_first(erec)`/`ag_variant_next(vrec)` (declaration order), `ag_enum_count(erec)`, `ag_enum_value(vrec)`, `ag_enum_underlying(min, max, explicit)` (the rule of `OC-17`; `explicit` is 0 when the `: T` suffix is missing), `ag_enum_finish(erec, under)` (interns the enum type word, stores it in the enum record and every variant record, returns it), `ag_variant_declare(erec, hash, name, len, value, line)` (the main pass declares one variant: a variant the pre-scan registered is confirmed, a new one is added, a second declaration of one name is `enum.variant.duplicate` at `line`; the variant record is then flagged `SYF_DEFINED`). The pre-scan registers an enum (`ag_prescan` at `TK_KW_ENUM`, first pass) only when it is valid and readable (name free, every variant name once, values constant and distinct, explicit type an integer type that holds them); then `ad_enum_body` finds the record by `ag_enum_find` (`SM_TYPE` set), confirms each variant with `ag_variant_declare` and raises the enum diagnostics itself for a declaration the pre-scan left alone (no record: it creates it with `sm_insert(SK_ENUM, ...)`, sets `SL_AG_ENUM`, declares the variants and calls `ag_enum_finish`). Only the spelling `<-` of a variant value is read by the pre-scan: a lone `=` is a lexical error of level 0 until the lexer owner scans it. Statics: `ag_prescan` returns 0 for `TK_KW_STATIC` until `sd_ps_static` exists in `static_data`. |
| T | `constants_evaluator` (owner T) gets four more guard lines beyond the one hook of section 7, all calls into `aggregate_conversions` that return at once when no enum is involved: `ac_const_binary(op, lt, rt, line)` in `ce_apply`, `ac_const_unary(kind, ct, line)` in `ce_unary`, `ac_cast_ok` in `ce_cast` before `sz_cast_ok` (an enum converts to an integer type by `as`), `ac_const_check(declared, got, line)` in `ce_eval_record` (an enum constant converts only to its own enum); `ce_register` and `ce_check_type` also accept the enum type through `ac_const_type_ok`. `memory_types` further changes: `mt_on` includes `ag_any()`, `mt_buf_head` and the lenient `mt_const_primary` fail for a struct whose layout is not final (`ag_ready`), `mt_size` of an array of structs is computed from the element (`ag_owns` accepts an array whose innermost element is a struct value, so an `Arr[S:N]` made before `S` is laid out is still right). The sd_layout call in `ps_run` is the last statement as the hook table says; test subsets that contain `prescan` but not `static_data` link a stub of `sd_layout` (`tests/platform/vdk/compiler/aggregate_types/probes/forward_stubs.vtra`). |
| T | `aggregate_conversions` additions: `ac_array_literal(dst, node)` meets an `ND_ARRAY_LIT` or `ND_ARRAY_REPEAT` node of the pending type with the array type `dst`: for a list literal the length check (`literal.array.length` at the line of the node) and the conversion of every item value to the element type (`mv_store`, at the line of the `ND_AGG_ITEM`, which is the line of the first token of its value), then `ae_literal_finish(node, dst)` of P (retype, offsets, element size, hidden block, the repeat checks and the conversion of the repeated value); `ac_involved(kind)`, `ac_function_pointer_ok(dst, node)`, `ac_mismatch(line)`, `ac_const_binary`, `ac_const_unary`, `ac_const_check`. |
| P | **Hook placement that differs from section 7** (nothing else of section 7 changes). `ae_primary(kind, hash, name, len, line)` is called from `pe_ident` right after the identifier is consumed, with `kind` the token after it (not from `pe_variable`: `pe_ident` dispatches to `pe_call` and `pe_field` first, and the hook must see a struct literal, an enum name, a variable followed by `(` and a static before them); `ae_array_literal(line)` is called from `pe_primary` at `[` (`xr_primary` is only reached for `$sizeof`, `$alignof` and `$slice`); `ae_member_variable(hash, name, len, line)` takes the name, not a record, because `xr_member` has none. `ae_wrap_args(first, callee, fnty, line)` returns the head of the argument list (the first argument may be replaced by its copy node) and `ae_call_result(node, line)` records the result temporary after the call node exists; both are called from `pe_call` and from `ae_call_postfix`. `aq_var_init(tw)` returns -1 for a type that is no aggregate (the earlier rules read the initializer), the initializer node or 0 otherwise. `aq_assign(form, rec, line)` is a hook in `pt_ident` for the statement forms the earlier rules reject (statics, `p <- e` on an aggregate parameter, `s.f op= e`). `aq_cond_check(node, line)` is called from `pt_if` and `pt_while` and `aq_logical_check(left, right, line)` from `pe_combine` for `&&` and `||`; `aq_context_check(node)` from `pt_expr_stmt`. `aq_switch_enter/aq_switch_type/aq_switch_leave` and `aq_enum_label(sw, arm, last, sgn)` are the `xs_switch` and `xs_label` hooks; `aq_switch_enum(sw, kind)` is the coverage check between the last arm and the closing brace. `ad_result_peek(name, len)` runs in `pd_fn` after the opening parenthesis (the parameter slots depend on the result type, which follows the parameter list, so it is read ahead without errors); `ad_result_flag(rtype)` raises `main.result`. `ad_field_note(rec, fld, line)` and `ad_field_clash(fld, index)` are the `pd_struct` lines for `ag_field_note` and the repeated-name test (`ag_field_index(fld) != index` with struct values); `ag_struct_note` is called with the name token's line. |
| P | **Node and slot facts the walker and the tests rely on.** `ND_SWITCH` over an enum has the underlying integer type as its node type (the scrutinee node keeps the enum type; the labels hold discriminants, signed when the underlying type is). An aggregate local reserves its block of frame slots before its initializer is parsed (explicit type: `aq_var_init`; inferred type: `xs_var` parses the initializer, reads its type, gives its nodes and slots back and parses it again, `aq_infer_open/close`), so a literal or result temporary of the initializer follows the variable's block; every other temporary is handed out in parse order (a struct literal reserves its block before its items, a copy or a result temporary when the argument list is complete). `ND_FUNCTION` operand `c` stays the first statement (the hidden result pointer is recognised from the return type). `ND_AGG_ITEM` operand `c` is the field record (struct literal); the item line is the line of the first token of its value. A static used as an operand is `ND_DEREF(type T)` of `ND_BUF(type &T, a = the static record)`, so `&x`, `x.f`, `x[i]` and stores reuse the memory node kinds (the memory walker must be active: a program that turns on `staticdata` without any feature of level 1b has no walker for `ND_DEREF`). Statics are read and written only inside function bodies; the initializer of a static is never a node, it produces leaf records through `sd_leaf` in offset order inside one static (the struct literal is read twice: first the field names and the token position of every value, then the values in field offset order). The string literals of a static initializer go to the data pool with `im_data_add` at parse time. |
| P | **Requests.** Lexer owner (L): a lone `=` is the spelling of a variant value that `OC-18` accepts (`$enum: E { A = 5 }`); the lexer rejects it with the level-0 message ("'=' is not an operator in Vetra-0"), so the corpus cases written with `=` (`static_data/interaction_enumerations_*`) fail until `=` is scanned as `TK_OP_ASSIGN` while `enumerations` is on; the parser reads `TK_OP_ASSIGN` for both spellings already. Integrator: the unit layers that build a subset of the parts (`frontend`, `ladder_memory_front`, `memory_types`, `ladder_types`) need the new parts and stubs of the forward calls `sd_leaf`, `sd_layout`, `im_data_add` (the hooks of `types`, `prescan`, `constants_evaluator`, the parsers); the layer `ladder_aggregate_front` builds the whole compiler instead. Back end (B): a program compiled with `--feat F1.30` alone (no pointers, arrays or other memory feature) crashes the compiler in the code generation (the front end accepts it and builds the right tree); `structvalues` depends on `pointers` and `arrays` (grammar section 1). |
