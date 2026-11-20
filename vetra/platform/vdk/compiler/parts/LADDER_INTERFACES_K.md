# Interfaces of language level 9: async functions and await

Contract of the change that adds language level 9 (`../../spec/level_nine_async.md`, `ladder_owner_decisions_k.md`) on top of levels 1 to 8. Rules `lad.noop`, `lad.forward`, `lad.style`, `lad.test`, `lad.edit0`, `lad.d.level` (with "level 9") and `lad.e.mask` apply. Append-only after acceptance.

## 1. Rules

| Rule | Statement |
| :--- | :--- |
| `lad.k.guard` | The pass starts through `lv_on_nine(FT_ASYNC)` (`ay_run`, before `tx_run`) in the driver. With the feature off, or without `$async` and `$await` in the stream, the token stream is parsed exactly as before. |
| `lad.k.prefix` | New part `async_expander` (`ay_`). It uses the helpers of `generic_table` (`gt_`) and `generic_expander` (`gx_emit`, `gx_extent`). |
| `lad.k.text` | Generated declarations are written as text pieces in `ay_buf` and scanned by the lexer (`ay_flush`, which saves and restores the lexer slots it touches); tokens copied from the source are appended unchanged or with a saved name replaced by `async_self.name`. Synthesized tokens carry the line and unit of the token that asked. |
| `lad.k.pin` | Proof: `tests/platform/vdk/compiler/ladder_async/unchanged_nine.sh` (every case below level 9, the corpora of levels 6 to 8 compile to the same bytes at their own level and at `--lang 9`, allowed differences `allow_nine.list`) and the fixed point of `build_chain.sh`. |

## 2. Constants (`constants.tbl`, section `async`)

Features `FT_ASYNC 53`, `FT_AWAIT 54`; keywords `TK_KW_ASYNC 158`, `TK_KW_AWAIT 159` (extended keyword table entries 30 and 31, level 9); limits `AY_*`; state slots `AYS_*`. Changed values: `LV_MAX 9`, `LV_ALL_FEATURES 36028797018963966`, `XK_COUNT 32`, `MSG_COUNT 278` (five rows of `spec/ladder_messages_k.table`).

## 3. Edits of existing parts

| Part | Edit |
| :--- | :--- |
| `levels` | `lv_on_nine`, two names, `F9.01` .. `F9.02` to ids 53 .. 54 (loop bound 54) |
| `token_extensions` | `$async`, `$await` (level 9) |
| `driver` | `ay_run()` before `tx_run()` |
| `messages_extra.table`, `messages` | the five rows (generated) |
| `order.txt` | `async_expander` after `closure_expander` |

## 4. Tests

Layer `ladder_async` (`tests/platform/vdk/compiler/ladder_async/`, `FORMAT.md`): corpus `cases/` (exit statuses of programs with a hand written executor, exact diagnostics, feature off cases), a twin program and the baseline `unchanged_nine.sh`.

## 5. Test files of earlier levels that this level makes stale

`LV_MAX` 9 moves the first unavailable level to 10: `ladder_options/run.sh`, `ladder_options/selftest.sh` and four `reject_pragma_*` cases of `ladder_levels` now say 10. The list is in `tests/platform/vdk/compiler/ladder_async/FOLLOW_UP.md`.
