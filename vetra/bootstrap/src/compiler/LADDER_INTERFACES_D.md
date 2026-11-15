# Interfaces of language level 2: the extension points of the bootstrap compiler for sum types

This file is the contract that four implementers use **concurrently** to add language level 2 (`../../spec/level_two_grammar.md`, `level_two_semantics.md`, `level_two_diagnostics.md`, `ladder_owner_decisions_d.md`) on top of levels 1a, 1b and 1c (`LADDER_INTERFACES.md`, `LADDER_INTERFACES_B.md` and `LADDER_INTERFACES_C.md`, which stay valid; this file never repeats them). It names the new part files, what each owns, the hook calls the existing parts make into them, the constants reserved in `constants.tbl`, and, for **every existing file, the single person who may edit it** and exactly what the edit is. Nothing outside the tables below may be edited. The older contracts are not edited by this level; this file is append-only after it is accepted (additions only, announced here first, section 13).

## 1. Rules

The rules `lad.noop`, `lad.forward`, `lad.style`, `lad.owner`, `lad.test`, `lad.edit0` of `LADDER_INTERFACES.md` section 1, `lad.b.guard`, `lad.b.onefile`, `lad.b.nolevel0`, `lad.b.fixed` of `LADDER_INTERFACES_B.md` section 1 and `lad.c.prefix`, `lad.c.shape` of `LADDER_INTERFACES_C.md` section 1 apply unchanged (with "level 2" for "level 1a", "1b" or "1c"), plus:

