# UNIVERSAL FIRMWARE, ACPI & HARDWARE POWER MANAGEMENT LIBRARY ($std::firmware)

- **NOTE**: This specification defines the complete Universal Firmware, ACPI & Hardware Power Management Library (`$std::firmware`, aliased as `$std::sys::pwr`). It provides Multiboot2/UEFI memory map handovers, SMBIOS discovery, ACPI table parsing (RSDP, XSDT, MADT, FADT, DSDT/SSDT, MCFG, HPET, DMAR, SRAT/SLIT), CPU sleep states (S0–S5), idle (C-states) and dynamic frequency scaling (P-states/HWP/CPPC), hardware watchdog kick registers, UEFI runtime variables, and TPM 2.0 measured boot. For cross-target linker script generation, ELF bloat/stack analysis, CMSIS-SVD codegen, MCUboot signing, SWD/RTT/`defmt`, WCET, and QEMU/Renode HIL tooling, see [`$std::devtools::firmware`](../devtools/std-devtools-firmware-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2, execution model)**: Table parsing (`parse_multiboot2_tags`, `AcpiParser::*`, SMBIOS walks, checksum verification) is `COMPUTE`: pure reads over firmware-provided memory, never parks. Operations that wait on firmware, the TPM, NVRAM flash or platform power hardware (`transition_to_sleep`, `UefiRuntimeServices::set_variable`/`get_variable`, `TpmMeasuredBoot::*`, `HardwareWatchdog::initialize`, `set_turbo_boost_enabled`) are `ASYNC` and return `$handle[Result[T, FirmwareError]]`. The `SYNC-GATE`s are exactly the Ring-0 hardware gates the execution model permits: the single MMIO/port **watchdog kick** store behind the MMIO barrier (`HardwareWatchdog::kick`), the final `SLP_TYP|SLP_EN` write with its cache flush (`WBINVD`/clean+invalidate) inside `transition_to_sleep`, the `MWAIT`/`WFI` instruction in `enter_c_state`, and the MSR write that commits a P-state. Everything else, including the long TPM and NVRAM waits, is asynchronous. All former `Result[T, string]` signatures are `Result[T, FirmwareError]`; `Option<T>`/`$list<T>` spellings are `Option[T]`/`$list[T]`.

## Table of contents

1. Architecture & sub-namespace layout
2. Boot services & memory maps (`$std::firmware::boot`), SMBIOS, early console
3. ACPI table parsing (`$std::firmware::acpi`)
4. Hardware power management & watchdog (`$std::firmware::power` & `wdt`)
5. Formal state machine: power state transition (`$stmac`)
6. UEFI runtime variables, Secure Boot, TPM measured boot & DVFS pipeline (`$std::firmware::tpm`)
7. Export declarations (`$export`)
8. Practical examples
9. Typed error model & extended firmware APIs
10. Thread-safety, ownership & complexity summary
11. Equivalent features in other standard libraries (migration tables)
12. Performance & platform notes
13. Testing & benchmark guidance

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::firmware` operates at the boundary between bare-metal firmware and operating system power governors:

| Sub-Namespace               | Core Responsibilities                                                             | Memory Tier Binding                |
| :-------------------------- | :-------------------------------------------------------------------------------- | :--------------------------------- |
| **`$std::firmware::boot`**  | Multiboot2 & UEFI memory map handover, E820, linear framebuffer discovery, SMBIOS, early console | Bootloader Memory Pages            |
| **`$std::firmware::acpi`**  | ACPI table discovery and parsing (RSDP, XSDT, MADT, FADT, DSDT, SSDT, MCFG, HPET, DMAR, SRAT, SLIT, WDAT, TPM2) | `$vmem.$tier2_dram` (read-only mapping of firmware tables / ROM BIOS) |
| **`$std::firmware::power`** | ACPI Sleep States (S0–S5), CPU C-states (idle), P-states (DVFS frequency scaling), HWP/CPPC, RAPL energy | CPU Model Specific Registers (MSR) |
| **`$std::firmware::wdt`**   | Hardware Watchdog Timer refresh registers, pretimeout NMI, panic crash-dump triggering | Hardware Watchdog Registers        |
| **`$std::firmware::tpm`**   | TPM 2.0 CRB/TIS/FIFO access, PCR extend/read, TCG event log, UEFI runtime variables, Secure Boot databases | Bus-attached device registers / UEFI NVRAM |

- **Interrupt Controller & Watchdog NMI Bridge**: ACPI `MADT` LAPIC/IOAPIC discovery (`parse_madt_lapic_ids`), hardware Watchdog NMI crash-dump triggers (`NonMaskableFault` `E8208`), and S0–S5 wake IRQs integrate directly with `LocalApic`, `IoApic`, `IdtBuilder`, and `cpu_halt_until_irq` in [`$std::interrupts`](std-interrupts-library.md).
- **Tier note**: firmware tables are read-only and live outside the six `$vmem` tiers until mapped; the library maps them read-only into a `$tier2_dram` view (page-table commit = the `$vmem` TLB gate) so that parsing never touches a writable alias. Tables located in ROM (legacy BIOS area `0xE0000–0xFFFFF`) are copied on first use when `copy_rom_tables(true)`.

## 1.1 Execution classes of this library

| Class | Operations | Behaviour |
| :--- | :--- | :--- |
| **COMPUTE** | `BootInfoDescriptor::parse_multiboot2_tags`, `parse_uefi_handover`, `AcpiParser::*`, `AcpiParserExt::*`, `SmbiosParser::*`, `verify_table_checksum`, `CpuFrequencyPolicy` math, `PowerStateManagerExt::read_package_thermal_zone` (MSR read) | one bounded pass over memory; no parking |
| **ASYNC** | `PowerStateManager::transition_to_sleep`, `UefiRuntimeServices::*`, `TpmMeasuredBoot::*`, `HardwareWatchdog::initialize`, `PowerStateManagerExt::set_turbo_boost_enabled`/`set_hwp_request`, `TpmEventLog::read_all`, `firmware_update_capsule` | return `$handle[Result[T, FirmwareError]]`; completion through `$intr`/`$intr_cycle` (TPM command-ready interrupt, UEFI runtime-service return, wake IRQ) |
| **SYNC-GATE** | `HardwareWatchdog::kick`, final `PM1a_CNT` sleep write + cache flush, `enter_c_state` (`MWAIT`/`WFI`), P-state MSR commit | the minimal Ring-0 hardware gates: one MMIO/MSR/port access ordered by the MMIO barrier (`mfence`/`dsb sy`); never loops, never allocates |

---

# 2. BOOT SERVICES & MEMORY MAPS ($std::firmware::boot)

```vetra
$enum: MemoryRegionType {
    UsableRam,
    Reserved,
    AcpiReclaimable,
    AcpiNvs,
    BadMemory,
    BootloaderReclaimable,     # Multiboot2 type 1 data / UEFI LoaderCode+LoaderData+BootServices*: usable after the loader is done
    KernelAndModules,          # image + initrd ranges handed over by the loader
    PersistentMemory,          # NVDIMM / CXL pmem (EfiPersistentMemory, E820 type 7/12)
    MmioReserved,              # EfiMemoryMappedIO / MappedIOPortSpace
    FirmwareRuntimeCode,       # EfiRuntimeServicesCode: must stay mapped for runtime services
    FirmwareRuntimeData        # EfiRuntimeServicesData
}

