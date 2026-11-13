# UNIVERSAL HARDWARE-ASSISTED HYPERVISOR PACKAGE SPECIFICATION: `$lib::virt::hypervisor`

## Table of Contents

1. Architectural Overview & Hardware Virtualization Model
2. Core Struct Definitions
3. Virtual CPU Execution Lifecycle State Machine
4. Hypervisor Classes & System Interfaces
5. Formal Public Export Taxonomy
6. VM-Exit Dispatch Pipeline & Runnable Examples
7. Typed Error Model & Edge Cases
8. Thread-Safety, Ownership, Execution Class & Complexity Summary
9. Equivalent Features in Other Languages / Systems
10. Performance & Platform Notes
11. Testing & Benchmark Guidance
12. Addendum Export Declarations

---

## 1. Architectural Overview & Hardware Virtualization Model
The `$lib::virt::hypervisor` non-standard package library (`$installed`) provides an exhaustive, hardware-assisted CPU virtualization engine. It supports Intel VT-x (`VMX`) and AMD-V (`SVM`) virtualization extensions, abstracting host CPU management, Virtual Machine Control Structure (`VMCS`) manipulation, Virtual Machine Control Block (`VMCB`) control, second-level address translation (Intel EPT / AMD NPT), guest execution contexts, high-performance VM-exit dispatching loops, an in-library device bus (port I/O and MMIO), interrupt injection, and live-migration dirty-page tracking. A VMM (virtual machine monitor) is assembled from `Vm` + `Vcpu` + `DeviceBus`; paravirtual devices come from [`lib-virt-virtio-library.md`](lib-virt-virtio-library.md).

- **NOTE (backends)**: the same API runs on five backends selected by `HypervisorBackend`: `BareMetalVmx` / `BareMetalSvm` (the library executes `VMXON`/`VMRUN` itself in ring 0 under `$baremetal`, needing the privileged `$cap_*` of a kernel build), and the *host-mediated* backends `Kvm` (Linux `/dev/kvm` ioctls), `Whp` (Windows Hypervisor Platform), `Hvf` (macOS Hypervisor.framework; also the only route on Apple silicon/ARM64). Under a host-mediated backend the VMCS/VMCB is owned by the kernel, so `VmcsControlConfig`/`configure_vmcs` map onto `KVM_SET_*` / `WHvSetVirtualProcessorRegisters` calls and unsupported controls return `ERR_HYPERVISOR_BACKEND_UNAVAILABLE` or are ignored with a report entry. Development hosts that are themselves VMs without nested virtualization cannot run guests: such tests `SKIP` (see §11).
- **NOTE (execution model)**: Vetra is Hyper-Async. Running guest code is inherently long: `Vcpu.run()` is **`ASYNC`** and returns a `$handle[Result[VmExitInformation, HypervisorError]]` that completes at the next VM-exit via `$intr` / `$intr_cycle`; the host routine is never parked inside `VMRESUME` on an OS thread shared with other routines (each running vCPU owns a pinned `$routine`/OS thread, the way a KVM vCPU thread does). Setup that touches only memory (building page tables, filling descriptor bitmaps, struct validation, exit decoding) is **`COMPUTE`**. The `SYNC-GATE`s in this library are exactly the engine/hardware ones: the **TLB/page-table commit** (`INVEPT`/`INVVPID`/`INVLPGA` after an EPT/NPT edit is a gate: `Vm.commit_mappings`), the **capability trap** (a privileged instruction without the capability), and the **top-half ISR acknowledgement** on the host side of an external-interrupt VM-exit (`vm_exit_external_interrupt`). Everything else, including `inject_interrupt`, is plain memory writes to the VMCS/VMCB image.
- **NOTE**: receivers keep the dominant `&self` / `&mut self` spelling (`R2-A3-09`); `$cap_*` capability tokens follow `R2-F3-08`.

### Memory Hierarchy & Virtual Memory Tier Binding
- **VMCS / VMCB Active Contexts**: `$vmem.$tier0_cache` (Host physical cache lines, 4KB aligned)
- **Virtual CPU Register State & VmExit Descriptors**: `$vmem.$tier1_vram` / fast DRAM (alias `$tier1_sram` in the original draft; see the tier alias table in [`containers-and-constants.md`](../../conventions/containers-and-constants.md))
- **Guest Execution Page Buffers, EPT/NPT tables & MSR/IO Intercept Bitmaps**: `$vmem.$tier2_dram` (EPT page tables are 4 KiB tables, 512 x 8 B; bitmaps are pinned and never swapped or migrated to `$tier4_zram`/`$tier5_storage`)
- **Guest RAM**: backed by `$tier2_dram` huge pages by default; cold guest memory may be demoted by `lib-virt-memory-library.md` (balloon/zswap) to `$tier4_zram` and `$tier5_storage` -- such pages are EPT-not-present and are brought back through the `EPT violation` path.
- **Addressing Model**: Universal 256-bit memory addressing running in compact 64-bit physical pointer mode.
- **Interrupt & Virtual IRQ Bridge**: VMX/SVM VM-exit external-interrupt/NMI interception and `vAPIC`/`vGIC` guest IRQ injection integrate with `InterruptKind::VirtualIrq`, `VirtualIrqLine`, `InterruptFrame`, and `NestedExceptionTrap` (`E8215`) in [`$std::interrupts`](../../std/systems/std-interrupts-library.md).

```text
       +---------------------------------------------------------+
       |             Host CPU Hypervisor Context                 |
       |  (Intel VMXON / AMD SVM Enabled | Host RIP / Host RSP)  |
       +---------------------------------------------------------+
                                    |
                    VMLAUNCH / VMRESUME | VM-Exit (Trap/Fault)
                                    v
       +---------------------------------------------------------+
       |             Virtual CPU Execution Context               |
       |  +---------------------------------------------------+  |
       |  | VMCS / VMCB: Controls, Guest RIP, RSP, CR0/3/4     |  |
       |  +---------------------------------------------------+  |
       |  | Intercepts: CPUID, CR Traps, I/O Bitmaps, MSRs    |  |
       |  +---------------------------------------------------+  |
       |  | Guest OS / Kernel Execution Mode (Non-Root Ring 0) |  |
       |  +---------------------------------------------------+  |
       +---------------------------------------------------------+
```

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::hypervisor`, package `"lib.virt.hypervisor"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.hypervisor" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: paravirtual devices: [`lib-virt-virtio-library.md`](lib-virt-virtio-library.md); confidential guests (SEV-SNP/TDX run under this hypervisor): [`lib-virt-enclave-library.md`](lib-virt-enclave-library.md); guest-memory management/balloon: [`lib-virt-memory-library.md`](lib-virt-memory-library.md); microVM sandboxes built on it: [`lib-sys-proc-sandbox-library.md`](../sys/lib-sys-proc-sandbox-library.md), [`lib-virt-sandbox-library.md`](lib-virt-sandbox-library.md); cgroup limits for vCPU threads: [`lib-virt-cgroup-library.md`](lib-virt-cgroup-library.md); ISA reference for VMX/SVM and bootstrap arch notes: [`vetra-bootstrap-arch-x86-64.md`](../../vetra/vetra-bootstrap-arch-x86-64.md), [`vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md); error registry: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

### 1.1 Architecture mapping (normative)

