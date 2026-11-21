# Interfaces of language level 1a: the extension points of the bootstrap compiler

This file is the contract that four implementers use **concurrently** to add language level 1a (`../../spec/language_ladder.md`, `../../spec/level_one_a_*.md`). It names the new part files, what each owns, the hook calls the existing parts make into them, the constants reserved in `constants.tbl`, and, for every existing file, the single person who may edit it and exactly what the edit is. Nothing outside the tables below may be edited. The existing contracts (`INTERFACES.md`, `FRONTEND_INTERFACES.md`, `BACKEND_INTERFACES.md`) are not edited by this rung; this file is append-only after it is accepted (additions only, announced here first).

## 1. Rules

| Rule | Statement |
| :--- | :--- |
| `lad.noop` | Every hook is one line (at most three) that calls a function of a new part; the first statement of that function tests the effective level or the feature and returns the "not mine" value at level 0. A level-0 compile therefore executes the old code plus a few early returns and produces byte-identical output and dumps. |
| `lad.forward` | A hook is a call from an existing part to a function of a new part that appears LATER in `order.txt`. The primitive compiler resolves forward calls; `tools/amalgam.sh` checks only that every name in a part's `REQUIRES` is earlier. New parts list in `REQUIRES` the existing parts they call (backward calls); existing parts do not list new parts. This is the only permitted deviation from "a part calls only parts it requires"; it is limited to the hook table of section 7. |
| `lad.style` | New parts follow the style of `README.md` (prefix, one-word locals, at most 6 parameters, functions under 120 lines, constants from `constants.tbl`, header `# LEVEL L0`, no digits or ordinal words in names or comments). Part names are descriptive. |
| `lad.owner` | Each new part has one owner; each existing file has at most one editor for this rung (section 8). An editor changes only the lines listed for the file, as hunks that touch nothing else, so edits of different files never overlap and edits to one file never come from two people. |
| `lad.test` | An implementer closes a feature only with its corpus categories green (`../../../../tests/platform/vdk/compiler/ladder_levels/FORMAT.md`) and the level-0 layers (`tests/platform/vdk/compiler/run.sh`, three-generation chain) still green. |
| `lad.edit0` | Before anyone starts, the integrator performs "Edit 0" (section 9): `order.txt`, the new constants sections, the message rows, empty part files with headers. After it the implementers work in parallel. |

## 2. Roles

| Role | Short | Owns (new parts) | Edits (existing files) |
| :--- | :-: | :--- | :--- |
| Integrator | I | none | `order.txt`, `constants.tbl` (Edit 0 only, then section owners), `messages_extra.table`, `README.md` (one table row block, last) |
| Lexer and units | L | `levels`, `token_extensions`, `lexer_extensions`, `units_loader` | `tokens`, `lexer`, `token_dump`, `token_cursor`, `driver` |
| Types and constants | T | `sized_integers`, `constants_evaluator` | `types`, `attribution`, `prescan` |
| Parser and attribution | P | `expression_extensions`, `statement_extensions`, `declaration_extensions` | `expression_parser`, `statement_parser`, `declaration_parser` |
| Back end | B | `template_extensions`, `codegen_extensions`, `runtime_stubs`, `tree_extensions` | `codegen`, `tree_emitter` |

No other existing file is edited: `state`, `strings`, `syscalls`, `hashing`, `messages` (generated), `diagnostics`, `regions`, `nodes`, `symbols`, `intrinsics`, `emitter`, `templates` (generated), `image`, `driver_check` stay as they are (`driver_check` is a level-0 development driver and does not learn about levels).

## 3. Reserved constants (all are new names; no existing constant changes value)

Every implementer adds constants only in their own new section of `constants.tbl` (created empty by Edit 0 with the headers `ladder lexer`, `ladder types`, `ladder front`, `ladder back`, `ladder driver`, in this order after `section driver end`); the numbers below are fixed here so that all four can use them before the sections are filled.