$struct: MemoryMapEntry {
    u64 physical_base_address;
    u64 length_bytes;
    MemoryRegionType region_type;
    u64 attributes;            # UEFI memory attributes (UC/WC/WT/WB/WP/RP/XP/NV/MORE_RELIABLE/SP/CPU_CRYPTO); 0 on E820
}

$struct: FramebufferDescriptor {
    u64 physical_address;
    u32 width;
    u32 height;
    u32 pitch;
    u8 bpp;
    PixelFormat format;        # RGB / BGR / bitmask / BLT-only (UEFI GOP)
}

$enum: PixelFormat { Rgb8, Bgr8, Bitmask, BltOnly }

$class: "BootInfoDescriptor" {
    $field: $list[MemoryMapEntry]: memory_map;
    $field: Option[FramebufferDescriptor]: framebuffer;
    $field: u64 rsdp_pointer;
    $field: Option[u64] smbios_entry_pointer;
    $field: Option[u64] efi_system_table;
    $field: $list[BootModule]: modules;
    $field: Option[string] command_line;
    $field: Option[string] bootloader_name;

    $fn:"parse_multiboot2_tags"(u64 multiboot_info_addr) -> Result[BootInfoDescriptor, FirmwareError];   # COMPUTE
    $fn:"parse_uefi_handover"(u64 efi_system_table, u64 efi_memory_map_ptr, u64 map_size, u64 desc_size, u32 desc_version) -> Result[BootInfoDescriptor, FirmwareError]; # COMPUTE: after ExitBootServices
    $fn:"parse_e820"(&$buf[u8] bios_e820_table) -> Result[BootInfoDescriptor, FirmwareError];            # COMPUTE: legacy INT 15h/E820 buffer
    $fn:"get_total_usable_ram"(&BootInfoDescriptor self) -> u64;                                          # COMPUTE: UsableRam + (optionally) reclaimable
    $fn:"normalize"(&mut BootInfoDescriptor self) -> Result[$void, FirmwareError];                        # sort, merge adjacent same-type, reject overlap
    $fn:"largest_usable_region"(&BootInfoDescriptor self) -> Option[MemoryMapEntry];
}

$struct: BootModule { u64 start; u64 end; string cmdline; }
```

## 2.1 Boot-protocol coverage

| Protocol | Entry state | Consumed structure | Notes |
| :--- | :--- | :--- | :--- |
| Multiboot2 (GRUB2, x86 and arm64 EFI-stub variants) | `eax = 0x36D76289`, `ebx` = info address (x86); `x0`/`r1` equivalent on arm64 EFI | tag list (8-byte aligned): `1` cmdline, `2` loader name, `3` module, `4` basic meminfo, `5` BIOS boot device, `6` memory map (`entry_size`, `entry_version`), `7` VBE, `8` framebuffer, `9` ELF sections, `10` APM, `11/12` EFI32/64 system table, `13` SMBIOS, `14/15` ACPI old/new RSDP, `16` network, `17` EFI memory map, `18` EFI boot services not terminated, `19/20` EFI image handle, `21` load base address | end tag `type 0, size 8`; any `size < 8` or tag crossing the declared `total_size` -> `ERR_FW_INVALID_BOOT_MAGIC` |
| UEFI | `EFI_SYSTEM_TABLE*` + memory map from `GetMemoryMap` before `ExitBootServices` | `EFI_MEMORY_DESCRIPTOR` array (stride = `desc_size`, **not** `sizeof`) | map key stale after any allocation: caller must retry `ExitBootServices`; the library never calls boot services after exit |
| Linux boot protocol / `zero page` | `rsi` = `boot_params` | `e820_table[128]`, `ext_ramdisk`, `acpi_rsdp_addr` | accepted by `parse_e820` + `rsdp_pointer` |
| Device Tree (arm64/riscv, `/memory`, `/reserved-memory`, `/chosen`) | `x0`/`a1` = DTB pointer | FDT | delegated to [`$std::devtools::firmware`](../devtools/std-devtools-firmware-library.md) `Fdt`; this library consumes the resulting `MemoryMapEntry` list through `BootInfoDescriptor::from_fdt` |
| Limine / stivale2 | `rbx` = request response | revisioned response structs | **Not provided** (use Multiboot2 or UEFI); a loader may fill `BootInfoDescriptor` manually |

## 2.2 SMBIOS / DMI discovery

```vetra
$struct: SmbiosEntry { u8 major; u8 minor; u64 table_phys; u32 table_len; bool is_64bit; }

$class: "SmbiosParser" {
    $fn:"locate"(&BootInfoDescriptor boot) -> Result[SmbiosEntry, FirmwareError];                 # COMPUTE: EFI config table GUID, else scan 0xF0000–0xFFFFF for "_SM3_"/"_SM_" on 16-byte boundaries
    $fn:"structures"(&SmbiosEntry e) -> $iter[SmbiosStructure];                                   # generator: yields type, handle, formatted area, string set
    $fn:"bios_info"(&SmbiosEntry e) -> Option[BiosInfo];                                          # type 0
    $fn:"system_info"(&SmbiosEntry e) -> Option[SystemInfo];                                      # type 1 (manufacturer, product, serial, UUID)
    $fn:"memory_devices"(&SmbiosEntry e) -> $list[MemoryDeviceInfo];                              # type 17 (size, speed MT/s, type DDR4/5, locator)
    $fn:"processors"(&SmbiosEntry e) -> $list[ProcessorInfo];                                     # type 4
}
```

- Entry-point validation: the 32-bit `_SM_` anchor has an 8-bit checksum over `length` bytes and an intermediate `_DMI_` anchor with its own checksum; the 64-bit `_SM3_` anchor has one checksum. Failure -> `ERR_FW_SMBIOS_INVALID`. The structure table is terminated by a type-127 structure or the end of `table_len`; a structure whose strings are not double-NUL terminated aborts iteration with `ERR_FW_SMBIOS_INVALID` (never reads past `table_len`).

## 2.3 Early console

```vetra
$enum: EarlyConsole { Serial16550(u16), PciUart(u64), UefiConOut, Debugcon, Framebuffer, Semihosting, None }
$enum: FwLogLevel { Emerg, Alert, Crit, Err, Warning, Notice, Info, Debug }     # RFC 5424 severities 0..7; same numbering as the daemon library's LogLevel

$fn:"early_log"(EarlyConsole sink, FwLogLevel level, string message) -> $void;  # COMPUTE: polled UART write (`THRE` wait bounded to 1 ms), no allocation, usable before $vmem exists
```

- `Debugcon` is the QEMU/Bochs `0xE9` port; `Semihosting` is ARM semihosting `SYS_WRITE0`. `early_log` is for bring-up only; once `$vmem` is up use the logging sinks of [`std-daemon-library.md`](std-daemon-library.md) Section 8.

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
    u32 oem_revision;
    u32 creator_id;
    u32 creator_revision;
}

$class: "AcpiParser" {
    $field: u64 xsdt_address;

    $fn:"new"(u64 rsdp_physical_address) -> Result[AcpiParser, FirmwareError];           # COMPUTE
    $fn:"find_table"(string signature) -> Option[u64];                                   # Returns physical pointer to table (first match)
    $fn:"find_all_tables"(string signature) -> $list[u64];                               # SSDT, SRAT-like multi-instance tables
    $fn:"parse_madt_lapic_ids"() -> $list[u32];                                          # Discovers physical CPU cores (u32: x2APIC ids exceed 255)
}
```

(The legacy `$list<u8>` return of `parse_madt_lapic_ids` is widened to `$list[u32]`: x2APIC IDs are 32-bit, and `u8` silently truncated ids `>= 255` on large systems.)