| Concept | Intel VT-x | AMD-V | Arm (VHE / EL2) | Vetra type |
| :--- | :--- | :--- | :--- | :--- |
| Enable | `CR4.VMXE`, `IA32_FEATURE_CONTROL` lock+VMXON-enable, `VMXON` | `EFER.SVME`, `VM_CR.SVMDIS == 0` | run at EL2 (`HCR_EL2.E2H/TGE` for VHE) | `HypervisorEngine.enable_virtualization` |
| Per-guest control block | VMCS (4 KiB, revision id from `IA32_VMX_BASIC[30:0]`) | VMCB (4 KiB: control area `0x000..0x3FF`, save area `0x400..`) | `struct vcpu` in EL2 memory | `VirtualCpu` |
| Enter / resume | `VMLAUNCH` (first) / `VMRESUME` | `VMRUN` (rAX = VMCB PA) | `ERET` into EL1/EL0 | `Vcpu.run` |
| Exit info | `VM_EXIT_REASON`, `EXIT_QUALIFICATION`, `GUEST_LINEAR_ADDRESS`, `GUEST_PHYSICAL_ADDRESS`, `VM_EXIT_INSTRUCTION_LEN` | `EXITCODE`, `EXITINFO1`, `EXITINFO2`, `NRIP` | `ESR_EL2`, `FAR_EL2`, `HPFAR_EL2` | `VmExitInformation` |
| 2nd-level translation | EPT (EPTP: memory type bits 2:0 = 6 WB, walk length-1 in bits 5:3 = 3, A/D bit 6) | NPT (nCR3, 4-level) | Stage-2 (`VTTBR_EL2`) | `NestedPageTable` |
| TLB tagging | VPID (16-bit) | ASID (`TLB_CONTROL`) | VMID | `Vcpu.tlb_tag` |
| Interrupt virtualization | APICv: virtual-interrupt delivery, posted interrupts, APIC-access page | AVIC (doorbell, backing page) | GICv3/v4 `ICH_*` list registers | `InterruptInjector` |
| Preemption timer | VMX-preemption timer | none (use host timer + `INTR` intercept) | `CNTHCTL_EL2` | `Vcpu.set_preempt_budget_us` |
| Dirty tracking | EPT A/D + PML (512-entry log) | NPT dirty bit (no PML; write-protect fallback) | stage-2 `S2AP` write-protect | `Vm.dirty_log` |

---

## 2. Core Struct Definitions

```vetra
$package: $lib::virt::hypervisor;

$enum: HypervisorBackend : u8 { BareMetalVmx = 0, BareMetalSvm = 1, Kvm = 2, Whp = 3, Hvf = 4 }

# Capability bitmask for hardware CPU virtualization features (Intel)
$struct: VmxCapabilities {
    bool vmx_supported;
    bool ept_supported;
    bool vpid_supported;
    bool unrestricted_guest;
    u32 pin_based_controls;           # IA32_VMX_PINBASED_CTLS (or TRUE_ variant): allowed-0 settings in the low half, allowed-1 in the high half
    u32 proc_based_controls;
    u32 proc_based_controls2;
    u32 vm_exit_controls;
    u32 vm_entry_controls;
    u32 vmcs_revision_id;
    bool ept_2m_pages;                # IA32_VMX_EPT_VPID_CAP bit 16
    bool ept_1g_pages;                # bit 17
    bool ept_ad_bits;                 # bit 21
    bool ept_execute_only;            # bit 0
    bool pml_supported;               # secondary control 'enable PML' (bit 17)
    bool posted_interrupts;           # pin control bit 7
    bool apic_virtualization;         # secondary: virtualize APIC accesses (bit 0) + virtual-interrupt delivery (bit 9)
    bool preemption_timer;            # pin control bit 6
    bool vmfunc;                      # secondary bit 13
    bool xsaves;                      # secondary bit 20
    bool tsc_scaling;                 # secondary bit 25
}

# AMD-V counterpart (CPUID Fn8000_000A_EDX)
$struct: SvmCapabilities {
    bool svm_supported;
    u32 asid_count;                   # CPUID 0x8000000A EBX
    bool nested_paging;               # bit 0
    bool nrip_save;                   # bit 3: next-RIP saved on intercept (avoids decoding the instruction)
    bool flush_by_asid;               # bit 6
    bool decode_assists;              # bit 7
    bool avic;                        # bit 13
    bool vmcb_clean_bits;             # bit 5
    bool tsc_rate_msr;                # bit 4
}

# Guest segment register (VMCS guest segment fields / VMCB seg)
$struct: SegmentReg {
    u16 selector;
    u64 base;
    u32 limit;
    u32 access_rights;                # VMX format: type[3:0], S[4], DPL[6:5], P[7], AVL[12], L[13], D/B[14], G[15], unusable[16]
}

# Guest architectural CPU register state
$struct: GuestCpuState {
    u64 rax;
    u64 rbx;
    u64 rcx;
    u64 rdx;
    u64 rsi;
    u64 rdi;
    u64 rbp;
    u64 rsp;
    u64 r8;
    u64 r9;
    u64 r10;
    u64 r11;
    u64 r12;
    u64 r13;
    u64 r14;
    u64 r15;
    u64 rip;
    u64 rflags;
    u64 cr0;
    u64 cr2;
    u64 cr3;
    u64 cr4;
    u64 dr7;
    u64 efer;                         # IA32_EFER (LME/LMA/NXE/SCE)
    u64 cr8;                          # TPR shadow when the LAPIC is virtualized
    SegmentReg cs;
    SegmentReg ds;
    SegmentReg es;
    SegmentReg fs;
    SegmentReg gs;
    SegmentReg ss;
    SegmentReg tr;
    SegmentReg ldtr;
    SegmentReg gdtr;                  # only base/limit meaningful
    SegmentReg idtr;
}

# Host architectural CPU state saved upon VM-exit
$struct: HostCpuState {
    u64 rip;
    u64 rsp;
    u64 cr0;
    u64 cr3;
    u64 cr4;
    u64 fs_base;
    u64 gs_base;
    u16 tr_selector;
    u64 gdtr_base;
    u64 idtr_base;
}

# VM-Exit telemetry and qualification payload
$struct: VmExitInformation {
    u32 exit_reason;                  # basic exit reason = VM_EXIT_REASON[15:0]; bit 31 set = VM-entry failure
    u64 exit_qualification;
    u64 guest_linear_address;
    u64 guest_physical_address;
    u32 instruction_length;
    u32 instruction_info;
    bool injected_event_pending;
}

# VMCS control configuration flags
$struct: VmcsControlConfig {
    bool enable_external_interrupt_exit;
    bool enable_nmi_exit;
    bool enable_io_bitmap_exit;
    bool enable_cr3_load_exit;
    bool enable_cr3_store_exit;
    bool enable_msr_bitmaps;
    bool enable_secondary_controls;
    bool enable_ept;
    bool enable_vpid;
    bool enable_unrestricted_guest;
    u64 io_bitmap_a_physical;         # ports 0x0000..0x7FFF
    u64 io_bitmap_b_physical;         # ports 0x8000..0xFFFF
    u64 msr_bitmap_physical;
    bool enable_pml;
    bool enable_posted_interrupts;
    bool enable_preemption_timer;
    bool enable_xsaves;
    bool enable_rdtscp;
    bool enable_invpcid;
    bool hlt_exiting;                 # true: HLT traps to the VMM (needed to schedule the idle vCPU away)
    bool pause_loop_exiting;
    u32 pause_loop_gap;               # PLE_Gap (cycles), default 128
    u32 pause_loop_window;            # PLE_Window, default 4096
}

# Guest physical memory region (one KVM_SET_USER_MEMORY_REGION / one EPT range)
$struct: GuestMemoryRegion {
    u32 slot;
    u64 guest_phys_addr;
    u64 size_bytes;
    u64 host_virt_addr;               # backing allocation in the VMM address space
    bool read_only;                   # writes become EPT violations routed to the device bus (ROM)
    bool log_dirty;                   # track writes for migration
    u8 page_size_log2;                # 12 (4 KiB), 21 (2 MiB) or 30 (1 GiB) preferred mapping granularity
}

$enum: EptPerm : u8 { None = 0, Read = 1, Write = 2, Execute = 4, ReadWrite = 3, ReadExecute = 5, All = 7 }

# Port I/O / MMIO device registration
$struct: DeviceRange {
    string device_id;
    bool is_mmio;                     # true: MMIO window, false: port I/O range
    u64 base;
    u64 length;
}

$struct: IoAccess {
    bool is_write;
    u16 port;                         # port I/O (0 for MMIO)
    u64 gpa;                          # MMIO (0 for port I/O)
    u8 size;                          # 1, 2, 4 or 8 bytes (qualification[2:0] + 1 for port I/O)
    u64 value;                        # for writes: the written value; for reads: filled by the device
    bool string_op;                   # INS/OUTS: value is a GPA to a buffer, count is in rcx
    bool rep;
}

# Interrupt/exception injection (VM_ENTRY_INTR_INFO_FIELD)
$struct: InjectedEvent {
    u8 vector;
    u8 kind;                          # 0 external interrupt, 2 NMI, 3 hardware exception, 4 software interrupt, 5 priv software exc, 6 software exception
    bool has_error_code;
    u32 error_code;
    u32 instruction_length;           # required for kinds 4..6
}

$struct: VcpuStats {
    u64 exits_total;
    u64 exits_cpuid;
    u64 exits_io;
    u64 exits_mmio;
    u64 exits_ept_violation;
    u64 exits_hlt;
    u64 exits_external_interrupt;
    u64 guest_cycles;                 # TSC cycles spent in non-root mode
    u64 host_cycles;                  # TSC cycles spent handling exits
}
```

