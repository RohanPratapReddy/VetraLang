# supervisor_sync at the concrete rung: interface conventions

Facade `std/systems/supervisor_sync.vtra`, parts in this folder. Import with `$import: $stdlib::supervisor_sync;` and the driver option `--root stdlib=<vetra/std/systems>`. Language level 3 (`$lang: 3;`): the atomic intrinsics `atomic_*_<width>`, `fence_*`, `cpu_pause`. Specification: `docs/std/systems/std-ring0-synchronizers-library.md`.

## Rules every call here obeys

* Non-blocking only: no sleep, no lock, no waiting for another party. Every loop is bounded by a compile-time budget (`GATE_RETRY_MAX` 8, `RING_RETRY_MAX` 16, `SEQ_RETRY_MAX` 32, the update budget capped at 256) and ends in a failure status; the caller then takes the asynchronous path.
* Synchronous tasks only: every primitive is O(1) in its own steps (the epoch scan and the striped sum are O(cpu count), bounded by `EPOCH_CPU_MAX`).

## Spelling of the doc surface

| Doc spelling | Concrete spelling here |
| :--- | :--- |
| `$class: "X"` with methods | an object is the address (`&uint8`) of caller given storage with the layout named at the top of its part; functions `prefix_verb(address, ...)` |
| `Result[T, supervisor_sync_error]` | `int64`: 0 success, else the registered code (11060..11075, constants `SSYNC_E_*`); values through `&uint64` out parameters |
| `gate_outcome`, `ring_status` returns | the enum value as `int64` (`0` committed or ok); compare with `gate_outcome::lost_race as int64` |
| `u64`, `u32` words | `uint64`, `uint32`; names carry no digits (`gate_cas_once_word`, `gate_cas_once_wide`) |
| `$fn(...)` callback | a small integer id stored in the record; the dispatcher `$fn(uint64, uint64) -> int64` (id, object or argument) is a parameter of `epoch_poll_reclaim` and `ipi_ack` |
| `$stmac` (v2 layout) | `*_fsm_next(state, event)` table functions, state and event ids as constants, `FSM_NONE` (255) for no transition; `ssync_fsm_engine_init` builds the `StmacMachine` of `$sc::routines` (needs `--root sc=<vetra/std/core>`) |

## Layouts (bytes)

| Object | Layout |
| :--- | :--- |
| counter, generation, mailbox slot, gate word | one 8 byte aligned word; dependency counter: one 4 byte word |
| striped counter, per-CPU slots | slot i at base + i * stride, stride a multiple of 64 |
| bounded ring / SPSC ring | enqueue or tail at 0, dequeue or head at 64, mask at 128, cells from 192; cell of the bounded ring `{seq, data}` 16 bytes, SPSC cell 8 bytes; storage 64 aligned; capacity a power of two >= 2 |
| inbox stack | head word; a node is an address whose first word is the next link |
| tagged stack | head word packed `{index low 32, generation high 32}`; node i at table + i * stride, next index as a 4 byte word first; nil index `0xFFFFFFFF` |
| seq cell | sequence at 0, payload words from 8 (at most 16); latch cell: sequence at 0, copy zero at 8, copy one after it |
| epoch domain | global epoch at 0, CPU slots at 64 + 64 i, per-CPU retire rings after them (`epoch_domain_bytes`) |
| IPI ticket | one line: id 0, pending acks 8 (4 bytes), targets 16, completed 24, callback id 32, argument 40, overdue 48; doorbells one word per CPU at stride 64 |

## Notes

* `dep_arrive` over-arrival: the decrement wraps, the call adds the 1 back and reports `ERR_SSYNC_OVER_ARRIVAL`; a concurrent arrival during that window may also be refused (a caller bug anyway).
* `mailbox_post` of 0 is refused with `ERR_SSYNC_RING_FULL` (0 means empty).
* `epoch_retire` is single producer per CPU ring, `epoch_poll_reclaim` single consumer (one poller at a time).
* Precedence: `&` binds looser than `==` and `!=`; every mask test is parenthesised.

Model part `model` (level nine): closure bounded update and simulated CPU forms; test roots run at `$lang: 9`.

## Container adapters

Part `container` (`supervisor_sync_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: ring_message, mailbox_message, ipi_message. First two children: schema name (text) and version (uint 1).

## User space forms and new sub-modules

* `arch`: `critical_enter(&saved)` / `critical_exit(saved)` / `critical_current_mask(&mask)` (signal mask), `ipi_doorbell_write(cpu)`, `ipi_doorbell_wait(cpu, seen, timeout_ns, &now)`, `ipi_doorbell_count(cpu)` (64 slots of 64 bytes, futex word first), `tlb_invalidate_local(address)` (`ERR_SSYNC_NOT_SUPPORTED_ON_TARGET` for an unmapped address or a mapping that cannot be widened).
* `gate` wide cell (24 bytes: guard, low, high): `gate_wide_init`, `gate_wide_load`, `gate_cas_once_wide(word, expected16, desired16, observed16)`, `tagged_cas_once(word, expected_pair, desired_pointer, observed_pair)`; outcomes 0 committed, 1 lost_race, 3 stale_tag, or `ERR_SSYNC_BOUND_EXCEEDED` when the guard stays busy.
* `lease` (64 bytes: guard 0, owner 8, expiry 16, token 24, change counter 32): `lease_init`, `lease_acquire(l, owner, ttl_ns, now, &token)`, `lease_renew`, `lease_release`, `lease_revoke`, `lease_state`, `lease_wait_free`, `lease_clock_ns`.
* `fencing` (16 bytes: issued 0, accepted 8): `fencing_init`, `fencing_issue`, `fencing_accept`, `fencing_high_mark`, `fencing_newer`.
* `heartbeat` (32 bytes: last 0, count 8, interval 16, limit 24): `heartbeat_init`, `heartbeat_beat`, `heartbeat_missed`, `heartbeat_check`, `heartbeat_count`, `heartbeat_last`.