## 3.1 ACPI table coverage

| Signature | Table | Parser | Key fields exposed |
| :--- | :--- | :--- | :--- |
| `RSDP` | Root System Description Pointer | `AcpiParser::new` | revision, RSDT/XSDT address, both checksums |
| `XSDT`/`RSDT` | root tables | `AcpiParser::new` | entry array (`u64`/`u32`), `N = (length - 36) / 8` or `/ 4` |
| `FACP` | FADT | `AcpiParserExt::parse_fadt` | `PM1a/b_CNT`, `PM1a/b_EVT`, `SMI_CMD`, `ACPI_ENABLE/DISABLE`, `SLP_TYP` via `\_Sx`, reset register (`RESET_REG`, `RESET_VALUE`), `FLAGS` (HW_REDUCED_ACPI, LOW_POWER_S0_IDLE_CAPABLE), `X_FIRMWARE_CTRL` |
| `FACS` | Firmware ACPI Control Structure | `parse_facs` | hardware signature, firmware waking vector (32/64/`X_`), global lock |
| `DSDT`/`SSDT` | AML definition blocks | `AmlScanner` (minimal) | `\_S0..\_S5` package values only; **a full AML interpreter is not provided** |
| `APIC` | MADT | `parse_madt` | entry types `0` LAPIC, `1` IOAPIC, `2` ISO, `3` NMI source, `4` LAPIC NMI, `5` LAPIC address override, `9` x2APIC, `0xB` GICC, `0xC` GICD, `0xD` GIC MSI frame, `0xE` GICR, `0xF` GIC ITS |
| `HPET` | High Precision Event Timer | `parse_hpet_base_addr` | base address, min tick, comparator count |
| `MCFG` | PCIe ECAM | `parse_mcfg` | `(base, segment, bus_start, bus_end)` tuples -> [`std-bus-library.md`](std-bus-library.md) config space |
| `DMAR` | Intel VT-d | `parse_dmar_iommu_units` | DRHD register bases, RMRR ranges, ATSR |
| `IVRS` | AMD-Vi | `parse_ivrs` | IVHD blocks, device ID ranges |
| `SRAT` / `SLIT` | NUMA affinity / distances | `parse_srat`, `parse_slit` | processor/memory proximity domains, distance matrix (feeds `$std::process::NumaTopology` on bare metal) |
| `MADT`/`GTDT`/`IORT`/`PPTT`/`SPCR` | Arm: generic timer, IO remap, cache topology, serial console | `parse_gtdt`, `parse_iort`, `parse_pptt`, `parse_spcr` | timer GSIVs, ITS/SMMU nodes, cache hierarchy, console UART base |
| `WDAT` | Watchdog Action Table | `parse_wdat` | instruction entries (`READ/WRITE_VALUE`, `READ/WRITE_COUNTDOWN`) executed by `HardwareWatchdog` |
| `TPM2` | TPM 2.0 | `parse_tpm2` | start method (CRB/TIS/FIFO/…), control area address, log area |
| `BGRT` | Boot Graphics Resource | `parse_bgrt` | boot logo image address, offset |
| `BERT`/`HEST`/`EINJ`/`ERST` | APEI error reporting | `parse_apei` | error source descriptors (feeds the `HardwareEccUncorrectableError` path) |
| `NFIT`/`HMAT`/`CEDT` | persistent memory / heterogeneous memory / CXL | `parse_nfit`, `parse_hmat`, `parse_cedt` | NVDIMM regions, memory-tier latency/bandwidth (maps to `$tier3_cxl`), CXL host bridges |
| `CPEP`/`CSRT`/`DBG2`/`DRTM`/`LPIT` | misc | `find_table` + raw header | returned as `AcpiRawTable` (header + payload slice) |

- Every table access first validates `length >= 36`, `length <= max_table_bytes` (default `16 MiB`) and the 8-bit sum of all `length` bytes (`== 0`); failure -> `ERR_FW_ACPI_CHECKSUM_INVALID`. A table whose physical range overlaps `UsableRam` is rejected with `ERR_FW_MEMORY_MAP_INVALID` unless `AcpiParser::trust_overlap(true)`.
- Tables are returned as physical addresses; `AcpiParserExt::map_table(u64 phys) -> Result[&AcpiTableView, FirmwareError]` returns a read-only `$tier2_dram` mapping of exactly `length` bytes (`COMPUTE`).

---

# 4. HARDWARE POWER MANAGEMENT & WATCHDOG ($std::firmware::power & wdt)

## 4.1 ACPI Sleep States & CPU Frequency Scaling

```vetra
$enum: SystemPowerState {
    S0Working,
    S3SuspendToRam,
    S4Hibernate,
    S5SoftPowerOff,
    S0Ix                       # Modern Standby / low-power S0 idle (FADT LOW_POWER_S0_IDLE_CAPABLE; LPIT residency)
}

$struct: CpuFrequencyPolicy {
    u32 min_frequency_mhz;
    u32 max_frequency_mhz;
    u32 target_p_state;
}

$class: "PowerStateManager" {
    $fn:"transition_to_sleep"(SystemPowerState state) -> $handle[Result[$void, FirmwareError]];     # ASYNC: resolves after resume (S3/S4) or never (S5); final PM1a_CNT write is the sync gate
    $fn:"set_cpu_frequency_policy"(u32 core_id, CpuFrequencyPolicy policy) -> Result[$void, FirmwareError]; # COMPUTE: MSR/CPPC register write
    $fn:"system_reset"() -> !;                                                                      # reset: FADT RESET_REG, else 0xCF9, else keyboard controller 0xFE, else triple fault; Arm: PSCI SYSTEM_RESET
}
```

### 4.1.1 `transition_to_sleep` sequence (x86 ACPI, S3)

| # | Step | Gate |
| :-: | :--- | :-: |
| 1 | check `\_S3` (SLP_TYPa/b) present and `FADT` advertises it, else `ERR_FW_SLEEP_STATE_UNSUPPORTED` | COMPUTE |
| 2 | notify drivers (suspend callbacks, `$std::driver` quiesce DMA), stop `$tc` ingress | ASYNC |
| 3 | save CPU context (control registers, GDT/IDT/TR, MSRs `IA32_EFER`, `STAR`, `LSTAR`, `FS/GS base`, `IA32_PAT`, `IA32_MISC_ENABLE`), x87/SSE/AVX state (XSAVE) into locked RAM (`$tier2_dram`, pinned) | COMPUTE |
| 4 | write waking vector into `FACS` (`X_Firmware_Waking_Vector` if present, 64-bit long mode wake supported when FACS version >= 1 and `FACS.Flags` bit 1) | COMPUTE |
| 5 | disable interrupts, `WBINVD`, write `SLP_TYPa | SLP_EN` to `PM1a_CNT` (and `SLP_TYPb` to `PM1b_CNT`) | SYNC-GATE |
| 6 | (resume, from real mode via the waking vector) re-enter long mode, restore context, re-enable APIC/HPET/PCIe, run resume callbacks | ASYNC |

S4 hibernate writes the memory image through [`$std::fs`](../core/std-fs-library.md) atomic storage APIs (with the durability fence) before step 5; S5 flushes storage then writes `SLP_TYPa(S5) | SLP_EN`. Arm uses PSCI `CPU_SUSPEND`/`SYSTEM_SUSPEND`/`SYSTEM_OFF`.

## 4.2 C-states, P-states, HWP/CPPC and energy

