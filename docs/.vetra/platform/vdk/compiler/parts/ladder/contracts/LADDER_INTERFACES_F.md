# Interfaces of language level 4: the extension points of the bootstrap compiler for constant time and secrets

The contract of the roles that add language level 4 (`../../spec/level_four_grammar.md`, `level_four_semantics.md`, `level_four_diagnostics.md`, `ladder_owner_decisions_f.md`) on top of levels 1 to 3 (`LADDER_INTERFACES.md` to `LADDER_INTERFACES_E.md`, which stay valid; this file never repeats them). One person plays every role in sequence, as at level 3. Append-only after acceptance.

## 1. Rules

The rules `lad.noop`, `lad.forward`, `lad.style`, `lad.owner`, `lad.test`, `lad.edit0`, `lad.b.guard`, `lad.b.onefile`, `lad.b.nolevel0`, `lad.b.fixed`, `lad.c.prefix`, `lad.c.shape`, `lad.d.level` (with "level 4") and `lad.e.mask` apply unchanged, plus:

| Rule | Statement |
| :--- | :--- |
| `lad.f.prefix` | The new parts use the prefixes `sk_` (check), `cw_` (walker) and `cn_` (generated templates); the front end functions of this level are `xi_` functions of `intrinsic_expressions` (OF-13). |
| `lad.f.level` | Every hook tests its feature through `lv_on_four(id)` (or `xi_secret_any()`, the same test for the union of the three features) as its first statement; the lexer produces the three keywords only through `xk_lookup` at level 4 with `secrets` on. With `--lang 3` and below, and with a feature absent from `--feat`, no hook ever acts. |
| `lad.f.templates` | No row of an earlier table is edited. `spec/ladder_templates_f.table` is generated into `secret_templates` (8 rows, no hole); every sequence of the level is a composition of those rows and of rows of the primitive table; every row is straight line code (no jump, call, return or conditional move). |
| `lad.f.noemit` | The check (`sk_function`) reads the tree and emits nothing; it runs only when the program used a construct of this level. A program of levels 0 to 3 is compiled byte for byte as before. |
| `lad.f.pin` | The proof is the baseline `tests/platform/vdk/compiler/ladder_secrets/unchanged_four.sh` (every case of the categories below level 4 of `ladder_levels/cases` compiles to the same bytes at its own level and at `--lang 4`, list of allowed differences `allow_four.list`) and the fixed point of `build_chain.sh`. |

## 2. Roles and who edits what

| Role | Owns (new parts) | Edits (existing files) |
| :--- | :--- | :--- |
| Lexer and levels | none | `levels` (`lv_on_four`, the series `F4.nn`, three names, loop bound 41), `token_extensions` (three keywords, entries 21 to 23, minimum level 4, feature `FT_SECRETS`) |
| Types, parser | none (the functions live in `intrinsic_expressions`, prefix `xi_`) | `expression_parser` (`pe_call`, the field node), `expression_extensions` (`xe_primary`), `statement_parser` (`pt_var`), `statement_extensions` (the compound field assignment), `declaration_parser` (`pd_next`, `pd_params`, `pd_struct`, `pd_fn`, `pd_fn_name_ok`), `prescan` (inline, see section 6) |
| Back end | `secret_walker` (`cw_`), `secret_check` (`sk_`) | `tree_emitter` (two lines) |
| Integrator | `secret_templates` (`cn_`, generated) | `order.txt`, `constants.tbl` (section `secrets`, the four changed values), `messages_extra.table`, `tools/generate_templates.sh` (the sixth table), `tools/amalgam.sh` (level label `L4`), the docs |

## 3. Reserved constants

`constants.tbl` section `secrets`: token kinds `TK_KW_SECRET 146`, `TK_KW_CONST_TIME 147`, `TK_KW_DECLASSIFY 148`; feature ids `FT_SECRETS 39`, `FT_CTINTRINSICS 40`, `FT_SECUREZERO 41` and `SQ_FEATURE_MASK`; node kinds `ND_CTOP 112`, `ND_SECZERO 113`, `ND_BARRIER 114`, `ND_DECLASS 115` with `ND_SECRET_FIRST 112`, `ND_SECRET_END 128`; operations `CT_SELECT CT_EQ CT_LT CT_NONZERO`; symbol flags `SYF_CONST_TIME`, `SYF_SECRET`; limits `SQ_BITS_BYTES`, `SQ_SLOT_MASK`, `SQ_PASS_MAX`; state slots `SL_RANGE_SECRET SL_RANGE_SPARE + 768` (`SL_SQ_SEEN`, `SL_SQ_PENDING`, `SL_SQ_PRESCAN`, `SL_SQ_DIRTY`, `SL_SK_CHANGED`, `SL_SK_REPORT`). Changed values: `LV_MAX 4`, `LV_ALL_FEATURES 4398046511102`, `XK_COUNT 24`, `XK_TABLE_BYTES 768`, `MSG_COUNT 235` (nine rows of `spec/ladder_messages_f.table`).

## 4. New parts and `order.txt`

