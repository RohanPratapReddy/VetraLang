# Interfaces of language level 10: state machines

Contract of the change that adds language level 10 (`../../spec/level_ten_machines.md`, `ladder_owner_decisions_l.md`) on top of levels 1 to 9. Rules `lad.noop`, `lad.forward`, `lad.style`, `lad.test`, `lad.edit0`, `lad.d.level` (with "level 10") and `lad.e.mask` apply. Append-only after acceptance.

## 1. Rules

| Rule | Statement |
| :--- | :--- |
| `lad.l.guard` | The pass starts through `lv_on_ten(FT_STMAC)` (`qm_run`, before `ay_run`) in the driver. The machine words are lexed by `lx_dollar` through `xk_stword` only with the feature on; with it off they are unknown `$`-keywords. Without a machine word in the stream the token stream is parsed exactly as before. |
| `lad.l.prefix` | New part `machine_expander` (`qm_`). It uses the text writer of `async_expander` (`ay_text`, `ay_name`, `ay_num`, `ay_emit`, `ay_raw`, `ay_flush`, `ay_semi`) and the helpers of `generic_table` and `generic_expander`. |
| `lad.l.pin` | Proof: `tests/platform/vdk/compiler/ladder_machines/unchanged_ten.sh` (the corpora of levels 1 to 9 compile to the same bytes at their level and at `--lang 10`, allowed differences `allow_ten.list`) and the fixed point of `build_chain.sh`. |

## 2. Constants (`constants.tbl`, section `machines`)

Feature `FT_STMAC 55`; token kind `TK_ST_WORD 165`; limits `QM_*`; state slots `QMS_*`. Changed values: `LV_MAX 10`, `LV_ALL_FEATURES 72057594037927934`, `MSG_COUNT 288` (ten rows of `spec/ladder_messages_l.table`).

## 3. Edits of existing parts

| Part | Edit |
| :--- | :--- |
| `levels` | `lv_on_ten`, the name `machines`, `F10.01` to id 55 (loop bound 55) |
| `token_extensions` | `xk_stword` (word table), `ST_WORD` in `xk_name` and `xk_spelling` |
| `lexer` | `lx_dollar` asks `xk_stword` before the unknown keyword error |
| `driver` | `qm_run()` before `ay_run()` |
| `messages_extra.table`, `messages` | the ten rows (generated) |
| `order.txt` | `machine_expander` after `async_expander` |

## 4. Tests

Layer `ladder_machines` (`tests/platform/vdk/compiler/ladder_machines/`, `FORMAT.md`): corpus `cases/` (exit statuses of programs that drive machines, a mutation pair, exact diagnostics, feature off cases) and the baseline `unchanged_ten.sh`.

## 5. Test files of earlier levels that this level makes stale

`LV_MAX` 10 moves the first unavailable level to 11: `ladder_options/run.sh`, `ladder_options/selftest.sh` and four `reject_pragma_*` cases of `ladder_levels` now say 11. The list is in `tests/platform/vdk/compiler/ladder_machines/FOLLOW_UP.md`.