| Group | Names and values |
| :--- | :--- |
| Keyword and operator token kinds (`token_kinds`, distinct) | `TK_KW_LANG 128, TK_KW_IMPORT 129, TK_KW_EXPORT 130, TK_KW_CONST 131, TK_KW_LOOP 134, TK_KW_FOR 135, TK_KW_SWITCH 136, TK_KW_CASE 137, TK_KW_PANIC 139, TK_KW_ASSERT 140, TK_KW_UNREACHABLE 141, TK_KW_AS 149, TK_KW_IN 150, TK_KW_ALL 151`; `TK_OP_DOTDOT 160, TK_OP_DOTDOTEQ 161, TK_OP_PLUSEQ 166, TK_OP_MINUSEQ 167, TK_OP_STAREQ 168, TK_OP_FLOORDIVEQ 169, TK_OP_PERCENTEQ 170, TK_OP_AMPEQ 171, TK_OP_PIPEEQ 172, TK_OP_CARETEQ 173, TK_OP_SHLEQ 174, TK_OP_SHREQ 175`; `TK_CHAR 180, TK_BYTESTR 181, TK_CSTR 182, TK_PATH 184`; `TK_LADDER_FIRST 128`, `TK_LADDER_END 192`. Numbers 132, 133, 138, 142 to 148, 162 to 165, 176, 183 stay unused for later rungs. |
| Integer suffix codes (bits 24..31 of token word 0) | `SFX_NONE 0, SFX_U8 1, SFX_I8 2, SFX_U16 3, SFX_I16 4, SFX_U32 5, SFX_I32 6, SFX_U64 7, SFX_I64 8, SFX_USIZE 9, SFX_ISIZE 10`; `SFX_SHIFT 24` |
| Type kinds (`type_kinds`) | `TY_INT8 9, TY_INT16 10, TY_INT32 11, TY_UINT16 12, TY_UINT32 13` (`usize`, `isize` resolve to `TY_UINT64`, `TY_INT64`) |
| Symbol kind | `SK_CONST 7`. Word use: `SM_TYPE` declared type word, `SM_ADDR` the value once `SM_SIZE` is 2, `SM_SIZE` evaluation state (0 new, 1 evaluating, 2 done, 3 failed in the lenient pre-scan), `SM_NPARAM` the address of the first token record of the initializer, `SM_NAMELEN`/`SM_NAME` as every record |
| Node kinds (`node_kinds`) | `ND_CAST 40, ND_LOOP 41, ND_FOR 42, ND_FOR_INCLUSIVE 43, ND_SWITCH 44, ND_CASE 45, ND_CASE_LABEL 46, ND_PANIC 47, ND_ASSERT 48, ND_UNREACHABLE 49`; `ND_LADDER_FIRST 40`. Declaration kind `DK_CONST 4` (returned by `pd_next`; the driver ignores it) |
| Narrow kinds (`narrow_kinds`) | `NK_INT8 3, NK_INT16 4, NK_INT32 5, NK_UINT16 6, NK_UINT32 7` |
| Feature ids (bit n of `SL_LV_FEATURES`) | `FT_LEVEL 1, FT_IMPORTS 2, FT_CONSTANTS 3, FT_SIZED 4, FT_CASTS 5, FT_LITERALS 6, FT_ASSIGNOPS 7, FT_INFERENCE 8, FT_LOOPS 9, FT_SWITCH 10, FT_MANYPARAMS 11, FT_TRAPS 12` |
| Limits | `LV_MAX 1`, `MAX_PARAMS_LADDER 255`, `MAX_IMPORT_DEPTH 64`, `MAX_UNITS 4096`, `MAX_ROOTS 16`, `MAX_PATH 1024` |
| Stubs | `STUB_PANIC 0, STUB_UNREACHABLE 1, STUB_COUNT 2` |
| State slots | `SL_LANG` (existing slot 7) is the effective level. Lexer range: `SL_RANGE_LEXER + 64 .. 95` levels and token extensions (`SL_LV_FEATURES`, `SL_LV_SKIP`, `SL_LV_LINE`, `SL_LV_ROOTS`, ...), `+ 96 .. 159` units loader (`SL_UN_*`, including `SL_UN_ACTIVE`, `SL_UN_CURRENT`), `+ 160 .. 223` lexer extensions (`SL_XL_*`, including `SL_XL_PATHMODE`, `SL_XL_PREV`, `SL_XL_PREV2`) and the new base slot `SL_LX_BASE` at `SL_RANGE_LEXER + 20`. Front range: `SL_RANGE_FRONT + 64 .. 95` types (`SL_SZ_*`), `+ 96 .. 127` constants (`SL_CE_*`: `SL_CE_TYPE`, `SL_CE_LENIENT`, `SL_CE_FAIL`), `+ 128 .. 191` parser extensions (`SL_XE_*`, `SL_XS_*`, `SL_XD_*`). Back range: `SL_RANGE_BACK + 128 .. 191` (`SL_XG_*`, `SL_RS_*`: stub chain heads `SL_RS_HEAD + k`, `SL_RS_USED`). Driver range: `SL_RANGE_DRIVER + 16 .. 31` (`SL_DR_ROOTS`, `SL_DR_LANGOPT`). |
| Regions | `RG_SPARE_A`: unit table strings and normalized paths (L). `RG_SPARE_B`: parameter type table, one word per symbol index (T). `RG_TMP`: switch arm chain heads, marked and rewound by `xg_switch_open`/`xg_switch_close` (B). `RG_SPARE_C`, `RG_SPARE_D` unassigned. |
| Messages | the 45 rows of `../../spec/ladder_messages.table` (keys `diag_*`, constants `MSG_*` by the generator) |

