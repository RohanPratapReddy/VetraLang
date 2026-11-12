# UNIVERSAL FIRMWARE, ACPI & HARDWARE POWER MANAGEMENT LIBRARY ($std::firmware)

- **NOTE**: This specification defines the complete Universal Firmware, ACPI & Hardware Power Management Library (`$std::firmware`, aliased as `$std::sys::pwr`). It provides Multiboot2/UEFI memory map handovers, ACPI table parsing (RSDP, XSDT, MADT, DSDT), CPU sleep states (S0–S5), dynamic frequency scaling (DVFS), and hardware watchdog kick registers. For cross-target linker script generation, ELF bloat/stack analysis, CMSIS-SVD codegen, MCUboot signing, SWD/RTT/`defmt`, WCET, and QEMU/Renode HIL tooling, see [`$std::devtools::firmware`](../devtools/std-devtools-firmware-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::firmware` operates at the boundary between bare-metal firmware and operating system power governors:

| Sub-Namespace               | Core Responsibilities                                                             | Memory Tier Binding                |
| :-------------------------- | :-------------------------------------------------------------------------------- | :--------------------------------- |
| **`$std::firmware::boot`**  | Multiboot2 & UEFI memory map handover, linear framebuffer discovery               | Bootloader Memory Pages            |
| **`$std::firmware::acpi`**  | ACPI table discovery and parsing (RSDP, XSDT, MADT, FADT, DSDT)                   | `$vmem.$tier1_sram` / ROM BIOS     |
| **`$std::firmware::power`** | ACPI Sleep States (S0–S5), CPU C-states (idle), P-states (DVFS frequency scaling) | CPU Model Specific Registers (MSR) |
| **`$std::firmware::wdt`**   | Hardware Watchdog Timer refresh registers, panic crash-dump triggering            | Hardware Watchdog Registers        |

- **Interrupt Controller & Watchdog NMI Bridge**: ACPI `MADT` LAPIC/IOAPIC discovery (`parse_madt_lapic_ids`), hardware Watchdog NMI crash-dump triggers (`NonMaskableFault` `E8208`), and S0–S5 wake IRQs integrate directly with `LocalApic`, `IoApic`, `IdtBuilder`, and `cpu_halt_until_irq` in [`$std::interrupts`](std-interrupts-library.md).

---

# 2. BOOT SERVICES & MEMORY MAPS ($std::firmware::boot)

```vetra
$enum: MemoryRegionType {
    UsableRam,
    Reserved,
    AcpiReclaimable,
    AcpiNvs,
    BadMemory
}

$struct: MemoryMapEntry {
    u64 physical_base_address;
    u64 length_bytes;
    MemoryRegionType region_type;
}

$struct: FramebufferDescriptor {
    u64 physical_address;
    u32 width;
    u32 height;
    u32 pitch;
    u8 bpp;
}

$class: "BootInfoDescriptor" {
    $field: $list<MemoryMapEntry>: memory_map;
    $field: Option<FramebufferDescriptor>: framebuffer;
    $field: u64 rsdp_pointer;

    $fn:"parse_multiboot2_tags"(u64 multiboot_info_addr) -> Result<BootInfoDescriptor, string>;
    $fn:"get_total_usable_ram"(&BootInfoDescriptor self) -> u64;
}
```

---

# 3. ACPI TABLE PARSING ($std::firmware::acpi)

Locates and parses system configuration tables from motherboard firmware:

```vetra
$struct: AcpiTableHeader {
    $arr[u8, 4]: signature;
    u32 length;
    u8 revision;
    u8 checksum;
    $arr[u8, 6]: oem_id;
    $arr[u8, 8]: oem_table_id;
}

$class: "AcpiParser" {
    $field: u64 xsdt_address;

    $fn:"new"(u64 rsdp_physical_address) -> Result<AcpiParser, string>;
    $fn:"find_table"(string signature) -> Option<u64>; # Returns physical pointer to table
    $fn:"parse_madt_lapic_ids"() -> $list<u8>;         # Discovers physical CPU cores
}
```

---

# 4. HARDWARE POWER MANAGEMENT & WATCHDOG ($std::firmware::power & wdt)

## 1. ACPI Sleep States & CPU Frequency Scaling

```vetra
$enum: SystemPowerState {
    S0Working,
    S3SuspendToRam,
    S4Hibernate,
    S5SoftPowerOff
}

$struct: CpuFrequencyPolicy {
    u32 min_frequency_mhz;
    u32 max_frequency_mhz;
    u32 target_p_state;
}

$class: "PowerStateManager" {
    $fn:"transition_to_sleep"(SystemPowerState state) -> Result<void, string>;
    $fn:"set_cpu_frequency_policy"(u32 core_id, CpuFrequencyPolicy policy) -> void;
    $fn:"system_reset"() -> void;
}
```

## 2. Hardware Watchdog Timer

```vetra
$class: "HardwareWatchdog" {
    $fn:"initialize"(u32 timeout_seconds) -> Result<HardwareWatchdog, string>;
    $fn:"kick"(&HardwareWatchdog self) -> void; # Refreshes watchdog countdown
    $fn:"trigger_panic_dump"(&HardwareWatchdog self, string reason) -> void;
}
```

---

# 5. FORMAL STATE MACHINE: POWER STATE TRANSITION ($stmac)

The lifecycle of hardware power state transitions is governed by **`power_state_transition_fsm`**.

- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_pwr_s0_working {
    $id: 0;
    $name: "S0_WORKING";
    $desc: "Full operational power; CPU cores actively executing instructions";
}

$struct: $state_pwr_throttling_dvfs {
    $id: 1;
    $name: "THROTTLING_DVFS";
    $desc: "Thermal or energy threshold reached; P-state reduced dynamically";
}

$struct: $state_pwr_s3_suspending {
    $id: 2;
    $name: "S3_SUSPENDING";
    $desc: "Draining peripherals; saving CPU register context into locked RAM";
}

$struct: $state_pwr_s3_resuming {
    $id: 3;
    $name: "S3_RESUMING";
    $desc: "Waking from RAM; re-initializing PCIe bus; restoring CPU registers";
}

$struct: $state_pwr_s5_shutdown {
    $id: 4;
    $name: "S5_SHUTDOWN";
    $desc: "Flushing storage buffers; ACPI power off bit driven to chipset";
}

$struct: $state_pwr_emergency_halt {
    $id: 5;
    $name: "EMERGENCY_HALT";
    $desc: "Fatal power supply fault or thermal runaway; immediate CPU halt";
}

# State machine declaration
$stmac: ($name <- "power_state_transition_fsm"; $model <- "firmware-power") {
    $current_state: &$state_pwr_s0_working;

    $transition: ($from <- &$state_pwr_s0_working, $to <- &$state_pwr_throttling_dvfs, $guard <- (thermal_budget_exceeded == true)) {
        $current_state <- &$state_pwr_throttling_dvfs;
    }

    $transition: ($from <- &$state_pwr_throttling_dvfs, $to <- &$state_pwr_s0_working, $guard <- (temp_normal == true)) {
        $current_state <- &$state_pwr_s0_working;
    }

    $transition: ($from <- &$state_pwr_s0_working, $to <- &$state_pwr_s3_suspending, $guard <- (suspend_requested == true)) {
        $current_state <- &$state_pwr_s3_suspending;
    }

    $transition: ($from <- &$state_pwr_s3_suspending, $to <- &$state_pwr_s3_resuming, $guard <- (wake_event_triggered == true)) {
        $current_state <- &$state_pwr_s3_resuming;
    }

    $transition: ($from <- &$state_pwr_s3_resuming, $to <- &$state_pwr_s0_working, $guard <- (context_restored == true)) {
        $current_state <- &$state_pwr_s0_working;
    }

    $transition: ($from <- &$state_pwr_s0_working, $to <- &$state_pwr_s5_shutdown, $guard <- (power_off_command == true)) {
        $current_state <- &$state_pwr_s5_shutdown;
    }

    $transition: ($from <- &$state_pwr_s0_working, $to <- &$state_pwr_emergency_halt, $guard <- (power_fail == true)) {
        $current_state <- &$state_pwr_emergency_halt;
    }
}
```

---

# 6. UEFI RUNTIME VARIABLES, TPM MEASURED BOOT & DVFS PIPELINE (`$std::firmware::tpm`)

Provides UEFI Non-Volatile Runtime Variable access and TPM 2.0 PCR digest extension for cryptographic measured boot:

```vetra
$class: "TpmMeasuredBoot" {
    $fn:"extend_pcr_sha256"(u8 pcr_index, &$arr[u8, 32] measurement_hash) -> Result<void, string>;
    $fn:"read_pcr_sha256"(u8 pcr_index) -> Result<$arr[u8, 32], string>;
}

$pl: ($name <- "dvfs_thermal_governor_pipeline"; $pipelining <- "serial"; $parallelism <- "SISE") {
    $stage: "msr_temp_read"  { $nano_routine: "sample_package_therm_msr"() -> void {} }
    $stage: "pstate_commit"  { $nano_routine: "write_ia32_perf_ctl"() -> void {} }
}
```

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        BootInfoDescriptor,
        AcpiParser,
        PowerStateManager,
        HardwareWatchdog,
        TpmMeasuredBoot
    };
    $struct: {
        MemoryMapEntry,
        FramebufferDescriptor,
        AcpiTableHeader,
        CpuFrequencyPolicy,
        $state_pwr_s0_working,
        $state_pwr_throttling_dvfs,
        $state_pwr_s3_suspending,
        $state_pwr_s3_resuming,
        $state_pwr_s5_shutdown,
        $state_pwr_emergency_halt
    };
    $enum: {
        MemoryRegionType,
        SystemPowerState
    };
    $stmac: {
        power_state_transition_fsm
    };
    $pl: {
        dvfs_thermal_governor_pipeline
    }
}
```

---

# 8. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Hardware Watchdog Kick in Critical Operating Loop

```vetra
at $env:$path::$default <- "std.firmware" get { "HardwareWatchdog" }

$fn:"start_critical_runtime_loop"() -> void {
    # Initialize 10-second hardware watchdog timer
    $var: HardwareWatchdog wdt <- HardwareWatchdog.initialize(10).unwrap();

    while (true) {
        # Perform kernel task execution
        # ...
        # Kick hardware watchdog countdown register
        wdt.kick();
    }
}
```
