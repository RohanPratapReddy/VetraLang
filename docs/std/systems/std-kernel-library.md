# UNIVERSAL MICROKERNEL PRIMITIVES & CAPABILITY SECURITY LIBRARY ($std::kernel)

- **NOTE**: This specification defines the complete Universal Microkernel Primitives & Capability Security Library (`$std::kernel`, aliased as `$std::sys::kernel`). It provides capability-based access control (CNode, CapTable, revocation trees), multi-level page table spaces, synchronous/asynchronous IPC rendezvous ports, and real-time Thread Control Block (TCB) schedulers. For kernel development tooling (UKI/ISO packing, QEMU+GDB test harness, PML4/5 `W^X` auditor, Lockdep cycle checker, eBPF/ftrace & kdump symbolizer), see [`$std::devtools::sysdev`](../devtools/std-devtools-sysdev-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::kernel` implements foundational microkernel abstractions with zero ambient authority:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::kernel::cap`** | Capability derivation, rights attenuation (Read, Write, Grant), and revocation trees | `$vmem.$tier0_cache` (CapTables) |
| **`$std::kernel::vm`**  | Multi-level page tables (PML4/PML5), page fault handlers, TLB shootdown broadcasting | `$vmem.$tier1_sram` / CPU MMU |
| **`$std::kernel::ipc`** | Microkernel fast register IPC rendezvous, synchronous message endpoints | CPU Registers (`x0–x7` / `rax–rdx`) |
| **`$std::kernel::sched`**| Thread Control Blocks (TCB), Earliest Deadline First (EDF) real-time scheduling | `$vmem.$tier0_cache` |

- For low-level hardware exceptions (`#PF`, `#GP`, `#UD`, `#DF`), programmable IDT/IVT/APIC/GIC/PLIC/NVIC controllers (`IdtBuilder`, `LocalApic::broadcast_tlb_shootdown`), `$std::kernel::ipc` syscall trap gates, `$std::kernel::sched` `TimerInterrupt` preemption, custom interrupt builders, and trap-to-exception bridges, see [`$std::interrupts`](std-interrupts-library.md).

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

$struct: Capability {
    u64 object_pointer;         # Pointer to underlying kernel object
    CapabilityRights rights;
    u32 badge;                  # Non-forgeable client identifier badge
    u32 derivation_depth;
}

$class: "CapabilityManager" {
    $fn:"mint"(Capability parent_cap, CapabilityRights attenuated_rights, u32 badge) -> Result<Capability, string>;
    $fn:"revoke"(Capability root_cap) -> void; # Recursively revokes all derived capabilities
    $fn:"verify"(Capability cap, CapabilityRights required_rights) -> bool;
}
```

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

$class: "AddressSpaceManager" {
    $field: u64 root_page_table_cr3;

    $fn:"new"() -> AddressSpaceManager;
    $fn:"map_page"(u64 virt_addr, u64 phys_addr, CapabilityRights rights) -> Result<void, string>;
    $fn:"unmap_page"(u64 virt_addr) -> Result<void, string>;
    $fn:"handle_page_fault"(u64 faulting_address, u32 error_code) -> bool;
    $fn:"broadcast_tlb_shootdown"(u64 virt_addr, u64 page_count) -> void;
}
```

---

# 4. MICROKERNEL IPC & FAST RENDEZVOUS ($std::kernel::ipc)

Enables microsecond-level message passing and capability delegation across thread boundaries:

```vetra
$struct: IpcMessage {
    u64 label;
    $arr[u64, 4]: fast_registers; # Direct CPU register payload
    $buf[u8]: extended_payload;
    Option<Capability> transferred_capability;
}

$class: "IpcPort" {
    $field: u32 port_id;

    $fn:"create"(u32 port_id) -> IpcPort;
    $fn:"send_rendezvous"(IpcMessage msg) -> Result<void, string>; # Blocks until receiver arrives
    $fn:"receive_rendezvous"() -> Result<IpcMessage, string>;
    $fn:"call"(IpcMessage request) -> Result<IpcMessage, string>;  # Atomic send + receive
}
```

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

$struct: ThreadControlBlock {
    u64 thread_id;
    u32 priority;
    u64 deadline_timestamp;
    u64 time_slice_nanoseconds;
    u64 stack_pointer_rsp;
    u64 instruction_pointer_rip;
    ThreadState state;
}

$class: "ThreadScheduler" {
    $fn:"admit_thread"(ThreadControlBlock tcb) -> void;
    $fn:"schedule_next"() -> Option<u64>; # Returns next thread_id to context-switch
    $fn:"yield_current"() -> void;
}
```

---

# 6. FORMAL STATE MACHINE: KERNEL THREAD EXECUTION ($stmac)

The lifecycle of a scheduled microkernel thread is governed by **`kernel_thread_execution_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_thread_created {
    $id: 0;
    $name: "THREAD_CREATED";
    $desc: "TCB allocated; initial stack frame and register context prepared";
}

$struct: $state_thread_ready {
    $id: 1;
    $name: "THREAD_READY";
    $desc: "Thread placed in priority run-queue; waiting for CPU core allocation";
}

$struct: $state_thread_running {
    $id: 2;
    $name: "THREAD_RUNNING";
    $desc: "Context switch complete; thread executing on physical processor core";
}

$struct: $state_thread_blocked_ipc {
    $id: 3;
    $name: "BLOCKED_ON_IPC";
    $desc: "Thread waiting at IPC rendezvous port for message partner to arrive";
}

$struct: $state_thread_preempted {
    $id: 4;
    $name: "THREAD_PREEMPTED";
    $desc: "Time slice expired or higher-priority thread awakened; context saved";
}

$struct: $state_thread_terminated {
    $id: 5;
    $name: "THREAD_TERMINATED";
    $desc: "Thread exit called; capabilities detached; TCB reclaimed";
}

# State machine declaration
$stmac: ($name <- "kernel_thread_execution_fsm"; $model <- "microkernel-thread") {
    $current_state: &$state_thread_created;

    $transition: ($from <- &$state_thread_created, $to <- &$state_thread_ready, $guard <- (enqueued == true)) {
        $current_state <- &$state_thread_ready;
    }

    $transition: ($from <- &$state_thread_ready, $to <- &$state_thread_running, $guard <- (dispatched == true)) {
        $current_state <- &$state_thread_running;
    }

    $transition: ($from <- &$state_thread_running, $to <- &$state_thread_blocked_ipc, $guard <- (ipc_wait == true)) {
        $current_state <- &$state_thread_blocked_ipc;
    }

    $transition: ($from <- &$state_thread_blocked_ipc, $to <- &$state_thread_ready, $guard <- (ipc_message_arrived == true)) {
        $current_state <- &$state_thread_ready;
    }

    $transition: ($from <- &$state_thread_running, $to <- &$state_thread_preempted, $guard <- (quantum_expired == true)) {
        $current_state <- &$state_thread_preempted;
    }

    $transition: ($from <- &$state_thread_preempted, $to <- &$state_thread_running, $guard <- (re_dispatched == true)) {
        $current_state <- &$state_thread_running;
    }

    $transition: ($from <- &$state_thread_running, $to <- &$state_thread_terminated, $guard <- (exit_invoked == true)) {
        $current_state <- &$state_thread_terminated;
    }
}
```

---

# 7. SMT HYPERTHREAD SCHEDULER ACTIVATIONS & NANO-ROUTINE FASTPATHS

Extends `$std::kernel::sched` with non-blocking M:N scheduler activations (upcalls) and register-window fastpaths:

## 1. Scheduler Activations (`SchedulerActivationUpcall`)
- When a userspace `$routine` blocks in a kernel page fault or synchronous filesystem I/O call, the kernel raises an immediate `SchedulerActivationUpcall` to the owning `$worker_pool`, handing a fresh standby kernel thread `T_standby` so the core's Chase-Lev deque and SMT siblings never go idle.
- **`SmtSiblingMap`**: Exposes hardware SMT sibling masks and NUMA cache-domain distances directly to `$tc`.
- **`NanoRegWindowFastpath`**: Transfers up to 6 machine registers directly across protection/worker boundaries for sub-microsecond `$nano_routine` IPC without stack allocation.

```vetra
$struct: SchedulerActivationUpcall {
    $blocked_routine_id: uint64;
    $replacement_thread_id: uint32;
    $smt_core_id: uint16;
}

$struct: SmtSiblingMap {
    $core_count: uint16;
    $threads_per_core: uint8;
    $sibling_pairs: Arr[uint32:256];
}

$class: "NanoRegWindowFastpath" {
    $method: "ipc_transfer_6regs"(u64 r0, u64 r1, u64 r2, u64 r3, u64 r4, u64 r5) -> Result<void, string> {
        ret Ok(());
    }
}
```

---

# 8. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        CapabilityManager,
        AddressSpaceManager,
        IpcPort,
        ThreadScheduler,
        NanoRegWindowFastpath
    };
    $struct: {
        Capability,
        PageTableEntry,
        IpcMessage,
        ThreadControlBlock,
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
        ThreadState
    };
    $stmac: {
        kernel_thread_execution_fsm
    }
}
```

---

# 9. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Capability Minting & Fast IPC Rendezvous
```vetra
at $env:$path::$default <- "std.kernel" get { "CapabilityManager", "Capability", "CapabilityRights", "IpcPort", "IpcMessage" }

$fn:"delegate_device_access"(Capability master_device_cap) -> void {
    # Attenuate rights to Read-only and attach badge 0x42
    $var: Result<Capability, string> client_cap <- CapabilityManager.mint(
        master_device_cap,
        CapabilityRights.Read,
        0x42
    );

    $var: IpcPort port <- IpcPort.create(100);
    $var: IpcMessage msg <- IpcMessage(
        label: 0x1,
        fast_registers: [0xCAFE, 0xBEEF, 0, 0],
        extended_payload: $buf[u8].new(0),
        transferred_capability: Some(client_cap.unwrap())
    );

    port.send_rendezvous(msg);
}
```
