# Interfaces of language level 3: the extension points of the bootstrap compiler for the intrinsics

This file is the contract between the roles that add language level 3 (`../../spec/level_three_grammar.md`, `level_three_semantics.md`, `level_three_diagnostics.md`, `ladder_owner_decisions_e.md`) on top of levels 1a, 1b, 1c and 2 (`LADDER_INTERFACES.md` to `LADDER_INTERFACES_D.md`, which stay valid; this file never repeats them). The rung is small, so one person plays every role in sequence (lexer and levels L, types T, parser P, back end B, integrator I); the table of section 2 still names the single role that may edit each existing file, and the hooks of section 6 are the only edits made to existing files. Append-only after acceptance.

## 1. Rules

The rules `lad.noop`, `lad.forward`, `lad.style`, `lad.owner`, `lad.test`, `lad.edit0` (`LADDER_INTERFACES.md` section 1), `lad.b.guard`, `lad.b.onefile`, `lad.b.nolevel0`, `lad.b.fixed`, `lad.c.prefix`, `lad.c.shape` and `lad.d.level` (with "level 3" and `lv_on_three(id)`) apply unchanged, plus:

| Rule | Statement |
| :--- | :--- |
| `lad.e.prefix` | The prefixes of the new parts are `xi_ xn_ xf_ xh_`; none is used by an existing part (checked by `tools/amalgam.sh`). Constants are the names of section 3. |
| `lad.e.level` | Every hook of this level tests its feature through `lv_on_three(id)` (or `xi_any()`, which is the same test for the union of the seven features) as its first statement and answers "not mine" when it is 0. With `--lang 2` and below, and with `--lang 3` and the feature absent from `--feat`, no hook ever acts. |
| `lad.e.templates` | No row of an earlier template table is edited. The new rows are `spec/ladder_templates_e.table` (generated into `intrinsic_templates`); every sequence of the level is a composition of those rows and rows of the primitive table. No runtime stub, no fix-up kind and no region is added. |
| `lad.e.mask` | The feature mask is a 64 bit word; ids 32 and up exist only at level 3. `LV_MAX` becomes 3, `LV_ALL_FEATURES` 549755813886 (bits 1..38), `XK_COUNT` 21, `XK_TABLE_BYTES` 672, `MSG_COUNT` 226. |
| `lad.e.pin` | No program of levels 1 and 2 is pinned, rewritten or given a `.flags` file because of this level; the proof is the baseline `ladder_levels/unchanged_three.sh` (every case of a category below level 3 compiles to the same bytes at its own level and at `--lang 3`) and the fixed point of `build_chain.sh`. A case whose program defines a function named like an intrinsic is the only permitted exception (listed in `cases/level_two_unchanged_at_level_three/allow.list`). |

## 2. Roles and who edits what

| Role | Short | Owns (new parts) | Edits (existing files) |
| :--- | :-: | :--- | :--- |
| Lexer and levels | L | none | `levels` (`lv_on_three`, the series `F3.nn`, the names), `token_extensions` (the keyword), `units_loader` (the `$std` line) |
| Types, parser | T, P | `intrinsic_expressions` (`xi_`) | `expression_parser` (two lines), `expression_extensions` (three lines), `memory_expressions` (one line), `declaration_parser` (one line), `aggregate_conversions` (one line) |
| Back end | B | `intrinsic_codegen` (`xf_`), `intrinsic_walker` (`xh_`) | `tree_emitter` (two lines) |
| Integrator | I | `intrinsic_templates` (`xn_`, generated) | `order.txt`, `constants.tbl` (new section `intrinsics`, the five changed values), `messages_extra.table`, `tools/generate_templates.sh` (the fifth table), the harness files, the docs |

## 3. Reserved constants

