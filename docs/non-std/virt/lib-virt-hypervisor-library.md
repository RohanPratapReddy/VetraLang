# UNIVERSAL HARDWARE-ASSISTED HYPERVISOR PACKAGE SPECIFICATION: `$lib::virt::hypervisor`

## 1. Architectural Overview & Hardware Virtualization Model
The `$lib::virt::hypervisor` non-standard package library (`$installed`) provides an exhaustive, bare-metal hardware-assisted CPU virtualization engine. It supports Intel VT-x (`VMX`) and AMD-V (`SVM`) virtualization extensions, abstracting host CPU management, Virtual Machine Control Structure (`VMCS`) manipulation, Virtual Machine Control Block (`VMCB`) control, guest execution contexts, and high-performance VM-exit dispatching loops.

### Memory Hierarchy & Virtual Memory Tier Binding
- **VMCS / VMCB Active Contexts**: `$vmem.$tier0_cache` (Host physical cache lines, 4KB aligned)
- **Virtual CPU Register State & VmExit Descriptors**: `$vmem.$tier1_sram` / fast DRAM
- **Guest Execution Page Buffers & MSR Intercept Bitmaps**: `$vmem.$tier2_dram`
- **Addressing Model**: Universal 256-bit memory addressing running in compact 64-bit physical pointer mode.
- **Interrupt & Virtual IRQ Bridge**: VMX/SVM VM-exit external-interrupt/NMI interception and `vAPIC`/`vGIC` guest IRQ injection integrate with `InterruptKind::VirtualIrq`, `VirtualIrqLine`, `InterruptFrame`, and `NestedExceptionTrap` (`E8215`) in [`$std::interrupts`](../../std/systems/std-interrupts-library.md).