```vetra
$enum: CpuCState {
    C0Active,
    C1Halt,
    C1E,
    C3Sleep,
    C6DeepPowerDown,
    C7,
    C8,
    C10
}

$struct: HwpRequest { u8 minimum_perf; u8 maximum_perf; u8 desired_perf; u8 energy_perf_preference; u8 activity_window; }   # IA32_HWP_REQUEST (0x774) fields
$struct: CppcCaps { u32 highest_perf; u32 nominal_perf; u32 lowest_nonlinear_perf; u32 lowest_perf; }                      # ACPI _CPC / ARM CPPC

$struct: EnergyReading { u64 package_microjoules; u64 cores_microjoules; u64 dram_microjoules; u64 gpu_microjoules; u64 timestamp_ns; }   # RAPL MSR_PKG_ENERGY_STATUS etc. (32-bit counter, wrap-corrected)

$class: "PowerStateManagerExt" {
    $fn:"enter_c_state"(CpuCState cstate) -> $void;                                                       # SYNC-GATE: MWAIT hint / HLT / WFI
    $fn:"read_package_thermal_zone"(u32 zone_id) -> Result[ThermalZoneReading, FirmwareError];            # COMPUTE: IA32_PACKAGE_THERM_STATUS / ACPI _TMP / thermal-zone DT node
    $fn:"set_turbo_boost_enabled"(bool enabled) -> $handle[Result[$void, FirmwareError]];                 # ASYNC: IA32_MISC_ENABLE bit 38 / cpufreq boost; propagated to every core by IPI
    $fn:"set_hwp_request"(u32 core_id, HwpRequest req) -> $handle[Result[$void, FirmwareError]];          # ASYNC: per-core MSR write via IPI; ERR_FW_CPPC_UNSUPPORTED without HWP/CPPC
    $fn:"cppc_caps"(u32 core_id) -> Result[CppcCaps, FirmwareError];                                      # COMPUTE
    $fn:"read_energy"() -> Result[EnergyReading, FirmwareError];                                          # COMPUTE: RAPL (Intel/AMD) / ARM energy counters
    $fn:"set_power_limit"(PowerDomain domain, u32 watts_x1000, u32 window_ms) -> $handle[Result[$void, FirmwareError]]; # ASYNC: RAPL PL1/PL2 (MSR_PKG_POWER_LIMIT), may be locked by firmware
    $fn:"supported_c_states"() -> $list[CpuCState];                                                       # COMPUTE: CPUID.05H sub-states / ACPI _CST / LPIT
}

$enum: PowerDomain { Package, Cores, Dram, Gpu, Platform }
```

- **MWAIT hints**: `C1 = 0x00`, `C1E = 0x01`, `C3 = 0x10`, `C6 = 0x20`, `C7 = 0x30`, `C8 = 0x40`, `C10 = 0x60` (Intel hint encoding: bits 7:4 = C-state-1, bits 3:0 = sub-state); the manager reads the real table from CPUID leaf 5 and `_CST`, not these defaults, when available.
- **Thermal**: the throttle transition (`s0_working -> throttling_dvfs`) is driven by `IA32_THERM_STATUS`/`PROCHOT`/ACPI `_PSV`/`_CRT` trip points; hitting `critical_trip_millicelsius` raises `power_fail` for `$state_pwr_emergency_halt`.

## 4.3 Hardware Watchdog Timer

```vetra
$enum: WatchdogKind { IntelTco, AmdSp5100Tco, AcpiWdat, Sp805, SbsaGwdt, ImxWdog, Generic }

$struct: WatchdogCaps { WatchdogKind kind; u32 min_timeout_s; u32 max_timeout_s; bool supports_pretimeout; bool nowayout_locked; }

$class: "HardwareWatchdog" {
    $fn:"initialize"(u32 timeout_seconds) -> $handle[Result[HardwareWatchdog, FirmwareError]];         # ASYNC: probes WDAT/PCI/MMIO; programs and starts the counter
    $fn:"kick"(&HardwareWatchdog self) -> $void;                                                        # SYNC-GATE: single MMIO/port store; Refreshes watchdog countdown
    $fn:"trigger_panic_dump"(&HardwareWatchdog self, string reason) -> $void;
    $fn:"capabilities"(&HardwareWatchdog self) -> WatchdogCaps;                                         # COMPUTE
    $fn:"set_timeout"(&HardwareWatchdog self, u32 seconds) -> Result[u32, FirmwareError];               # COMPUTE: returns the programmed (rounded) timeout; INVALID_ARGUMENT outside caps
    $fn:"set_pretimeout"(&HardwareWatchdog self, u32 seconds) -> Result[$void, FirmwareError];          # NMI (or interrupt) `seconds` before reset -> panic dump path
    $fn:"time_left"(&HardwareWatchdog self) -> Result[u32, FirmwareError];                              # COMPUTE
    $fn:"stop"(self) -> Result[$void, FirmwareError];                                                   # ERR_FW_WATCHDOG_LOCKED when nowayout / hardware lock bit is set
    $fn:"boot_status"(&HardwareWatchdog self) -> WatchdogBootStatus;                                    # did the last reset come from this watchdog? (TCO2_STS.SECOND_TO_STS, WDOG_RST_STS)
}

$enum: WatchdogBootStatus { PowerOn, WatchdogReset, ExternalReset, Unknown }
```

- Semantics follow the Linux watchdog API (`/dev/watchdog`: `WDIOC_SETTIMEOUT`, `WDIOC_KEEPALIVE`, `WDIOC_SETPRETIMEOUT`, `WDIOC_GETBOOTSTATUS`, magic-close, `nowayout`). `kick` is the only operation that is allowed in an ISR top half; the kicking `$routine` must be higher priority than any workload it supervises (`@tc_priority(p0)`), and kicking from a *timer interrupt alone* is forbidden (it defeats supervision): the library provides `kick_if_healthy(HealthToken)` which kicks only when every registered liveness token was refreshed within its deadline (`HealthToken::refresh` is called by each critical routine).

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

$struct: $state_pwr_s4_hibernating {
    $id: 6;
    $name: "S4_HIBERNATING";
    $desc: "Writing the memory image to the hibernation file; storage durability fence pending";
}

$struct: $state_pwr_s4_resuming {
    $id: 7;
    $name: "S4_RESUMING";
    $desc: "Boot loader found a valid hibernation image; restoring memory and device state";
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

    $transition: ($from <- &$state_pwr_s0_working, $to <- &$state_pwr_s4_hibernating, $guard <- (hibernate_requested == true)) {
        $current_state <- &$state_pwr_s4_hibernating;
    }

    $transition: ($from <- &$state_pwr_s4_hibernating, $to <- &$state_pwr_s5_shutdown, $guard <- (image_written_and_fenced == true)) {
        $current_state <- &$state_pwr_s5_shutdown;
    }

    $transition: ($from <- &$state_pwr_s4_resuming, $to <- &$state_pwr_s0_working, $guard <- (image_restored == true)) {
        $current_state <- &$state_pwr_s0_working;
    }

    $transition: ($from <- &$state_pwr_throttling_dvfs, $to <- &$state_pwr_emergency_halt, $guard <- (critical_trip_reached == true)) {
        $current_state <- &$state_pwr_emergency_halt;
    }
}
```

- The S4 states close the gap between `SystemPowerState::S4Hibernate` and the earlier six-state machine: hibernate is `s0_working -> s4_hibernating -> s5_shutdown` (the machine powers off through S5 after the image is durable) and the next boot enters `s4_resuming` directly from the boot protocol when the loader finds the image signature. `s4_resuming` is entered only by the boot path (`BootInfoDescriptor` flag `hibernate_image_present`), never by an in-process event.
- `critical_trip_reached` is the thermal-runaway edge from throttling straight to `emergency_halt`; `power_fail` (PWR_FAIL / PLP capacitor warning) keeps its S0 edge and, because it is also reachable while throttling, callers raise it through `PowerStateManagerExt::signal_power_fail()` which is valid in every non-terminal state.

---

# 6. UEFI RUNTIME VARIABLES, SECURE BOOT, TPM MEASURED BOOT & DVFS PIPELINE (`$std::firmware::tpm`)

Provides UEFI Non-Volatile Runtime Variable access and TPM 2.0 PCR digest extension for cryptographic measured boot:

```vetra
$class: "TpmMeasuredBoot" {
    $fn:"extend_pcr_sha256"(u8 pcr_index, &$arr[u8, 32] measurement_hash) -> $handle[Result[$void, FirmwareError]];   # ASYNC: TPM2_PCR_Extend, ~1-5 ms
    $fn:"read_pcr_sha256"(u8 pcr_index) -> $handle[Result[$arr[u8, 32], FirmwareError]];                              # ASYNC: TPM2_PCR_Read
}

