# Interfaces of language level 13: the std profile for floats (floats at every level, hexadecimal float literals, `$inf`, `$nan`)

Contract of the change that adds language level 13 (`../../spec/level_thirteen_float_constants.md`, `ladder_owner_decisions_o.md`) on top of levels 1 to 12. Rules `lad.noop`, `lad.forward`, `lad.style`, `lad.test`, `lad.edit0`, `lad.d.level` (with "level 13") and `lad.e.mask` apply. Append-only after acceptance.

## 1. Rules

| Rule | Statement |
| :--- | :--- |
| `lad.o.floor` | No float code is duplicated or moved. `lv_on_six` (and `lv_on_seven`) test `lv_prof()` before the level floor: with the feature `stdprofile` on at a level of at least 1 the floor does not apply. Every guard of the float parts (`float_types`, `float_walker`, `lexer_extensions`, `attribution`) therefore needs no edit. |
| `lad.o.default` | `stdprofile` (bit 60) is not in `LV_ALL_FEATURES`; `lv_select` adds it only for `--profile std` (state slot `SL_LV_PROFILE`, set by `lv_option`) and `lv_feat_list` accepts it by id or name. `lv_select` also sets bit 63 (the feature of level 15), which does not fit a decimal constant. |
| `lad.o.guard` | `lv_on_thirteen(id)`, `lv_on_fourteen(id)`, `lv_on_fifteen(id)`: the level is at least 13, 14 or 15, or the profile is on, and the feature `id` is on. |
| `lad.o.token` | New token kind `TK_FLOATBITS` (189), value = the float64 bit pattern with a clear sign, suffix code in the flag bits like `TK_FLOAT`. Produced by `xl_hexfloat` (`lx_number`, before `xl_float`) and by `lx_dollar` through `xk_fconst` (`$inf`, `$nan`). `fl_primary` makes the node `ND_FLOAT` with the exponent word `FL_RAW`; `fw_literal` loads the pattern, narrowed by `fw_narrow_bits` for a float32 node. `generic_expander` types the token as a float. |
| `lad.o.pin` | Proof: `tests/platform/vdk/compiler/ladder_float_constants/unchanged_thirteen.sh` (the corpora of levels 1 to 12 compile to the same bytes at their level and at `--lang 13`, allowed differences `allow_thirteen.list`, the same rows as before), `unchanged_profile.sh` (with and without `--profile std`, `allow_profile.list`: two rows, the float literal forms) and the fixed point of `build_chain.sh`. |

## 2. Constants (`constants.tbl`, section `stdprofile`)

Features `FT_STDPROFILE 60`, `FT_FLOATCONST 61`, `FT_STRVALUES 62`, `FT_GENERICLOW 63`; slot `SL_LV_PROFILE`; token kind `TK_FLOATBITS 189`; `FL_RAW`, `FL_HEX_LIMIT`, `FL_BITS_INF`, `FL_BITS_NAN`, `FL_BITS_FRAC`; `CH_SMALL_P`, `CH_BIG_P`. Changed values: `LV_MAX 15` (the three levels of this change set; each level is selectable alone through its features), `LV_ALL_FEATURES` (bits 1 .. 59, 61, 62).

## 3. Edits of existing parts

| Part | Edit |
| :--- | :--- |
| `levels` | `lv_prof`, `lv_on_thirteen` .. `lv_on_fifteen`; the floors of `lv_on_six` and `lv_on_seven`; ids and names of `F13.01` .. `F15.01`; the option `--profile`; the mask of `lv_select` |
| `lexer` | `lx_number` calls `xl_hexfloat` first; `lx_dollar` calls `xk_fconst` |
| `lexer_extensions` | `xl_hex_shape`, `xl_hexfloat` |
| `token_extensions` | `xk_fconst`; `FLOATBITS` in `xk_name` and `xk_spelling` |
| `expression_extensions`, `float_types`, `generic_expander` | the token `TK_FLOATBITS` next to `TK_FLOAT` |
| `float_walker` | `fw_narrow_bits`, the raw literal in `fw_literal` |

## 4. Tests

Layer `ladder_float_constants` (`tests/platform/vdk/compiler/ladder_float_constants/`, `FORMAT.md`): corpus `cases/` (hex literal bit patterns against a host IEEE oracle, the round to nearest even of float32 contexts, infinity and NaN behavior, profile programs at levels 1, 2, 3 and 5, every refusal, feature off cases, a mutation pair), the option checks and the two baselines.

## 5. Test files of earlier levels that this level makes stale

`LV_MAX` 15 moves the first unavailable level to 16: the list is in `tests/platform/vdk/compiler/ladder_float_constants/FOLLOW_UP.md`.