## 4. New parts and `order.txt`

Final order (new parts in bold). A new part may call every part above it and, by the hook rule, is called by the existing parts named in section 7.

```text
state strings syscalls hashing messages diagnostics regions **levels** tokens **token_extensions** lexer **lexer_extensions** **units_loader**
token_dump token_cursor nodes symbols **sized_integers** types attribution intrinsics **constants_evaluator** prescan expression_parser
**expression_extensions** statement_parser **statement_extensions** declaration_parser **declaration_extensions** emitter templates
**template_extensions** image codegen **codegen_extensions** **runtime_stubs** tree_emitter **tree_extensions** driver
```

| Part | Prefix | REQUIRES | Owner | Owns |
| :--- | :--- | :--- | :-: | :--- |
| `levels` | `lv_` | `state,strings,messages,diagnostics` | L | effective level, feature mask, pragma probe, the options `--lang`, `--feat`, `--root` |
| `token_extensions` | `xk_` | `state,strings,hashing,levels,tokens` | L | names, spellings and the keyword/suffix tables of the new token kinds |
| `lexer_extensions` | `xl_` | `state,strings,hashing,messages,diagnostics,regions,levels,tokens,token_extensions,lexer` | L | scanners for the new lexemes |
| `units_loader` | `un_` | `state,strings,syscalls,messages,diagnostics,regions,levels,tokens,lexer,lexer_extensions` | L | unit table, path handling, discovery, post-order merge, source-name switching |
| `sized_integers` | `sz_` | `state,strings,messages,diagnostics,regions,levels,symbols` | T | widths, signedness, fit test, conversion and cast rules, parameter type table |
| `constants_evaluator` | `ce_` | `state,strings,messages,diagnostics,levels,token_cursor,symbols,sized_integers,types,attribution` | T | the constant expression evaluator and constant records |
| `expression_extensions` | `xe_` | `state,diagnostics,levels,token_cursor,nodes,symbols,sized_integers,types,attribution,constants_evaluator,expression_parser` | P | cast, new literals, constant references, argument limit |
| `statement_extensions` | `xs_` | `... ,statement_parser` (same list plus `expression_parser`, `expression_extensions`) | P | all new statements |
| `declaration_extensions` | `xd_` | `... ,declaration_parser` (same list plus `statement_parser`, `statement_extensions`) | P | `$const`, `$buf` size, parameter limit and types |
| `template_extensions` | `xt_` | `state,emitter,templates` | B | one function per row of `../../spec/ladder_templates.table` |
| `codegen_extensions` | `xg_` | `state,diagnostics,levels,emitter,templates,template_extensions,codegen` | B | the new hooks of section 6 |
| `runtime_stubs` | `rs_` | `state,emitter,templates,template_extensions,codegen` | B | panic and unreachable stubs, chain resolution at the end |
| `tree_extensions` | `xw_` | `state,levels,symbols,types,nodes,codegen,codegen_extensions,tree_emitter` | B | walker for the new node kinds |

The six-parameter, 120-line and symbol rules apply; the symbol budget of the whole unit stays far below the ceiling (1,558 live symbols today of 32,768).

## 5. Level plumbing (owner L)

| Function | Returns | Notes |
| :--- | :--- | :--- |
| `lv_level()` | effective level | `st_get(SL_LANG)` |
| `lv_on(id)` | 1 when the level is >= 1 and feature bit `id` (`FT_*`) is set | the guard of every hook; constant-time |
| `lv_option(argc, argv, idx)` | number of arguments consumed from idx (0 = not a ladder option) | handles `--lang N`, `--feat LIST`, `--root NAME=DIR`; a bad value ends in `dg_usage()` |
| `lv_probe(src, len)` | the byte offset after the pragma (0 when none) | sets `SL_LANG` (pragma, else the `--lang` value), `SL_LV_SKIP`, `SL_LV_LINE` (lines consumed + 1); applies `lev.effective` and the pragma errors; sets the feature mask |
| `lv_select()` | 0 | after `dr_args`: stores the `--lang` value (default 0) and the default mask `all features` into the slots |
| `lv_roots_find(name, len)` | address of the NUL-terminated directory or 0 | |