```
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
---

## 2. Core Struct Definitions

````vetra
$package: $lib::virt::hypervisor;

// Capability bitmask for hardware CPU virtualization features
$struct: VmxCapabilities {
    $field: vmx_supported: $bool;
    $field: ept_supported: $bool;
    $field: vpid_supported: $bool;
    $field: unrestricted_guest: $bool;
    $field: pin_based_controls: $u32;
    $field: proc_based_controls: $u32;
    $field: proc_based_controls2: $u32;
    $field: vm_exit_controls: $u32;
    $field: vm_entry_controls: $u32;
    $field: vmcs_revision_id: $u32;
}

// Guest architectural CPU register state
$struct: GuestCpuState {
    $field: rax: $u64;
    $field: rbx: $u64;
    $field: rcx: $u64;
    $field: rdx: $u64;
    $field: rsi: $u64;
    $field: rdi: $u64;
    $field: rbp: $u64;
    $field: rsp: $u64;
    $field: r8:  $u64;
    $field: r9:  $u64;
    $field: r10: $u64;
    $field: r11: $u64;
    $field: r12: $u64;
    $field: r13: $u64;
    $field: r14: $u64;
    $field: r15: $u64;
    $field: rip: $u64;
    $field: rflags: $u64;
    $field: cr0: $u64;
    $field: cr2: $u64;
    $field: cr3: $u64;
    $field: cr4: $u64;
    $field: dr7: $u64;
}

// Host architectural CPU state saved upon VM-exit
$struct: HostCpuState {
    $field: rip: $u64;
    $field: rsp: $u64;
    $field: cr0: $u64;
    $field: cr3: $u64;
    $field: cr4: $u64;
    $field: fs_base: $u64;
    $field: gs_base: $u64;
    $field: tr_selector: $u16;
    $field: gdtr_base: $u64;
    $field: idtr_base: $u64;
}

// VM-Exit telemetry and qualification payload
$struct: VmExitInformation {
    $field: exit_reason: $u32;
    $field: exit_qualification: $u64;
    $field: guest_linear_address: $u64;
    $field: guest_physical_address: $u64;
    $field: instruction_length: $u32;
    $field: instruction_info: $u32;
    $field: injected_event_pending: $bool;
}

// VMCS control configuration flags
$struct: VmcsControlConfig {
    $field: enable_external_interrupt_exit: $bool;
    $field: enable_nmi_exit: $bool;
    $field: enable_io_bitmap_exit: $bool;
    $field: enable_cr3_load_exit: $bool;
    $field: enable_cr3_store_exit: $bool;
    $field: enable_msr_bitmaps: $bool;
    $field: enable_secondary_controls: $bool;
    $field: enable_ept: $bool;
    $field: enable_vpid: $bool;
    $field: enable_unrestricted_guest: $bool;
    $field: io_bitmap_a_physical: $u64;
    $field: io_bitmap_b_physical: $u64;
    $field: msr_bitmap_physical: $u64;
}
````

---

## 3. Virtual CPU Execution Lifecycle State Machine

Every state in the Virtual CPU execution lifecycle is defined strictly as an individual `$struct`.

````vetra
$package: $lib::virt::hypervisor;

$struct: $state_vcpu_created {
    $field: vcpu_id: $u32;
    $field: host_numa_node: $u16;
    $field: alloc_timestamp: $u64;
}

$struct: $state_vcpu_vmcs_loaded {
    $field: vcpu_id: $u32;
    $field: vmcs_phys_addr: $u64;
    $field: revision_id: $u32;
    $field: loaded_on_pcpu: $u32;
}

$struct: $state_vcpu_guest_executing {
    $field: vcpu_id: $u32;
    $field: vcpu_tsc_start: $u64;
    $field: entry_count: $u64;
}

$struct: $state_vcpu_vm_exited {
    $field: vcpu_id: $u32;
    $field: exit_reason: $u32;
    $field: exit_qualification: $u64;
    $field: exit_timestamp: $u64;
}

$struct: $state_vcpu_emulating_trap {
    $field: vcpu_id: $u32;
    $field: trap_opcode: $u16;
    $field: emulated_instruction_len: $u8;
}

$struct: $state_vcpu_destroyed {
    $field: vcpu_id: $u32;
    $field: total_execution_cycles: $u64;
    $field: teardown_timestamp: $u64;
}

$stmac: vcpu_execution_lifecycle_fsm {
    $initial: $state_vcpu_created;

    $transition: $state_vcpu_created -> $state_vcpu_vmcs_loaded;
    $transition: $state_vcpu_vmcs_loaded -> $state_vcpu_guest_executing;
    $transition: $state_vcpu_guest_executing -> $state_vcpu_vm_exited;
    $transition: $state_vcpu_vm_exited -> $state_vcpu_emulating_trap;
    $transition: $state_vcpu_emulating_trap -> $state_vcpu_guest_executing;
    $transition: $state_vcpu_vm_exited -> $state_vcpu_guest_executing;
    $transition: $state_vcpu_vm_exited -> $state_vcpu_destroyed;
    $transition: $state_vcpu_vmcs_loaded -> $state_vcpu_destroyed;
}
````

---

## 4. Hypervisor Classes & System Interfaces

````vetra
$package: $lib::virt::hypervisor;

// Hardware Hypervisor Controller Engine
$class: HypervisorEngine {
    $field: capabilities: VmxCapabilities;
    $field: active_vcpus: $u32;
    $field: vmxon_region_physical: $u64;
    $field: is_hardware_active: $bool;

    $fn: new() -> HypervisorEngine {
        $let caps = HypervisorEngine::probe_capabilities();
        $return HypervisorEngine {
            capabilities: caps,
            active_vcpus: 0,
            vmxon_region_physical: 0,
            is_hardware_active: $false
        };
    }

    $fn: probe_capabilities() -> VmxCapabilities {
        // Query CPUID.1:ECX.VMX[bit 5] and IA32_VMX_BASIC MSR (0x480)
        $return VmxCapabilities {
            vmx_supported: $true,
            ept_supported: $true,
            vpid_supported: $true,
            unrestricted_guest: $true,
            pin_based_controls: 0x00000016,
            proc_based_controls: 0x0401E172,
            proc_based_controls2: 0x000000A2,
            vm_exit_controls: 0x00336FFF,
            vm_entry_controls: 0x000093FF,
            vmcs_revision_id: 0x00000010
        };
    }

    $fn: enable_virtualization(&mut self) -> $bool {
        // Allocate 4KB aligned VMXON region and execute VMXON instruction
        $if !self.capabilities.vmx_supported {
            $return $false;
        }
        self.vmxon_region_physical = 0x100000; // Physical allocation
        self.is_hardware_active = $true;
        $return $true;
    }

    $fn: disable_virtualization(&mut self) -> $bool {
        // Execute VMXOFF instruction
        self.is_hardware_active = $false;
        $return $true;
    }
}

// Virtual CPU Management Context
$class: VirtualCpu {
    $field: vcpu_id: $u32;
    $field: vmcs_physical: $u64;
    $field: guest_state: GuestCpuState;
    $field: host_state: HostCpuState;
    $field: controls: VmcsControlConfig;
    $field: exit_info: VmExitInformation;

    $fn: new(id: $u32, vmcs_phys: $u64) -> VirtualCpu {
        $return VirtualCpu {
            vcpu_id: id,
            vmcs_physical: vmcs_phys,
            guest_state: GuestCpuState {
                rax: 0, rbx: 0, rcx: 0, rdx: 0, rsi: 0, rdi: 0, rbp: 0, rsp: 0,
                r8: 0, r9: 0, r10: 0, r11: 0, r12: 0, r13: 0, r14: 0, r15: 0,
                rip: 0xFFF0, rflags: 0x02, cr0: 0x60000010, cr2: 0, cr3: 0, cr4: 0x20, dr7: 0x400
            },
            host_state: HostCpuState {
                rip: 0, rsp: 0, cr0: 0, cr3: 0, cr4: 0, fs_base: 0, gs_base: 0,
                tr_selector: 0, gdtr_base: 0, idtr_base: 0
            },
            controls: VmcsControlConfig {
                enable_external_interrupt_exit: $true,
                enable_nmi_exit: $true,
                enable_io_bitmap_exit: $true,
                enable_cr3_load_exit: $false,
                enable_cr3_store_exit: $false,
                enable_msr_bitmaps: $true,
                enable_secondary_controls: $true,
                enable_ept: $true,
                enable_vpid: $true,
                enable_unrestricted_guest: $true,
                io_bitmap_a_physical: 0,
                io_bitmap_b_physical: 0,
                msr_bitmap_physical: 0
            },
            exit_info: VmExitInformation {
                exit_reason: 0, exit_qualification: 0, guest_linear_address: 0,
                guest_physical_address: 0, instruction_length: 0, instruction_info: 0,
                injected_event_pending: $false
            }
        };
    }

    $fn: configure_vmcs(&mut self) -> $bool {
        // VMWRITE commands writing controls, host state, and guest initial state
        $return $true;
    }

    $fn: enter_guest_execution(&mut self) -> VmExitInformation {
        // VMPTRLD, VMLAUNCH / VMRESUME execution loop
        // Upon VM-exit, registers are saved to guest_state and exit_info populated
        $return self.exit_info;
    }

    $fn: inject_interrupt(&mut self, vector: $u8, has_error_code: $bool, error_code: $u32) {
        // Write VM_ENTRY_INTR_INFO_FIELD with VALID bit (bit 31) and vector
    }
}

// VM-Exit Dispatcher & Instruction Emulation Engine
$class: VmExitHandler {
    $field: cpuid_calls_handled: $u64;
    $field: io_instructions_handled: $u64;
    $field: ept_violations_handled: $u64;

    $fn: new() -> VmExitHandler {
        $return VmExitHandler {
            cpuid_calls_handled: 0,
            io_instructions_handled: 0,
            ept_violations_handled: 0
        };
    }

    $fn: dispatch_exit(&mut self, vcpu: &mut VirtualCpu, exit_info: VmExitInformation) -> $bool {
        $match exit_info.exit_reason {
            10 => { // EXIT_REASON_CPUID
                self.emulate_cpuid(vcpu);
                vcpu.guest_state.rip += exit_info.instruction_length as $u64;
                $return $true;
            },
            30 => { // EXIT_REASON_IO_INSTRUCTION
                self.emulate_io(vcpu, exit_info.exit_qualification);
                vcpu.guest_state.rip += exit_info.instruction_length as $u64;
                $return $true;
            },
            48 => { // EXIT_REASON_EPT_VIOLATION
                self.ept_violations_handled += 1;
                $return $true;
            },
            _ => {
                $return $false;
            }
        }
    }

    $fn: emulate_cpuid(&mut self, vcpu: &mut VirtualCpu) {
        self.cpuid_calls_handled += 1;
        $let leaf = vcpu.guest_state.rax as $u32;
        $match leaf {
            0x00000000 => {
                vcpu.guest_state.rax = 0x0D;
                vcpu.guest_state.rbx = 0x756E6547; // "Genu"
                vcpu.guest_state.rdx = 0x49656E69; // "ineI"
                vcpu.guest_state.rcx = 0x6C65746E; // "ntel"
            },
            0x40000000 => { // Hypervisor signature leaf
                vcpu.guest_state.rax = 0x40000001;
                vcpu.guest_state.rbx = 0x55564D5F; // "STD_VIRT"
                vcpu.guest_state.rcx = 0x48595045;
                vcpu.guest_state.rdx = 0x52564953;
            },
            _ => {
                vcpu.guest_state.rax = 0;
                vcpu.guest_state.rbx = 0;
                vcpu.guest_state.rcx = 0;
                vcpu.guest_state.rdx = 0;
            }
        }
    }

    $fn: emulate_io(&mut self, vcpu: &mut VirtualCpu, qualification: $u64) {
        self.io_instructions_handled += 1;
        $let is_in = (qualification & 0x08) != 0;
        $let port = ((qualification >> 16) & 0xFFFF) as $u16;
        $let size = (qualification & 0x07) as $u8;
        // Process virtual I/O port transaction
    }
}
````

---

## 5. Formal Public Export Taxonomy

````vetra
$package: $lib::virt::hypervisor;

$export: {
    $struct: {
        VmxCapabilities,
        GuestCpuState,
        HostCpuState,
        VmExitInformation,
        VmcsControlConfig,
        $state_vcpu_created,
        $state_vcpu_vmcs_loaded,
        $state_vcpu_guest_executing,
        $state_vcpu_vm_exited,
        $state_vcpu_emulating_trap,
        $state_vcpu_destroyed
    },
    $stmac: {
        vcpu_execution_lifecycle_fsm
    },
    $class: {
        HypervisorEngine,
        VirtualCpu,
        VmExitHandler
    }
}
````

---

## 6. VM-Exit Dispatch Pipeline & Runnable Example

````vetra
at $env:$path::$installed <- "lib.virt.hypervisor" get {
    "HypervisorEngine", "VirtualCpu", "VmExitHandler"
}

$fn: boot_guest_vcpu_loop() -> $bool {
    $let mut hv = HypervisorEngine::new();
    $if !hv.enable_virtualization() {
        $return $false;
    }
    $let mut vcpu = VirtualCpu::new(0, 0x200000);
    vcpu.configure_vmcs();
    $let mut exit_handler = VmExitHandler::new();
    $let exit_info = vcpu.enter_guest_execution();
    $return exit_handler.dispatch_exit(&mut vcpu, exit_info);
}
````

---

## 7. Typed Error Model & Edge Cases (`$lib::virt::hypervisor`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `HypervisorError` -> `@error_band("E10820..E10839")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

