# Interfaces of language level 7: generics

Contract of the change that adds language level 7 (`../../spec/level_seven_generics.md`, `ladder_owner_decisions_i.md`) on top of levels 1 to 6. Rules `lad.noop`, `lad.forward`, `lad.style`, `lad.test`, `lad.edit0`, `lad.d.level` (with "level 7") and `lad.e.mask` apply. Append-only after acceptance.

## 1. Rules

| Rule | Statement |
| :--- | :--- |
| `lad.i.guard` | The pass starts through `lv_on_seven(FT_GENERICS)` in the driver; inference and constant parameters test `FT_GENERICINFER` and `FT_CONSTGENERICS`. With the features off the token stream is parsed exactly as before. |
| `lad.i.prefix` | New parts: `generic_table` (`gt_`: templates, instances, mangling, token helpers) and `generic_expander` (`gx_`: the pass). No other part knows about generics. |
| `lad.i.stream` | The pass reads the token region of the unit (`SL_LX_UFIRST`, `SL_LX_UCOUNT`) and, only when a template exists, appends a new run (main stream without templates, instances, end of file) and points the two slots at it; a stream without a template is not changed. Synthesized names are written to the source region and the string region; their tokens carry the line and unit of the token that asked. |
| `lad.i.pin` | Proof: `tests/platform/vdk/compiler/ladder_generics/unchanged_seven.sh` (every case below level 7 and the corpus of level 6 compiles to the same bytes at its own level and at `--lang 7`, allowed differences `allow_seven.list`) and the fixed point of `build_chain.sh`. |

## 2. Constants (`constants.tbl`, section `generics`)

Features `FT_GENERICS 47`, `FT_GENERICINFER 48`, `FT_CONSTGENERICS 49`; template kinds `GK_FN GK_STRUCT GK_ENUM`; limits `GX_TEMPLATE_MAX GX_INSTANCE_MAX GX_DEPTH_MAX GX_PARAM_MAX GX_ENV_MAX GX_PENDING_MAX GX_LEVEL_MAX GX_NAME_KEEP`; layouts `GX_TEMPLATE_WORDS GX_INSTANCE_WORDS GX_FRAME_WORDS`; state slots `GXS_*`, frame slots `GF_*`, canned types `GC_*`. Changed values: `LV_MAX 7`, `LV_ALL_FEATURES 1125899906842622`, `MSG_COUNT 257` (nine rows of `spec/ladder_messages_i.table`).

## 3. Edits of existing parts

| Part | Edit |
| :--- | :--- |
| `levels` | `lv_on_seven`, three names, `F7.01` .. `F7.03` to ids 47 .. 49 (loop bound 49) |
| `driver` | `gx_run()` after `un_load_all` when `FT_GENERICS` is on |
| `messages_extra.table`, `messages` | the nine rows (generated) |
| `order.txt` | `generic_table`, `generic_expander` after `float_types` |

## 4. Contracts

`gt_collect(first, last)` finds the templates in the token records `first .. last` (the end-of-file record) and returns their number; `gt_request(t, nargs, rec)` returns the instance (made when new) for the arguments bound with `gt_bset`; `gx_range(from, to)` copies records to the destination region with the generic uses replaced; `gx_infer(t, place, first, last)` binds, requests and names a call; `gx_run()` is the whole pass. Token records are 32 bytes (`TOK_*`).

## 5. Tests

Layer `ladder_generics` (`tests/platform/vdk/compiler/ladder_generics/`, `FORMAT.md`): the corpus `cases/` (exit statuses, exact diagnostics, feature off cases), hand written twin programs (identical bytes) and the baseline `unchanged_seven.sh`.

## 6. Test files of earlier levels that this level makes stale

`LV_MAX` 7 moves the first unavailable level to 8: the same files as for level 6 (`ladder_options/run.sh`, `ladder_options/selftest.sh`, four `reject_pragma_*` cases of `ladder_levels`) now say 8. The list is in `tests/platform/vdk/compiler/ladder_generics/FOLLOW_UP.md`.