| Part | Prefix | After | Owns |
| :--- | :--- | :--- | :--- |
| `secret_check` | `sk_` | `intrinsic_expressions` | the taint pass: `sk_function(fn)`, `sk_expr`, `sk_stmt` and their helpers |
| `secret_templates` | `cn_` | `intrinsic_templates` | generated: one function per row of `ladder_templates_f.table` |
| `secret_walker` | `cw_` | `intrinsic_walker` | the walker of the four node kinds and the instruction sequences |

The front end of the level (the qualifier, the attribute, `$declassify`, the intrinsic names and nodes, the bit set of secret slots) is in `intrinsic_expressions` as `xi_secret_*`, `xi_qual`, `xi_mark_record`, `xi_field_mark`, `xi_field_node`, `xi_attribute`, `xi_fn_declared`, `xi_ct_*`, `xi_wide*`, `xi_declassify` (OF-13).

## 5. Level plumbing

`levels` gains `lv_on_four(id)`, three names in `lv_feature_id` (loop bound 41) and `F4.01` .. `F4.03` for the ids 39 .. 41. `token_extensions` gets the keywords `$secret`, `$const_time`, `$declassify` (`xk_lookup` tests them with `lv_on_four`). `LV_MAX` is 4.

## 6. The hooks (the only edits of existing files)

| File | Function | Edit |
| :--- | :--- | :--- |
| `expression_extensions` | `xe_primary` | `$if (kind == TK_KW_DECLASSIFY) { $ret xi_declassify(kind, line); }` |
| `expression_parser` | `pe_call` | after the `xi_call` test: `node <- xi_ct_call(hash, name, len, line);` and the same return |
| `expression_parser`, `statement_extensions` | `pe_field`, `xs_assign_op` | the `ND_FIELD` node goes through `xi_field_node(node, fld)` (operand `d` is 1 for a secret field) |
| `statement_parser` | `pt_var` | `secret <- xi_qual();` before `ty_parse`; `xi_mark_record(rec, secret);` after the type is stored |
| `declaration_parser` | `pd_next` | `$if (kind == TK_KW_CONST_TIME) { xi_attribute(); kind <- tc_kind(); }` |
| | `pd_params`, `pd_struct` | `xi_qual()` before the type; `xi_mark_record` / `xi_field_mark` after the record exists |
| | `pd_fn` | `xi_fn_declared(rec);` after the record is known |
| | `pd_fn_name_ok` | the intrinsic name test also asks `xi_ct_reserved(name, len)` |
| `prescan` | `ps_params`, `ps_fields`, `ps_scan`, `ps_fn` | **inline statements, no call into another part** (the layers that compile the pre-scan alone have no such part): skip a `$secret` token (mark the field record), remember a `$const_time` token at depth 0 in `SL_SQ_PRESCAN` and flag the next function record with `SYF_CONST_TIME` |
| `tree_emitter` | `te_function`, `te_expr` | `sk_function(fn);` first in `te_function`; `$if (cw_expr(node) != 0) { $ret 0; }` after `xh_expr` |

## 7. Contracts of the new parts

`sk_function(fn)`: returns 0; at most `SQ_PASS_MAX` silent passes over the body (`SL_SK_REPORT` 0) until `SL_SK_CHANGED` stays 0, then one reporting pass, then `xi_secret_clear()`; does nothing unless `xi_secret_active()` (the feature on and `SL_SQ_SEEN`). `sk_expr(node)` returns 1 for a secret expression and raises the diagnostic of every rule the node breaks; unknown node kinds return 0. `cw_expr(node)` returns 1 when it emitted `ND_CTOP`, `ND_SECZERO`, `ND_BARRIER` or `ND_DECLASS`, else 0; it keeps `SL_CG_DEPTH` balanced (`cg_call_arg` counts a push, `cw_pop_rcx` and the pops of `rdx` and `rdi` give it back).

## 8. Template rows

`spec/ladder_templates_f.table`: columns as `ladder_templates_e.table`; no hole; the text column assembles with GNU as when the whole text is fed with `;` as the statement separator. The generator (`tools/generate_templates.sh --secret-out/--secret-stdout/--secret-table`) writes `secret_templates.vtra`; `--check` covers it.

## 9. Tests

Layer `ladder_secrets` (`tests/platform/vdk/compiler/ladder_secrets/`, `FORMAT.md`): rows against GNU as and objdump (branch free), rows used, generator tamper tests, the corpus `cases/` (positive programs with exit status, exact diagnostics `.rej`, feature off cases), an informational timing report and the baseline `unchanged_four.sh`. The crypto gates (`tests/stdlib/{crypto_core,math_rng,hash_kdf,symmetric,dh_ecc,x509_pki}`) run at `$lang: 4;`.

## 10. Test files of earlier levels that this level makes stale

Raising `LV_MAX` to 4 and adding the series `F4.nn` invalidates a few expectations of the layers below. They were not edited in this rung (the owner order for it was to add category directories only); the edit list, to be applied by the next agent that may touch those paths, is in `tests/platform/vdk/compiler/ladder_secrets/FOLLOW_UP.md`.