---

## 3. Virtual CPU Execution Lifecycle State Machine

Every state in the Virtual CPU execution lifecycle is defined strictly as an individual `$struct` (`E4001`).

```vetra
$package: $lib::virt::hypervisor;

$struct: $state_vcpu_created {
    $id: 0;
    $name: "VCPU_CREATED";
    $desc: "vCPU allocated with reset-state registers; no hardware context loaded";
    u32 vcpu_id;
    u16 host_numa_node;
    u64 alloc_timestamp;
}

$struct: $state_vcpu_vmcs_loaded {
    $id: 1;
    $name: "VCPU_VMCS_LOADED";
    $desc: "VMCS/VMCB configured and current (VMPTRLD) on a physical CPU";
    u32 vcpu_id;
    u64 vmcs_phys_addr;
    u32 revision_id;
    u32 loaded_on_pcpu;
}

$struct: $state_vcpu_guest_executing {
    $id: 2;
    $name: "VCPU_GUEST_EXECUTING";
    $desc: "Executing in VMX non-root / SVM guest mode";
    u32 vcpu_id;
    u64 vcpu_tsc_start;
    u64 entry_count;
}

$struct: $state_vcpu_vm_exited {
    $id: 3;
    $name: "VCPU_VM_EXITED";
    $desc: "Control returned to the VMM with exit information populated";
    u32 vcpu_id;
    u32 exit_reason;
    u64 exit_qualification;
    u64 exit_timestamp;
}

$struct: $state_vcpu_emulating_trap {
    $id: 4;
    $name: "VCPU_EMULATING_TRAP";
    $desc: "VMM emulating the trapped instruction (CPUID, I/O, MMIO, MSR, CR)";
    u32 vcpu_id;
    u16 trap_opcode;
    u8 emulated_instruction_len;
}

$struct: $state_vcpu_halted {
    $id: 5;
    $name: "VCPU_HALTED";
    $desc: "Guest executed HLT with interrupts enabled; vCPU parked until an interrupt is pending";
    u32 vcpu_id;
    u64 halt_timestamp;
}

$struct: $state_vcpu_destroyed {
    $id: 6;
    $name: "VCPU_DESTROYED";
    $desc: "VMCLEAR done, memory released";
    u32 vcpu_id;
    u64 total_execution_cycles;
    u64 teardown_timestamp;
}

$stmac: ($name <- "vcpu_execution_lifecycle_fsm"; $model <- "vcpu-lifecycle") {
    $current_state: &$state_vcpu_created;

    $transition: ($from <- &$state_vcpu_created, $to <- &$state_vcpu_vmcs_loaded, $guard <- (vmcs_configured == true)) {
        $current_state <- &$state_vcpu_vmcs_loaded;
    }
    $transition: ($from <- &$state_vcpu_vmcs_loaded, $to <- &$state_vcpu_guest_executing, $guard <- (entry_ok == true)) {
        $current_state <- &$state_vcpu_guest_executing;
    }
    $transition: ($from <- &$state_vcpu_guest_executing, $to <- &$state_vcpu_vm_exited, $guard <- (vm_exit == true)) {
        $current_state <- &$state_vcpu_vm_exited;
    }
    $transition: ($from <- &$state_vcpu_vm_exited, $to <- &$state_vcpu_emulating_trap, $guard <- (needs_emulation == true)) {
        $current_state <- &$state_vcpu_emulating_trap;
    }
    $transition: ($from <- &$state_vcpu_emulating_trap, $to <- &$state_vcpu_guest_executing, $guard <- (emulation_done == true)) {
        $current_state <- &$state_vcpu_guest_executing;
    }
    $transition: ($from <- &$state_vcpu_vm_exited, $to <- &$state_vcpu_guest_executing, $guard <- (resume_directly == true)) {
        $current_state <- &$state_vcpu_guest_executing;
    }
    $transition: ($from <- &$state_vcpu_vm_exited, $to <- &$state_vcpu_halted, $guard <- (hlt_exit == true)) {
        $current_state <- &$state_vcpu_halted;
    }
    $transition: ($from <- &$state_vcpu_halted, $to <- &$state_vcpu_guest_executing, $guard <- (interrupt_pending == true)) {
        $current_state <- &$state_vcpu_guest_executing;
    }
    $transition: ($from <- &$state_vcpu_vm_exited, $to <- &$state_vcpu_destroyed, $guard <- (fatal_exit == true || destroy_requested == true)) {
        $current_state <- &$state_vcpu_destroyed;
    }
    $transition: ($from <- &$state_vcpu_halted, $to <- &$state_vcpu_destroyed, $guard <- (destroy_requested == true)) {
        $current_state <- &$state_vcpu_destroyed;
    }
    $transition: ($from <- &$state_vcpu_vmcs_loaded, $to <- &$state_vcpu_destroyed, $guard <- (destroy_requested == true || entry_failed == true)) {
        $current_state <- &$state_vcpu_destroyed;
    }
}
```

`fatal_exit` covers triple fault, VM-entry failure (exit reason bit 31) and unhandled exits when `strict_exits` is set. The `halted` state is where an idle guest consumes no host CPU: the vCPU routine awaits the pending-interrupt event (ASYNC) instead of spinning in `VMRESUME`.

---

## 4. Hypervisor Classes & System Interfaces

