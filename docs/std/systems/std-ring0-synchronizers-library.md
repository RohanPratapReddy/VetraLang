# RING-0 NON-BLOCKING SYNCHRONIZERS: COMMIT GATES, COUNTERS, RINGS, SEQLOCKS, ASYNCHRONOUS RECLAMATION & ACKNOWLEDGED IPI/TLB PROTOCOLS STANDARD LIBRARY SPECIFICATION ($std::systems::supervisor_sync)

- **NOTE**: This specification defines the complete **ring-0 (kernel mode / supervisor) synchronizer library** of Vetra, `$std::systems::supervisor_sync` (alias `$std::sys::supervisor_sync`; scaffolding target `supervisor_sync`, see the naming note below): single-word and double-word compare-and-swap **commit gates**, wait-free counters and **dependency counters** (joins), lock-free stacks, mailboxes and bounded rings, **seqlocks** and latches with bounded optimistic readers, **epoch and hazard reclamation with asynchronous grace periods**, **acknowledged IPI and TLB-shootdown protocols** (completion by counter and callback), bounded interrupt masking, per-CPU data and the **IRQL / priority ladders** with their nesting and NMI rules, for x86-64, AArch64, RISC-V and the other targets of [`../../vetra/targets.md`](../../vetra/targets.md), and for Linux, Windows NT, macOS XNU, FreeBSD and bare metal (Vetra's own kernel plane). It also states, as tables, what each architecture and operating system offers and which of those facilities are **deliberately not provided** because they block.
- **NOTE (owner constraints, 2026-11-16, authoritative)**: (1) **Every synchronizer here is non-blocking**: nothing sleeps, nothing spins for another party, no lock makes another party wait for its holder; each primitive states its **progress guarantee** (wait-free, lock-free, obstruction-free) and its **bounded step or retry rule**. (2) The library exists **for the Vetra code platform to run some of its dunder parts**: the engine singletons that need ordered commits (`__pipeline__`, `__tc_rings__`, `__exec_sched__`, `__exec_steal__`, `__vm_tierup__`, `__vmem_*__`, `__stackpointer__`, `__vetragot__`, ...); Section 13 maps each relevant dunder to the primitive it uses. (3) It is **also a library, when needed, for synchronous tasks only**: the platform's `SYNC-GATE` class (short O(1)-class commits: one CAS commit, one page-table commit, one state-machine step); everything else stays asynchronous (Section 14).
- **NOTE (naming)**: the requested spelling `ring0_sync` contains a digit; the scaffolding rule "no digits in names" and the code naming rule for `vetra/` apply to the module, the enum and every identifier, so the module is `supervisor_sync`, the registry enum is `supervisor_sync_error` and the error prefix is `ERR_SSYNC_`. The document file name keeps the requested `std-ring0-synchronizers-library.md` (a document name, not a code name). Open question `R15-R0S-07`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard and to strict snake_case ([`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md); type names, enum variants and type parameters use the default of `R11-NAME-01..03`, snake_case). Names defined by other libraries (`AtomicU64`, `MemoryOrder`, `Result`) are written exactly as those libraries define them. Traditional dunder syntax is forbidden in user code; the engine dunders appear only in prose, tables and as registered bindings.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model)**: Vetra is Hyper-Async. In this library an operation is either `COMPUTE` (a bounded, wait-free or bounded-retry instruction sequence on the calling CPU, never parks) or `ASYNC` (it only *registers* work and returns a ticket or `$handle`; completion arrives by counter and callback through `$intr` / `$intr_cycle`). There is **no blocking class**. The `SYNC-GATE` calls are exactly the single-attempt forms (`*_once`) of Sections 3 to 6: each is one atomic publish and obeys the Non-Blocking Contract NB-01..NB-10 ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 15.8) and IB-01..IB-06 ([`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Sections 18.8, 18.9). Section 1.2 tabulates every group.
- **NOTE (verification)**: the x86-64 forms were assembled with GNU `as` and **executed natively** on a multi-threaded user-mode harness (litmus tests, commit gate, dependency counter, bounded ring, seqlock, mailbox, 128-bit CAS; results in Section 20, code in [`../../vetra/x86_64/6-std-systems-net-db-crypto-science-backend-devtools-graphs.md`](../../vetra/x86_64/6-std-systems-net-db-crypto-science-backend-devtools-graphs.md) 6.22). AArch64 and RISC-V forms were **assembled only** (clang 21.1.8; code in [`../../vetra/vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md) 3.7). Nothing ran in ring 0, on AArch64 or on RISC-V hardware; every such claim is marked `not run on the host`. Facts about closed or fast-moving operating-system interfaces are quoted from public documentation and marked `verify` where the exact name, version or value was not checked.

## Table of contents
1. Architecture, scope, the ring-0 contract (RS-01..RS-10) & execution classes
2. Progress guarantees and bounded step rules per primitive
3. Commit gates: single-word and double-word compare-and-swap (`$std::systems::supervisor_sync::gate`)
4. Counters, dependency counters (joins) and generation counters (`::count`)
5. Lock-free stacks, mailboxes and bounded rings (`::ring`)
6. Seqlocks, latches and bounded optimistic readers (`::seq`)
7. Epoch and hazard reclamation with asynchronous grace periods (`::reclaim`)
8. IPI and TLB-shootdown protocols as asynchronous acknowledged operations (`::ipi`)
9. Interrupt masking, per-CPU data, IRQL/priority ladders, nesting and NMI rules (`::critical`, `::percpu`)
10. Per-architecture reference: x86-64, AArch64, RISC-V and the other targets
11. Per-OS reference: Linux, Windows NT, XNU, FreeBSD, bare metal
12. Deliberately NOT provided, with the non-blocking replacement of each
13. Mapping onto Vetra constructs and onto the dunders served
14. The library surface for synchronous tasks (the `SYNC-GATE` class)
15. State machines (`$stmac`)
16. Typed error model (`supervisor_sync_error`, `E11060..E11079`)
17. Unified `$export` manifest
18. Ownership, thread-safety & complexity
19. Equivalent features in other systems and migration table
20. Verification on this host (native x86-64 results, assembled-only items)
21. Testing & benchmark guidance
22. Threat model and honest limits
23. PENDING register (`R15-R0S-nn`)
24. Implementation status
25. Worked examples
26. Addendum export declarations (`$export`)

---

# 1. ARCHITECTURE, SCOPE, THE RING-0 CONTRACT (RS-01..RS-10) & EXECUTION CLASSES

`$std::systems::supervisor_sync` is the lowest layer of the supervisor side of Vetra. It builds on the architecture atomics and fences of [`$std::sync`](../core/std-sync-library.md) (`MemoryOrder`, `MemScope`, ISA lowering table 2.3, lock-free structures 3, reclamation 3.5, seqlock 6.2) and removes from them everything that can wait, then adds the ring-0-only parts (IPI, TLB, masking, per-CPU, priority ladders). It is used by the interrupt layer ([`std-interrupts-library.md`](std-interrupts-library.md) top halves, IPIs, Section 12), the microkernel layer ([`std-kernel-library.md`](std-kernel-library.md): CDT revocation poison, page-table publish, notification word, run queues) and the execution engine's ring-0 `__pipeline__`.

| Sub-namespace | Responsibility | Section |
| :--- | :--- | :-: |
| `$std::systems::supervisor_sync::gate` | single-attempt and bounded single/double-word CAS commit, tagged pointers and indices | 3 |
| `$std::systems::supervisor_sync::count` | wait-free counters, dependency counters (join), generation counters, per-CPU striped counters | 4 |
| `$std::systems::supervisor_sync::ring` | bounded MPMC ring, SPSC ring, tagged lock-free stack, inbox stack, single-slot mailbox | 5 |
| `$std::systems::supervisor_sync::seq` | sequence cell, latch cell, bounded readers | 6 |
| `$std::systems::supervisor_sync::reclaim` | epoch domain, hazard slots, retire-with-callback | 7 |
| `$std::systems::supervisor_sync::ipi` | asynchronous acknowledged IPI calls, TLB shootdown tickets | 8 |
| `$std::systems::supervisor_sync::critical` | bounded masking section, context and level checks | 9 |
| `$std::systems::supervisor_sync::percpu` | per-CPU slots and indices | 9 |
| `$std::systems::supervisor_sync::arch` | feature probe (`cx16`, `lse`, `lse2`, `zacas`, `invlpgb`) and the lowering tables | 10 |

## 1.1 The ring-0 contract (RS-01..RS-10)

This is the one normative statement of "non-blocking at ring 0". "Blocking" means a CPU stops making progress on its own work while it waits for another CPU, another context, a lock holder or a device, or runs an unbounded loop. It extends NB-01..NB-10 to the supervisor; where a rule restates an NB rule it cites it.

| Rule | Statement |
| :--- | :--- |
| RS-01 | **No waiting.** No primitive sleeps, parks a core (`hlt`, `wfi`, `wfe`, `mwait`), spins for another party, or loops on the state of another CPU. Every call returns in a bounded number of its own steps with a result **or a failure result** (never "later"). |
| RS-02 | **Progress is declared.** Every primitive states wait-free, lock-free or obstruction-free and a numeric step bound (table in Section 2). A primitive with no bound is not admitted to the library. |
| RS-03 | **Gates are commits, not computations** (NB-02). All computation is done into a private staging object first; the gate is one atomic publish (CAS, exchange, release store). |
| RS-04 | **Bounded retry with an explicit failure result** (NB-01, NB-05). A retry loop exists only in a `*_bounded` form with a compile-time budget; when the budget is spent the call returns `ERR_SSYNC_BOUND_EXCEEDED` (or the primitive's own failure) and **the caller falls back to the asynchronous path**; it never retries without bound and never waits. |
| RS-05 | **Gates do not nest** and a context holds at most one gate (NB-07). A gate never calls another gate. |
| RS-06 | **Context legality is part of the signature.** Each primitive declares the contexts it may run in (`thread`, `soft_irq`, `hard_irq`, `nmi`); calling it elsewhere is `ERR_SSYNC_CONTEXT_FORBIDDEN` (debug) or a compile-time diagnostic (`@sync_gate`, `R15-R0S-03`). Because nothing waits, every primitive in the table of Section 9.4 marked `nmi` can be used from an NMI. |
| RS-07 | **Masking is a bounded critical section, never a synchronizer.** Interrupt masking brackets at most `CRITICAL_INSN_MAX` instructions of straight-line code with no loop, no call that may wait, no ack wait (Section 9). It protects per-CPU data from the local interrupt, nothing else. |
| RS-08 | **Remote CPUs are never waited for** (RS-01 applied to IPIs). An IPI or TLB shootdown is *posted*, acknowledged by decrementing a dependency counter, and completed by a callback that runs on the last acknowledger (Section 8). The initiator returns immediately with a ticket. |
| RS-09 | **Reclamation is asynchronous.** `retire` enqueues the object with a callback; the callback runs after the grace period elapsed. No writer waits for readers, no reader waits for a writer (Section 7). |
| RS-10 | **Output never depends on arrival order or fairness** (NB-06). Where ordering is observable (the `__pipeline__` waitlist, the symbol/module commit order) it is decided by a key; the primitives guarantee no starvation-free fairness and the library never promises it. |

## 1.2 Execution class of every API group

| API group | Class | Notes |
| :--- | :--- | :--- |
| `gate_cas_once_u64/u128`, `tagged_cas_once` | `COMPUTE` + `SYNC-GATE` | one atomic RMW, wait-free in steps; the commit of Section 14 |
| `gate_update_bounded_u64/u128` | `COMPUTE` | at most `GATE_RETRY_MAX` attempts; not itself a `SYNC-GATE` (NB-01 allows one attempt); used in supervisor top/bottom halves |
| `wait_free_counter`, `dep_counter::arrive`, `generation_counter` | `COMPUTE` + `SYNC-GATE` | one RMW on LSE/x86/RISC-V AMO; bounded LL/SC loop on AArch64 v8.0 |
| `spsc_ring`, `mailbox`, `inbox_stack::push`, `take_all` | `COMPUTE` | wait-free (SPSC, mailbox, `take_all`), bounded lock-free (push) |
| `bounded_ring::try_push/try_pop`, `tagged_stack::push/pop` | `COMPUTE` | bounded claim loop; fail fast with `ring_full`, `ring_empty`, `slot_not_ready`, `bound_exceeded` |
| `seq_cell::write_begin_once/write_end`, `seq_cell::read_bounded` | `COMPUTE` | writer: one CAS, fails when another writer is active; reader: obstruction-free, bounded |
| `epoch_domain::pin/unpin/retire` | `COMPUTE` | wait-free |
| `epoch_domain::advance`, `poll_reclaim` | `COMPUTE` | `O(ncpu)` bounded scan + one CAS; callbacks run in bounded batches |
| `ipi_call_async`, `tlb_shootdown_async`, `ticket::poll` | `ASYNC` | posted; completion by dependency counter + callback (`$intr`) |
| `critical_enter/exit` | `COMPUTE` | `cli`/`sti`, `msr daifset`, `csrrci` pairs; `<= CRITICAL_INSN_MAX` instructions between |
| `percpu` access | `COMPUTE` | wait-free; thread must not migrate (masking or priority raise, Section 9.2) |
| barriers (`$fence`) | `COMPUTE`; `SYNC-GATE` only for `MemScope::System` MMIO/DMA drains | as [`std-sync-library.md`](../core/std-sync-library.md) 2.1 |

---

# 2. PROGRESS GUARANTEES AND BOUNDED STEP RULES PER PRIMITIVE

Vocabulary as in [`std-sync-library.md`](../core/std-sync-library.md) 1.1: **wait-free** (every call finishes in a bounded number of its own steps whatever the other CPUs do), **lock-free** (some call always finishes; a single call may need a bounded number of retries, after which it reports failure here), **obstruction-free** (a call finishes if it runs in isolation; here bounded, so it reports failure instead of looping). Budgets are `$const` values (`GATE_RETRY_MAX = 8`, `RING_RETRY_MAX = 16`, `SEQ_RETRY_MAX = 32`, `EPOCH_CPU_MAX = 1024`, `CRITICAL_INSN_MAX = 64`; defaults, **PENDING `R15-R0S-01`**); a budget times the memory operations of one attempt stays below `gate_ops_max` (256, NB-01).

| Primitive | Guarantee | Step bound (own steps) | Failure result | Contexts | x86-64 | AArch64 (LSE / LL-SC) | RISC-V |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `gate_cas_once_u64` | wait-free | 1 CAS | `lost_race` (value in result) | all incl. `nmi` | `lock cmpxchg` | `casal` / `ldaxr; stlxr` once | `lr.d.aq; sc.d.rl` once (Zacas `amocas.d`) |
| `gate_cas_once_u128` | wait-free | 1 double CAS | `lost_race` | all incl. `nmi` | `lock cmpxchg16b` (CX16) | `caspal` / `ldaxp; stlxp` once | Zacas `amocas.q`, else packed form |
| `gate_update_bounded_*` | lock-free | `<= GATE_RETRY_MAX` CAS | `ERR_SSYNC_BOUND_EXCEEDED` | thread, soft_irq, hard_irq, nmi (budget small) | as above | as above | as above |
| `wait_free_counter::add` | wait-free | 1 RMW | none | all incl. `nmi` | `lock xadd` | `ldaddal` (LSE); lock-free `<= RING_RETRY_MAX` loop on LL/SC | `amoadd.{w,d}` |
| `dep_counter::arrive` | wait-free | 1 RMW | `ERR_SSYNC_OVER_ARRIVAL` | all incl. `nmi` | `lock xadd` | `ldaddal` / LL/SC loop | `amoadd.w.aqrl` |
| `generation_counter::bump` | wait-free | 1 RMW | none | all | `lock xadd` | `ldadd` | `amoadd` |
| `spsc_ring::push/pop` | wait-free | `O(1)`, 2 loads + 1 store | `ring_full` / `ring_empty` | all incl. `nmi` (producer or consumer role fixed per CPU) | plain `mov` (TSO) | `ldar`, `stlr` | `fence` + `ld`/`sd` |
| `bounded_ring::try_push/try_pop` | lock-free claim; non-blocking (head-of-line `slot_not_ready` possible, Section 22) | `<= RING_RETRY_MAX` claim attempts | `ring_full`, `ring_empty`, `slot_not_ready`, `bound_exceeded` | thread, soft_irq, hard_irq, nmi | `lock cmpxchg` claim + `mov` publish | `cas` claim + `stlr` publish | LR/SC claim + `fence rw,w; sd` |
| `tagged_stack::push/pop` | lock-free | `<= GATE_RETRY_MAX` double CAS | `bound_exceeded` | thread, soft_irq, hard_irq (not nmi: ABA window, Section 5.3) | `cmpxchg16b` | `caspal` | packed 64-bit index + generation |
| `inbox_stack::push` / `take_all` | lock-free bounded / wait-free | `<= GATE_RETRY_MAX` CAS / 1 exchange | `bound_exceeded` / none | all incl. `nmi` | `lock cmpxchg` / `xchg` | `casal` / `swpal` | LR/SC / `amoswap.d.aqrl` |
| `mailbox::post` / `take` | wait-free | 1 CAS / 1 exchange | `mailbox_full` | all incl. `nmi` | `lock cmpxchg` / `xchg` | `casal` / `swpal` | LR/SC / `amoswap.d.aqrl` |
| `seq_cell::write_begin_once` | wait-free | 1 CAS | `ERR_SSYNC_SEQ_WRITER_ACTIVE` | thread, soft_irq, hard_irq, nmi (loser returns) | `lock cmpxchg` | `casal` + `dmb ishst` | LR/SC + `fence w,w` |
| `seq_cell::read_bounded` | obstruction-free | `<= SEQ_RETRY_MAX` attempts | `ERR_SSYNC_BOUND_EXCEEDED` | all incl. `nmi` | plain `mov` loads (TSO) | `ldar` + `dmb ishld` | `fence r,r` |
| `latch_cell::read_bounded` | obstruction-free (writers never delay a reader by more than one retry per write) | `<= SEQ_RETRY_MAX` | `ERR_SSYNC_BOUND_EXCEEDED` | all incl. `nmi` | as seqlock | as seqlock | as seqlock |
| `epoch_domain::pin/unpin` | wait-free | 1 store + 1 fence-class op | none | thread, soft_irq, hard_irq, nmi | `mov` / `xchg` | `stlr` / `dmb ish` | `fence rw,rw` |
| `epoch_domain::retire` | wait-free | 1 SPSC push (per-CPU) | `ERR_SSYNC_RETIRE_QUEUE_FULL` | all incl. `nmi` | as `spsc_ring` | as `spsc_ring` | as `spsc_ring` |
| `epoch_domain::advance` | lock-free | `<= EPOCH_CPU_MAX` loads + 1 CAS | `ERR_SSYNC_EPOCH_BEHIND` | thread, soft_irq | loads + `lock cmpxchg` | loads + `casal` | loads + LR/SC |
| `ipi_call_async` / `tlb_shootdown_async` | wait-free post | 1 doorbell write per target mask word | `ERR_SSYNC_IPI_TARGET_OFFLINE` | thread, soft_irq, hard_irq | x2APIC ICR `wrmsr` / APIC MMIO | `ICC_SGI1R_EL1` write / `tlbi *is` | SBI `sbi_send_ipi` ecall / IMSIC write |
| `critical_enter/exit` | wait-free | `<= CRITICAL_INSN_MAX` instructions | `ERR_SSYNC_CRITICAL_TOO_LONG` (debug) | thread, soft_irq, hard_irq | `pushfq; cli` / `popfq`-class | `mrs daif; msr daifset` | `csrrci sstatus` |

AArch64 LL/SC (ARMv8.0 without LSE): a failed `stxr` retries, so counters and `dep_counter::arrive` are **lock-free with a bound**, not wait-free; the bound is `RING_RETRY_MAX`, and on exhaustion the call returns `ERR_SSYNC_BOUND_EXCEEDED` through the `*_bounded` form. With `FEAT_LSE` they are wait-free. The probe `arch::has_lse()` selects the form at boot. `not run on the host`.

---

# 3. COMMIT GATES: SINGLE-WORD AND DOUBLE-WORD COMPARE-AND-SWAP (`$std::systems::supervisor_sync::gate`)

A **commit gate** is the one atomic publish of a fully staged object (RS-03): a pointer, a packed `{index, generation}`, a state pointer, a page-table entry. It is the primitive behind the platform gates "per-shard symbol-table epoch CAS", "state-machine transition (one CAS of the active state pointer)" ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) 15.10.1) and "atomic `__pipeline__` waitlist slot commit" ([`../../engines/execution-engine.md`](../../engines/execution-engine.md) 17.1).

```vetra
$enum: gate_outcome : u8 {
    committed = 0,        # the word held `expected` and now holds `desired`
    lost_race = 1,        # the word held another value (returned in `observed`); nothing was written
    bound_exceeded = 2,   # bounded form only: the budget was spent; nothing was written
    stale_tag = 3         # tagged form only: pointer matched, generation did not
}

$struct: gate_result_u64 { gate_outcome outcome; u64 observed; }
$struct: gate_result_u128 { gate_outcome outcome; u64 observed_lo; u64 observed_hi; }

$struct: step_budget { u32 retries_max; }                                    # compile-time constant at every call site
$const: u32 GATE_RETRY_MAX <- 8u32;

$struct: tagged_u64 { u32 index; u32 generation; }                           # packed into one 64-bit word: index in the low half
$struct: tagged_ptr { u64 pointer; u64 generation; }                         # 16-byte aligned, one double-word CAS

$fn:"gate_cas_once_u64"(&AtomicU64 word, u64 expected, u64 desired) -> gate_result_u64;             # SYNC-GATE, wait-free, 1 attempt
$fn:"gate_cas_once_u128"(&AtomicU128 word, u128 expected, u128 desired) -> gate_result_u128;         # SYNC-GATE, requires arch::has_cas128()
$fn:"gate_update_bounded_u64"(&AtomicU64 word, step_budget budget, $fn(u64) -> Option[u64] pure_update) -> Result[u64, supervisor_sync_error];
$fn:"tagged_cas_once"(&AtomicU128 word, tagged_ptr expected, u64 desired_pointer) -> gate_result_u128;   # generation + 1 on success
$fn:"tagged_index_cas_once"(&AtomicU64 word, tagged_u64 expected, u32 desired_index) -> gate_result_u64;  # 64-bit fallback where no 128-bit CAS exists
```

**Rules.**
- `pure_update` of `gate_update_bounded_u64` is a pure `O(1)` function of the loaded value (no memory access, no call that may wait, no allocation); the compiler checks this with `vetra check --gates` (NB-09, `@sync_gate`, `R15-R0S-03`). On `lost_race` the loop re-applies it to the **observed** value; after `budget.retries_max` failed attempts it returns `Err(ERR_SSYNC_BOUND_EXCEEDED)` and **the caller leaves the gate** and retries as an asynchronous continuation (the retry loop lives outside the gate, exactly as the compiler engine does for shard commits).
- `gate_cas_once_*` never loops. A weak LL/SC reservation loss is reported as `lost_race` (the returned `observed` may equal `expected`; the caller treats the attempt as failed). On x86-64 and AArch64 LSE the instruction is strong.
- **Alignment**: a 128-bit word is 16-byte aligned (`#GP` on x86-64, alignment fault on AArch64); misuse is `ERR_SSYNC_UNALIGNED`. Reservation-granule rule: on LL/SC cores a gated word owns its granule (up to the `CTR_EL0.ERG` size, 2 KiB worst case); the library places every gated word in its own cache line (`CACHE_LINE_PAD`).
- **ABA**: a double-word `tagged_ptr` increments `generation` on every successful publish (wrap `2^64`, unreachable in practice). On targets without a double-word CAS (RISC-V without Zacas, 32-bit parts) `tagged_u64` carries a 32-bit generation and **must** be combined with epoch reclamation (Section 7), because a 32-bit generation can wrap (Section 22).
- **Memory order**: the success order is `AcqRel`, the failure order `Acquire` (the loaded `observed` may be dereferenced after a failed attempt); `AtomicU64::compare_exchange` of [`std-sync-library.md`](../core/std-sync-library.md) 2.2 is the same operation with explicit orders.
- Page-table entries are gated with the same call: `gate_cas_once_u64(&entry, old_pte, new_pte)` is the single entry publish that precedes the TLB step of Section 8 (`vmem.pin`/`vmem.unpin`, [`../../platform/vbf/6-operation-set.md`](../../platform/vbf/6-operation-set.md) E1/E2).
- `stmac.step` (VBF operation `E3`, "single CAS commit") lowers to `gate_cas_once_u64` on the state pointer of the machine.

---

# 4. COUNTERS, DEPENDENCY COUNTERS (JOINS) AND GENERATION COUNTERS (`::count`)

```vetra
$class: "wait_free_counter" {
    $field: AtomicU64 value;
    $fn:"new"(u64 initial) -> wait_free_counter;
    $fn:"add"(u64 delta) -> u64;                       # COMPUTE, wait-free: returns the PREVIOUS value (lock xadd / ldadd / amoadd)
    $fn:"load"() -> u64;                               # COMPUTE, wait-free (a snapshot, not a barrier)
}

$enum: arrival : u8 { more_outstanding = 0, last_arriver = 1 }

$class: "dep_counter" {
    $field: AtomicU32 pending;
    $fn:"new"(u32 pending) -> dep_counter;
    $fn:"arrive"() -> Result[arrival, supervisor_sync_error];    # SYNC-GATE, wait-free: ERR_SSYNC_OVER_ARRIVAL when it was already 0
    $fn:"add_pending"(u32 more) -> Result[$void, supervisor_sync_error];   # only while the owner still holds one arrival; ERR_SSYNC_OVER_ARRIVAL otherwise
}

$class: "generation_counter" {
    $field: AtomicU64 value;
    $fn:"bump"() -> u64;                               # COMPUTE, wait-free: returns the new generation
    $fn:"current"() -> u64;
}

$class: "striped_counter" {                            # per-CPU slots, no shared line
    $fn:"add"(u64 delta) -> $void;                     # COMPUTE, wait-free on the local slot
    $fn:"sum"() -> u64;                                # COMPUTE: O(ncpu) loads, a racy snapshot
}
```

- **Join (NB-03)**: `dep_counter::arrive` is the only join of the library. The task whose `arrive()` returns `last_arriver` runs the continuation; no CPU ever waits for the others. The owner of a join pre-counts one extra arrival for itself (`pending = n + 1`) and performs it after publishing the staging object, so a continuation can never run before the object is complete. Over-arrival (`pending` already `0`) is a programming error reported as `ERR_SSYNC_OVER_ARRIVAL`; the counter is not left negative (the RMW result is inspected and the value corrected by the caller that observed it; verified natively, Section 20).
- **Threshold crossing**: `wait_free_counter::add` returns the previous value, so exactly one caller observes `previous + delta >= threshold` for an increment of 1 (`__vm_tierup__` invocation counters: exactly one routine requests the tier-up).
- **Memory order**: `arrive` is `AcqRel` (the last arriver acquires every earlier arriver's writes, each arriver releases its own); `add` on a statistics counter may be `Relaxed`.
- **Generation counters** order *epochs of validity* (capability slot reuse, `__vetragot__` rekey epochs): readers compare a stored generation with the current one; a bump is one RMW and never waits for readers.

---

# 5. LOCK-FREE STACKS, MAILBOXES AND BOUNDED RINGS (`::ring`)

## 5.1 Bounded ring (Vyukov sequence-stamped) and SPSC ring

```vetra
$enum: ring_status : u8 { ok = 0, ring_full = 1, ring_empty = 2, slot_not_ready = 3, bound_exceeded = 4 }

$class: "bounded_ring"[elem] {                          # multi-producer multi-consumer, capacity = power of two
    $fn:"new"(u32 capacity_pow2, &$vmem_region storage) -> Result[bounded_ring[elem], supervisor_sync_error];   # no allocation: storage is given (ERR_SSYNC_UNALIGNED if not 64-aligned)
    $fn:"try_push"(elem value) -> ring_status;          # COMPUTE, <= RING_RETRY_MAX claim attempts
    $fn:"try_pop"() -> Result[elem, ring_status];
    $fn:"depth_hint"() -> u32;                          # racy
}

$class: "spsc_ring"[elem] {                             # one producer CPU, one consumer CPU: wait-free
    $fn:"push"(elem value) -> ring_status;              # ok | ring_full
    $fn:"pop"() -> Result[elem, ring_status];           # ok | ring_empty
}
```

Layout of the verified x86-64 form (Section 20): `enq_pos` at offset 0 and `deq_pos` at offset 64 (separate lines), `mask` at 128, `cells*` at 136; a cell is `{ u64 seq; u64 data }` (16 B). Protocol: a producer reads `enq_pos`, loads `cell.seq` (acquire); `seq - pos == 0` means free, `< 0` means full, `> 0` means another producer advanced (reload `pos`); it claims the position with one CAS of `enq_pos`, stores the payload, and publishes `seq = pos + 1` with a release store. A consumer mirrors this with `seq - (pos + 1)` and publishes `seq = pos + capacity`. A failed claim re-reads the position that the failed CAS returned. After `RING_RETRY_MAX` attempts the call returns `bound_exceeded`.

- **Non-waiting by construction**: a producer or consumer never waits for another. A producer that claimed a position and was then interrupted or preempted delays *that cell only*; a consumer that reaches that cell gets `slot_not_ready` and returns (head-of-line delay for the consumers, never a wait). The caller treats `slot_not_ready`, `ring_full`, `ring_empty` and `bound_exceeded` as "not now": it registers an asynchronous retry or a `Pending` handle (NB-05). This is why the structure is classified *non-blocking* (no waiting) but is **not** claimed to be strictly lock-free for the full/empty answers (Section 22).
- **NMI**: pushing from an NMI that interrupted a producer of the same ring between claim and publish is safe (the NMI claims the next position; the interrupted cell stays `slot_not_ready` until the producer resumes). The NMI never waits.
- Per-CPU rings: the top half appends to its own CPU's `spsc_ring` (single producer = the local top half, single consumer = the bottom half on that CPU or a drain task); this is the ring of [`../../engines/execution-engine.md`](../../engines/execution-engine.md) 17.1 ("top-half ISR vector acknowledgement + SPSC ring append").

## 5.2 Mailbox and inbox stack (messaging handoff)

```vetra
$class: "mailbox"[elem] {                               # single slot, 0 = empty, handoff by messaging
    $fn:"post"(elem message) -> Result[$void, supervisor_sync_error];   # SYNC-GATE: one CAS(0 -> message); Err(ERR_SSYNC_RING_FULL) when occupied: the sender falls back to async
    $fn:"take"() -> Option[elem];                       # SYNC-GATE: one exchange(slot, 0): the receiver never waits for a sender
}

$class: "inbox_stack"[node] {                           # many producers push, one consumer takes everything
    $fn:"push"(&node n) -> Result[$void, supervisor_sync_error];        # lock-free CAS on the head, <= GATE_RETRY_MAX
    $fn:"take_all"() -> Option[&node];                  # wait-free: exchange(head, null); the consumer reverses the list privately (O(n), not part of the gate)
}
```

A mailbox is the ring-0 form of "send a message to a CPU or to the `__pipeline__` bottom half instead of touching its data": the owner is the only consumer, the message is a pointer to an immutable staged object, delivery is exactly once (Section 20: 500,000 messages, sums equal). `inbox_stack` is the form of the Linux `llist` pattern (`llist_add` + `llist_del_all`): the consumer detaches the whole list with one exchange, so the classic pop-side ABA problem does not exist.

## 5.3 Tagged lock-free stack (Treiber, double-word tag)

```vetra
$class: "tagged_stack"[node] {                          # free lists: slab pages, retire lists, waitlist nodes
    $field: AtomicU128 head;                            # {top pointer, generation}
    $fn:"push"(&node n) -> Result[$void, supervisor_sync_error];       # lock-free, <= GATE_RETRY_MAX double CAS
    $fn:"pop"() -> Result[Option[&node], supervisor_sync_error];       # ERR_SSYNC_BOUND_EXCEEDED when the budget is spent
}
```

The `{top, generation}` pair defeats ABA on `pop` (the generation changes on every push and pop). `pop` reads `top->next` before the CAS, so a node must not be unmapped while another CPU may still read it: nodes live in memory that is never returned to the page allocator while the stack exists (slabs) or are protected by Section 7. **Not legal in an NMI** that can interrupt a `pop` on the same CPU between the read of `top->next` and the CAS (the NMI could pop and free the node; with the generation the CAS fails safely, but `top->next` was read from a node the NMI may have recycled; nodes therefore must be type-stable memory). AArch64 uses `caspal` or `ldaxp`/`stlxp`, never a plain `ldp` as the compare operand without `casp` validation ([`../../vetra/vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md) 3.3).

---

# 6. SEQLOCKS, LATCHES AND BOUNDED OPTIMISTIC READERS (`::seq`)

```vetra
$class: "seq_cell"[t: Copy] {                           # t is trivially copyable, no interior pointers, <= 128 bytes recommended
    $field: AtomicU64 sequence;                         # odd = a writer is inside
    $field: t slot;
    $fn:"write_begin_once"() -> Result[seq_token, supervisor_sync_error];   # SYNC-GATE: one CAS even -> odd; Err(ERR_SSYNC_SEQ_WRITER_ACTIVE) for the loser, who does not wait
    $fn:"write_end"(seq_token token, t value) -> $void;                      # copies the payload, then release-stores sequence + 1 (back to even)
    $fn:"read_bounded"(step_budget budget) -> Result[t, supervisor_sync_error];   # obstruction-free, <= budget attempts, then ERR_SSYNC_BOUND_EXCEEDED
}

$class: "latch_cell"[t: Copy] {                         # two copies; readers pick the copy NOT being written; NMI-safe lookups
    $fn:"write"(t value) -> Result[$void, supervisor_sync_error];           # single writer: bump, write copy 0, bump, write copy 1
    $fn:"read_bounded"(step_budget budget) -> Result[t, supervisor_sync_error];
}
```

- **Writer exclusion without waiting**: a conventional seqlock needs the writers serialised by a lock; here the second writer simply **fails** (`write_begin_once` returns an error) and goes the asynchronous way (it posts its update to the owner's mailbox, Section 5.2). A single-owner cell (per-CPU data, an engine singleton updated by one supervisor task) never fails.
- **Reader**: load `sequence` (acquire); an odd value or a value change after copying forces a retry, at most `SEQ_RETRY_MAX` times; then `ERR_SSYNC_BOUND_EXCEEDED` and the caller reads from the last published immutable snapshot or asks asynchronously. A reader writes no shared line, so it scales; a writer that writes continuously can starve a reader, which is reported (bound exceeded), not hidden.
- **Ordering**: writer: odd store, then a store-store barrier (`dmb ishst` / `fence w,w`; nothing on x86-64), payload stores, release store of the even value. Reader: acquire load of `sequence`, payload loads, a load-load barrier (`dmb ishld` / `fence r,r`; nothing on x86-64), reload of `sequence`. Verified natively on x86-64: 2,000,000 writes against three bounded readers, **zero** torn reads accepted (Section 20).
- **Latch** (the Linux `seqcount_latch` pattern): the lowest bit of the sequence selects which copy a reader uses; the writer updates the copy the readers are *not* using, so a reader is delayed by at most one write; used where the reader may be an NMI that interrupted the writer on the same CPU (a plain seqlock reader would then spin forever on the odd value; this one cannot, and the bound still applies).
- A cell holding a pointer publishes it only as a whole word read once (`read_bounded` of a pointer cell never dereferences before the sequence check passed).

---

# 7. EPOCH AND HAZARD RECLAMATION WITH ASYNCHRONOUS GRACE PERIODS (`::reclaim`)

Lock-free structures and immutable-table publication (`__vmem_slabs__`, `__vm_osr_map__`, `__vetragot__` entries, hook chains) need to know when no CPU can still hold the old version. The library provides **no `synchronize`**: a writer never waits for readers (RS-09).

```vetra
$struct: epoch_guard { u32 cpu; u64 epoch; }                        # returned by pin; unpin consumes it

$class: "epoch_domain" {
    $fn:"new"(u32 ncpu, &$vmem_region storage) -> Result[epoch_domain, supervisor_sync_error];
    $fn:"pin"() -> epoch_guard;                                      # COMPUTE, wait-free: per-CPU slot <- (global epoch << 1) | 1, then a full fence-class op
    $fn:"unpin"(epoch_guard g) -> $void;                             # COMPUTE, wait-free: slot <- quiescent (low bit 0), release
    $fn:"retire"(&$void object, $fn(&$void) -> $void callback) -> Result[$void, supervisor_sync_error];   # COMPUTE, wait-free: push on the per-CPU retire ring tagged with the current epoch
    $fn:"advance"() -> Result[u64, supervisor_sync_error];           # COMPUTE: all ACTIVE slots in the current epoch? one CAS global+1; else Err(ERR_SSYNC_EPOCH_BEHIND)
    $fn:"poll_reclaim"(u32 batch_max) -> u32;                        # COMPUTE: runs callbacks of objects retired at epoch <= global - 2, at most batch_max; returns the count
}
```

- **Protocol**: an object unlinked at epoch `e` can be freed when the global epoch reached `e + 2`, i.e. when two successful `advance` calls happened after the unlink, because `advance` succeeds only when every *pinned* CPU already runs in the current epoch. `advance` and `poll_reclaim` are driven by the bottom half (`$intr_cycle` tick or a `$tc` background task); **nobody waits** for them: `retire` returns at once and the memory is simply freed later (this is the "zero stop-the-world EBR" of `__vetragot__`'s `$zero_stw_ebr` key).
- **A stalled reader delays reclamation, never a writer**: a CPU that stays pinned prevents `advance` (`ERR_SSYNC_EPOCH_BEHIND`), the retire rings grow, and when a ring is full `retire` returns `ERR_SSYNC_RETIRE_QUEUE_FULL` (the caller keeps the object linked-and-retired in its own staging list and retries asynchronously). The pinned section is bounded by the same rule as interrupt masking: it contains no wait (RS-01), so a stall means a long computation, which the supervisor diagnoses (`ERR_SSYNC_CRITICAL_TOO_LONG` in debug).
- **Hazard slots** (`hazard_slots`, per-CPU pointers published before use and validated by a reload) are the alternative when a reader may be pinned for long (bounded garbage `O(H * N)`); the API is that of [`std-sync-library.md`](../core/std-sync-library.md) 3.5 `HazardDomain` restricted to its lock-free calls.
- **Idle and offline CPUs** hold the quiescent value and never block `advance` (the verified semantic test of Section 20: an idle slot is ignored; an active CPU still in epoch 4 blocks the advance to 6 from 5).
- **Callbacks** run in the bottom half, never in the retiring context, never inside a gate, and they must not wait (they may retire more objects).

---

# 8. IPI AND TLB-SHOOTDOWN PROTOCOLS AS ASYNCHRONOUS ACKNOWLEDGED OPERATIONS (`::ipi`)

The usual implementations (Linux x86 `flush_tlb_multi`, XNU x86 `pmap_flush_tlbs`, FreeBSD `smp_masked_invlpg`, Windows IPI packets, and the `wait` forms of `smp_call_function`) make the **initiator spin until every target acknowledged**. That is a wait on remote CPUs (RS-08) and, with interrupts masked on a target, an unbounded one. This library never does that.

```vetra
$struct: ipi_ticket { u64 id; &dep_counter acks; u32 target_count; }
$struct: tlb_range { u64 start; u64 end; u16 address_space_tag; bool global; }

$class: "ipi_service_async" {
    $fn:"call_async"(&$list[u32] cpus, u32 handler_id, u64 argument, $fn(u64) -> $void on_complete) -> Result[ipi_ticket, supervisor_sync_error];   # ASYNC: posts, returns at once
    $fn:"tlb_shootdown_async"(&tlb_range range, &$list[u32] cpus, $fn(u64) -> $void on_complete) -> Result[ipi_ticket, supervisor_sync_error];   # ASYNC
    $fn:"poll"(&ipi_ticket t) -> Result[$void, supervisor_sync_error];   # COMPUTE: Ok when the counter is 0, Err(ERR_SSYNC_ACK_PENDING) otherwise (never waits)
}
```

**Protocol (`shootdown_fsm`, Section 15).**
1. *Stage*: the initiator builds the new page-table entry privately.
2. *Publish* (SYNC-GATE): `gate_cas_once_u64` on the entry; this is the only gate. From this instant new translations use the new entry.
3. *Local invalidate*: `invlpg` / `tlbi ...is` / `sfence.vma` for the local CPU.
4. *Post*: allocate a ticket whose `acks` is a `dep_counter` with `target_count + 1` pending (the extra one belongs to the initiator); write one doorbell per target (x2APIC ICR, `ICC_SGI1R_EL1`, SBI IPI). The initiator then performs its own arrival and **returns the ticket**. It spins on nothing.
5. *Remote ack*: each target's IPI top half invalidates its own TLB (O(1) instructions, no allocation, no wait) and calls `acks.arrive()`. A target that had interrupts masked acknowledges as soon as it unmasks; the initiator is not delayed by that.
6. *Complete*: the CPU whose `arrive()` returns `last_arriver` calls `on_complete(ticket.id)` from its top half **only to enqueue the continuation** into the `__pipeline__` bottom half (it does not run the continuation inline). The continuation is what may release the old frame: **a frame that was mapped before the change must not be reused or freed until `on_complete` has run** (deferred free, Section 22).

Where the hardware broadcasts the invalidation (AArch64 `tlbi ...is` + `dsb ish`; AMD `invlpgb` + `tlbsync` on parts with CPUID `Fn8000_0008.EBX[3]`; RISC-V via SBI RFENCE), there are no IPIs: the ticket has zero targets, the `dsb ish` (or `tlbsync`) is the SYNC-GATE's completion barrier and `on_complete` is enqueued immediately. `dsb ish` waits for the *local* completion of the broadcast, a bounded hardware operation, and is the one barrier the platform lists as a gate (`dsb ishst; tlbi vae1is; dsb ish; isb`).

**Timeout is not a wait.** The kernel library's `ERR_KERNEL_TLB_SHOOTDOWN_TIMEOUT` ([`std-kernel-library.md`](std-kernel-library.md) Section 3, 9) stays the *report* of a ticket that did not complete within `tlb_shootdown_timeout_us`: a supervisor watchdog on the bottom half polls the ticket (`poll`) and raises it; nobody spins. The `$handle` returned by `AddressSpaceManager::broadcast_tlb_shootdown` is completed by `on_complete`.

---

# 9. INTERRUPT MASKING, PER-CPU DATA, IRQL/PRIORITY LADDERS, NESTING AND NMI RULES (`::critical`, `::percpu`)

## 9.1 Bounded masking section

```vetra
$struct: irq_state { u64 saved; }                                       # RFLAGS / DAIF / sstatus snapshot
$const: u32 CRITICAL_INSN_MAX <- 64u32;

$fn:"critical_enter"() -> irq_state;                                    # COMPUTE: save + mask local interrupts (cli / msr daifset,#2 / csrrci sstatus,SIE)
$fn:"critical_exit"(irq_state s) -> $void;                              # COMPUTE: restore the SAVED state (never an unconditional enable)
```

A masked section protects **per-CPU data from the local interrupt** and orders a short sequence against local handlers; it is never used to exclude other CPUs (it cannot) and never brackets a retry loop, a wait or an acknowledgement. Rules: at most `CRITICAL_INSN_MAX` instructions of straight-line code; no call to anything not marked `@noyield` and bounded (the compiler rejects `$await`, `$select`, loops with data-dependent trip count and non-bounded calls: `E_CRITICAL_SECTION_SUSPEND`, `E3000`-range, [`../../engines/execution-engine.md`](../../engines/execution-engine.md) 17.1); always restore the saved state so nesting works. A masked CPU delays the acknowledgement of a remote shootdown (Section 8) by at most this bound; the lint `W_IRQ_LONG_CRITICAL` (100 us, [`std-interrupts-library.md`](std-interrupts-library.md) 12.2) reports longer sections.

## 9.2 Per-CPU data

Per-CPU slots remove sharing instead of synchronising it: x86-64 reads the CPU's block through the `gs` base (`gs:[0]` holds a self pointer; `swapgs` on ring change; `rdgsbase` / `rdpid` / `rdtscp` for the CPU number), AArch64 through `TPIDR_EL1` (`TPIDR_EL2` with VHE) and `MPIDR_EL1`, RISC-V through `sscratch`/`tp` (the hart id comes from boot arguments, `mhartid` is machine mode only). A thread **must not migrate** between computing the slot address and using it: either it runs in a masked section, at raised priority (`preempt` off in the host kernel), or the slot is only touched with a single atomic instruction that is itself indifferent to migration (a `lock xadd` on a striped counter slot is correct even if the thread migrates, only less local).

## 9.3 IRQL and priority ladders and nesting

| Platform | Ladder | Rule for this library |
| :--- | :--- | :--- |
| Vetra (this library) | contexts `thread` < `soft_irq` < `hard_irq` < `nmi` | a primitive's legal contexts are in its signature (Section 2); a higher context may interrupt a lower one at any instruction, so every primitive is safe against being interrupted by a higher context that calls the same primitive on the same object, which is the reason nothing here holds a lock |
| x86-64 hardware | LAPIC TPR/PPR class = `vector >> 4`; `IF` cleared on interrupt-gate entry; NMI blocked until `iretq` | top halves do not re-enable; NMIs never nest (hardware) |
| AArch64 | `PSTATE.{D,A,I,F}`; GICv3 `ICC_PMR_EL1` priority mask; pseudo-NMI by priority below the mask; `FEAT_NMI` (Armv8.8) true NMI with `ALLINT` | masking by priority (`ICC_PMR_EL1`) lets a pseudo-NMI through; the same restrictions as an NMI apply to it |
| RISC-V | `sstatus.SIE`, `sie`/`sip`, PLIC threshold or AIA `eithreshold`; NMI only with `Smrnmi` | no nesting by default (`SIE` cleared on trap) |
| Windows NT (x64) | IRQL 0 `PASSIVE_LEVEL`, 1 `APC_LEVEL`, 2 `DISPATCH_LEVEL`, device levels, 13 `CLOCK_LEVEL`, 14 `IPI_LEVEL`/`POWER_LEVEL`, 15 `HIGH_LEVEL` (x86 uses 3..26 device, 27 `PROFILE`, 28 `CLOCK`, 29 `IPI`, 30 `POWER`, 31 `HIGH`; verify against the WDK headers) | `KeRaiseIrql`/`KeLowerIrql` bracket the same bounded section; raise to `DISPATCH_LEVEL` for per-processor data, never above what the primitive's context allows; no pageable memory above `DISPATCH_LEVEL` |
| Linux | `preempt_disable`, `local_irq_save`, softirq, hardirq, NMI contexts (`in_nmi()`, `in_hardirq()`) | the same four contexts; `raw_` variants, never `spinlock_t` (it becomes a sleeping lock on `PREEMPT_RT`) |
| XNU | preemption level (`disable_preemption`), `ml_set_interrupts_enabled`, interrupt context, AST | as Linux |
| FreeBSD | `critical_enter` (no preemption, interrupts still run), `spinlock_enter` (interrupts masked), interrupt filter vs ithread | `critical_enter` for per-CPU data; the filter context is `hard_irq` |

## 9.4 Context legality of the primitives

| Primitive group | `thread` | `soft_irq` | `hard_irq` | `nmi` |
| :--- | :-: | :-: | :-: | :-: |
| `gate_cas_once_*`, counters, `dep_counter::arrive`, mailbox, `inbox_stack`, `spsc_ring`, `epoch pin/unpin/retire`, `seq read_bounded`, `seq write_begin_once` | yes | yes | yes | yes |
| `gate_update_bounded_*`, `bounded_ring`, `seq latch write` | yes | yes | yes | yes, small budget (RS-04) |
| `tagged_stack` | yes | yes | yes | no (type-stable nodes required, Section 5.3) |
| `epoch_domain::advance`, `poll_reclaim` | yes | yes | no | no (callbacks run in the bottom half) |
| `ipi_call_async`, `tlb_shootdown_async` | yes | yes | yes | no (an NMI may not take the doorbell path; it enqueues a request in a mailbox) |
| `critical_enter/exit` | yes | yes | yes | no (NMI cannot be masked; it never needs to) |

An NMI may use only wait-free primitives or bounded ones with a one- or two-attempt budget; it never takes a lock because there is none, which is the property that makes the supervisor's watchdog and profiling NMIs safe.

---

# 10. PER-ARCHITECTURE REFERENCE: x86-64, AArch64, RISC-V AND THE OTHER TARGETS

## 10.1 The three CPU architectures

| Facility | x86-64 | AArch64 | RISC-V (RV64) |
| :--- | :--- | :--- | :--- |
| Memory model | TSO: loads are not reordered with loads, stores not with stores or older loads; **a load may pass an older store to another address** (store buffer) | weak, other-multi-copy-atomic (ARMv8.0+); explicit acquire/release and barriers | RVWMO (weak); optional **Ztso** gives TSO |
| Single-word CAS | `lock cmpxchg` (strong) | LSE `cas{,a,l,al}`; v8.0 `ldxr/ldaxr` + `stxr/stlxr` (weak, may fail spuriously) | `lr.{w,d}[.aq]` + `sc` (constrained loop: only simple integer instructions, at most 16, eventual success guaranteed for a constrained loop); Zacas `amocas.{w,d}` |
| Double-word CAS | `lock cmpxchg16b` (CPUID.1:ECX[13]), 16-byte aligned | LSE `casp{,a,l,al}` (even/odd register pair); v8.0 `ldxp`/`ldaxp` + `stxp`/`stlxp` | Zacas `amocas.q`; otherwise none: packed 64-bit `{index, generation}` |
| Wait-free RMW | `lock xadd`, `lock or/and/xor`, `xchg` (implicit lock), `lock bts/btr` | LSE `ldadd`, `ldset`, `ldclr`, `ldeor`, `ldsmax`/`ldumin`..., `swp` (acquire/release forms `a`, `l`, `al`) | `amoadd`, `amoswap`, `amoand/or/xor`, `amomax/min[u]` (`.aq`, `.rl`, `.aqrl`) |
| Barriers | `mfence` (all), `sfence` (stores, non-temporal), `lfence` (loads; also dispatch-serialising, used as a speculation barrier); a `lock`-prefixed instruction is a full barrier (compilers use `lock or [rsp], 0` for `SeqCst` fences, [`../core/std-sync-library.md`](../core/std-sync-library.md) 2.3.1) | `dmb ish{,ld,st}`, `dsb ish{,st}` (completion), `isb` (context synchronisation), `ldar`/`stlr` (RCsc), `ldapr` (RCpc, `FEAT_LRCPC`) | `fence r,r`, `fence rw,rw`, `fence.tso`, `fence.i` (instruction stream, Zifencei), `sfence.vma` (TLB), `pause` (Zihintpause) |
| Spin hint | `pause` (about 140 cycles on Skylake-SP class parts: a hint to the pipeline and the sibling thread, never a synchronisation) | `yield` | `pause` (`fence w,0`) |
| Wait-for-event (idle loop only, never in a synchronizer) | `hlt`; `monitor` + `mwait` (ring 0, CPUID.05H); user `umonitor`/`umwait`/`tpause` (WAITPKG) | `wfi`, `wfe` (wakes on the clearing of an exclusive monitor, `sev`/`sevl`, an interrupt or the event stream), `FEAT_WFxT` | `wfi` (may be a no-op), `Zawrs` `wrs.nto`/`wrs.sto` |
| Interrupt masking | `cli`/`sti`, `pushfq`/`popfq` (RFLAGS.IF, bit 9) | `msr daifset/daifclr, #imm`, `mrs/msr daif`; priority mask `ICC_PMR_EL1` | `csrrci/csrrsi sstatus` (SIE bit 1), `sie` |
| IPI | x2APIC `wrmsr` to `IA32_X2APIC_ICR` (0x830); xAPIC MMIO ICR; EOI MSR 0x80B | GICv3 `ICC_SGI1R_EL1` | SBI IPI extension (`sbi_send_ipi`), AIA IMSIC, ACLINT MSWI |
| TLB invalidate | `invlpg`, `invpcid`, CR3 write; AMD `invlpgb` + `tlbsync` (no IPI); remote CPUs by IPI | `tlbi vae1is`, `vale1is`, `aside1is`, `vmalle1is`, range forms (`FEAT_TLBIRANGE`) + `dsb ish; isb`: hardware broadcast | local `sfence.vma`; remote via SBI RFENCE (`sbi_remote_sfence_vma[_asid]`); `Svinval` fine-grained forms |
| Per-CPU base | `gs` base (`swapgs`, `rdgsbase`) | `TPIDR_EL1` / `TPIDR_EL2` | `sscratch` / `tp` |
| NMI | NMI pin / APIC NMI; blocked until `iretq` | pseudo-NMI via GIC priority; true NMI with `FEAT_NMI` | `Smrnmi` (resumable NMI), rarely present |
| Alignment and reservation hazards | `cmpxchg16b` on a misaligned or non-canonical address faults (`#GP`); split-lock `lock` on a cache-line-crossing operand is slow and may fault (`split_lock_detect`) | misaligned `ldxr`/`casp` faults; unrelated stores in the same reservation granule (up to 2 KiB) can break an LL/SC; `FEAT_LSE2` makes ordinary unaligned accesses within a 16-byte granule single-copy atomic | `lr/sc` fails if a store or exception intervenes; AMOs need natural alignment |
| TSX/HTM | RTM `xbegin` exists on some parts and is disabled or deprecated on most (TAA); **not used**: transactional abort-and-fallback to a lock is exactly what this library excludes | none standard | none |
| Verified here | assembled and **run natively** (Section 20) | assembled only | assembled only |

## 10.2 The other targets of `targets.md`

| Target (`targets.md` row) | Ring-0 synchronizers apply? | What applies |
| :--- | :--- | :--- |
| 1 `x86_64` (`x86_64-unknown-linux-gnu`, `x86_64-pc-windows-msvc`) | yes | Sections 3 to 9 with the x86-64 column; Linux and Windows NT rows of Section 11 |
| 2 `ARM_64` (`aarch64-unknown-linux-gnu`) | yes | the AArch64 column; Linux row |
| 8 `QUALCOMM_SNAPDRAGON` (Oryon/Kryo + Hexagon + Adreno) | CPU cores: yes (AArch64 column, host OS owns ring 0); Hexagon and Adreno: no ring 0 under Vetra control | Hexagon synchronisation (its own locked-memory instructions) is a device-side matter of the host driver; not covered, `verify` |
| 9 `INTEL_APPLE_CHIP` (`x86_64-apple-darwin`) | yes | x86-64 column; XNU row; `pmap` x86 shootdown is a waiting design, replaced by Section 8 |
| 10 `APPLE_SILICON` (`aarch64-apple-darwin`) | yes | AArch64 column (M1 and later implement LSE); 128-byte cache lines (`CACHE_LINE_PAD = 128`); XNU row; Apple cores can run a per-thread TSO mode used for translated x86 code, not used by this library (`verify`) |
| 3 `NVIDIA_GPU`, 4 `AMD_GPU`, 5 `INTEL_GPU` | no ring 0 | device-side atomics (`atom.cas.global`, `fence.acq_rel.gpu`, `global_atomic_cmpswap`, `s_waitcnt`) belong to kernel code generation; the host-side gates are those of `targets.md` (doorbell commit, `PinGuard`) and use the host CPU's primitives of this library |
| 6 `GOOGLE_TPU`, 7 `AWS_TRAINIUM_INFERENTIA` | no ring 0 | host-side descriptor and doorbell commits only; ICI/NeuronLink epochs are device protocols |

RISC-V is not a bootstrap target of `targets.md`; it is covered because the kernel library defines `Sv39/Sv48/Sv57` and the interrupts library defines the RISC-V controllers, and because the owner listed it. Every RISC-V statement here is `not run on the host`.

---

# 11. PER-OS REFERENCE: LINUX, WINDOWS NT, XNU, FREEBSD, BARE METAL

"Used" means the library lowers to it on that host; "blocking" facilities are listed so the exclusion is explicit (Section 12 gives the replacement). All names are the public interfaces; versions and exact signatures marked `verify` were not re-checked on this host (no kernel build).

## 11.1 Linux kernel

| Facility | Interface | Blocking? | Status |
| :--- | :--- | :-: | :--- |
| atomics | `atomic_t`, `atomic64_t`, `atomic_long_t`: `atomic_add_return`, `atomic_dec_and_test` (the dependency-counter join), `atomic_try_cmpxchg`, `atomic_xchg`; `cmpxchg`, `try_cmpxchg`, `cmpxchg128`/`try_cmpxchg128` with `system_has_cmpxchg128()` (recent kernels, `verify`) | no | **used** (gates, counters) |
| ordering | `READ_ONCE`/`WRITE_ONCE`, `smp_load_acquire`, `smp_store_release`, `smp_mb`, `smp_rmb`, `smp_wmb`, `barrier()`, `cpu_relax()` (`pause`/`yield`) | no | **used** (the ordering contract of Sections 5 and 6) |
| per-CPU | `this_cpu_add`, `this_cpu_cmpxchg`, `__this_cpu_*` (preemption must be off), `percpu_counter`, `local_t` | no | **used** (`striped_counter`, per-CPU rings) |
| lock-less lists/rings | `llist_add`, `llist_del_all` (lock-free stack; `llist_del_first` needs external consumer exclusion), `kfifo` (SPSC without lock), `irq_work_queue`/`irq_work_queue_on` (NMI-safe deferral) | no | **used** as the model of `inbox_stack`, `spsc_ring` and deferral |
| sequence counters | `seqcount_t`: `raw_read_seqcount()` (no loop), `read_seqcount_retry`, `raw_write_seqcount_begin/end`; `seqcount_latch_t` (`raw_write_seqcount_latch`, `read_seqcount_latch`) | `read_seqcount_begin()` and `seqlock_t` readers **spin while a writer is active**; `seqlock_t` writers take a spinlock | **used**: raw counter with a bounded retry; `seqlock_t` and `read_seqcount_begin` **not used** |
| RCU | `rcu_read_lock/unlock`, `rcu_dereference`, `rcu_assign_pointer`, `call_rcu`, `kfree_rcu` (asynchronous grace period); `synchronize_rcu`, `rcu_barrier`, `synchronize_srcu` | `call_rcu` no; `synchronize_*` and `rcu_barrier` **yes** | `call_rcu` **used** as the model of Section 7; `synchronize_*` **not used** |
| IPI / cross-call | `smp_call_function_single_async(cpu, csd)` (non-waiting; the `csd` is busy until its callback ran), `smp_call_function_many(..., wait=false)`, `on_each_cpu(..., wait=0)`; the `wait=1` forms spin on remote completion | `wait=0` no; `wait=1` **yes** | `wait=0` and `_async` **used** by `ipi_call_async`; `wait=1` **not used** |
| TLB | x86 `flush_tlb_mm_range` -> `flush_tlb_multi` -> cross-call **with wait**; AMD broadcast (`INVLPGB`) in recent kernels (`verify`); arm64 `tlbi ...is` + `dsb ish` | x86 IPI path **yes**; broadcast no | Section 8 replaces the waiting path |
| spin locks | `raw_spinlock_t`, `spinlock_t` (`spin_lock`, `spin_lock_irqsave`, `spin_trylock`), `qspinlock`, `rwlock_t` | **yes** (spin for the holder; `spinlock_t` sleeps on `PREEMPT_RT`) | **not used** |
| sleeping locks | `mutex`, `rw_semaphore`, `semaphore`, `completion`, `wait_event`, `wake_up`, `schedule()` | **yes** | **not used** |
| global stops | `stop_machine`, `cpus_read_lock`, `synchronize_rcu_expedited` | **yes** | **not used** |
| refcounts | `refcount_t` (`refcount_inc_not_zero`, `refcount_dec_and_test`) | no | **used** where an object count is needed |
| masking | `local_irq_save/restore`, `preempt_disable/enable`, `in_nmi()`, `in_hardirq()` | no (bounded) | **used** under RS-07 |

## 11.2 Windows NT executive

| Facility | Interface | Blocking? | Status |
| :--- | :--- | :-: | :--- |
| interlocked | `InterlockedIncrement/Decrement/Add/Exchange/Or/And[64]`, `InterlockedCompareExchange[64]`, `InterlockedCompareExchange128`, `InterlockedCompareExchangePointer`, `InterlockedCompareExchange{Acquire,Release,NoFence}` | no | **used** (gates, counters) |
| lock-free list | `SLIST_HEADER`: `InterlockedPushEntrySList`, `InterlockedPopEntrySList`, `InterlockedFlushSList` (16-byte header with depth and sequence on x64: `cmpxchg16b`) | no | **used** as the model of `tagged_stack` and `inbox_stack` (`InterlockedFlushSList` = `take_all`) |
| ordering | `KeMemoryBarrier`, `ReadAcquire*`, `WriteRelease*`, `ReadNoFence*`, `YieldProcessor` | no | **used** |
| IRQL | `KeGetCurrentIrql`, `KeRaiseIrql`, `KeLowerIrql`; levels in Section 9.3 | no (bounded) | **used** for per-processor data (raise to `DISPATCH_LEVEL`) |
| deferred work | `KeInsertQueueDpc`, `KeSetTargetProcessorDpc` (post a DPC to a processor; runs at `DISPATCH_LEVEL`), `IoQueueWorkItem`, `ExQueueWorkItem` | `KeInsertQueueDpc` no | **used** as the model of the bottom half |
| spin locks | `KeAcquireSpinLock`, `KeAcquireSpinLockRaiseToDpc`, `KeAcquireInStackQueuedSpinLock`, `KeAcquireSpinLockAtDpcLevel`; `KeTryToAcquireSpinLockAtDpcLevel` | acquire **yes**; try fails fast but still a lock | **not used** |
| waits and executive locks | `KeWaitForSingleObject/MultipleObjects`, `KeDelayExecutionThread`, `ExAcquireFastMutex`, `ExAcquireResourceExclusiveLite` (`ERESOURCE`), push locks (`ExAcquirePushLockExclusive`), `KeFlushQueuedDpcs` | **yes** | **not used** |
| cross-processor | `KeIpiGenericCall` (runs on all processors at `IPI_LEVEL` and **waits** for them), TLB flush IPI packets (the initiator waits for the target set) | **yes** | **not used**; Section 8 replaces them |
| rundown | `ExAcquireRundownProtection`/`ExReleaseRundownProtection` (non-blocking), `ExWaitForRundownProtectionRelease` | acquire/release no; wait **yes** | acquire/release **used** (as `epoch pin` analogue); wait **not used** |
| per-processor | `KeGetCurrentProcessorNumberEx`, `KeGetCurrentPrcb`, `KeQueryActiveProcessorCountEx` | no | **used** |
| NMI | `KeRegisterNmiCallback` (runs at `HIGH_LEVEL`) | no | only wait-free primitives (Section 9.4) |

## 11.3 macOS XNU (Darwin kernel)

| Facility | Interface | Blocking? | Status |
| :--- | :--- | :-: | :--- |
| atomics | `os_atomic_load/store/cmpxchg/xchg/add/inc_orig/or/and` with explicit orders, `os_atomic_thread_fence`, `os_atomic_rmw_loop` (private header `os/atomic_private.h`, `verify`); legacy KPI `OSCompareAndSwap[64]`, `OSAddAtomic[64]`, `OSIncrementAtomic` | no | **used** |
| interrupts and preemption | `ml_set_interrupts_enabled(FALSE)` (returns the previous state), `ml_get_interrupts_enabled`, `disable_preemption`/`enable_preemption`, `cpu_number()` | no (bounded) | **used** under RS-07 |
| per-CPU | `PERCPU_DATA`/`PERCPU_GET` (recent XNU, `verify`), `cpu_data` | no | **used** |
| deferred work | `thread_call_enter` family, ASTs (`ast_on`, `ast_propagate`) | no | model of the bottom half |
| cross-CPU | `mp_cpus_call(mask, mode, func, arg)` with `NOSYNC`, `ASYNC`, `SYNC` modes (x86; only `NOSYNC` is non-waiting, `verify`), arm64 `cpu_signal` | `SYNC` **yes** | `NOSYNC`/`cpu_signal` **used** by `ipi_call_async` |
| TLB | x86 `pmap_flush_tlbs` (IPIs and a **spin until acknowledged** with a panic deadline); arm64 `tlbi ...is` + `dsb ish` | x86 **yes**; arm64 no | Section 8 replaces the x86 path |
| spin / mutex / rw | `hw_lock_t` (`hw_lock_lock`, `hw_lock_try`), `lck_spin_t`, `lck_ticket_t`, `lck_mtx_t` (`lck_mtx_lock`, blocks), `lck_rw_t` (`lck_rw_lock_*`), `semaphore_t`, `assert_wait`/`thread_block` | **yes** | **not used** |
| refcounts | `os_ref_*` | no | **used** |

## 11.4 FreeBSD

| Facility | Interface | Blocking? | Status |
| :--- | :--- | :-: | :--- |
| atomics | `atomic(9)`: `atomic_cmpset_{int,long,ptr}` and `_acq`/`_rel`, `atomic_fcmpset_*` (writes the observed value back: the retry form), `atomic_fetchadd_*`, `atomic_swap_*`, `atomic_load_acq_*`, `atomic_store_rel_*`, `atomic_thread_fence_{acq,rel,acq_rel,seq_cst}`, `cpu_spinwait()` | no | **used** |
| per-CPU and counters | `DPCPU_*`, `PCPU_GET`, `curcpu`, `counter(9)` (`counter_u64_add` wait-free, `counter_u64_fetch` sums) | no | **used** (`striped_counter`) |
| critical sections | `critical_enter(9)`/`critical_exit` (preemption off, interrupts still run), `spinlock_enter`/`spinlock_exit` (interrupts masked) | no (bounded) | **used** under RS-07 |
| reclamation | `epoch(9)`: `epoch_enter_preempt`, `epoch_exit_preempt`, `epoch_call` (asynchronous), `epoch_wait`/`epoch_wait_preempt`; Concurrency Kit in `sys/contrib/ck` (`ck_epoch`, `ck_ring`, `ck_pr_*`) | `epoch_call` no; `epoch_wait*` **yes** | `epoch_call` **used** as the model of Section 7; `epoch_wait*` **not used** |
| rings | `buf_ring(9)` (`buf_ring_enqueue`, `buf_ring_dequeue_sc` single consumer; `_mc` uses a mutex), `ck_ring` | `_sc` and enqueue no | model of `bounded_ring` |
| sequence | `seqc(9)`: `seqc_write_begin/end` (writers need external exclusion), `seqc_read_any`, `seqc_consistent`; `seqc_read` loops while odd | `seqc_read` **yes** (unbounded) | `seqc_read_any` + bounded retry **used** |
| cross-CPU | `ipi_cpu`, `ipi_selected` (post), `smp_rendezvous[_cpus]` (**waits for all CPUs**), `smp_masked_invlpg` (x86, waits for acknowledgement, `verify`) | post no; rendezvous **yes** | post **used**; `smp_rendezvous` **not used** |
| locks | `mtx(9)` (`MTX_DEF` sleeps, `MTX_SPIN` spins; `mtx_trylock`), `sx(9)`, `rw(9)`, `rm(9)`, `cv_wait`, `msleep`, `taskqueue_*` (internal mutex) | **yes** | **not used** |

## 11.5 Bare metal and Vetra's own kernel plane

| Facility | Where defined | Provided by this library as |
| :--- | :--- | :--- |
| capability revocation poison (atomic revocation-epoch store) | [`std-kernel-library.md`](std-kernel-library.md) 2 | `generation_counter::bump` / `gate_cas_once_u64`, SYNC-GATE |
| page-table entry publish + TLB shootdown | kernel 3, interrupts 12.2 | Section 8 ticket + `gate_cas_once_u64` |
| IPC rendezvous slot commit, `NotificationObject::signal` (atomic OR, usable from ISR) | kernel 4 | `mailbox`, `wait_free_counter`/`fetch_or`, SYNC-GATE |
| per-core run queues, work stealing (`Fair` class) | kernel 5, execution engine | `spsc_ring` inbox per core, `gate_cas_once_u64` steal commit |
| top-half ISR acknowledge | interrupts 5, execution engine 17.1 | `spsc_ring::push` + `dep_counter`, SYNC-GATE |
| `__pipeline__` waitlist slot commit | execution engine 16.2, 17.1; [`../../vetra/vetra-bootstrap-arch-x86-64.md`](../../vetra/vetra-bootstrap-arch-x86-64.md), [`../../vetra/vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md) 3 | `gate_cas_once_u128` / `tagged_stack` / `bounded_ring` |

On bare metal there is no host kernel to defer to: the library's primitives are the complete synchronisation layer of the supervisor.

---

# 12. DELIBERATELY NOT PROVIDED, WITH THE NON-BLOCKING REPLACEMENT OF EACH

| Not provided | Why it is excluded | Replacement in this library |
| :--- | :--- | :--- |
| blocking mutex (`mutex`, `lck_mtx_t`, `ExAcquireFastMutex`, `mtx(9)` `MTX_DEF`) | a contended acquire sleeps the caller (RS-01); priority inversion; unusable in interrupt context | single-owner data + `mailbox`/`inbox_stack` messaging (the owner applies the change), or a `gate_cas_once_*` commit of a staged copy |
| spin lock, ticket lock, MCS lock, `qspinlock`, `KeAcquireSpinLock`, `lck_spin_t`, `MTX_SPIN` | the caller spins for the holder (RS-01); a preempted or interrupted holder stalls every waiter; NMI deadlock | `gate_update_bounded_*` (bounded retry, failure result) or `seq_cell::write_begin_once` (loser fails and goes asynchronous) |
| try-lock as a design pattern (`spin_trylock`, `mtx_trylock`, `KeTryToAcquireSpinLockAtDpcLevel`) | still makes others fail for as long as the holder runs; no progress statement | `gate_cas_once_*` on the data itself |
| reader-writer lock that blocks writers or readers (`rw_semaphore`, `rwlock_t`, `ERESOURCE`, `lck_rw_t`, `sx(9)`) | writers wait for readers or the reverse | `seq_cell`/`latch_cell` (optimistic readers, bounded) for small values; epoch-published immutable snapshot (`gate_cas_once_u64` of the pointer + `retire`) for large ones |
| condition variable, wait queue, completion, semaphore, event (`wait_event`, `KeWaitForSingleObject`, `assert_wait`, `cv_wait`) | parks the caller | `dep_counter` + continuation (the last arriver runs the continuation) and `$handle`/`$intr_cycle` completion; ring-0 code never waits for a condition, it registers a continuation |
| `synchronize_rcu`, `epoch_wait`, `ExWaitForRundownProtectionRelease`, `rcu_barrier` | the writer waits for all readers | `epoch_domain::retire` with a callback; `poll_reclaim` in the bottom half |
| waiting cross-calls (`smp_call_function(..., wait=1)`, `KeIpiGenericCall`, `smp_rendezvous`, `mp_cpus_call(SYNC)`, `stop_machine`) | the initiator waits on remote CPUs (RS-08) | `ipi_call_async` / `tlb_shootdown_async` with acknowledgement counter and completion callback |
| barrier that waits for N parties (`pthread_barrier`, `std::barrier`) | every party waits | `dep_counter` (the last arriver continues, the others return to their work) |
| `read_seqcount_begin`, `seqlock_t`, `seqc_read` (spin while odd, writer under a lock) | unbounded reader spin; writer lock | `seq_cell::read_bounded` + `write_begin_once` |
| unbounded `cmpxchg` retry loops (`while (!cas(...))`) | no step bound | `gate_update_bounded_*` with `GATE_RETRY_MAX` and the failure result |
| hardware transactional memory with lock fallback (`xbegin` + lock) | the fallback is a lock | none; `cmpxchg16b`/`casp` cover the needed double-word commits |
| `hlt`, `wfi`, `wfe`, `mwait` inside a synchronizer | parks the core | allowed only in the idle loop *outside* every gate, where no work is pending by definition (Section 10.1) |
| fair queueing and "starvation-free" promises | RS-10: not delivered by lock-free primitives | explicit keyed order at the consumer (the `__pipeline__` PB-FCFE key) |

---

# 13. MAPPING ONTO VETRA CONSTRUCTS AND ONTO THE DUNDERS SERVED

## 13.1 Constructs

| Vetra construct | How it uses the library |
| :--- | :--- |
| `$atomic[T]`, `$fence(order, scope)` | the instructions of Section 10.1; `$fence(.., MemScope::System)` (`mfence`, `dsb sy`, `fence iorw,iorw`) is the one barrier that is a `SYNC-GATE` (MMIO/DMA drain) |
| `$stmac` | `stmac.step` (VBF `E3`) is `gate_cas_once_u64` on the state pointer; the machines of Section 15 follow the one-struct-per-state rule |
| `$intr`, `$intr_cycle` | top half: `spsc_ring::push`, `dep_counter::arrive`, `mailbox::post`; bottom half: everything else; `$intr` `$noexcept` bodies call only primitives marked legal for `hard_irq` |
| `$tc` (traffic controller, `$p0`/`$p1`/`$p2` rings) | one `bounded_ring` per priority; `try_push` full = `Pending` (NB-05), never a wait |
| `$vmem` | `vmem.pin`/`vmem.unpin` page-table commit = `gate_cas_once_u64` on the entry + Section 8 shootdown ticket; slabs and free lists = per-CPU `tagged_stack`; `retire` for unmapped metadata |
| `__pipeline__` (Ring-0 supervisory waitlist) | slot commit = `gate_cas_once_u128` (Section 13.2) |
| `$handle[T]` | completion publication = one release store / `gate_cas_once_u64`; join = `dep_counter` |

## 13.2 Dunders served

Only engine dunders that need ordered commits are listed (registry: [`../../conventions/dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md), `.dmp/.fmt/vetra-dunders.md`). The others (`__comp_*__`, `__par_dep__`, `__dep_delta__`, `__dbg_*__`, `__autograd_*__`, `__mk_*__`, `__nete_*__`, `__dbe_*__`) are configuration or compile-time singletons and use the library only as an ordinary consumer (rings, counters), not as a ring-0 owner. A user module can never declare, read or take the address of any of them (`E0801`..`E0808`); the engine reaches them through the sealed supervisor interface (`enqueue`, `commit`, `dequeue_next`, `depth`, `freeze`).

| Dunder | What needs ordered commits | Primitive used | Progress | Context |
| :--- | :--- | :--- | :--- | :--- |
| `__pipeline__` | atomic waitlist slot commit; PB-FCFE dequeue; DAG edges `pending_dependencies`; top half `< 50 ns` | `gate_cas_once_u128` (`cmpxchg16b` / `casp` / `ldaxp`-`stlxp`; RISC-V: packed `tagged_u64` slot index + generation or `amocas.q`); per-priority `bounded_ring`; per-CPU `spsc_ring` for the top half; `dep_counter` per waiting instruction (the last predecessor `arrive` moves the node to ready); Tarjan cycle detection stays in the bottom half | wait-free commit; lock-free ring | thread, `hard_irq` |
| `__tc_rings__` | `$p0_slots`, `$p1_slots`, `$p2_slots` (rounded up to a power of two) | three `bounded_ring` instances sized by the dunder; full -> `Pending` backpressure | lock-free, non-waiting | thread, `soft_irq` |
| `__exec_sched__` | per-CPU run-queue heads, preemption quantum, remote wake-ups | per-CPU data touched only by the owner; remote wake-ups through the owner's `inbox_stack`/`mailbox`; reschedule = `ipi_call_async` | wait-free post | thread, `hard_irq` |
| `__exec_steal__` | Chase-Lev steal commit (SMT-first, L3, NUMA) | `gate_cas_once_u64` on the deque `top` index; steal batch from the dunder; at most `GATE_RETRY_MAX` victims per attempt, then give up | lock-free, bounded | thread |
| `__vm_tierup__` | invocation / back-edge thresholds `$t1_to_t2`, `$t2_to_t3_osr`; entry-cell publish | `wait_free_counter::add` (the caller that crosses the threshold requests the compile); entry cell = one release store or `gate_cas_once_u64` after all segments are sealed (IB-01) | wait-free | thread |
| `__vm_icache__` | inline-cache `{class id, target}` update, polymorphic slots | `seq_cell` (reader fast path) written by one owner, or `gate_cas_once_u128` of the pair | obstruction-free read, wait-free write | thread |
| `__vm_osr_map__` | immutable OSR table replaced as a whole | `gate_cas_once_u64` pointer swap + `epoch_domain::retire` | wait-free publish | thread |
| `__vmem_tiers__`, `__vmem_slabs__` | slab free lists, page-directory commit, tier descriptor republish | per-CPU `tagged_stack`; PTE publish by `gate_cas_once_u64`; descriptor table by pointer swap + `retire` | lock-free bounded | thread, `soft_irq` |
| `__vmem_numa__`, `__vmem_dfrag__` | page migration commit, affinity table republish | migration = publish a `migrating` PTE (CAS), copy asynchronously, publish the final PTE (CAS), shootdown ticket, deferred free of the source frame | lock-free + `ASYNC` | thread |
| `__stackpointer__` | wait-free stack/arena compaction off the critical path, elastic tier cursor, async shadow ring | cursor advance `wait_free_counter::add` (bump); compaction publishes the new base through `generation_counter` + `gate_cas_once_u64`; readers use `seq_cell`; shadow ring = `spsc_ring` | wait-free bump | thread |
| `__vetragot__` | sealed global offset table: `{origin, delta}` entries, rotating re-key, copy-on-write re-anchor, `$zero_stw_ebr` | entry = `seq_cell` or one `gate_cas_once_u128`; re-key = build the shadow table privately, publish by `gate_cas_once_u64`, `generation_counter::bump`; old table by `retire` (no stop-the-world); `$lock_mpk_ring0` opens the key window with one `wrpkru` (a bounded instruction, not a lock) | wait-free publish | thread |
| `__hw_pu_map__` | read-mostly descriptor array of processing units | `latch_cell` or epoch-published snapshot | obstruction-free read | all |

**Fast-Control Wire Word (`CLS = 0x01`, ~1–10 CPU/GPU cycles for `n >> 10,000`):** `__pipeline__`, `__vetragot__`, and `__vctrl__` accept a single 64-bit control word (`bits[63:56] = 0x01`, `bits[55:32]` = 3B Ring-0<->Ring-3 header `[CTRL_MASK(3) | RING_DIR(2) | LANE_PRIO(2) | SYNC_GATE(1) | EVENT_CLASS(3) | EXEC_MODE(2) | CTRL_ACTION(3) | BATCH_SCALE_LOG2(5) | EPOCH_TAG(3)]`, `bits[31:0]` = 8 x 64K signal/syscall/IRQ bands or 31-bit `$tier0_cache` wave-batch descriptor index). One SPSC release-store or single-attempt `gate_cas_once_u64` / `lock xadd` / GPU scalar doorbell commits `EXEC_MODE` (`SINGLE`, `SERIAL_CHAIN`, `PARALLEL_FANOUT`, `SIMD_WAVE_BROADCAST`) across `n = 2^BATCH_SCALE_LOG2` (`14=16K`, `16=64K`, `20=1M+`) async executions in O(1) without syscall traps when `SYNC_GATE == 0`.

---

# 14. THE LIBRARY SURFACE FOR SYNCHRONOUS TASKS (THE `SYNC-GATE` CLASS)

Besides serving the dunders, the library is available, **when needed**, to platform and user code that performs a **synchronous task**. In this library "synchronous task" means exactly the platform's `SYNC-GATE` class: a short `O(1)`-class commit ([`../../platform/0-index.md`](../../platform/0-index.md) Section 5: "bounded atomic commit"; [`../../platform/vbf/6-operation-set.md`](../../platform/vbf/6-operation-set.md) section on execution classes): a single CAS commit, a page-table commit, a state-machine step, a counter arrival. Everything else stays asynchronous (`ASYNC` with a `$handle`, or `COMPUTE`).

| Rule | Statement |
| :--- | :--- |
| SG-01 | **Who may call.** Engine code (execution, interpreter, compiler, `$vmem`, `$tc`), `$intr` top halves, kernel-plane code and, through the sealed interface, `$std::kernel` and `$std::interrupts`. User `$fn`/`$routine` code reaches the gates only through the operations that already are gates (`stmac.step`, `vmem.pin`, `$handle` completion); it cannot name `supervisor_sync` primitives in a context where `__pipeline__`'s privilege is required. |
| SG-02 | **Only the `*_once` and wait-free forms are gates.** A synchronous section contains at most one gate (RS-05), no allocation, no I/O, no `$await`, no call that may wait, and at most `gate_ops_max` (256, NB-01) memory operations. |
| SG-03 | **Stage, then publish.** All work is done on a private staging object before the gate (RS-03). If the step cannot be expressed as one publish, it is `ASYNC`, not a gate. |
| SG-04 | **Bounded retry and the failure result.** A call that may lose a race has a `*_bounded` form with a compile-time budget. When the bound is hit the call returns `ERR_SSYNC_BOUND_EXCEEDED` (or `lost_race`, `ring_full`, `slot_not_ready`) **and the caller falls back to the asynchronous path**: it registers a continuation (`$handle`, mailbox message, `$intr_cycle` retry) and returns. It never retries in place beyond the budget and never waits. |
| SG-05 | **Asking for a gate you cannot have.** Requesting a synchronous commit for work that is not `SYNC-GATE`-class (a loop over input, an allocation, a remote acknowledgement) is `ERR_SSYNC_NOT_SYNC_GATE_CLASS` at compile time (`vetra check --gates`) or in debug at run time. |
| SG-06 | **Measured.** A gate records its operation count and its attempts (NB-09); the non-normative target is p99 `< 20 us` for a gate on a reference x86-64 host, `< 100 ns` for one 128-bit CAS (execution engine 17.1). |

```vetra
at $env:$path::$default <- "std.systems.supervisor_sync" get { "gate_cas_once_u64", "gate_outcome", "supervisor_sync_error" }

# A synchronous task: publish a staged state with ONE CAS; on any failure, fall back to the asynchronous path.
$fn:"publish_state_or_defer"(&AtomicU64 state_ptr, u64 expected, u64 staged) -> Result[$void, supervisor_sync_error] {
    $var: gate_result_u64 r <- gate_cas_once_u64(state_ptr, expected, staged);
    $match: r.outcome {
        gate_outcome::committed => { $ret Ok(()); },
        other => { $ret Err(supervisor_sync_error::ERR_SSYNC_BOUND_EXCEEDED); }     # the caller re-stages ASYNC against r.observed
    }
}
```

---

# 15. STATE MACHINES (`$stmac`)

Each machine uses the registered `$model` `finite-state-machines`; every state is an individual `$struct` (`E4001`); events are raised by the primitives themselves.

## 15.1 Commit gate (`commit_gate_fsm`)

```vetra
$struct: $state_gate_staged     { u8 id <- 0u8; }          # object built privately, nothing shared yet
$struct: $state_gate_attempting { u8 id <- 1u8; u32 attempts; }   # inside the single-attempt (or bounded) gate
$struct: $state_gate_committed  { u8 id <- 2u8; u64 published; }  # terminal: the object is the published version
$struct: $state_gate_deferred   { u8 id <- 3u8; }          # budget spent or lost race: continuation registered ASYNC (terminal for this attempt)

$stmac: ($name <- "commit_gate_fsm"; $model <- finite-state-machines) {
    $states: [ $struct:$state_gate_staged, $struct:$state_gate_attempting, $struct:$state_gate_committed, $struct:$state_gate_deferred ];
    $init: $struct:$state_gate_staged;

    $transition: (from: $state_gate_staged,     to: $state_gate_attempting, on: gate_entered);
    $transition: (from: $state_gate_attempting, to: $state_gate_committed,  on: cas_succeeded);
    $transition: (from: $state_gate_attempting, to: $state_gate_attempting, on: cas_lost_retry_in_budget);
    $transition: (from: $state_gate_attempting, to: $state_gate_deferred,   on: budget_exceeded);
    $transition: (from: $state_gate_deferred,   to: $state_gate_staged,     on: restaged_async);
}
```

`cas_lost_retry_in_budget` exists only in the `*_bounded` forms; in `*_once` the attempt either succeeds or goes to `deferred`.

## 15.2 Acknowledged shootdown (`shootdown_fsm`)

```vetra
$struct: $state_sd_staged       { u8 id <- 0u8; }
$struct: $state_sd_published    { u8 id <- 1u8; u64 entry; }       # PTE CAS succeeded: the only gate
$struct: $state_sd_posted       { u8 id <- 2u8; u64 ticket_id; u32 targets; }   # doorbells written, initiator returned
$struct: $state_sd_acks_pending { u8 id <- 3u8; u32 outstanding; }
$struct: $state_sd_complete     { u8 id <- 4u8; }                  # last ack arrived; continuation enqueued; old frame may be freed
$struct: $state_sd_overdue      { u8 id <- 5u8; }                  # watchdog reported ERR_KERNEL_TLB_SHOOTDOWN_TIMEOUT; still waiting for acks ASYNC

$stmac: ($name <- "shootdown_fsm"; $model <- finite-state-machines) {
    $states: [ $struct:$state_sd_staged, $struct:$state_sd_published, $struct:$state_sd_posted, $struct:$state_sd_acks_pending, $struct:$state_sd_complete, $struct:$state_sd_overdue ];
    $init: $struct:$state_sd_staged;

    $transition: (from: $state_sd_staged,       to: $state_sd_published,    on: entry_committed);
    $transition: (from: $state_sd_published,    to: $state_sd_posted,       on: doorbells_written);
    $transition: (from: $state_sd_posted,       to: $state_sd_acks_pending, on: initiator_returned);
    $transition: (from: $state_sd_acks_pending, to: $state_sd_acks_pending, on: remote_ack);
    $transition: (from: $state_sd_acks_pending, to: $state_sd_complete,     on: last_ack);
    $transition: (from: $state_sd_acks_pending, to: $state_sd_overdue,      on: watchdog_timeout);
    $transition: (from: $state_sd_overdue,      to: $state_sd_complete,     on: last_ack);
}
```

## 15.3 Epoch reclamation (`epoch_reclaim_fsm`, per retired object)

```vetra
$struct: $state_er_linked   { u8 id <- 0u8; }
$struct: $state_er_retired  { u8 id <- 1u8; u64 epoch; }           # unlinked; callback queued with the epoch
$struct: $state_er_grace    { u8 id <- 2u8; u64 advances_seen; }   # 0 or 1 successful advances since retire
$struct: $state_er_freed    { u8 id <- 3u8; }                      # callback ran after two advances

$stmac: ($name <- "epoch_reclaim_fsm"; $model <- finite-state-machines) {
    $states: [ $struct:$state_er_linked, $struct:$state_er_retired, $struct:$state_er_grace, $struct:$state_er_freed ];
    $init: $struct:$state_er_linked;

    $transition: (from: $state_er_linked,  to: $state_er_retired, on: unlinked_and_retired);
    $transition: (from: $state_er_retired, to: $state_er_grace,   on: epoch_advanced);
    $transition: (from: $state_er_grace,   to: $state_er_grace,   on: epoch_advanced_once_more);
    $transition: (from: $state_er_grace,   to: $state_er_freed,   on: second_advance_callback_ran);
}
```

---

# 16. TYPED ERROR MODEL (`supervisor_sync_error`, `E11060..E11079`)

> **Convention (`ERR-RANGE`)**: the enum carries a band annotation; variants are `ERR_SSYNC_*` numbered from the band start. The band `E11060..E11079` (20 codes, 16 used) is allocated in the SYS block of [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) 8.2 / 8.12; codes are never reused (8.1). Registry codes of other libraries are **reused, not duplicated**: `ERR_KERNEL_TLB_SHOOTDOWN_TIMEOUT` (`E10224`, the watchdog report of Section 8), `ERR_KERNEL_ASID_EXHAUSTED` (`E10226`), `ERR_EXEC_SPAWN_BLOCKED_IN_GATE` (`E9445`, spawning inside a gate), `E_CRITICAL_SECTION_SUSPEND` (`E3000` range, masked sections).

```vetra
@error_band("E11060..E11079")
$enum: supervisor_sync_error : u16 {
    ERR_SSYNC_BOUND_EXCEEDED          = 11060,   # retry budget spent; nothing was written; caller falls back to the asynchronous path (retryable)
    ERR_SSYNC_STALE_TAG               = 11061,   # pointer matched but the generation tag did not (ABA detected)
    ERR_SSYNC_RING_FULL               = 11062,   # bounded ring or mailbox has no free slot (retryable)
    ERR_SSYNC_RING_EMPTY              = 11063,   # nothing to pop (not a fault)
    ERR_SSYNC_SLOT_NOT_READY          = 11064,   # a producer claimed the slot and has not published yet (retryable, head-of-line)
    ERR_SSYNC_OVER_ARRIVAL            = 11065,   # dependency counter arrived below zero (programming error)
    ERR_SSYNC_SEQ_WRITER_ACTIVE       = 11066,   # another writer is inside the seq cell (retryable)
    ERR_SSYNC_EPOCH_BEHIND            = 11067,   # a pinned CPU still runs an older epoch; advance refused (retryable)
    ERR_SSYNC_RETIRE_QUEUE_FULL       = 11068,   # per-CPU retire ring full; keep the object and retry asynchronously
    ERR_SSYNC_ACK_PENDING             = 11069,   # ticket.poll: acknowledgements still outstanding (not a fault)
    ERR_SSYNC_IPI_TARGET_OFFLINE      = 11070,   # target CPU offline or not in the mask of the address space
    ERR_SSYNC_CONTEXT_FORBIDDEN       = 11071,   # primitive called from a context its signature does not allow (Section 9.4)
    ERR_SSYNC_CRITICAL_TOO_LONG       = 11072,   # masked or pinned section exceeded CRITICAL_INSN_MAX (debug diagnosis)
    ERR_SSYNC_UNALIGNED               = 11073,   # word not naturally aligned (16 bytes for double-word)
    ERR_SSYNC_NOT_SUPPORTED_ON_TARGET = 11074,   # no double-word CAS on this CPU (use the packed form)
    ERR_SSYNC_NOT_SYNC_GATE_CLASS     = 11075    # a synchronous commit was requested for work that is not O(1)-class
}

$fn:"supervisor_sync_error_message"(supervisor_sync_error err) -> string;
$fn:"supervisor_sync_error_is_retryable"(supervisor_sync_error err) -> bool;      # BOUND_EXCEEDED, RING_FULL, SLOT_NOT_READY, SEQ_WRITER_ACTIVE, EPOCH_BEHIND, RETIRE_QUEUE_FULL, ACK_PENDING
```

Edge cases: `ERR_SSYNC_RING_EMPTY` and `ERR_SSYNC_ACK_PENDING` are statuses, not faults (they never reach a diagnostic sink by default). `lost_race` of `gate_outcome` is a normal outcome and has no code. `ERR_SSYNC_OVER_ARRIVAL` is the one error that is always a bug in the caller.

---

# 17. UNIFIED `$export` MANIFEST

```vetra
$export: {
    $obj: {
        wait_free_counter, dep_counter, generation_counter, striped_counter,
        bounded_ring, spsc_ring, mailbox, inbox_stack, tagged_stack,
        seq_cell, latch_cell, epoch_domain, ipi_service_async
    };
    $struct: {
        gate_result_u64, gate_result_u128, step_budget, tagged_u64, tagged_ptr,
        epoch_guard, ipi_ticket, tlb_range, irq_state,
        $state_gate_staged, $state_gate_attempting, $state_gate_committed, $state_gate_deferred,
        $state_sd_staged, $state_sd_published, $state_sd_posted, $state_sd_acks_pending, $state_sd_complete, $state_sd_overdue,
        $state_er_linked, $state_er_retired, $state_er_grace, $state_er_freed
    };
    $enum: { gate_outcome, arrival, ring_status };
    $fn: {
        gate_cas_once_u64, gate_cas_once_u128, gate_update_bounded_u64, tagged_cas_once, tagged_index_cas_once,
        critical_enter, critical_exit
    };
    $stmac: { commit_gate_fsm, shootdown_fsm, epoch_reclaim_fsm }
}
```

---

# 18. OWNERSHIP, THREAD-SAFETY & COMPLEXITY

| Type | Send | Sync | Ownership | Time complexity | Class |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `wait_free_counter`, `generation_counter` | yes | yes (atomic word) | the owner subsystem; storage in kernel memory | `O(1)` | COMPUTE / SYNC-GATE |
| `dep_counter` | yes | yes | one join; allocated by the initiator, freed by the last arriver's continuation | `O(1)` | SYNC-GATE |
| `striped_counter` | yes | yes | one slot per CPU | `O(1)` add, `O(ncpu)` sum | COMPUTE |
| `bounded_ring[elem]`, `tagged_stack[node]` | yes | yes | storage supplied by the caller (`$vmem` kernel region, never a pageable tier) | `O(1)` amortised, `<= RING_RETRY_MAX` / `GATE_RETRY_MAX` attempts | COMPUTE |
| `spsc_ring`, `mailbox`, `inbox_stack` | yes | yes for the declared roles | producer and consumer roles fixed | `O(1)`; `take_all` `O(1)` + private `O(n)` reverse | COMPUTE |
| `seq_cell[t]`, `latch_cell[t]` | yes | yes | one logical writer; readers unbounded in number | `O(size_of(t))` copy, `<= SEQ_RETRY_MAX` attempts | COMPUTE |
| `epoch_domain` | yes | yes | one per subsystem; per-CPU slots and retire rings in kernel memory | pin/unpin/retire `O(1)`; advance `O(ncpu)` | COMPUTE |
| `ipi_service_async` | yes | yes | tickets owned by the initiator until completion | post `O(targets)` doorbells, ack `O(1)` | ASYNC |

Memory: every hot atomic field is wrapped in `CachePadded` (`CACHE_LINE_PAD`, 64 B, 128 B on Apple M-series and `POWER10`); a gated word owns its line; ring cells are 16 B (`{seq, data}`) with the positions on separate lines; no primitive allocates (storage is given at construction).

---

# 19. EQUIVALENT FEATURES IN OTHER SYSTEMS AND MIGRATION TABLE

| Capability | Linux | Windows NT | XNU | FreeBSD | Other libraries | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| single-word CAS commit | `try_cmpxchg` | `InterlockedCompareExchange64` | `os_atomic_cmpxchg` | `atomic_fcmpset_64` | C11 `atomic_compare_exchange_strong` | `gate_cas_once_u64` |
| double-word CAS | `try_cmpxchg128` | `InterlockedCompareExchange128` | none generic | none generic (`verify`) | `ck_pr_cas_64_2`, Rust `portable-atomic` | `gate_cas_once_u128` |
| dependency counter / join | `atomic_dec_and_test` | `InterlockedDecrement` | `os_atomic_dec_orig` | `atomic_fetchadd_int(-1)` | `std::latch` (blocks) | `dep_counter::arrive` |
| lock-free stack | `llist` | `SLIST_HEADER` | `OSAtomicEnqueue` (user space only) | `ck_stack` | Treiber stack | `tagged_stack`, `inbox_stack` |
| bounded ring | `kfifo` (SPSC), `ptr_ring` (locks) | none public | none public | `buf_ring(9)` | Vyukov MPMC, `crossbeam::ArrayQueue` | `bounded_ring`, `spsc_ring` |
| seqlock / latch | `seqcount_t`, `seqcount_latch_t` | none public | none public | `seqc(9)` | `seqlock` crates | `seq_cell`, `latch_cell` |
| async grace period | `call_rcu` | `ExQueueWorkItem` after rundown | none public | `epoch_call` | crossbeam-epoch `defer` | `epoch_domain::retire` |
| async cross-call | `smp_call_function_single_async`, `irq_work` | `KeInsertQueueDpc` (+ target processor) | `mp_cpus_call(NOSYNC)` | `ipi_cpu` | none | `ipi_call_async` |
| TLB shootdown | `flush_tlb_multi` (waits on x86) | IPI packet (waits) | `pmap_flush_tlbs` (spins on x86) | `smp_masked_invlpg` (waits) | none | `tlb_shootdown_async` |
| per-CPU data | `this_cpu_*` | `KeGetCurrentPrcb` | `PERCPU_GET` | `DPCPU`, `counter(9)` | none | `striped_counter`, per-CPU rings |
| bounded masking | `local_irq_save` | `KeRaiseIrql` | `ml_set_interrupts_enabled` | `critical_enter` | none | `critical_enter/exit` |
| mutex / spin lock / rwlock / condvar | `mutex`, `spinlock_t`, `rwsem`, `wait_event` | `KeWaitFor*`, `KeAcquireSpinLock`, `ERESOURCE` | `lck_mtx`, `lck_spin`, `lck_rw` | `mtx`, `sx`, `cv` | `std::mutex`, `pthread_*` | **not provided** (Section 12); blocking forms live in [`../core/std-concurrency-library.md`](../core/std-concurrency-library.md) for ring 3 only |

---

# 20. VERIFICATION ON THIS HOST (NATIVE x86-64 RESULTS, ASSEMBLED-ONLY ITEMS)

Host: shared KVM-guest VPS, Intel Xeon Gold 6230R @ 2.1 GHz, 6 vCPUs, Linux x86-64 (user mode, CPL 3). The routines are the GNU `as` Intel-syntax blocks of [`../../vetra/x86_64/6-std-systems-net-db-crypto-science-backend-devtools-graphs.md`](../../vetra/x86_64/6-std-systems-net-db-crypto-science-backend-devtools-graphs.md) 6.22 (`as --64`, all fences assemble under `check_x86.py --asm-only`), driven by a small private C test harness (pthreads pinned to CPUs; `gcc -O2`; kept outside the repository). The harness's own start barrier spins; that is test scaffolding, not part of any primitive. The `lock` prefix, `xchg`, `cmpxchg16b` and the memory model are identical at CPL 0.

**Litmus tests (x86-TSO expectations).** Two threads (four for IRIW), one round per release of a shared start flag.

| Test | Outcome counted | Rounds | Observed | Expected on x86-TSO |
| :--- | :--- | -: | -: | :--- |
| SB, plain `mov` stores | `r1 = 0 and r2 = 0` | 2,000,000 | 1,625,017 (run 1; 1,702,217 and 1,622,720 in two repeats) | allowed: **observed** (the store buffer is real) |
| SB, `mov` + `mfence` | `r1 = 0 and r2 = 0` | 2,000,000 | 0 | forbidden |
| SB, `xchg` store | `r1 = 0 and r2 = 0` | 2,000,000 | 0 | forbidden |
| MP, plain `mov` store/load | `flag = 1 and data = 0` | 2,000,000 | 0 | forbidden |
| LB, plain `mov` | `r1 = 1 and r2 = 1` | 2,000,000 | 0 | forbidden |
| IRIW, plain `mov` (4 threads) | the two readers see the two writes in opposite orders | 1,000,000 | 0 | forbidden (TSO is multi-copy atomic) |

The very high SB rate comes from releasing both threads through the same flag within nanoseconds (the earlier driver in 6.19 synchronises differently and sees about one in 750 to 9,600); the rate is a property of the harness, the **zero** counts of the forbidden outcomes and the non-zero SB count are the result.

**Primitive tests.**

| Test | Setup | Result |
| :--- | :--- | :--- |
| Bounded CAS increment (`gate_update_bounded`, budget 4) | 4 threads x 1,000,000 | 3,999,795 committed + 205 bound-exceeded = 4,000,000; counter equals the commits; the `lock xadd` counter reached exactly 4,000,000 (wait-free) |
| `cmpxchg16b` gate | 4 threads x 250,000 increments of a 16-byte pair `{+1, +3}` | `lo = 1,000,000`, `hi = 3,000,000` (76,081 failed attempts retried by the caller); a mismatching expected pair returns `0` and the observed pair |
| Dependency counter | 6 threads, 200,000 joins | every join had exactly one last arriver and ended at 0; an arrival at 0 reports over-arrival |
| Bounded MPMC ring, capacity 1024 | 2 producers, 2 consumers, 500,000 items each, retry budget 64 | 1,000,000 popped; checksum equal to the expected sum (no loss, no duplicate); per-producer order preserved at each consumer; about 26,100,000 `full` and 15,000,000 `empty` results (the harness retries immediately, so these count spins, not lost work), 9 + 11 push and 6 + 4 pop bound-exceeded |
| Seqlock | 1 writer (2,000,000 writes), 3 readers, budget 64 | 10,002,855 reads accepted, **0 torn**, 480,991 reader bound-exceeded results |
| Mailbox (`cmpxchg` post, `xchg` take) | 1 producer, 1 consumer, 500,000 messages | each message delivered exactly once (counts and sums equal) |
| Epoch advance (semantic) | 3 slots: one active in epoch 4 / epoch 5, one idle | an active CPU in epoch 4 blocks the advance from 5; with all active CPUs in epoch 5 it advances to 6 and the idle slot is ignored |

**Throughput and latency (informational: shared VM, 2.1 GHz Xeon, vCPUs not exclusive, one run, includes harness loop overhead).** Uncontended single thread: `lock cmpxchg` 14.6 ns, `lock xadd` 9.0 ns, `lock cmpxchg16b` 26.8 ns, dependency-counter arrival 7.5 ns, ring push+pop pair 20.7 ns, seqlock read 2.2 ns. Contended 2 producers + 2 consumers: about 5.7 million items per second (dominated by harness spinning on full/empty). These numbers are **not** a claim about ring-0 latency or about other hosts.

**Not run on the host (assembled only).** All AArch64 forms (`ldaxr/stlxr`, `cas/casp/swp/ldadd`, `dmb`, `dsb`, `wfe`, `sev`, `msr daifset`, `tlbi`) assembled with clang 21.1.8 for `aarch64-linux-gnu` (`armv8-a` and `armv8.1-a`), and all RISC-V forms (`lr/sc`, `amoadd`, `amoswap`, `fence`, `wfi`, `csrrci`, `sfence.vma`) for `riscv64-linux-gnu` `rv64gc`; the privileged x86-64 forms (`cli`, `sti`, `hlt`, `monitor`/`mwait`, `invlpg`, `invpcid`, `wrmsr` to the x2APIC ICR, `wrpkru`, `gs:` base access) assembled with GNU `as`. Weak-memory behaviour (acquire/release sufficiency, the `dmb ishst` writer barrier, LL/SC reservation loss), IPIs, TLB shootdowns, interrupt masking, NMI behaviour, per-CPU base registers and everything in Section 11 were **not run**. The x86-64 MP and LB tests cannot show a weak-memory violation: they pass on TSO by construction, which is why their zero counts do not validate the AArch64 or RISC-V orderings.

---

# 21. TESTING & BENCHMARK GUIDANCE

Mandatory matrix (the first group exists natively on x86-64, the rest needs a ring-0 harness, a weakly ordered CPU or both):
1. **Native, done**: litmus SB/MP/LB/IRIW (Section 20), commit-gate contention with bounded retry, 128-bit pair CAS, dependency-counter join exactly-once, bounded ring no-loss/no-duplicate/order, seqlock no torn read, mailbox exactly-once, epoch advance semantics.
2. **Weak-memory (AArch64, RISC-V; not run)**: the same litmus set with acquire/release and with relaxed accesses; MP must show the violation with plain loads/stores and never with `stlr`/`ldar` (or `fence`); ring and seqlock under the `herd7`-style model of the architecture; LL/SC spurious failure injection (every `stxr` fails with probability `p`): no primitive may exceed its bound.
3. **Ring 0 (not run)**: gates and rings called from a nested `hard_irq` and an `nmi` against the interrupted `thread` on the same CPU (the interrupted code is mid-claim): no deadlock, no loss; masked-section bound under `W_IRQ_LONG_CRITICAL`; shootdown with a target that holds interrupts masked for 90 us: the initiator returns at once, `on_complete` runs after the unmask, the frame is not reused earlier (deferred-free check with a poisoned frame).
4. **Property tests**: random interleavings of `retire`/`advance`/`pin` never free an object a pinned CPU can reach; `dep_counter` over-arrival is always reported; a ring never returns a value that was not pushed.
5. **Negative tests**: `bounded_ring` full and empty return their status without waiting; a budget of 1 on a contended gate returns `ERR_SSYNC_BOUND_EXCEEDED`; a misaligned 128-bit word returns `ERR_SSYNC_UNALIGNED`; `tagged_stack` in an `nmi` returns `ERR_SSYNC_CONTEXT_FORBIDDEN`.

```vetra
$test: "supervisor_sync_dep_counter_join_exactly_once" {
    $var: dep_counter join <- dep_counter::new(3u32);
    $var: u32 last_count <- 0u32;
    for ($var: u32 i in 0..3) {
        $match: join.arrive()? {
            arrival::last_arriver => { last_count <- last_count + 1u32; },
            arrival::more_outstanding => { }
        }
    }
    assert_eq(last_count, 1u32);
    $match: join.arrive() {
        Err(supervisor_sync_error::ERR_SSYNC_OVER_ARRIVAL) => { assert_true(true); },
        other => { assert_true(false); }
    }
}

$test: "supervisor_sync_gate_cas_loses_then_defers" {
    $var: AtomicU64 word <- AtomicU64::new(7u64);
    $var: gate_result_u64 first <- gate_cas_once_u64(&word, 7u64, 8u64);
    assert_eq(first.outcome, gate_outcome::committed);
    $var: gate_result_u64 second <- gate_cas_once_u64(&word, 7u64, 9u64);
    assert_eq(second.outcome, gate_outcome::lost_race);
    assert_eq(second.observed, 8u64);
}

$bench: "supervisor_sync_bounded_ring_push_pop" {
    $var: bounded_ring[u64] ring <- bounded_ring[u64]::new(1024u32, &kernel_scratch)?;
    black_box(ring.try_push(1u64));
    black_box(ring.try_pop());
}
```

Benchmarks: uncontended and contended gate latency (ns, p50/p99), ring throughput per producer/consumer count, seqlock reader retries per write, shootdown initiator return time (must be independent of the targets' masked time), time from last ack to `on_complete`, reclamation latency in epochs. Report the retry-bound hit rate next to every throughput number.

---

# 22. THREAT MODEL AND HONEST LIMITS

- **Non-blocking is not fast and not fair.** Lock-free primitives guarantee that *some* caller progresses, not each one; under contention a caller can lose repeatedly. This library turns that into an explicit result (the bound, then the asynchronous fallback). Measured: 205 of 4,000,000 gate calls (0.005 percent) hit a budget of 4 at 4-way contention on this VM; real ring-0 contention differs.
- **Head-of-line delay in the bounded ring.** A producer that claims a position and is interrupted before publishing leaves that cell `slot_not_ready`; consumers reaching it return and retry later even if later cells are ready. Nothing waits, but the delay is real and can be long if the producer's CPU is stalled (a hypervisor deschedules the vCPU). For critical paths use per-CPU `spsc_ring` (the local top half is the only producer).
- **Seqlock readers can starve** behind a writer that writes continuously; the bound converts that into `ERR_SSYNC_BOUND_EXCEEDED`.
- **Asynchronous TLB shootdown widens the stale-translation window.** Until every target acknowledged, a remote CPU may still use the old translation (including a stale writable one). The library keeps this safe only by the deferred-free rule (Section 8): the old frame is not reused, freed or zeroed-for-reuse before `on_complete`. Code that relied on "after `unmap` returns, nobody can touch the page" must wait for the completion callback; a missing deferred-free in the frame allocator is a use-after-unmap exposure (**PENDING `R15-R0S-12`**). Speculation-based side channels (Meltdown/Spectre classes), `lfence` placement and microarchitectural timing of `lock` instructions are out of scope; CAS contention is a timing channel between CPUs sharing a line.
- **ABA.** `tagged_ptr` (64-bit generation) is not practically wrappable; `tagged_u64` with a 32-bit generation wraps after `2^32` publishes of one word (about 43 seconds at 10^8 publishes per second) and therefore **requires** epoch or hazard protection of the underlying nodes; the library says so in the signature of `tagged_index_cas_once`.
- **LL/SC weakness (AArch64 v8.0, RISC-V without Zacas).** Spurious failure and reservation-granule sharing make `*_once` fail without any other CPU interfering; the library reports it as `lost_race` and the bounded forms are budgeted for it. Unbounded LL/SC loops are forbidden. A misaligned or cross-granule layout can make progress impossible on some implementations; the placement rules of Section 3 exist for this reason.
- **Interrupt masking is not synchronisation.** It does not exclude other CPUs; it is bounded to `CRITICAL_INSN_MAX` instructions, and the bound is checked only in debug builds.
- **What was and was not verified.** Only x86-64 user-mode behaviour on one shared VM was executed. No ring-0, no weakly ordered CPU, no IPI, no TLB shootdown, no NMI. Passing tests on TSO prove nothing about AArch64 or RISC-V orderings. No formal proof or model-checker run is claimed; the protocols are small enough for exhaustive model checking (the explorer in [`$std::devtools::sysdev`](../devtools/base/std-devtools-sysdev-library.md) is the intended tool) and have not been checked that way.
- **Operating-system tables** are quoted from public interfaces; closed systems (Windows, macOS) could not be inspected, kernel versions differ, and entries marked `verify` are not confirmed. `PREEMPT_RT` Linux changes the meaning of several lock names (not used here).
- **Scheduler and virtualisation.** On a hypervisor a vCPU can be descheduled at any instruction; non-blocking primitives tolerate that (no waiter spins on it) but their latency does not; the numbers of Section 20 include such effects.

---

# 23. PENDING REGISTER (`R15-R0S-nn`)

| Id | Question | Default (applied above) | Alternatives | Rationale / dependency |
| :--- | :--- | :--- | :--- | :--- |
| **R15-R0S-01** | numeric budgets `GATE_RETRY_MAX`, `RING_RETRY_MAX`, `SEQ_RETRY_MAX`, `EPOCH_CPU_MAX`, `CRITICAL_INSN_MAX` | 8, 16, 32, 1024, 64 | per-target values from measurements on ring 0 | each budget times the memory operations of one attempt must stay below `gate_ops_max` (256, itself `R3-NB-01`); tests in Section 20 used larger budgets only to measure |
| **R15-R0S-02** | allocation of the error band | `supervisor_sync_error` `E11060..E11079` (20 slots, 16 used) | a 30-code slot, or a namespace-1 band | registered in 8.12; widen only by the overflow rule 8.5.6 |
| **R15-R0S-03** | `@sync_gate`, `@nmi_safe`, `@irq_safe` context attributes and the `vetra check --gates` rule for them | proposed attributes; until adopted the contract is documentation plus the debug check `ERR_SSYNC_CONTEXT_FORBIDDEN` | one attribute `@context(thread|soft_irq|hard_irq|nmi)` | conventions define no such attribute (cf. `R2-G3-01` `@async_signal_safe`) |
| **R15-R0S-04** | the `hard_irq` / `soft_irq` / `thread` / `nmi` context names as language-visible values | documentation names only | an `$intr_ctx` construct | needs the interrupts library to expose the current context |
| **R15-R0S-05** | Linux interface names and versions: `try_cmpxchg128`, `system_has_cmpxchg128`, AMD `INVLPGB` broadcast support | `verify` cells | pin a minimum kernel version | no kernel tree on this host |
| **R15-R0S-06** | RISC-V double-word commit | Zacas `amocas.q` when present, else packed `tagged_u64` + epoch | sharded fallback | Zacas not available to test |
| **R15-R0S-07** | module name without digits (`supervisor_sync`) instead of `ring0_sync` | `supervisor_sync`, enum `supervisor_sync_error`, prefix `ERR_SSYNC_` | keep `ring0_sync` and exempt the name | the "no digits in names" rule vs the requested spelling |
| **R15-R0S-08** | Windows x86 (32-bit) and ARM64 IRQL values; the exact `InterlockedCompareExchange128` availability per architecture | x64 values in Section 9.3 | WDK header audit | closed platform, `verify` |
| **R15-R0S-09** | XNU `mp_cpus_call` mode semantics, `PERCPU_GET` availability, `os_atomic` private header names | `verify` cells | audit of a specific XNU tag | `verify` |
| **R15-R0S-10** | Apple per-thread TSO mode and 128-byte lines for kernel code | not used; `CACHE_LINE_PAD = 128` | use TSO mode for x86-translated tasks | needs Apple documentation or a test host |
| **R15-R0S-11** | AArch64 and RISC-V execution of the assembled forms | assembled only | QEMU system-mode weak-memory runs; hardware | no AArch64/RISC-V host (cf. `ARM-VK-1`) |
| **R15-R0S-12** | deferred free of frames after an asynchronous shootdown | design rule of Section 8; the frame allocator quarantines until `on_complete` | wait synchronously (rejected: RS-08) | requires the `$vmem` frame allocator and `std-kernel-library.md` `unmap_page` to expose the completion |
| **R15-R0S-13** | the non-normative gate-time targets (p99 `< 20 us`, `< 100 ns` per 128-bit CAS) | inherited from NB-09 and execution engine 17.1 | measured ring-0 values | measured only in user mode here |
| **R15-R0S-14** | whether idle-loop `hlt`/`wfi`/`wfe`/`mwait` helpers belong in this library | not provided (Section 12); idle belongs to `$std::interrupts` 12.4 | add `idle_once` | owner scope question |

---

# 24. IMPLEMENTATION STATUS

| Item | Status |
| :--- | :--- |
| Specification (this document) | written; design only |
| Code under `vetra/std/systems/supervisor_sync.vtra` | not started |
| x86-64 assembly (commit gates, counters, mailbox, bounded ring, seqlock, epoch advance, litmus) | assembled and **executed natively** in user mode (Section 20); blocks in `vetra/x86_64/...` 6.22 |
| x86-64 privileged forms (`cli`, `sti`, `invlpg`, `wrmsr` IPI, `monitor`/`mwait`, `wrpkru`) | assembled only |
| AArch64 forms (LL/SC and LSE, barriers, `daif`, `tlbi`, `wfe`/`sev`) | assembled only (clang 21.1.8); blocks in `vetra-bootstrap-arch-aarch64.md` 3.7 |
| RISC-V forms | assembled only (`rv64gc`); same document |
| Linux / Windows / XNU / FreeBSD integration | tables only; nothing built against a kernel |
| Registry band | `E11060..E11079` registered; `check_codes.py` passes |
| Scaffolding row, runtime-library row, see-also lines | added in the same change |
| Model checking, weak-memory runs, ring-0 tests | not done |

---

# 25. WORKED EXAMPLES

## 25.1 `__pipeline__` slot commit with a double-word gate and dependency counters

```vetra
at $env:$path::$default <- "std.systems.supervisor_sync" get {
    "gate_cas_once_u128", "gate_outcome", "dep_counter", "arrival", "bounded_ring", "ring_status", "supervisor_sync_error"
}

$struct: waitlist_slot { u64 task_id; u32 priority; u32 sequence; }

# Top half (SYNC-GATE): reserve the slot with one 128-bit CAS; never loops, never waits.
$fn:"pipeline_commit_slot"(&AtomicU128 head, u128 expected, u128 staged) -> Result[$void, supervisor_sync_error] {
    $var: gate_result_u128 r <- gate_cas_once_u128(head, expected, staged);
    $match: r.outcome {
        gate_outcome::committed => { $ret Ok(()); },
        other => { $ret Err(supervisor_sync_error::ERR_SSYNC_BOUND_EXCEEDED); }   # caller re-stages in the bottom half
    }
}

# Bottom half (ASYNC): a predecessor finished; the last predecessor makes the node ready.
$fn:"pipeline_predecessor_done"(&dep_counter pending, &bounded_ring[u64] ready_ring, u64 task_id) -> ring_status {
    $match: pending.arrive() {
        Ok(arrival::last_arriver) => { $ret ready_ring.try_push(task_id); },
        Ok(arrival::more_outstanding) => { $ret ring_status::ok; },
        Err(e) => { $ret ring_status::bound_exceeded; }
    }
}
```

## 25.2 Acknowledged TLB shootdown without waiting

```vetra
at $env:$path::$default <- "std.systems.supervisor_sync" get {
    "gate_cas_once_u64", "gate_outcome", "ipi_service_async", "tlb_range", "ipi_ticket", "supervisor_sync_error"
}

$fn:"unmap_one_page_async"(&AtomicU64 entry, u64 old_pte, u64 empty_pte, &ipi_service_async ipi, &tlb_range range, &$list[u32] cpus) -> Result[ipi_ticket, supervisor_sync_error] {
    $var: gate_result_u64 r <- gate_cas_once_u64(entry, old_pte, empty_pte);          # the only gate
    $if (r.outcome != gate_outcome::committed) { $ret Err(supervisor_sync_error::ERR_SSYNC_BOUND_EXCEEDED); }
    $ret ipi.tlb_shootdown_async(range, cpus, release_frame_after_acks);              # returns at once; the callback frees the frame
}

$fn:"release_frame_after_acks"(u64 ticket_id) -> $void {
    # runs from the __pipeline__ bottom half after the LAST acknowledgement: now the old frame may be reused
    quarantine_release(ticket_id);
}
```

## 25.3 Optimistic read of an engine descriptor with a bounded retry

```vetra
at $env:$path::$default <- "std.systems.supervisor_sync" get { "seq_cell", "step_budget", "supervisor_sync_error" }

$struct: tc_ring_sizes { u32 p0_slots; u32 p1_slots; u32 p2_slots; }

$fn:"read_ring_sizes"(&seq_cell[tc_ring_sizes] cell) -> Result[tc_ring_sizes, supervisor_sync_error] {
    $ret cell.read_bounded(step_budget(retries_max: 32u32));       # Err(ERR_SSYNC_BOUND_EXCEEDED): use the last published snapshot or ask asynchronously
}
```

---

# 26. ADDENDUM EXPORT DECLARATIONS (`$export`)

> **Convention (`GAP-EXPORT-002`)**: additive `$export: { ... }` blocks per module are permitted under [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { supervisor_sync_error };
    $fn: { supervisor_sync_error_message, supervisor_sync_error_is_retryable }
}
```

## Container adapters

Records of this module that cross a process, node or storage boundary are encoded as unified value container values (`docs/conventions/unified-value-container-format.md`, section 15): one sequential struct per record, never an in memory dump. Part `container` of the module; statuses are the `ERR_VALUE_CONTAINER_*` band; seal and encrypt with the crypto facing `seal_value` and `encrypt_value` of `std/crypto/secure_transport` before transfer.

| Functions | Record | Layout |
| :--- | :--- | :--- |
| `supervisor_sync_container_ring_message_encode` / `_decode` | record `ring_message` | schema text `ring_message`, version 1, then the fields in parameter order |
| `supervisor_sync_container_mailbox_message_encode` / `_decode` | record `mailbox_message` | schema text `mailbox_message`, version 1, then the fields in parameter order |
| `supervisor_sync_container_ipi_message_encode` / `_decode` | record `ipi_message` | schema text `ipi_message`, version 1, then the fields in parameter order |