`constants.tbl` section `intrinsics` (after `sum back`): token kind `TK_KW_SYS_CALL 145`; feature ids `FT_SYSCALLFORM 32 FT_ATOMICS 33 FT_CPUOPS 34 FT_NARROWMEMORY 35 FT_NARROWADDRESS 36 FT_STDROOT 37 FT_ARRAYARGUMENTS 38` and `XI_FEATURE_MASK` (their bits); node kinds `ND_RAWSYS 96 ND_ATOMIC 97 ND_CPUOP 98 ND_NMEM 99` with `ND_INTR_FIRST 96`, `ND_INTR_END 112` (the sum walker owns 80..95); operation codes `AO_*` (atomic), `AORD_*` (orderings), `CO_*` (processor), `NM_*` (narrow memory); limits `RAWSYS_ARGS_MAX 7`, `XH_BITS_BYTES 8192`, `XH_SLOT_MASK 65535`; state slots `SL_RANGE_INTR SL_RANGE_SPARE + 512` with `SL_XI_FIRST + 0`, `SL_XF_FIRST + 32`, `SL_XH_FIRST + 64` (the slots `SL_XI_OP`, `SL_XI_WIDTH`, `SL_XI_ORDER`, `SL_XH_DIRTY`). Messages: the two rows of `spec/ladder_messages_e.table` (`MSG_INTRINSIC_OPERAND 225`, `MSG_RAWSYS_ARITY 226`).

## 4. New parts and `order.txt`

| Part | Prefix | After | Owns |
| :--- | :--- | :--- | :--- |
| `intrinsic_expressions` | `xi_` | `sum_declarations` | the name recognition and parse of the intrinsics, the `$sys_call` form, the operand check, the reserved-name test, the mark set of narrow locals, the array literal to slice argument conversion |
| `intrinsic_templates` | `xn_` | `aggregate_templates` | generated: one function per row of `ladder_templates_e.table` (45 rows) |
| `intrinsic_codegen` | `xf_` | `sum_codegen` | the instruction sequences of section 7 of the semantics |
| `intrinsic_walker` | `xh_` | `sum_walker` | the walker of the four node kinds and the canonical re-read of marked locals |

## 5. Level plumbing (L)

`levels` gains `lv_on_three(id)` (level at least 3 and bit `id`), seven names in the table of `lv_feature_id` (loop bound 38) and the mapping of `F3.01` .. `F3.07` to the ids 32 .. 38 (`F3.00`, `F3.08` and every other `F3.nn` map to 0). `lv_select`, `lv_option` and `lv_probe` are unchanged (`LV_MAX` is 3, so `--lang 3` and `$lang: 3;` are accepted and `$lang: 4;` is `lang.unavailable`); the shifts of `lv_feat_list` and `lv_on` already work on a 64 bit word. `token_extensions` gets the keyword `$sys_call` (entry 20, minimum level 3, feature `FT_SYSCALLFORM`; `xk_lookup` tests it with `lv_on_three`) and its dump name and spelling. `units_loader` changes the one test of `un_root_path`: `$std` is an unsupported form unless `lv_on_three(FT_STDROOT)` holds, in which case the name `std` is looked up among the roots like any other.

## 6. The hooks (the only edits of existing files)

| File | Function | Edit |
| :--- | :--- | :--- |
| `expression_extensions` | `xe_primary` | `$if (kind == TK_KW_SYS_CALL) { $ret xi_primary(kind, line); }` after the `$sizeof`/`$alignof`/`$slice` line |
| `expression_parser` | `pe_call` | after the memory intrinsic test: `node <- xi_call(hash, name, len, line); $if (node != 0) { $ret node; }` |
| `expression_parser` | `pe_addr_of` | before the node is built: `xi_note_address(rec);` |
| `memory_expressions` | `xr_address` | the narrow test becomes `xr_narrow(tk) != 0 && xi_narrow_address(child) == 0` |
| `declaration_parser` | `pd_fn_name_ok` | the intrinsic name test also asks `xi_reserved(name, len)` |
| `aggregate_conversions` | `ac_param` | before `ac_store`: `$if (xi_array_argument(tw, node, line) != 0) { $ret 1; }` |
| `tree_emitter` | `te_expr` | after `xj_expr`: `$if (xh_expr(node) != 0) { $ret 0; }` |
| `tree_emitter` | `te_function` | after `cg_fn_end`: `xh_function_done();` |

## 7. Contracts of the new parts