```vetra
$package: $lib::virt::hypervisor;

# Hardware Hypervisor Controller Engine
$class: "HypervisorEngine" {
    $field: VmxCapabilities capabilities;
    $field: u32 active_vcpus;
    $field: u64 vmxon_region_physical;
    $field: bool is_hardware_active;

    $static $fn:"new"() -> HypervisorEngine {
        $var: VmxCapabilities caps <- HypervisorEngine.probe_capabilities();
        $ret HypervisorEngine {
            capabilities: caps,
            active_vcpus: 0u32,
            vmxon_region_physical: 0u64,
            is_hardware_active: false
        };
    }

    $static $fn:"probe_capabilities"() -> VmxCapabilities;                                                              # COMPUTE: CPUID.1:ECX.VMX[bit 5], IA32_VMX_BASIC (0x480), IA32_VMX_PINBASED_CTLS (0x481), PROCBASED (0x482), EXIT (0x483), ENTRY (0x484), MISC (0x485), CR0/CR4_FIXED0/1 (0x486..0x489), PROCBASED2 (0x48B), EPT_VPID_CAP (0x48C), TRUE_* (0x48D..0x490); values below are examples of a typical Intel core
    $static $fn:"probe_svm"() -> SvmCapabilities;                                                                        # COMPUTE: CPUID.80000001h:ECX[2] SVM, 8000000Ah, MSR VM_CR (0xC0010114)
    $static $fn:"detect_backend"() -> Result[HypervisorBackend, HypervisorError];                                        # COMPUTE: ring-0 bare metal vs /dev/kvm vs WHP vs HVF; ERR_HYPERVISOR_BACKEND_UNAVAILABLE
    $fn:"enable_virtualization"(&mut self) -> bool;                                                                      # original; see enable_checked
    $fn:"enable_checked"(&mut self) -> Result[void, HypervisorError];                                                   # COMPUTE (single privileged instruction sequence): lock IA32_FEATURE_CONTROL, set CR4.VMXE after fixing CR0/CR4 against FIXED0/FIXED1, 4 KiB-aligned VMXON region stamped with the revision id, VMXON
    $fn:"disable_virtualization"(&mut self) -> bool;                                                                     # original; see disable_checked
    $fn:"disable_checked"(&mut self) -> Result[void, HypervisorError];                                                  # COMPUTE: VMXOFF, clear CR4.VMXE; refuses while vCPUs are loaded (ERR_HYPERVISOR_VMCS_INVALID_POINTER)
    $fn:"create_vm"(&mut self) -> Result[Vm, HypervisorError];                                                           # COMPUTE; allocates EPT root, VPID/ASID, device bus
}

# Virtual machine: guest memory + vCPUs + devices
$class: "Vm" {
    $fn:"set_memory_region"(&mut self, GuestMemoryRegion region) -> Result[void, HypervisorError];                      # COMPUTE; ERR_HYPERVISOR_MEMORY_REGION_OVERLAP; effect visible after commit_mappings
    $fn:"remove_memory_region"(&mut self, u32 slot) -> Result[void, HypervisorError];                                   # COMPUTE
    $fn:"map_page"(&mut self, u64 gpa, u64 hpa, EptPerm perm, u8 page_size_log2) -> Result[void, HypervisorError];      # COMPUTE: edits EPT/NPT tables in $tier2_dram (not yet architecturally visible)
    $fn:"protect"(&mut self, u64 gpa, u64 len, EptPerm perm) -> Result[void, HypervisorError];                          # COMPUTE
    $fn:"commit_mappings"(&mut self) -> void;                                                                            # SYNC-GATE (TLB/page-table commit): INVEPT single-context (or INVVPID/INVLPGA/TLB_CONTROL) and, for multi-vCPU VMs, an IPI shootdown to every pCPU currently running a vCPU of this VM
    $fn:"translate"(&self, u64 gpa) -> Option[u64];                                                                       # COMPUTE: software walk of the EPT/NPT, returns the host physical address
    $fn:"register_device"(&mut self, DeviceRange range) -> Result[u32, HypervisorError];                                 # COMPUTE; returns a handle; ERR_HYPERVISOR_DEVICE_CONFLICT on overlap
    $fn:"create_vcpu"(&mut self, u32 id) -> Result[VirtualCpu, HypervisorError];                                         # COMPUTE
    $fn:"dirty_log"(&mut self, u32 slot, bool clear) -> $handle[Result[$buf[u64], HypervisorError]];                    # ASYNC: collects EPT dirty bits / drains the PML buffers, optionally re-protects (bitmap of one bit per 4 KiB page)
    $fn:"snapshot_state"(&self) -> $handle[Result[$buf[u8], HypervisorError]];                                           # ASYNC: serializes vCPU + interrupt controller + device state for save/migration; RAM is streamed separately via dirty_log
    $fn:"restore_state"(&mut self, &$buf[u8] blob) -> $handle[Result[void, HypervisorError]];                            # ASYNC
}

# Virtual CPU Management Context
$class: "VirtualCpu" {
    $field: u32 vcpu_id;
    $field: u64 vmcs_physical;
    $field: GuestCpuState guest_state;
    $field: HostCpuState host_state;
    $field: VmcsControlConfig controls;
    $field: VmExitInformation exit_info;

    $static $fn:"new"(u32 id, u64 vmcs_phys) -> VirtualCpu {
        $ret VirtualCpu {
            vcpu_id: id,
            vmcs_physical: vmcs_phys,
            guest_state: GuestCpuState.reset_state(),
            host_state: HostCpuState {
                rip: 0u64, rsp: 0u64, cr0: 0u64, cr3: 0u64, cr4: 0u64, fs_base: 0u64, gs_base: 0u64,
                tr_selector: 0u16, gdtr_base: 0u64, idtr_base: 0u64
            },
            controls: VmcsControlConfig.defaults(),
            exit_info: VmExitInformation {
                exit_reason: 0u32, exit_qualification: 0u64, guest_linear_address: 0u64,
                guest_physical_address: 0u64, instruction_length: 0u32, instruction_info: 0u32,
                injected_event_pending: false
            }
        };
    }

    $fn:"configure_vmcs"(&mut self) -> bool;                                                                              # original; see configure_checked
    $fn:"configure_checked"(&mut self, &VmxCapabilities caps) -> Result[void, HypervisorError];                          # COMPUTE: VMCLEAR, VMPTRLD, then VMWRITE of every field; each control word is adjusted as `(desired | allowed0) & allowed1`; ERR_HYPERVISOR_VM_ENTRY_INVALID_STATE for illegal combinations (checks per SDM 26.2/26.3)
    $fn:"enter_guest_execution"(&mut self) -> VmExitInformation;                                                         # original; see run
    $fn:"run"(&mut self) -> $handle[Result[VmExitInformation, HypervisorError]];                                         # ASYNC: VMLAUNCH on the first entry, VMRESUME after; completes at the next VM-exit; entry failure (exit reason bit 31) -> ERR_HYPERVISOR_VM_ENTRY_INVALID_STATE
    $fn:"inject_interrupt"(&mut self, u8 vector, bool has_error_code, u32 error_code) -> void;                           # original (COMPUTE: VMCS image write); see inject
    $fn:"inject"(&mut self, InjectedEvent ev) -> Result[void, HypervisorError];                                          # COMPUTE: writes VM_ENTRY_INTR_INFO (bit 31 valid, bits 10:8 type, bit 11 deliver-error-code), VM_ENTRY_EXCEPTION_ERROR_CODE, VM_ENTRY_INSTRUCTION_LEN; refuses when an event is already pending (queue in the injector instead)
    $fn:"request_interrupt_window"(&mut self) -> void;                                                                   # COMPUTE: sets 'interrupt-window exiting' so the VMM is called back when RFLAGS.IF && no blocking-by-STI/MOV-SS
    $fn:"set_preempt_budget_us"(&mut self, u64 us) -> void;                                                              # COMPUTE: VMX-preemption timer value = us * tsc_khz / 1000 >> preemption_timer_shift
    $fn:"get_regs"(&self) -> GuestCpuState;                                                                               # COMPUTE
    $fn:"set_regs"(&mut self, GuestCpuState s) -> Result[void, HypervisorError];                                         # COMPUTE; validated against VM-entry guest-state checks
    $fn:"read_msr"(&self, u32 index) -> Result[u64, HypervisorError];                                                    # COMPUTE: shadowed MSR store
    $fn:"stats"(&self) -> VcpuStats;                                                                                      # COMPUTE
    $fn:"kick"(&self) -> void;                                                                                            # COMPUTE: forces a VM-exit (posted-interrupt notification IPI / `self-IPI` to the pCPU)
}

# VM-Exit Dispatcher & Instruction Emulation Engine
$class: "VmExitHandler" {
    $field: u64 cpuid_calls_handled;
    $field: u64 io_instructions_handled;
    $field: u64 ept_violations_handled;

    $static $fn:"new"() -> VmExitHandler {
        $ret VmExitHandler {
            cpuid_calls_handled: 0u64,
            io_instructions_handled: 0u64,
            ept_violations_handled: 0u64
        };
    }

    $fn:"dispatch_exit"(&mut self, &mut VirtualCpu vcpu, VmExitInformation exit_info) -> bool {
        # Returns true when the vCPU may be resumed. Exit reasons are the basic reason numbers of Intel SDM App. C.
        $match: exit_info.exit_reason {
            10u32 => {                                                    # EXIT_REASON_CPUID
                self.emulate_cpuid(vcpu);
                vcpu.guest_state.rip <- vcpu.guest_state.rip + (exit_info.instruction_length as u64);
                $ret true;
            },
            30u32 => {                                                    # EXIT_REASON_IO_INSTRUCTION
                self.emulate_io(vcpu, exit_info.exit_qualification);
                vcpu.guest_state.rip <- vcpu.guest_state.rip + (exit_info.instruction_length as u64);
                $ret true;
            },
            48u32 => {                                                    # EXIT_REASON_EPT_VIOLATION: do NOT advance RIP
                self.ept_violations_handled <- self.ept_violations_handled + 1u64;
                $ret true;
            },
            _ => {
                $ret false;
            }
        }
    }

    $fn:"dispatch_checked"(&mut self, &mut VirtualCpu vcpu, &mut Vm vm, VmExitInformation exit_info) -> Result[bool, HypervisorError];   # COMPUTE for pure exits; the full table below (also HLT, MSR, CR, INVLPG, external interrupt, triple fault, exception/NMI, XSETBV, EPT misconfig, PAUSE, VMCALL)
    $fn:"emulate_cpuid"(&mut self, &mut VirtualCpu vcpu) -> void {
        self.cpuid_calls_handled <- self.cpuid_calls_handled + 1u64;
        $var: u32 leaf <- vcpu.guest_state.rax as u32;
        $match: leaf {
            0x00000000u32 => {
                vcpu.guest_state.rax <- 0x0Du64;
                vcpu.guest_state.rbx <- 0x756E6547u64;                    # "Genu"
                vcpu.guest_state.rdx <- 0x49656E69u64;                    # "ineI"
                vcpu.guest_state.rcx <- 0x6C65746Eu64;                    # "ntel"
            },
            0x40000000u32 => {                                            # Hypervisor vendor leaf: max hypervisor leaf in EAX, 12-byte signature in EBX:ECX:EDX
                vcpu.guest_state.rax <- 0x40000001u64;
                vcpu.guest_state.rbx <- 0x72746556u64;                    # "Vetr"
                vcpu.guest_state.rcx <- 0x4D4D5661u64;                    # "aVMM"
                vcpu.guest_state.rdx <- 0x20202020u64;                    # "    "  => signature "VetraVMM    "
            },
            _ => {
                vcpu.guest_state.rax <- 0u64;
                vcpu.guest_state.rbx <- 0u64;
                vcpu.guest_state.rcx <- 0u64;
                vcpu.guest_state.rdx <- 0u64;
            }
        }
    }

    $fn:"emulate_io"(&mut self, &mut VirtualCpu vcpu, u64 qualification) -> void {
        self.io_instructions_handled <- self.io_instructions_handled + 1u64;
        $var: bool is_in <- (qualification & 0x08u64) != 0u64;            # bit 3: direction, 1 = IN
        $var: u16 port <- ((qualification >> 16u64) & 0xFFFFu64) as u16;
        $var: u8 size <- ((qualification & 0x07u64) as u8) + 1u8;         # bits 2:0 hold size-1 (0 = 1 byte, 1 = 2 bytes, 3 = 4 bytes)
        # Route to the device bus; unclaimed IN returns all-ones, unclaimed OUT is dropped (real-hardware behaviour for an empty port)
    }
}

# Port-I/O and MMIO device bus
$class: "DeviceBus" {
    $static $fn:"new"() -> DeviceBus;                                                                                       # COMPUTE
    $fn:"attach"(&mut self, DeviceRange range, $handle[void] device_task) -> Result[u32, HypervisorError];                  # COMPUTE; the device task receives IoAccess values over a $queue and completes each with the read value
    $fn:"dispatch"(&self, IoAccess access) -> $handle[Result[u64, HypervisorError]];                                        # ASYNC when the device is an asynchronous backend (virtio net/blk): the vCPU parks in `emulating_trap` until completion; synchronous register devices answer inline (COMPUTE)
    $fn:"detach"(&mut self, u32 handle) -> void;                                                                             # COMPUTE
}
```