$pl: ($name <- "dvfs_thermal_governor_pipeline"; $pipelining <- "serial"; $parallelism <- "SISE") {
    $stage: "msr_temp_read"  { $nano_routine: "sample_package_therm_msr"() -> $void {} }
    $stage: "pstate_commit"  { $nano_routine: "write_ia32_perf_ctl"() -> $void {} }
}
```

## 6.1 TPM 2.0 interface, PCR policy and event log

```vetra
$enum: TpmInterface { Tis, Fifo, Crb, Spi, Smbus, ArmFfa }
$enum: TpmHashAlg { Sha1, Sha256, Sha384, Sha512, Sm3_256 }

$struct: TpmInfo { TpmInterface iface; u8 locality_max; $list[TpmHashAlg] banks; bool fips_140_2; string manufacturer; u32 firmware_version; }

$struct: TpmEvent { u32 pcr_index; u32 event_type; $list[(TpmHashAlg, $buf[u8])] digests; $buf[u8] event_data; }

$class: "TpmDevice" {
    $fn:"probe"(&AcpiParser acpi) -> $handle[Result[TpmDevice, FirmwareError]];                                  # ASYNC: TPM2 table -> CRB/TIS; request locality 0
    $fn:"info"(&self) -> TpmInfo;                                                                               # COMPUTE (cached from TPM2_GetCapability at probe)
    $fn:"extend"(&mut self, u8 pcr, TpmHashAlg alg, &$buf[u8] digest) -> $handle[Result[$void, FirmwareError]];  # ASYNC: generic bank extend; digest length must equal the algorithm's
    $fn:"extend_all_banks"(&mut self, u8 pcr, &$buf[u8] data) -> $handle[Result[$void, FirmwareError]];         # ASYNC: hashes `data` with every active bank algorithm, one TPM2_PCR_Extend with a digest list
    $fn:"read"(&mut self, u8 pcr, TpmHashAlg alg) -> $handle[Result[$buf[u8], FirmwareError]];                   # ASYNC
    $fn:"quote"(&mut self, $list[u8] pcrs, &$buf[u8] nonce, u32 ak_handle) -> $handle[Result[TpmQuote, FirmwareError]]; # ASYNC: TPM2_Quote over a PCR selection (remote attestation)
    $fn:"get_random"(&mut self, u32 n) -> $handle[Result[$buf[u8], FirmwareError]];                              # ASYNC: TPM2_GetRandom (<= 48 B per call; the library loops)
    $fn:"event_log"(&self) -> $handle[Result[$list[TpmEvent], FirmwareError]];                                   # ASYNC: parse TCG PC Client crypto-agile log from the TPM2 table/EFI TCG2 config table
}
```

- **Locality**: firmware uses locality 0..3, the OS uses locality 0 (and DRTM 2..4); `probe` requests locality 0 with a bounded `ACCESS` register poll of `TIMEOUT_A` (default 750 ms) and returns `ERR_FW_TPM_LOCALITY_BUSY` on expiry. Commands are serialised per device (single outstanding command).
- **PCR usage** (TCG PC Client Platform Firmware Profile): PCR 0 firmware code, 1 firmware config, 2 option ROMs, 3 option-ROM config, 4 boot manager/loader, 5 loader config + GPT, 6 resume events, 7 Secure Boot policy (PK/KEK/db/dbx, SecureBoot variable), 8–15 OS use (Vetra: 8 kernel image, 9 initrd/modules, 10 IMA-style runtime measurements, 11 unified kernel image, 12 command line, 13 sysext, 14 MOK, 15 reserved), 16 debug, 17–22 DRTM, 23 application support. `extend_pcr_sha256` with `pcr_index > 23` returns `ERR_FW_INVALID_ARGUMENT` (the earlier draft returned `ERR_FW_TPM_PCR_EXTEND_FAILED`, which now means only a non-zero TPM response code).
- **Event log**: header `Spec ID Event03` (crypto-agile), then events with digest lists per active bank; replaying the log must reproduce the current PCR values: `TpmEventLog::verify_against_pcrs()` (`COMPUTE` after the reads) returns `ERR_FW_TPM_EVENT_LOG_CORRUPT` on mismatch.
- **Secure erase**: `TpmDevice` handles and quote nonces are zeroised on drop with the constant-time zeroization gate; the SHA-256 measurement buffers are not secrets.

## 6.2 UEFI runtime services, Secure Boot variables and capsule update

```vetra
$struct: UefiVariableAttr {
    bool non_volatile;
    bool bootservice_access;
    bool runtime_access;
    bool time_based_auth;
    bool hardware_error_record;
    bool authenticated_write_access;
    bool append_write;
}

$class: "UefiRuntimeServices" {
    $fn:"get_variable"(string name, $arr[u8, 16] vendor_guid) -> $handle[Result[$buf[u8], FirmwareError]];
    $fn:"set_variable"(string name, $arr[u8, 16] vendor_guid, UefiVariableAttr attr, &$buf[u8] data) -> $handle[Result[$void, FirmwareError]];
    $fn:"enumerate_variables"() -> $handle[Result[$list[(string, $arr[u8, 16])], FirmwareError]];        # GetNextVariableName loop
    $fn:"query_variable_info"(UefiVariableAttr attr) -> $handle[Result[(u64, u64, u64), FirmwareError]]; # (max storage, remaining storage, max variable size)
    $fn:"query_capsule_capabilities"() -> $handle[Result[u64, FirmwareError]];
    $fn:"update_capsule"(&$buf[u8] capsule, bool persist_across_reset) -> $handle[Result[$void, FirmwareError]];  # UpdateCapsule (fwupd/LVFS flow): staged, applied on next boot
    $fn:"get_time"() -> $handle[Result[RtcTime, FirmwareError]];                                          # GetTime / SetTime, wakeup alarm (GetWakeupTime/SetWakeupTime)
    $fn:"reset_system"(ResetType kind, u64 status) -> !;                                                   # Cold/Warm/Shutdown/PlatformSpecific
}

$enum: ResetType { Cold, Warm, Shutdown, PlatformSpecific }

$struct: SecureBootState { bool secure_boot; bool setup_mode; bool audit_mode; bool deployed_mode; $list[$buf[u8]] db_hashes; u32 dbx_entries; }