Driver edit (L), the whole of it. `dr_args` gains one branch before `dg_usage()` of the unknown-option case: `idx <- idx + lv_option(argc, argv, idx - 1)` style (an option consumed by the ladder is not an error); `dr_run` becomes: after `dr_load`: `lv_probe(src, len)`; if the effective level is 0 the existing lines run unchanged (`td_stream` or `tk_kw_init(); lx_unit(src, len, 0);`); otherwise: dump-tokens: `td_stream(src + skip, len - skip, FD_STDOUT)` with the lexer started at line `SL_LV_LINE` and the base slot preset; compile: `un_load_all(src, len)` replaces the `lx_unit` line (it lexes the root, loads imports, merges and leaves `SL_LX_UFIRST`/`SL_LX_UCOUNT` as `lx_unit` does). Everything after (`cg_init`, `dr_declarations`, dumps, output) is unchanged.

## 6. Contracts of the new parts

### 6.1 Lexer and units (L)

| Function | Notes |
| :--- | :--- |
| `xk_lookup(hash, text, len)` | keyword kind of a lexeme (`$lang`... with the dollar; `as`, `in`), 0 when none or when the level is 0 / the feature off; called at the end of `tk_kw_lookup` |
| `xk_name(kind)`, `xk_spelling(kind)` | name for dumps (`KW_LOOP`, `OP_PLUSEQ`, `CHAR`, `PATH`) and quoted spelling for "expected X" messages (`'$loop'`, `'+='`) for kinds `>= TK_LADDER_FIRST`; `"?"` otherwise |
| `xk_suffix(text, len)` | suffix code of an identifier run, 0 when it is not exactly a suffix; `xk_suffix_name(code)`; `xk_suffix_type(code)` -> type word |
| `xl_begin()` | called at the end of `lx_begin`: sets `SL_LX_BASE` (to `src` unless `SL_UN_ACTIVE`), clears path mode, applies the pragma line for the root |
| `xl_oper(cur)` | cursor after a new operator at cur (`..`, `..=`, the ten compound operators) putting the token with `lx_put`, or 0; called first in `lx_oper` |
| `xl_char(cur)` | cursor after a character literal (token `TK_CHAR`, value = code point) or 0 when cur is not `'`; errors per `lex1.char` |
| `xl_prefixed(cur)` | cursor after `b"..."` or `c"..."` (tokens `TK_BYTESTR`, `TK_CSTR`; decoded bytes in `RG_STR` like `lx_string`) or 0; called in `lx_scan` before the identifier branch |
| `xl_number_tail(cur, val)` | called where `lx_number` would report a malformed trailer: accepts a suffix (stores the code in the scratch token flags, checks the range), else 0 so the level-0 error is raised |
| `xl_escape(p, tl)` | the `\u{...}` escape of plain strings, called from the escape decoder when its level-0 table rejects the byte |
| `xl_path(cur)` | scans the `PATH` token when `SL_XL_PATHMODE` is set; `xl_note(kind)` (from `lx_finish`) maintains the previous two token kinds and sets path mode after `KW_IMPORT OP_COLON` |
| `un_load_all(src, len)` | the loader of `unit.order`/`unit.merge`: the root is already in the source region; opens imports; returns the index of the first token; sets the source name per unit during lexing |
| `un_sync(rec)` | called by the cursor when the current token changes: when its unit differs from `SL_UN_CURRENT` it calls `dg_set_source(un_name(unit))` and updates the slot; a no-op when `SL_UN_ACTIVE` is 0 |
| `un_name(unit)` | NUL-terminated name of a unit (root: `argv[1]`) |

Implementation notes (not interface): the loader lexes every unit twice (discovery without storing tokens, then storing in post-order, compacting away imports, exports and inner end-of-file tokens in place at the end of the token region); token text offsets are relative to `SL_LX_BASE`, the start of the region that holds all units back to back, so `SL_TC_SRC` is that base.

### 6.2 Types and constants (T)

