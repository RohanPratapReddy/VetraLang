# UNIVERSAL MICROKERNEL PRIMITIVES & CAPABILITY SECURITY LIBRARY ($std::kernel)

- **NOTE**: This specification defines the complete Universal Microkernel Primitives & Capability Security Library (`$std::kernel`, aliased as `$std::sys::kernel`). It provides capability-based access control (CNode, CapTable, revocation trees, untyped-memory retyping), multi-level page table spaces, synchronous/asynchronous IPC rendezvous ports and notifications, and real-time Thread Control Block (TCB) schedulers. For kernel development tooling (UKI/ISO packing, QEMU+GDB test harness, PML4/5 `W^X` auditor, Lockdep cycle checker, eBPF/ftrace & kdump symbolizer), see [`$std::devtools::sysdev`](../devtools/base/std-devtools-sysdev-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (see also, ring-0 synchronizers)**: the non-blocking primitives under the `SYNC-GATE`s of this library (revocation poison, page-table publish, rendezvous slot commit, notification word, run-queue handoff) and the asynchronous acknowledged form of the TLB shootdown of Section 3 (ack counter + completion callback, deferred frame free) are specified in [`std-ring0-synchronizers-library.md`](std-ring0-synchronizers-library.md) (`$std::systems::supervisor_sync`).
- **NOTE (execution model)**: Vetra is Hyper-Async. Kernel-facing operations that wait for another party (IPC rendezvous, `call`, notification wait, thread join, large revocations) are `ASYNC`: at the userspace boundary they return `$handle[Result[T, KernelError]]` and the calling `$routine` suspends - the kernel thread is parked in `BlockedOnIpc` and woken by the partner's commit (`$intr`/`$intr_cycle` style completion), nobody spins. Pure computations (rights algebra `verify`, address arithmetic, TCB/EDF admission tests, translation of an already-mapped address, `PageTableEntry` bit packing) are `COMPUTE`. The **only** `SYNC-GATE`s are the minimal in-kernel commits the brief allows: (a) the page-table/TLB commit of `map_page`/`unmap_page`/`protect_range`/`map_huge_page` (single entry publish + shootdown ack), (b) the capability/ECC trap path and the atomic revocation-flag commit of `CapabilityManager::revoke` (the root is poisoned atomically; descendants are then swept incrementally and preemptibly), (c) the top-half ISR acknowledge and the context-switch register-save commit, (d) the atomic rendezvous slot commit of `IpcPort` (message handoff between sender and receiver), and (e) constant-time zeroization of frames on retype/unmap. Section 1.1 tabulates every group. The first-round `Result[T, string]` signatures are replaced by the typed [`KernelError`](#9-typed-error-model-kernelerror).

## Table of contents
1. Architecture, memory tiers & execution classes
2. Capability-based access control, kernel objects, untyped memory
3. Virtual memory & page tables
4. Microkernel IPC, endpoints & notifications
5. Thread control blocks & scheduler (EDF, fixed priority, mixed criticality)
6. Formal state machine: kernel thread execution (`$stmac`)
7. SMT hyperthread scheduler activations & nano-routine fastpaths
8. Interrupt capabilities
9. Typed error model (`KernelError`)
10. Unified `$export` manifest
11. Ownership, thread-safety & complexity
12. Cross-language mapping & migration tables
13. Performance & platform notes
14. Testing & benchmark guidance
15. Worked examples
16. Addendum `$export`

---

# 1. ARCHITECTURE, MEMORY TIERS & EXECUTION CLASSES

`$std::kernel` implements foundational microkernel abstractions with zero ambient authority:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::kernel::cap`** | Capability derivation, rights attenuation (Read, Write, Grant), revocation trees, untyped retype | `$vmem.$tier0_cache` (hot CapTables / CNode slots, 64-byte aligned), `$tier2_dram` for large CNodes |
| **`$std::kernel::vm`**  | Multi-level page tables (PML4/PML5/Sv39/Sv48/AArch64), page fault handlers, TLB shootdown broadcasting | page-table pages `$tier2_dram` (kernel direct map); canonical alias `$tier1_vram` (older text: `$tier1_sram`) only for firmware/SRAM-resident kernels; CPU MMU |
| **`$std::kernel::ipc`** | Microkernel fast register IPC rendezvous, synchronous message endpoints, notifications | CPU Registers (`x0-x7` / `rax-rdx`); extended payload via the IPC buffer page `$tier2_dram` |
| **`$std::kernel::sched`**| Thread Control Blocks (TCB), Earliest Deadline First (EDF) real-time scheduling, scheduling contexts | `$vmem.$tier0_cache` (per-core run-queue heads) |

- For low-level hardware exceptions (`#PF`, `#GP`, `#UD`, `#DF`), programmable IDT/IVT/APIC/GIC/PLIC/NVIC controllers (`IdtBuilder`, `LocalApic::broadcast_tlb_shootdown`), `$std::kernel::ipc` syscall trap gates, `$std::kernel::sched` `TimerInterrupt` preemption, custom interrupt builders, and trap-to-exception bridges, see [`$std::interrupts`](std-interrupts-library.md).
- Kernel objects never reside on `$tier3_cxl`, `$tier4_zram` or `$tier5_storage` (a page fault on the page-fault path would be unrecoverable); user frames mapped *into* address spaces may come from any tier through the frame allocator, with `$tier3_cxl` frames carrying the extra `NUMA-far` attribute.

## 1.1 Execution class of every API group

| API group | Class | Notes |
| :--- | :--- | :--- |
| `CapabilityManager::verify/derive_rights`, `Capability` rights algebra, `cnode_stats`, `AddressSpaceManager::translate` (already-mapped), `PageTableEntry::encode/decode`, `ThreadScheduler::admission_test`, `ipc_transfer_6regs` register staging | `COMPUTE` | wait-free |
| `CapabilityManager::mint/derive_badge/move_cap/delete_cap/retype` | `COMPUTE` + `SYNC-GATE` slot commit | the CDT link/unlink is one atomic commit |
| `CapabilityManager::revoke` | `ASYNC` | `$handle[Result[u64, KernelError]]`; atomic root poisoning is the `SYNC-GATE`; the descendant sweep is preemptible and `O(D)` |
| `AddressSpaceManager::map_page/unmap_page/protect_range/map_huge_page` | `ASYNC` (waits for remote TLB-shootdown acks) with a `SYNC-GATE` for the table-entry publish | `$handle[Result[void, KernelError]]` |
| `handle_page_fault` | `COMPUTE` decision + `SYNC-GATE` commit of the repaired entry | runs in the fault top half; must not block |
| `IpcPort::send/receive/call/reply_and_wait`, `NotificationObject::wait` | `ASYNC` | rendezvous commit is the `SYNC-GATE` |
| `IpcPort::try_send`, `NotificationObject::signal`, `NotificationObject::poll` | `COMPUTE` + atomic commit | never block |
| `ThreadScheduler::admit_thread/set_edf_deadline/pin_to_core/preempt_now` | `COMPUTE` + `SYNC-GATE` commit of the run-queue change | |
| `ThreadScheduler::schedule_next`, context switch | `SYNC-GATE` (register-save/restore commit) | kernel-internal |
| `ThreadScheduler::yield_current` | `ASYNC` (parks the routine until redispatch) | |
| Frame zeroization on retype/unmap | `SYNC-GATE` (constant-time) | |

---

# 2. CAPABILITY-BASED ACCESS CONTROL ($std::kernel::cap)

Authority to perform operations on any kernel object requires holding an explicit capability token:

```vetra
$enum: CapabilityRights {
    None        <- 0x00,
    Read        <- 0x01,
    Write       <- 0x02,
    Execute     <- 0x04,
    Grant       <- 0x08,
    AllRights   <- 0x0F
}

$enum: ObjectKind {
    Untyped, CNode, Thread, Endpoint, Notification, Frame, PageTable, AddressSpace,
    IrqHandler, IrqControl, SchedContext, Reply, DeviceFrame, AsidPool
}

$struct: Capability {
    u64 object_pointer;         # Pointer to underlying kernel object
    CapabilityRights rights;
    u32 badge;                  # Non-forgeable client identifier badge
    u32 derivation_depth;
    ObjectKind kind <- ObjectKind::Frame;
    u32 generation;             # slot generation: detects use of a stale (deleted/revoked) capability value
}

$struct: CNodeSlotStats {
    u32 total_slots;
    u32 occupied_slots;
    u32 max_derivation_depth;
}

$class: "CapabilityManager" {
    $fn:"mint"(Capability parent_cap, CapabilityRights attenuated_rights, u32 badge) -> Result[Capability, KernelError];
    $fn:"derive_badge"(Capability parent, u32 new_badge, CapabilityRights mask) -> Result[Capability, KernelError];
    $fn:"move_cap"(u64 src_cnode, u32 src_slot, u64 dst_cnode, u32 dst_slot) -> Result[void, KernelError];
    $fn:"copy_cap"(u64 src_cnode, u32 src_slot, u64 dst_cnode, u32 dst_slot, CapabilityRights mask) -> Result[void, KernelError];   # creates a CDT child of the source
    $fn:"delete_cap"(u64 cnode, u32 slot) -> Result[void, KernelError];                    # Deletes single slot without revoking siblings
    $fn:"revoke"(Capability root_cap) -> $handle[Result[u64, KernelError]];                # Recursively revokes all derived capabilities (returns count)
    $fn:"verify"(Capability cap, CapabilityRights required_rights) -> bool;
    $fn:"retype"(Capability untyped, ObjectKind kind, u8 size_bits, u32 count, u64 dst_cnode, u32 dst_first_slot) -> Result[u32, KernelError];
    $fn:"cnode_stats"(u64 cnode) -> CNodeSlotStats;
}
```

The first-round split `CapabilityManagerExt` is **merged** into `CapabilityManager` (all its operations are listed above); the old name no longer exists.

**Rights algebra**: `child.rights = parent.rights & attenuated_rights` (rights only ever shrink); `Grant` is required on the parent to mint or copy (without it: `ERR_KERNEL_GRANT_DENIED`); a capability with `badge != 0` cannot be re-badged by a holder (badges are set once, by the endpoint owner, so servers can identify clients unforgeably); `verify` is `(cap.rights & required) == required` **and** `cap.generation == slot.generation` (a stale copy of a deleted capability fails with `ERR_KERNEL_CAPABILITY_REVOKED`).

**Capability Derivation Tree (CDT)**: every capability records its parent; `mint`/`copy_cap` create children (`derivation_depth = parent.depth + 1`, bounded by `MAX_CDT_DEPTH = 64`, else `ERR_KERNEL_DERIVATION_DEPTH_EXCEEDED`). `revoke(root)` poisons the root's *revocation epoch* atomically (SYNC-GATE) - from that instant any `verify` on any descendant fails - and then sweeps and frees descendants incrementally with preemption points every 64 nodes so a huge tree cannot create unbounded interrupt latency (`O(D)` total work, `O(1)` worst-case time between preemption points). `delete_cap` removes one slot; if it was the last capability to an object, the object is destroyed and its memory returns to the parent `Untyped`.

**Untyped memory and retyping (seL4 model)**: all kernel memory is allocated by *retyping* `Untyped` capabilities (`retype(untyped, kind, size_bits, count, dst_cnode, first_slot)`): the kernel carves aligned objects out of the untyped region (watermark allocator), zeroizes them (SYNC-GATE constant-time zeroization), and installs capabilities in consecutive destination slots; there is no kernel heap, so a malicious client cannot exhaust kernel memory it was not given. Failure modes: `ERR_KERNEL_UNTYPED_EXHAUSTED`, `ERR_KERNEL_INVALID_ALIGNMENT`, `ERR_KERNEL_SLOT_OCCUPIED`, `ERR_KERNEL_RETYPE_INVALID` (e.g. retyping an untyped that already has children into a larger object).

---

# 3. VIRTUAL MEMORY & PAGE TABLES ($std::kernel::vm)

Manages multi-level paging structures and hardware MMU translation tables:

```vetra
$struct: PageTableEntry {
    u64 physical_frame_address;
    bool present;
    bool writable;
    bool user_accessible;
    bool write_through;
    bool cache_disabled;
    bool execute_disable;
}

$enum: PageSize {
    Size4KiB,
    Size2MiB,
    Size1GiB
}

$enum: MemoryType { WriteBack, WriteThrough, Uncached, WriteCombining, Device }

$struct: VmMappingInfo {
    u64 virtual_addr;
    u64 physical_addr;
    PageSize page_size;
    CapabilityRights rights;
    bool dirty;
    bool accessed;
    MemoryType mem_type;
    u16 asid;
}

$class: "AddressSpaceManager" {
    $field: u64 root_page_table_cr3;
    $field: u16 asid;

    $fn:"new"() -> AddressSpaceManager;
    $fn:"map_page"(u64 virt_addr, u64 phys_addr, CapabilityRights rights) -> $handle[Result[void, KernelError]];
    $fn:"map_page_ex"(u64 virt_addr, u64 phys_addr, CapabilityRights rights, MemoryType mt) -> $handle[Result[void, KernelError]];
    $fn:"map_huge_page"(u64 virt, u64 phys, PageSize size, CapabilityRights rights) -> $handle[Result[void, KernelError]];
    $fn:"unmap_page"(u64 virt_addr) -> $handle[Result[void, KernelError]];
    $fn:"protect_range"(u64 virt_start, u64 page_count, CapabilityRights new_rights) -> $handle[Result[void, KernelError]];
    $fn:"translate"(u64 virt_addr) -> Result[VmMappingInfo, KernelError];
    $fn:"handle_page_fault"(u64 faulting_address, u32 error_code) -> bool;
    $fn:"broadcast_tlb_shootdown"(u64 virt_addr, u64 page_count) -> $handle[void];
    $fn:"switch_to"() -> void;                                                                 # load root (CR3/TTBR0/SATP) with the ASID/PCID, no flush when ASID is live
}
```

The first-round split `AddressSpaceManagerExt` is **merged** into `AddressSpaceManager`; the old name no longer exists.

**Rules**
- **W^X**: `map_page`, `map_huge_page`, `protect_range` enforce `Write` and `Execute` never both set unless the caller presents an explicit kernel JIT capability (`ObjectKind::Frame` with the `jit` badge); violation returns `ERR_KERNEL_WX_POLICY_VIOLATION`.
- **Alignment**: `virt_addr`/`phys_addr` must be aligned to the page size (`ERR_KERNEL_INVALID_ALIGNMENT`), canonical (`ERR_KERNEL_ADDRESS_OUT_OF_RANGE(addr)`), and `map_page` on a present page returns `ERR_KERNEL_PAGE_ALREADY_MAPPED` (never silently replaces: replacement requires `unmap_page` first so TLB coherence is explicit).
- **TLB coherence**: `unmap_page`/`protect_range`/`map` over a previously present entry perform: publish new PTE -> local `INVLPG`/`TLBI` -> IPI/`INVLPGB`/`TLBI IS` to every core whose `active_asid` equals this space (tracked in a per-space CPU bitmask) -> wait for acks (bounded `tlb_shootdown_timeout_us`, default 1000; `ERR_KERNEL_TLB_SHOOTDOWN_TIMEOUT` otherwise). Ranges up to 33 pages use per-page invalidation; larger ranges flush the whole ASID. Batched unmaps issue **one** shootdown.
- **ASIDs/PCIDs**: 12-bit PCID (x86-64), 8/16-bit ASID (ARM64), 9-16-bit ASID (RISC-V); `ERR_KERNEL_ASID_EXHAUSTED` triggers a generation rollover (global flush) in the allocator, never a failure visible to userspace unless the pool object itself is full.
- **Page-fault protocol**: `handle_page_fault` classifies the fault from the hardware error code (not-present/protection, write, user, instruction-fetch, reserved-bit). Spurious faults (stale TLB after a concurrent upgrade) are resolved by re-translation. Real faults are turned into an IPC to the thread's registered **pager** endpoint (a user-level server resolves it and replies with a mapping, see Section 15.2); no pager = the thread is faulted (`$state_thread_terminated` with the fault recorded). Copy-on-write is a pager policy, not a kernel feature.
- **Huge pages**: 2 MiB/1 GiB leaf entries require physically contiguous, naturally aligned frames; promotion/demotion of existing 4 KiB runs is a **pager** job (the kernel only maps what it is told).
- **Supported formats**: x86-64 4-level (`PML4`) and 5-level (`PML5`), AArch64 4 KiB granule 48-bit (`TTBR0/TTBR1` split), RISC-V `Sv39`/`Sv48`/`Sv57`; `PageTableEntry` encodes/decodes the architecture-neutral view (`NX` becomes `UXN|PXN` on ARM64, `X` clear on RISC-V).

---

# 4. MICROKERNEL IPC, ENDPOINTS & NOTIFICATIONS ($std::kernel::ipc)

Enables microsecond-level message passing and capability delegation across thread boundaries:

```vetra
$struct: IpcMessage {
    u64 label;
    $arr[u64, 4] fast_registers;                 # Direct CPU register payload
    $buf[u8] extended_payload;
    Option[Capability] transferred_capability;
}

$class: "IpcPort" {
    $field: u32 port_id;

    $fn:"create"(u32 port_id) -> IpcPort;
    $fn:"send_rendezvous"(IpcMessage msg) -> $handle[Result[void, KernelError]];                   # suspends until receiver arrives
    $fn:"receive_rendezvous"() -> $handle[Result[IpcMessage, KernelError]];
    $fn:"call"(IpcMessage request) -> $handle[Result[IpcMessage, KernelError]];                    # Atomic send + receive (single-use reply capability)
    $fn:"send_timeout"(IpcMessage msg, u64 timeout_ns) -> $handle[Result[void, KernelError]];
    $fn:"receive_timeout"(u64 timeout_ns) -> $handle[Result[IpcMessage, KernelError]];
    $fn:"try_send"(IpcMessage msg) -> Result[bool, KernelError];                                    # non-blocking: Ok(false) if no receiver waiting
    $fn:"reply_and_wait"(IpcMessage reply) -> $handle[Result[IpcMessage, KernelError]];            # seL4-style ReplyRecv
    $fn:"close"() -> void;                                                                            # wakes all waiters with ERR_KERNEL_IPC_PORT_CLOSED
}

$struct: NotificationWord { u64 bits; }

$class: "NotificationObject" {
    $fn:"create"() -> NotificationObject;
    $fn:"signal"(u64 badge_bits) -> Result[void, KernelError];                    # atomic OR into the word; wakes a waiter; never blocks (usable from ISR top half)
    $fn:"wait"() -> $handle[Result[u64, KernelError]];                              # returns and clears the word
    $fn:"poll"() -> u64;
}
```

`IpcPortExt` of the first round is **merged** into `IpcPort`. **Semantics**: synchronous rendezvous - a sender and a receiver meet at the endpoint; the first to arrive queues (FIFO per endpoint, bounded by `endpoint_queue_depth`, default 256, `ERR_KERNEL_ENDPOINT_QUEUE_FULL`); on meeting, the kernel copies the 4 fast registers directly sender->receiver registers (no memory), the `extended_payload` through the IPC buffer pages (copy up to `ipc_mtu`, default 4096 bytes, `ERR_KERNEL_IPC_PAYLOAD_TOO_LARGE` above), and moves the transferred capability (requires `Grant` on the endpoint capability used for the send). `call` additionally mints a one-shot **reply capability** into the callee's reply slot: it can be used exactly once and only by the thread that received it, so a server can neither replay nor forge replies (`ERR_KERNEL_NO_REPLY_CAPABILITY` if used twice). Priority inheritance/donation: a `call` donates the caller's scheduling context (priority/budget) to the server for the duration of the request, which bounds priority inversion on the call chain (see Section 5). Notifications are asynchronous one-word signals (like seL4 notifications / Linux eventfd): `signal` ORs bits atomically and is legal from interrupt context, `wait` consumes them; many signals coalesce into one wakeup.

---

# 5. THREAD CONTROL BLOCKS & SCHEDULER ($std::kernel::sched)

```vetra
$enum: ThreadState {
    Created,
    Ready,
    Running,
    BlockedOnIpc,
    Preempted,
    Terminated
}

$enum: SchedClass { Idle, Fair, FixedPriority, Deadline }

$struct: ThreadControlBlock {
    u64 thread_id;
    u32 priority;
    u64 deadline_timestamp;
    u64 time_slice_nanoseconds;
    u64 stack_pointer_rsp;
    u64 instruction_pointer_rip;
    ThreadState state;
    SchedClass sched_class <- SchedClass::FixedPriority;
    u64 period_ns <- 0u64;               # EDF period (0 = aperiodic)
    u64 wcet_ns <- 0u64;                 # declared worst-case execution time per period
    u64 budget_remaining_ns <- 0u64;     # scheduling-context budget
    u32 affinity_mask <- 0xFFFF_FFFFu32;
    u32 last_core <- 0u32;
}

$struct: SchedulerStats { u64 context_switches; u64 deadline_misses; u64 preemptions; $arr[u64, 8] runq_depth_per_core; u64 max_sched_latency_ns; }

$class: "ThreadScheduler" {
    $fn:"admit_thread"(ThreadControlBlock tcb) -> Result[void, KernelError];
    $fn:"schedule_next"() -> Option[u64];                                       # Returns next thread_id to context-switch (kernel-internal SYNC-GATE)
    $fn:"yield_current"() -> $handle[void];
    $fn:"set_edf_deadline"(u64 thread_id, u64 deadline_ns, u64 wcet_ns) -> Result[void, KernelError];
    $fn:"set_periodic"(u64 thread_id, u64 period_ns, u64 wcet_ns) -> Result[void, KernelError];     # runs the admission test
    $fn:"admission_test"(&$list[(u64, u64)] period_wcet_pairs) -> bool;                                   # COMPUTE: sum(C/T) <= 1 (EDF) with per-core partitioning
    $fn:"pin_to_core"(u64 thread_id, u32 core_id) -> Result[void, KernelError];
    $fn:"preempt_now"() -> void;
    $fn:"set_priority"(u64 thread_id, u32 priority) -> Result[void, KernelError];
    $fn:"stats"() -> SchedulerStats;
}
```

`ThreadSchedulerExt` of the first round is **merged** into `ThreadScheduler`. **Policy**: strict class order `Deadline` > `FixedPriority` (priorities 0-255, higher wins, round-robin within a priority with `time_slice_nanoseconds`, default 4 ms) > `Fair` > `Idle`. **EDF**: among `Deadline` threads the earliest absolute deadline runs (min-heap, `O(log N)`); admission uses the exact uniprocessor test `sum(C_i / T_i) <= 1` for implicit deadlines (per-core partitioning with first-fit-decreasing; global EDF is not provided because it loses the utilization guarantee, Dhall's effect); a thread that exhausts `budget_remaining_ns` before its deadline is throttled until the next period (`ERR_KERNEL_BUDGET_EXHAUSTED` is delivered to its fault endpoint, not returned from a syscall) and a missed deadline increments `deadline_misses` and raises `ERR_KERNEL_DEADLINE_MISSED(thread_id)` to the thread's watchdog endpoint. `set_edf_deadline` on an inadmissible set returns `ERR_KERNEL_ADMISSION_REJECTED` (the set is unchanged). **Per-core run queues** with work stealing limited to `Fair` class; `pin_to_core` on an offline/invalid core is `ERR_KERNEL_INVALID_CORE`. `Preempted` means "involuntarily descheduled" (quantum end, higher priority arrival); the register state is saved in the TCB.

---

# 6. FORMAL STATE MACHINE: KERNEL THREAD EXECUTION ($stmac)

The lifecycle of a scheduled microkernel thread is governed by **`kernel_thread_execution_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.
- The machine uses the registered `$model` identifier `finite-state-machines` (the first-round `"microkernel-thread"` is not in the model registry of [`state-machines.md`](../../conventions/state-machines.md) section 1.6) and edge-list Form E with named events; metadata pseudo-fields `$id/$name/$desc` became typed fields.

```vetra
# Definition of individual state structs
$struct: $state_thread_created {
    u8 id <- 0u8;          # THREAD_CREATED: TCB allocated; initial stack frame and register context prepared
    u64 thread_id;
}

$struct: $state_thread_ready {
    u8 id <- 1u8;          # THREAD_READY: thread placed in priority run-queue; waiting for CPU core allocation
    u32 core;
}

$struct: $state_thread_running {
    u8 id <- 2u8;          # THREAD_RUNNING: context switch complete; thread executing on physical processor core
    u32 core;
    u64 slice_end_ns;
}

$struct: $state_thread_blocked_ipc {
    u8 id <- 3u8;          # BLOCKED_ON_IPC: thread waiting at IPC rendezvous port for message partner to arrive
    u32 port_id;
}

$struct: $state_thread_preempted {
    u8 id <- 4u8;          # THREAD_PREEMPTED: time slice expired or higher-priority thread awakened; context saved
}

$struct: $state_thread_terminated {
    u8 id <- 5u8;          # THREAD_TERMINATED: thread exit called; capabilities detached; TCB reclaimed
    i32 exit_code;
}

# State machine declaration
$stmac: ($name <- "kernel_thread_execution_fsm"; $model <- finite-state-machines) {
    $states: [
        $struct:$state_thread_created, $struct:$state_thread_ready, $struct:$state_thread_running,
        $struct:$state_thread_blocked_ipc, $struct:$state_thread_preempted, $struct:$state_thread_terminated
    ];
    $init: $struct:$state_thread_created;

    $transition: (from: $state_thread_created,     to: $state_thread_ready,      on: enqueued);
    $transition: (from: $state_thread_ready,       to: $state_thread_running,    on: dispatched);
    $transition: (from: $state_thread_running,     to: $state_thread_blocked_ipc, on: ipc_wait);
    $transition: (from: $state_thread_blocked_ipc, to: $state_thread_ready,      on: ipc_message_arrived);
    $transition: (from: $state_thread_running,     to: $state_thread_preempted,  on: quantum_expired);
    $transition: (from: $state_thread_preempted,   to: $state_thread_running,    on: re_dispatched);
    $transition: (from: $state_thread_running,     to: $state_thread_terminated, on: exit_invoked);
    $transition: (from: $state_thread_blocked_ipc, to: $state_thread_terminated, on: port_closed_or_killed);
    $transition: (from: $state_thread_ready,       to: $state_thread_terminated, on: killed);
}
```

Events are raised by the kernel paths themselves (`enqueued` by `admit_thread`, `dispatched`/`re_dispatched` by `schedule_next`, `ipc_wait` by the rendezvous slow path, `quantum_expired` by the timer top half, `exit_invoked` by the exit syscall). `Preempted -> Running` is `re_dispatched`; a preempted thread that is also made runnable elsewhere goes through `Ready` in the implementation (the model keeps the shorter path because both are `Ready`-equivalent for scheduling). A kill request (`port_closed_or_killed`, `killed`) reclaims the TCB and detaches capabilities; it never leaves a thread in `Running`.

---

# 7. SMT HYPERTHREAD SCHEDULER ACTIVATIONS & NANO-ROUTINE FASTPATHS

Extends `$std::kernel::sched` with non-blocking M:N scheduler activations (upcalls) and register-window fastpaths:

## 7.1 Scheduler Activations (`SchedulerActivationUpcall`)
- When a userspace `$routine` blocks in a kernel page fault or synchronous filesystem I/O call, the kernel raises an immediate `SchedulerActivationUpcall` to the owning `$worker_pool`, handing a fresh standby kernel thread `T_standby` so the core's Chase-Lev deque and SMT siblings never go idle.
- **`SmtSiblingMap`**: Exposes hardware SMT sibling masks and NUMA cache-domain distances directly to `$tc`.
- **`NanoRegWindowFastpath`**: Transfers up to 6 machine registers directly across protection/worker boundaries for sub-microsecond `$nano_routine` IPC without stack allocation.

```vetra
$struct: SchedulerActivationUpcall {
    u64 blocked_routine_id;
    u32 replacement_thread_id;
    u16 smt_core_id;
    string block_reason;               # "page_fault" | "sync_io" | "ipc_wait"
    u64 timestamp_ns;
}

$struct: SmtSiblingMap {
    u16 core_count;
    u8 threads_per_core;
    $arr[u32, 256] sibling_pairs;      # logical id of the SMT sibling, per logical cpu
    $arr[u8, 256] numa_node;           # NUMA node per logical cpu
    $arr[u8, 64] numa_distance;        # SLIT-style distance row for the local node
}

$class: "NanoRegWindowFastpath" {
    $fn:"ipc_transfer_6regs"(u64 r0, u64 r1, u64 r2, u64 r3, u64 r4, u64 r5) -> Result[void, KernelError];
}
```

(The first-round field spellings `$blocked_routine_id: uint64;` / `Arr[uint32:256]` were not valid struct fields; they are replaced by the typed fields above, and the empty `$ret Ok(());` body is replaced by the normative behaviour: the call stages the six registers into the receiver's register frame inside the rendezvous commit, returning `ERR_KERNEL_IPC_PORT_CLOSED` if the target endpoint is gone.) Upcalls are delivered on the standby thread's stack as a normal function call (`activation_handler(&SchedulerActivationUpcall)`), run to completion without blocking, and must call `$yield` to hand the core back; the kernel never blocks a core on behalf of a single user routine. This realises the Anderson et al. scheduler-activations model: the kernel tells user space "your routine blocked / unblocked", user space owns scheduling policy.

---

# 8. INTERRUPT CAPABILITIES

```vetra
$class: "IrqControl" {
    $fn:"bind_irq"(Capability irq_control_cap, u32 irq_number, NotificationObject notif, u64 badge) -> Result[Capability, KernelError];   # returns an IrqHandler capability
    $fn:"ack_irq"(Capability irq_handler_cap) -> Result[void, KernelError];                                                              # unmask after the user-level driver handled it
    $fn:"unbind_irq"(Capability irq_handler_cap) -> Result[void, KernelError];
}
```

User-level drivers hold an `IrqHandler` capability; the kernel's top half masks the line, `signal`s the bound `NotificationObject` with `badge`, and returns - the driver routine wakes in `wait`, services the device, then `ack_irq`. Binding an IRQ number that is not owned by the presented `IrqControl` capability returns `ERR_KERNEL_IRQ_NOT_BOUND`. Hardware specifics (IOAPIC/GIC/PLIC routing, MSI-X vectors) are in [`std-interrupts-library.md`](std-interrupts-library.md).

---

# 9. TYPED ERROR MODEL (`KernelError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `KernelError` -> `@error_band("E10200..E10229")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 9.1 Typed `KernelError` Enum & Helpers

```vetra
@error_band("E10200..E10229")
$enum: KernelError : u16 {
    ERR_KERNEL_CAPABILITY_REVOKED        = 10200,   # Capability node or ancestor was revoked (or stale generation)
    ERR_KERNEL_INSUFFICIENT_RIGHTS       = 10201,   # Capability lacks required Read/Write/Execute/Grant bit
    ERR_KERNEL_GRANT_DENIED              = 10202,   # Attempted mint() without CapabilityRights.Grant
    ERR_KERNEL_DERIVATION_DEPTH_EXCEEDED = 10203,   # CDT (Capability Derivation Tree) max depth reached
    ERR_KERNEL_PAGE_ALREADY_MAPPED       = 10204,   # map_page() called on an already-present virtual page
    ERR_KERNEL_PAGE_NOT_MAPPED           = 10205,   # unmap_page() or translate() on unmapped virtual page
    ERR_KERNEL_WX_POLICY_VIOLATION       = 10206,   # Attempted Write + Execute simultaneous mapping
    ERR_KERNEL_OUT_OF_PHYSICAL_FRAMES    = 10207,   # Physical page frame allocator exhausted
    ERR_KERNEL_IPC_PORT_CLOSED           = 10208,   # Target IpcPort closed or endpoint destroyed
    ERR_KERNEL_IPC_TIMEOUT               = 10209,   # Rendezvous or call() exceeded timeout_ns
    ERR_KERNEL_IPC_PAYLOAD_TOO_LARGE     = 10210,   # extended_payload exceeded kernel IPC MTU
    ERR_KERNEL_INVALID_TCB_STATE         = 10211,   # Scheduler operation invalid for current ThreadState
    ERR_KERNEL_INVALID_CAPABILITY        = 10212,   # null slot, wrong ObjectKind for the operation
    ERR_KERNEL_SLOT_OCCUPIED             = 10213,   # destination CNode slot already holds a capability
    ERR_KERNEL_SLOT_EMPTY                = 10214,   # source CNode slot is empty
    ERR_KERNEL_UNTYPED_EXHAUSTED         = 10215,   # not enough free bytes in the untyped region
    ERR_KERNEL_INVALID_ALIGNMENT         = 10216,   # address or size not aligned to the object/page size
    ERR_KERNEL_ADDRESS_OUT_OF_RANGE(u64),           # 10217: non-canonical / outside the user range (payload: address)
    ERR_KERNEL_DEADLINE_MISSED(u64),                # 10218: payload thread_id (delivered to the watchdog endpoint)
    ERR_KERNEL_ADMISSION_REJECTED        = 10219,   # EDF utilisation would exceed 1.0 on the target core
    ERR_KERNEL_BUDGET_EXHAUSTED          = 10220,   # scheduling-context budget consumed before the deadline
    ERR_KERNEL_INVALID_CORE              = 10221,   # core id offline or >= core_count
    ERR_KERNEL_IRQ_NOT_BOUND             = 10222,   # IRQ not owned/bound by the presented capability
    ERR_KERNEL_NO_REPLY_CAPABILITY       = 10223,   # reply capability already consumed or never issued
    ERR_KERNEL_TLB_SHOOTDOWN_TIMEOUT     = 10224,   # remote core did not acknowledge within tlb_shootdown_timeout_us
    ERR_KERNEL_THREAD_NOT_FOUND(u64),               # 10225: payload thread_id
    ERR_KERNEL_ASID_EXHAUSTED            = 10226,   # ASID/PCID pool object full
    ERR_KERNEL_ENDPOINT_QUEUE_FULL       = 10227,   # more than endpoint_queue_depth waiters
    ERR_KERNEL_RETYPE_INVALID            = 10228,   # retype size/kind/children conflict
    ERR_KERNEL_NOT_SUPPORTED_ON_ARCH     = 10229    # e.g. Sv57 on a CPU without it (band is now fully allocated)
}

$fn:"kernel_error_message"(KernelError err) -> string;
$fn:"kernel_error_is_retryable"(KernelError err) -> bool;      # IPC_TIMEOUT, ENDPOINT_QUEUE_FULL, TLB_SHOOTDOWN_TIMEOUT, OUT_OF_PHYSICAL_FRAMES
```

Rename table from round one (deprecated aliases kept one release): `ErrCapabilityRevoked` -> `ERR_KERNEL_CAPABILITY_REVOKED`, `ErrInsufficientRights` -> `ERR_KERNEL_INSUFFICIENT_RIGHTS`, `ErrGrantDenied` -> `ERR_KERNEL_GRANT_DENIED`, `ErrDerivationDepthExceeded` -> `ERR_KERNEL_DERIVATION_DEPTH_EXCEEDED`, `ErrPageAlreadyMapped` -> `ERR_KERNEL_PAGE_ALREADY_MAPPED`, `ErrPageNotMapped` -> `ERR_KERNEL_PAGE_NOT_MAPPED`, `ErrWxPolicyViolation` -> `ERR_KERNEL_WX_POLICY_VIOLATION`, `ErrOutOfPhysicalFrames` -> `ERR_KERNEL_OUT_OF_PHYSICAL_FRAMES`, `ErrIpcPortClosed` -> `ERR_KERNEL_IPC_PORT_CLOSED`, `ErrIpcTimeout` -> `ERR_KERNEL_IPC_TIMEOUT`, `ErrIpcPayloadTooLarge` -> `ERR_KERNEL_IPC_PAYLOAD_TOO_LARGE`, `ErrInvalidTcbState` -> `ERR_KERNEL_INVALID_TCB_STATE`. Registry (§8.12) count: 30 of 30 slots.

**Edge cases**:
- `AddressSpaceManager.map_page` and `protect_range` enforce **W^X** (`Write` and `Execute` cannot both be set unless an explicit kernel JIT capability is presented), returning `ERR_KERNEL_WX_POLICY_VIOLATION` otherwise.
- `CapabilityManager.mint` can only **attenuate** (`child_rights = parent.rights & attenuated_rights`); attempting to escalate rights or mint without `Grant` returns `ERR_KERNEL_GRANT_DENIED`.
- `CapabilityManager.revoke(root_cap)` walks the Capability Derivation Tree (CDT) in `O(D)` where `D` is the number of derived descendants and invalidates every child capability atomically (the root poison is atomic; the physical sweep is incremental).
- `IpcPort.call` combines `send_rendezvous` + `receive_rendezvous` with a single-use reply capability so the server cannot spoof or replay the reply channel.
- Dropping the `$handle` of a blocked `send_rendezvous`/`call` cancels the wait (the thread leaves `BlockedOnIpc` and returns to `Ready`); an already-committed rendezvous is **not** undone - the message was delivered, so a cancelled `call` may still have a reply pending which the kernel discards.
- Using a capability whose slot was reused fails by generation mismatch (`ERR_KERNEL_CAPABILITY_REVOKED`), which is how revocation is observed without scanning all CNodes.

---

# 10. UNIFIED `$export` MANIFEST

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        CapabilityManager,
        AddressSpaceManager,
        IpcPort,
        NotificationObject,
        ThreadScheduler,
        IrqControl,
        NanoRegWindowFastpath
    };
    $struct: {
        Capability,
        CNodeSlotStats,
        PageTableEntry,
        VmMappingInfo,
        IpcMessage,
        NotificationWord,
        ThreadControlBlock,
        SchedulerStats,
        $state_thread_created,
        $state_thread_ready,
        $state_thread_running,
        $state_thread_blocked_ipc,
        $state_thread_preempted,
        $state_thread_terminated,
        SchedulerActivationUpcall,
        SmtSiblingMap
    };
    $enum: {
        CapabilityRights,
        ObjectKind,
        PageSize,
        MemoryType,
        ThreadState,
        SchedClass
    };
    $stmac: {
        kernel_thread_execution_fsm
    }
}
```

---

# 11. OWNERSHIP, THREAD-SAFETY & COMPLEXITY

| Type | Send | Sync | Ownership | Time Complexity | Class |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `Capability` | yes | yes (value token) | Non-forgeable kernel handle | `O(1)` verify (`rights & req == req`) | COMPUTE |
| `CapabilityManager` | yes | yes (CDT spinlock/RCU) | Kernel CDT subsystem | `O(1)` mint; `O(D)` revoke (preemptible) | COMPUTE+SYNC-GATE / ASYNC revoke |
| `AddressSpaceManager` | yes | yes (page-table lock) | Owns CR3/TTBR0/SATP root | `O(L)` walk (`L = 4` or `5` levels); `O(C)` shootdown (`C` cores in the space mask) | ASYNC |
| `IpcPort` | yes | yes (wait-queue lock) | Kernel IPC endpoint | `O(1)` fastpath register transfer | ASYNC |
| `NotificationObject` | yes | yes (atomic word) | Kernel notification object | `O(1)` signal/wait | COMPUTE/ASYNC |
| `ThreadScheduler` | yes | yes (per-core runqueue) | Kernel scheduler state | `O(log N)` EDF heap push/pop; `O(1)` fixed-priority bitmap | COMPUTE+SYNC-GATE |

Memory: kernel objects come only from `Untyped` retyping (no kernel heap); a TCB is 512 B (including the FPU/vector save area pointer; the vector state itself is saved lazily - lazy-FPU/`XSAVEC` on first use), a CNode slot 32 B (cap + CDT links), an endpoint 64 B + queue; page-table pages are 4 KiB each and zeroized on retype. The IPC buffer is one user page per thread, pinned.

---

# 12. CROSS-LANGUAGE MAPPING & MIGRATION TABLES

| Capability | C (seL4 / Zircon / POSIX) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Capability CDT | `seL4_CNode_Mint` / `Revoke` / Zircon handles | none in STL | none | `sel4` / `cap-std` | none | `CapabilityManager` |
| Untyped memory / retype | `seL4_Untyped_Retype` | none | none | `sel4` | none | `CapabilityManager::retype` |
| Page tables & TLB | `seL4_X86_Page_Map` / Linux `mmu` | none | none | `x86_64::structures::paging` | none | `AddressSpaceManager` |
| Fast register IPC | `seL4_Call` / `ReplyRecv` | none | none | `sel4` IPC | none | `IpcPort`, `NanoRegWindowFastpath` |
| Async notification | `seL4_Signal`/`Wait`, `eventfd` | none | `os.eventfd` | `eventfd` crates | none | `NotificationObject` |
| EDF / RT scheduler | `SCHED_DEADLINE` (`sched_setattr`) | none | none | `embassy` / OS-dev | `RTSJ` | `ThreadScheduler` (`set_periodic`, `set_edf_deadline`) |
| Scheduler activations | NetBSD SA (removed), Windows UMS | none | none | none | none | `SchedulerActivationUpcall` |
| User-level pager | L4 pagers, Mach external pagers, `userfaultfd` | none | none | `userfaultfd` crate | none | pager endpoint via `handle_page_fault` |
| IRQ delivery to user level | `seL4_IRQHandler_*`, VFIO | none | none | `vfio` crates | none | `IrqControl`, `NotificationObject` |

**Not provided (consciously)**: ambient-authority POSIX credentials (uid/gid) and `chmod` bits - all authority is capability-based; a monolithic in-kernel VFS or socket layer (these are user-level servers); `fork()` (use explicit address-space + thread creation from untyped memory); signals as an async-unsafe delivery mechanism (notifications replace them); global EDF multiprocessor scheduling (partitioned EDF only, see Section 5); non-preemptible kernel regions longer than the documented preemption points.

| seL4 / Linux construct | Vetra |
| :--- | :--- |
| `seL4_Untyped_Retype` | `CapabilityManager::retype` |
| `seL4_Call(ep, msg)` | `IpcPort::call` |
| `seL4_ReplyRecv` | `IpcPort::reply_and_wait` |
| `seL4_Signal` / `seL4_Wait` | `NotificationObject::signal` / `wait` |
| `sched_setattr(SCHED_DEADLINE)` | `ThreadScheduler::set_periodic` |
| `mprotect(PROT_WRITE|PROT_EXEC)` rejected by SELinux `execmem` | `ERR_KERNEL_WX_POLICY_VIOLATION` |

---

# 13. PERFORMANCE & PLATFORM NOTES

- **Fastpath IPC**: `NanoRegWindowFastpath.ipc_transfer_6regs` and `IpcPort.call` with empty `extended_payload` bypass heap allocation and copy registers `x0-x5` / `rdi, rsi, rdx, rcx, r8, r9` directly in ~150-400 ns on modern x86_64/ARM64 (seL4 reports ~ 0.2-0.4 us for a call+reply round trip on x86-64; the same order of magnitude is the design target). The fastpath is taken when: receiver already waiting, message <= 4 words, no capability transfer, receiver priority >= sender's, no pending notification, both threads on the same core.
- **TLB Shootdown**: `broadcast_tlb_shootdown` uses `INVLPGB` (AMD) or IPI-based `INVLPG` (Intel) / `TLBI VAE1IS` (ARM64) via `LocalApic` in [`$std::interrupts`](std-interrupts-library.md); batch unmaps before issuing a single range shootdown; PCID/ASID-tagged TLBs avoid the flush on context switch (x86-64 PCID requires `INVPCID`).
- **Scheduler**: `schedule_next` is `O(1)` for fixed-priority (bitmap + `ctz`), `O(log N)` for EDF; worst-case dispatch latency target < 5 us on 3 GHz x86-64; timer tickless operation (`TSC-deadline` / `CNTP_TVAL`) so an idle core takes no ticks.
- **Platforms**: Supports x86_64 (`PML4`/`PML5`), ARM64 (`4-level 48-bit VA`), and RISC-V (`Sv39`/`Sv48`). Mitigations (KPTI, retpoline, `IBRS`) are policy of the platform layer and never change API semantics; KPTI doubles the syscall entry cost on affected Intel parts.
- **Verification note**: the capability and IPC state machines are small enough for exhaustive model checking (the test harness in [`$std::devtools::sysdev`](../devtools/base/std-devtools-sysdev-library.md) ships a TLA+-style explorer for the CDT and rendezvous protocols); the library makes no formal-proof claim.

---

# 14. TESTING & BENCHMARK GUIDANCE

- Boot and test microkernel primitives headlessly using `KernelTestHarness` (QEMU/KVM serial + GDB) and the `W^X` / capability derivation auditor in [`$std::devtools::sysdev`](../devtools/base/std-devtools-sysdev-library.md).
- Mandatory test matrix: (1) capability attenuation + transitive `revoke()` invalidation, (2) `W^X` violation rejection, (3) `IpcPort.call` + `reply_and_wait` ping-pong across 2 threads, (4) EDF deadline admission & preemption, (5) `SchedulerActivationUpcall` on simulated blocking I/O, (6) stale-generation capability rejected after slot reuse, (7) retype exhaustion and alignment errors, (8) TLB shootdown ack timeout path, (9) reply capability single-use, (10) notification coalescing and ISR-context `signal`, (11) page-fault -> pager -> mapping round trip.
- Property tests: random CDT operations never produce a cycle, a child with more rights than its parent, or a live descendant of a revoked root (checked with `CapTreeVerifier`); random IPC interleavings never lose or duplicate a message.
- Benchmark IPC round-trip latency (ns), `AddressSpaceManager.map_page` throughput (pages/s), and `ThreadScheduler.schedule_next` jitter (p99 ns).

```vetra
$test: "kernel_capability_attenuation_and_revoke" {
    $var: Capability root <- Capability(object_pointer: 0x1000u64, rights: CapabilityRights::AllRights, badge: 0u32,
                                        derivation_depth: 0u32, kind: ObjectKind::Endpoint, generation: 1u32);
    $var: Capability child <- CapabilityManager::mint(root, CapabilityRights::Read, 0x42u32)?;
    assert_eq(child.rights, CapabilityRights::Read);
    assert_false(CapabilityManager::verify(child, CapabilityRights::Write));
    $match: CapabilityManager::mint(child, CapabilityRights::Read, 7u32) {
        Err(KernelError::ERR_KERNEL_GRANT_DENIED) => { assert_true(true); },     # child has no Grant right
        other => { assert_true(false); }
    }
    assert_eq($await CapabilityManager::revoke(root)?, 1u64);
    assert_false(CapabilityManager::verify(child, CapabilityRights::Read));
}

$bench: "kernel_ipc_call_reply_roundtrip" {
    $var: IpcPort p <- IpcPort::create(1u32);
    black_box($await p.call(IpcMessage(label: 1u64, fast_registers: [0, 0, 0, 0], extended_payload: $buf[u8]::new(0), transferred_capability: None))?);
}
```

---

# 15. WORKED EXAMPLES

## 15.1 Capability minting & fast IPC rendezvous

```vetra
at $env:$path::$default <- "std.kernel" get { "CapabilityManager", "Capability", "CapabilityRights", "IpcPort", "IpcMessage", "KernelError" }

$async $fn:"delegate_device_access"(Capability master_device_cap) -> Result[void, KernelError] {
    # Attenuate rights to Read-only and attach badge 0x42
    $var: Capability client_cap <- CapabilityManager::mint(
        master_device_cap,
        CapabilityRights::Read,
        0x42
    )?;

    $var: IpcPort port <- IpcPort::create(100);
    $var: IpcMessage msg <- IpcMessage(
        label: 0x1,
        fast_registers: [0xCAFE, 0xBEEF, 0, 0],
        extended_payload: $buf[u8]::new(0),
        transferred_capability: Some(client_cap)
    );

    $await port.send_rendezvous(msg)?;
    $ret Ok(());
}
```

## 15.2 W^X page mapping & reply-wait pager server loop

```vetra
at $env:$path::$default <- "std.kernel" get {
    "AddressSpaceManager", "IpcPort", "IpcMessage", "CapabilityRights", "KernelError"
}

$async $fn:"run_pager_server"(AddressSpaceManager &mut vm, IpcPort &port) -> Result[void, KernelError] {
    $var: IpcMessage reply <- IpcMessage(
        label: 0,
        fast_registers: [0, 0, 0, 0],
        extended_payload: $buf[u8]::new(0),
        transferred_capability: None
    );
    $loop {
        $var: IpcMessage req <- $await port.reply_and_wait(reply)?;
        $var: u64 fault_va <- req.fast_registers[0] & 0xFFFF_FFFF_FFFF_F000u64;      # page-align the faulting address
        $var: u64 phys_frame <- 0x0020_0000; # From physical frame allocator
        $await vm.map_page(fault_va, phys_frame, CapabilityRights::Read | CapabilityRights::Write)?;
        reply.label <- 1;
    }
    $ret Ok(());
}
```

## 15.3 Periodic real-time thread with EDF admission

```vetra
$fn:"admit_control_loop"(ThreadScheduler &mut sched, u64 tid) -> Result[void, KernelError] {
    # 1 kHz control task: 1 ms period, 200 us WCET -> utilisation 0.2
    sched.set_periodic(tid, 1_000_000u64, 200_000u64)?;
    $if (!sched.admission_test(&[(1_000_000u64, 200_000u64), (5_000_000u64, 1_000_000u64)])) {
        $ret Err(KernelError::ERR_KERNEL_ADMISSION_REJECTED);
    }
    sched.pin_to_core(tid, 2u32)?;
    $ret Ok(());
}
```

## 15.4 User-level driver loop on an IRQ notification

```vetra
$async $fn:"uart_irq_driver"(IrqControl &mut ic, Capability irq_cap, NotificationObject notif) -> Result[void, KernelError] {
    $var: Capability handler <- ic.bind_irq(irq_cap, 33u32, notif, 0x1u64)?;
    $loop {
        $var: u64 bits <- $await notif.wait()?;                     # suspends the routine; woken by the ISR top half's signal()
        service_uart_fifo();                                        # driver bottom half, ordinary routine context
        ic.ack_irq(handler)?;                                       # unmask the line
    }
    $ret Ok(());
}
```

---

# 16. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { KernelError };
    $fn: { kernel_error_message, kernel_error_is_retryable }
}
```


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Kernel and device-queue wrappers (launch, stream, event, graph) are the user-visible shape of the `LAUNCH`/`EVENT`/`FENCE` command set; user code never sees device pointers, only extent handles and `$handle[T]` futures (doc 33 Sections 4 and 7). Kernel objects are accepted only as sealed `vdev` modules (doc 33 Section 8).

Set: [`30`](../../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.

## Container adapters

Records of this module that cross a process, node or storage boundary are encoded as unified value container values (`docs/conventions/unified-value-container-format.md`, section 15): one sequential struct per record, never an in memory dump. Part `container` of the module; statuses are the `ERR_VALUE_CONTAINER_*` band; seal and encrypt with the crypto facing `seal_value` and `encrypt_value` of `std/crypto/secure_transport` before transfer.

| Functions | Record | Layout |
| :--- | :--- | :--- |
| `kernel_container_kernel_call_encode` / `_decode` | record `kernel_call` | schema text `kernel_call`, version 1, then the fields in parameter order |
| `kernel_container_kernel_result_encode` / `_decode` | record `kernel_result` | schema text `kernel_result`, version 1, then the fields in parameter order |