### 4.1 VM-exit handling table (`dispatch_checked`, normative)

| Basic reason | Name | Advance RIP? | Required handling |
| :-: | :--- | :-: | :--- |
| 0 | Exception or NMI | no | read `VM_EXIT_INTR_INFO`; reflect exceptions to the guest (`inject`), host NMI -> host handler |
| 1 | External interrupt | no | host ISR top half runs (gate); then resume |
| 2 | Triple fault | -- | `ERR_HYPERVISOR_TRIPLE_FAULT`, vCPU -> destroyed (or VM reset if configured) |
| 7 | Interrupt window | no | inject the next queued event; clear window exiting if queue empty |
| 10 | CPUID | yes | `emulate_cpuid` (mask `VMX`/`SVM`/`HYPERVISOR` bit policy: set CPUID.1:ECX[31], hide VMX unless nested is enabled) |
| 12 | HLT | yes | `hlt_exit`: park vCPU (`halted`) until an interrupt is pending |
| 14 | INVLPG | yes | invalidate shadow/VPID entry (only without EPT) |
| 18 | VMCALL | yes | hypercall ABI (see 4.2) |
| 28 | Control-register access | yes | CR0/CR3/CR4/CR8 per qualification (only when not unrestricted/EPT) |
| 30 | I/O instruction | yes | `emulate_io` -> `DeviceBus.dispatch` |
| 31 / 32 | RDMSR / WRMSR | yes | MSR shadow store; unknown MSR -> inject `#GP(0)` (or ignore if `ignore_unknown_msrs`) |
| 33 | VM-entry failure: invalid guest state | -- | `ERR_HYPERVISOR_VM_ENTRY_INVALID_STATE` (dump VMCS) |
| 34 | VM-entry failure: MSR loading | -- | `ERR_HYPERVISOR_VM_ENTRY_INVALID_STATE` |
| 40 | PAUSE | yes | yield vCPU routine to its siblings (`$yield`) -- paravirtual spinlock aid |
| 44 | APIC access | depends | emulate LAPIC register access at `0xFEE00000 + offset` |
| 48 | EPT violation | **no** | map or emulate: see 4.3 |
| 49 | EPT misconfiguration | no | bug or MMIO fast path (`ERR_HYPERVISOR_EPT_VIOLATION` if not an MMIO range) |
| 52 | VMX-preemption timer | no | time slice up; reschedule |
| 55 | XSETBV | yes | validate XCR0 against supported features; else `#GP` |
| 62 | PML-full | no | drain 512-entry PML buffer into the dirty bitmap, reset index |

### 4.2 Hypercall ABI (VMCALL / VMMCALL)

`RAX` = hypercall number, `RBX, RCX, RDX, RSI` = arguments, result in `RAX` (0 = success, negative = error), as in KVM's ABI. Numbers `0x0000..0x00FF` are reserved for library services (`0x01` = `HC_KICK_VCPU`, `0x02` = `HC_SEND_IPI`, `0x03` = `HC_VIRTIO_NOTIFY`, `0x04` = `HC_CLOCK_PAIRING`); other numbers are forwarded to a user-registered handler or return `-38` (ENOSYS).

### 4.3 EPT violation path (the only way guest memory is demand-mapped)

`exit_qualification` bits: `0` data read, `1` data write, `2` instruction fetch, `3`/`4`/`5` the EPT entry was readable/writable/executable, `7` guest-linear-address valid, `8` access to the final translation (vs paging structure). The handler: (1) `gpa = guest_physical_address`; (2) look up `GuestMemoryRegion`; (3) RAM slot: allocate/pin the host page (or fault it in from `$tier4_zram`/`$tier5_storage` ASYNC), `map_page`, `commit_mappings`, return `true` (no RIP advance, the instruction retries); (4) device range: decode the instruction (decode-assist `exit_instruction_info`/`NRIP`, else the built-in x86 MMIO decoder `MmioDecoder`), build `IoAccess`, `DeviceBus.dispatch`, write the result into the destination register, advance RIP by the decoded length; (5) neither: inject `#PF`/abort with `ERR_HYPERVISOR_INVALID_GPA`.