| Function | Notes |
| :--- | :--- |
| `sz_builtin(name, len)` | kind of `int8 int16 int32 uint16 uint32 usize isize` at level >= 1a (usize/isize give `TY_UINT64`/`TY_INT64`), else 0; called by `ty_builtin` after the six level-0 names |
| `sz_reserved(name, len)` | 1 for the seven names at level >= 1a; `ty_is_typename` ORs it in |
| `sz_unsupported_hide(name, len)` | 1 when a name that level 0 reports as `unsupported Language-1 type` is now supported (so `ty_parse` does not report it) |
| `sz_width(kind)`, `sz_signed(kind)`, `sz_is_sized(kind)` | width in bits (8, 16, 32, 64), signedness; `sz_signed` is 1 for `TY_INT8 .. TY_INT64` (the five signed kinds), 0 otherwise |
| `sz_unary_kind(op, ck)` | result kind of `-`/`~` per `typ1.unary` for kinds `>= 9`, else `-1` meaning "use the level-0 rule" |
| `sz_fits(kind, pattern)` | the `const.range` test |
| `sz_check_store(dst, node, line)` | `typ1.convert`; fatal `sized.narrowing` or `sized.literal`; no-op unless `lv_on(FT_SIZED)` and a new kind is involved |
| `sz_cast_ok(dst, src)` | `typ1.cast` |
| `sz_param_set(rec, index, tw)`, `sz_param_get(rec, index)` | parameter types of function records (side table in `RG_SPARE_B` indexed by `sm_index_of(rec)`), written by the pre-scan and read by call checking |
| `ce_register(hash, name, len, tw, firsttok)` | pre-scan: creates the `SK_CONST` record (never fatal; a clash leaves the later declaration to the main pass) |
| `ce_value(rec)` | strict evaluation of a constant record (memoized, cycle detection); value in the return, type in `SL_CE_TYPE` |
| `ce_expr()` | evaluates the constant expression at the cursor, leaves the cursor after it, value returned, `SL_CE_TYPE` set; strict unless `SL_CE_LENIENT` is 1, in which case a failure sets `SL_CE_FAIL` to the message id and returns 0 |
| `ce_size_or_fail()` | for the pre-scan: lenient `ce_expr` for a buffer size, leaves `SL_FE_BUFSZ` as `ps_buf_head` does and returns 1 on success |

### 6.3 Parser and attribution (P)

| Function | Notes |
| :--- | :--- |
| `xe_cast(node)` | applies `{ as type }` to the operand node, returns the final node (`ND_CAST`: type = target, a = operand); called by the expression parser after the unary chain |
| `xe_primary(kind, line)` | node for `TK_CHAR` (`ND_INT`, `TY_LIT`), `TK_BYTESTR`, `TK_CSTR` (`ND_STR`, `TY_PTR`), and an `INT` with a suffix (`ND_INT`, type of the suffix) or 0 when the kind is not handled |
| `xe_name(rec, line)` | node for a plain use of a name whose record is `SK_CONST` (`ND_INT`, declared type, value from `ce_value`), 0 otherwise |
| `xe_arg_limit()` | the argument limit (6 at level 0, 255 otherwise) used in `pe_args`; `xe_arg_message()` its message id |
| `xs_stmt(kind)` | node of a statement that starts with a new keyword (`$loop $for $switch $panic $assert $unreachable`, also the declaration keywords inside a body and `$case`), or 0 when kind is not one; called first in `pt_stmt` |
| `xs_var(line)` | the inferred `$var: x <- e;` form, called from `pt_var` after the colon when the form is `IDENT <-`; returns a node or 0 |
| `xs_assign_op_form()` | 1 or 2 when the tokens are `IDENT assop` or `IDENT . IDENT assop`, else 0; called in `pt_assign_form`; `xs_assign_op(form, rec, line)` builds the `ND_ASSIGN`/`ND_FIELDSET` with the synthesized binary node; called from `pt_ident` |
| `xs_loop_depth_enter(line)` | the shared loop-depth check used by `$loop` and `$for` (message as `pt_while`) |
| `xd_next(kind)` | called by `pd_next` for kinds it does not know: `$const` (parses, evaluates, defines) returns `DK_CONST`, else 0 |
| `xd_param_limit()` | 6 or 255 for `pd_params`; also used with `xd_param_message()` |
| `xd_buf_size()` | for `pd_buf`: the size from a constant expression at level >= 1a (cursor after it) |
| `xd_param_types(rec, count, tw)` | records a parameter type with `sz_param_set` during `pd_params` |

New node operand layout (the tables of `FRONTEND_INTERFACES.md` section 3 continue): `ND_CAST` type target, a operand. `ND_LOOP` b block. `ND_FOR`/`ND_FOR_INCLUSIVE` type loop variable type, a start expression, b end expression, c body block, d slot of the variable (the hidden end slot is `d + 1`). `ND_SWITCH` a scrutinee, b first `ND_CASE`, c else block or 0, d number of arms. `ND_CASE` a first `ND_CASE_LABEL`, b body block, next arm via `NF_NEXT`. `ND_CASE_LABEL` a low value, b high value (equal for a single label), c 1 when comparisons are signed, next label via `NF_NEXT`. `ND_PANIC` a message expression. `ND_ASSERT` a condition, b message expression. `ND_UNREACHABLE` none. `ND_CALL` unchanged (argument count may exceed 6). `ND_FUNCTION` `NF_D` counts all slots including the hidden `$for` slots.

