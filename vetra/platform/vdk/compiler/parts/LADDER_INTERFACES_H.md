# Interfaces of language level 6: floating-point numbers

Contract of the change that adds language level 6 (`../../spec/level_six_floats.md`, `ladder_owner_decisions_h.md`) on top of levels 1 to 5. Rules `lad.noop`, `lad.forward`, `lad.style`, `lad.test`, `lad.edit0`, `lad.d.level` (with "level 6"), `lad.e.mask` and `lad.f.templates` (with `ladder_templates_h.table`) apply. Append-only after acceptance.

## 1. Rules

| Rule | Statement |
| :--- | :--- |
| `lad.h.guard` | Every hook tests its feature through `lv_on_six(FT_FLOATS)` (or `FT_FLOATCONV`, `FT_FLOATMATH`) as its first statement and answers "not mine" (0, -1 or the unchanged node) when it is off; the lexer produces `TK_FLOAT` and `TK_OP_SLASH` only through `xl_float` and `xl_op_kind` with the feature on. |
| `lad.h.prefix` | New parts: `float_types` (`fl_`, front end), `float_templates` (`fe_`, generated), `float_walker` (`fw_`, code). The lexer function `xl_float` and its helpers are in `lexer_extensions`. |
| `lad.h.value` | A float value is a bit pattern in `rax`; no part outside `float_walker` and `float_templates` knows about SSE registers. |
| `lad.h.pin` | Proof: `tests/platform/vdk/compiler/ladder_floats/unchanged_six.sh` (every case of the categories below level 6 compiles to the same bytes at its own level and at `--lang 6`, allowed differences `allow_six.list`) and the fixed point of `build_chain.sh`. |

## 2. Constants (`constants.tbl`, section `floats`)

Token kinds `TK_FLOAT 185`, `TK_OP_SLASH 186`; suffix codes `SFX_F32 11`, `SFX_F64 12`; type kinds `TY_FLOAT32 22`, `TY_FLOAT64 23`, `TY_FLIT 24`; features `FT_FLOATS 44`, `FT_FLOATCONV 45`, `FT_FLOATMATH 46`; node kinds `ND_FLOAT 128` (a = mantissa, b = decimal exponent), `ND_FMATH 129` (a = operand, b = `FM_SQRT` or `FM_FABS`) with `ND_FLOAT_FIRST 128`, `ND_FLOAT_END 144`; packing `FL_EXP_SHIFT FL_EXP_BIAS FL_MANT_MASK` and limits `FL_MANT_LIMIT FL_EXP_LIMIT FL_F32_MANT_LIMIT FL_F32_EXP_LIMIT FL_POW_STEP`; lexer slots `SL_XL_FMANT SL_XL_FZERO SL_XL_FFRAC`; `CH_SMALL_E CH_BIG_E`. Changed values: `LV_MAX 6`, `LV_ALL_FEATURES 140737488355326`, `MSG_COUNT 248` (five rows of `spec/ladder_messages_h.table`).

## 3. Edits of existing parts

| Part | Edit |
| :--- | :--- |
| `levels` | `lv_on_six`, three names, `F6.01` .. `F6.03` to ids 44 .. 46 (loop bound 46) |
| `token_extensions` | names and spellings of `TK_FLOAT` and `TK_OP_SLASH` |
| `lexer`, `lexer_extensions` | `lx_number` first tries `xl_float`; `xl_op_kind` gives the single `/` |
| `attribution` | `at_precedence`: `/` has the precedence of `*` |
| `types`, `memory_types`, `memory_expressions` | `ty_builtin` asks `fl_builtin`; `mt_scalar_size` (float32: 4) and `mt_access` (float32: `AK_UINT32`); `xr_narrow`; `xr_binary_type` and `xr_unary_type` ask `fl_binary` and `fl_unary` first |
| `memory_conversions` | `mv_store` asks `fl_store`, `mv_cast_ok` asks `fl_cast_ok` |
| `expression_extensions`, `expression_parser`, `declaration_parser`, `statement_extensions` | `xe_primary` (`fl_primary`), `pe_call` (`fl_call`), `pd_fn_name_ok` (`fl_reserved`), `xs_infer` (`fl_default`) |
| `tree_emitter` | `fw_expr(node)` first in `te_expr` |
| `messages_extra.table`, `messages` | the five rows (generated); `tools/generate_templates.sh` gets the seventh table (`--float-out --float-stdout --float-table`) |

## 4. Contracts

`fl_binary(op, left, right, line)`, `fl_unary(kind, child, line)` return a type word or -1 (not mine); `fl_store(dst, node, line)` returns 1 when decided here, `fl_cast_ok(dst, src)` returns 0, 1 or -1; `fl_retag(node, kind)` gives a tree of flexible literals a concrete kind. `fw_expr(node)` returns 1 when it emitted the node (literal, `ND_FMATH`, minus, binary operator, cast over floats), keeps `SL_CG_DEPTH` balanced and leaves the value in `rax`.

## 5. Tests

Layer `ladder_floats` (`tests/platform/vdk/compiler/ladder_floats/`, `FORMAT.md`): rows against GNU as, rows used, generator tamper tests, the corpus `cases/` (exact bytes written by programs, exit statuses, exact diagnostics, feature off cases) and the baseline `unchanged_six.sh`. The expected bytes were computed by a host oracle that is not part of the repository.

## 6. Test files of earlier levels that this level makes stale

`LV_MAX` 6 moves the first unavailable level to 7. Edited in this change (as the earlier rungs did): `ladder_options/run.sh` (lines `usage lang_four`, `feat_other_family`, `p4.vtra`), `ladder_options/selftest.sh` (the wrapper that drops `--lang 7`), `ladder_levels/cases/level/reject_pragma_level_not_available.vtra`, `level_selection_two/reject_pragma_four_is_not_available.vtra` and `..._even_with_option_two.vtra`, `level_selection_three/reject_pragma_four_is_not_available.vtra` (`$lang: 7;`). The list is in `tests/platform/vdk/compiler/ladder_floats/FOLLOW_UP.md`.