---

## 5. Formal Public Export Taxonomy

```vetra
$package: $lib::virt::hypervisor;

$export: {
    $struct: {
        VmxCapabilities,
        SvmCapabilities,
        SegmentReg,
        GuestCpuState,
        HostCpuState,
        VmExitInformation,
        VmcsControlConfig,
        GuestMemoryRegion,
        DeviceRange,
        IoAccess,
        InjectedEvent,
        VcpuStats,
        $state_vcpu_created,
        $state_vcpu_vmcs_loaded,
        $state_vcpu_guest_executing,
        $state_vcpu_vm_exited,
        $state_vcpu_emulating_trap,
        $state_vcpu_halted,
        $state_vcpu_destroyed
    },
    $enum: {
        HypervisorBackend,
        EptPerm
    },
    $stmac: {
        vcpu_execution_lifecycle_fsm
    },
    $class: {
        HypervisorEngine,
        Vm,
        VirtualCpu,
        VmExitHandler,
        DeviceBus
    }
}
```

---

## 6. VM-Exit Dispatch Pipeline & Runnable Examples

### 6.1 Original minimal example
```vetra
at $env:$path::$installed <- "lib.virt.hypervisor" get {
    "HypervisorEngine", "VirtualCpu", "VmExitHandler"
}

$fn:"boot_guest_vcpu_loop"() -> bool {
    $var: HypervisorEngine hv <- HypervisorEngine.new();
    if (!hv.enable_virtualization()) {
        $ret false;
    }
    $var: VirtualCpu vcpu <- VirtualCpu.new(0u32, 0x200000u64);
    vcpu.configure_vmcs();
    $var: VmExitHandler exit_handler <- VmExitHandler.new();
    $var: VmExitInformation exit_info <- vcpu.enter_guest_execution();
    $ret exit_handler.dispatch_exit(&mut vcpu, exit_info);
}
```

### 6.2 A minimal VMM: 64 MiB guest, serial port, run until HLT (ASYNC, checked)
```vetra
at $env:$path::$installed <- "lib.virt.hypervisor" get {
    "HypervisorEngine", "Vm", "VirtualCpu", "VmExitHandler", "GuestMemoryRegion", "DeviceRange", "IoAccess",
    "EptPerm", "DeviceBus"
}

$async $fn:"run_tiny_guest"(&$buf[u8] boot_image, $queue[IoAccess] serial_tx) -> Result[u64, HypervisorError] {
    $var: HypervisorEngine hv <- HypervisorEngine.new();
    hv.enable_checked()?;
    $var: Vm vm <- hv.create_vm()?;

    # 64 MiB of RAM at GPA 0, backed by 2 MiB pages; the boot image is copied to the reset vector region.
    $var: GuestMemoryRegion ram <- GuestMemoryRegion(
        slot: 0u32, guest_phys_addr: 0u64, size_bytes: 64u64 * 1024u64 * 1024u64,
        host_virt_addr: alloc_guest_ram(64u64 * 1024u64 * 1024u64), read_only: false, log_dirty: false, page_size_log2: 21u8);
    vm.set_memory_region(ram)?;
    copy_into_guest(&vm, 0xF0000u64, boot_image);
    vm.commit_mappings();                                              # SYNC-GATE: INVEPT; nothing else in this routine is a gate

    # COM1 at ports 0x3F8..0x3FF
    vm.register_device(DeviceRange(device_id: "com1", is_mmio: false, base: 0x3F8u64, length: 8u64))?;

    $var: VirtualCpu vcpu <- vm.create_vcpu(0u32)?;
    vcpu.configure_checked(&hv.capabilities)?;
    $var: VmExitHandler h <- VmExitHandler.new();

    $var: u64 exits <- 0u64;
    while (true) {
        $var: VmExitInformation ex <- $await vcpu.run()?;              # ASYNC; the routine is parked only between exit and the next entry
        exits <- exits + 1u64;
        if (ex.exit_reason == 12u32) { $ret Ok(exits); }                # HLT: guest finished
        if (!h.dispatch_checked(&mut vcpu, &mut vm, ex)?) {
            $ret Err(HypervisorError::ERR_HYPERVISOR_UNHANDLED_VM_EXIT);
        }
    }
}
```

### 6.3 Pre-copy live migration loop (dirty log, ASYNC)
```vetra
$async $fn:"precopy_migrate"(&mut Vm vm, $queue[$buf[u8]] stream_out, u32 max_rounds, u64 stop_threshold_pages)
        -> Result[u64, HypervisorError] {
    $var: u64 sent <- 0u64;
    for (round in 0..max_rounds) {
        $var: $buf[u64] bitmap <- $await vm.dirty_log(0u32, true)?;    # one bit per 4 KiB page; clear = re-arm write protection / PML
        $var: u64 dirty <- bitmap.popcount();
        sent <- sent + send_dirty_pages(&vm, &bitmap, &stream_out);
        if (dirty < stop_threshold_pages) { break; }                    # converged: stop-and-copy phase follows
    }
    # stop-and-copy: caller pauses vCPUs, then:
    $var: $buf[u8] state <- $await vm.snapshot_state()?;
    stream_out.push(state);
    $ret Ok(sent);
}
```

---

## 7. Typed Error Model & Edge Cases (`$lib::virt::hypervisor`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `HypervisorError` -> `@error_band("E10820..E10839")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10820..E10839")
$enum: HypervisorError : u16 {
    ERR_HYPERVISOR_VMX_NOT_SUPPORTED        = 10820,   # CPUID.1:ECX.VMX == 0 or BIOS locked IA32_FEATURE_CONTROL (was ErrVmxNotSupported)
    ERR_HYPERVISOR_VMXON_FAILED             = 10821,   # VMXON failed (non-4KiB-aligned or CR4.VMXE unset) (was ErrVmxonFailed)
    ERR_HYPERVISOR_VMCS_INVALID_POINTER     = 10822,   # VMPTRLD / VMCLEAR failed (VMfailInvalid / VMfailValid) (was ErrVmcsInvalidPointer)
    ERR_HYPERVISOR_VM_ENTRY_INVALID_STATE   = 10823,   # VM-entry failed due to invalid guest/host VMCS field; instruction-error number in the diagnostic (was ErrVmEntryInvalidState(u32))
    ERR_HYPERVISOR_EPT_VIOLATION            = 10824,   # Unhandled guest physical address fault; GPA in the diagnostic (was ErrEptViolation(u64))
    ERR_HYPERVISOR_TRIPLE_FAULT             = 10825,   # Guest triple-faulted; vCPU halted (was ErrTripleFault)
    ERR_HYPERVISOR_UNHANDLED_VM_EXIT        = 10826,   # basic exit reason in the diagnostic (was ErrUnhandledVmExit(u32))
    ERR_HYPERVISOR_SVM_NOT_SUPPORTED        = 10827,   # CPUID 8000_0001h ECX.SVM == 0 or VM_CR.SVMDIS set
    ERR_HYPERVISOR_VMCB_INVALID             = 10828,   # VMRUN returned VMEXIT_INVALID (illegal VMCB consistency checks)
    ERR_HYPERVISOR_MEMORY_REGION_OVERLAP    = 10829,   # set_memory_region overlaps an existing slot or is unaligned to 4 KiB
    ERR_HYPERVISOR_INVALID_GPA              = 10830,   # access outside RAM and device ranges
    ERR_HYPERVISOR_INVALID_VCPU_STATE       = 10831,   # operation not legal in the current vcpu_execution_lifecycle_fsm state
    ERR_HYPERVISOR_MSR_ACCESS_DENIED        = 10832,   # unknown/forbidden MSR (a #GP is injected unless ignore_unknown_msrs)
    ERR_HYPERVISOR_DEVICE_CONFLICT          = 10833,   # PIO/MMIO range overlaps an attached device
    ERR_HYPERVISOR_BACKEND_UNAVAILABLE      = 10834,   # /dev/kvm absent or not permitted, WHP/HVF not available, or a control not supported by a host-mediated backend
    ERR_HYPERVISOR_MIGRATION_FAILED         = 10835,   # dirty log / state serialization failure
    ERR_HYPERVISOR_NESTED_UNSUPPORTED       = 10836,   # nested virtualization requested but the host does not expose VMX/SVM to this VM
    ERR_HYPERVISOR_EMULATION_FAILED         = 10837,   # instruction decoder could not emulate the faulting MMIO instruction
    ERR_HYPERVISOR_CAPABILITY_DENIED        = 10838,   # missing $cap_* token (capability trap)
    ERR_HYPERVISOR_INTERNAL                 = 10839
}

