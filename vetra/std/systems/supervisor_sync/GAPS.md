# std-ring0-synchronizers-library: coverage by `std/systems/supervisor_sync` (language level 3)

Status values: `done`, `subset` (deviations named), `blocked` (needs a rung, an architecture or ring 0), `informative` (no code), `later` (rigorous work for a later pass).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 rules RS-01..RS-10, classes | subset | the non-blocking rules are the design of every part; RS-06 context legality is not checked (no context probe: `ERR_SSYNC_CONTEXT_FORBIDDEN` is only in the enum); `@sync_gate` / `vetra check --gates` blocked (compiler) |
| 2 progress and step bounds | done | budgets as constants; counters and join are one RMW; ring, stack, update, seq reader are bounded and return a failure status |
| 3 commit gates | subset | `gate_cas_once_word`, `gate_update_bounded_word` (update as data: set, add, or, and, xor, max, min, no function argument), packed `tagged_index_cas_once`; `gate_cas_once_wide`, `tagged_cas_once` blocked (no 128 bit CAS, stubs answer `ERR_SSYNC_NOT_SUPPORTED_ON_TARGET`) |
| 4 counters, joins, generations | done | counter, dependency counter (`dep_add_pending` bounded CAS), generation, striped counter, per-CPU slot addressing with 64 byte padding; the architecture LL/SC retry form is not applicable (x86-64 only) |
| 5.1 bounded ring, SPSC ring | done | Vyukov cell sequence protocol, `slot_not_ready`, `bound_exceeded`; storage given by the caller |
| 5.2 mailbox, inbox stack | done | `inbox_reverse` is the private reversal |
| 5.3 tagged stack | subset | packed 64 bit index and generation over a node table; the double-word pointer form blocked |
| 6 seqlock, latch | done | `write_begin_once` loser fails and does not wait; payload copied with relaxed atomics; latch single writer |
| 7 epoch reclamation | subset | pin, unpin, retire (per-CPU SPSC ring, 64 records), advance, poll_reclaim with a dispatcher; hazard slots later |
| 8 IPI and TLB shootdown | subset | protocol as counter, doorbell word and callback model, offline target check, poll, overdue mark; the ICR / `tlbi` / `invlpg` / SBI side blocked (stubs `ipi_doorbell_write`, `tlb_invalidate_local`); ticket id and `tlb_range` struct not modelled |
| 9 critical, per-CPU, ladders | subset | per-CPU slots done; `critical_enter` / `critical_exit` blocked (ring 0 instructions), stubs; context legality table informative |
| 10 per-architecture, 11 per-OS | informative | tables only; `arch_has_*` probes answer false; monitor / mwait, wfe, AArch64 and RISC-V forms blocked (not buildable here); the document defines no assembly text table for the privileged conversions |
| 12 not provided | informative | no lock, spin lock, waiting barrier or condition variable exists in the module (by design) |
| 13 dunder mapping, 14 SYNC-GATE surface | informative | the surface is the `*_once` and wait-free calls; `ERR_SSYNC_NOT_SYNC_GATE_CLASS` returned by `fsm_commit_step` for a missing transition |
| 15 state machines | subset | the three machines as data driven table functions plus `fsm_commit_step` (single CAS); the v2 block layout is declared in the fence of `machines.vtra` and driven by `stmac_engine` of `$sc::routines` through `ssync_fsm_engine_init` (the `$stmac` block itself is not parsed by the bootstrap compiler) |
| 16 error model | done | enum 11060..11075, messages, `is_retryable`, `is_status`; `@error_band` attribute blocked |
| 17, 26 `$export` manifest | subset | the facade exports `$all`; the doc's class names do not exist at this rung |
| 18-22 ownership, equivalents, verification, threat model | informative | |
| 21 testing | subset | small tests only (below) |
| 3, 8, 9 model forms | subset | `model` part: `gate_update_bounded_fn` (closure update, replaces the data-only kind limit), simulated CPU (`critical_enter_sim`, `ipi_doorbell_write_sim`, `tlb_invalidate_local_sim`) and `gate_cas_once_wide_sim` (single thread model); the real stubs in `arch` and `gate` stay (ring 0 and cmpxchg16b); tests run at language level nine |

## Tests (`tests/stdlib/supervisor_sync/run.sh`)

Done: single thread step tests (statuses, errors, rings, mailbox, inbox, tagged stack, epoch protocol, ticket model, the three machines) and real raw-clone thread tests: commit gate (4 threads, exact committed counts), dependency counter (exactly one last arriver per join), bounded MPMC ring (2 producers, 2 consumers, no loss or duplicate) and SPSC ring (order), seqlock and latch (no torn read accepted), IPI ticket (callback exactly once).

Later (rigorous): a model checking interleaving simulator for the gate, ring, seq, epoch and ticket protocols; memory-order litmus tests on weak architectures (AArch64, RISC-V); stalled reader and full retire ring stress; NMI-style reentrancy tests (a higher context calling the same primitive on the same object); fuzzing of hostile budgets and addresses; the `$stmac` machines against the compiler's own state machine support.

Rigorous pass (tests/stdlib/systems rigorous_ssync_tables): all three state machines checked for every (state, event) pair against the document and the error band messages, retryable and status flags. The interleaving simulator above is still open.

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters ring_message, mailbox_message, ipi_message | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `supervisor_sync_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