| Rule | Statement |
| :--- | :--- |
| `lad.d.prefix` | The prefixes of the new parts are `su_ sc_ ov_ sx_ mc_ mp_ sn_ xu_ xj_`; none is used by an existing part (checked by `tools/amalgam.sh`). Constants of a part are `SU_`, `SC_`, `OV_`, `SX_`, `MC_`, `MP_`, `SN_`, `XU_`, `XJ_` prefixed or shared names of section 3. |
| `lad.d.level` | **Every hook of this level tests its own feature through `lv_on_two(id)`** (new function of `levels`, owner L: 1 when the effective level is at least 2 and bit `id` of `SL_LV_FEATURES` is set) as its first statement and returns "not mine" when it is 0. With `--lang 1`, no level and `--lang 0` no feature of this level is ever on, so a program of level 1 and below walks the old paths and produces the old bytes. No hook may test the level any other way. |
| `lad.d.sum` | **A payload enum is an aggregate** exactly as a struct with `ag_values()` is: `mt_is_aggregate(tw)` (`LADDER_INTERFACES_C.md` section 6.1) is extended by T to be true for `TY_SUM`, and every place that decides the aggregate shape does so through that predicate (the walker's `SH_ARRAY`, the argument copy, the hidden result pointer, the `foreach.element` rule, array and field element checks). A payload enum is never decided by a test of `TY_SUM` outside `su_`, `sc_`, `mp_`, `sn_`, `sx_` and `xj_`. |
| `lad.d.heads` | The head of a type (`level_two_semantics.md` section 5.1) is computed only by `ov_head(tw)`; overload resolution and method resolution call it and never compare type kinds themselves. |
| `lad.d.rewrite` | A method call and an overloaded call are **rewritten in the front end** to an ordinary `ND_CALL` of one function record; nothing downstream (conversions, argument copies, the walker, the code generator) knows that sugar was used. |
| `lad.d.owner` | The existing parts that level 1c created (`aggregate_types`, `aggregate_conversions`, `aggregate_expressions`, `aggregate_statements`, `aggregate_declarations`, `aggregate_codegen`, `static_data`, `aggregate_walker`) are existing files for this level: each is edited only by the role that owned it in level 1c (T, T, P, P, P, B, B, B) and only for the lines of section 8. |
| `lad.d.pin` | No program of level 1 is pinned, rewritten or given a `.flags` file because of this level (`level_two_semantics.md` section 13); the proof is the category `level_one_unchanged_at_level_two`. |

## 2. Roles

| Role | Short | Owns (new parts) | Edits (existing files) |
| :--- | :-: | :--- | :--- |
| Integrator | I | none | `order.txt`, `constants.tbl` (Edit 0 only: structure, the shared values and the changed values), `messages_extra.table`, the harness files of section 9 (`run.sh`, `selftest.sh`, `FORMAT.md`), `README.md` (one table row block, last), the docs of section 9 (last) |
| Lexer, levels, overloads | L | `overload_sets` (`ov_`) | `levels`, `token_extensions`, `lexer_extensions`, `units_loader` |
| Types | T | `sum_types` (`su_`), `sum_conversions` (`sc_`) | `prescan`, `memory_types`, `memory_conversions`, `aggregate_types`, `aggregate_conversions` |
| Parser and attribution | P | `sum_expressions` (`sx_`), `method_calls` (`mc_`), `match_patterns` (`mp_`), `sum_declarations` (`sn_`) | `expression_parser`, `memory_expressions`, `statement_extensions`, `declaration_parser`, `aggregate_expressions`, `aggregate_statements`, `aggregate_declarations` |
| Back end | B | `sum_codegen` (`xu_`), `sum_walker` (`xj_`) | `tree_emitter`, `tree_extensions`, `memory_walker` |

Not edited by anybody in this level: `state`, `strings`, `syscalls`, `hashing`, `messages` (generated), `diagnostics` (the dynamic part of `match.missing` uses the existing `dg_fail_join`), `regions`, `nodes`, `symbols`, `sized_integers`, `types`, `attribution`, `intrinsics`, `constants_evaluator`, `lexer`, `tokens`, `token_dump`, `token_cursor`, `expression_extensions`, `statement_parser`, `statement_extensions` (except the two lines of section 8), `memory_statements`, `declaration_extensions`, `memory_declarations`, `emitter`, `templates`, `template_extensions`, `memory_templates`, `aggregate_templates`, `image`, `codegen`, `codegen_extensions`, `runtime_stubs`, `memory_codegen`, `aggregate_codegen`, `static_data`, `driver`, `driver_check`. In particular no machine-code row, no template part, no fix-up kind and no region is added: every instruction sequence of the level is a composition of existing rows (`level_two_semantics.md` section 15), a payload enum is an aggregate by value (the walker, the call convention and the hidden result pointer already exist), and the static leaf records of level 1c carry the tag and the payload of a statically initialised enum.

## 3. Reserved constants (all are new names except those listed; none collides with levels 1a, 1b and 1c)

Edit 0 creates four new sections of `constants.tbl` after `section aggregate static`, in this order, empty: `sum lexer`, `sum types`, `sum front`, `sum back`; each owner fills only their own (L: `sum lexer` and the constants of `overload_sets`; T: `sum types`; P: `sum front`; B: `sum back`). Shared values are written by I from this table.

**Five existing constants change value** (none reachable below level 2): `LV_MAX` 1 becomes 2, `LV_ALL_FEATURES` 33554430 becomes 4294967294 (bits 1..31), `XK_COUNT` 19 becomes 20, `XK_TABLE_BYTES` 608 becomes 640, `MSG_COUNT` 184 becomes 224 (written by the generator). `XC_FEATURE_MASK` (bits 20..24), `STUB_COUNT` and the region sizes stay.

| Group | Names and values |
| :--- | :--- |
| Token kinds (`sum_token_kinds`; inside 128..191, numbers left unused by the earlier levels) | `TK_KW_MATCH 144, TK_OP_FATARROW 163, TK_OP_AT 164` |
| Type kinds (`sum_type_kinds`) | `TY_SUM 21` (`TY_FNPTR 17 .. TY_ARRLIT 20` are level 1c). The type word of a payload enum is `TY_SUM` in the low half and `1 + index of the enum's symbol record` in the high half (`TY_SHIFT`), as a struct's |
| Node kinds (`sum_node_kinds`; level 1c reserved 64..79 for its walker range) | `ND_SUM_LIT 80, ND_MATCH 81, ND_MATCH_ARM 82, ND_MATCH_BIND 83`; `ND_SUM_FIRST 80`, `ND_SUM_END 96` (one past the last kind handled by `xj_`) |
| Symbol flags (`sum_symbol_flags`; the kind word keeps the kind in the low byte and flags above; bits 15..19 are free, the flags of levels 1 to 1c use bits 8..14) | `SYF_OVERLOADED 32768` (a function record that has overload members), `SYF_PAYLOAD 65536` (an enum record with at least one payload variant), `SYF_PRELUDE 131072` (a variant record registered as a global name), `SYF_VTUPLE 262144` and `SYF_VNAMED 524288` (variant shape flags; neither flag means a unit variant) |
| Feature ids (bit n of `SL_LV_FEATURES`) | `FT_PAYLOADENUMS 25, FT_CONSTRUCTORS 26, FT_MATCHES 27, FT_EXHAUSTIVE 28, FT_PRELUDES 29, FT_METHODS 30, FT_OVERLOADS 31` (names for `--feat`: `payloadenums constructors matches exhaustiveness preludes methods overloads`, ids `F2.01` .. `F2.07`; `lv_feature_id` maps `F2.nn` to `nn + 24`; `F2.08` is unknown) |
| Match encodings (`sum_match_codes`) | pattern kind of `ND_MATCH_ARM` operand `d`: `MP_KIND_VARIANT 1, MP_KIND_LITERAL 2, MP_KIND_WILDCARD 3`; operand `c` of `ND_MATCH`: `MP_COUNT_MASK 65535` (arm count), `MP_FLAG_AGG 65536` (the scrutinee is an aggregate: the slot holds its address), `MP_FLAG_WILD 131072` (an arm is `_`) |
| Heads (`sum_head_codes`) | `HD_REF 0x0100000000000000, HD_SLICE 0x0200000000000000, HD_ARRAY 0x0300000000000000, HD_FLAT_MASK 0x00FFFFFFFFFFFFFF` (a head is the code of `&`, `&[ ]`, `Arr` added to the flat type word of the element, or the flat type word itself) |
| Method candidate kinds (`sum_method_kinds`) | `MC_EXACT 1, MC_REFERENCE 2, MC_DEREFERENCE 3` |
| Limits | `SUM_VARIANT_MAX 255, SUM_FIELD_MAX 255, MATCH_ARM_MAX 4096, SUM_TAG_BYTES 4, SUM_PAYLOAD_OFFSET 8, SUM_ALIGN 8, OV_LINK_BYTES 524288` (one word per global symbol slot: `SM_GSLOTS * 8`); `ARRAY_FRAME_MAX 65536` and `OBJECT_MAX 4294967295` apply to payload enums |
| State slots | `SL_RANGE_SUM SL_RANGE_SPARE + 0` (2048 .. 2559, defined in `sum types`; the lexer, front and back ranges have no free slot for this level: `OS-26`) with, per part, 32 slots: `+ 0 .. 31` overload sets (`SL_OV_*`: the side table address, the candidate count and kind of the last method search), `+ 32 .. 63` sum types (`SL_SU_*`: layout depth, lenient flag, the enum being scanned), `+ 64 .. 95` sum conversions (`SL_SC_*`), `+ 96 .. 127` sum expressions (`SL_SX_*`), `+ 128 .. 159` match patterns (`SL_MP_*`: the token index of the match's opening brace, the scrutinee type, the arm count, the covered set, the wildcard flag, the first free binding slot), `+ 160 .. 191` sum declarations (`SL_SN_*`: the running variant count, the first valued variant's line, the prelude enum records `SL_SN_OPTION` and `SL_SN_RESULT`), `+ 192 .. 223` method calls (`SL_MC_*`), `+ 224 .. 255` sum code generation (`SL_XU_*`), `+ 256 .. 287` sum walker (`SL_XJ_*`); `+ 288 .. 511` stay unassigned. The lexer family, front and back ranges are not extended. Driver range: nothing |
| Regions | none new. `RG_TMP` holds the covered-case marks and the end-jump chain of one `$match` (marked and rewound by `mp_match`/`xj_match`, as `$switch` does); `RG_SPARE_C` keeps the static leaf records of level 1c; `RG_SPARE_D` stays unassigned |
| Messages | the 40 rows of `../../spec/ladder_messages_d.table` (keys `diag_*`, constants `MSG_*` by the generator, ids 185 to 224 after the rows of level 1c) |
| Template functions | none: the level adds no row to any template table |
| Symbol words | enum record (`SK_ENUM`) of a payload enum: `SM_TYPE` the `TY_SUM` type word, `SM_NPARAM` the variant count, `SM_SIZE` the object size and `SM_ADDR` the alignment once `SYF_LAID` is set, flags `SYF_PAYLOAD`, `SYF_FIELDSDONE`, `SYF_LAYING`, `SYF_LAID` as for structs; variant record (`SK_VARIANT`): `SM_ADDR` the tag, `SM_TYPE` the enum's type word, `SM_NPARAM` the payload field count, `SM_SIZE` the first payload field record (chained through the field records' `SM_SIZE` word as for structs), flags `SYF_VTUPLE` / `SYF_VNAMED`, key = `hs_` scope mix of the enum name and the variant name (a prelude variant additionally owns a second record keyed by the plain name, flag `SYF_PRELUDE`, `SM_ADDR` and `SM_TYPE` as above); payload field record (`SK_FIELD`) in the scope `SM_FIELD_SCOPE + index of the variant record`: `SM_ADDR` the byte offset from the start of the object (the first field of a variant is at 8 or more), `SM_TYPE` the field type, name = the declared name or the decimal position; overload members: the members of a set are ordinary function records (`SM_SIZE` is their label, unchanged); the first declared member carries `SYF_OVERLOADED`; later members have the key `hs_` scope mix of the name hash and their head word; the next-member link of every member is one word in the side table `SL_OV_LINK` (address of a table of `OV_LINK_BYTES` bytes, one word per global symbol slot, allocated by `ov_init`, 0 ends the chain) |
| Narrow kinds | none: `NK_NONE` for the new type kind |
| Pattern bindings | a binding is a local record (`SK_LOCAL`) of the arm's scope; its frame block is claimed by the front end (`NF_A` of `ND_MATCH_BIND`) |