### 6.4 Back end (B)

Hooks (all return 0; `xg_` unless stated). The byte sequences are the rows named in `ladder_templates.table`.

| Hook | When | Effect |
| :--- | :--- | :--- |
| `xg_narrow(kind)` | called from `cg_narrow` for `kind >= NK_INT8` | the `narrow_*` row of the kind |
| `xg_param(index, kind)` | called from `cg_fn_param` for `index >= 6` | `load_stack_param` then spill to slot `index`, then the usual narrowing |
| `xg_loop_open()`, `xg_loop_close()` | `$loop` | loop frame on the existing loop stack: head here, break chain; close = `loop_back_jump` to the head, then the chain lands; counts toward `LOOP_MAX` |
| `xg_for_open()`, `xg_for_test()`, `xg_for_next()`, `xg_for_last()`, `xg_for_close()` | `$for` (section 7 of the semantics) | loop frame with a continue chain; `test` = `test rax,rax` + `je` to the exit chain; `next` lands the continue chain; `last` = `test rax,rax` + `jne` to the exit chain; `close` = `loop_back_jump` to the head, exit and break chains land |
| `xg_switch_open(narms, signed)`, `xg_switch_label(arm, lo, hi)`, `xg_switch_dispatch_end()`, `xg_switch_arm(arm)`, `xg_switch_arm_end()`, `xg_switch_else()`, `xg_switch_close()` | `$switch` | as semantics section 7: chain heads per arm in `RG_TMP`; compare shapes per row names `cmp_rax_imm32`, `mov_rcx_imm64`, `cmp_rax_rcx`, `je_rel32`, `jl_rel32`, `jle_rel32`, `jb_rel32`, `jbe_rel32`; an arm's end `jmp` goes to the end chain |
| `xg_panic()`, `xg_unreachable()` | the statements | `panic_jump` to the stub: `rs_use(STUB_PANIC)` / `rs_use(STUB_UNREACHABLE)` returns the site chained |
| `xg_assert_open()`, `xg_assert_close()` | `$assert` | `assert_skip` then (after the message and `xg_panic`) the skip lands |
| `xg_call_open(nargs)`, `xg_call_stack_arg(index)`, `xg_call(label, nargs)` | calls with `nargs > 6` | area of `8*(s+pad)` bytes (`stack_area_open`), stores `store_stack_arg` at `8*(index-7) + 8*(pushed register arguments pending)`, then the pops of the register arguments, the call, `stack_area_close` |
| `xg_continue()`, `xg_break()` | called by `cg_continue`/`cg_break` before their own code when the innermost loop frame is a `$for` (continue chain exists): returns 1 when it handled the jump | |
| `rs_use(stub)` | | threads a pending `rel32` site into the stub's chain (head in `SL_RS_HEAD + stub`); `rs_emit_all()` at the start of `cg_finish` appends the referenced stubs in order panic, unreachable, resolves the chains with `em_chain_resolve`, nothing when none is referenced |

Walker (`xw_`): `xw_stmt(node)` handles the statement kinds `ND_LOOP .. ND_UNREACHABLE` and returns 1 when it handled the node, else 0; `xw_expr(node)` handles `ND_CAST` (operand, then `cg_narrow(te_narrow(target))` for narrowing targets); `xw_call_args(node)` replaces `te_args`/`te_call` when the argument count exceeds 6; `xw_params(fn)` is the loop of `te_function` for parameters beyond the sixth. `te_narrow` maps the five new type kinds to the five new `NK_*` kinds.

Constraints for B: a level-0 program must not reach any `xg_`/`xw_` function; `LABEL_MAX` and the function-label limit stay as they are (stubs use chains, not labels); no hook changes the temporaries count (`cg_depth`) except `xg_call_open` as stated in the semantics; every function is checked against the tables with `as` in the back end tests.

## 7. Hook table: calls from existing parts into new parts

