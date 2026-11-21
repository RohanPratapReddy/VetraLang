# Interfaces of language level 12: packs, splat calls, lockstep for, pop, untyped declarations

Contract of the change that adds language level 12 (`../../spec/level_twelve_packs.md`, `ladder_owner_decisions_n.md`) on top of levels 1 to 11. Rules `lad.noop`, `lad.forward`, `lad.style`, `lad.test`, `lad.edit0`, `lad.d.level` (with "level 12") and `lad.e.mask` apply. Append-only after acceptance.

## 1. Rules

| Rule | Statement |
| :--- | :--- |
| `lad.n.guard` | The pass starts through `lv_on_twelve(FT_PACKS)` or `lv_on_twelve(FT_VARINIT)` (`pk_run`, before `cb_run`) in the driver. `$idx` is lexed by `lx_dollar` through `xk_cbword` only with `packs` on. A stream without a pack parameter and without an untyped `$var` is parsed exactly as before. |
| `lad.n.prefix` | New part `pack_expander` (`pk_`). It uses the text writer of `async_expander` (`ay_text`, `ay_name`, `ay_emit`, `ay_raw`, `ay_flush`) and the helpers of `generic_table` and `generic_expander`. It does not call the front end: the front end is not linked into the compiler. |
| `lad.n.pin` | Proof: `tests/platform/vdk/compiler/ladder_packs/unchanged_twelve.sh` (the corpora of levels 1 to 11 compile to the same bytes at their level and at `--lang 12`, allowed differences `allow_twelve.list`, the same rows as before) and the fixed point of `build_chain.sh`. |

## 2. Constants (`constants.tbl`, section `packs`)

Features `FT_PACKS 58`, `FT_VARINIT 59`; token kind `TK_PK_WORD 188`; limits `PK_*`; call descriptor words `PKC_*`; state slots `PKS_*`. Changed values: `LV_MAX 12`, `LV_ALL_FEATURES` (bits 1 .. 59), `MSG_COUNT 304` (ten rows of `spec/ladder_messages_n.table`).

## 3. Edits of existing parts

| Part | Edit |
| :--- | :--- |
| `token_extensions` | `xk_cbword` also answers `$idx`; `PK_WORD` in `xk_name` and `xk_spelling` |
| `driver` | `pk_run()` before `cb_run()` |
| `messages_extra.table`, `messages` | the ten rows (generated) |
| `order.txt` | `pack_expander` after `callable_expander` |

## 4. Tests

Layer `ladder_packs` (`tests/platform/vdk/compiler/ladder_packs/`, `FORMAT.md`): corpus `cases/` (the three owner rule functions with concrete callables, every refusal, feature off cases, a mutation pair) and the baseline `unchanged_twelve.sh`.

## 5. Test files of earlier levels that this level makes stale

`LV_MAX` 12 moves the first unavailable level to 13: the list is in `tests/platform/vdk/compiler/ladder_packs/FOLLOW_UP.md`.
