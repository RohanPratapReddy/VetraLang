# Language level 10: state machines (feature `F10.01` machines)

Source: `docs/conventions/state-machine-v2-format.md` (the version two block layout), `state-machines.md`. This file states only what the bootstrap compiler implements; everything else is in the follow-up list at the end.

Level and feature: `--lang 10` or `$lang: 10;`; `--feat F10.01` (name `machines`, bit 55). The words of a machine block are lexed only at level 10 with the feature on: `$stmac $state $stdef $stvar $stmtd $stev $stinit $stend $sthooks $stgph $sterr $mtd $n $on_enter $on_stay $on_exit $on_transition $on_timeout $current_state $prev_state $trigger` and every `$state_` name form one token kind (`ST_WORD`); with the feature off they stay unknown `$`-keywords. Programs that hold no such word are not touched (the pass `qm_run` runs before the async, trait and generic expanders).

## 1. Block (`machine_expander`)

| Rule | Statement |
| :--- | :--- |
| `stm.block` | `$stmac: "name" { sections }` at the top level; the name is an identifier; sections in any order, each once. Pass one reads `$stdef $stvar $stev $stmtd`, pass two the rest, so every section may name states and events declared later in the text. |
| `stm.states` | `$stdef: { [$n = N;] $state_a, $state_b }`: at most 64 states, numbered in order; `$n` must equal the count. `$state:: $struct: { $state_a { fields } };` is read and its state names are checked; no payload struct is generated. |
| `stm.events` | `$stev: { ev_a; ev_b(name: Type, ...); }`: at most 63 events; payload names become fields of the machine, set by the fire function of the event. |
| `stm.vars` | `$stvar: { Type name; }` fields of the machine struct. |
| `stm.methods` | `$stmtd: { $mtd: f(params) -> R { body }  $fn:"g"(params) -> R { body } }` become functions with `&name st_self` first; inside every body, guard and hook a machine field or payload name reads through `st_self`, a call of a method gets `st_self` as first argument, `$current_state`, `$prev_state`, `$state_age` read the machine and `$state_x` is the constant of the state. |
| `stm.ends` | `$stinit: $state_a` and `$stend: $state_x, $state_y` (not newline sensitive, an optional `;` is accepted). |
| `stm.hooks` | `$on_enter(S) {}`, `$on_exit(S) {}`, `$on_stay(S) {}`, `$on_transition(A -> B) {}`; S, A and B are a state or `*`. |
| `stm.rules` | `$stgph: { SRC -> DST [on ev] [if (guard) | else]; }`: SRC is a state or `*`, DST a state or `$prev_state`; `if` and `else` are also accepted with the dollar. A rule without `on` belongs to the completion event (fired by `name_settle`). The rules of a state and event are tried in this order: the rules written for the state, then the rules of `*` (which never reach a final state other than the initial one); the first whose guard holds wins, an unguarded rule ends the list. |
| `stm.policy` | `$sterr: { on_invalid_event: ignore; | error(expr); | fallback -> $state_x; | { actions; policy; } }`; `on_hook_panic: ...;` is read and ignored. |

## 2. Lowering (text scanned by the lexer, like level 9)

For the machine `m`, in this order: constants `m_state_<x>` (index), `m_ev_<x>` (index), `m_state_count`, `m_event_count`; the struct `m { current_state, prev_state, state_age, finished, <fields> }`; `m_new()` (state is the initial one, previous state -1); the methods `m_<f>`; `m_enter(st)`, `m_exit(st)`, `m_trans(from, to)`, `m_stay()` (hooks in declaration order; `m_stay` also adds one to `state_age`); `m_is_final(st)`; `m_invalid()`; `m_step(to)`; `m_next(state, event)`; `m_dispatch(event)`; `m_fire_<event>(payload...)`; `m_settle()`.

| Rule | Statement |
| :--- | :--- |
| `stm.table` | `m_next(s, e)` is a `$switch` over `s * (events + 1) + e`; the value is the target of the first rule of the cell, `-2` for `$prev_state`, `-1` for an empty cell. The index `events` is the completion event. |
| `stm.dispatch` | `m_dispatch(e)` returns -1 when the machine finished, else a `$switch` over state and event with the guards of the cell in order; a cell with no taker calls `m_invalid()`. |
| `stm.step` | `m_step(to)`: a negative target is an invalid event; exit hook (state changes only), transition hook, `prev_state` (state changes only), `current_state`, `state_age <- 0`, enter hook (state changes only), then `finished <- 1` when the new state is final and the state changed. A machine whose initial state is final starts running. |
| `stm.result` | `m_fire_*` and `m_settle` return 0 (a transition was taken), 1 (invalid event, policy ignore), the value of `error(expr)`, the result of the fallback step (0), or -1 (finished). |

## 3. Checks and diagnostics

Tag `ERR_BOOT_001`; rows in `ladder_messages_l.table`: `stmac.syntax stmac.place stmac.state stmac.event stmac.init stmac.transition stmac.unreachable stmac.rule stmac.unsupported stmac.limit`. Checked: states declared twice or not declared, a count that differs from `$n`, events declared twice or unknown, a missing initial or final state, a rule out of a final state other than the initial one (`stmac.transition`), a rule that follows an unguarded rule of the same state and event (`stmac.rule`), a state that no rule, wildcard or the fallback policy can reach from the initial state (`stmac.unreachable`), a section word outside a machine or a machine inside a function (`stmac.place`). Limits: 64 states, 63 events, 64 fields, 32 methods, 256 rules, 64 hooks, 128 payload parameters.

## 4. Not built (follow-up)

`$on_timeout` and `after <time>`, value triggers (`on 0x01`), dynamic targets (`-> *`, `* -> *`, `on ev(target: $state)`), `$trigger`, per-state payload structs and the double buffered union, the bitset dispatch and the computed jump tier, `on_hook_panic`, `$bytes` payloads, rules that overlap with guards (no overlap check), a check of guard purity, a cycle without exit check.