`intrinsic_expressions`: `xi_any()`; `xi_kind(name, len)` (1 atomic, 2 processor, 3 narrow memory, 0 none; leaves the codes in `SL_XI_OP`, `SL_XI_WIDTH`, `SL_XI_ORDER`); `xi_reserved(name, len)`; `xi_call(hash, name, len, line)` (node or 0, the argument list parsed with `pe_args`, operands checked, arity checked at the token after the parenthesis); `xi_primary(kind, line)` and `xi_sys_call(line)` (the keyword consumed, one to seven operands, node `ND_RAWSYS`, type int64); `xi_mark(slot)`, `xi_marked(slot)`, `xi_clear_marks()` (the mark set in the buffer `xi_bits`); `xi_note_address(rec)`, `xi_narrow_address(child)`; `xi_array_argument(tw, node, line)` (turns the node into `ND_SLICE_MAKE` over a copy of the finished literal). Result types: `uint8`..`uint64` for atomics, `void` for stores, `bool` for `compare_exchange_ok`, `uint8`..`int32` for the narrow loads, `uint64` for `cpu_rdtsc`.

`intrinsic_codegen`: `xf_system_call(count)` (pops, `syscall`; the temporary count is adjusted), `xf_load`, `xf_extend`, `xf_pointer`, `xf_store`, `xf_exchange`, `xf_fetch_add`, `xf_fetch_logic`, `xf_compare_exchange`, `xf_narrow_load`, `xf_narrow_store`, `xf_cpu`; they emit rows only. `intrinsic_walker`: `xh_expr(node)` (1 when emitted), `xh_function_done()`, `xh_atomic`, `xh_narrow`, `xh_local`.

## 8. Template rows

`spec/ladder_templates_e.table`: columns as `ladder_templates_c.table`; no hole; the text column assembles with GNU as when the whole text is fed with `;` as statement separator (the loop rows contain the label `again:`). The generator (`tools/generate_templates.sh --intrinsic-out/--intrinsic-stdout/--intrinsic-table`) writes `intrinsic_templates.vtra`; `--check` covers it.

## 9. Tests

Layer `ladder_intrinsics` (`tests/platform/vdk/compiler/ladder_intrinsics/`): rows against GNU as, the generator's tamper tests, a real process test for every system call and atomic claim (`clock_gettime` against `date`, `getrandom`, a futex wake and wait pair, threads made by `clone` hammering every atomic width), and its `selftest.sh`. The corpus `ladder_levels/cases/` gains the categories listed in `ladder_levels/FORMAT.md` section 11 (all `lang=3`); `ladder_levels/unchanged_three.sh` is the baseline of `lad.e.pin`. The layers `frontend`, `ladder_memory_front` and `ladder_sum_front` list `intrinsic_expressions` among their parts; the interpreter's `frontend_order.txt` lists it too (its back end needs no stub: the front end part has no back end call).

## 10. Additions made while the rung was built

Edits to the tests of earlier levels that the new top level made necessary (nothing else of those tests changed):

| File | Edit | Reason |
| :--- | :--- | :--- |
| `tests/platform/vdk/compiler/ladder_options/run.sh`, `selftest.sh` | the "next unavailable level" is 4: `--lang 4`, `$lang: 4;`; `--feat F4.01` is the unknown family; `F3.00` and `F3.08` are usage errors, `F3.01` .. `F3.07` and the seven names are accepted | `LV_MAX` is 3 and the third series exists |
| `ladder_levels/cases/level/reject_pragma_level_not_available`, `level_selection_two/reject_pragma_*_is_not_available*` | `$lang: 4;` (the two cases of level_selection_two are renamed `..._four_...`) | the same |
| `tests/platform/vdk/compiler/frontend/run.sh`, `ladder_memory_front/run.sh` | `intrinsic_expressions` is listed after `sum_declarations` in the part lists | the hooks of the expression parser call into it (the part has no back end call, so no stub is needed) |
| `platform/vvm/interpreter/frontend_order.txt` | `intrinsic_expressions` is listed | the same; the interpreter compiles level 0 programs, where every hook answers "not mine" |
| `tests/tools/compiler_requests.table` | a fourth field `resolved: <feature id>` on the rows this level provides | the queue of requests |

The program of a case that now compiles differently at `--lang 3` (a unit pragma that no longer exceeds the root, `$std` as a root name, `&x` of a narrow local) is listed in `cases/level_two_unchanged_at_level_three/allow.list`.