$fn:"hypervisor_error_message"(HypervisorError err) -> string;
$fn:"hypervisor_error_is_fatal_for_vm"(HypervisorError err) -> bool;   # TRIPLE_FAULT, VM_ENTRY_INVALID_STATE, VMCB_INVALID, UNHANDLED_VM_EXIT(strict)
```

All 20 codes of the band are used. Variants that carried payloads (`ErrVmEntryInvalidState(u32)`, `ErrEptViolation(u64)`, `ErrUnhandledVmExit(u32)`) now carry them in the structured diagnostic attached to the returned `Err` (explicit-discriminant variants cannot hold payloads).


> **PENDING CONVENTION (R2-H1-04)**: conventions forbid mixing explicit discriminants with payloads (`oop-and-meta-programming.md` §enum rules), so the payload-carrying variants of the original draft keep their data in a structured error diagnostic attached to the returned `Err` (documented here as the "structured diagnostic"); a normative `$diag` attachment API for error values is not yet defined.

**Edge cases**:
- `VMXON` and `VMCS` physical regions MUST be 4 KiB-aligned (`phys & 0xFFF == 0`), write-back cacheable (`IA32_VMX_BASIC[53:50]` = 6), and stamped with `vmcs_revision_id` at byte offset `0` (bit 31 must be 0) before `VMPTRLD`.
- On `EXIT_REASON_CPUID` (`10`) and `EXIT_REASON_IO_INSTRUCTION` (`30`), `VmExitHandler.dispatch_exit` MUST advance `vcpu.guest_state.rip += exit_info.instruction_length` before `VMRESUME`; failing to advance `RIP` causes an infinite VM-exit loop.
- On `EXIT_REASON_EPT_VIOLATION` (`48`), do **not** advance `RIP`—map the backing host physical frame in EPT and re-execute the faulting guest instruction. (For emulated MMIO the VMM *does* advance RIP after emulating, by the decoded instruction length.)
- **I/O size field**: `exit_qualification[2:0]` is *size minus one* (`0` = 1 byte, `1` = 2 bytes, `3` = 4 bytes); `size = (q & 7) + 1`. The original draft's `size = q & 7` was off by one.
- **CR0/CR4 fixed bits**: before `VMXON`, CR0 and CR4 must satisfy `(cr & fixed0) == fixed0` and `(cr & ~fixed1) == 0` (MSRs `0x486`..`0x489`); CR4.VMXE must be set. With *unrestricted guest* the guest may run with CR0.PE=0 / PG=0 (real mode), which is what the reset state needs.
- **Reset state**: a vCPU created by `GuestCpuState.reset_state()` has `rip = 0xFFF0`, `CS = {selector 0xF000, base 0xFFFF0000, limit 0xFFFF}`, `cr0 = 0x60000010` (CD|NW|ET), `cr4 = 0`, `rflags = 0x2`, `dr7 = 0x400`, `rdx = CPUID.1:EAX` (processor signature), `efer = 0`. (The original draft's `cr4 = 0x20` set PAE in the reset state, which real hardware does not.) The guest's first instruction is fetched at `0xFFFFFFF0` (CS.base + RIP) -- the boot image must be mapped at the top of the 32-bit space.
- **Nested virtualization**: a guest `VMXON` is a VM exit (reason 27); without nested support the VMM injects `#UD` and hides CPUID.1:ECX.VMX. With nested support (`Kvm` backend `KVM_CAP_NESTED_STATE`) vmcs12 shadows are required and are not implemented by `BareMetalVmx` (ERR_HYPERVISOR_NESTED_UNSUPPORTED).
- **Posted-interrupt race**: `kick` while the target vCPU is in non-root mode sends the posted-interrupt notification vector (`PINV`); if the vCPU exited before the IPI arrives the interrupt remains in the PIR and is merged on the next entry, so no interrupt is lost, but one extra spurious exit is possible.
- **Dirty-log granularity**: PML logs 4 KiB GPAs only; large EPT mappings (2 MiB/1 GiB) with `log_dirty` are split to 4 KiB on first write-protect. Migration thus costs EPT memory (`~8 B / 4 KiB = 0.2%` of RAM).
- **Memory ordering**: updating EPT entries and then `commit_mappings` (INVEPT) is mandatory before the next `VMRESUME` on *every* pCPU that may hold stale translations; skipping the shootdown yields stale-GPA bugs that appear as rare guest memory corruption.
- **Security**: the VMM must treat guest-controlled values (I/O data, MMIO decode results, descriptor addresses handed to devices) as hostile; confidential guests are handled in [`lib-virt-enclave-library.md`](lib-virt-enclave-library.md), where the host cannot read guest memory at all.

---

## 8. Thread-Safety, Ownership, Execution Class & Complexity Summary

| Type | Send | Sync | Ownership | Time Complexity | Exec |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `HypervisorEngine` | yes | yes | Owns `VMXON` per-CPU regions | `O(1)` probe/enable (`O(#pCPUs)` for per-CPU enable) | COMPUTE |
| `Vm` | yes | yes (EPT edits under a per-VM lock; reads wait-free via RCU-style table swap) | Owns EPT/NPT tables, memory-region table, device bus | `O(1)` map; `O(log R)` region lookup; `commit_mappings` = INVEPT + `O(#running vCPUs)` IPIs | COMPUTE; `commit_mappings` SYNC-GATE; `dirty_log`/`snapshot` ASYNC |
| `VirtualCpu` | yes (only when VMCS `VMCLEAR`ed) | no (pinned to executing pCPU) | Owns 4 KiB VMCS & register state | `O(1)` `VMLAUNCH`/`VMRESUME` | `run` ASYNC; rest COMPUTE |
| `VmExitHandler` | yes | no | Owns exit counters & device map | `O(1)` exit dispatch | COMPUTE |
| `DeviceBus` | yes | yes (immutable range tree swapped atomically) | Owns device registrations | `O(log D)` lookup | COMPUTE; async devices ASYNC |

---

## 9. Equivalent Features in Other Languages / Systems

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| VT-x / SVM / KVM vCPU | Linux KVM (`ioctl(KVM_RUN)`), Xen, bhyve `vmm(4)` | none | `kvm-ioctls` / `x86::vmx` / `rust-vmm` | none | `HypervisorEngine`, `VirtualCpu` |
| VM-Exit dispatch | QEMU/KVM `kvm_cpu_exec` | none | `rust-vmm` `VcpuFd::run` -> `VcpuExit` | none | `VmExitHandler` |
| Guest memory mapping | `KVM_SET_USER_MEMORY_REGION` | none | `vm-memory`, `kvm-bindings` | none | `Vm.set_memory_region` |
| Device bus (PIO/MMIO) | QEMU `MemoryRegion`, `ioeventfd` | none | `vm-device`, `vm-superio` | none | `DeviceBus` |
| Dirty-page logging / migration | `KVM_GET_DIRTY_LOG`, `KVM_CLEAR_DIRTY_LOG` | none | `kvm-ioctls::get_dirty_log` | none | `Vm.dirty_log` |
| Interrupt injection | `KVM_INTERRUPT`, `KVM_IRQ_LINE`, irqfd | none | `kvm-ioctls` `set_irq_line`, `register_irqfd` | none | `VirtualCpu.inject` |
| Windows / macOS | WHP (`WHvRunVirtualProcessor`), `Hypervisor.framework` (`hv_vcpu_run`) | `pywhp` | `whp`, `applevisor` | none | `HypervisorBackend::Whp` / `Hvf` |
| microVM VMM | Firecracker, cloud-hypervisor, crosvm (Rust) | none | Firecracker, cloud-hypervisor | none | built on this + [`lib-virt-virtio-library.md`](lib-virt-virtio-library.md) |
| Hypercall ABI | KVM hypercalls (`KVM_HC_*`), Hyper-V TLFS | none | none | none | §4.2 |

