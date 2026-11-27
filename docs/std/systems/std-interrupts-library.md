# INTERRUPTS, PROGRAMMABLE CONTROLLERS, BUILDABLE IRQs & ERROR-TRAP BRIDGE ($std::interrupts)

- **NOTE**: This specification defines the complete, exhaustive, end-to-end **Interrupts & Customizable IRQ Standard Library** (`$std::interrupts`, aliased as `$std::irq`, registered natively in Vetra's **`$default`** standard library prelude). It unifies CPU architectural exceptions, Non-Maskable Interrupts (`NMI`), external hardware IRQs & MSI-X vectors, multi-architecture interrupt controllers (`IDT`, `8259 PIC`, `x2APIC`, `IOAPIC`, ARM `GICv3`, Cortex-M `NVIC`, RISC-V `CLINT`/`PLIC`), top-half `$noexcept` ISRs with lock-free bottom-half deferral onto `$routine` / `$micro_routine` / `$nano_routine` workqueues, **buildable & customizable user/virtual/timer interrupts (`CustomInterruptBuilder` + `$@` decorators + `InterruptSimulator`)**, and **bidirectional fault integration with [`$std::errors`](../core/std-errors-library.md) & [`$std::except`](../core/std-errors-library.md)**.
- **NOTE**: Reuses `$std::driver::irq::IsrVector` ([`std-driver-library.md`](std-driver-library.md)), `$std::errors::traps::HardwareFault` / `SignalKind` / `CircuitBreaker` / `SupervisionPolicy` ([`std-errors-library.md`](../core/std-errors-library.md)), and `$std::kernel::cap::Capability` ([`std-kernel-library.md`](std-kernel-library.md)) without redefining them.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Semicolons (`;`) are optional at balanced end-of-line (`EOL`) boundaries across Compiler, Interpreter, and Debugger, with trailing `;` shown as Best Practice.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (see also, ring-0 synchronizers)**: the SPSC top-half rings, mailboxes, dependency counters, bounded masking sections, per-CPU data, context-legality table (which primitive may run in `hard_irq` and `nmi`) and the non-waiting IPI and TLB-shootdown tickets that complement Section 12.2 are in [`std-ring0-synchronizers-library.md`](std-ring0-synchronizers-library.md) (`$std::systems::supervisor_sync`).
- **NOTE (round 2)**: Types follow the conventions form (`str`, `u8..u64`, `$void`, `Option[T]`, `Result[T, E]`, `$atomic[T]`, `$fn(...)` function types); the old `string`, `Option[T]`, `void`, bare `fn(...)`, `atomic u64` and `$arr[T, N]: name` spellings were normalised, and the non-canonical `$tier1_sram` spelling is replaced by the canonical `$tier0_cache` (the alias table of the containers doc maps `$tier1_sram` to tier 0 on-die SRAM). The legacy struct-style `InterruptError` set `E8201..E8218` is retained as the reserved legacy block; new diagnostics live in the typed enum `InterruptExtError` (`E8240..E8269`, Section 14). The vector enums `X86Vector` and `RiscVExceptionCause` are exempt from `@error_band` (architectural numbers, not registry codes; registry §8.13). **Execution classes** (Hyper-Async contract, full table in Section 10.1): arithmetic/encode/`cli`/`sti`/queue-enqueue operations are `COMPUTE`; controller programming, IPIs with completion, awaiting an interrupt, bottom-half work and test harness calls are `ASYNC` (`$handle[T]`, completion via `$intr`/`$intr_cycle`); the **only SYNC-GATE operations** are the top-half acknowledge/EOI, the descriptor-table / TLB / interrupt-remap commit, the idle instruction (`HLT`/`WFI`), the atomic `__pipeline__` wake-slot commit, and the capability/ECC trap translation path. Section 10 explains how a hard-IRQ top half completes a `$handle` without ever blocking.

## Table of contents

1. Architecture & sub-namespace layout
2. Core interrupt primitives & critical sections
3. Multi-architecture vector & exception tables
4. Programmable vector tables & controllers
5. Top-half / bottom-half dispatch, softirqs & coalescing
6. Buildable & customizable interrupts
7. Bidirectional error & exception linkage (`E8201..E8218`)
8. Formal state machine: interrupt lifecycle
9. Export declarations & worked examples
10. Hyper-async bridge & execution classes
11. Interrupt domains, flow handlers, remapping & additional controllers
12. Nesting, priorities, affinity, IPIs, NMI & special vectors
13. Architecture entry/exit reference
14. Extended error model (`InterruptExtError`, `E8240..E8269`) & latency measurement
15. Thread-safety, ownership & complexity summary
16. Equivalent features in other languages & migration table
17. Performance & platform notes
18. Testing & benchmark guidance
19. Addendum export declarations

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT (`$std::interrupts`)

```text
+----------------------------------------------------------------------------------------------------------+
|  $std::interrupts ($default Scope -> Hard ISR $vmem.$tier0_cache + $tc Workqueue + $errors)  |
|                                                                                                          |
|  [CPU Traps / IRQs / Custom Builder] ──> IDT/VBAR/mtvec/NVIC Dispatch ──> Top-Half ISR ($noexcept, 0 heap)|
|       │                                                                        │                         |
|       ├── CPU Faults (#PF,#DE,#UD,#AC,#GP) ──────────────────────────> HardwareFault / Exception ($unwind)|
|       └── IRQ / SoftIRQ / Timer / VirtualIRQ ──> SPSC Ring / NAPI ───> Bottom-Half ($routine / $tc)      |
|                                                                                │                         |
|  [Storm Guard / Panic Isolation] <── catch_unwind + CircuitBreaker <───────────┘                         |
+----------------------------------------------------------------------------------------------------------+
```

| Sub-Namespace                       | Primary Responsibilities                                                                                                                                      | Memory / Execution Affinity              |
| :---------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------ | :--------------------------------------- |
| **`$std::interrupts::core`**        | `InterruptKind`, `TriggerMode`, `PrivilegeRing`, `InterruptFrame`, `InterruptContext`, `InterruptDisableGuard`, `IrqReturn`, `IsrSafetyTier`                  | CPU Control Regs / `$vmem.$tier0_cache`   |
| **`$std::interrupts::vectors`**     | Exhaustive x86-64 (`0..255`), ARM64 (`ESR_ELx`, `SGI`/`PPI`/`SPI`/`LPI`), RISC-V (`mcause`/`scause`), & Cortex-M `NVIC` vector tables                         | `.rodata` + Compact `IsrVector` (`u32`)  |
| **`$std::interrupts::controllers`** | `IdtBuilder`, `IvtBuilder`, `Pic8259`, `LocalApic`, `X2Apic`, `IoApic`, `MsiXTable`, `GicV3Controller`, `RiscvPlic`, `RiscvClint`, `ArmNvic`                  | MMIO / MSR (`cr`/`sysreg`)               |
| **`$std::interrupts::dispatch`**    | Top-half / bottom-half splitting, `SoftIrqDispatcher`, `ThreadedIrq`, shared IRQ chaining, NAPI coalescing, IPI & TLB shootdowns                              | `$vmem.$tier0_cache` SPSC + `$routine`   |
| **`$std::interrupts::custom`**      | `CustomInterruptBuilder`, `CustomInterrupt`, `SoftInterrupt`, `VirtualIrqLine`, `TimerInterrupt`, pre/post hook chains, `$@` decorators, `InterruptSimulator` | `$vmem.$tier2_dram` / Synthetic Ring     |
| **`$std::interrupts::errors`**      | `InterruptError` (`E8201..E8218`), `TrapToExceptionMap`, `IsrErrorBridge`, `InterruptStormBreaker`, `DeadLetterEnvelope` & `$stmac`                           | `$std::errors` + `.eh_frame` / Alt-Stack |

## 1.1 Ecosystem & Cross-Library Integration Matrix

| Subsystem Layer                             | Connected Documentation Specifications                                                                                                                                                                                                                                                                                                                                                                                                           | Exact Integration & Shared Primitives                                                                                                                                                                            |
| :------------------------------------------ | :----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Core Hardware & Execution Specs**         | [`process-and-hardware-control.md`](../../engines/process-and-hardware-control.md), [`execution-engine.md`](../../engines/execution-engine.md), [`debug-engine.md`](../../engines/debug-engine.md), [`memory-safety.md`](../../engines/memory-safety.md), [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md), [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md)                                                             | `en`/`dis-en`/`intr`/`hlt`, `DR0..DR7` (`#DB`/`#BP`), `#PF` alt-stacks & `IST`, TLB IPIs, `intr` trapping, `$@ InterruptHandler`                                                                                 |
| **Bare-Metal Hardware & Kernel**            | [`std-driver-library.md`](std-driver-library.md), [`std-kernel-library.md`](std-kernel-library.md), [`std-firmware-library.md`](std-firmware-library.md), [`std-bus-library.md`](std-bus-library.md), [`std-daemon-library.md`](std-daemon-library.md), [`std-engine-library.md`](std-engine-library.md)                                                                                                                                         | `IsrVector`, `MsiXTable`, ACPI `MADT`, Watchdog NMI (`E8208`), GPIO/UART/SPI/CAN IRQs, `SIGHUP`/`SIGTERM`, VPU/JIT traps                                                                                         |
| **Concurrency, Memory, I/O & Time**         | [`std-routines-library.md`](../core/std-routines-library.md), [`std-concurrency-library.md`](../core/std-concurrency-library.md), [`std-sync-library.md`](../core/std-sync-library.md), [`std-mem-library.md`](../core/std-mem-library.md), [`std-io-library.md`](../core/std-io-library.md), [`std-process-library.md`](std-process-library.md), [`std-time-library.md`](../core/std-time-library.md), [`std-net-library.md`](../net/std-net-library.md)                                               | `$routine` bottom-half workers (`ThreadedIrqWorker`), `InterruptDisableGuard`, SPSC `$tier0_cache` zero-heap ISR safety (`E8210`), `io_uring` CQE / `EINTR`, `RDTSC`/`CNTVCT_EL0` timers, NIC MSI-X + NAPI budget |
| **Errors, Decorators, C & DevTools**        | [`std-errors-library.md`](../core/std-errors-library.md), [`std-errors-library.md`](../core/std-errors-library.md), [`std-higher-order-functions-library.md`](../core/std-higher-order-functions-library.md), [`std-clib-library.md`](../core/std-clib-library.md), [`std-devtools-firmware-library.md`](../devtools/base/std-devtools-firmware-library.md), [`std-devtools-sysdev-library.md`](../devtools/base/std-devtools-sysdev-library.md), [`imports-and-exports.md`](../../conventions/imports-and-exports.md) | `E8201..E8218`, `HardwareFault` / `Exception`, `$@ CustomInterrupt`, `<csignal>` `c_raise`, Lockdep/QEMU HIL `InterruptSimulator`, `$default` registration                                                       |
| **Virtualization & Systems (`$installed`)** | [`lib-virt-hypervisor-library.md`](../../non-std/virt/lib-virt-hypervisor-library.md), [`lib-virt-virtio-library.md`](../../non-std/virt/lib-virt-virtio-library.md), [`lib-virt-enclave-library.md`](../../non-std/virt/lib-virt-enclave-library.md), [`lib-sys-proc-sandbox-library.md`](../../non-std/sys/lib-sys-proc-sandbox-library.md), [`lib-sys-observability-security-library.md`](../../non-std/sys/lib-sys-observability-security-library.md)                                                                                     | `VirtualIrqLine` (`vAPIC`/`vGIC` & `irqfd`), SGX `AEX` / TDX `#VE` sanitization (`E8203`), sandbox task signals, `IrqTelemetryStats` triage                                                                      |

---

# 2. CORE INTERRUPT PRIMITIVES & CRITICAL SECTIONS (`$std::interrupts::core`)

Every hardware trap, maskable external IRQ, IPI, software trap, and synthetic interrupt flows through a uniform arch-neutral descriptor and RAII interrupt-state guard:

```vetra
$enum: InterruptKind : u8 {
    HardwareIrq        = 0,  # External PIC / IOAPIC / GIC SPI / PLIC IRQ
    ProcessorException = 1,  # Fault (#PF/#GP/#DE), Trap (#BP/#OF), Abort (#DF/#MC)
    Nmi                = 2,  # Non-Maskable Interrupt / Watchdog / ECC Parity
    SoftwareTrap       = 3,  # int N / svc / ecall / SoftIrq
    Syscall            = 4,  # Fast user->kernel gate (syscall / svc #0 / ecall)
    Ipi                = 5,  # Inter-Processor Interrupt (reschedule, TLB shootdown, stop)
    TimerTick          = 6,  # LAPIC TSC-Deadline / Generic Timer / SysTick / MTIME
    MsiX               = 7,  # PCIe Message-Signaled Interrupt (Vector-per-Queue)
    VirtualIrq         = 8,  # Hypervisor injected virtual IRQ (vAPIC / vGIC / IMSIC)
    CustomUser         = 9   # Buildable/customizable software/device vector
}

$enum: TriggerMode : u8 {
    EdgeRising      = 0,
    EdgeFalling     = 1,
    LevelHigh       = 2,
    LevelLow        = 3,
    MessageSignaled = 4
}

$enum: Polarity : u8 {
    ActiveHigh = 0,
    ActiveLow  = 1
}

$enum: PrivilegeRing : u8 {
    KernelRing0 = 0,        # x86 Ring 0 / ARM EL1 / RISC-V M-or-S mode
    Hypervisor  = 1,        # VMX Root / ARM EL2 / RISC-V HS
    SecureWorld = 2,        # ARM EL3 / TrustZone / SMM
    UserRing3   = 3         # User-mode software/virtual trap gate
}

$enum: IrqReturn : u8 {
    None           = 0,     # Spurious or non-owner in shared IRQ chain
    Handled        = 1,     # Completely retired in top-half ISR
    WakeBottomHalf = 2      # Top-half acked hardware & queued bottom-half worker
}

$enum: IsrSafetyTier : u8 {
    HardIsrNoAlloc   = 0,   # Strict $noexcept, zero heap, Tier-0/1 registers & lock-free SPSC only
    SoftIrqAtomic    = 1,   # Preemption disabled, spinlock-safe, non-blocking memory pools
    ThreadedProcess  = 2    # Runs as $routine worker; blocking mutex, IPC, & full $unwind allowed
}

$struct: InterruptFrame {
    $field: u64 instruction_ptr;        # RIP / ELR_EL1 / mepc
    $field: u64 stack_ptr;              # RSP / SP_EL0 / sp
    $field: u64 status_flags;           # RFLAGS / SPSR_EL1 / mstatus
    $field: u64 code_segment;           # CS (0x08 kernel / 0x1B user on x86)
    $field: u64 error_code;             # CPU-pushed error code or ESR_EL1 / mcause
    $field: u64 fault_addr;             # CR2 / FAR_EL1 / mtval (when applicable)
    $field: u32 vector_num;
    $field: InterruptKind kind;
    $field: PrivilegeRing origin_ring;
    $field: $arr[u64, 16] gp_regs;     # Preserved caller GPR snapshot
}

$struct: InterruptContext {
    $field: u32 cpu_id;
    $field: u32 hard_irq_depth;
    $field: u32 soft_irq_depth;
    $field: bool is_nmi_active;
    $field: IsrSafetyTier safety_tier;
    $field: u32 active_vector;
}

# RAII Critical Section Guard: saves RFLAGS/DAIF/mstatus, masks interrupts, restores cleanly on Drop
$class: "InterruptDisableGuard" {
    $field: u64 saved_flags;
    $field: bool was_enabled;

    $fn:"enter"() -> InterruptDisableGuard;
    $fn:"enter_nmi_safe"(PrivilegeRing ring <- PrivilegeRing::KernelRing0) -> InterruptDisableGuard;
    $fn:"is_irq_enabled"() -> bool;
    $fn:"in_interrupt"() -> bool;
    $fn:"current_context"() -> InterruptContext;
    $fn:"drop"() -> $void;
}

$fn:"cpu_interrupts_enable"() -> $void;
$fn:"cpu_interrupts_disable"() -> $void;
$fn:"cpu_halt_until_irq"() -> $void;               # STI + HLT / WFI / WFE race-free idle wait
$fn:"in_hard_irq"() -> bool;
$fn:"in_soft_irq"() -> bool;
$fn:"in_nmi"() -> bool;
```

---

# 3. MULTI-ARCHITECTURE VECTOR & EXCEPTION TABLES (`$std::interrupts::vectors`)

All hardware vectors normalize cleanly into `IsrVector` (`MASK[4] | ID[20]` from [`std-driver-library.md`](std-driver-library.md)) while preserving native architectural IDs across x86-64, AArch64, RISC-V, and ARM Cortex-M:

```vetra
$enum: ArchTarget : u8 {
    X86_64     = 0,
    AArch64    = 1,
    RiscV64    = 2,
    ArmCortexM = 3
}

# x86-64 Architectural Exceptions (0..31) & Standard Vector Bands (32..255)
# classification enum — exempt from @error_band (registry §8.13)
$enum: X86Vector : u16 {
    DivideError         = 0,   # #DE (Fault, No Error Code) -> ArithmeticError
    DebugTrap           = 1,   # #DB (Fault/Trap) -> Debugger Breakpoint / Watchpoint
    NmiInterrupt        = 2,   # NMI (Non-Maskable, IST1 recommended)
    BreakpointTrap      = 3,   # #BP (INT3 Trap) -> Debugger Breakpoint
    OverflowTrap        = 4,   # #OF (INTO Trap) -> OverflowError
    BoundRangeExceeded  = 5,   # #BR (Fault) -> OutOfRange
    InvalidOpcode       = 6,   # #UD (Fault) -> IllegalInstruction
    DeviceNotAvailable  = 7,   # #NM (Fault, FPU/SSE/AVX lazy state)
    DoubleFault         = 8,   # #DF (Abort, ErrCode=0, Mandatory IST stack!)
    CoprocessorSegment  = 9,   # Reserved
    InvalidTss          = 10,  # #TS (Fault, ErrCode=selector)
    SegmentNotPresent   = 11,  # #NP (Fault, ErrCode=selector)
    StackSegmentFault   = 12,  # #SS (Fault, ErrCode=selector)
    GeneralProtection   = 13,  # #GP (Fault, ErrCode=selector/0) -> SegFault
    PageFault           = 14,  # #PF (Fault, ErrCode=P/W/U/R/I/PK, CR2=addr) -> SegFault
    X87FloatingPoint    = 16,  # #MF (Fault) -> FloatingPoint
    AlignmentCheck      = 17,  # #AC (Fault, ErrCode=0) -> BusAlignment
    MachineCheck        = 18,  # #MC (Abort, ECC/Bus hardware fatal)
    SimdFloatingPoint   = 19,  # #XM/#XF (Fault, MXCSR masked->unmasked) -> FloatingPoint
    VirtualizationExc   = 20,  # #VE (Fault, EPT violation)
    ControlProtection   = 21,  # #CP (Fault, CET shadow-stack/IBT violation)
    SecurityException   = 30,  # #SX (SVM/SEV security trap)
    LegacyPicIrqBase    = 32,  # Vectors 32..47 (PIT=32, KBD=33, Cascade=34, COM1=36, RTC=40, Mouse=44)
    DynamicMsiBase      = 48,  # Vectors 48..238 (IOAPIC & MSI-X dynamically allocated pool)
    SystemIpiResched    = 239,
    SystemIpiTlbShoot   = 240,
    LapicTimer          = 248,
    LapicThermal        = 249,
    LapicPerfMon        = 250,
    LapicError          = 254,
    SpuriousVector      = 255
}

# ARM64 / AArch64 Exception & GICv3 Vector Taxonomy
$enum: Arm64VectorClass : u16 {
    SyncExceptionCurrentEl = 0x0100, # ESR_ELx EC class decode (DataAbort, InstrAbort, SVC, BRK)
    IrqCurrentEl           = 0x0101,
    FiqCurrentEl           = 0x0102,
    SErrorCurrentEl        = 0x0103, # Asynchronous system bus abort (ECC/external abort)
    SyncLowerEl64          = 0x0104, # Syscall SVC #0 / EL0 page/alignment fault
    IrqLowerEl64           = 0x0105,
    GicSgiBase             = 0,      # 0..15 Software-Generated Interrupts (IPIs)
    GicPpiBase             = 16,     # 16..31 Private Peripheral Interrupts (Arch Timer=30)
    GicSpiBase             = 32,     # 32..1019 Shared Peripheral Interrupts
    GicLpiBase             = 8192    # 8192+ Locality-specific MSI-X Interrupts (ITS)
}

# RISC-V Privileged Architecture (mcause/scause MSB=1 Interrupt vs MSB=0 Exception)
# classification enum — exempt from @error_band (registry §8.13)
$enum: RiscVExceptionCause : u16 {
    InstrAddrMisaligned = 0,
    InstrAccessFault    = 1,
    IllegalInstr        = 2,
    Breakpoint          = 3,
    LoadAddrMisaligned  = 4,
    LoadAccessFault     = 5,
    StoreAddrMisaligned = 6,
    StoreAccessFault    = 7,
    EnvCallFromU        = 8,
    EnvCallFromS        = 9,
    InstrPageFault      = 12,
    LoadPageFault       = 13,
    StorePageFault      = 15,
    SoftwareIrqS        = 0x8001,    # Supervisor software interrupt (IPI)
    TimerIrqS           = 0x8005,    # CLINT / Sstc Supervisor timer
    ExternalIrqS        = 0x8009     # PLIC / APLIC external interrupt
}

# ARM Cortex-M Microcontrollers (NVIC System Exceptions 1..15 + External IRQ0..239)
$enum: CortexMNvicVector : u16 {
    Reset        = 1,
    Nmi          = 2,
    HardFault    = 3,
    MemManage    = 4,
    BusFault     = 5,
    UsageFault   = 6,
    SvCall       = 11,
    DebugMonitor = 12,
    PendSv       = 14,
    SysTick      = 15,
    ExternalBase = 16                # NVIC IRQ0 = exception 16 .. IRQ239 = 255
}

$fn:"encode_isr_vector"(u8 class_mask, u32 vector_id) -> IsrVector;
$fn:"decode_isr_vector"(IsrVector vec) -> (u8, u32);
$fn:"vector_name"(ArchTarget arch, u32 vector_id) -> str;
$fn:"vector_has_cpu_error_code"(ArchTarget arch, u32 vector_id) -> bool;
```

---

# 4. PROGRAMMABLE VECTOR TABLES & CONTROLLERS (`$std::interrupts::controllers`)

Provides safe hardware programming over IDT/VBAR/`mtvec`/NVIC descriptor tables plus physical & virtual interrupt controllers:

```vetra
$enum: IdtGateType : u8 {
    InterruptGate64 = 0x8E,             # Clears IF automatically on entry (race-free)
    TrapGate64      = 0x8F,             # Leaves IF unchanged (syscalls / debug / software traps)
    UserTrapGate64  = 0xEE              # DPL=3 callable from Ring 3 (e.g., #BP / INT 0x80)
}

$struct: IdtGateConfig {
    $field: u16 vector_num;
    $field: u64 handler_addr;
    $field: u16 code_selector;          # Usually 0x08 (Kernel CS)
    $field: u8  ist_index;              # 0=none, 1..7 dedicated Interrupt Stack Table (mandatory for #DF/NMI/#MC)
    $field: IdtGateType gate_type;
    $field: PrivilegeRing dpl_ring;
}

$class: "IdtBuilder" {                  # x86-64 256-entry Interrupt Descriptor Table builder
    $field: u32 num_entries;
    $field: bool installed;

    $fn:"new"() -> IdtBuilder;
    $fn:"set_gate"(IdtGateConfig cfg) -> Result[$void, InterruptError];
    $fn:"set_trap_gate"(u16 vec, u64 fn_addr, u8 ist <- 0) -> Result[$void, InterruptError];
    $fn:"set_user_gate"(u16 vec, u64 fn_addr) -> Result[$void, InterruptError];
    $fn:"bind_ist_stack"(u8 ist_slot, u64 stack_top_addr, u64 stack_bytes) -> Result[$void, InterruptError];
    $fn:"load_lidt"() -> Result[$void, InterruptError];
    $fn:"verify_wx_guards"() -> Result[$void, InterruptError];
}

$class: "IvtBuilder" {                  # Arch-neutral ARM64 VBAR_EL1 / RISC-V mtvec/stvec / NVIC VTOR builder
    $field: ArchTarget arch;
    $field: u64 table_base_phys;

    $fn:"new"(ArchTarget arch, u64 aligned_base_phys) -> Result[IvtBuilder, InterruptError];
    $fn:"register_slot"(u32 slot, u64 handler_addr, u8 priority <- 0x80) -> Result[$void, InterruptError];
    $fn:"install_vector_base"() -> Result[$void, InterruptError];
}

# Hardware Controller Abstractions
$interface: IrqControllerChip {
    $fn:"init"() -> Result[$void, InterruptError];
    $fn:"mask_irq"(u32 irq_id) -> Result[$void, InterruptError];
    $fn:"unmask_irq"(u32 irq_id) -> Result[$void, InterruptError];
    $fn:"set_priority"(u32 irq_id, u8 priority) -> Result[$void, InterruptError];
    $fn:"set_affinity"(u32 irq_id, u32 target_cpu_mask) -> Result[$void, InterruptError];
    $fn:"send_eoi"(u32 vector_id) -> $void;
    $fn:"spurious_count"() -> u64;
}

$class: "Pic8259" {                     # Dual cascaded legacy PC 8259A PIC (remaps 0x20..0x2F, mask-all helper)
    $fn:"remap"(u8 master_offset <- 0x20, u8 slave_offset <- 0x28) -> Result[Pic8259, InterruptError];
    $fn:"disable_all_for_apic"() -> $void;
    $fn:"send_eoi"(u8 irq_line) -> $void;
}

$class: "LocalApic" {                   # xAPIC (MMIO) / x2APIC (MSR 0x800+) per-core controller
    $field: bool x2apic_enabled;
    $field: u32 apic_id;

    $fn:"init"(bool prefer_x2apic <- true) -> Result[LocalApic, InterruptError];
    $fn:"eoi"() -> $void;
    $fn:"set_tpr"(u8 task_priority) -> $void;
    $fn:"start_oneshot_timer"(u8 vector, u64 ticks, u32 divide_cfg <- 0x03) -> Result[$void, InterruptError];
    $fn:"start_tsc_deadline_timer"(u8 vector, u64 target_tsc) -> Result[$void, InterruptError];
    $fn:"send_ipi"(u32 dest_apic_id, u8 vector, bool self_include <- false) -> Result[$void, InterruptError];
    $fn:"broadcast_nmi_excluding_self"() -> Result[$void, InterruptError];
    $fn:"broadcast_tlb_shootdown"(u64 vaddr, u64 pages) -> Result[$void, InterruptError];
}

$class: "IoApic" {                      # System-wide external GSI routing (MMIO IOREGSEL / IOWIN)
    $fn:"map_mmio"(u64 phys_addr, u32 gsi_base) -> Result[IoApic, InterruptError];
    $fn:"route_gsi"(u32 gsi, u8 dest_vector, u32 dest_lapic_id, TriggerMode trig, Polarity pol) -> Result[$void, InterruptError];
    $fn:"mask_gsi"(u32 gsi) -> $void;
    $fn:"unmask_gsi"(u32 gsi) -> $void;
}

$class: "MsiXTable" {                   # PCIe Device MSI-X vector allocator & per-queue affinity
    $fn:"attach_pci_cap"(u64 bar_mmio_base, u16 vector_count) -> Result[MsiXTable, InterruptError];
    $fn:"configure_entry"(u16 entry_idx, u8 cpu_vector, u32 target_lapic_id) -> Result[$void, InterruptError];
    $fn:"mask_entry"(u16 entry_idx) -> $void;
    $fn:"unmask_entry"(u16 entry_idx) -> $void;
}

$class: "GicV3Controller" {             # ARM64 GICv3 Distributor (GICD), Redistributor (GICR), ITS
    $fn:"init"(u64 gicd_phys, u64 gicr_phys, Option[u64] its_phys <- None) -> Result[GicV3Controller, InterruptError];
    $fn:"enable_spi"(u32 spi_id, u8 priority, TriggerMode trig, u64 affinity_mpidr) -> Result[$void, InterruptError];
    $fn:"acknowledge_iar1"() -> u32;
    $fn:"end_interrupt_eoir1"(u32 int_id) -> $void;
    $fn:"send_sgi"(u8 sgi_id, u64 target_list_mask) -> Result[$void, InterruptError];
}

$class: "RiscvPlic" {                   # RISC-V Platform-Level Interrupt Controller
    $fn:"init"(u64 plic_mmio_base, u32 hart_context) -> Result[RiscvPlic, InterruptError];
    $fn:"set_threshold"(u8 thresh) -> $void;
    $fn:"enable_source"(u32 src_id, u8 priority) -> Result[$void, InterruptError];
    $fn:"claim"() -> u32;
    $fn:"complete"(u32 src_id) -> $void;
}

$class: "RiscvClint" {                  # RISC-V Core-Local Interruptor (MSIP software IPI & MTIMEcmp timer)
    $fn:"init"(u64 clint_base) -> Result[RiscvClint, InterruptError];
    $fn:"set_timer_cmp"(u32 hart_id, u64 mtime_deadline) -> $void;
    $fn:"raise_ipi"(u32 hart_id) -> $void;
    $fn:"clear_ipi"(u32 hart_id) -> $void;
}

$class: "ArmNvic" {                     # Cortex-M Nested Vectored Interrupt Controller (bit-priority grouping)
    $fn:"enable_irq"(u16 irq_num) -> Result[$void, InterruptError];
    $fn:"disable_irq"(u16 irq_num) -> Result[$void, InterruptError];
    $fn:"set_pending"(u16 irq_num) -> $void;
    $fn:"clear_pending"(u16 irq_num) -> $void;
    $fn:"set_priority"(u16 irq_num, u8 prio) -> Result[$void, InterruptError];
    $fn:"trigger_pendsv"() -> $void;
}
```

---

# 5. TOP-HALF / BOTTOM-HALF DISPATCH, SOFTIRQS & COALESCING (`$std::interrupts::dispatch`)

Hardware IRQs obey Vetra's strict two-phase interrupt latency contract:

1. **Top-Half ISR (`HardIsrNoAlloc`)**: Runs `$noexcept` with interrupts masked on the fast core path, executes in `< 1 us` on `$vmem.$tier0_cache` / registers, acknowledges the controller (`EOI`), and pushes an event descriptor into a lock-free SPSC ring (never allocates on DRAM heap or acquires blocking locks).
2. **Bottom-Half Workqueue (`ThreadedProcess` / `SoftIrqAtomic`)**: Wakes `$routine` / `$micro_routine` / `$nano_routine` workers governed by `$tc` (`$worker_pool`) to run heavy parsing, DMA draining, or recoverable `$try`/`$catch` error handling—plus NAPI-style poll budgeting (`coalesce_budget`) to prevent IRQ livelock at line rate.

```vetra
$struct: IrqEventPayload {
    $field: u32 vector_id;
    $field: u64 timestamp_ns;
    $field: u64 device_status_word;
    $field: u64 user_ctx_ptr;
}

$struct: IrqTelemetryStats {
    $field: $atomic[u64] raised_count;
    $field: $atomic[u64] handled_count;
    $field: $atomic[u64] spurious_count;
    $field: $atomic[u64] storm_throttled_count;
    $field: $atomic[u64] bottom_half_enqueued;
    $field: $atomic[u64] error_fault_count;
    $field: $atomic[u64] max_isr_latency_ns;
    $field: $atomic[u64] last_isr_latency_ns;
}

$class: "SharedIrqChain" {              # Chained fan-out for level-triggered shared PCI/platform IRQs
    $field: u32 vector_num;
    $fn:"attach_handler"(str tag, u8 order, $fn(const &InterruptFrame) -> IrqReturn handler) -> Result[u32, InterruptError];
    $fn:"detach_handler"(u32 slot_id) -> Result[$void, InterruptError];
    $fn:"dispatch"(const &InterruptFrame frame) -> IrqReturn;
}

$class: "SoftIrqDispatcher" {           # Deferred Software Interrupt vectors + NAPI budget coalescing
    $fn:"new"(u32 queue_capacity <- 4096) -> Result[SoftIrqDispatcher, InterruptError];
    $fn:"raise_softirq"(u32 soft_vec, IrqEventPayload payload) -> Result[$void, InterruptError];
    $fn:"poll_budget"(u32 max_budget_items) -> u32;
    $fn:"pending_depth"() -> u32;
}

$class: "ThreadedIrqWorker" {           # Binds hardware top-half SPSC ring to a Vetra $routine worker
    $fn:"spawn_for_vector"(u32 vector_id, u32 ring_cap, $fn(IrqEventPayload) -> Result[$void, AnyError] worker_fn) -> Result[ThreadedIrqWorker, InterruptError];
    $fn:"wake_from_top_half"(IrqEventPayload payload) -> bool;
    $fn:"quiesce_and_join"() -> Result[$void, InterruptError];
}
```

---

# 6. BUILDABLE & CUSTOMIZABLE INTERRUPTS (`$std::interrupts::custom`)

Applications, device drivers, kernel subsystems, hypervisors, real-time DSP pipelines, and automated tests can **build, compose, prioritize, chain hooks onto, trigger, and simulate custom interrupts** directly via fluent builders or `$@` decorators:

## 6.1 Fluent `CustomInterruptBuilder`, `SoftInterrupt`, `VirtualIrqLine` & `TimerInterrupt`

```vetra
$struct: CustomInterruptConfig {
    $field: str       name;
    $field: Option[u32]  requested_vector;   # None = auto-allocate next free dynamic vector (48..238)
    $field: InterruptKind kind;
    $field: TriggerMode  trigger;
    $field: u8           priority;           # 0 = highest, 255 = lowest
    $field: u32          cpu_affinity_mask;
    $field: u8           ist_stack_slot;
    $field: bool         allow_sharing;
    $field: bool         auto_eoi;
    $field: u32          coalesce_budget;    # NAPI max events per burst (0 = unthrottled)
    $field: u64          storm_limit_hz;     # 0 = disabled; >0 engages CircuitBreaker storm masking
}

$class: "CustomInterrupt" {
    $field: u32 vector_id;
    $field: CustomInterruptConfig config;
    $field: IrqTelemetryStats telemetry;

    $fn:"arm"() -> Result[$void, InterruptError];
    $fn:"disarm"() -> Result[$void, InterruptError];
    $fn:"is_armed"() -> bool;
    $fn:"trigger_sync"(IrqEventPayload payload) -> Result[IrqReturn, InterruptError];
    $fn:"trigger_async"(IrqEventPayload payload) -> Result[$void, InterruptError];
    $fn:"add_pre_hook"($fn(&mut InterruptFrame) -> bool hook) -> Result[u32, InterruptError];
    $fn:"add_post_hook"($fn(const &InterruptFrame, IrqReturn) -> $void hook) -> Result[u32, InterruptError];
    $fn:"stats"() -> IrqTelemetryStats;
    $fn:"unregister"() -> Result[$void, InterruptError];
}

$class: "CustomInterruptBuilder" {
    $fn:"new"(str name) -> CustomInterruptBuilder;
    $fn:"vector"(u32 vec_id) -> &$cslf;
    $fn:"allocate_dynamic_vector"() -> &$cslf;
    $fn:"kind"(InterruptKind kind) -> &$cslf;
    $fn:"trigger"(TriggerMode trig) -> &$cslf;
    $fn:"priority"(u8 prio) -> &$cslf;
    $fn:"affinity"(u32 cpu_mask) -> &$cslf;
    $fn:"ist_slot"(u8 ist_idx) -> &$cslf;
    $fn:"shared"(bool enable) -> &$cslf;
    $fn:"coalesce_budget"(u32 max_per_burst) -> &$cslf;
    $fn:"storm_limit_hz"(u64 max_hz) -> &$cslf;
    $fn:"top_half"($fn(const &InterruptFrame) -> IrqReturn isr) -> &$cslf;
    $fn:"bottom_half"($fn(IrqEventPayload) -> Result[$void, AnyError] worker) -> &$cslf;
    $fn:"on_error"($fn(InterruptError) -> IrqReturn err_cb) -> &$cslf;
    $fn:"build"() -> Result[CustomInterrupt, InterruptError];
}

$class: "TimerInterrupt" {
    $fn:"oneshot"(str name, u64 delay_ns, $fn(const &InterruptFrame) -> IrqReturn cb) -> Result[CustomInterrupt, InterruptError];
    $fn:"periodic"(str name, u64 interval_ns, $fn(const &InterruptFrame) -> IrqReturn cb) -> Result[CustomInterrupt, InterruptError];
    $fn:"cancel"(&mut CustomInterrupt irq) -> Result[$void, InterruptError];
}

$class: "VirtualIrqLine" {              # Hypervisor / Userspace synthetic IRQ injection line
    $fn:"create"(str domain, u32 vcpu_id, u32 virq_pin) -> Result[VirtualIrqLine, InterruptError];
    $fn:"assert_level"(bool high) -> Result[$void, InterruptError];
    $fn:"pulse_edge"(IrqEventPayload payload) -> Result[$void, InterruptError];
}

$class: "InterruptSimulator" {          # Deterministic HIL/software test harness
    $fn:"new"() -> InterruptSimulator;
    $fn:"bind"(&CustomInterrupt irq) -> $void;
    $fn:"fire_vector"(u32 vector_id, u64 err_code <- 0, u64 fault_addr <- 0) -> Result[IrqReturn, InterruptError];
    $fn:"inject_storm"(u32 vector_id, u32 burst_count) -> Result[u32, InterruptError];
    $fn:"inject_spurious"(u32 spurious_vec <- 255) -> $void;
    $fn:"is_masked"(u32 vector_id) -> bool;                       # controller mask state as the simulated top half left it
    $fn:"complete_bottom_half"(u32 vector_id) -> $void;       # runs the queued bottom half and applies `unmask_after_service`
    $fn:"set_arch"(ArchTarget arch) -> $void;                 # simulate x86-64 / AArch64 / RISC-V / Cortex-M nesting rules (Section 12.1)
}
```

## 6.2 Declarative `$@` Interrupt Decorators

```vetra fragment
# Registers decorated function into IDT/IVT at compile/init time + enforces $noexcept + EOI
$@ InterruptHandler(vector <- 0x40, priority <- 32, ist <- 1, auto_eoi <- true)

# Builds and arms a customizable interrupt around a routine/handler declaratively
$@ CustomInterrupt(name <- "telemetry_watchdog_irq", trigger <- TriggerMode::EdgeRising, storm_hz <- 50000)

# Wraps function body inside RAII InterruptDisableGuard critical section
$@ IrqCriticalSection

# Compile-time static analyzer gate: rejects any heap allocation or blocking mutex inside ISR callgraph
$@ IrqNoAllocGuard
```

---

# 7. BIDIRECTIONAL ERROR & EXCEPTION LINKAGE (`$std::interrupts::errors`)

Hardware faults, controller malfunctions, storm faults, and panicking handlers integrate directly with **`$std::errors`** ([`std-errors-library.md`](../core/std-errors-library.md)) and **`$std::except`** ([`std-errors-library.md`](../core/std-errors-library.md)):

## 7.1 CPU Vector -> `HardwareFault` / `Exception` / Debugger Bridge Table

| CPU Exception / Signal                               | Native Vector(s)                                            | Mapped Error / Exception Type (`$std::errors` / `$std::except`)                                                                                                                                                                                 | Recovery Semantics                                                                                                                                                                                                                                                                                           |
| :--------------------------------------------------- | :---------------------------------------------------------- | :---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **`#DE` Divide Error**                               | x86 `0`                                                     | `HardwareFault(SignalKind::FloatingPoint)` / `ArithmeticError`                                                                                                                                                                                  | Caught via `run_in_trap_guard` or `$try`/`$catch`                                                                                                                                                                                                                                                            |
| **`#PF` / `#GP` / Data Abort**                       | x86 `14`/`13`, ARM `SyncEl`, RISC-V `12/13/15`              | `HardwareFault(SignalKind::SegFault, fault_address)` or `ForbiddenVetraGotAccessError` (`E8306`) / `ForbiddenPhysicalAddressError` (`E8307`) / `GotEpochExpiredError` (`E8308`) / `HostSingletonCollisionError` (`E8310`)                       | Zero-overhead normal `$vmem` fast-path (async batched `LocalApic` TLB/EBR IPIs routed across active `__vetragot__` `$got_shard_clone` replicas + singleton lease guard); traps synchronously **only** on real `__vetragot__` / physical-addr / epoch / split-brain violations (`$std::errors::E8306..E8310`) |
| **`#UD` Illegal Opcode**                             | x86 `6`, RISC-V `2`                                         | `HardwareFault(SignalKind::IllegalInstruction)`                                                                                                                                                                                                 | Fatal outside JIT probe sandbox                                                                                                                                                                                                                                                                              |
| **`#AC` Alignment Fault**                            | x86 `17`, RISC-V `0/4/6`                                    | `HardwareFault(SignalKind::BusAlignment)`                                                                                                                                                                                                       | Recoverable inside MMIO/DMA probe                                                                                                                                                                                                                                                                            |
| **`#OF` / `#BR` Overflow / Bound**                   | x86 `4` / `5`                                               | `OverflowError` / `OutOfRange`                                                                                                                                                                                                                  | Unwound cleanly across `$try`/`$catch`                                                                                                                                                                                                                                                                       |
| **`#BP` / `#DB` Breakpoint / Step**                  | x86 `3`/`1`, RISC-V `3`                                     | Debugger trap (`debug-engine.md`)                                                                                                                                                                                                               | Suspends target thread, notifies DAP/GDB                                                                                                                                                                                                                                                                     |
| **`#DF` / `#MC` / `NMI` / `HardFault` / `PWR_FAIL`** | x86 `8`/`18`/`2`, ARM `SError`/`HardFault`, ACPI `PWR_FAIL` | `NonMaskableFault` / `DoubleFaultTrap` (`E8205`/`E8208`) / `CatastrophicVmemFallbackError` (`E8309`) / `ClonePoolExhaustedOrFaultError` (`E8311`) / `HardwareEccUncorrectableError` (`E8312`) / `CatastrophicShutdownCheckpointError` (`E8313`) | Dedicated `IST1`/`IST2` stacks handle `#MC`/ECC `CE` page retirement & `DUE` parity reconstruction (`E8312`), `< 50 us` clone-lease revocation (`E8311`), millisecond `PLP` `PWR_FAIL` flush into `$boot_hot_ckpt_zone` (`E8313`), and L5 WAL containment (`E8309`) instead of silent panic                  |

## 7.2 Typed Interrupt Errors (`E8201..E8218`) & Fault-Isolation Runtime

Every interrupt failure implements `$trait: Error` (`$std::errors::core`) cleanly:

```vetra
$struct: InvalidVectorError        { u32 code <- 8201u; str error_id <- "E8201"; u32 vector_id; str arch; str message; }
$struct: VectorCollisionError      { u32 code <- 8202u; str error_id <- "E8202"; u32 vector_id; str existing_owner; str message; }
$struct: PrivilegeViolationError   { u32 code <- 8203u; str error_id <- "E8203"; u8 required_ring; u8 actual_ring; str message; }
$struct: IrqMaskTimeoutError       { u32 code <- 8204u; str error_id <- "E8204"; u32 vector_id; u64 timeout_ns; str message; }
$struct: DoubleFaultTrap           { u32 code <- 8205u; str error_id <- "E8205"; u64 err_code; u64 rsp; str message; }
$struct: SpuriousInterruptError    { u32 code <- 8206u; str error_id <- "E8206"; u32 vector_id; u32 cpu_id; str message; }
$struct: InterruptStormError       { u32 code <- 8207u; str error_id <- "E8207"; u32 vector_id; u64 observed_hz; u64 limit_hz; str message; }
$struct: NonMaskableFault          { u32 code <- 8208u; str error_id <- "E8208"; u32 source_flags; str message; }
$struct: IsrReentrancyViolation    { u32 code <- 8209u; str error_id <- "E8209"; u32 vector_id; u32 depth; str message; }
$struct: IsrHeapAllocForbidden     { u32 code <- 8210u; str error_id <- "E8210"; u32 vector_id; str alloc_site; str message; }
$struct: ControllerNotInitialized  { u32 code <- 8211u; str error_id <- "E8211"; str controller_name; str message; }
$struct: InterruptStackOverflow    { u32 code <- 8212u; str error_id <- "E8212"; u8 ist_slot; u64 stack_ptr; str message; }
$struct: InterruptHandlerPanic     { u32 code <- 8213u; str error_id <- "E8213"; u32 vector_id; str panic_msg; str message; }
$struct: SoftIrqQueueFull          { u32 code <- 8214u; str error_id <- "E8214"; u32 vector_id; u32 capacity; str message; }
$struct: NestedExceptionTrap       { u32 code <- 8215u; str error_id <- "E8215"; u32 outer_vec; u32 inner_vec; str message; }
$struct: EoiSequenceError          { u32 code <- 8216u; str error_id <- "E8216"; u32 vector_id; str message; }
$struct: AffinityInvalidError      { u32 code <- 8217u; str error_id <- "E8217"; u32 cpu_mask; str message; }
$struct: HardwareIrqFault          { u32 code <- 8218u; str error_id <- "E8218"; u32 vector_id; u64 raw_status; str message; }

$type: InterruptError <- AnyError;

$class: "IsrErrorBridge" {
    $fn:"translate_cpu_trap"(const &InterruptFrame frame) -> HardwareFault;
    $fn:"run_trap_guarded"[T, F](F body) -> Result[T, HardwareFault];
    $fn:"isolate_bottom_half"[F](u32 vector_id, F work, SupervisionPolicy policy <- SupervisionPolicy::OneForOne) -> Result[$void, InterruptHandlerPanic];
    $fn:"emit_dead_letter"(u32 vector_id, AnyError err) -> $void;
}

$class: "InterruptStormBreaker" {       # CircuitBreaker integration auto-masking runaway IRQs
    $field: u32 vector_id;
    $field: u64 threshold_hz;
    $field: CircuitBreaker breaker;

    $fn:"attach"(u32 vector_id, u64 max_hz, u64 cooldown_ms <- 250) -> InterruptStormBreaker;
    $fn:"record_irq"(u64 now_ns) -> Result[bool, InterruptStormError];
    $fn:"reset_and_unmask"() -> Result[$void, InterruptError];
}
```

---

# 8. FORMAL STATE MACHINE: INTERRUPT LIFECYCLE, DISPATCH & FAULT RECOVERY (`$stmac`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_irq_unregistered       { $id: 0; $name: "IRQ_UNREGISTERED"; }
$struct: $state_irq_masked             { $id: 1; $name: "IRQ_MASKED_DISABLED"; $vector_id: u32; }
$struct: $state_irq_armed              { $id: 2; $name: "IRQ_ARMED_LISTENING"; $vector_id: u32; $priority: u8; }
$struct: $state_irq_top_half_active    { $id: 3; $name: "IRQ_TOP_HALF_NOALLOC_ISR"; $cpu_id: u32; }
$struct: $state_irq_bottom_half_queued { $id: 4; $name: "IRQ_BOTTOM_HALF_WORKQUEUE"; $pending_items: u32; }
$struct: $state_irq_fault_throttled    { $id: 5; $name: "IRQ_STORM_OR_ERROR_TRIPPED"; $error_code: u32; }
$struct: $state_irq_nmi_panic          { $id: 6; $name: "IRQ_NMI_CRITICAL_HALT"; $fault_addr: u64; }

$stmac: ($name <- "interrupt_lifecycle_and_recovery_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_irq_unregistered;

    $transition: ($from <- &$state_irq_unregistered, $to <- &$state_irq_masked, $guard <- (vector_allocated == true)) {
        $current_state <- &$state_irq_masked;
    }
    $transition: ($from <- &$state_irq_masked, $to <- &$state_irq_armed, $guard <- (unmasked_and_armed == true)) {
        $current_state <- &$state_irq_armed;
    }
    $transition: ($from <- &$state_irq_armed, $to <- &$state_irq_top_half_active, $guard <- (irq_asserted == true)) {
        $current_state <- &$state_irq_top_half_active;
    }
    $transition: ($from <- &$state_irq_top_half_active, $to <- &$state_irq_armed, $guard <- (eoi_handled_sync == true)) {
        $current_state <- &$state_irq_armed;
    }
    $transition: ($from <- &$state_irq_top_half_active, $to <- &$state_irq_bottom_half_queued, $guard <- (wake_bottom_half == true)) {
        $current_state <- &$state_irq_bottom_half_queued;
    }
    $transition: ($from <- &$state_irq_bottom_half_queued, $to <- &$state_irq_armed, $guard <- (bottom_half_completed == true)) {
        $current_state <- &$state_irq_armed;
    }
    $transition: ($from <- &$state_irq_top_half_active, $to <- &$state_irq_fault_throttled, $guard <- (storm_or_error_tripped == true)) {
        $current_state <- &$state_irq_fault_throttled;
    }
    $transition: ($from <- &$state_irq_bottom_half_queued, $to <- &$state_irq_fault_throttled, $guard <- (handler_panic_caught == true)) {
        $current_state <- &$state_irq_fault_throttled;
    }
    $transition: ($from <- &$state_irq_fault_throttled, $to <- &$state_irq_armed, $guard <- (cooldown_reset_ok == true)) {
        $current_state <- &$state_irq_armed;
    }
    $transition: ($from <- &$state_irq_top_half_active, $to <- &$state_irq_nmi_panic, $guard <- (double_fault_or_nmi == true)) {
        $current_state <- &$state_irq_nmi_panic;
    }
}
```

---

# 9. EXPORT DECLARATIONS (`$export`) & WORKED END-TO-END EXAMPLES

## 9.1 Public API Export Manifest

```vetra
$export: {
    $enum: { InterruptExtError, FlowKind, IpiKind, NmiSource, AplicMode, AffinityPolicy, InterruptKind, TriggerMode, Polarity, PrivilegeRing, IrqReturn, IsrSafetyTier, ArchTarget, X86Vector, Arm64VectorClass, RiscVExceptionCause, CortexMNvicVector, IdtGateType },
    $struct: { IrqOverflowInfo, IrqCompletion, IrqDomainSpec, IrteEntry, TlbRange, IrqAffinity, IrqLatencySample, InterruptFrame, InterruptContext, IdtGateConfig, IrqEventPayload, IrqTelemetryStats, CustomInterruptConfig, InvalidVectorError, VectorCollisionError, PrivilegeViolationError, IrqMaskTimeoutError, DoubleFaultTrap, SpuriousInterruptError, InterruptStormError, NonMaskableFault, IsrReentrancyViolation, IsrHeapAllocForbidden, ControllerNotInitialized, InterruptStackOverflow, InterruptHandlerPanic, SoftIrqQueueFull, NestedExceptionTrap, EoiSequenceError, AffinityInvalidError, HardwareIrqFault, $state_irq_unregistered, $state_irq_masked, $state_irq_armed, $state_irq_top_half_active, $state_irq_bottom_half_queued, $state_irq_fault_throttled, $state_irq_nmi_panic },
    $trait: { IrqControllerChip },
    $obj: { IrqAwaiter, IrqDomain, IrqDesc, X2Apic, ApicTimer, Hpet, Pit8254, GicV3Its, GicV2Controller, RiscvImsic, RiscvAplic, CortexMSysTick, InterruptRemapper, IpiService, NmiWatchdog, IrqAffinityManager, IrqLatencyProbe, InterruptDisableGuard, IdtBuilder, IvtBuilder, Pic8259, LocalApic, IoApic, MsiXTable, GicV3Controller, RiscvPlic, RiscvClint, ArmNvic, SharedIrqChain, SoftIrqDispatcher, ThreadedIrqWorker, CustomInterrupt, CustomInterruptBuilder, TimerInterrupt, VirtualIrqLine, InterruptSimulator, IsrErrorBridge, InterruptStormBreaker },
    $fn: { irq_wait, cpu_interrupts_enable, cpu_interrupts_disable, cpu_halt_until_irq, in_hard_irq, in_soft_irq, in_nmi, encode_isr_vector, decode_isr_vector, vector_name, vector_has_cpu_error_code },
    $stmac: { interrupt_lifecycle_and_recovery_fsm }
}
```

## 9.2 Worked Example A — Building, Arming, Triggering & Simulating a Custom Interrupt with `$@` Error Isolation

```vetra
at $env:$path::$default <- "std.interrupts" get { "CustomInterruptBuilder", "InterruptSimulator", "TriggerMode", "IrqReturn", "InterruptError" }
at $env:$path::$default <- "std.errors"     get { "CircuitBreaker", "HardwareFault" }

$@ IrqNoAllocGuard
$fn:"sensor_top_half"(const &InterruptFrame frame) -> IrqReturn {
    # Runs $noexcept with zero heap allocation in top-half ISR tier
    $ret IrqReturn::WakeBottomHalf;
}

$fn:"sensor_bottom_half"(IrqEventPayload ev) -> Result[$void, AnyError] {
    $if (ev.device_status_word == 0xDEADu64) {
        $ret Err(AnyError::msg("sensor DMA parity checksum fault"));
    }
    println("Retired IRQ vector={} status={:#x}", ev.vector_id, ev.device_status_word);
    $ret Ok(());
}

$fn:"demo_custom_interrupt_pipeline"() -> Result[$void, InterruptError] {
    $var: CustomInterrupt sensor_irq <- CustomInterruptBuilder::new("nvme_sensor_irq")
        .allocate_dynamic_vector()
        .trigger(TriggerMode::EdgeRising)
        .priority(16)
        .coalesce_budget(64)
        .storm_limit_hz(100000)
        .top_half(sensor_top_half)
        .bottom_half(sensor_bottom_half)
        .on_error($lambda(InterruptError err): eprintln("IRQ bottom-half isolated error: {}", err.message()); $ret IrqReturn::Handled)
        .build()?;

    sensor_irq.arm()?;

    $var: InterruptSimulator sim <- InterruptSimulator::new();
    sim.bind(&sensor_irq);
    sim.fire_vector(sensor_irq.vector_id)?;
    sensor_irq.unregister()?;
    $ret Ok(());
}
```

## 9.3 Worked Example B — Hardware CPU Trap (`#PF` / `#DE`) -> `HardwareFault` -> `$try` / `$catch` Recovery

```vetra
at $env:$path::$default <- "std.interrupts" get { "IdtBuilder", "LocalApic", "X86Vector", "IsrErrorBridge", "InterruptDisableGuard" }

$fn:"safe_mmio_probe"(u64 probe_addr) -> Result[u64, HardwareFault] {
    # Translates CPU #PF (14) / #GP (13) / #AC (17) traps into typed Result instead of kernel panic
    $try {
        $var: u64 val <- IsrErrorBridge::run_trap_guarded($lambda: *(probe_addr as *const u64))?;
        $ret Ok(val);
    } $catch (HardwareFault fault) {
        eprintln("Caught hardware trap vec={} addr={:#x}", fault.signal as u16, fault.fault_address);
        $ret Err(fault);
    }
}
```

---

# 10. HYPER-ASYNC BRIDGE: FROM TOP-HALF TO `$handle` & EXECUTION CLASSES (`$std::interrupts::async_bridge`)

The runtime is Hyper-Async: hardware events reach user code as **completions of `$handle[T]`**, never by blocking a thread. This section defines how a hard-IRQ top half (which cannot allocate, wait or `await`) resolves a handle owned by a parked `$routine`.

```vetra
$struct: IrqCompletion {
    u32 vector_id;
    u64 sequence;                 # per-vector monotonically increasing event number (gap detection => lost interrupts)
    IrqEventPayload payload;
}

$class: "IrqAwaiter" {
    $fn:"for_vector"(u32 vector_id, u32 ring_cap <- 256) -> Result[IrqAwaiter, InterruptError];          # COMPUTE: allocates the per-vector SPSC ring in $tier0_cache/$tier2_dram
    $fn:"next"() -> $handle[Result[IrqCompletion, InterruptError]];                              # ASYNC: completes at the next event; ready-handle fast path if one is already queued
    $fn:"next_batch"(u32 max) -> $handle[Result[$list[IrqCompletion], InterruptError]];        # ASYNC: drains up to `max` events (NAPI-style coalescing for the consumer)
    $fn:"try_next"() -> Option[IrqCompletion];                                                   # COMPUTE: non-parking poll
    $fn:"lost_events"() -> u64;                                                                       # COMPUTE: ring-overflow counter (top half never blocks; it drops and counts)
    $fn:"timeout"(u64 timeout_ns) -> $void;                                                    # deadline applied to subsequent `next` handles (E8204-class IrqMaskTimeoutError on expiry)
    $fn:"close"() -> $handle[$void];                                                              # ASYNC: unmask-safe teardown, waits for an in-flight top half (synchronize_irq)
}

$fn:"irq_wait"(u32 vector_id, u64 timeout_ns) -> $handle[Result[IrqCompletion, InterruptError]];      # one-shot convenience over IrqAwaiter
```

Delivery path (steps map to the `$stmac` of Section 8):
1. CPU vectors to the top half (`IRQ_TOP_HALF_NOALLOC_ISR`), interrupts masked at the controller priority level.
2. Top half reads the device status word, **acknowledges the controller (SYNC-GATE: EOI / `ICC_EOIR1_EL1` / PLIC `complete`)** and writes one `IrqCompletion` into the vector's SPSC ring with a release store of the tail index.
3. The same top half performs the **atomic `__pipeline__` slot commit** (SYNC-GATE) that marks the awaiting routine runnable: a single compare-and-swap on the routine's wait slot (`PARKED -> READY`); the scheduler then resumes the routine on its home worker at the next `$intr_cycle`.
4. The woken routine's `next()` handle completes with the event; all heavy work happens in routine context (`ThreadedProcess` tier).

Overflow policy: if the ring is full the top half increments `lost_events` (never blocks, never allocates) and still acknowledges the interrupt; consumers detect gaps through the `sequence` field. Level-triggered lines are masked by the top half until the bottom half has cleared the device condition (`unmask_after_service <- true`), edge-triggered lines are left unmasked (an edge arriving during service is latched by hardware and delivered after the EOI).

## 10.0 Unified 64-Bit Fast-Control Wire Word (MSB Classifier `0x01`)

For ~1–10 CPU/GPU cycle Ring-0 <-> Ring-3 control across `n >> 10,000` serial or parallel async executions, signals, syscalls, `SIGTERM` drains, and interrupts share a single 64-bit register-resident word under MSB classifier byte `0x01` (see `operational-bytecodes-v14.xlsx` `VBF & DCVBF Spec` Table 4):

| Bit Range | Field | Encoding & Semantics |
| :--- | :--- | :--- |
| `bits[63:56]` | `CLS = 0x01` | Signals, Syscalls, SIGTERM & Interrupts classifier |
| `bits[55:53]` | `CTRL_MASK` | `bit55=__pipeline__`, `bit54=__vetragot__`, `bit53=__vctrl__` (`0b111` broadcasts to all 3 in 1 cycle) |
| `bits[52:51]` | `RING_DIR` | `00=R3->R0`, `01=R0->R3`, `10=R0<->R0`, `11=R0<->DEV` (GPU/TPU) |
| `bits[50:49]` | `LANE_PRIO` | `00=$p2`, `01=$p1`, `10=$p0` (`SIGTERM`), `11=NMI/HARD-PREEMPT` (`SIGKILL`/ECC) |
| `bit[48]` | `SYNC_GATE` | `0=ASYNC` (wait-free SPSC/doorbell), `1=SYNC-GATE` (single-attempt `gate_cas_once_u64` / EOI) |
| `bits[47:45]` | `EVENT_CLASS` | `0=POSIX/Lifecycle`, `1=Termination`, `2=Syscall`, `3=HW IRQ`, `4=CPU Trap/NMI`, `5=IPI`, `6=Timer/$intr_cycle`, `7=Custom/GPU` |
| `bits[44:43]` | `EXEC_MODE` | `00=SINGLE`, `01=SERIAL_CHAIN`, `10=PARALLEL_FANOUT`, `11=SIMD_WAVE_BROADCAST` |
| `bits[42:40]` | `CTRL_ACTION` | `0=DISPATCH`, `1=ACK/EOI`, `2=PAUSE/FREEZE`, `3=RESUME/THAW`, `4=CANCEL/DRAIN`, `5=PREEMPT/KILL`, `6=EPOCH_BUMP`, `7=CHECKPOINT/LOCKDOWN` |
| `bits[39:35]` | `BATCH_SCALE_LOG2` | `0..30 => n = 2^exp` (`1..1,073,741,824`; e.g. `14=16K`, `16=64K`, `20=1M`), `31 => DESCRIPTOR/ALL-IN-FLIGHT` |
| `bits[34:32]` | `EPOCH_TAG` | Rolling 3-bit `__vetragot__`/queue generation tag for 1-cycle ABA/stale filtering |
| `bits[31:0]` | `PAYLOAD / BAND` | 8 x 64K bands (`0x0000_0000..0x0007_FFFF`) or 31-bit `$tier0_cache` wave-batch descriptor index (`bit31==1`) |

### 10.0.1 Custom User-Defined Interrupts (`CLS = 0x80`, `Ring-3 <-> Ring-3` & `0x80 -> 0x01` Dependency Chaining)

User-defined interrupts (`CustomInterruptBuilder`, `SoftInterrupt`) use MSB classifier **`0x80`** (`bits[63:56]`, see `operational-bytecodes-v14.xlsx` `VBF & DCVBF Spec` Table 8) and execute **strictly in `Ring-3 <-> Ring-3`** (`E8203` on any direct Ring-0 attempt):
- **3B Header (`bits[55:32]`)**: `PLANE_MODE[55:54]` (`00=R3->R3 Local`, `01=R3->R3 Cross-Routine`, `10=R3->R3->0x01 Chained`, `11=Virtual/Sim`), `EXEC_MODE[53:52]`, `USER_PRIO[51:50]` (never preempts Ring-0), `CHAIN_TO_01[49]`, `COALESCE[48]`, `CHAIN_LEN[47:44]`, `USER_ACTION[43:40]` (`6=CHAIN_COMMIT`), `BATCH_SCALE_LOG2[39:35]`, `CAP_EPOCH[34:32]`.
- **4B Payload (`bits[31:0]`)**: `[user_domain_id:15 | custom_irq_id:16]` (`bit31==0`) or 31-bit `CustomInterrupt` / `0x80->0x01` dependency-chain descriptor index (`bit31==1`).
- **Mandatory `0x80 -> 0x01` Dependency Chaining**: When a `0x80` user interrupt requires a kernel `Ring-0 <-> Ring-3` signal transition, it sets `CHAIN_TO_01 = 1` (`PLANE_MODE = 10`) to invoke a pre-validated set of existing **`0x01`** interrupts/signals, which perform the actual `Ring-0 <-> Ring-3` transition via `__pipeline__` / `__vetragot__` / `__vctrl__`.

## 10.1 Execution class of every API

| API group | Class | Rule |
| :--- | :-: | :--- |
| `InterruptDisableGuard::enter/drop`, `cpu_interrupts_enable/disable`, `in_*_irq`, `current_context`, `encode/decode_isr_vector`, `vector_name` | COMPUTE | single instruction (`cli`/`sti`, `msr daifset`, `csrc mstatus`) or pure arithmetic; never parks |
| `cpu_halt_until_irq` | SYNC-GATE | `STI; HLT` / `WFI` / `WFE`: the idle instruction itself is the gate; it only returns on the next interrupt (race-free sequence, Section 12.4) |
| Controller `send_eoi`, `eoi`, `acknowledge_iar1`/`end_interrupt_eoir1`, `claim`/`complete`, `Pic8259::send_eoi` | SYNC-GATE | top-half acknowledge |
| `IdtBuilder::load_lidt`, `IvtBuilder::install_vector_base`, `LocalApic::broadcast_tlb_shootdown` (the final ack wait) | SYNC-GATE | descriptor-table / TLB commit; installation completes before the next instruction can take a vector |
| `IoApic::route_gsi`, `MsiXTable::configure_entry`, `GicV3Controller::enable_spi`, `RiscvPlic::enable_source`, `set_affinity` | ASYNC | MMIO programming + read-back/flush; returns `$handle[Result[$void, InterruptError]]` in the extended signatures of Section 11.4 (the original synchronous `Result` signatures remain valid as the `*_blocking` bootstrap forms used before the scheduler runs) |
| `CustomInterrupt::arm/disarm/trigger_async/unregister`, `CustomInterruptBuilder::build` | ASYNC | vector allocation + controller programming; `trigger_sync` is **SYNC-GATE** (runs the top half inline on the caller, test/simulator only) |
| `SharedIrqChain::attach/detach` | ASYNC | RCU publish of the handler list; `dispatch` itself is the top half (SYNC-GATE context) |
| `SoftIrqDispatcher::raise_softirq`, `ThreadedIrqWorker::wake_from_top_half` | COMPUTE | lock-free enqueue, safe from hard-IRQ |
| `SoftIrqDispatcher::poll_budget`, `ThreadedIrqWorker::spawn_for_vector/quiesce_and_join` | ASYNC | run on the bottom-half worker; `quiesce_and_join` parks until the ring drains |
| `IrqAwaiter::*`, `irq_wait` | ASYNC | Section 10 |
| `IsrErrorBridge::translate_cpu_trap` | SYNC-GATE | capability/ECC trap path: runs on the faulting context's IST stack |
| `IsrErrorBridge::run_trap_guarded`, `isolate_bottom_half`, `emit_dead_letter` | ASYNC (guarded body) / COMPUTE (`emit_dead_letter` enqueue) | |
| `InterruptStormBreaker::record_irq` | COMPUTE | one counter update + comparison in the top half |
| `InterruptSimulator::*` | ASYNC (`fire_vector` awaits the bottom half it triggers) | test harness |

No other operation in this library blocks. In particular nothing here sleeps on a lock inside a top half: `SharedIrqChain` readers use RCU, `SoftIrqDispatcher` is MPSC lock-free, and IRQ-safe allocators are pre-sized pools.

---

# 11. INTERRUPT DOMAINS, FLOW HANDLERS, REMAPPING & ADDITIONAL CONTROLLERS

## 11.1 Domains and flow handlers (Linux `irq_domain` / `irq_chip` model)

Controllers are **hierarchical**: a PCIe device's MSI-X message targets an *MSI domain* that maps to an *interrupt-remapping domain* (VT-d / AMD-Vi / IOMMU IR) that maps to a *vector domain* (x86 LAPIC vector) or on ARM an ITS domain -> GIC LPI; a GPIO expander line maps to a *GPIO domain* parented to the SoC GIC SPI. Hardware IRQ numbers (`hwirq`) are domain-local; the library hands out stable *virtual* IRQ numbers (`virq`).

```vetra
$enum: FlowKind { Level, Edge, FastEoi, PerCpu, Simple, BadIrq }        # handle_level_irq / handle_edge_irq / handle_fasteoi_irq / handle_percpu_irq / handle_simple_irq

$struct: IrqDomainSpec {
    str name;                         # "x86-vector", "ioapic0", "pci-msi-0000:3b:00.0", "gic-its-0", "gpio-bank-2"
    Option[u32] parent_domain;
    u32 hwirq_base;
    u32 hwirq_count;
    FlowKind default_flow;
    bool supports_msi;
    bool supports_affinity;
    bool trigger_configurable;
}

$class: "IrqDomain" {
    $fn:"create"(IrqDomainSpec spec) -> Result[IrqDomain, InterruptError];                              # COMPUTE
    $fn:"map"(u32 hwirq) -> Result[u32, InterruptError];                                    # allocates a virq; ErrVectorCollision-class VectorCollisionError (E8202) if mapped
    $fn:"unmap"(u32 virq) -> $void;
    $fn:"translate"(&$list[u32] firmware_cells) -> Result[(u32, TriggerMode), InterruptError];  # devicetree `interrupts = <GIC_SPI 5 IRQ_TYPE_LEVEL_HIGH>` / ACPI GSI -> (hwirq, trigger)
    $fn:"alloc_hierarchy"(u32 count) -> Result[$list[u32], InterruptError];                 # allocate `count` vectors through every parent domain atomically (rollback on partial failure)
    $fn:"set_flow"(u32 virq, FlowKind flow) -> $void;
}

$class: "IrqDesc" {
    $fn:"virq"() -> u32;
    $fn:"domain"() -> &IrqDomain;
    $fn:"stats"() -> IrqTelemetryStats;
    $fn:"affinity"() -> u64;                                                                       # CPU mask (<= 64 CPUs per word; wider machines use $list[u64])
    $fn:"is_shared"() -> bool;
    $fn:"wake_enabled"() -> bool;                                                                  # armed as a system wake source
    $fn:"enable_wake"(bool on) -> Result[$void, InterruptError];
}
```

Flow handler semantics (the **only** differences between kinds are the order of mask/ack/EOI around the handler):

| FlowKind | Sequence in the top half | Used by |
| :--- | :--- | :--- |
| `Level` | mask + ack -> handler -> unmask (if the handler cleared the source) | legacy PCI INTx, GPIO level lines, PLIC (claim/complete) |
| `Edge` | ack (clear latch) -> handler (re-run if another edge latched during service, `IRQS_PENDING`) | GPIO edge, 8259 edge, IOAPIC edge |
| `FastEoi` | handler -> EOI (no mask/ack; the controller keeps the line active-in-service until EOI) | GICv3 SPI/LPI, x86 LAPIC vectors, MSI |
| `PerCpu` | handler -> EOI, no locking, no affinity migration | timers (PPI 30), IPIs, PMU |
| `Simple` | handler only | demultiplexed child interrupts (GPIO bank children, MFD) |

## 11.2 Additional controllers

```vetra
$class: "X2Apic" {                                # x2APIC-only fast path (MSR interface; mandatory above 255 CPUs)
    $fn:"enable"() -> Result[X2Apic, InterruptError];                                    # IA32_APIC_BASE.EXTD (bit 10) then EN (bit 11); fails ControllerNotInitialized if CPUID.01H:ECX[21]=0
    $fn:"eoi"() -> $void;                                                                # WRMSR 0x80B
    $fn:"send_ipi_logical"(u32 cluster_id, u16 member_mask, u8 vector) -> Result[$void, InterruptError];   # cluster-logical destination: one ICR write reaches up to 16 CPUs
    $fn:"send_self_ipi"(u8 vector) -> $void;                                             # SELF_IPI MSR 0x83F
    $fn:"set_spurious_vector"(u8 vec) -> $void;                                          # SVR MSR 0x80F (APIC software-enable bit 8)
}

$class: "ApicTimer" {
    $fn:"calibrate"() -> $handle[Result[u64, InterruptError]];       # ASYNC: counts APIC ticks against the TSC/HPET/PM-timer over 10 ms; returns Hz (or uses CPUID 0x15/0x16)
    $fn:"supports_tsc_deadline"() -> bool;                                               # CPUID.01H:ECX[24]
    $fn:"arm_deadline"(u8 vector, u64 tsc_deadline) -> Result[$void, InterruptError];    # WRMSR 0x6E0; the write is the commit (0 disarms)
}

$class: "Hpet" {
    $fn:"map"(u64 phys_base) -> Result[Hpet, InterruptError];
    $fn:"enable_legacy_replacement"() -> Result[$void, InterruptError];         # routes comparator 0 -> IRQ0, 1 -> IRQ8
    $fn:"read_counter"() -> u64;
    $fn:"periodic"(u8 comparator, u64 period_ticks, u32 gsi) -> Result[$void, InterruptError];
}

$class: "Pit8254" {
    $fn:"program_oneshot"(u16 divisor) -> $void;                                         # channel 2 gate for TSC calibration only
}

$class: "GicV3Its" {                              # Interrupt Translation Service: MSI -> LPI
    $fn:"init"(u64 its_phys, $buf[u8] cmd_queue_mem) -> Result[GicV3Its, InterruptError];
    $fn:"map_device"(u32 device_id, u16 event_bits) -> $handle[Result[$void, InterruptError]];   # MAPD
    $fn:"map_event"(u32 device_id, u32 event_id, u32 lpi, u16 collection) -> $handle[Result[$void, InterruptError]];   # MAPTI
    $fn:"move_event"(u32 device_id, u32 event_id, u16 new_collection) -> $handle[Result[$void, InterruptError]];       # MOVI (affinity)
    $fn:"sync"() -> $handle[Result[$void, InterruptError]];                    # INVALL / SYNC command completes translation changes (the commit)
}

$class: "GicV2Controller" {                       # legacy 8-CPU GICv2 (GICD/GICC MMIO)
    $fn:"init"(u64 gicd_phys, u64 gicc_phys) -> Result[GicV2Controller, InterruptError];
    $fn:"acknowledge"() -> u32;                                                          # GICC_IAR; ids 1020-1023 are special (1023 = spurious)
    $fn:"end_interrupt"(u32 int_id) -> $void;                                            # GICC_EOIR
    $fn:"send_sgi"(u8 sgi_id, u8 target_list) -> $void;                                  # GICD_SGIR
}

$class: "RiscvImsic" {                            # RISC-V AIA Incoming MSI Controller (per-hart interrupt files)
    $fn:"init"(u64 imsic_base, u32 hart) -> Result[RiscvImsic, InterruptError];
    $fn:"enable_id"(u32 eiid, u8 priority <- 0) -> Result[$void, InterruptError];        # eidelivery/eithreshold/eie CSRs (indirect via siselect/sireg)
    $fn:"claim"() -> u32;                                                                # csrrw stopei: returns (EIID<<16 | priority), 0 = none
    $fn:"msi_address"() -> u64;                                                     # address a device writes the EIID to
}

$class: "RiscvAplic" {                            # AIA Advanced PLIC: wired interrupts -> MSI or direct delivery
    $fn:"init"(u64 aplic_base, u32 num_sources) -> Result[RiscvAplic, InterruptError];
    $fn:"configure_source"(u32 src, TriggerMode trig, u32 target_hart, u32 eiid) -> Result[$void, InterruptError];   # sourcecfg + target (MSI mode)
    $fn:"set_domain_mode"(AplicMode mode) -> Result[$void, InterruptError];   # Direct | Msi
}
$enum: AplicMode { Direct, Msi }

$class: "CortexMSysTick" {
    $fn:"configure"(u32 reload_ticks, bool use_core_clock, bool tickint) -> Result[$void, InterruptError];   # reload is 24-bit (<= 0xFFFFFF)
    $fn:"current_value"() -> u32;
}
```

## 11.3 Interrupt remapping (Intel VT-d IR, AMD-Vi IR, ARM ITS translation)

With a remapping unit enabled, a device's MSI message carries an **index** (the IRTE handle) rather than a raw vector/destination; the IOMMU validates the source ID (BDF) before delivering. This closes the MSI-spoofing attack class: a compromised device cannot inject an arbitrary vector into another CPU.

```vetra
$struct: IrteEntry { u16 source_id; u8 vector; u32 destination_apic_id; bool x2apic_mode; bool irq_remap_enabled; u8 source_validation; }

$class: "InterruptRemapper" {
    $fn:"enable"(u64 irt_phys, u16 entries_log2) -> $handle[Result[InterruptRemapper, InterruptError]];     # ASYNC: programs IRTA + SIRTP, waits for IRTPS via the global status register
    $fn:"alloc_irte"(u16 count) -> Result[u16, InterruptError];                             # contiguous IRTE block (MSI multi-message needs power of two)
    $fn:"set_irte"(u16 index, IrteEntry e) -> $handle[Result[$void, InterruptError]];       # write + IEC (invalidation) + wait descriptor: SYNC-GATE completion
    $fn:"free_irte"(u16 index, u16 count) -> $void;
    $fn:"compose_msi"(u16 index, bool subhandle_valid) -> (u64, u32);                           # (MSI address with Interrupt-Format bit 4, MSI data = subhandle)
}
```

---

# 12. NESTING, PRIORITIES, AFFINITY, IPIs, NMI & SPECIAL VECTORS

## 12.1 Priority and nesting rules

| Architecture | Priority mechanism | Nesting default | Library rule |
| :--- | :--- | :--- | :--- |
| x86-64 | LAPIC TPR/PPR: vector class (`vector >> 4`) is the priority class; CR8 mirrors TPR | `IF` cleared on interrupt-gate entry; **no nesting** unless the handler re-enables (`sti`) | top halves never re-enable; `IrqCriticalSection` raises TPR instead of clearing IF when `prio_mask` is used (lets NMI-class vectors through) |
| AArch64 GICv3 | `ICC_PMR_EL1` (priority mask), `ICC_BPR1_EL1` (group priority), running priority register | PSTATE.I masks on entry; nested only for strictly higher group priority when the handler unmasks | pseudo-NMI = GIC priority `< 0x80` signalled as IRQ with `ALLINT`/`PMR` gating |
| RISC-V | `mie`/`sie` per-class enable; PLIC threshold; AIA IMSIC `eithreshold` | no nesting (`mstatus.MIE` cleared on trap) | PLIC threshold = priority mask; nested handlers require saving `mepc/mstatus` first |
| Cortex-M NVIC | 8-bit priority (only top `NVIC_PRIO_BITS` implemented, typically 3-4), `PRIGROUP` splits preempt/sub-priority, `BASEPRI` mask | **hardware nested**, preemption by strictly lower numeric preempt priority | `ArmNvic::set_priority` takes the full 8-bit value and the library shifts into the implemented bits; priority 0 is highest; BASEPRI critical sections preferred to `PRIMASK` |

Priority convention across the API: **0 = highest, 255 = lowest** (as `CustomInterruptConfig.priority`); the arch layer maps it (x86: `vector class = 15 - prio/16`, allocating the vector from the matching 16-vector band; GICv3: direct; NVIC: shift; PLIC: inverted into `1..7`).

## 12.2 IPIs, TLB shootdown, NMI

```vetra
$enum: IpiKind { Reschedule, CallFunction, CallFunctionSingle, TlbShootdown, StopCpu, CrashDump, Timer, IrqWork, Nmi }

$class: "IpiService" {
    $fn:"send"(u32 target_cpu, IpiKind kind) -> Result[$void, InterruptError];                         # COMPUTE: ICR/GICD_SGIR/MSIP write (posted)
    $fn:"send_mask"(&$list[u32] cpus, IpiKind kind) -> Result[$void, InterruptError];
    $fn:"call_function"(&$list[u32] cpus, $fn() -> $void f, bool wait) -> $handle[Result[$void, InterruptError]];   # ASYNC when wait = true: completes after every target ran `f` (never from hard-IRQ context)
    $fn:"shootdown"(&TlbRange range, &$list[u32] cpus) -> $handle[Result[$void, InterruptError]];     # TLB shootdown; the ack counter reaching zero is the SYNC-GATE (page-table change is not visible-complete before)
}

$struct: TlbRange { u64 start; u64 end; u16 asid_or_pcid; bool global; }

$class: "NmiWatchdog" {
    $fn:"enable"(u64 period_ms <- 10000, NmiSource source <- NmiSource::PerfCounterCycles) -> Result[NmiWatchdog, InterruptError];
    $fn:"touch"() -> $void;                                                                   # per-CPU: called from the scheduler tick; a CPU that does not touch within `period_ms` gets a hard-lockup report
    $fn:"disable"() -> $void;
}
$enum: NmiSource { PerfCounterCycles, Hpet, ArmPmuOverflow, RiscvSbiTimer, ExternalButton }
```

Rules: shootdown IPIs are batched per `mmu_gather`; a CPU receiving a shootdown while interrupts are disabled acknowledges as soon as it re-enables (`TlbShootdown` latency is bounded by the longest `IrqCriticalSection`: hence the 100 us lint `W_IRQ_LONG_CRITICAL` (gap `R2-B2-02`)); NMIs are **never** nested into NMI (hardware blocks NMIs until `IRET`; the library uses the NMI-save-and-restore sequence for `#DB`/`#BP` inside NMI), run only on the IST stack, and may use only the NMI-safe subset (SPSC enqueue, `$atomic` loads/stores, `read_volatile`, `printk`-style lockless ring). `CrashDump` stops all other CPUs and saves register state for the `kdump`-class path.

## 12.3 Affinity and balancing

```vetra
$enum: AffinityPolicy { Fixed, SpreadPerQueue, FollowConsumer, NumaLocal, Balanced }

$struct: IrqAffinity { AffinityPolicy policy; $list[u32] cpus; Option[u32] numa_node; bool managed; }

$class: "IrqAffinityManager" {
    $fn:"apply"(u32 virq, IrqAffinity a) -> $handle[Result[$void, InterruptError]];         # ASYNC: reprograms the controller; moving an interrupt between CPUs uses the "move at next interrupt" protocol (x86: move cleanup vector; GIC: ITS MOVI / GICD_IROUTER)
    $fn:"spread_msix"(&MsiXTable t, u16 queues, u32 numa_node) -> $handle[Result[$list[u32], InterruptError]];    # one vector per CPU/queue, siblings (SMT) share a vector when queues < CPUs (managed affinity)
    $fn:"isolate_cpus"(&$list[u32] cpus) -> Result[$void, InterruptError];                   # removes CPUs from every `Balanced` set (isolcpus/irqaffinity=, real-time)
}
```

*Managed* affinity (`managed: true`, Linux `IRQD_AFFINITY_MANAGED`) pins queue vectors to their CPU group; the kernel shuts the vector down when its whole CPU group goes offline and requires the driver to drain that queue first (CPU hotplug ordering: drain -> offline -> shutdown vector).

## 12.4 Race-free idle and wake sequences

- x86: `sti; hlt` -- the one-instruction interrupt shadow after `STI` guarantees an interrupt cannot arrive between enabling and halting; `mwait` with a monitored cache line for polling-free wake; `cpu_halt_until_irq` selects `HLT`/`MWAIT` by `CPUID.05H`.
- AArch64: `msr daifclr, #2; wfi` (the pending interrupt completes `WFI` immediately even when taken before it executes -- the event register / pending state is architecturally defined); `wfe` + `sev` for spinlock-style waits.
- RISC-V: `wfi` may return spuriously (hint instruction); callers re-check their condition in a loop; `csrs mstatus, MIE` precedes it.
- Cortex-M: `wfi` with `SEVONPEND`; use `BASEPRI` rather than `PRIMASK` for critical sections that must not delay the highest-priority interrupts; tail-chaining (6 cycles) and late-arrival preemption mean back-to-back interrupts do not unstack in between.

---

# 13. ARCHITECTURE ENTRY/EXIT REFERENCE

## 13.1 x86-64 entry

| Vector(s) | Mnemonic | Class | Error code pushed? | Notes |
| :-- | :-- | :-- | :-: | :-- |
| 0 | `#DE` | Fault | no | divide by zero / quotient overflow |
| 1 | `#DB` | Fault/Trap | no | hardware breakpoints (`DR0..3`), single-step; `DR6` status |
| 2 | NMI | Interrupt | no | IST1; blocks further NMIs until `IRETQ` |
| 3 / 4 / 5 | `#BP` / `#OF` / `#BR` | Trap / Trap / Fault | no | `INT3`, `INTO`, `BOUND` (invalid in 64-bit mode: `#UD`) |
| 6 / 7 | `#UD` / `#NM` | Fault | no | invalid opcode / device-not-available (lazy FPU, CR0.TS) |
| 8 | `#DF` | Abort | yes (0) | IST2 mandatory |
| 10 / 11 / 12 / 13 | `#TS`/`#NP`/`#SS`/`#GP` | Fault | yes | selector index or 0 |
| 14 | `#PF` | Fault | yes (P, W/R, U/S, RSVD, I/D, PK, SS, SGX bits) | CR2 = faulting linear address |
| 16 | `#MF` | Fault | no | x87 FP error |
| 17 | `#AC` | Fault | yes (0) | CPL3 + EFLAGS.AC + CR0.AM, or split-lock detection |
| 18 | `#MC` | Abort | no | IST3; `IA32_MCG_STATUS`, banks `IA32_MCi_STATUS` |
| 19 | `#XM` | Fault | no | SIMD FP exception (MXCSR) |
| 20 | `#VE` | Fault | no | EPT violation convertible (TDX/VMX) |
| 21 | `#CP` | Fault | yes | CET (shadow stack / IBT) |
| 28 / 29 / 30 | `#HV` / `#VC` / `#SX` | Fault | `#VC`,`#SX` yes | SEV-ES/SNP VMM communication, security |

Entry sequence (64-bit): hardware pushes `SS, RSP, RFLAGS, CS, RIP [, error code]` onto the target stack (kernel stack from `TSS.RSP0`, or the IST slot when the gate's IST index is non-zero); a handler entered from CPL3 executes `swapgs` first (`GS.base` <- kernel per-CPU base) and, with KPTI enabled, switches `CR3` to the kernel page table before touching kernel data; exit reverses it (`swapgs`, CR3 switch, `iretq`/`sysretq`). With FRED (Flexible Return and Event Delivery, Intel 2024+), the 64-bit `ERETU`/`ERETS` and event-delivery frames replace IDT/`iretq`; `IdtBuilder` is then replaced by `FredConfig` (stack levels instead of IST); the library selects FRED automatically when `CPUID.7.1:EAX[17]` is set.

## 13.2 AArch64 entry

`VBAR_ELx` points to a 2 KiB-aligned table of 16 slots of 128 bytes: {Current EL with SP_EL0, Current EL with SP_ELx, Lower EL AArch64, Lower EL AArch32} x {Synchronous, IRQ, FIQ, SError}. On entry hardware saves `ELR_ELx`, `SPSR_ELx`, writes `ESR_ELx` (EC in bits 31:26, IL, ISS) and `FAR_ELx`; PSTATE.DAIF is masked.

| ESR_ELx.EC | Meaning | Mapped to |
| :-: | :-- | :-- |
| `0x00` | Unknown reason | `HardwareFault(IllegalInstruction)` |
| `0x01` | Trapped WFI/WFE | hypervisor path |
| `0x15` | SVC (AArch64) | syscall gate |
| `0x16` / `0x17` | HVC / SMC | hypervisor / secure monitor call |
| `0x18` | Trapped MSR/MRS/system instruction | emulation or `IllegalInstruction` |
| `0x20` / `0x21` | Instruction abort, lower / same EL | `SegFault` (fault address in `FAR`) |
| `0x22` / `0x26` | PC / SP alignment fault | `BusAlignment` |
| `0x24` / `0x25` | Data abort, lower / same EL | `SegFault`; ISS.DFSC gives translation/permission/alignment/external-abort class |
| `0x2C` | Trapped FP exception | `FloatingPoint` |
| `0x2F` | SError | `NonMaskableFault` / RAS (`E8208`), handled with ESB/`DISR_EL1` |
| `0x30`/`0x31`, `0x32`/`0x33`, `0x34`/`0x35`, `0x3C` | Breakpoint, software step, watchpoint, `BRK` | debugger trap |

IRQ/FIQ read the interrupt id with `ICC_IAR1_EL1` (ids 1020-1023 special; 1023 = spurious) and finish with `ICC_EOIR1_EL1` (EOImode 0) or EOIR + `ICC_DIR_EL1` (EOImode 1, used by hypervisors to split priority drop from deactivation). Pseudo-NMI uses GIC priorities and `ALLINT` (FEAT_NMI).

## 13.3 RISC-V and Cortex-M

RISC-V: `mtvec`/`stvec` hold base + mode (direct or vectored: vectored sends interrupts to `base + 4*cause`; exceptions always to base); `mcause` MSB distinguishes interrupt (1) from exception (0); `mepc` saved PC, `mtval` fault address/instruction bits, `mscratch`/`sscratch` hold the kernel stack pointer swap slot; delegation via `mideleg`/`medeleg`; `mret`/`sret` return. Cortex-M: hardware stacks `R0-R3, R12, LR, PC, xPSR` (8 words, plus 18 FP words when the FPU lazy-stacking context is active) and loads `LR` with an `EXC_RETURN` pattern (`0xFFFFFFF1/9/D`, bit 4 = no FP frame); 12-cycle interrupt latency (zero-wait memory), tail-chaining 6 cycles, late arrival; `VTOR` relocates the table (alignment = next power of two >= table size, minimum 128 bytes).

---

# 14. EXTENDED ERROR MODEL (`InterruptExtError`, `E8240..E8269`) & LATENCY MEASUREMENT

The legacy struct-style `InterruptError` set `E8201..E8218` (Section 7.2) is frozen (reserved legacy set); `E8219..E8229` stay free and `E8230..E8239` are reserved for async-plan names (error-handling registry). New diagnostics introduced by this revision use a typed enum in the slice `E8240..E8269`:

```vetra
$struct: IrqOverflowInfo { u32 vector_id; u64 lost_events; }

@error_band("E8240..E8269")
$enum: InterruptExtError {
    ErrIrqRingOverflow(IrqOverflowInfo)  <- 8240, # payload struct: (vector_id, events lost since last read)
    ErrIrqDomainMissing(str)             <- 8241, # translate(): no domain claims the firmware cells
    ErrIrqHierarchyAllocFailed(u32)      <- 8242, # alloc_hierarchy rolled back; carries the failing parent domain id
    ErrIrteExhausted                     <- 8243, # interrupt-remapping table full
    ErrRemapNotSupported                 <- 8244, # no VT-d/AMD-Vi IR / ITS
    ErrIpiTargetOffline(u32)             <- 8245,
    ErrIpiTimeout(u32)                   <- 8246, # call_function wait=true: CPU did not ack within 10 ms
    ErrShootdownTimeout(u32)             <- 8247,
    ErrNmiWatchdogUnsupported            <- 8248,
    ErrHardLockupDetected(u32)           <- 8249, # NmiWatchdog: cpu id
    ErrAffinityManagedViolation(u32)     <- 8250, # attempt to move a managed vector
    ErrFredUnsupported                   <- 8251,
    ErrTimerCalibrationFailed            <- 8252, # APIC/HPET/TSC cross-check outside 5%
    ErrLostInterruptSuspected(u32)       <- 8253, # sequence gap with no ring overflow (hardware edge loss)
    ErrFlowKindMismatch(u32)             <- 8254, # level handler registered on an edge-only line
    ErrEoiModeConflict                   <- 8255, # GIC EOImode changed after enable
    ErrPriorityOutOfRange(u8)            <- 8256,
    ErrCriticalSectionTooLong(u64)       <- 8257, # IrqCriticalSection exceeded the lint budget (ns)
    ErrWakeSourceUnsupported(u32)        <- 8258,
    ErrSimulatorMisuse(str)              <- 8259
}
```

Ten codes `8260..8269` remain free for the library. `ErrIrqRingOverflow` is surfaced lazily (the top half only counts; the consumer sees it on the next `next()`), never raised in interrupt context.

## 14.1 Latency measurement and real-time guidance

```vetra
$struct: IrqLatencySample { u32 vector_id; u64 asserted_tsc; u64 top_half_entry_tsc; u64 ack_done_tsc; u64 bottom_half_start_tsc; u64 bottom_half_done_tsc; }

$class: "IrqLatencyProbe" {
    $fn:"enable"(u32 vector_id, u32 samples) -> Result[IrqLatencyProbe, InterruptError];                 # per-vector ring of samples, written from the top half with `rdtsc`/`CNTVCT_EL0`
    $fn:"histogram"(u32 bucket_ns, u32 buckets) -> $list[u64];                                    # HDR-style log/linear buckets
    $fn:"percentile"(f64 p) -> u64;                                                              # ns
    $fn:"worst_case"() -> IrqLatencySample;
}
```

"Asserted" time for device-originated interrupts is the device's timestamp register when it has one (e.g. NIC hardware timestamping), else the first observable (top-half entry). Targets on a tuned x86-64 server core (isolated CPU, `nohz_full`, SMI-free): top-half entry p99 <= 5 us (hardware + `IST`/swapgs), end-to-end to routine resume p99 <= 30 us; bare-metal Cortex-M: 12 cycles + handler. Real-time checklist: isolate CPUs (`isolate_cpus`), pin the vector (`Fixed`), disable C-states deeper than C1 on the isolated cores, lock bottom-half routines to the same core, threaded-IRQ priority above all non-RT routines, avoid SMIs (BIOS), keep `IrqCriticalSection` bodies < 100 us (lint `W_IRQ_LONG_CRITICAL`, id pending the engine lint registry, gap `R2-B2-02`).

---

# 15. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `InterruptDisableGuard` | no | no | RAII per-CPU RFLAGS/DAIF/mstatus guard (`!Send`) | `O(1)` (`cli`/`sti`, `msr daifset`) |
| `IdtBuilder` / `IvtBuilder` | yes | no | Owns descriptor table until `install()` | `O(1)` per gate entry (`256` max) |
| `LocalApic` / `GicV3Controller` | yes | yes (per-CPU MMIO/MSR) | Platform interrupt controller handle | `O(1)` EOI / IPI send |
| `SharedIrqChain` | yes | yes (RCU / ISR spinlock) | Owns ordered handler list | `O(H)` where `H` = shared handlers |
| `SoftIrqDispatcher` / `ThreadedIrqWorker` | yes | yes (lock-free MPSC ring) | Owns bottom-half `$routine` queue | `O(1)` enqueue/dequeue |
| `CustomInterrupt` | yes | yes | Owns allocated dynamic vector slot | `O(1)` arm/mask/trigger |
| `IrqAwaiter` | yes | no (single consumer) | Owns the per-vector SPSC ring | `O(1)` per event; `O(k)` `next_batch` |
| `IrqDomain` / `InterruptRemapper` | yes | yes (internally locked; RCU readers) | Owns hwirq<->virq map / IRTE table | `O(1)` map/translate (radix tree), `O(1)` IRTE write + invalidation wait |
| `IpiService` | yes | yes | Stateless over per-CPU mailboxes | `O(C)` mask send, `O(C)` shootdown ack |
| `IrqAffinityManager` | yes | no | Owns affinity masks | `O(C)` per reprogram |
| `IrqLatencyProbe` | yes | no (single-producer top half) | Owns sample ring | `O(1)` record, `O(S)` histogram |

Memory ownership: `InterruptFrame` is borrowed (`const &`) directly from the hardware exception stack and must never escape the ISR; `IrqEventPayload` is moved by value into the bottom-half ring without heap allocation.

---

# 16. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C (Linux Kernel / OSDev) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Critical section guard | `local_irq_save` / `restore` | RAII lock guard | none | `x86_64::instructions::interrupts::without_interrupts` | none | `InterruptDisableGuard` |
| IDT / IVT / GIC / PLIC | `idt_table` / `gic_chip` | none in STL | none | `x86_64::idt` / `cortex-m` / `riscv` | none | `IdtBuilder`, `GicV3Controller`, `RiscvPlic`, `ArmNvic` |
| Top/bottom-half IRQ | `request_threaded_irq` / `tasklet` | none | `signal` (user space) | `embassy` / RTIC | none | `CustomInterruptBuilder`, `ThreadedIrqWorker` |
| Trap-to-error bridge | `ex_table` / `copy_from_user` | SEH (`__try`) | `faulthandler` | custom panic/trap | JVM implicit null/NPE | `IsrErrorBridge::run_trap_guarded` |
| Interrupt as awaitable | `wait_for_completion` / `eventfd` + `epoll` | `std::promise` set from a handler (unsafe) | `signal.signal` + `asyncio` (signals only) | `embassy` `Signal`/`AtomicWaker` | none | `IrqAwaiter`, `irq_wait` |
| IRQ domains / flow handlers | `irq_domain`, `irq_chip`, `handle_*_irq` | none | none | `irq-domain` in Rust-for-Linux (partial) | none | `IrqDomain`, `FlowKind` |
| Interrupt remapping | `intel_irq_remap`, `amd_iommu_irq` | none | none | none | none | `InterruptRemapper` |
| IPI / TLB shootdown | `smp_call_function`, `flush_tlb_*` | none | none | `x86_64` crate `flush` (local only) | none | `IpiService` |
| NMI watchdog | `watchdog_hardlockup` | none | none | none | none | `NmiWatchdog` |
| Affinity | `irq_set_affinity`, `irqbalance` | none | `os.sched_setaffinity` (threads) | none | none | `IrqAffinityManager` |
| Latency tracing | `cyclictest`, `ftrace irqsoff` | none | none | none | none | `IrqLatencyProbe` |
| Not provided | -- | `<csignal>` async-signal handlers as an interrupt model (POSIX signals are in `std-process-library.md`) | the GIL-bound `signal` handler deferral | -- | JVM safepoints | -- |

Migration notes: `request_irq(irq, handler, IRQF_SHARED, name, dev)` -> `SharedIrqChain::attach_handler`; `request_threaded_irq(irq, top, bottom, ...)` -> `CustomInterruptBuilder::top_half(..).bottom_half(..)`; `disable_irq_nosync` -> `mask_irq`; `synchronize_irq` -> `IrqAwaiter::close`; `local_irq_save/restore` -> `InterruptDisableGuard`; `irq_set_affinity_hint` -> `IrqAffinityManager::apply`; `smp_call_function_many(cpus, f, wait)` -> `IpiService::call_function`; Zephyr `IRQ_CONNECT`/`irq_enable` -> `CustomInterruptBuilder` + `arm`; FreeRTOS `portYIELD_FROM_ISR` -> `IrqReturn::WakeBottomHalf`; CMSIS `NVIC_SetPriority` -> `ArmNvic::set_priority`.

---

# 17. PERFORMANCE & PLATFORM NOTES

- **Top-Half Budget**: Top-half handlers (`$@ IrqNoAllocGuard`) must execute in `< 1 µs` with zero heap allocation and zero sleeping locks; defer heavy work to `ThreadedIrqWorker` or `SoftIrqDispatcher`.
- **APIC / GIC EOI**: x2APIC MSR EOI (`WRMSR 0x80B`) takes ~10–20 ns vs. ~100+ ns for xAPIC MMIO; GICv3 `ICC_EOIR1_EL1` system-register EOI is similarly single-cycle.
- **MMIO/EOI cost model**: EOI to xAPIC via MMIO is a posted write but an uncached store (~100 ns); x2APIC `WRMSR` is serialising only against earlier MSR writes; GICv3 EOI/IAR are system registers (single digit cycles); PLIC claim/complete are MMIO (device-latency). Avoid back-to-back EOIs with unrelated MMIO reads (a read forces the posted write out).
- **Vector budget**: x86 has 256 vectors minus 32 exceptions minus system vectors: ~200 usable, hence MSI-X + remapping + managed affinity so that a 64-queue NIC does not exhaust a CPU's vector space (vectors are per-CPU in the vector domain since Linux 4.x); GICv3 LPIs scale to 2^16+ ids via the ITS.
- **Storm math**: a 100 GbE NIC at 14.88 Mpps/direction at 64 B frames would raise ~15 M interrupts/s without coalescing; `coalesce_budget` (NAPI weight 64) + adaptive moderation (`rx-usecs`) bring this to <= 20 k/s per queue.
- **Interrupt Coalescing & Storm Breaker**: Use `coalesce_budget` + `storm_limit_hz` on high-rate NVMe/NIC MSI-X vectors to prevent livelock under 100G+ packet bursts.

---

# 18. TESTING & BENCHMARK GUIDANCE

- Use `InterruptSimulator` + `VirtualIrqLine` in unit tests to inject synthetic vectors, test `SharedIrqChain` ordering, and trigger `InterruptStormBreaker` cooldown transitions without hardware.
- Verify `$@ IrqNoAllocGuard` compile-time rejection by adding a negative test that attempts heap allocation inside a top-half handler.
- Benchmark top-half latency (p50/p99 cycles) and `SoftIrqDispatcher` wake-to-run latency under QEMU/KVM and bare-metal targets.
- Mandatory matrix: (1) ring overflow keeps acknowledging and counts `lost_events`; (2) level line is masked until the bottom half clears the source (no storm); (3) `alloc_hierarchy` rollback leaves no allocated parent vector; (4) `shootdown` completes only after all targets acked and a target with IF=0 delays but never loses the ack; (5) managed affinity refuses `apply` (`ErrAffinityManagedViolation`); (6) `IrqAwaiter::next` after `close` returns `Err`; (7) nested-priority behaviour per architecture (Section 12.1) in the simulator; (8) NMI inside NMI-unsafe code path is rejected by the lint.

```vetra
$test: "interrupts_awaiter_ring_overflow_counts_and_resumes" {
    $var: InterruptSimulator sim <- InterruptSimulator::new();
    $var: IrqAwaiter aw <- IrqAwaiter::for_vector(0x41u32, 4u32)?;
    sim.inject_storm(0x41u32, 10u32)?;                      # 10 events into a 4-slot ring
    $var: IrqCompletion first <- await aw.next()?;
    assert_eq(first.sequence, 0u64);
    assert_eq(aw.lost_events(), 6u64);                       # top half dropped 6 and still ACKed
    $var: $list[IrqCompletion] rest <- await aw.next_batch(8u32)?;
    assert_eq(rest.len(), 3u32);
}

$test: "interrupts_level_line_masked_until_serviced" {
    $var: InterruptSimulator sim <- InterruptSimulator::new();
    $var: CustomInterrupt irq <- CustomInterruptBuilder::new("lvl").allocate_dynamic_vector().trigger(TriggerMode::LevelHigh)
        .top_half($lambda(const &InterruptFrame f): IrqReturn::WakeBottomHalf).build()?;
    await irq.arm()?;
    sim.bind(&irq);
    sim.fire_vector(irq.vector_id)?;
    assert_true(sim.is_masked(irq.vector_id));              # masked after the top half
    sim.complete_bottom_half(irq.vector_id);
    assert_true(!sim.is_masked(irq.vector_id));
}

$bench: "interrupts_top_half_enqueue" {
    $var: IrqAwaiter aw <- IrqAwaiter::for_vector(0x42u32, 1024u32).unwrap();
    bench_iter($lambda: aw.simulate_top_half(IrqEventPayload { vector_id: 0x42u32, timestamp_ns: 0u64, device_status_word: 1u64, user_ctx_ptr: 0u64 }));   # target < 40 ns
}
```

---

# 19. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`. The authoritative manifest is Section 9.1 (updated in this revision to include every new symbol); nothing is exported twice.

> **PENDING CONVENTION (R2-G1-09)**: `$@ InterruptHandler(...)`, `$@ CustomInterrupt(...)`, `$@ IrqCriticalSection`, `$@ IrqNoAllocGuard` are written with a space after `$@` in the original text; the conventions define `$@Name` without a space. Spelling normalised in new text; original lines retained. Rust `#[interrupt]` (cortex-m-rt) / `#[entry]`, C `__attribute__((interrupt))`, C++ `[[gnu::interrupt]]`, Java none, Python none. The lint id `W_IRQ_LONG_CRITICAL` is pending the engine lint registry (R2-B2-02).

## Container adapters

Records of this module that cross a process, node or storage boundary are encoded as unified value container values (`docs/conventions/unified-value-container-format.md`, section 15): one sequential struct per record, never an in memory dump. Part `container` of the module; statuses are the `ERR_VALUE_CONTAINER_*` band; seal and encrypt with the crypto facing `seal_value` and `encrypt_value` of `std/crypto/secure_transport` before transfer.

| Functions | Record | Layout |
| :--- | :--- | :--- |
| `interrupts_container_irq_event_encode` / `_decode` | record `irq_event` | schema text `irq_event`, version 1, then the fields in parameter order |