## 4. New parts and `order.txt`

Final order (new parts in bold):

```text
state strings syscalls hashing messages diagnostics regions levels tokens token_extensions lexer lexer_extensions units_loader
token_dump token_cursor nodes symbols sized_integers types attribution intrinsics constants_evaluator memory_types aggregate_types **sum_types**
memory_conversions aggregate_conversions **sum_conversions** **overload_sets** prescan expression_parser expression_extensions
memory_expressions aggregate_expressions **sum_expressions** **method_calls** statement_parser statement_extensions memory_statements
aggregate_statements **match_patterns** declaration_parser declaration_extensions memory_declarations aggregate_declarations
**sum_declarations** emitter templates template_extensions memory_templates aggregate_templates image codegen codegen_extensions
runtime_stubs memory_codegen aggregate_codegen static_data **sum_codegen** tree_emitter tree_extensions memory_walker aggregate_walker
**sum_walker** driver
```

| Part | Prefix | REQUIRES | Owner | Owns |
| :--- | :--- | :--- | :-: | :--- |
| `sum_types` | `su_` | `state,strings,hashing,messages,diagnostics,regions,levels,tokens,token_cursor,nodes,symbols,sized_integers,types,constants_evaluator,memory_types,aggregate_types` | T | the feature predicate, the layout of payload enums and the side effects on symbol records, variant and payload field records, the pre-scan of payload enums and prelude names, queries over variants and payload fields |
| `sum_conversions` | `sc_` | `state,strings,messages,diagnostics,levels,token_cursor,nodes,symbols,sized_integers,types,attribution,constants_evaluator,memory_types,aggregate_types,sum_types,memory_conversions,aggregate_conversions` | T | the conversion rule, casts, operator typing and the condition check for payload enums, the constant check of variants |
| `overload_sets` | `ov_` | `state,strings,hashing,messages,diagnostics,regions,levels,tokens,token_cursor,nodes,symbols,sized_integers,types,attribution,memory_types,aggregate_types,sum_types` | L | heads, overload sets (pre-scan and main pass members, links), resolution of a call by the first argument, the method candidate search, the `&f` check |
| `sum_expressions` | `sx_` | `state,strings,diagnostics,levels,token_cursor,nodes,symbols,sized_integers,types,attribution,constants_evaluator,memory_types,aggregate_types,sum_types,memory_conversions,aggregate_conversions,sum_conversions,overload_sets,expression_parser,expression_extensions,memory_expressions,aggregate_expressions` | P | variant construction (unit, tuple, named), unqualified prelude names, the shared tail of a call (`sx_call_finish`) |
| `method_calls` | `mc_` | the `sum_expressions` list plus `sum_expressions` | P | the method-call postfix: field-first test, candidate search, receiver adjustment, the rewrite |
| `match_patterns` | `mp_` | the `method_calls` list plus `method_calls,statement_parser,statement_extensions,memory_statements,aggregate_statements` | P | the `$match` statement: scrutinee, patterns, bindings, coverage and the error order, the `$switch` check for payload enums, the brace guard of the scrutinee, the expression-position error |
| `sum_declarations` | `sn_` | the `match_patterns` list plus `match_patterns,declaration_parser,declaration_extensions,memory_declarations,aggregate_declarations` | P | payload enum declarations (header attribute, variants, closing checks), prelude registration, the static initialiser of payload enums, the frame check |
| `sum_codegen` | `xu_` | `state,diagnostics,levels,emitter,templates,template_extensions,memory_templates,aggregate_templates,codegen,codegen_extensions,memory_codegen,aggregate_codegen,memory_types,aggregate_types,sum_types` | B | tag store, tag test, literal test, binding load sequences, the end-jump chain |
| `sum_walker` | `xj_` | `state,levels,symbols,types,nodes,memory_types,aggregate_types,sum_types,codegen,codegen_extensions,memory_codegen,aggregate_codegen,sum_codegen,tree_emitter,tree_extensions,memory_walker,aggregate_walker` | B | the walker for `ND_SUM_LIT` and `ND_MATCH` with its arms and bindings |

No new template part exists: nothing is generated. The six-parameter, 120-line and symbol rules apply; the unit stays far below the symbol ceiling (about 4,300 live symbols before this level are estimated by `LADDER_INTERFACES_C.md`; this level adds an estimated 600 functions and constants, so about 5,000 of 32,768).

## 5. Level plumbing (owner L)