| File | Place | Hook line (summary) | Guard |
| :--- | :--- | :--- | :--- |
| `tokens` | end of `tk_kw_lookup` | `$ret xk_lookup(hash, text, len);` instead of `$ret 0;` | level 0 returns 0 |
| `tokens` | `tk_name` | for `kind >= TK_LADDER_FIRST` and `kind < TK_LADDER_END` return `xk_name(kind)` before the range check | |
| `lexer` | end of `lx_begin` | `xl_begin();` | |
| `lexer` | the offset computations `cur - st_get(SL_LX_SRC)` in `lx_ident`, `lx_dollar`, numbers, strings | use `st_get(SL_LX_BASE)` (equal to `SL_LX_SRC` at level 0 and for the root unit) | identical value at level 0 |
| `lexer` | `lx_scan` | before the identifier branch: `nxt <- xl_prefixed(cur)`; path mode: `xl_path(cur)` first when `SL_XL_PATHMODE` | 0 returns |
| `lexer` | `lx_oper` start; fallthrough for `'` | `xl_oper(cur)`, `xl_char(cur)` | |
| `lexer` | `lx_number` malformed trailer | `xl_number_tail(cur, val)` before the error | |
| `lexer` | the escape decoder default arm | `xl_escape(p, tl)` before the invalid-escape error | |
| `lexer` | `lx_finish` | `xl_note(kind)` for real tokens | |
| `token_dump` | `td_token` | new kinds: `CHAR`, `BYTESTR`, `CSTR`, `PATH` lines and the suffix on `INT` through `xk_*` | kinds below 96 unchanged |
| `token_cursor` | `tc_init`, `tc_next`, `tc_reset` | `un_sync(cur)`; `tc_init` takes `SL_TC_SRC` from `SL_LX_BASE`; `tc_spelling` for new kinds returns `xk_spelling(kind)` | |
| `types` | `ty_builtin`, `ty_is_typename`, `ty_unsupported`, `ty_parse` | `sz_builtin`, `sz_reserved`, `sz_unsupported_hide` | |
| `attribution` | `at_unary`, `at_signed`, `at_shift_arith` | `sz_unary_kind`, `sz_signed` in the decisions | identical for level-0 kinds |
| `prescan` | pass 0, pass 1, `ps_params`/`ps_fn` | `ce_register` for `$const` at depth 0, `ce_size_or_fail` for buffer sizes, `sz_param_set`, the parameter limit through `xd_param_limit` | |
| `expression_parser` | `pe_unary` result, `pe_primary`, `pe_variable`, `pe_args` | `xe_cast`, `xe_primary`, `xe_name`, `xe_arg_limit` | |
| `statement_parser` | `pt_stmt` first branch, `pt_var`, `pt_assign_form`, `pt_ident`, `pt_other` | `xs_stmt`, `xs_var`, `xs_assign_op_form`, `xs_assign_op`; `pt_other` adds the new declaration keywords to its message | |
| `declaration_parser` | `pd_next` fallthrough, `pd_params`, `pd_buf`, `pd_fn_record` | `xd_next`, `xd_param_limit`, `xd_buf_size`, `xd_param_types` | |
| `codegen` | `cg_narrow`, `cg_fn_param`, `cg_pop_args` limit, `cg_break`, `cg_continue`, `cg_finish` | `xg_narrow`, `xg_param`, limit 255 when the level is >= 1a, `xg_break`/`xg_continue`, `rs_emit_all` | |
| `tree_emitter` | `te_narrow`, `te_stmt` end, `te_expr` default, `te_call`, `te_function` parameter loop | `xw_*` as above | |
| `driver` | `dr_args`, `dr_run` | section 5 | |

## 8. Ownership of existing files: exact edit lists

| File | Editor | Edit (and nothing else) |
| :--- | :-: | :--- |
| `tokens.vtra` | L | the two hooks of section 7 |
| `lexer.vtra` | L | the hooks of section 7 (about 9 lines) and the `SL_LX_BASE` replacements |
| `token_dump.vtra` | L | the hook in `td_token` |
| `token_cursor.vtra` | L | `un_sync` calls in the three functions, `SL_TC_SRC` source, spelling hook |
| `driver.vtra` | L | section 5 |
| `types.vtra` | T | four one-line hooks |
| `attribution.vtra` | T | the three decision functions |
| `prescan.vtra` | T | registration of constants and buffer sizes, parameter types and limit |
| `expression_parser.vtra` | P | the four hooks |
| `statement_parser.vtra` | P | the hooks in `pt_stmt`, `pt_var`, `pt_assign_form`, `pt_ident`, `pt_other` |
| `declaration_parser.vtra` | P | the hooks in `pd_next`, `pd_params`, `pd_buf` |
| `codegen.vtra` | B | the six hooks; `cg_pop_args` limit |
| `tree_emitter.vtra` | B | the hooks listed |
| `order.txt`, `messages_extra.table`, `constants.tbl` (structure) | I | Edit 0; afterwards `constants.tbl` is edited only inside the five ladder sections by their owners (L: `ladder lexer`, `ladder driver`; T: `ladder types`; P: `ladder front`; B: `ladder back`); constants shared across roles (token kinds, node kinds, type kinds, narrow kinds, `SK_CONST`, `DK_CONST`, feature ids, limits) are all written by I in Edit 0 from section 3 |
| every other existing file | nobody | not edited |

