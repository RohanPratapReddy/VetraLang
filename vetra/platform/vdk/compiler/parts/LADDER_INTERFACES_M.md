# Interfaces of language level 11: callable values and object and class references

Contract of the change that adds language level 11 (`../../spec/level_eleven_callables.md`, `ladder_owner_decisions_m.md`) on top of levels 1 to 10. Rules `lad.noop`, `lad.forward`, `lad.style`, `lad.test`, `lad.edit0`, `lad.d.level` (with "level 11") and `lad.e.mask` apply. Append-only after acceptance.

## 1. Rules

| Rule | Statement |
| :--- | :--- |
| `lad.m.guard` | The pass starts through `lv_on_eleven(FT_CALLABLE)` or `lv_on_eleven(FT_OBJREF)` (`cb_run`, before `qm_run`) in the driver. The words are lexed by `lx_dollar` through `xk_cbword` only with their feature on; with it off they are unknown `$`-keywords. Without a word in the stream the token stream is parsed exactly as before. |
| `lad.m.prefix` | New part `callable_expander` (`cb_`). It uses the text writer of `async_expander` (`ay_text`, `ay_name`, `ay_raw`, `ay_flush`) and the helpers of `generic_table` and `generic_expander` (`gt_*`, `gx_emit`). |
| `lad.m.pin` | Proof: `tests/platform/vdk/compiler/ladder_callables/unchanged_eleven.sh` (the corpora of levels 1 to 10 compile to the same bytes at their level and at `--lang 11`, allowed differences `allow_eleven.list`) and the fixed point of `build_chain.sh`. |

## 2. Constants (`constants.tbl`, section `callables`)

Features `FT_CALLABLE 56`, `FT_OBJREF 57`; token kind `TK_CB_WORD 187`; limits `CB_*`; state slots `CBS_*`. Changed values: `LV_MAX 11` (12 with level 12), `LV_ALL_FEATURES`, `MSG_COUNT` (six rows of `spec/ladder_messages_m.table`).

## 3. Edits of existing parts

| Part | Edit |
| :--- | :--- |
| `levels` | `lv_on_eleven`, `lv_on_twelve`, the names `callables objrefs packs varinit`, `F11.01`..`F12.02` to ids 56 .. 59 (loop bound 59) |
| `token_extensions` | `xk_cbword`, `CB_WORD` in `xk_name` and `xk_spelling` |
| `lexer` | `lx_dollar` asks `xk_cbword` after `xk_stword` |
| `driver` | `cb_run()` before `qm_run()` |
| `messages_extra.table`, `messages` | the six rows (generated) |
| `order.txt` | `callable_expander` after `machine_expander` |

## 4. Tests

Layer `ladder_callables` (`tests/platform/vdk/compiler/ladder_callables/`, `FORMAT.md`): corpus `cases/` and the baseline `unchanged_eleven.sh`.

## 5. Test files of earlier levels that the final level change makes stale

See `tests/platform/vdk/compiler/ladder_callables/FOLLOW_UP.md`.