$fn:"secure_boot_state"(&UefiRuntimeServices rt) -> $handle[Result[SecureBootState, FirmwareError]];  # reads SecureBoot, SetupMode, AuditMode, DeployedMode, PK/KEK/db/dbx (EFI_GLOBAL_VARIABLE / EFI_IMAGE_SECURITY_DATABASE_GUID)
```

- **Runtime constraints**: runtime services are invoked after `SetVirtualAddressMap`; they are single-threaded (a global runtime lock serialises calls: `ASYNC` handles queue behind it), must run with a firmware-compatible FPU/stack state, and on x86 are called with the UEFI-mandated 4 KiB-aligned 16 KiB stack. NVRAM writes can take 10–200 ms (flash erase) and may be refused when `query_variable_info` reports low space (`ERR_FW_UEFI_STATUS(EFI_OUT_OF_RESOURCES)`).
- **Authenticated variables**: `time_based_auth` writes require an `EFI_VARIABLE_AUTHENTICATION_2` descriptor prepended to `data` (PKCS#7 `SignedData`, timestamp strictly greater than the stored one) -> otherwise `ERR_FW_UEFI_VAR_AUTH_FAILED`.
- Raw UEFI error codes (high bit set) are carried verbatim in `ERR_FW_UEFI_STATUS(u32)`; `EFI_NOT_FOUND` maps to `ERR_FW_UEFI_VAR_NOT_FOUND` and `EFI_SECURITY_VIOLATION`/`EFI_ACCESS_DENIED` to `ERR_FW_UEFI_VAR_AUTH_FAILED`.

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy. This is the single authoritative `$export` block of the library:

```vetra
$export: {
    $obj: {
        BootInfoDescriptor,
        SmbiosParser,
        AcpiParser,
        AcpiParserExt,
        PowerStateManager,
        PowerStateManagerExt,
        HardwareWatchdog,
        TpmMeasuredBoot,
        TpmDevice,
        UefiRuntimeServices
    };
    $struct: {
        MemoryMapEntry,
        FramebufferDescriptor,
        BootModule,
        SmbiosEntry,
        AcpiTableHeader,
        CpuFrequencyPolicy,
        HwpRequest,
        CppcCaps,
        EnergyReading,
        ThermalZoneReading,
        WatchdogCaps,
        TpmInfo,
        TpmEvent,
        UefiVariableAttr,
        SecureBootState,
        $state_pwr_s0_working,
        $state_pwr_throttling_dvfs,
        $state_pwr_s3_suspending,
        $state_pwr_s3_resuming,
        $state_pwr_s5_shutdown,
        $state_pwr_emergency_halt,
        $state_pwr_s4_hibernating,
        $state_pwr_s4_resuming
    };
    $enum: {
        MemoryRegionType,
        PixelFormat,
        SystemPowerState,
        CpuCState,
        PowerDomain,
        WatchdogKind,
        WatchdogBootStatus,
        TpmInterface,
        TpmHashAlg,
        ResetType,
        EarlyConsole,
        FwLogLevel,
        FirmwareError
    };
    $fn: {
        early_log,
        secure_boot_state,
        firmware_error_message,
        firmware_error_is_fatal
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

## 8.1 Hardware Watchdog Kick in Critical Operating Loop

```vetra
at $env:$path::$default <- "std.firmware" get { "HardwareWatchdog", "FirmwareError" }

$async $fn:"start_critical_runtime_loop"() -> Result[$void, FirmwareError] {
    # Initialize 10-second hardware watchdog timer
    $var: HardwareWatchdog wdt <- await HardwareWatchdog.initialize(10)?;
    wdt.set_pretimeout(2)?;                                   # NMI 2 s before reset -> crash dump

    $loop {
        # Perform kernel task execution
        # ...
        # Kick hardware watchdog countdown register only while the work loop is alive
        wdt.kick();                                           # SYNC-GATE: one MMIO store
        $yield;                                               # cooperative scheduler hand-off
    }
}
```

## 8.2 ACPI MADT Discovery & Measured Boot PCR Extension
```vetra
at $env:$path::$default <- "std.firmware" get {
    "AcpiParser", "AcpiParserExt", "TpmMeasuredBoot", "FirmwareError"
}

$async $fn:"verify_platform_firmware"(u64 rsdp_addr, &$arr[u8, 32] kernel_hash) -> Result[u32, FirmwareError] {
    $var: AcpiParser acpi <- AcpiParser.new(rsdp_addr)?;
    $var: $list[u32] lapics <- acpi.parse_madt_lapic_ids();
    await TpmMeasuredBoot.extend_pcr_sha256(8, kernel_hash)?;
    $ret Ok(lapics.len() as u32);
}
```

## 8.3 Boot hand-over: normalise the memory map and pick the kernel arena
```vetra
at $env:$path::$default <- "std.firmware" get { "BootInfoDescriptor", "MemoryRegionType", "FirmwareError" }

$fn:"choose_arena"(u64 multiboot_info) -> Result[(u64, u64), FirmwareError] {
    $var: BootInfoDescriptor boot <- BootInfoDescriptor.parse_multiboot2_tags(multiboot_info)?;
    boot.normalize()?;                                         # sorted, merged, overlap-free
    $match (boot.largest_usable_region()) {
        Some(r) -> { $ret Ok((r.physical_base_address, r.length_bytes)); },
        None    -> { $ret Err(FirmwareError::ERR_FW_MEMORY_MAP_INVALID); }
    }
}
```

## 8.4 Secure Boot attestation: measured PCR 7 vs event log
```vetra
at $env:$path::$default <- "std.firmware" get { "TpmDevice", "AcpiParser", "FirmwareError", "TpmHashAlg" }

$async $fn:"attest"(AcpiParser acpi, $buf[u8] nonce) -> Result[TpmQuote, FirmwareError] {
    $var: TpmDevice tpm <- await TpmDevice.probe(acpi)?;
    $var: $list[TpmEvent] log <- await tpm.event_log()?;
    $var: $buf[u8] pcr7 <- await tpm.read(7, TpmHashAlg.Sha256)?;
    $if (!replay_matches(log, 7, pcr7)) { $ret Err(FirmwareError::ERR_FW_TPM_EVENT_LOG_CORRUPT); }
    $ret await tpm.quote([0, 1, 2, 3, 4, 5, 7], nonce, 0x81010001u);   # AK handle in the endorsement-derived hierarchy
}
```

---

# 9. TYPED ERROR MODEL & EXTENDED FIRMWARE APIS

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `FirmwareError` -> `@error_band("E10260..E10279")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 9.1 Typed `FirmwareError` Enum & Helpers

```vetra
@error_band("E10260..E10279")
$enum: FirmwareError : uint16 {
    ERR_FW_INVALID_BOOT_MAGIC = 10260,       # Multiboot2 / UEFI magic or checksum mismatch (legacy ErrInvalidBootMagic)
    ERR_FW_RSDP_NOT_FOUND = 10261,           # ACPI RSDP signature "RSD PTR " missing (legacy ErrRsdpNotFound)
    ERR_FW_ACPI_CHECKSUM_INVALID = 10262,    # ACPI table 8-bit sum != 0 (legacy ErrAcpiChecksumInvalid)
    ERR_FW_ACPI_TABLE_MISSING = 10263,       # requested signature (e.g. MADT/FADT/DMAR) absent (legacy ErrAcpiTableMissing)
    ERR_FW_SLEEP_STATE_UNSUPPORTED = 10264,  # platform does not advertise S3/S4 in FADT/\_S3 (legacy ErrSleepStateUnsupported)
    ERR_FW_WATCHDOG_INIT_FAILED = 10265,     # hardware WDT (iTCO/SP805/ACPI WDAT) absent or locked (legacy ErrWatchdogInitFailed)
    ERR_FW_TPM_LOCALITY_BUSY = 10266,        # TPM 2.0 CRB/TIS locality request timed out (legacy ErrTpmLocalityBusy)
    ERR_FW_TPM_PCR_EXTEND_FAILED = 10267,    # TPM2_PCR_Extend returned non-zero RC (legacy ErrTpmPcrExtendFailed)
    ERR_FW_UEFI_VAR_NOT_FOUND = 10268,       # UEFI Runtime Variable absent (legacy ErrUefiVarNotFound)
    ERR_FW_UEFI_VAR_AUTH_FAILED = 10269,     # authenticated variable signature rejected (legacy ErrUefiVarAuthFailed)
    ERR_FW_SMBIOS_INVALID = 10270,           # SMBIOS anchor/checksum/string-set malformed
    ERR_FW_MEMORY_MAP_INVALID = 10271,       # zero-length, overlapping, unsorted (after normalize) or table-in-usable-RAM map
    ERR_FW_WATCHDOG_LOCKED = 10272,          # nowayout / hardware lock bit prevents stop or timeout change
    ERR_FW_TPM_NOT_PRESENT = 10273,          # no TPM2 table / device did not answer TPM2_Startup
    ERR_FW_TPM_EVENT_LOG_CORRUPT = 10274,    # event log malformed or does not replay to PCR values
    ERR_FW_CPPC_UNSUPPORTED = 10275,         # no HWP/CPPC/RAPL on this CPU
    ERR_FW_THERMAL_ZONE_MISSING = 10276,     # zone id not described by ACPI/DT/MSR
    ERR_FW_NOT_SUPPORTED = 10277,            # feature absent on this architecture / boot path
    ERR_FW_UEFI_STATUS(u32),                 # 10278: raw EFI_STATUS (error class, high bit set) from a runtime service
    ERR_FW_INVALID_ARGUMENT = 10279          # PCR index > 23, timeout outside caps, digest length mismatch, ...
}

$fn:"firmware_error_message"(FirmwareError err) -> string;
$fn:"firmware_error_is_fatal"(FirmwareError err) -> bool;      # true for INVALID_BOOT_MAGIC, MEMORY_MAP_INVALID, WATCHDOG_INIT_FAILED during early boot
```

Legacy `ErrXxx` names are accepted as aliases for one migration cycle.

## 9.2 Extended UEFI Runtime, ACPI FADT/DMAR & MSR Power APIs

```vetra
$struct: ThermalZoneReading {
    u32 zone_id;
    i32 temp_millicelsius;
    i32 critical_trip_millicelsius;
    Option[i32] passive_trip_millicelsius;     # ACPI _PSV
    Option[i32] hot_trip_millicelsius;         # ACPI _HOT
}

$class: "AcpiParserExt" {
    $fn:"verify_table_checksum"(u64 table_phys_addr) -> bool;
    $fn:"parse_fadt_pm1a_control"(&AcpiParser self) -> Result[u16, FirmwareError];
    $fn:"parse_hpet_base_addr"(&AcpiParser self) -> Option[u64];
    $fn:"parse_dmar_iommu_units"(&AcpiParser self) -> $list[u64];  # VT-d DRHD register bases
    $fn:"parse_mcfg"(&AcpiParser self) -> $list[EcamWindow];       # PCIe ECAM windows
    $fn:"parse_srat"(&AcpiParser self) -> $list[SratEntry];        # processor / memory affinity (NUMA)
    $fn:"parse_slit"(&AcpiParser self) -> Option[$list[u8]];       # N*N distance matrix, row-major
    $fn:"sleep_type"(&AcpiParser self, u8 s_state) -> Result[(u8, u8), FirmwareError];   # (SLP_TYPa, SLP_TYPb) from \_Sx via the minimal AML scanner
    $fn:"map_table"(&AcpiParser self, u64 phys) -> Result[&AcpiTableView, FirmwareError];
}

$struct: EcamWindow { u64 base; u16 segment; u8 bus_start; u8 bus_end; }
$struct: SratEntry { SratKind kind; u32 proximity_domain; u64 base_or_apic_id; u64 length; bool enabled; }
$enum: SratKind { Processor, Memory, X2Apic, Gicc, GenericInitiator }
```

**Edge cases**:
- `AcpiParser::new` validates both the 20-byte ACPI 1.0 checksum and the 36-byte ACPI 2.0+ extended checksum on `RSDP`; if `XSDT` is null, it falls back to 32-bit `RSDT` when `revision == 0`.
- `BootInfoDescriptor::parse_multiboot2_tags` rejects unaligned pointers (`multiboot_info_addr % 8 != 0`) or truncated tag lists with `ERR_FW_INVALID_BOOT_MAGIC`.
- `transition_to_sleep(S3SuspendToRam)` must flush CPU caches (`WBINVD` on x86, clean+invalidate on ARM) and save waking vector in FACS before writing `SLP_TYP | SLP_EN` to `PM1a_CNT`.
- `TpmMeasuredBoot::extend_pcr_sha256` with `pcr_index > 23` returns `ERR_FW_INVALID_ARGUMENT`.
- `UefiRuntimeServices` after `reset_system`/`ExitBootServices` failure: boot-services-only attributes (`bootservice_access` without `runtime_access`) are invisible at runtime; `get_variable` returns `ERR_FW_UEFI_VAR_NOT_FOUND`, not a status error.
- `HardwareWatchdog::kick` before `initialize` completes is a no-op returning immediately (not an error): the kick path must be callable from fault handlers.
- On hardware with `HW_REDUCED_ACPI` (Arm servers, Intel SoCs) the PM1 registers do not exist: `transition_to_sleep` uses the FADT `SLEEP_CONTROL_REG`/`SLEEP_STATUS_REG`; `parse_fadt_pm1a_control` returns `ERR_FW_NOT_SUPPORTED`.

---

# 10. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `BootInfoDescriptor` | yes | yes (immutable post-parse) | Owns parsed `memory_map` list | `O(T)` where `T` = Multiboot2 tags; `normalize` `O(M log M)` |
| `AcpiParser` | yes | yes (read-only firmware tables) | Borrows physical ACPI tables | `O(N)` table scan (`N <= 64`) |
| `SmbiosParser` | yes | yes (read-only) | Borrows SMBIOS table | `O(S)` structures |
| `PowerStateManager` | yes | no (per-core MSR / global PM1) | Singleton hardware power handle | `O(1)` MSR/port write; S3 `O(R)` registers saved |
| `HardwareWatchdog` | yes | yes (atomic MMIO/port kick) | Exclusive WDT hardware claim | `O(1)` kick |
| `TpmMeasuredBoot` / `TpmDevice` | yes | no (serialized TPM locality) | Exclusive TPM CRB/TIS handle | `O(1)` PCR extend (~1–5 ms HW); `O(E)` event-log replay |
| `UefiRuntimeServices` | yes | no (UEFI runtime lock required) | Borrows UEFI `RT` table | `O(1)` NVRAM access (10–200 ms flash write) |

---

# 11. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES (MIGRATION TABLES)

| Capability | C (EDK2 / Linux) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Multiboot2 / UEFI boot | `multiboot2.h` / `efi.h` | none in STL | none | `multiboot2` / `uefi` crates | none | `BootInfoDescriptor`, `UefiRuntimeServices` |
| E820 / memory map | `e820.h`, `GetMemoryMap` | none | none | `bootloader_api::MemoryRegions` | none | `MemoryMapEntry`, `normalize` |
| SMBIOS / DMI | `dmidecode`, EDK2 `SmbiosLib` | none | `dmidecode` (3rd party) | `smbios-lib` | none | `SmbiosParser` |
| ACPI table parsing | `ACPICA` (`AcpiGetTable`) | none | none | `acpi` crate | none | `AcpiParser`, `AcpiParserExt` |
| AML interpretation | `ACPICA` interpreter | none | none | `aml` crate | none | **Not provided** (only `\_Sx` scanner) |
| Sleep states / DVFS | `acpi_enter_sleep_state` / `cpufreq` | none | `psutil.sensors_battery` (query only) | OS-specific | none | `PowerStateManager` |
| HWP / CPPC / RAPL | `intel_pstate`, `amd_pstate`, `powercap` | none | none | `x86` crate (MSR) | none | `PowerStateManagerExt` |
| Idle states | `cpuidle`, `MWAIT` | none | none | `x86_64::instructions::hlt` | none | `enter_c_state` |
| Hardware Watchdog | Linux `/dev/watchdog` `ioctl` | none | `watchdog` (3rd party) | `watchdog` / HAL | none | `HardwareWatchdog` |
| TPM 2.0 PCR extend / quote | `tpm2-tss` (`Esys_PCR_Extend`, `Esys_Quote`) | `tpm2-tss` bindings | `tpm2-pytss` | `tss-esapi` | `tpm2-java` / TSS.Java | `TpmMeasuredBoot`, `TpmDevice` |
| UEFI variables / Secure Boot | `efivar`, `/sys/firmware/efi/efivars`, `sbctl` | none | `efivar` bindings | `uefi::runtime::get_variable` | none | `UefiRuntimeServices`, `secure_boot_state` |
| Capsule update | `fwupd` + `UpdateCapsule` | none | `fwupd` GI | `fwupd` crate | none | `update_capsule` |
| Early console / debugcon | `serial.c`, port `0xE9` | none | none | `uart_16550`, `uefi-services` | none | `early_log` |

---

# 12. PERFORMANCE & PLATFORM NOTES

- **x86_64**: `enter_c_state` uses `MONITOR`/`MWAIT` when `CPUID.05H` is supported, falling back to `HLT`; `HardwareWatchdog` binds to Intel `iTCO_wdt`, AMD `sp5100_tco`, or ACPI `WDAT`. S3 resume wakes in 16-bit real mode through the FACS waking vector; a 64-bit waking vector (`X_Firmware_Waking_Vector`) is used when `FACS.Flags` bit 1 (`64BIT_WAKE_SUPPORTED_F`) is set and the OS sets `OSPM_64BIT_WAKE_F`.
- **ARM64 / Embedded**: `enter_c_state` uses `WFI` / PSCI `CPU_SUSPEND`; firmware tables may come from DeviceTree (`/chosen`, `/reserved-memory`) via [`$std::devtools::firmware`](../devtools/std-devtools-firmware-library.md) when ACPI is absent. SBSA-compliant servers expose `GTDT`, `IORT`, `PPTT` and the `SBSA Generic Watchdog` (WDAT-less); `kick` writes the WRR register.
- **RISC-V**: SBI `HSM`/`SRST`/`SUSP` extensions replace ACPI sleep/reset; DeviceTree is the table source (`ERR_FW_NOT_SUPPORTED` for ACPI-only calls on non-ACPI platforms).
- **TPM Latency**: Hardware TPM 2.0 `extend_pcr_sha256` takes ~1–5 ms due to SPI/LPC bus and internal SHA-256 engine; never call from an ISR top-half. Firmware TPMs (fTPM, Pluton) answer in `< 1 ms`.
- **Memory-map size**: Multiboot2 maps and UEFI maps seldom exceed 256 entries; `normalize` is `O(M log M)` and allocates only a scratch `$list` in `$tier2_dram` (or a caller-provided slab for pre-`$vmem` use).
- **Determinism**: all parsers are pure functions of the byte image; they never read time or RNG; `kick_if_healthy` is deterministic given its token timestamps.

---

# 13. TESTING & BENCHMARK GUIDANCE

- Test `AcpiParser` and `BootInfoDescriptor` in unit tests using synthetic in-memory Multiboot2 tag buffers and valid-checksum ACPI `RSDP`/`XSDT`/`MADT` byte fixtures.
- Run QEMU/OVMF + `swtpm` integration tests via [`$std::devtools::firmware`](../devtools/std-devtools-firmware-library.md) `HilHarness` to verify UEFI NVRAM writes, TPM PCR extensions, and S3 suspend/resume cycles.
- Mandatory test matrix: (1) corrupted ACPI checksum, (2) truncated Multiboot2 tag, (3) watchdog timeout expiry -> NMI panic dump, (4) TPM PCR index out-of-bounds (`> 23`), (5) overlapping memory-map entries rejected by `normalize`, (6) SMBIOS string set without terminator, (7) event-log replay mismatch, (8) S3 save/restore of XSAVE state with AVX-512 enabled, (9) `kick_if_healthy` withholds the kick when one token is stale, (10) FADT `HW_REDUCED_ACPI` path.

```vetra
$test: "multiboot2_truncated_tag_rejected" {
    $var: $buf[u8] info <- build_mb2_info([tag(6, [0u8; 8]), tag_with_size(4, 2000u32)]);   # tag claims to extend past total_size
    assert_eq(BootInfoDescriptor.parse_multiboot2_tags(info.addr()).err(), Some(FirmwareError::ERR_FW_INVALID_BOOT_MAGIC));
}

$test: "memory_map_normalize_merges_and_rejects_overlap" {
    $var: BootInfoDescriptor b <- boot_with_map([
        entry(0x0u64, 0x9F000u64, MemoryRegionType::UsableRam),
        entry(0x9F000u64, 0x1000u64, MemoryRegionType::UsableRam)]);
    b.normalize().unwrap();
    assert_eq(b.memory_map.len(), 1u64);                                        # adjacent same-type merged
    $var: BootInfoDescriptor c <- boot_with_map([
        entry(0x0u64, 0x2000u64, MemoryRegionType::UsableRam),
        entry(0x1000u64, 0x2000u64, MemoryRegionType::Reserved)]);
    assert_eq(c.normalize().err(), Some(FirmwareError::ERR_FW_MEMORY_MAP_INVALID));
}

$test: "acpi_corrupt_checksum" {
    $var: $buf[u8] t <- valid_madt_bytes();
    t[9] = t[9] ^ 0xFFu8;                                                       # flip the checksum byte
    assert_eq(AcpiParserExt.verify_table_checksum(t.addr()), false);
}

$test: "tpm_pcr_out_of_range" {
    $var: $arr[u8, 32] h <- $arr[u8, 32].zeroed();
    assert_eq(TpmMeasuredBoot.extend_pcr_sha256(24, &h).await_blocking_in_test().err(), Some(FirmwareError::ERR_FW_INVALID_ARGUMENT));
}

$bench: "acpi_find_table_madt"(iterations: 100, warmup: 10) {
    $var: AcpiParser p <- AcpiParser.new(fixture_rsdp_addr()).unwrap();
    for (i in 0..1000000) { black_box(p.find_table("APIC")); }
}
```
