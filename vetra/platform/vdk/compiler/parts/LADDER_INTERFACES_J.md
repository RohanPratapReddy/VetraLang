# Interfaces of language level 8: traits, methods and closures

Contract of the change that adds language level 8 (`../../spec/level_eight_traits.md`, `ladder_owner_decisions_j.md`) on top of levels 1 to 7. Rules `lad.noop`, `lad.forward`, `lad.style`, `lad.test`, `lad.edit0`, `lad.d.level` (with "level 8") and `lad.e.mask` apply. Append-only after acceptance.

## 1. Rules

| Rule | Statement |
| :--- | :--- |
| `lad.j.guard` | The passes start through `lv_on_eight(FT_TRAITS)` (`tx_run`, before `gx_run`) and `lv_on_eight(FT_CLOSURES)` (`cx_run`, after it) in the driver; bounds test `FT_TRAITBOUNDS`. With the features off the token stream is parsed exactly as before. |
| `lad.j.prefix` | New parts: `trait_table` (`tt_`: traits and impls), `trait_expander` (`tx_`: trait and impl lowering) and `closure_expander` (`cx_`: closure types, closures, calls). `generic_table` (`gt_bounds`, `gt_check_bounds`) and `generic_expander` (`gx_extent` knows `fn(...) -> R`, `gx_next_arg` knows a closure's `\|...\|`) get small hooks guarded by `lv_on_eight`. |
| `lad.j.stream` | Each pass reads the token region of the unit (`SL_LX_UFIRST`, `SL_LX_UCOUNT`) and, only when its construct exists, appends a new run and points the two slots at it (as `gx_run`). `cx_run` hoists the declarations of a closure in front of the current statement by moving the already emitted records of the statement (scratch regions `RG_TMP`, `RG_SPARE_C`; the generated declarations collect in `RG_SPARE_D`). Synthesized tokens carry the line and unit of the token that asked. |
| `lad.j.pin` | Proof: `tests/platform/vdk/compiler/ladder_traits/unchanged_eight.sh` (every case below level 8, the corpora of levels 6 and 7 compile to the same bytes at their own level and at `--lang 8`, allowed differences `allow_eight.list`) and the fixed point of `build_chain.sh`. |

## 2. Constants (`constants.tbl`, section `traits`)

Features `FT_TRAITS 50`, `FT_TRAITBOUNDS 51`, `FT_CLOSURES 52`; keywords `TK_KW_TRAIT 156`, `TK_KW_IMPL 157` (extended keyword table entries 28 and 29, level 8); limits `TT_*`, `CX_*`; state slots `TTS_*`, `CXS_*`; canned names `CN_*`. Changed values: `LV_MAX 8`, `LV_ALL_FEATURES 9007199254740990`, `XK_COUNT 30`, `GX_TEMPLATE_WORDS 64` (bound words 32 .. 63), `MSG_COUNT 273` (sixteen rows of `spec/ladder_messages_j.table`).

## 3. Edits of existing parts

| Part | Edit |
| :--- | :--- |
| `levels` | `lv_on_eight`, three names, `F8.01` .. `F8.03` to ids 50 .. 52 (loop bound 52) |
| `token_extensions` | `$trait`, `$impl` (level 8, feature `FT_TRAITS`) |
| `driver` | `tx_run()` before and `cx_run()` after `gx_run()` |
| `generic_table`, `generic_expander` | bounds in `gt_params`, `gt_check_bounds` in `gt_request`, `fn` types in `gx_extent`, closure parameters in `gx_next_arg` |
| `messages_extra.table`, `messages` | the sixteen rows (generated) |
| `order.txt` | `trait_table` before `generic_table`; `trait_expander`, `closure_expander` after `generic_expander` |

## 4. Tests

Layer `ladder_traits` (`tests/platform/vdk/compiler/ladder_traits/`, `FORMAT.md`): corpus `cases/` (exit statuses, exact diagnostics, feature off cases), two twin programs and the baseline `unchanged_eight.sh`.

## 5. Test files of earlier levels that this level makes stale

`LV_MAX` 8 moves the first unavailable level to 9: `ladder_options/run.sh`, `ladder_options/selftest.sh` and four `reject_pragma_*` cases of `ladder_levels` now say 9. The list is in `tests/platform/vdk/compiler/ladder_traits/FOLLOW_UP.md`.