Cross-role requests: a missing function or constant is asked of its owner by editing section 6 first (append-only). Conflicts between hunks are impossible by construction: each existing file has one editor; each new part has one owner.

## 9. Edit 0 (integrator, first)

1. `order.txt`: the order of section 4.
2. The thirteen new part files, empty (header only, `# LEVEL L0`, correct `REQUIRES` and `PROVIDES`); `sh tools/amalgam.sh --check` (after regenerating) must pass with the stubs.
3. `constants.tbl`: all constants of section 3 whose values are fixed there, in the section headed for their owner.
4. `messages_extra.table`: append the rows of `../../spec/ladder_messages.table`; run `sh tools/gen_messages.sh`.
5. Run the full suite: the unit is unchanged in behaviour.

## 10. Test and corpus ownership

`tests/platform/vdk/compiler/ladder_levels/` (skeleton, harness and its self-test: already delivered). Categories (directory names) and owners: `level`, `imports` (L); `constants`, `sized`, `casts` (T); `literals` (L), `assignops`, `inference`, `loops`, `switch`, `traps` (P); `manyparams` (B); `byte_templates`, `level_zero_twins` (B). A case author is never the author of the feature's implementation (each owner writes the categories of the previous role in the order L to T to P to B to L). The minimum counts and oracles are in the `FORMAT.md` of the corpus.

## 11. Order of work and handshakes

1. Edit 0 (I). 2. In parallel: L (levels, token and lexer extensions, driver), T (sized integers, evaluator; types, attribution, prescan hooks), P (parsers against stub functions returning "not mine"), B (templates, stubs, hooks; unit tests with hook scripts). 3. Handshake when `levels` and `lexer_extensions` can scan the new tokens (P can then run its parser tests with `--dump-tokens`). 4. `units_loader` and the driver edit (L) last; imports are tested separately from the rest. 5. Per feature, the corpus category turns green in the order of the feature ids; the level-0 layers and the three generations stay green after every merge.

## 12. Additions announced by the types and constants owner (T), append-only

| Function | Notes |
| :--- | :--- |
| `ty_parse_cast()` (`types`) | the type after `as`: as `ty_parse`, except that a `<` after the type name is the relational operator that follows the cast, not a generic type argument. `x as uint16 < y` is rejected by `ty_parse` ("unsupported Language-1 construct: generic type arguments"); the cast parser must call this function instead (the evaluator of `$const` does). |
| `ce_declare(rec)` | main pass of a `$const`: the cursor stands on the first token of the initializer of the declaration that owns `rec`; evaluates it strictly (unless a use before the declaration did), checks the range, memoizes, leaves the cursor after the initializer, returns the value. `ce_value(rec)` alone does not move the cursor. |
| `ce_register(hash, name, len, tw, firsttok)` | returns the new record or 0 (type not an integer or bool, name is a type name or taken); `ce_owner(rec, firsttok)` tells the declaration that owns a pre-scan record from a second declaration of the same name; `ce_check_type(tw, line)` is the fatal `const.type` at the type name. |
| `ce_yield(hash, name, len)` | pre-scan: a function or buffer declared before a constant of the same name takes the name; the later constant is made invisible, so the main pass reports `name is already declared` at the later declaration. |
| `sz_check_store(dst, node, line)`, `sz_check_param(rec, index, node, line)` | the conversion checks of store sites and call arguments (`line` = line of the first token of the converted expression, known to the caller); no-ops unless the sized feature is on and a new kind is involved. |
| `sz_arith(op, l, r, sgn, arith)`, `sz_extend(kind, val)`, `sz_fits(kind, pattern)`, `sz_is_int(kind)`, `sz_const_type_ok(kind)`, `sz_suffix_type(code)` | the shared operator semantics, canonical narrowing and kind predicates (usable by every owner). |
| `sz_param_note/commit/set/get`, `sz_reset` | the parameter type table; `sz_param_set` is only needed for a function the pre-scan could not read. |