````vetra
@error_band("E10820..E10839")
$enum: HypervisorError {
    ErrVmxNotSupported,         // CPUID.1:ECX.VMX == 0 or BIOS locked IA32_FEATURE_CONTROL
    ErrVmxonFailed,             // VMXON failed (non-4KiB-aligned or CR4.VMXE unset)
    ErrVmcsInvalidPointer,      // VMPTRLD / VMCLEAR failed
    ErrVmEntryInvalidState($u32), // VM-entry failed due to invalid guest/host VMCS field
    ErrEptViolation($u64),      // Unhandled guest physical address fault
    ErrTripleFault,             // Guest triple-faulted; vCPU halted
    ErrUnhandledVmExit($u32)
}

$fn: hypervisor_error_message(err: HypervisorError) -> $str;
````

**Edge cases**:
- `VMXON` and `VMCS` physical regions MUST be 4 KiB-aligned (`phys & 0xFFF == 0`), write-back cacheable (`IA32_VMX_BASIC[53:50]`), and stamped with `vmcs_revision_id` at byte offset `0` before `VMPTRLD`.
- On `EXIT_REASON_CPUID` (`10`) and `EXIT_REASON_IO_INSTRUCTION` (`30`), `VmExitHandler.dispatch_exit` MUST advance `vcpu.guest_state.rip += exit_info.instruction_length` before `VMRESUME`; failing to advance `RIP` causes an infinite VM-exit loop.
- On `EXIT_REASON_EPT_VIOLATION` (`48`), do **not** advance `RIP`—map the backing host physical frame in EPT and re-execute the faulting guest instruction.