`levels` gains `lv_on_two(id)` (section 1, `lad.d.level`), the seven names of the `--feat` table and the mapping of `F2.01` .. `F2.07` to ids 25 .. 31 in `lv_feature_id` (the names string and the loop bound grow; `lv_feature_id` of `F2.08` and of every other `F2.nn` is 0), and `lv_select` keeps the mask rule (the default mask is the constant `LV_ALL_FEATURES`, changed by I; `lv_option` and `lv_probe` use `LV_MAX`, so `--lang 2` and `$lang: 2;` are accepted and `$lang: 3;` is `lang.unavailable`). `units_loader` changes the unit-level test (`unit.level`): an imported unit may carry a pragma whose value is **at most** the effective level and at least 1; a value above it, and any pragma on a unit imported by a root of level 0, keep the old message (`chg.unitlevel`, `OS-18`). `token_extensions` gets one keyword entry (`$match`, guarded by `FT_MATCHES` and by the **minimum level 2**: each entry of the extended keyword table carries a minimum level, 1 for the existing entries; `xk_lookup` returns 0 below it), and the operator names `OP_FATARROW` and `OP_AT` for dumps. `lexer_extensions` scans `=>` as `TK_OP_FATARROW` when `lv_on_two(FT_MATCHES)` (the two bytes `=` `>` where the `=` is not the second byte of `==`, `<=`, `>=`, `!=`; the scanner's existing longest-match order stays) and `@` as `TK_OP_AT` when `lv_on_two(FT_PRELUDES)`; otherwise the bytes are scanned exactly as before. Nothing in `driver` changes.

## 6. Contracts of the new parts

### 6.1 Types (T): `sum_types` (`su_`)

| Function | Notes |
| :--- | :--- |
| `su_on(id)` | the feature predicate of the part: `lv_on_two(id)` (the one place the part tests the level) |
| `su_owns(tw)` | 1 for a `TY_SUM` type word (it exists only when `FT_PAYLOADENUMS` was on at its declaration), 0 for everything else |
| `su_layout(srec)` | the layout of semantics 2.2 for the payload enum record: computes the offset of every payload field (natural alignment relative to offset 8, through `mt_size`/`mt_align` of the field types, which recurse into structs and enums), the payload size of each variant, the object size and alignment; writes the offsets into the field records, `SM_SIZE`/`SM_ADDR` into the enum record; memoised by `SYF_LAID`; strict (main pass): fatal `sum.recursive` (the type token of the field that closes the cycle; a cycle entered from a struct is `struct.recursive` by the struct's own routine), `sum.size`; lenient (pre-scan, second pass on): returns 0 when the fields are not all registered (`SYF_FIELDSDONE` clear) or on failure, never fatal; the recursion counts against the nesting limit (`nesting too deep`) and shares `SYF_LAYING` with `ag_layout` |
| `su_size(tw)`, `su_align(tw)`, `su_slots(tw)`, `su_access(tw)` | the answers for `su_owns` types: `su_slots` is `ceil(size / 8)`, `su_access` is `AK_NONE` |
| `su_type(srec)`, `su_enum(tw)`, `su_is_payload(srec)` | the type word of an enum record, the record of a type word, the flag test |
| `su_variant_count(srec)`, `su_variant(srec, index)`, `su_variant_find(srec, name, len)` | variants in declaration order (the chain of variant records of the enum) |
| `su_tag(vrec)`, `su_shape(vrec)`, `su_field_count(vrec)`, `su_field(vrec, index)`, `su_field_find(vrec, name, len)`, `su_field_offset(frec)`, `su_field_type(frec)` | shape is 0 unit, 1 tuple, 2 named; tuple fields are found by the decimal text of their position |
| `su_prescan(pass)` | called by `ag_prescan` at a `TK_KW_ENUM` token (hook of section 7): reads the header (`$enum : IDENT [: IDENT] [@lang(STRING)] {`) and scans the body with bracket matching; returns 0 (nothing consumed) for an enum with no tuple or named variant, so the level-1c pre-scan handles it; for a payload enum: pass 1 registers the enum record (flag `SYF_PAYLOAD`, the `TY_SUM` type word) and its variant records (tag, shape, field count) and, for a recognised `@lang` marker, the prelude variant records under their plain names (`SYF_PRELUDE`); pass 2 registers the payload field records leniently (`ty_lenient`, so struct and enum names declared later resolve) and sets `SYF_FIELDSDONE` when every field type was readable; consumes the declaration including its closing brace and returns 1; never fatal |
| `su_register_field(vrec, name, len, tw, line)` | called by the main pass (`sn_enum_body`): chains a field record strictly (void and duplicate checks stay in `sn_`) |
| `su_check_fields(srec)` | after the declaration was parsed by the main pass: `su_layout` strict |

Hooks in `memory_types` (editor T; each one line, placed after the level-1c line): `mt_size`, `mt_align`, `mt_slots`, `mt_access`, `mt_is_scalar` (false for a payload enum) return the `su_` answer when `su_owns(tw)` is 1; `mt_elem_check(elem, line)` accepts a `TY_SUM` element and `mt_field_check(tw, line)` accepts every non-void type (both already accept aggregates when `ag_values()`; the `TY_SUM` case is added so that a payload enum works with `structvalues` on); `mt_is_aggregate` is true for `TY_SUM` (rule `lad.d.sum`).

### 6.2 Types (T): `sum_conversions` (`sc_`)

| Function | Notes |
| :--- | :--- |
| `sc_store(dst, node, line)` | `typ4.convert`: 1 when the pair involves a `TY_SUM` (identical type words accepted as an aggregate copy; anything else fatal `type.mismatch`), 0 otherwise |
| `sc_param(callee, index, node, line)` | the same for argument `index` |
| `sc_cast_ok(dst, src)` | `typ4.cast`: 0 (`invalid cast`) when either side is a `TY_SUM`, -1 when not mine |
| `sc_binary(op, left, right, line)`, `sc_unary(op, child, line)` | result type word or -1 when not mine; fatal `sum.operand` for a `TY_SUM` operand |
| `sc_operand(node, line)` | the condition and unchecked-position rule: a payload enum value used as a condition is fatal `sum.operand` |
| `sc_const_check(vrec, line)` | called by `ac_const_primary` for a variant record: fatal `not a constant expression` when the variant belongs to a payload enum |

Hooks in `memory_conversions` (editor T, after the level-1c hook lines of each function): `mv_store` → `$var: int64 sc <- sc_store(dst, node, line); $if (sc != 0) { $ret 0; }`; `mv_param`, `mv_cast_ok` (result 0 or 1 returned when not -1), `mv_binary`, `mv_unary`.

### 6.3 Overloads (L): `overload_sets` (`ov_`)

| Function | Notes |
| :--- | :--- |
| `ov_on()` | `lv_on_two(FT_OVERLOADS)` |
| `ov_flat(tw)`, `ov_head(tw)` | `level_two_semantics.md` 5.1 (an integer literal type is `int64`) |
| `ov_init()` | allocates and zeroes the link side table (idempotent; called lazily by the first function that needs it) |
| `ov_prescan(hash, name, len, count, rtype)` | called by `ps_fn` where the name is already registered (hook of section 7): when `ov_on()`, the existing record is a function, `count >= 1` and the existing first-parameter head differs, creates a member record (key mixed with the head, `SM_NPARAM`, `SM_TYPE`, `SYF_SIGKNOWN`, label as `sm_fn_new`), links it, sets `SYF_OVERLOADED` on the first member, and returns the new record so that `ps_fn` completes it (`sz_param_commit`); returns 0 otherwise (the old behaviour: the redeclaration is left to the main pass). Lenient: clashes are not reported here |
| `ov_declare(rec, hash, name, len, line)` | called by `pd_fn` where the main pass resolves the record that a `$fn` definition belongs to: with `ov_on()` and a set (or a second function of a name), finds the member whose first-parameter head equals the declaration's, returns it (so the body is defined on that record); fatal `overload.noparam` (a function without parameters on either side of a repeated name), `function is defined twice` (the same head, or the same member defined twice); returns 0 when not mine |
| `ov_is_set(rec)`, `ov_next(rec)`, `ov_first(rec)` | set queries through `SYF_OVERLOADED` and the side table |
| `ov_select(rec, args, line)` | called by `pe_call` after the argument list was parsed (hook of section 7): returns `rec` itself when it is not a set; otherwise the member whose first-parameter head equals the head of the first argument's type (literal: `int64`), calling `xe_callee(member)` for the replacement; fatal `overload.none` at the name (also for a call without arguments) |
| `ov_find_method(hash, name, len, xtype)` | the method candidate search of semantics 5.4 step 2: counts the candidates into `SL_OV_COUNT`, records the kind (`MC_EXACT`, `MC_REFERENCE`, `MC_DEREFERENCE`) of the unique one in `SL_OV_KIND`, and returns it (0 when there is none); never fatal (the caller raises `method.none` and `method.ambiguous`) |
| `ov_address_check(rec, line)` | called by `ae_address` for `&name` of a function (hook of section 7): fatal `overload.address` when `rec` is a set |

### 6.4 Parser and attribution (P)

`sum_expressions` (`sx_`):

| Function | Notes |
| :--- | :--- |
| `sx_primary(kind, hash, name, len, line)` | called from `pe_variable` before the level-1c hook for an identifier (hook of section 7): an enum name followed by `::` where the enum is a payload enum (`SYF_PAYLOAD`): the unit variant (`ND_SUM_LIT` without items), the tuple constructor `E::V(a, b)` and the named constructor `E::V { f: a }` with the checks of semantics section 4 (`ctor.shape`, `ctor.arity`, `ctor.field.*`, `unknown enum variant`, `type.mismatch` through `mv_store`), the frame block of the temporary from `SL_FE_LOCALS`; an unqualified prelude variant that no local hides (the bare `None`); returns the node, 0 when not mine (a fieldless enum is left to `ae_primary`) |
| `sx_prelude_call(hash, name, len, line)` | called from `pe_call` after the intrinsic lookup: `Some(x)`, `Ok(x)`, `Err(e)`: the constructor call of a prelude variant; 0 when the name is not a prelude variant or a local hides it |
| `sx_call_finish(rec, args, line)` | the tail of `pe_call` for a callee chosen by `mc_postfix`: argument count check (`wrong number of arguments in call`), `ae_wrap_args`, the `ND_CALL` node, `ae_call_result`; `mc_` uses it so that `pe_call` needs no refactoring |

`method_calls` (`mc_`):

| Function | Notes |
| :--- | :--- |
| `mc_selects(base)` | called by `xr_postfix` first in its chain of branches when the token is `.` (hook of section 7): 1 when `lv_on_two(FT_METHODS)` holds, the tokens are `. IDENT (`, and rule 1 of semantics 5.4 does not apply (the struct field named like the method, or `len`/`ptr` of an array, slice or string, does not exist for the type of `base`); 0 otherwise (nothing consumed) |
| `mc_postfix(base)` | consumes `. IDENT`, parses the argument list with `pe_args`, runs `ov_find_method`, raises `method.none` / `method.ambiguous` / `method.receiver.lvalue`, adjusts the receiver (`mc_receiver`), prepends it to the argument list (the count includes it, `SL_FE_ARGC`), calls `xe_callee(rec)` and then `sx_call_finish` |
| `mc_receiver(base, rec, kind, line)` | identity for `MC_EXACT`; `ND_ADDROF` of the receiver for `MC_REFERENCE` (the receiver must be an lvalue: the node kinds `ND_LOCAL`, `ND_PARAM`, `ND_SFIELD`, `ND_INDEX`, `ND_DEREF`, `ND_BUF` or `ND_MEMBER` of an lvalue, else `method.receiver.lvalue`); `ND_DEREF` of the receiver for `MC_DEREFERENCE` |
| `mc_member_variable(hash, name, len, line)` | called by `xr_member` after `ae_member_variable`: a local or parameter of any other type followed by `. IDENT (` (and the feature on) returns the variable's value node so that the postfix loop applies `mc_postfix`; 0 otherwise |

`match_patterns` (`mp_`):

| Function | Notes |
| :--- | :--- |
| `mp_match()` | called by the statement dispatcher at `TK_KW_MATCH` (hook of section 7): the statement of `level_two_grammar.md` section 4 in full: scans forward for the opening brace of the match with bracket matching and stores its token index in `SL_MP_BRACE` (so that `mp_no_brace()` can suppress constructors), parses and types the scrutinee (an integer literal is `int64`; `&E` of a payload enum gets an implicit `ND_DEREF`), `match.scrutinee`, allocates the hidden slot, parses the arms in order, builds `ND_MATCH`, `ND_MATCH_ARM`, `ND_MATCH_BIND` (layouts in the table below) and runs the checks in the order of `level_two_diagnostics.md` section 4 |
| `mp_pattern(arm)` | one pattern: `_`, variant (qualified or prelude), literal; shapes and field lists against `su_*`; bindings declared as locals in the arm's scope (`sm_` scope calls as for the `$for` variable) with their frame blocks; the errors `match.pattern.*`, `match.literal.range`, `match.binding.duplicate`, `match.pattern.unsupported` |
| `mp_cover(arm)`, `mp_finish(sw)` | coverage marks in `RG_TMP` (marked on entry and rewound on exit): `match.duplicate`, `match.unreachable` per arm; `match.missing` after the last arm with the list built in a scratch buffer and raised with `dg_fail_join` |
| `mp_no_brace()` | 1 when the token under the cursor is the token index `SL_MP_BRACE` (the opening brace of the match whose scrutinee is being parsed): the constructor parsers (`ae_primary` for a struct literal, `sx_primary` for a named variant) then leave the brace alone |
| `mp_position()` | called by the expression parser when it meets `TK_KW_MATCH` in an expression position: fatal `match.position` at the token |
| `mp_switch_check(tw, line)` | called by `xs_switch` after the scrutinee type is known: fatal `sum.switch` for a `TY_SUM` scrutinee |

`sum_declarations` (`sn_`):

| Function | Notes |
| :--- | :--- |
| `sn_enum_header(srec)` | called by `ad_declaration` after the enum name and the optional `: T` (hook of section 7): parses `@ lang ( STRING )` when present (`attribute.unsupported` for any other `@` form, `prelude.unknown` for a bad marker); records the line of the underlying-type token for `sum.underlying`; returns the marker kind (0 none, 1 option, 2 result) |
| `sn_enum_body(srec)` | called first by `ad_enum_body` (hook of section 7): when the enum record carries `SYF_PAYLOAD`, parses the variants (unit, tuple, named) strictly: registers variant and payload field records (`su_register_field`), the checks `sum.payload.empty`, `sum.payload.many`, `sum.variants.many`, `void is not a valid field type`, `duplicate struct field`, `duplicate enum variant`; then, in the order of `level_two_diagnostics.md` section 4, `sum.variant.value`, `sum.underlying`, `su_check_fields` (`sum.recursive`, `sum.size`) and the prelude checks (`prelude.shape`, `prelude.duplicate`); returns 1 when it handled the declaration, 0 for a fieldless enum |
| `sn_static(tw, base)` | called first by `ad_static_init` (hook of section 7): for a `TY_SUM` target parses the constructor of the static initialiser grammar (a constructor, whose values are initialisers of the field types) into leaf records: the tag leaf (width 4, omitted when 0) and the payload leaves at `base + field offset` through `ad_static_init`; fatal `static.initializer` for anything else; 0 when not mine |
| `sn_frame_check(tw, line)` | called by `aq_var_init` and by `mp_pattern` for each binding: fatal `sum.frame` when a `TY_SUM` block would exceed `ARRAY_FRAME_MAX` |

Node operand layouts (the tables of `LADDER_INTERFACES_C.md` section 6.3 continue; `type` = `NF_TYPE`; "node" means the address of a node):

| Kind | type | a | b | c | d |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ND_SUM_LIT` | the payload enum type (`TY_SUM` word) | first `ND_AGG_ITEM` (chain by `NF_NEXT`, in source order; none for a unit variant) | the tag of the variant | item count | first frame slot `k` of the temporary |
| `ND_AGG_ITEM` (reused) | field type | value node | byte offset **from the start of the object** (8 or more) | | |
| `ND_MATCH` | `TY_VOID` | scrutinee node (a `TY_SUM` aggregate value, or a scalar: an integer, `bool` or fieldless enum) | first `ND_MATCH_ARM` (chain by `NF_NEXT`) | `MP_FLAG_*` bits and the arm count (`MP_COUNT_MASK`) | the hidden frame slot that holds the scrutinee address or value |
| `ND_MATCH_ARM` | | the arm's block node | first `ND_MATCH_BIND` (chain by `NF_NEXT`) or 0 | the tag (variant) or the literal as a 64-bit pattern (literal) or 0 (wildcard) | pattern kind (`MP_KIND_*`) |
| `ND_MATCH_BIND` | the binding's type | first frame slot `k` of the binding's block | byte offset of the field from the start of the object | slots `m` of the block | |
| `ND_CALL` (method or overload) | return type | the chosen callee record | first argument (the adjusted receiver for a method call) | argument count including the receiver | as level 1c |

### 6.5 Back end (B): `sum_codegen` (`xu_`), `sum_walker` (`xj_`)

Hooks (all return 0 unless stated; `SL_CG_DEPTH` is adjusted by the hook that pushes or pops). Every byte sequence is a composition of existing rows; the rows named are those of the tables of levels 0 to 1c.

| Hook | When | Effect |
| :--- | :--- | :--- |
| `xu_on()` | the guard of every `xu_` and `xj_` function | `lv_on_two` of any of the feature bits 25 to 31 (mask `XU_FEATURE_MASK`, defined in `sum back`, value 4261412864) |
| `xu_tag_store(slot, m, tag)` | after the zero fill of an `ND_SUM_LIT` block | `lea rax, [block]` (`cg_addr_of(slot + m - 1)`), `mov ecx, tag` (`mov_ecx_imm32`), `mov [rax], ecx` (`static_store_dword`); emitted for every variant including tag 0 (`OS-37`) |
| `xu_arm_test(kind, value)` | at the head of an arm, scrutinee slot already holding the address (variant) or value (literal) | variant: `load slot` (`cg_local_load`), `mov eax, [rax]` (`load_uint32`), `cmp rax, imm32` (`cmp_rax_imm32`), `jne rel32` (`jne_rel32`, the fix-up is the arm's skip jump); literal: `load slot`, then `cmp rax, imm32` when the value fits a sign-extended 32 bits, else `mov rcx, imm64` (`mov_rcx_imm64`) and `cmp rax, rcx` (`cmp_rax_rcx`), then `jne rel32`; wildcard: nothing; returns the code offset of the `rel32` to patch (0 for a wildcard) |
| `xu_bind(slot, offset, tw, k, m)` | one binding of an arm | `load slot` (`cg_local_load`), `xc_field_address(offset)` (nothing at offset 0, never at 0 here), then for a scalar `xm_load(access kind)` and `cg_local_store(k)`; for an aggregate `xm_copy_open()`, `blk(k, m)`, `xm_copy_close(size)` |
| `xu_arm_exit()` | after an arm's block, except the last arm | `jmp rel32` (the existing jump row) threaded on the end chain of the match |
| `xu_match_open()`, `xu_match_close()` | around the arms | mark and rewind the chain heads in `RG_TMP` and patch every pending jump to the end of the match (the pattern of `xg_switch_open` and `xg_switch_close`) |

Walker (`xj_`): `xj_expr(node)` is called after `xz_expr` in `te_expr` (and through `xw_expr`) and returns 1 when it emitted `ND_SUM_LIT` (the sequence of `ND_AGG_LIT` of level 1c with the tag store after the zero fill and the item offsets counted from the start of the object); `xj_stmt(node)` is called after `xz_stmt` in `te_stmt` and returns 1 when it emitted `ND_MATCH`: scrutinee expression, `cg_local_store(d)` of the hidden slot, then for each arm in order `xu_arm_test`, the bindings in chain order (`xu_bind`), the arm's block through the ordinary statement walker, `xu_arm_exit()` unless last, finally `xu_match_close()`. Temporaries and aggregate locals are claimed by the slot numbers the front end recorded (operand `d` of `ND_SUM_LIT` and `ND_MATCH`, `NF_A` of `ND_MATCH_BIND`): the walker raises `SL_CG_SLOTS` to cover the blocks and never calls `cg_slot_new` for them (the rule of `LADDER_INTERFACES_C.md` section 13). Payload enums as locals, parameters, results, copies and stores are walked by the level-1c code through `mt_is_aggregate`; `xj_` adds nothing for them.

Constraints for B: a program that uses no construct of this level must not reach any `xu_` or `xj_` function except the guards of `xj_expr` and `xj_stmt`; the worked sequences M1 to M6 of `level_two_semantics.md` section 15 are checked byte for byte with `as` and `objdump` in the back end tests; no part of this level may use `cg_slot_new` for a block that the front end recorded.

## 7. Hook table: calls from existing parts into new parts

| File | Place | Hook line (summary) | Guard |
| :--- | :--- | :--- | :--- |
| `prescan` | `ps_fn`, where `sm_find` finds the name already registered | `$var: int64 ov <- ov_prescan(hash, name, len, count, rtype); $if (ov != 0) { <complete the record: SM_NPARAM, SM_TYPE, SYF_SIGKNOWN, sz_param_commit> }` replacing the early return only when `ov` is not 0 | `ov_on()` is 0 below level 2 |
| `aggregate_types` | `ag_prescan`, first statement when the token is `TK_KW_ENUM` | `$if (su_prescan(pass) != 0) { $ret 1; }` | `lv_on_two(FT_PAYLOADENUMS)` |
| `aggregate_conversions` | `ac_const_primary`, for a variant record | `sc_const_check(rec, line);` | |
| `memory_types` | first statement of `mt_size`, `mt_align`, `mt_slots`, `mt_access`, `mt_is_scalar`; `mt_elem_check`, `mt_field_check`; `mt_is_aggregate` | as section 6.1 | `su_owns` is 0 below level 2 |
| `memory_conversions` | first statements of `mv_store`, `mv_param`, `mv_cast_ok`, `mv_binary`, `mv_unary` | as section 6.2 | |
| `expression_parser` | `pe_variable`, before the level-1c hook | `$var: int64 sx <- sx_primary(kind, hash, name, len, line); $ret sx;` when not 0 | |
| `expression_parser` | `pe_call`, after the intrinsic lookup; and after `pe_args` | `$var: int64 sp <- sx_prelude_call(hash, name, len, line); $if (sp != 0) { $ret sp; }`; `rec <- ov_select(rec, args, line);` | |
| `expression_parser` | the primary dispatch at `TK_KW_MATCH` | `mp_position();` | `lv_on_two(FT_MATCHES)` |
| `aggregate_expressions` | `ae_primary`, before the struct literal branch; `ae_address`, the `&name` of a function | `$if (mp_no_brace() != 0) { <not mine> }`; `ov_address_check(rec, line);` | |
| `memory_expressions` | `xr_postfix`: the early-exit test and the chain of branches; `xr_member` after `ae_member_variable` | the early exit gets one more conjunct `lv_on_two(FT_METHODS) == 0`; a first branch `$if (kind == TK_OP_DOT && mc_selects(cur) != 0) { cur <- mc_postfix(cur); }`; `$var: int64 mv <- mc_member_variable(hash, name, len, line); $if (mv != 0) { $ret mv; }` | |
| `statement_extensions` | the dispatch where `TK_KW_SWITCH` is handled; `xs_switch` after the scrutinee type is known | `TK_KW_MATCH` leads to `mp_match()`; `mp_switch_check(tw, line);` | |
| `aggregate_statements` | `aq_operand_check`; `aq_var_init` | `sc_operand(node, line);`; `sn_frame_check(tw, line);` | |
| `declaration_parser` | `pd_fn`, where the record of the definition is resolved | `$var: int64 ov <- ov_declare(rec, hash, name, len, line); $if (ov != 0) { rec <- ov; }` | |
| `aggregate_declarations` | `ad_declaration` (the enum branch after the name and the optional `: T`); `ad_enum_body` first statement; `ad_static_init` first statement | `sn_enum_header(srec);`; `$if (sn_enum_body(srec) != 0) { $ret ...; }`; `$if (sn_static(tw, base) != 0) { $ret ...; }` | |
| `tree_emitter` | first statements of `te_expr` and `te_stmt` after the level-1c hooks | `$if (xj_expr(node) != 0) { $ret 0; }`; `$if (xj_stmt(node) != 0) { $ret 0; }` | |
| `tree_extensions` | `xw_expr`, `xw_stmt` | dispatch of the kinds `ND_SUM_FIRST .. ND_SUM_END - 1` to `xj_expr`/`xj_stmt` | |
| `memory_walker` | the six functions of level 1c that name aggregates | verify that each decision goes through `mt_is_aggregate`; replace any remaining direct `TY_STRUCT` test by it | |
| `levels`, `token_extensions`, `lexer_extensions`, `units_loader` | | section 5 | |

## 8. Ownership of existing files: exact edit lists

| File | Editor | Edit (and nothing else) |
| :--- | :-: | :--- |
| `levels.vtra` | L | `lv_on_two`, the seven feature names and the `F2.nn` mapping |
| `token_extensions.vtra` | L | one keyword entry with a minimum level, the minimum-level column for the existing entries, the names `OP_FATARROW` and `OP_AT` |
| `lexer_extensions.vtra` | L | the scan of `=>` and `@` |
| `units_loader.vtra` | L | the unit-level test (`chg.unitlevel`) |
| `prescan.vtra` | T | the hook of `ps_fn` |
| `aggregate_types.vtra` | T | the line of `ag_prescan` |
| `aggregate_conversions.vtra` | T | the line of `ac_const_primary` |
| `memory_types.vtra` | T | the hook lines of section 6.1 and the `TY_SUM` case of `mt_is_aggregate` |
| `memory_conversions.vtra` | T | five hook lines |
| `expression_parser.vtra` | P | the hooks of `pe_variable`, `pe_call` (two) and the primary dispatch |
| `aggregate_expressions.vtra` | P | the brace guard of `ae_primary` and the line of `ae_address` |
| `memory_expressions.vtra` | P | the conjunct, the branch of `xr_postfix` and the line of `xr_member` |
| `statement_extensions.vtra` | P | the dispatch line and the line of `xs_switch` |
| `aggregate_statements.vtra` | P | the two lines of `aq_operand_check` and `aq_var_init` |
| `declaration_parser.vtra` | P | the line of `pd_fn` |
| `aggregate_declarations.vtra` | P | the three lines of `ad_declaration`, `ad_enum_body`, `ad_static_init` |
| `tree_emitter.vtra` | B | the two hook lines |
| `tree_extensions.vtra` | B | the dispatch |
| `memory_walker.vtra` | B | the verification and any predicate replacement |
| `order.txt`, `messages_extra.table`, `constants.tbl` (structure, shared values and the changed values) | I | Edit 0 (section 9) |
| `../../../tests/bootstrap_compiler/ladder_levels/run.sh`, `selftest.sh`, `FORMAT.md` | I | Edit 0 (section 9) |
| `README.md` (this folder) | I | one row block for the nine new parts, last |
| every other existing file | nobody | not edited |

Cross-role requests: a missing function or constant is asked of its owner by editing section 6 first (append-only). Conflicts between hunks are impossible by construction: each existing file has one editor; each new part has one owner.

## 9. Edit 0 (integrator, first)

1. `order.txt`: the order of section 4.
2. The nine new part files, empty (header only, `# LEVEL L0`, correct `REQUIRES` and `PROVIDES`); `sh tools/amalgam.sh --check` (after regenerating) must pass with the stubs.
3. `constants.tbl`: the four new sections (`sum lexer`, `sum types`, `sum front`, `sum back`) after `section aggregate static end`, the shared values of section 3 (including `SL_RANGE_SUM` in `sum types`) and the five changed values; the unit and every test of levels 0 to 1c must still pass.
4. `messages_extra.table`: append the rows of `../../spec/ladder_messages_d.table` after those of level 1c; run `sh tools/gen_messages.sh` (it writes `MSG_COUNT 224`).
5. `tools/generate_templates.sh` is **not** changed: the level adds no template table.
6. `tests/bootstrap_compiler/ladder_levels`: `run.sh` learns two additions, both inert for every existing case: (a) a key `lang=N` in `CATEGORY` (the level the category's cases are compiled with by default; absent means 1; a `.flags` containing `--lang` still wins); (b) a case file `<name>.same`, a program (compiled with the flags of `<name>.same.flags`, default `--lang 1`) whose output binary must be byte-identical to the binary of `<name>.vtra`, used for the written-out twins of method and overload cases; `selftest.sh` gets one case for each and the wrong-expectation check for each; `FORMAT.md` (append-only) documents both and the categories of section 10; the category directories with their `CATEGORY` files are delivered with this contract.
7. Run the full suite: the unit is unchanged in behaviour (the new hooks are guards).
8. **The unchanged-at-level-two baseline (`lad.d.pin`).** After the compiler accepts `--lang 2` (`LV_MAX` changed, `levels` edited by L, the unit-level test relaxed) and before any feature of level 2 is implemented, the integrator runs the category `level_one_unchanged_at_level_two` over the whole corpus of levels 1a, 1b and 1c: every accepted case must give bytes identical to its `--lang 1` build. The first green run is required before the other implementers start. No `.flags` file is written for any existing case.

At the end (after B's last merge): the integrator updates `../../spec/language_ladder.md` (the level table row for level 2: state; `lev.feat` ids `F2.01` .. `F2.07`; `LV_MAX` 2; the changed text of `lev.units` and the new rows `chg.unitlevel`, `chg.match`, `chg.sum`, `chg.method`, `chg.overload`; the pinned spelling pointers), `../../spec/README.md`, `README.md` of this folder and `../../README.md`.

## 10. Test and corpus ownership

`tests/bootstrap_compiler/ladder_levels/` (harness and self-test exist; the new category directories with their `CATEGORY` files, each with `lang=2`, are delivered with this contract). The case author of a category is never its implementer; the rotation is L to T to P to B to L. Categories (directory names under `cases/`), implementer (`owner=` in `CATEGORY`) and author:

| Category | Features | Implementer | Author | Minimum hand cases | Oracle |
| :--- | :--- | :-: | :-: | :-: | :--- |
| `payload_enums` | F2.01 | T | P | 60 | hand values; level-1c twins that replace the enum by a `$struct` holding the tag and the fields of every variant side by side (read and written with typed pointers) |
| `payload_layout` | F2.01 | T | B | 30 + generated grid | `$sizeof`/`$alignof` and field offsets (addresses read through `as ptr` and `&uint8` arithmetic, the tag read through `&uint32`) against the layout rule computed by `gen/payload_layout.sh` with awk over variant lists drawn from `int8 .. uint64`, `bool`, `ptr`, `&T`, `str`, `Arr`, structs, fieldless enums, nested payload enums, 1 to 255 variants |
| `enum_constructors` | F2.02 | P | L | 40 | hand values; the construction order (side effects in the values written to a buffer) and zero fill of padding; level-1c struct twins |
| `match_statements` | F2.03 | P | T | 120 + generated grid | hand values; `gen/match_grid.sh` writes enums of 1, 2, 3, 16, 255 variants and matches with every arm order, each arm adding a distinct power of two to the exit status, the expected status computed by awk; integer and `bool` matches against level-0 twins written with `$if` chains (output equal, not bytes) |
| `match_exhaustiveness` | F2.04 | P | B | 40 + generated texts | rejects with exact tag, file, line, text; `gen/missing_lists.sh` writes the `match.missing` cases (one to all variants missing, `bool`, integer, a list long enough to be cut at 300 bytes) with the message computed by awk from the declaration |
| `prelude_variants` | F2.05 | P | L | 16 | hand values; both markers, unqualified and qualified spellings, clashes, the three rejections |
| `method_calls` | F2.06 | P | T | 60 | `<name>.same` twins that write the call out (`f(x, a)`, `f(&x)`, `f(*p)`): byte-identical; the rejects of `method.*`; field-first cases; chains; receivers of every head |
| `overloaded_functions` | F2.07 | L | P | 36 + generated grid | `<name>.same` twins with the members renamed to distinct names: byte-identical; `gen/overload_heads.sh` writes sets of 2 to 6 members over the head kinds and a call with each argument type, the chosen member computed by awk from the head table of semantics 5.1; the rejects `overload.*` |
| `unsupported_patterns` | F2.08 | P | B | 12 | rejects with exact tag, file, line, text (guards, or-patterns, ranges, nesting, tuple, struct, slice, binding, constant, string, expression position) |
| `sum_calls` | F2.01 | B | P | 40 | by-value arguments, results through the hidden pointer, arrays and slices of payload enums, trees through `&Tree`, recursion, 7 and 255 parameters with enums, the private copy rule; level-1c struct twins with distinct power-of-two weights per field |
| `sum_static_data` | F2.01 | P | B | 16 | initial contents read back and compared with awk-computed tables; tag-0 and non-zero tags; nested aggregates |
| `byte_templates_sum_types` | all | B | L | 20 | `as` and `objdump` over the worked sequences M1 to M6 (`NAME.asm` assembled by the generator, as `byte_templates_aggregates`) |
| `tokens_level_two` | F2.03, F2.05 | L | T | 20 | `--dump-tokens` goldens (`KW_MATCH`, `OP_FATARROW`, `OP_AT`, `==>`, `<=`, `>=`, `!=` unaffected) at `--lang 2` and with features off, at `--lang 1` unchanged |
| `level_selection_two` | all | L | B | 30 | `--lang 2`, `$lang: 2;`, `$lang: 3;`, the pragma above `--lang`, `--feat` with ids of both series, the unit-level rule (`chg.unitlevel`), the usage text unchanged |
| `level_one_unchanged_at_level_two` | all | I | I | the whole accepted corpus of levels 1a to 1c, plus 60 hand cases | every accepted case compiled with `--lang 2` is byte-identical to its `--lang 1` build; the rejected cases keep their level-1 line except the allow list of semantics section 13 |
| `library_at_level_two` | ports | I | I | 10 | the libraries `mem str hash fmt diag` compiled and exercised at `--lang 2`: same bytes as at `--lang 1` and the library categories' expected outputs |
| `sum_interactions` | all | I | I | 40 | interaction cases across features (a `$static` table of payload enums with function pointers and fieldless enums, `$match` in loops with `$break` and `$continue`, matches inside functions that return enums, method chains over structs and enums, a tree through `&Tree`, `$sizeof` of enums in constants and array lengths, `Arr[E:N]` and slices of enums, `$switch` next to `$match`) |

Per feature at least: one positive case per documented behaviour, one rejected case per diagnostic of `level_two_diagnostics.md` that the feature can raise (exact tag, file, line, text), one boundary case (255 variants, 255 payload fields, a 65536-byte enum local, 4096 arms, a tag at 0 and at the last variant, an `int64` pattern beyond 32 bits, `INT64_MIN`), one interaction case with each neighbouring feature, one hostile case (a 255-variant match with every arm binding, deeply nested payload enums, a long method chain, a set of 6 overloads), and one feature-off case (`--feat` without the feature expecting the level-1 message of section 14 of the semantics). A deliberately wrong expectation must fail the harness (`selftest.sh`). Every generator supports `REGEN_CHECK=1` and computes expected values from awk or shell, never from a compiler.

## 11. Library ports

None. The libraries of `../../lib/` keep their sources; `units_loader` accepts their pragma at a level-2 root (section 5) and the category `library_at_level_two` proves identical bytes. No library is written in level 2 syntax in this level.

## 12. Order of work and handshakes

1. Edit 0 (I) including the baseline of step 8. 2. In parallel: L first lands `levels`, the unit-level rule and the lexical additions (the baseline of step 8 depends on them), then `overload_sets`; T (`sum_types` and the `memory_types` hooks first, then `sum_conversions`, then the `prescan`, `aggregate_types` and `aggregate_conversions` hooks); P (parsers against stub functions returning "not mine"; the node layouts of section 6.4 are fixed): `sum_declarations` and `sum_expressions` first (they unlock the corpus), then `match_patterns`, then `method_calls` after `overload_sets` exists; B (`sum_codegen` and `sum_walker` against hand-built trees, the byte sequences checked with `as`). 3. Handshakes: when `su_layout` and `sc_store` work, P can run its parser tests on typed programs; when the walker handles `ND_SUM_LIT` and `ND_MATCH`, the corpus categories turn green in the order of the feature ids; `payload_layout` needs only T; `method_calls` and `overloaded_functions` need no back end change. 4. First end-to-end targets: `$enum: Shape { Dot, Circle(int64), Rect { int32 w; int32 h; } } $fn:"area"(Shape s) -> int64 { $match: s { Shape::Dot => { $ret 0; }, Shape::Circle(r) => { $ret r * r * 3; }, Shape::Rect { w, h } => { $ret w * h; } } $ret 0; } $fn:"main"() -> int64 { $ret area(Shape::Rect { w: 3, h: 4 }); }` returning 12; an integer `$match` with `_`; a method call `n.double()` equal to `double(n)`; an overload of `f` for `int64` and `&[uint8]`. 5. The level-0 layers, the corpus of levels 1a to 1c and the three generations stay green after every merge.

## 13. Additions announced during the level, append-only

| Owner | Addition |
| :--- | :--- |
| | (none yet) |