Not provided: full-system device emulation (QEMU machine models, PCI/ACPI tables -- only the paravirtual set of the virtio library plus a UART/RTC/IOAPIC/LAPIC kit), binary translation / TCG, Xen PV mode, vGPU/SR-IOV passthrough (VFIO; see [`std-driver-library.md`](../../std/systems/std-driver-library.md)), nested vmcs12 emulation on `BareMetalVmx`, Hyper-V enlightenments beyond the `0x40000000` hypervisor-CPUID leaf, IBM/PowerVM and s390x SIE.

---

## 10. Performance & Platform Notes

- **VPID & EPT**: Enabling `enable_vpid: true` and `enable_ept: true` eliminates full TLB flushes on `VMRESUME` / `VM-Exit`, cutting vCPU exit round-trip overhead to `~400–900` cycles on modern Intel/AMD silicon. A `CPUID` round trip (the standard microbenchmark) costs `~1,000–1,500` cycles on Intel (VMX transition ~600 + exit handling) and `~1,200` on AMD.
- **Migrating vCPUs**: Before migrating a `VirtualCpu` to a different physical core, execute `VMCLEAR` on the source pCPU so cached VMCS state is flushed to DRAM.
- **Exit avoidance**: enable MSR bitmaps (only intercept `IA32_APIC_BASE`, `IA32_TSC_DEADLINE`, `IA32_EFER` writes etc.), I/O bitmaps limited to emulated ports, APICv with posted interrupts (removes the exit for EOI and most IPIs, `~50-70%` fewer exits on network-heavy guests), PAUSE-loop exiting for lock-holder preemption, and `ioeventfd`/`irqfd`-style doorbells for virtio so a queue notification does not require a full MMIO decode.
- **Huge pages**: back guest RAM with 2 MiB pages (`page_size_log2 = 21`) -- an EPT walk of a 4 KiB mapping touches up to 24 memory references (5-level worst case 35), 2 MiB mappings cut it to 15-ish and reduce EPT tables to `0.2%` of RAM / 512.
- **Timers**: use the VMX-preemption timer for scheduling quanta (no host timer interrupt needed) and `TSC offsetting` + `TSC scaling` to present a stable guest TSC across migration between hosts of different frequency.
- **Architectures**: x86-64 has two engines (VMX/SVM). On ARM64 the host-mediated `Hvf` and `Kvm` backends are available (stage-2 translation + GICv3 list registers); the `BareMetal*` backends are x86-64 only. ARM64 SVE/SME state is part of the vCPU snapshot when the host exposes it; SVE vector length changes require `KVM_ARM_VCPU_FINALIZE`.
- **Host requirements**: Intel VT-x with EPT (Nehalem+), AMD-V with NPT (Barcelona+); `IA32_FEATURE_CONTROL` must have the lock bit and VMXON-outside-SMX enable bit set by firmware, otherwise `ERR_HYPERVISOR_VMX_NOT_SUPPORTED`.

---

## 11. Testing & Benchmark Guidance

- Test `VmExitHandler` unit logic (`CPUID` leaves `0x0`, `0x40000000`, `IO` port decode with the size-minus-one rule, `EPT` violation, RIP advance rules) in userspace without ring-0 hardware, and run full `VMLAUNCH` boot tests under nested KVM (`-cpu host,+vmx`). On hosts without nested virtualization (including most VPS guests), hardware tests `SKIP` with a diagnostic; they must never fail the suite.
- Mandatory test matrix: (1) exit-reason dispatch table covers every row of §4.1 (golden table), (2) I/O qualification decoding for all sizes/directions, (3) VMCS control adjustment `(desired | allowed0) & allowed1` against recorded capability MSR sets (Intel Skylake, Zen 3, Sapphire Rapids), (4) EPT map/protect/translate property test against a software oracle, (5) dirty-log correctness after random guest writes, (6) injection queue ordering (NMI > exception > interrupt), (7) triple-fault classification.

```vetra
$test: "io_qualification_decodes_size_minus_one" {
    $var: VmExitHandler h <- VmExitHandler.new();
    $var: VirtualCpu v <- VirtualCpu.new(0u32, 0x1000u64);
    # IN, size 4 (field value 3), port 0x3F8: qualification = (0x3F8 << 16) | (1 << 3) | 3
    $var: u64 q <- (0x3F8u64 << 16u64) | (1u64 << 3u64) | 3u64;
    h.emulate_io(&mut v, q);
    assert(h.io_instructions_handled == 1u64);
    assert(decode_io_qualification(q) == (0x3F8u16, true, 4u8));      # (port, is_in, size_bytes)
}

$test: "cpuid_hypervisor_leaf_signature" {
    $var: VmExitHandler h <- VmExitHandler.new();
    $var: VirtualCpu v <- VirtualCpu.new(0u32, 0x1000u64);
    v.guest_state.rax <- 0x40000000u64;
    h.emulate_cpuid(&mut v);
    $var: $buf[u8, 12] sig <- bytes_of_regs(v.guest_state.rbx, v.guest_state.rcx, v.guest_state.rdx);
    assert(sig == "VetraVMM    ".as_bytes());
}

$test: "ept_violation_does_not_advance_rip" {
    $var: VmExitHandler h <- VmExitHandler.new();
    $var: VirtualCpu v <- VirtualCpu.new(0u32, 0x1000u64);
    v.guest_state.rip <- 0x1000u64;
    $var: bool ok <- h.dispatch_exit(&mut v, VmExitInformation(exit_reason: 48u32, exit_qualification: 0x182u64,
        guest_linear_address: 0u64, guest_physical_address: 0x2000u64, instruction_length: 3u32, instruction_info: 0u32,
        injected_event_pending: false));
    assert(ok && v.guest_state.rip == 0x1000u64);
}

$bench: "vmexit_cpuid_roundtrip_cycles"(iterations: 1000000, warmup: 10000) {
    black_box(guest_cpuid_loop_exit_cycles());                        # runs only when a hardware backend is present; otherwise reported as SKIP
}
$bench: "ept_violation_resolution_4k"(iterations: 100000, warmup: 1000) {
    black_box(resolve_ept_fault_4k(&mut vm_bench, next_gpa()));
}
```

> **PENDING CONVENTION (R2-H1-03)**: `GuestCpuState.reset_state()`, `VmcsControlConfig.defaults()`, `decode_io_qualification`, `bytes_of_regs` and `alloc_guest_ram` are helper names used by examples/tests; they follow the dominant sibling `new`/`defaults` constructor idiom and must be defined with the types (unverified identifiers, see follow-up A5).

- Benchmark VM-exit round-trip cycles (`CPUID` microbenchmark), `EPT` page-fault resolution latency (4 KiB and 2 MiB), `dirty_log` throughput (pages/s), and idle-vCPU wake latency (interrupt injection to guest RIP advance).

---

## 12. Addendum Export Declarations (`$export`)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { HypervisorError };
    $fn: { hypervisor_error_message, hypervisor_error_is_fatal_for_vm }
}
```