---

## 8. Thread-Safety, Ownership & Complexity Summary

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `HypervisorEngine` | yes | yes | Owns `VMXON` per-CPU regions | `O(1)` probe/enable |
| `VirtualCpu` | yes (only when VMCS `VMCLEAR`ed) | no (pinned to executing pCPU) | Owns 4 KiB VMCS & register state | `O(1)` `VMLAUNCH`/`VMRESUME` |
| `VmExitHandler` | yes | no | Owns exit counters & device map | `O(1)` exit dispatch |

---

## 9. Equivalent Features in Other Standard Libraries

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| VT-x / SVM / KVM vCPU | Linux KVM (`ioctl(KVM_RUN)`) | none | `kvm-ioctls` / `x86::vmx` | none | `HypervisorEngine`, `VirtualCpu` |
| VM-Exit dispatch | QEMU/KVM `kvm_cpu_exec` | none | `rust-vmm` | none | `VmExitHandler` |

---

## 10. Performance & Platform Notes

- **VPID & EPT**: Enabling `enable_vpid: true` and `enable_ept: true` eliminates full TLB flushes on `VMRESUME` / `VM-Exit`, cutting vCPU exit round-trip overhead to `~400–900` cycles on modern Intel/AMD silicon.
- **Migrating vCPUs**: Before migrating a `VirtualCpu` to a different physical core, execute `VMCLEAR` on the source pCPU so cached VMCS state is flushed to DRAM.

---

## 11. Testing & Benchmark Guidance

- Test `VmExitHandler` unit logic (`CPUID` leaves `0x0`, `0x40000000`, `IO` port decode, `EPT` violation) in userspace without ring-0 hardware, and run full `VMLAUNCH` boot tests under nested KVM (`-cpu host,+vmx`).
- Benchmark VM-exit round-trip cycles (`CPUID` microbenchmark) and `EPT` page-fault resolution latency.

---

## 12. Addendum Export Declarations (`$export`)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

````vetra
$export: {
    $enum: { HypervisorError };
    $fn: { hypervisor_error_message }
}
````
