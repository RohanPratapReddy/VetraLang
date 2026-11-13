# INTERRUPTS, PROGRAMMABLE CONTROLLERS, BUILDABLE IRQs & ERROR-TRAP BRIDGE ($std::interrupts)

- **NOTE**: This specification defines the complete, exhaustive, end-to-end **Interrupts & Customizable IRQ Standard Library** (`$std::interrupts`, aliased as `$std::irq`, registered natively in Vetra's **`$default`** standard library prelude). It unifies CPU architectural exceptions, Non-Maskable Interrupts (`NMI`), external hardware IRQs & MSI-X vectors, multi-architecture interrupt controllers (`IDT`, `8259 PIC`, `x2APIC`, `IOAPIC`, ARM `GICv3`, Cortex-M `NVIC`, RISC-V `CLINT`/`PLIC`), top-half `$noexcept` ISRs with lock-free bottom-half deferral onto `$routine` / `$micro_routine` / `$nano_routine` workqueues, **buildable & customizable user/virtual/timer interrupts (`CustomInterruptBuilder` + `$@` decorators + `InterruptSimulator`)**, and **bidirectional fault integration with [`$std::errors`](../core/std-errors-and-exceptions-library.md) & [`$std::except`](../core/std-exceptions-library.md)**.
- **NOTE**: Reuses `$std::driver::irq::IsrVector` ([`std-driver-library.md`](std-driver-library.md)), `$std::errors::traps::HardwareFault` / `SignalKind` / `CircuitBreaker` / `SupervisionPolicy` ([`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md)), and `$std::kernel::cap::Capability` ([`std-kernel-library.md`](std-kernel-library.md)) without redefining them.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Semicolons (`;`) are optional at balanced end-of-line (`EOL`) boundaries across Compiler, Interpreter, and Debugger, with trailing `;` shown as Best Practice.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT (`$std::interrupts`)

```text
+----------------------------------------------------------------------------------------------------------+
|  $std::interrupts ($default Scope -> Hard ISR $vmem.$tier1_sram/$tier0_cache + $tc Workqueue + $errors)  |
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
| **`$std::interrupts::core`**        | `InterruptKind`, `TriggerMode`, `PrivilegeRing`, `InterruptFrame`, `InterruptContext`, `InterruptDisableGuard`, `IrqReturn`, `IsrSafetyTier`                  | CPU Control Regs / `$vmem.$tier1_sram`   |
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
| **Concurrency, Memory, I/O & Time**         | [`std-routines-library.md`](../core/std-routines-library.md), [`std-concurrency-library.md`](../core/std-concurrency-library.md), [`std-sync-library.md`](../core/std-sync-library.md), [`std-mem-library.md`](../core/std-mem-library.md), [`std-io-library.md`](../core/std-io-library.md), [`std-process-library.md`](std-process-library.md), [`std-time-library.md`](../core/std-time-library.md), [`std-net-library.md`](../net/std-net-library.md)                                               | `$routine` bottom-half workers (`ThreadedIrqWorker`), `InterruptDisableGuard`, SPSC `$tier1_sram` zero-heap ISR safety (`E8210`), `io_uring` CQE / `EINTR`, `RDTSC`/`CNTVCT_EL0` timers, NIC MSI-X + NAPI budget |
| **Errors, Decorators, C & DevTools**        | [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md), [`std-exceptions-library.md`](../core/std-exceptions-library.md), [`std-decorators-library.md`](../core/std-decorators-library.md), [`std-clib-library.md`](../core/std-clib-library.md), [`std-devtools-firmware-library.md`](../devtools/std-devtools-firmware-library.md), [`std-devtools-sysdev-library.md`](../devtools/std-devtools-sysdev-library.md), [`imports-and-exports.md`](../../conventions/imports-and-exports.md) | `E8201..E8218`, `HardwareFault` / `Exception`, `$@ CustomInterrupt`, `<csignal>` `c_raise`, Lockdep/QEMU HIL `InterruptSimulator`, `$default` registration                                                       |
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
    $field: $arr[u64, 16]: gp_regs;     # Preserved caller GPR snapshot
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
    $fn:"drop"(&mut InterruptDisableGuard self) -> void;
}

$fn:"cpu_interrupts_enable"() -> void;
$fn:"cpu_interrupts_disable"() -> void;
$fn:"cpu_halt_until_irq"() -> void;               # STI + HLT / WFI / WFE race-free idle wait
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
@error_band("E13790..E13859", discr: "external")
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
@error_band("E13860..E13899", discr: "external")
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
    $fn:"set_gate"(IdtGateConfig cfg) -> Result[void, InterruptError];
    $fn:"set_trap_gate"(u16 vec, u64 fn_addr, u8 ist <- 0) -> Result[void, InterruptError];
    $fn:"set_user_gate"(u16 vec, u64 fn_addr) -> Result[void, InterruptError];
    $fn:"bind_ist_stack"(u8 ist_slot, u64 stack_top_addr, u64 stack_bytes) -> Result[void, InterruptError];
    $fn:"load_lidt"() -> Result[void, InterruptError];
    $fn:"verify_wx_guards"() -> Result[void, InterruptError];
}

$class: "IvtBuilder" {                  # Arch-neutral ARM64 VBAR_EL1 / RISC-V mtvec/stvec / NVIC VTOR builder
    $field: ArchTarget arch;
    $field: u64 table_base_phys;

    $fn:"new"(ArchTarget arch, u64 aligned_base_phys) -> Result[IvtBuilder, InterruptError];
    $fn:"register_slot"(u32 slot, u64 handler_addr, u8 priority <- 0x80) -> Result[void, InterruptError];
    $fn:"install_vector_base"() -> Result[void, InterruptError];
}

# Hardware Controller Abstractions
$interface: IrqControllerChip {
    $fn:"init"() -> Result[void, InterruptError];
    $fn:"mask_irq"(u32 irq_id) -> Result[void, InterruptError];
    $fn:"unmask_irq"(u32 irq_id) -> Result[void, InterruptError];
    $fn:"set_priority"(u32 irq_id, u8 priority) -> Result[void, InterruptError];
    $fn:"set_affinity"(u32 irq_id, u32 target_cpu_mask) -> Result[void, InterruptError];
    $fn:"send_eoi"(u32 vector_id) -> void;
    $fn:"spurious_count"() -> u64;
}

$class: "Pic8259" {                     # Dual cascaded legacy PC 8259A PIC (remaps 0x20..0x2F, mask-all helper)
    $fn:"remap"(u8 master_offset <- 0x20, u8 slave_offset <- 0x28) -> Result[Pic8259, InterruptError];
    $fn:"disable_all_for_apic"() -> void;
    $fn:"send_eoi"(u8 irq_line) -> void;
}

$class: "LocalApic" {                   # xAPIC (MMIO) / x2APIC (MSR 0x800+) per-core controller
    $field: bool x2apic_enabled;
    $field: u32 apic_id;

    $fn:"init"(bool prefer_x2apic <- true) -> Result[LocalApic, InterruptError];
    $fn:"eoi"() -> void;
    $fn:"set_tpr"(u8 task_priority) -> void;
    $fn:"start_oneshot_timer"(u8 vector, u64 ticks, u32 divide_cfg <- 0x03) -> Result[void, InterruptError];
    $fn:"start_tsc_deadline_timer"(u8 vector, u64 target_tsc) -> Result[void, InterruptError];
    $fn:"send_ipi"(u32 dest_apic_id, u8 vector, bool self_include <- false) -> Result[void, InterruptError];
    $fn:"broadcast_nmi_excluding_self"() -> Result[void, InterruptError];
    $fn:"broadcast_tlb_shootdown"(u64 vaddr, u64 pages) -> Result[void, InterruptError];
}

$class: "IoApic" {                      # System-wide external GSI routing (MMIO IOREGSEL / IOWIN)
    $fn:"map_mmio"(u64 phys_addr, u32 gsi_base) -> Result[IoApic, InterruptError];
    $fn:"route_gsi"(u32 gsi, u8 dest_vector, u32 dest_lapic_id, TriggerMode trig, Polarity pol) -> Result[void, InterruptError];
    $fn:"mask_gsi"(u32 gsi) -> void;
    $fn:"unmask_gsi"(u32 gsi) -> void;
}

$class: "MsiXTable" {                   # PCIe Device MSI-X vector allocator & per-queue affinity
    $fn:"attach_pci_cap"(u64 bar_mmio_base, u16 vector_count) -> Result[MsiXTable, InterruptError];
    $fn:"configure_entry"(u16 entry_idx, u8 cpu_vector, u32 target_lapic_id) -> Result[void, InterruptError];
    $fn:"mask_entry"(u16 entry_idx) -> void;
    $fn:"unmask_entry"(u16 entry_idx) -> void;
}

$class: "GicV3Controller" {             # ARM64 GICv3 Distributor (GICD), Redistributor (GICR), ITS
    $fn:"init"(u64 gicd_phys, u64 gicr_phys, Option<u64> its_phys <- None) -> Result[GicV3Controller, InterruptError];
    $fn:"enable_spi"(u32 spi_id, u8 priority, TriggerMode trig, u64 affinity_mpidr) -> Result[void, InterruptError];
    $fn:"acknowledge_iar1"() -> u32;
    $fn:"end_interrupt_eoir1"(u32 int_id) -> void;
    $fn:"send_sgi"(u8 sgi_id, u64 target_list_mask) -> Result[void, InterruptError];
}

$class: "RiscvPlic" {                   # RISC-V Platform-Level Interrupt Controller
    $fn:"init"(u64 plic_mmio_base, u32 hart_context) -> Result[RiscvPlic, InterruptError];
    $fn:"set_threshold"(u8 thresh) -> void;
    $fn:"enable_source"(u32 src_id, u8 priority) -> Result[void, InterruptError];
    $fn:"claim"() -> u32;
    $fn:"complete"(u32 src_id) -> void;
}

$class: "RiscvClint" {                  # RISC-V Core-Local Interruptor (MSIP software IPI & MTIMEcmp timer)
    $fn:"init"(u64 clint_base) -> Result[RiscvClint, InterruptError];
    $fn:"set_timer_cmp"(u32 hart_id, u64 mtime_deadline) -> void;
    $fn:"raise_ipi"(u32 hart_id) -> void;
    $fn:"clear_ipi"(u32 hart_id) -> void;
}

$class: "ArmNvic" {                     # Cortex-M Nested Vectored Interrupt Controller (bit-priority grouping)
    $fn:"enable_irq"(u16 irq_num) -> Result[void, InterruptError];
    $fn:"disable_irq"(u16 irq_num) -> Result[void, InterruptError];
    $fn:"set_pending"(u16 irq_num) -> void;
    $fn:"clear_pending"(u16 irq_num) -> void;
    $fn:"set_priority"(u16 irq_num, u8 prio) -> Result[void, InterruptError];
    $fn:"trigger_pendsv"() -> void;
}
```

---

# 5. TOP-HALF / BOTTOM-HALF DISPATCH, SOFTIRQS & COALESCING (`$std::interrupts::dispatch`)

Hardware IRQs obey Vetra's strict two-phase interrupt latency contract:

1. **Top-Half ISR (`HardIsrNoAlloc`)**: Runs `$noexcept` with interrupts masked on the fast core path, executes in `< 1 us` on `$vmem.$tier1_sram` / registers, acknowledges the controller (`EOI`), and pushes an event descriptor into a lock-free SPSC ring (never allocates on DRAM heap or acquires blocking locks).
2. **Bottom-Half Workqueue (`ThreadedProcess` / `SoftIrqAtomic`)**: Wakes `$routine` / `$micro_routine` / `$nano_routine` workers governed by `$tc` (`$worker_pool`) to run heavy parsing, DMA draining, or recoverable `$try`/`$catch` error handling—plus NAPI-style poll budgeting (`coalesce_budget`) to prevent IRQ livelock at line rate.

```vetra
$struct: IrqEventPayload {
    $field: u32 vector_id;
    $field: u64 timestamp_ns;
    $field: u64 device_status_word;
    $field: u64 user_ctx_ptr;
}

$struct: IrqTelemetryStats {
    $field: atomic u64 raised_count;
    $field: atomic u64 handled_count;
    $field: atomic u64 spurious_count;
    $field: atomic u64 storm_throttled_count;
    $field: atomic u64 bottom_half_enqueued;
    $field: atomic u64 error_fault_count;
    $field: atomic u64 max_isr_latency_ns;
    $field: atomic u64 last_isr_latency_ns;
}

$class: "SharedIrqChain" {              # Chained fan-out for level-triggered shared PCI/platform IRQs
    $field: u32 vector_num;
    $fn:"attach_handler"(str tag, u8 order, fn(const &InterruptFrame) -> IrqReturn handler) -> Result[u32, InterruptError];
    $fn:"detach_handler"(u32 slot_id) -> Result[void, InterruptError];
    $fn:"dispatch"(const &InterruptFrame frame) -> IrqReturn;
}

$class: "SoftIrqDispatcher" {           # Deferred Software Interrupt vectors + NAPI budget coalescing
    $fn:"new"(u32 queue_capacity <- 4096) -> Result[SoftIrqDispatcher, InterruptError];
    $fn:"raise_softirq"(u32 soft_vec, IrqEventPayload payload) -> Result[void, InterruptError];
    $fn:"poll_budget"(u32 max_budget_items) -> u32;
    $fn:"pending_depth"() -> u32;
}

$class: "ThreadedIrqWorker" {           # Binds hardware top-half SPSC ring to a Vetra $routine worker
    $fn:"spawn_for_vector"(u32 vector_id, u32 ring_cap, fn(IrqEventPayload) -> Result[void, AnyError] worker_fn) -> Result[ThreadedIrqWorker, InterruptError];
    $fn:"wake_from_top_half"(IrqEventPayload payload) -> bool;
    $fn:"quiesce_and_join"() -> Result[void, InterruptError];
}
```

---

# 6. BUILDABLE & CUSTOMIZABLE INTERRUPTS (`$std::interrupts::custom`)

Applications, device drivers, kernel subsystems, hypervisors, real-time DSP pipelines, and automated tests can **build, compose, prioritize, chain hooks onto, trigger, and simulate custom interrupts** directly via fluent builders or `$@` decorators:

## 1. Fluent `CustomInterruptBuilder`, `SoftInterrupt`, `VirtualIrqLine` & `TimerInterrupt`

```vetra
$struct: CustomInterruptConfig {
    $field: string       name;
    $field: Option<u32>  requested_vector;   # None = auto-allocate next free dynamic vector (48..238)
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

    $fn:"arm"() -> Result[void, InterruptError];
    $fn:"disarm"() -> Result[void, InterruptError];
    $fn:"is_armed"() -> bool;
    $fn:"trigger_sync"(IrqEventPayload payload) -> Result[IrqReturn, InterruptError];
    $fn:"trigger_async"(IrqEventPayload payload) -> Result[void, InterruptError];
    $fn:"add_pre_hook"(fn(&mut InterruptFrame) -> bool hook) -> Result[u32, InterruptError];
    $fn:"add_post_hook"(fn(const &InterruptFrame, IrqReturn) -> void hook) -> Result[u32, InterruptError];
    $fn:"stats"() -> IrqTelemetryStats;
    $fn:"unregister"() -> Result[void, InterruptError];
}

$class: "CustomInterruptBuilder" {
    $fn:"new"(str name) -> CustomInterruptBuilder;
    $fn:"vector"(u32 vec_id) -> &mut CustomInterruptBuilder;
    $fn:"allocate_dynamic_vector"() -> &mut CustomInterruptBuilder;
    $fn:"kind"(InterruptKind kind) -> &mut CustomInterruptBuilder;
    $fn:"trigger"(TriggerMode trig) -> &mut CustomInterruptBuilder;
    $fn:"priority"(u8 prio) -> &mut CustomInterruptBuilder;
    $fn:"affinity"(u32 cpu_mask) -> &mut CustomInterruptBuilder;
    $fn:"ist_slot"(u8 ist_idx) -> &mut CustomInterruptBuilder;
    $fn:"shared"(bool enable) -> &mut CustomInterruptBuilder;
    $fn:"coalesce_budget"(u32 max_per_burst) -> &mut CustomInterruptBuilder;
    $fn:"storm_limit_hz"(u64 max_hz) -> &mut CustomInterruptBuilder;
    $fn:"top_half"(fn(const &InterruptFrame) -> IrqReturn isr) -> &mut CustomInterruptBuilder;
    $fn:"bottom_half"(fn(IrqEventPayload) -> Result[void, AnyError] worker) -> &mut CustomInterruptBuilder;
    $fn:"on_error"(fn(InterruptError) -> IrqReturn err_cb) -> &mut CustomInterruptBuilder;
    $fn:"build"() -> Result[CustomInterrupt, InterruptError];
}

$class: "TimerInterrupt" {
    $fn:"oneshot"(str name, u64 delay_ns, fn(const &InterruptFrame) -> IrqReturn cb) -> Result[CustomInterrupt, InterruptError];
    $fn:"periodic"(str name, u64 interval_ns, fn(const &InterruptFrame) -> IrqReturn cb) -> Result[CustomInterrupt, InterruptError];
    $fn:"cancel"(&mut CustomInterrupt irq) -> Result[void, InterruptError];
}

$class: "VirtualIrqLine" {              # Hypervisor / Userspace synthetic IRQ injection line
    $fn:"create"(str domain, u32 vcpu_id, u32 virq_pin) -> Result[VirtualIrqLine, InterruptError];
    $fn:"assert_level"(bool high) -> Result[void, InterruptError];
    $fn:"pulse_edge"(IrqEventPayload payload) -> Result[void, InterruptError];
}

$class: "InterruptSimulator" {          # Deterministic HIL/software test harness
    $fn:"new"() -> InterruptSimulator;
    $fn:"bind"(&CustomInterrupt irq) -> void;
    $fn:"fire_vector"(u32 vector_id, u64 err_code <- 0, u64 fault_addr <- 0) -> Result[IrqReturn, InterruptError];
    $fn:"inject_storm"(u32 vector_id, u32 burst_count) -> Result[u32, InterruptError];
    $fn:"inject_spurious"(u32 spurious_vec <- 255) -> void;
}
```

## 2. Declarative `$@` Interrupt Decorators

```vetra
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

Hardware faults, controller malfunctions, storm faults, and panicking handlers integrate directly with **`$std::errors`** ([`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md)) and **`$std::except`** ([`std-exceptions-library.md`](../core/std-exceptions-library.md)):

## 1. CPU Vector -> `HardwareFault` / `Exception` / Debugger Bridge Table

| CPU Exception / Signal                               | Native Vector(s)                                            | Mapped Error / Exception Type (`$std::errors` / `$std::except`)                                                                                                                                                                                 | Recovery Semantics                                                                                                                                                                                                                                                                                           |
| :--------------------------------------------------- | :---------------------------------------------------------- | :---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **`#DE` Divide Error**                               | x86 `0`                                                     | `HardwareFault(SignalKind::FloatingPoint)` / `ArithmeticError`                                                                                                                                                                                  | Caught via `run_in_trap_guard` or `$try`/`$catch`                                                                                                                                                                                                                                                            |
| **`#PF` / `#GP` / Data Abort**                       | x86 `14`/`13`, ARM `SyncEl`, RISC-V `12/13/15`              | `HardwareFault(SignalKind::SegFault, fault_address)` or `ForbiddenVetraGotAccessError` (`E8306`) / `ForbiddenPhysicalAddressError` (`E8307`) / `GotEpochExpiredError` (`E8308`) / `HostSingletonCollisionError` (`E8310`)                       | Zero-overhead normal `$vmem` fast-path (async batched `LocalApic` TLB/EBR IPIs routed across active `__vetragot__` `$got_shard_clone` replicas + singleton lease guard); traps synchronously **only** on real `__vetragot__` / physical-addr / epoch / split-brain violations (`$std::errors::E8306..E8310`) |
| **`#UD` Illegal Opcode**                             | x86 `6`, RISC-V `2`                                         | `HardwareFault(SignalKind::IllegalInstruction)`                                                                                                                                                                                                 | Fatal outside JIT probe sandbox                                                                                                                                                                                                                                                                              |
| **`#AC` Alignment Fault**                            | x86 `17`, RISC-V `0/4/6`                                    | `HardwareFault(SignalKind::BusAlignment)`                                                                                                                                                                                                       | Recoverable inside MMIO/DMA probe                                                                                                                                                                                                                                                                            |
| **`#OF` / `#BR` Overflow / Bound**                   | x86 `4` / `5`                                               | `OverflowError` / `OutOfRange`                                                                                                                                                                                                                  | Unwound cleanly across `$try`/`$catch`                                                                                                                                                                                                                                                                       |
| **`#BP` / `#DB` Breakpoint / Step**                  | x86 `3`/`1`, RISC-V `3`                                     | Debugger trap (`debug-engine.md`)                                                                                                                                                                                                               | Suspends target thread, notifies DAP/GDB                                                                                                                                                                                                                                                                     |
| **`#DF` / `#MC` / `NMI` / `HardFault` / `PWR_FAIL`** | x86 `8`/`18`/`2`, ARM `SError`/`HardFault`, ACPI `PWR_FAIL` | `NonMaskableFault` / `DoubleFaultTrap` (`E8205`/`E8208`) / `CatastrophicVmemFallbackError` (`E8309`) / `ClonePoolExhaustedOrFaultError` (`E8311`) / `HardwareEccUncorrectableError` (`E8312`) / `CatastrophicShutdownCheckpointError` (`E8313`) | Dedicated `IST1`/`IST2` stacks handle `#MC`/ECC `CE` page retirement & `DUE` parity reconstruction (`E8312`), `< 50 us` clone-lease revocation (`E8311`), millisecond `PLP` `PWR_FAIL` flush into `$boot_hot_ckpt_zone` (`E8313`), and L5 WAL containment (`E8309`) instead of silent panic                  |

## 2. Typed Interrupt Errors (`E8201..E8218`) & Fault-Isolation Runtime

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
    $fn:"isolate_bottom_half"[F](u32 vector_id, F work, SupervisionPolicy policy <- SupervisionPolicy::OneForOne) -> Result[void, InterruptHandlerPanic];
    $fn:"emit_dead_letter"(u32 vector_id, AnyError err) -> void;
}

$class: "InterruptStormBreaker" {       # CircuitBreaker integration auto-masking runaway IRQs
    $field: u32 vector_id;
    $field: u64 threshold_hz;
    $field: CircuitBreaker breaker;

    $fn:"attach"(u32 vector_id, u64 max_hz, u64 cooldown_ms <- 250) -> InterruptStormBreaker;
    $fn:"record_irq"(u64 now_ns) -> Result[bool, InterruptStormError];
    $fn:"reset_and_unmask"() -> Result[void, InterruptError];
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

## 1. Public API Export Manifest

```vetra
$export: {
    $enum: { InterruptKind, TriggerMode, Polarity, PrivilegeRing, IrqReturn, IsrSafetyTier, ArchTarget, X86Vector, Arm64VectorClass, RiscVExceptionCause, CortexMNvicVector, IdtGateType },
    $struct: { InterruptFrame, InterruptContext, IdtGateConfig, IrqEventPayload, IrqTelemetryStats, CustomInterruptConfig, InvalidVectorError, VectorCollisionError, PrivilegeViolationError, IrqMaskTimeoutError, DoubleFaultTrap, SpuriousInterruptError, InterruptStormError, NonMaskableFault, IsrReentrancyViolation, IsrHeapAllocForbidden, ControllerNotInitialized, InterruptStackOverflow, InterruptHandlerPanic, SoftIrqQueueFull, NestedExceptionTrap, EoiSequenceError, AffinityInvalidError, HardwareIrqFault, $state_irq_unregistered, $state_irq_masked, $state_irq_armed, $state_irq_top_half_active, $state_irq_bottom_half_queued, $state_irq_fault_throttled, $state_irq_nmi_panic },
    $trait: { IrqControllerChip },
    $obj: { InterruptDisableGuard, IdtBuilder, IvtBuilder, Pic8259, LocalApic, IoApic, MsiXTable, GicV3Controller, RiscvPlic, RiscvClint, ArmNvic, SharedIrqChain, SoftIrqDispatcher, ThreadedIrqWorker, CustomInterrupt, CustomInterruptBuilder, TimerInterrupt, VirtualIrqLine, InterruptSimulator, IsrErrorBridge, InterruptStormBreaker },
    $fn: { cpu_interrupts_enable, cpu_interrupts_disable, cpu_halt_until_irq, in_hard_irq, in_soft_irq, in_nmi, encode_isr_vector, decode_isr_vector, vector_name, vector_has_cpu_error_code },
    $stmac: { interrupt_lifecycle_and_recovery_fsm }
}
```

## 2. Worked Example A — Building, Arming, Triggering & Simulating a Custom Interrupt with `$@` Error Isolation

```vetra
at $env:$path::$default <- "std.interrupts" get { "CustomInterruptBuilder", "InterruptSimulator", "TriggerMode", "IrqReturn", "InterruptError" }
at $env:$path::$default <- "std.errors"     get { "CircuitBreaker", "HardwareFault" }

$@ IrqNoAllocGuard
$fn:"sensor_top_half"(const &InterruptFrame frame) -> IrqReturn {
    # Runs $noexcept with zero heap allocation in top-half ISR tier
    $ret IrqReturn::WakeBottomHalf;
}

$fn:"sensor_bottom_half"(IrqEventPayload ev) -> Result[void, AnyError] {
    if (ev.device_status_word == 0xDEADu64) {
        $ret Err(AnyError::msg("sensor DMA parity checksum fault"));
    }
    println("Retired IRQ vector={} status={:#x}", ev.vector_id, ev.device_status_word);
    $ret Ok(());
}

$fn:"demo_custom_interrupt_pipeline"() -> Result[void, InterruptError] {
    $var: CustomInterrupt sensor_irq <- CustomInterruptBuilder::new("nvme_sensor_irq")
        .allocate_dynamic_vector()
        .trigger(TriggerMode::EdgeRising)
        .priority(16)
        .coalesce_budget(64)
        .storm_limit_hz(100000)
        .top_half(sensor_top_half)
        .bottom_half(sensor_bottom_half)
        .on_error(fn(InterruptError err) -> IrqReturn {
            eprintln("IRQ bottom-half isolated error: {}", err.message());
            $ret IrqReturn::Handled;
        })
        .build()?;

    sensor_irq.arm()?;

    $var: InterruptSimulator sim <- InterruptSimulator::new();
    sim.bind(&sensor_irq);
    sim.fire_vector(sensor_irq.vector_id)?;
    sensor_irq.unregister()?;
    $ret Ok(());
}
```

## 3. Worked Example B — Hardware CPU Trap (`#PF` / `#DE`) -> `HardwareFault` -> `$try` / `$catch` Recovery

```vetra
at $env:$path::$default <- "std.interrupts" get { "IdtBuilder", "LocalApic", "X86Vector", "IsrErrorBridge", "InterruptDisableGuard" }

$fn:"safe_mmio_probe"(u64 probe_addr) -> Result[u64, HardwareFault] {
    # Translates CPU #PF (14) / #GP (13) / #AC (17) traps into typed Result instead of kernel panic
    $try {
        $var: u64 val <- IsrErrorBridge::run_trap_guarded(fn() -> u64 {
            $var: *const u64 ptr <- probe_addr as *const u64;
            $ret *ptr;
        })?;
        $ret Ok(val);
    } $catch (HardwareFault fault) {
        eprintln("Caught hardware trap vec={} addr={:#x}", fault.signal as u16, fault.fault_address);
        $ret Err(fault);
    }
}
```

---

# 10. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `InterruptDisableGuard` | no | no | RAII per-CPU RFLAGS/DAIF/mstatus guard (`!Send`) | `O(1)` (`cli`/`sti`, `msr daifset`) |
| `IdtBuilder` / `IvtBuilder` | yes | no | Owns descriptor table until `install()` | `O(1)` per gate entry (`256` max) |
| `LocalApic` / `GicV3Controller` | yes | yes (per-CPU MMIO/MSR) | Platform interrupt controller handle | `O(1)` EOI / IPI send |
| `SharedIrqChain` | yes | yes (RCU / ISR spinlock) | Owns ordered handler list | `O(H)` where `H` = shared handlers |
| `SoftIrqDispatcher` / `ThreadedIrqWorker` | yes | yes (lock-free MPSC ring) | Owns bottom-half `$routine` queue | `O(1)` enqueue/dequeue |
| `CustomInterrupt` | yes | yes | Owns allocated dynamic vector slot | `O(1)` arm/mask/trigger |

Memory ownership: `InterruptFrame` is borrowed (`const &`) directly from the hardware exception stack and must never escape the ISR; `IrqEventPayload` is moved by value into the bottom-half ring without heap allocation.

---

# 11. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C (Linux Kernel / OSDev) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Critical section guard | `local_irq_save` / `restore` | RAII lock guard | none | `x86_64::instructions::interrupts::without_interrupts` | none | `InterruptDisableGuard` |
| IDT / IVT / GIC / PLIC | `idt_table` / `gic_chip` | none in STL | none | `x86_64::idt` / `cortex-m` / `riscv` | none | `IdtBuilder`, `GicV3Controller`, `RiscvPlic`, `ArmNvic` |
| Top/bottom-half IRQ | `request_threaded_irq` / `tasklet` | none | `signal` (user space) | `embassy` / RTIC | none | `CustomInterruptBuilder`, `ThreadedIrqWorker` |
| Trap-to-error bridge | `ex_table` / `copy_from_user` | SEH (`__try`) | `faulthandler` | custom panic/trap | JVM implicit null/NPE | `IsrErrorBridge::run_trap_guarded` |

---

# 12. PERFORMANCE & PLATFORM NOTES

- **Top-Half Budget**: Top-half handlers (`$@ IrqNoAllocGuard`) must execute in `< 1 µs` with zero heap allocation and zero sleeping locks; defer heavy work to `ThreadedIrqWorker` or `SoftIrqDispatcher`.
- **APIC / GIC EOI**: x2APIC MSR EOI (`WRMSR 0x80B`) takes ~10–20 ns vs. ~100+ ns for xAPIC MMIO; GICv3 `ICC_EOIR1_EL1` system-register EOI is similarly single-cycle.
- **Interrupt Coalescing & Storm Breaker**: Use `coalesce_budget` + `storm_limit_hz` on high-rate NVMe/NIC MSI-X vectors to prevent livelock under 100G+ packet bursts.

---

# 13. TESTING & BENCHMARK GUIDANCE

- Use `InterruptSimulator` + `VirtualIrqLine` in unit tests to inject synthetic vectors, test `SharedIrqChain` ordering, and trigger `InterruptStormBreaker` cooldown transitions without hardware.
- Verify `$@ IrqNoAllocGuard` compile-time rejection by adding a negative test that attempts heap allocation inside a top-half handler.
- Benchmark top-half latency (p50/p99 cycles) and `SoftIrqDispatcher` wake-to-run latency under QEMU/KVM and bare-metal targets.
