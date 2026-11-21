# UNIVERSAL HARDWARE DRIVER, MMIO & DMA FRAMEWORK ($std::driver)

- **NOTE**: This specification defines the complete Universal Hardware Driver, MMIO & DMA Framework (`$std::driver`, aliased as `$std::sys::driver`). It provides the driver model (bus/driver/device binding, `probe`/`remove`, managed resources), Memory-Mapped I/O (`MMIO`) register bitfield mappings, PCI Express device configuration (capabilities, MSI-X, AER, SR-IOV, FLR), USB device/host drivers, platform devices (device tree / ACPI), scatter-gather DMA descriptor rings with the IOMMU, power management, hot-plug, a character-device/`ioctl` surface and 24-bit compact ISR vector dispatch. For driver development tooling (MMIO trace/diff viewer, DMA/IOMMU verifier, `VirtPci`/`MockNvme` emulator, IOCTL fuzzer, hot-unplug compliance), see [`$std::devtools::sysdev`](../devtools/base/std-devtools-sysdev-library.md). Serial buses (I2C/SPI/UART/CAN/GPIO) are in [`std-bus-library.md`](std-bus-library.md); firmware tables (ACPI/UEFI) in [`std-firmware-library.md`](std-firmware-library.md); capabilities, page tables and the microkernel IPC in [`std-kernel-library.md`](std-kernel-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (E4001).
- **NOTE (round 2)**: Types follow the conventions form (`str`, `u8..u64`, `$void`, `Option[T]`, `Result[T, E]`; raw pointers keep the `*mut T` / `*const T` spelling already used by [`std-memory-ops-and-casting-library.md`](../core/std-memory-ops-and-casting-library.md)). The previous `Result[.., string]` returns are now `Result[.., DriverError]`. Old `$field: $arr[Option[PciBarDescriptor], 6]: bars` spelling is `$arr[Option[PciBarDescriptor], 6]`. **Execution classes** (Hyper-Async contract): single volatile register accesses (`MmioRegion.read_*`/`write_*`, barriers) are `COMPUTE` (one instruction, never parks, never allocates); everything that waits for hardware or the OS -- PCI config cycles beyond the cached header, `probe`, bus/device enumeration, DMA submit/reap, `wait_*`/`poll_*`, reset, power transitions, USB transfers, IOMMU invalidation waits, hot-plug events -- is `ASYNC` (returns `$handle[T]`, completion via `$intr`/`$intr_cycle`, the routine parks). The **only SYNC-GATE operations** are the minimal gates: (1) the interrupt **top-half acknowledge** (`InterruptController::acknowledge_irq`, `IsrContext::ack`), (2) the **IOMMU page-table/IOTLB commit** (`IommuDomain::map_iova/unmap_iova` final doorbell + invalidation-wait descriptor), (3) the **MMIO/DMA ordering fence** (`MmioRegion::memory_barrier`, `DmaAllocator::sync_*`), (4) the capability/ECC **trap** on a failing config/MMIO read (`ErrDeviceRemoved` all-ones detection), and (5) **constant-time zeroization** of DMA buffers marked secret. Each is annotated `SYNC-GATE` where it appears; nothing else in this module blocks.

## Table of contents

1. Architecture & sub-namespace layout
2. Driver model: bus, driver, device, `probe`/`remove`, managed resources (`$std::driver::core`)
3. Memory-mapped I/O (`$std::driver::mmio`), register bitfields
4. PCI Express device driver model (`$std::driver::pci`)
5. USB device & host driver model (`$std::driver::usb`)
6. Platform devices: device tree, ACPI, resources (`$std::driver::platform`)
7. Scatter-gather DMA, coherent buffers, descriptor rings (`$std::driver::dma`)
8. Compact ISR vectors & interrupt splitting (`$std::driver::irq`)
9. Formal state machine: hardware device driver (`$stmac`)
10. IOMMU DMA protection & top-half / bottom-half ISR pipeline (`$std::driver::iommu`)
11. Power management, reset and hot-plug (`$std::driver::pm`)
12. Character devices, `ioctl` and userspace drivers (`$std::driver::chardev`, VFIO/UIO)
13. Export declarations
14. Practical ingestion & usage examples
15. Typed error model & extended driver APIs (`DriverError`, `E10230..E10259`)
16. Thread-safety, ownership & complexity summary
17. Equivalent features in other languages and migration table
18. Performance & platform notes
19. Testing & benchmark guidance
20. Additional practical examples
21. Addendum export declarations

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::driver` bridges hardware silicon registers with high-level software abstraction layers:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::driver::core`** | `Bus`/`Driver`/`Device` registry, match tables, `probe`/`remove`, managed resources (`Devres`), deferred probe | `$vmem.$tier2_dram` |
| **`$std::driver::mmio`** | Memory-Mapped I/O volatile reads/writes with CPU memory fences (`mfence`, `dmb`), typed register bitfields | Physical Device Registers |
| **`$std::driver::pci`**  | PCIe configuration space probing, BAR physical-to-virtual mapping, capabilities, MSI/MSI-X setup, AER, SR-IOV | Host PCIe Root Complex |
| **`$std::driver::usb`** | USB descriptors, enumeration, control/bulk/interrupt/isochronous transfers, hot-plug | Host controller (xHCI/EHCI) rings |
| **`$std::driver::platform`** | Device-tree / ACPI-described devices, resources, clocks, resets, regulators, pinctrl | Firmware tables |
| **`$std::driver::dma`**  | Scatter-gather DMA descriptor rings, page-locking, cache line flushing, DMA masks | `$vmem.$tier2_dram` (Pinned DMA) |
| **`$std::driver::irq`**  | 24-bit compact ISR vector format, top-half acknowledge, bottom-half threaded worker | CPU Interrupt Controller (APIC) |
| **`$std::driver::iommu`** | IOVA domains, VT-d / AMD-Vi / Arm SMMU, ATS/PASID | IOMMU page tables |
| **`$std::driver::pm`** | D-states, runtime PM, suspend/resume, FLR/reset, hot-unplug | Device + platform |
| **`$std::driver::chardev`** | Character device nodes, `ioctl` command encoding, `poll`, `mmap`, VFIO/UIO userspace drivers | Kernel/user boundary |

Layering: a **driver** never talks to another driver's registers; it consumes a **bus** (`PciBus`, `UsbBus`, `PlatformBus`) that hands it a `Device` with resources, and exports a **class interface** (block, net, input, char) defined by the owning subsystem docs. Memory ordering and the instruction-level fences are defined in [`std-sync-library.md`](../core/std-sync-library.md) (`MemoryOrder`) and [`std-memory-ops-and-casting-library.md`](../core/std-memory-ops-and-casting-library.md) (`read_volatile`/`write_volatile`).

---

# 2. DRIVER MODEL: BUS, DRIVER, DEVICE & MANAGED RESOURCES (`$std::driver::core`)

## 2.1 Types

```vetra
$enum: BusKind { Pci, Usb, Platform, Acpi, I2c, Spi, Virtio, Mdio, Auxiliary }

$struct: DeviceId {                      # a match-table entry; a field of `None` is a wildcard
    BusKind bus;
    Option[u32] vendor;                  # PCI vendor / USB idVendor
    Option[u32] device;                  # PCI device / USB idProduct
    Option[u32] sub_vendor;
    Option[u32] sub_device;
    Option[u32] class_code;              # PCI class<<8|subclass<<..; USB class/subclass/protocol triple packed
    Option[u32] class_mask;
    Option[str] compatible;              # device-tree compatible string, ACPI _HID/_CID
    u64 driver_data;                     # opaque value returned to `probe` (chip variant selector)
}

$struct: DeviceInfo {
    u64 device_id;                       # unique, never reused within boot
    BusKind bus;
    str name;                            # "0000:3b:00.0", "usb1-1.2", "serial@fe001000"
    Option[u64] parent;                  # bridge / hub / platform bus
    $list[DeviceResource] resources;
    u64 dma_mask;                        # bits the device can address (default 32 until set)
    Option[str] numa_node;
    bool removable;
}

$enum: DeviceResource {
    Mem(u64 start, u64 len, bool prefetchable),
    Io(u16 start, u16 len),
    Irq(u32 number, IrqTrigger trigger),
    Dma(u32 channel),
    Bus(u8 number),
    Clock(str name, u64 rate_hz),
    Reset(str name),
    Gpio(str name, u32 pin, bool active_low),
    Regulator(str name, u32 microvolts)
}

$enum: IrqTrigger { EdgeRising, EdgeFalling, EdgeBoth, LevelHigh, LevelLow }

$trait: Driver {
    $fn:"name"() -> str;
    $fn:"id_table"() -> $list[DeviceId];
    $fn:"probe"(&mut Device dev, &DeviceId matched) -> $handle[Result[$void, DriverError]];     # ASYNC; ErrProbeDefer means "retry when a dependency appears"
    $fn:"remove"(&mut Device dev) -> $handle[$void];                                              # ASYNC; must be idempotent and infallible
    $fn:"shutdown"(&mut Device dev) -> $handle[$void];                                            # quiesce DMA before kexec/reboot
    $fn:"suspend"(&mut Device dev, PmMessage msg) -> $handle[Result[$void, DriverError]];
    $fn:"resume"(&mut Device dev) -> $handle[Result[$void, DriverError]];
}

$class: "Device" {
    $fn:"info"() -> &DeviceInfo;                                                      # COMPUTE
    $fn:"resource_mem"(u32 index) -> Option[(u64, u64)];                            # COMPUTE
    $fn:"resource_irq"(u32 index) -> Option[u32];                                   # COMPUTE
    $fn:"set_dma_mask"(u8 bits) -> Result[$void, DriverError];                  # ErrNotSupported when the platform cannot satisfy it
    $fn:"devres"() -> &mut Devres;
    $fn:"set_drvdata"($buf[u8] data) -> $void;                                  # driver-private state, owned by the device until remove
    $fn:"drvdata"() -> Option[&$buf[u8]];
    $fn:"log"(LogLevel level, str msg) -> $void;                                    # prefixed with the device name
}

$class: "DriverRegistry" {
    $fn:"register"(Driver drv) -> Result[u32, DriverError];                    # COMPUTE; triggers matching against existing devices (ASYNC probes are queued)
    $fn:"unregister"(str name) -> $handle[$void];                              # ASYNC: unbinds all devices (calls `remove`)
    $fn:"bind"(u64 device_id, str driver_name) -> $handle[Result[$void, DriverError]];    # manual bind (sysfs `bind` equivalent)
    $fn:"unbind"(u64 device_id) -> $handle[Result[$void, DriverError]];
    $fn:"devices"() -> $list[DeviceInfo];
}
```

Matching: for a new device the registry scans registered drivers' `id_table` in registration order; an entry matches when every non-`None` field equals the device's value (class matching uses `(dev.class & class_mask) == class_code`); the first match wins unless a more specific entry (more non-`None` fields) exists in another driver, in which case the specific one is preferred (same rule as Linux `pci_match_id` + driver_override). `driver_override` (per device) forces one driver by name or `"none"`.

Probe contract: `probe` runs in a routine owned by the device; on `Err(ErrProbeDefer)` the registry re-queues it when any new device appears (bounded retries, `deferred_probe_timeout` default 10 s, then `ErrProbeFailed`); on any other `Err` all resources acquired through `Devres` are released in reverse order automatically and the device stays `Unbound`. `remove` can run concurrently with in-flight operations: the driver must quiesce (stop DMA, mask IRQs) and the framework cancels outstanding handles belonging to the device (their completion is `Err(ErrDeviceRemoved)`).

## 2.2 Managed resources (`Devres`)

```vetra
$class: "Devres" {
    $fn:"map_mem"(u32 resource_index) -> Result[MmioRegion, DriverError];                       # auto-unmap on remove/probe failure
    $fn:"request_irq"(u32 irq, $fn(IsrContext) -> IrqReturn top, Option[$fn() -> $void] bottom) -> Result[IrqHandle, DriverError];
    $fn:"alloc_coherent"(u64 size, u64 align) -> Result[CoherentDmaBuffer, DriverError];
    $fn:"add_action"($fn() -> $void undo) -> $void;                                               # custom cleanup, LIFO
    $fn:"enable_clock"(str name) -> $handle[Result[$void, DriverError]];
    $fn:"deassert_reset"(str name) -> $handle[Result[$void, DriverError]];
    $fn:"release_all"() -> $void;                                                                   # called by the framework; LIFO order
}
```

Everything acquired through `Devres` is released in **reverse acquisition order** when `probe` fails or the device is removed -- the guarantee that removes the classic C `goto err_*` ladder (Linux `devm_*`, Rust-for-Linux `Devres[T]`).

---

# 3. MEMORY-MAPPED I/O (`MMIO`) ($std::driver::mmio)

Provides type-safe volatile access to device register banks:

```vetra
$class: "MmioRegion" {
    $field: u64 physical_base_address;
    $field: *mut u8 virtual_mapped_base;
    $field: u64 size_bytes;

    $fn:"map"(u64 phys_base, u64 size_bytes) -> Result[MmioRegion, DriverError];       # COMPUTE: mapping is a page-table edit through the kernel VM service; fails with ErrBarUnmapped
    $fn:"read_u8"(u64 offset) -> u8;
    $fn:"read_u16"(u64 offset) -> u16;
    $fn:"read_u32"(u64 offset) -> u32;
    $fn:"read_u64"(u64 offset) -> u64;
    $fn:"write_u8"(u64 offset, u8 val) -> $void;
    $fn:"write_u16"(u64 offset, u16 val) -> $void;
    $fn:"write_u32"(u64 offset, u32 val) -> $void;
    $fn:"write_u64"(u64 offset, u64 val) -> $void;
    $fn:"memory_barrier"() -> $void;                                                   # SYNC-GATE (ordering fence)
}
```

(`MmioRegion` accessors are shared-access operations: the register file is the shared hardware state, so concurrency control is the driver's lock, not the borrow checker; signatures carry no receiver.)

## 3.1 Access rules

| Rule | Detail |
| :--- | :--- |
| Volatility | each `read_*`/`write_*` is exactly one load/store of the stated width, never merged, split, elided or reordered by the compiler (`read_volatile`/`write_volatile`); `u64` accesses on 32-bit targets are two `u32` accesses in **low-then-high** order unless the device declares otherwise (`MmioQuirks::HiLo`) |
| Alignment | offset must be naturally aligned (`offset % width == 0`), else `ErrInvalidOffset` (checked) / trap (unchecked) |
| Bounds | `offset + width <= size_bytes` |
| Memory type | x86-64: UC or WC page attribute chosen from the BAR's `prefetchable` flag (UC default, WC for prefetchable framebuffers; `map_wc` explicit); ARM64: Device-nGnRE (`MAIR` attribute) default, Device-nGnRnE for `map_strict`; RISC-V: PMA/PBMT `IO` |
| Posted writes | PCIe memory writes are posted: a later read from the same device flushes them (read-back idiom, Section 18) |
| Endianness | registers are device-endian; helper `read_u32_le/be`, `write_u32_le/be` convert explicitly; no implicit swap |
| Multi-register atomicity | none: sequences needing atomicity use the device's latch/lock bits or the driver's `Mutex`; `read_u64` tearing is device-specific |
| Atomics | MMIO space does not support CPU `$atomic[T]` RMW; use the device's set/clear register pairs |

## 3.2 Typed registers and bitfields

```vetra
$struct: RegDef {
    str name;
    u64 offset;
    u8 width_bits;                       # 8 | 16 | 32 | 64
    RegAccess access;                    # RO | WO | RW | W1C | RC | W1S
    u64 reset_value;
    $list[BitField] fields;
}

$enum: RegAccess { RO, WO, RW, W1C, W1S, RC, RW1C }

$struct: BitField { str name; u8 lsb; u8 width; RegAccess access; Option[str] enum_name; }

$class: "RegisterBlock" {
    $fn:"new"(MmioRegion region, $list[RegDef] defs) -> Result[RegisterBlock, DriverError];            # ErrRegisterOverlap on conflicting offsets
    $fn:"read"(str reg) -> Result[u64, DriverError];                                            # ErrNoSuchRegister
    $fn:"write"(str reg, u64 value) -> Result[$void, DriverError];                               # ErrRegisterReadOnly for RO
    $fn:"read_field"(str reg, str field) -> Result[u64, DriverError];
    $fn:"modify"(str reg, str field, u64 value) -> Result[$void, DriverError];                   # read-modify-write; `W1C`/`RC` fields are never read-modified-written (would clear them) -- the modify writes 0 to those bits
    $fn:"write_field_only"(str reg, str field, u64 value) -> Result[$void, DriverError];         # write-only form for W1C/WO registers: other fields written as reset value or 0
    $fn:"wait_for"(str reg, str field, u64 expected, u64 timeout_us) -> $handle[Result[$void, DriverError]];   # ASYNC poll with backoff: spin for <= 2 us, then parks on a timer and re-reads; ErrDmaTimeout-class ErrRegisterTimeout on expiry
    $fn:"dump"() -> str;                                                                          # decoded register map (for the sysdev MMIO trace viewer)
}
```

Generated code: the `$@RegisterMap` decorator form (defined by the conventions' decorator mechanism, [`std-higher-order-functions-library.md`](../core/std-higher-order-functions-library.md)) may generate typed accessors from a `$struct` of `RegDef`s -- **PENDING CONVENTION (R2-G1-07)**: no register-bank decorator is defined yet; Rust `tock-registers` `register_bitfields!`, Linux `FIELD_PREP/FIELD_GET` macros, C bitfield structs (implementation-defined layout, unusable for MMIO), C++ none, Java none, Python `ctypes.Structure`. Proposed: `$@RegisterMap` on a `$struct`; until then `RegisterBlock` is the runtime form.

`W1C` fields (write-1-to-clear interrupt status) are the main foot-gun: `modify` on a `W1C` field writes `1` to the named bit and `0` to all other `W1C` bits of that register so unrelated pending bits are not acknowledged by accident.

---

# 4. PCI EXPRESS DEVICE DRIVER MODEL ($std::driver::pci)

```vetra
$struct: PciBarDescriptor {
    u8 bar_index;
    u64 physical_address;
    u64 length_bytes;
    bool is_mmio;
    bool is_prefetchable;
    bool is_64bit;
}

$struct: PciAddress { u16 segment; u8 bus; u8 device; u8 function; }

$class: "PciDevice" {
    $field: u16 vendor_id;
    $field: u16 device_id;
    $field: u8 bus;
    $field: u8 device;
    $field: u8 function;
    $field: $arr[Option[PciBarDescriptor], 6] bars;
    $field: u8 revision;
    $field: u32 class_code;           # base class << 16 | subclass << 8 | prog_if
    $field: u16 subsystem_vendor;
    $field: u16 subsystem_device;

    $fn:"probe"(u8 bus, u8 device, u8 function) -> $handle[Result[PciDevice, DriverError]];        # ASYNC: config cycle; retries a CRS-completed config read (0x0001 vendor) up to 1 s per PCIe spec
    $fn:"enable_bus_mastering"() -> $handle[Result[$void, DriverError]];                    # ASYNC: sets Command.BME; verified by read-back
    $fn:"map_bar"(u8 bar_index) -> Result[MmioRegion, DriverError];
    $fn:"enable_msix"(u16 num_vectors) -> $handle[Result[MsiXTable, DriverError]];        # ASYNC (table programming + masking)
}
```

Return of `enable_msix`: the [`MsiXTable`](std-interrupts-library.md) of the interrupts library (allocated vectors, per-queue affinity).

## 4.1 Configuration space, capabilities, extended capabilities

```vetra
$enum: PciCapability {
    PowerManagement  <- 0x01, Msi <- 0x05, PciExpress <- 0x10, MsiX <- 0x11,
    VendorSpecific   <- 0x09, Sata <- 0x12, AdvancedFeatures <- 0x13, EnhancedAllocation <- 0x14, FlatteningPortalBridge <- 0x15
}

$enum: PciExtCapability {
    Aer <- 0x0001, VirtualChannel <- 0x0002, DeviceSerialNumber <- 0x0003, PowerBudgeting <- 0x0004,
    RootComplexLinkDecl <- 0x0005, AccessControlServices <- 0x000D, Ats <- 0x000F, SrIov <- 0x0010,
    Pri <- 0x0013, Pasid <- 0x001B, Ltr <- 0x0018, L1PmSubstates <- 0x001E, Dpc <- 0x001D, Doe <- 0x002E, Cxl_Dvsec <- 0x0023
}

$class: "PciDeviceExt" {
    $fn:"read_config_u8"(u16 offset) -> $handle[Result[u8, DriverError]];       # ASYNC (ECAM access may be remote on hotplug paths); offsets 0..4095
    $fn:"read_config_u16"(u16 offset) -> $handle[Result[u16, DriverError]];
    $fn:"read_config_u32"(u16 offset) -> $handle[Result[u32, DriverError]];
    $fn:"write_config_u16"(u16 offset, u16 val) -> $handle[Result[$void, DriverError]];
    $fn:"write_config_u32"(u16 offset, u32 val) -> $handle[Result[$void, DriverError]];
    $fn:"find_capability"(u8 cap_id) -> $handle[Option[u8]];                    # walks the capability list (<= 48 entries, loop-guarded)
    $fn:"find_ext_capability"(u16 ext_id) -> $handle[Option[u16]];              # walks offsets from 0x100
    $fn:"set_power_state_d0"() -> $handle[Result[$void, DriverError]];
    $fn:"reset_flr"() -> $handle[Result[$void, DriverError]];                 # Function-Level Reset (100 ms settle, polls transactions-pending)
    $fn:"size_bar"(u8 bar_index) -> $handle[Result[u64, DriverError]];      # write all-ones, read back, restore (decode disabled during sizing)
    $fn:"enable_device"() -> $handle[Result[$void, DriverError]];             # Command.MEM/IO enable per BAR types
    $fn:"disable_device"() -> $handle[$void];
    $fn:"set_master"(bool on) -> $handle[Result[$void, DriverError]];
    $fn:"link_status"() -> $handle[Result[PcieLinkStatus, DriverError]];
    $fn:"enable_msi"(u16 vectors) -> $handle[Result[$list[u32], DriverError]];      # legacy MSI (up to 32, power of two)
    $fn:"alloc_irq_vectors"(u16 min, u16 max, u8 flags) -> $handle[Result[u16, DriverError]];  # flags: MSIX|MSI|INTX, tries in that order (Linux pci_alloc_irq_vectors)
}

$struct: PcieLinkStatus { u8 speed_gts_x10; u8 width; bool training; bool dll_active; u8 max_speed_gts_x10; u8 max_width; }   # speed in tenths of GT/s: 25, 50, 80, 160, 320, 640
```

Rules: the standard header (offsets 0x00-0x3F) is cached at `probe`; reads of vendor ID returning `0xFFFF` / any read of all-ones from a register that cannot be all-ones is treated as **device removed** (the SYNC-GATE trap: `ErrDeviceRemoved`, FSM -> `ERROR_HALTED`). BAR sizing masks the low bits (`0xF` memory, `0x3` I/O), handles 64-bit BAR pairs (consumes two indexes) and the ROM BAR (bit 0 enable); a zero size yields `ErrBarSizeZero`. `write_config_*` to read-only fields is silently ignored by hardware but the framework verifies read-back for the Command and PM control registers.

## 4.2 Advanced Error Reporting, SR-IOV, ATS/PASID, DPC

```vetra
$struct: AerStatus { u32 uncorrectable; u32 correctable; u32 header_log0; u32 header_log1; u32 header_log2; u32 header_log3; bool fatal; }

$class: "PciAdvanced" {
    $fn:"aer_read_and_clear"(&PciDevice dev) -> $handle[Result[AerStatus, DriverError]];          # ASYNC; RW1C status registers cleared after logging
    $fn:"aer_mask"(&PciDevice dev, u32 uncorrectable_mask, u32 correctable_mask) -> $handle[Result[$void, DriverError]];
    $fn:"sriov_enable"(&PciDevice pf, u16 num_vfs) -> $handle[Result[$list[PciAddress], DriverError]];   # ErrSriovUnsupported; VF BARs derived from the PF's VF BAR array
    $fn:"sriov_disable"(&PciDevice pf) -> $handle[$void];
    $fn:"ats_enable"(&PciDevice dev, u8 stu) -> $handle[Result[$void, DriverError]];             # requires an ATS-capable IOMMU domain
    $fn:"pasid_enable"(&PciDevice dev) -> $handle[Result[u8, DriverError]];                       # returns max PASID width
    $fn:"dpc_status"(&PciDevice port) -> $handle[Result[u16, DriverError]];                           # Downstream Port Containment trigger status
}
```

AER policy: correctable errors are counted and logged (rate-limited); non-fatal uncorrectable errors trigger the driver's `error_detected` recovery callback (slot reset optional); fatal errors transition the device to `ERROR_HALTED`, the port is reset (secondary bus reset, 2 s link retrain wait with `ASYNC` polling) and the driver re-probed. DPC containment (a link-down on a downstream port) is delivered as `HotplugEvent::SurpriseRemoval` (Section 11).

---

# 5. USB DEVICE & HOST DRIVER MODEL ($std::driver::usb)

Kernel-side USB class drivers and `libusb`-class userspace access share one descriptor/transfer API.

```vetra
$struct: UsbDeviceDescriptor {
    u16 bcd_usb; u8 device_class; u8 device_subclass; u8 device_protocol; u8 max_packet_size0;
    u16 vendor_id; u16 product_id; u16 bcd_device;
    u8 manufacturer_idx; u8 product_idx; u8 serial_idx; u8 num_configurations;
}

$struct: UsbInterfaceDescriptor { u8 number; u8 alt_setting; u8 num_endpoints; u8 class; u8 subclass; u8 protocol; u8 string_idx; }

$struct: UsbEndpointDescriptor { u8 address; u8 attributes; u16 max_packet_size; u8 interval; }

$enum: UsbSpeed { Low, Full, High, Super, SuperPlus, SuperPlus2x2 }
$enum: UsbTransferType { Control, Isochronous, Bulk, Interrupt }
$enum: UsbDirection { Out, In }

$struct: UsbSetupPacket { u8 request_type; u8 request; u16 value; u16 index; u16 length; }

$class: "UsbDevice" {
    $fn:"descriptor"() -> &UsbDeviceDescriptor;
    $fn:"speed"() -> UsbSpeed;
    $fn:"configuration"(u8 index) -> Result[$list[UsbInterfaceDescriptor], DriverError];
    $fn:"claim_interface"(u8 number) -> $handle[Result[UsbInterface, DriverError]];       # ErrUsbBusy when another driver owns it (detach_kernel_driver option)
    $fn:"set_configuration"(u8 value) -> $handle[Result[$void, DriverError]];
    $fn:"control_transfer"(UsbSetupPacket setup, &mut $buf[u8] data, u64 timeout_ms) -> $handle[Result[u32, DriverError]];
    $fn:"string_descriptor"(u8 index, u16 lang_id) -> $handle[Result[str, DriverError]];  # UTF-16LE -> UTF-8
    $fn:"reset"() -> $handle[Result[$void, DriverError]];
    $fn:"clear_halt"(u8 endpoint) -> $handle[Result[$void, DriverError]];
}

$class: "UsbInterface" {
    $fn:"bulk_transfer"(u8 endpoint, &mut $buf[u8] data, u64 timeout_ms) -> $handle[Result[u32, DriverError]];
    $fn:"interrupt_transfer"(u8 endpoint, &mut $buf[u8] data, u64 timeout_ms) -> $handle[Result[u32, DriverError]];
    $fn:"submit_async"(UsbTransfer xfer) -> $handle[Result[u32, DriverError]];             # streaming URB-style submission (isochronous requires this form)
    $fn:"set_alt_setting"(u8 alt) -> $handle[Result[$void, DriverError]];
    $fn:"release"() -> $handle[$void];
}

$struct: UsbTransfer { u8 endpoint; UsbTransferType kind; $buf[u8] buffer; $list[(u32, u32)] iso_packets; u64 timeout_ms; bool short_not_ok; bool zero_packet; }

$enum: UsbHotplugEvent { Arrived(UsbDeviceDescriptor), Left(u64 device_id) }

$class: "UsbHost" {
    $fn:"watch"(Option[u16] vendor, Option[u16] product) -> $handle[$stream[UsbHotplugEvent]];   # see R2-G1-03
    $fn:"open"(u16 vendor, u16 product, Option[str] serial) -> $handle[Result[UsbDevice, DriverError]];
}
```

Semantics: transfers are `ASYNC`; a transfer returning `STALL` maps to `ErrUsbStall` (then `clear_halt`); a babble/transaction error to `ErrUsbTransfer(i32)`; a cancelled transfer (device unplug) completes with `ErrDeviceRemoved`; short transfers return the actual count; zero-length packets are only sent with `zero_packet`. The control endpoint 0 setup/standard requests (`GET_DESCRIPTOR`, `SET_ADDRESS`, `SET_CONFIGURATION`, `GET_STATUS`, `CLEAR_FEATURE`, `SET_INTERFACE`) follow USB 2.0 ch.9 / USB 3.2 ch.9. Isochronous scheduling (`interval` in 125 us microframes for high speed) uses `submit_async` with a pre-queued ring (>= 2 transfers) to avoid underrun. Host controller interface (xHCI command/transfer/event rings, EHCI, OHCI, UHCI) is implemented by the host-controller driver through [`DmaRingBuffer`](#7-scatter-gather-dma-coherent-buffers--descriptor-rings-stddriverdma); class drivers (HID, mass-storage BOT/UAS, CDC-ACM/ECM/NCM, audio class, DFU) are separate crates built on this API.

---

# 6. PLATFORM DEVICES: DEVICE TREE, ACPI & RESOURCES (`$std::driver::platform`)

```vetra
$struct: DtNode { str path; str name; $map[str, $buf[u8]] properties; $list[u64] children; Option[u64] parent; u32 phandle; }

$class: "DeviceTree" {
    $fn:"parse_fdt"(&$buf[u8] blob) -> Result[DeviceTree, DriverError];                  # COMPUTE; validates header magic 0xD00DFEED, totalsize, version >= 17, structure bounds
    $fn:"find_compatible"(str compatible) -> $list[u64];
    $fn:"read_u32"(u64 node, str prop, u32 index) -> Option[u32];
    $fn:"read_reg"(u64 node, u32 index) -> Option[(u64, u64)];                    # honours #address-cells / #size-cells and `ranges` translation up the tree
    $fn:"read_string_list"(u64 node, str prop) -> $list[str];
    $fn:"resolve_phandle"(u32 phandle) -> Option[u64];
    $fn:"interrupt_map"(u64 node, u32 index) -> Option[DeviceResource];           # `interrupt-parent` / `interrupt-map` translation
    $fn:"overlay_apply"(&$buf[u8] dtbo) -> Result[$void, DriverError];
}

$class: "AcpiDevice" {
    $fn:"hid"() -> Option[str];                                                     # _HID / _CID
    $fn:"crs_resources"() -> $handle[Result[$list[DeviceResource], DriverError]];   # ASYNC: evaluates _CRS (AML interpreter in std-firmware)
    $fn:"dsd_property"(str key) -> Option[$buf[u8]];                              # _DSD device properties (UUID daffd814-...)
    $fn:"power_on"() -> $handle[Result[$void, DriverError]];                    # _PS0
}

$class: "PlatformBus" {
    $fn:"enumerate"(&DeviceTree dt) -> $list[DeviceInfo];                     # nodes with a `compatible` and status != "disabled"
    $fn:"enumerate_acpi"() -> $handle[$list[DeviceInfo]];
    $fn:"get_clock"(&DeviceInfo dev, str name) -> Result[ClockHandle, DriverError];
    $fn:"get_reset"(&DeviceInfo dev, str name) -> Result[ResetHandle, DriverError];
}

$class: "ClockHandle" {
    $fn:"enable"() -> $handle[Result[$void, DriverError]];
    $fn:"disable"() -> $handle[$void];
    $fn:"set_rate"(u64 hz) -> $handle[Result[u64, DriverError]];             # returns achieved rate
    $fn:"rate"() -> u64;
}
```

`ErrProbeDefer` is the standard answer when `get_clock`/`get_reset`/supplier regulators are not yet registered (device-links ordering without a global init order). Match strings: the DT `compatible` list is matched most-specific-first against `DeviceId.compatible`.

---

# 7. SCATTER-GATHER DMA, COHERENT BUFFERS & DESCRIPTOR RINGS ($std::driver::dma)

```vetra
$struct: DmaDescriptor {
    u64 source_or_dest_phys_addr;
    u32 buffer_length;
    u16 flags;                  # End-of-packet, interrupt-on-complete
    u16 status;
}

$class: "DmaRingBuffer" {
    $field: u32 ring_capacity;
    $field: *mut DmaDescriptor ring_descriptors;
    $field: $atomic[u32] head;
    $field: $atomic[u32] tail;

    $fn:"new"(u32 capacity) -> Result[DmaRingBuffer, DriverError];                          # capacity power of two; descriptor ring allocated coherent
    $fn:"submit_transfer"(u64 physical_address, u32 length, bool interrupt) -> Result[u32, DriverError];   # COMPUTE (descriptor write + release fence); ErrDmaRingFull
    $fn:"reap_completions"() -> $list[u32];                                       # COMPUTE: harvests slots whose status DONE bit is set (acquire loads)
    $fn:"wait_completion"(u32 slot, u64 timeout_ms) -> $handle[Result[u16, DriverError]];   # ASYNC: parks until the completion IRQ; returns descriptor status; ErrDmaTimeout
}
```

The ring is single-producer/single-consumer lock-free (head owned by the submitter, tail by the reaper); occupied slots = `(head - tail) mod capacity`; one slot is left empty so `head == tail` means empty and `(head + 1) % cap == tail` means full. Doorbell write is the caller's job after a write barrier (Section 18).

## 7.1 DMA API: coherent memory, streaming mappings, masks

```vetra
$enum: MemoryBarrierKind {
    Full,                       # x86 mfence / ARM dmb sy
    Read,                       # x86 lfence / ARM dmb ld
    Write                       # x86 sfence / ARM dmb st
}

$enum: DmaDirection {
    ToDevice,
    FromDevice,
    Bidirectional,
    None
}

$struct: ScatterGatherEntry {
    u64 dma_iova_addr;
    u32 byte_length;
    u32 flags;
}

$struct: CoherentDmaBuffer {
    *mut u8 virtual_addr;
    u64 physical_addr;
    u64 iova_addr;
    u64 size_bytes;
    bool secret;                # zeroized in constant time on free
}

$struct: DmaPool { u64 block_size; u64 align; u64 boundary; u32 free_blocks; }

$class: "DmaAllocator" {
    $fn:"alloc_coherent"(u64 size_bytes, u64 align_bytes) -> $handle[Result[CoherentDmaBuffer, DriverError]];        # ASYNC (may reclaim/compact pinned memory)
    $fn:"alloc_coherent_in"(&Device dev, u64 size_bytes, u64 align_bytes) -> $handle[Result[CoherentDmaBuffer, DriverError]];   # honours the device's dma_mask and NUMA node
    $fn:"free_coherent"(CoherentDmaBuffer buf) -> $void;                                                           # SYNC-GATE only for secret buffers (constant-time zeroization)
    $fn:"sync_for_device"(&CoherentDmaBuffer buf, DmaDirection dir) -> $void;                                       # SYNC-GATE (cache clean + barrier on non-coherent targets)
    $fn:"sync_for_cpu"(&CoherentDmaBuffer buf, DmaDirection dir) -> $void;                                          # SYNC-GATE (cache invalidate + barrier)
    $fn:"map_scatter_gather"(&IommuDomain dom, &$buf[u8] host_buf, DmaDirection dir) -> $handle[Result[$list[ScatterGatherEntry], DriverError]];
    $fn:"map_single"(&Device dev, &$buf[u8] buf, DmaDirection dir) -> $handle[Result[u64, DriverError]];            # streaming mapping, returns the bus address; bounce buffer (SWIOTLB) when the buffer lies above dma_mask
    $fn:"unmap_single"(&Device dev, u64 bus_addr, u64 len, DmaDirection dir) -> $handle[$void];
    $fn:"pool_create"(&Device dev, u64 block_size, u64 align, u64 boundary) -> Result[DmaPool, DriverError];
    $fn:"pool_alloc"(&mut DmaPool pool) -> $handle[Result[CoherentDmaBuffer, DriverError]];
    $fn:"pool_free"(&mut DmaPool pool, CoherentDmaBuffer b) -> $void;
    $fn:"fence"(MemoryBarrierKind kind) -> $void;                                                                  # SYNC-GATE
    $fn:"max_segment_size"(&Device dev) -> u32;
}
```

Constraints: buffers handed to a device must be **pinned** (`$vmem` pin count held until `unmap`) and resident in `$tier2_dram` (host DMA) or `$tier1_vram` for peer-to-peer; `$tier3_cxl` memory is DMA-able only when the device supports CXL.cache/ATS (otherwise `ErrNotSupported`). `Bidirectional` mappings cost an extra cache maintenance pass on non-coherent platforms. A 32-bit-limited device gets bounce buffering transparently (copy cost reported by `dma_bounce_bytes` counter).

---

# 8. COMPACT ISR VECTORS & INTERRUPT SPLITTING ($std::driver::irq)

Encodes hardware interrupts into the standard 24-bit compact ISR vector format (`u32 ISR = MASK[4] | ID[20]`). For PCIe MSI-X vector tables (`PciDevice::enable_msix` -> `MsiXTable`), DMA completion IRQ chains (`SharedIrqChain`, `ThreadedIrqWorker`), MMIO fault traps (`IsrErrorBridge::run_trap_guarded`), multi-architecture IDT/IVT/APIC/GIC/PLIC/NVIC controllers, customizable `CustomInterruptBuilder` pipelines, `$@ InterruptHandler` decorators, and `$std::errors` fault bridges, see [`$std::interrupts`](std-interrupts-library.md):

```vetra
$struct: IsrVector {
    u32 raw_vector; # High 4 bits = class mask, low 20 bits = interrupt vector id
}

$enum: IrqReturn { None, Handled, WakeBottomHalf }

$struct: IsrContext { IsrVector vector; u32 irq_number; u32 cpu; u64 timestamp_ticks; }

$struct: IrqHandle { u32 irq_number; u32 id; }

$class: "InterruptController" {
    $fn:"register_irq"(u32 irq_number, $fn(IsrVector) -> $void top_half_handler, $fn() -> $void bottom_half_worker) -> Result[IrqHandle, DriverError];
    $fn:"acknowledge_irq"(u32 irq_number) -> $void;           # SYNC-GATE: top-half ack (EOI / GICC_EOIR / PLIC claim-complete)
    $fn:"mask_irq"(u32 irq_number) -> $void;
    $fn:"unmask_irq"(u32 irq_number) -> $void;
    $fn:"free_irq"(IrqHandle h) -> $handle[$void];            # ASYNC: waits for in-flight handlers (synchronize_irq)
    $fn:"set_affinity"(IrqHandle h, $list[u32] cpus) -> Result[$void, DriverError];
    $fn:"synchronize"(u32 irq_number) -> $handle[$void];
}
```

Top-half rules (hard): runs with the line masked or edge latched, `<= 2 us` budget, no allocation, no `await`, no blocking, only `COMPUTE` operations, `IsrContext::ack()` then `IrqReturn::WakeBottomHalf` to hand the work to the `$nano_routine`/`$micro_routine` bottom half (Section 10). Shared level-triggered lines: every handler reads its own status register and returns `None` if the interrupt was not its own; an interrupt claimed by nobody 100 000 times in a row masks the line (spurious-interrupt guard, `ErrIrqStorm`).

---

# 9. FORMAL STATE MACHINE: HARDWARE DEVICE DRIVER ($stmac)

The lifecycle of a hardware device driver binding and operating is governed by **`hardware_device_driver_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_device_unbound {
    $id: 0;
    $name: "DEVICE_UNBOUND";
    $desc: "Device present on physical bus; no software driver instance bound";
}

$struct: $state_device_discovered {
    $id: 1;
    $name: "DEVICE_DISCOVERED";
    $desc: "PCI configuration space probed; Vendor and Device IDs verified";
}

$struct: $state_device_bars_mapped {
    $id: 2;
    $name: "BARS_MAPPED";
    $desc: "MMIO base address registers mapped into kernel virtual address space";
}

$struct: $state_device_irq_attached {
    $id: 3;
    $name: "IRQ_ATTACHED";
    $desc: "MSI-X interrupt vectors and top-half ISR routines registered";
}

$struct: $state_device_active_dma {
    $id: 4;
    $name: "ACTIVE_DMA";
    $desc: "Bus mastering enabled; DMA descriptor rings actively transferring data";
}

$struct: $state_device_error_halted {
    $id: 5;
    $name: "ERROR_HALTED";
    $desc: "Hardware bus error, PCIe link drop, or unrecoverable DMA timeout";
}

$struct: $state_device_suspended {
    $id: 6;
    $name: "SUSPENDED";
    $desc: "Device in D1/D2/D3hot via runtime PM or system sleep; registers context-saved";
}

$struct: $state_device_resetting {
    $id: 7;
    $name: "RESETTING";
    $desc: "Function-level or secondary-bus reset in progress; DMA quiesced, rings drained";
}

$struct: $state_device_removing {
    $id: 8;
    $name: "REMOVING";
    $desc: "remove() running: IRQs freed, DMA stopped, Devres releasing in LIFO order";
}

# State machine declaration
$stmac: ($name <- "hardware_device_driver_fsm"; $model <- "device-driver") {
    $current_state: &$state_device_unbound;

    $transition: ($from <- &$state_device_unbound, $to <- &$state_device_discovered, $guard <- (device_probed == true)) {
        $current_state <- &$state_device_discovered;
    }

    $transition: ($from <- &$state_device_discovered, $to <- &$state_device_bars_mapped, $guard <- (bars_mapped == true)) {
        $current_state <- &$state_device_bars_mapped;
    }

    $transition: ($from <- &$state_device_bars_mapped, $to <- &$state_device_irq_attached, $guard <- (msix_enabled == true)) {
        $current_state <- &$state_device_irq_attached;
    }

    $transition: ($from <- &$state_device_irq_attached, $to <- &$state_device_active_dma, $guard <- (bus_mastering_enabled == true)) {
        $current_state <- &$state_device_active_dma;
    }

    $transition: ($from <- &$state_device_active_dma, $to <- &$state_device_error_halted, $guard <- (hardware_fault == true)) {
        $current_state <- &$state_device_error_halted;
    }

    $transition: ($from <- &$state_device_active_dma, $to <- &$state_device_suspended, $guard <- (pm_suspend_requested == true)) {
        $current_state <- &$state_device_suspended;
    }

    $transition: ($from <- &$state_device_suspended, $to <- &$state_device_active_dma, $guard <- (pm_resume_ok == true)) {
        $current_state <- &$state_device_active_dma;
    }

    $transition: ($from <- &$state_device_error_halted, $to <- &$state_device_resetting, $guard <- (recovery_policy_reset == true)) {
        $current_state <- &$state_device_resetting;
    }

    $transition: ($from <- &$state_device_resetting, $to <- &$state_device_bars_mapped, $guard <- (reset_complete == true)) {
        $current_state <- &$state_device_bars_mapped;
    }

    $transition: ($from <- &$state_device_error_halted, $to <- &$state_device_removing, $guard <- (surprise_removal == true || recovery_failed == true)) {
        $current_state <- &$state_device_removing;
    }

    $transition: ($from <- &$state_device_active_dma, $to <- &$state_device_removing, $guard <- (unbind_requested == true)) {
        $current_state <- &$state_device_removing;
    }

    $transition: ($from <- &$state_device_removing, $to <- &$state_device_unbound, $guard <- (devres_released == true)) {
        $current_state <- &$state_device_unbound;
    }
}
```

---

# 10. IOMMU DMA PROTECTION & TOP-HALF / BOTTOM-HALF ISR PIPELINE (`$std::driver::iommu`)

Provides hardware IOMMU / VT-d / AMD-Vi / SMMU IOVA domain isolation and zero-jitter ISR top-half acknowledge to `$nano_routine` bottom-half handoff:

```vetra
$class: "IommuDomain" {
    $field: u32 domain_id;
    $fn:"create"(u16 pci_bdf) -> $handle[Result[IommuDomain, DriverError]];                       # ASYNC: allocates root/context entries
    $fn:"map_iova"(u64 iova_addr, u64 phys_addr, u64 size_bytes, bool device_writable) -> $handle[Result[$void, DriverError]];    # page-table commit is a SYNC-GATE
    $fn:"unmap_iova"(u64 iova_addr, u64 size_bytes) -> $handle[Result[$void, DriverError]];                                      # IOTLB invalidate + wait descriptor is a SYNC-GATE
    $fn:"attach_device"(u16 pci_bdf) -> $handle[Result[$void, DriverError]];
    $fn:"detach_device"(u16 pci_bdf) -> $handle[$void];
    $fn:"enable_ats"(u16 pci_bdf) -> $handle[Result[$void, DriverError]];
    $fn:"bind_pasid"(u16 pci_bdf, u32 pasid, u64 process_page_table_root) -> $handle[Result[$void, DriverError]];
    $fn:"fault_handler"($fn(IommuFault) -> $void h) -> $void;                          # DMA remapping fault records
    $fn:"stats"() -> IommuStats;
}

$struct: IommuFault { u16 bdf; u64 iova; bool write; u8 reason; Option[u32] pasid; }
$struct: IommuStats { u64 maps; u64 unmaps; u64 faults; u64 iotlb_flushes; u64 bounce_bytes; }

$pl: ($name <- "pcie_dma_isr_pipeline"; $pipelining <- "parallel"; $parallelism <- "MIME") {
    $stage: "top_half_ack"      { $nano_routine: "ack_msix_vector"() -> $void {} }
    $stage: "bottom_half_reap"  { $micro_routine: "reap_dma_descriptor_ring"() -> $void {} }
}
```

Policy: a device without an `IommuDomain` is **not** allowed to be given a physical address by an untrusted driver (`ErrIommuFault`); domains are per-device by default (isolation), shared only on explicit request (`attach_device` of several BDFs). Deferred-flush mode (batched IOTLB invalidation, bounded by 10 ms) is available for trusted drivers and trades safety for throughput (`strict` default for userspace/VFIO). Reserved regions (MSI doorbells `0xFEE00000..0xFEEFFFFF`, RMRR) are excluded from the IOVA allocator.

---

# 11. POWER MANAGEMENT, RESET & HOT-PLUG (`$std::driver::pm`)

```vetra
$enum: PowerState { D0, D1, D2, D3Hot, D3Cold }
$enum: PmMessage { SystemSuspend, SystemHibernate, SystemResume, RuntimeSuspend, RuntimeResume, Freeze, Thaw }

$struct: RuntimePmPolicy { u64 autosuspend_delay_ms; bool wakeup_capable; bool enabled; }

$class: "PowerManager" {
    $fn:"set_state"(&mut Device dev, PowerState target) -> $handle[Result[$void, DriverError]];     # PM Control/Status write + D3hot->D0 recovery delay (10 ms) per PCI PM spec
    $fn:"runtime_get"(&mut Device dev) -> $handle[Result[$void, DriverError]];                       # resume if suspended, take a usage reference
    $fn:"runtime_put_autosuspend"(&mut Device dev) -> $void;                                         # drop reference, start the autosuspend timer
    $fn:"set_policy"(&mut Device dev, RuntimePmPolicy p) -> $void;
    $fn:"save_config_space"(&PciDevice dev) -> $handle[Result[$buf[u8], DriverError]];              # 256 B + extended caps relevant to restore
    $fn:"restore_config_space"(&PciDevice dev, &$buf[u8] saved) -> $handle[Result[$void, DriverError]];
    $fn:"enable_wake"(&mut Device dev, bool on) -> $handle[Result[$void, DriverError]];             # PME# / USB remote wake
    $fn:"aspm_policy"(&PciDevice dev, AspmPolicy p) -> $handle[Result[$void, DriverError]];
}
$enum: AspmPolicy { Disabled, L0s, L1, L0sL1, L1Substates }

$enum: HotplugEvent { Insertion(DeviceInfo), OrderlyRemoval(u64 device_id), SurpriseRemoval(u64 device_id), LinkDown(u64 port_id) }

$class: "HotplugManager" {
    $fn:"subscribe"(BusKind bus) -> $handle[$stream[HotplugEvent]];                                  # see R2-G1-03
    $fn:"request_eject"(u64 device_id) -> $handle[Result[$void, DriverError]];                        # attention-button / `echo 1 > remove` equivalent
    $fn:"rescan"(BusKind bus) -> $handle[$list[DeviceInfo]];
}
```

Rules: `suspend` must stop DMA, mask IRQs, save device state then `set_state(D3Hot)`; `resume` restores config space **before** touching MMIO and re-programs every register that is not retained (the driver keeps a shadow `RegisterBlock` image). Surprise removal: the all-ones trap marks the device removed, in-flight handles complete `Err(ErrDeviceRemoved)`, `remove` is still invoked exactly once. FLR: wait >= 100 ms (or the device's FLR time from the Readiness Time Reporting capability), poll Transactions-Pending clear before triggering, restore state after. Runtime PM never suspends a device with an outstanding `runtime_get` reference or in-flight DMA.

---

# 12. CHARACTER DEVICES, `ioctl` & USERSPACE DRIVERS (`$std::driver::chardev`, VFIO/UIO)

```vetra
$struct: IoctlCmd { u8 direction; u8 type_magic; u8 number; u16 size; }                         # Linux _IOC encoding: dir(2) size(14) type(8) nr(8)

$class: "CharDevice" {
    $fn:"register"(str name, u32 minor_hint, CharDeviceOps ops) -> Result[CharDeviceHandle, DriverError];
    $fn:"encode_ioctl"(IoctlCmd c) -> u32;
    $fn:"decode_ioctl"(u32 code) -> IoctlCmd;
}

$struct: CharDeviceOps {
    $fn(u32 flags) -> $handle[Result[$void, DriverError]] open;
    $fn(&mut $buf[u8], u64 offset) -> $handle[Result[u32, DriverError]] read;
    $fn(&$buf[u8], u64 offset) -> $handle[Result[u32, DriverError]] write;
    $fn(u32 cmd, &mut $buf[u8] arg) -> $handle[Result[i64, DriverError]] ioctl;
    $fn(u64 length, u64 offset) -> $handle[Result[MmioRegion, DriverError]] mmap;
    $fn(u32 events) -> $handle[u32] poll;
    $fn() -> $handle[$void] release;
}

$class: "VfioDevice" {
    $fn:"open"(str group_path) -> $handle[Result[VfioDevice, DriverError]];
    $fn:"map_region"(u32 region_index) -> Result[MmioRegion, DriverError];
    $fn:"irq_eventfd"(u32 index, u32 vector) -> $handle[Result[$handle[u64], DriverError]];    # interrupts delivered as a completion handle
    $fn:"dma_map"(u64 iova, &$buf[u8] host, bool writable) -> $handle[Result[$void, DriverError]];   # container-level IOMMU mapping
    $fn:"reset"() -> $handle[Result[$void, DriverError]];
}
```

`ioctl` argument buffers are copied across the privilege boundary with explicit length from the command encoding (`size` field); a mismatch is `ErrInvalidOffset`-class `ErrIoctlBadArg`. Unknown commands return `ErrNotSupported` (ENOTTY). `poll` returns the readiness mask (`IN`, `OUT`, `ERR`, `HUP`). VFIO is the supported safe userspace path (IOMMU-protected, no raw physical addresses); UIO (`/dev/uioN`, one interrupt counter, mmap'd BARs) is provided for IOMMU-less embedded targets and flagged unsafe (`$unsafe`).

---

# 13. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        MmioRegion,
        PciDevice,
        DmaRingBuffer,
        InterruptController,
        IommuDomain
    };
    $struct: {
        PciBarDescriptor,
        DmaDescriptor,
        IsrVector,
        $state_device_unbound,
        $state_device_discovered,
        $state_device_bars_mapped,
        $state_device_irq_attached,
        $state_device_active_dma,
        $state_device_error_halted,
        $state_device_suspended,
        $state_device_resetting,
        $state_device_removing
    };
    $stmac: {
        hardware_device_driver_fsm
    };
    $pl: {
        pcie_dma_isr_pipeline
    }
}
```

---

# 14. PRACTICAL INGESTION & USAGE EXAMPLES

## 14.1 PCIe network controller hardware initialization

```vetra
at $env:$path::$default <- "std.driver" get { "PciDevice", "MmioRegion", "DmaRingBuffer" }

$fn:"initialize_ethernet_nic"() -> $handle[$void] {
    # Probe PCIe device at Bus 1, Device 0, Function 0
    $var: Result[PciDevice, DriverError] nic_res <- await PciDevice::probe(1, 0, 0);
    $match (nic_res) {
        Ok(mut nic) => {
            # Map BAR 0 MMIO registers
            $var: MmioRegion regs <- nic.map_bar(0).unwrap();
            await nic.enable_bus_mastering();

            # Allocate 1024-entry DMA ring
            $var: DmaRingBuffer tx_ring <- DmaRingBuffer::new(1024).unwrap();
            $std::io::println("Ethernet NIC Initialized successfully.");
        },
        Err(err) => $std::io::println("NIC Probe failed: {err}")
    }
}
```

## 14.2 A complete bound driver with managed resources and a threaded IRQ

```vetra
$struct: SensorState { RegisterBlock regs; DmaRingBuffer ring; IrqHandle irq; }

$struct: SensorDriver { }

$impl: Driver for SensorDriver {
    $fn:"name"() -> str { "vt-sensor" }
    $fn:"id_table"() -> $list[DeviceId] {
        [ DeviceId { bus: BusKind::Pci, vendor: Some(0x1de1u32), device: Some(0x0042u32), sub_vendor: None, sub_device: None, class_code: None, class_mask: None, compatible: None, driver_data: 1u64 } ]
    }
    $fn:"probe"(&mut Device dev, &DeviceId matched) -> $handle[Result[$void, DriverError]] {
        $var: MmioRegion bar0 <- dev.devres().map_mem(0u32)?;
        $var: RegisterBlock regs <- RegisterBlock::new(bar0, SENSOR_REGS)?;
        await regs.modify("CTRL", "RESET", 1u64)?;
        await regs.wait_for("STATUS", "READY", 1u64, 5000u64)?;
        $var: DmaRingBuffer ring <- DmaRingBuffer::new(256u32)?;
        $var: IrqHandle irq <- dev.devres().request_irq(
            dev.resource_irq(0u32).unwrap(),
            $lambda(IsrContext c): regs.write_field_only("INT_STATUS", "DONE", 1u64); $ret IrqReturn::WakeBottomHalf,
            Some($lambda: process_samples(ring))
        )?;
        dev.set_drvdata(encode_state(SensorState { regs: regs, ring: ring, irq: irq }));
        $ret Ok(());
    }
    $fn:"remove"(&mut Device dev) -> $handle[$void] {
        # IRQ, mapping and DMA memory are released by Devres in reverse order
    }
}
```

---

# 15. TYPED ERROR MODEL & EXTENDED DRIVER APIS

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DriverError` -> `@error_band("E10230..E10259")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 15.1 Typed `DriverError` enum & helpers

```vetra
@error_band("E10230..E10259")
$enum: DriverError {
    ErrDeviceNotFound            <- 10230, # PCI BDF or MMIO physical range absent
    ErrBarUnmapped               <- 10231, # BAR index unused or I/O-space BAR mapped as MMIO
    ErrBarSizeZero               <- 10232, # BAR length_bytes == 0
    ErrInvalidOffset             <- 10233, # MMIO offset + width > size_bytes or unaligned
    ErrDmaAllocFailed            <- 10234, # Coherent DMA page allocation failed
    ErrDmaRingFull               <- 10235, # DmaRingBuffer head/tail capacity exhausted
    ErrDmaTimeout                <- 10236, # Hardware failed to set completion status within deadline
    ErrIommuFault                <- 10237, # VT-d / SMMU IOVA mapping rejected or page-table fault
    ErrIrqRegisterFailed         <- 10238, # MSI-X vector exhausted or IRQ line conflict
    ErrDeviceRemoved             <- 10239, # PCIe surprise hot-unplug (all-ones 0xFFFF_FFFF read)
    ErrNotSupported              <- 10240,
    ErrProbeDefer                <- 10241, # dependency (clock/regulator/supplier) not yet available
    ErrProbeFailed(str)          <- 10242, # probe returned a non-defer error or deferred past the timeout
    ErrRegisterTimeout           <- 10243, # RegisterBlock::wait_for expired
    ErrRegisterReadOnly(str)     <- 10244, # write to RO register/field
    ErrNoSuchRegister(str)       <- 10245,
    ErrRegisterOverlap(str)      <- 10246, # two RegDefs overlap in offset space
    ErrUsbStall                  <- 10247, # endpoint STALL handshake
    ErrUsbTransfer(i32)          <- 10248, # babble / bit stuff / data toggle / CRC; carries the xHCI completion code
    ErrUsbBusy                   <- 10249, # interface already claimed
    ErrSriovUnsupported          <- 10250, # no SR-IOV capability or VF count exceeds TotalVFs
    ErrPmTransition(str)         <- 10251, # device did not reach the requested D-state
    ErrResetFailed               <- 10252, # FLR/SBR did not complete (transactions still pending / link down)
    ErrIoctlBadArg               <- 10253, # ioctl size mismatch / unknown direction
    ErrIrqStorm(u32)             <- 10254, # unclaimed spurious interrupt storm; line masked
    ErrDtInvalid(str)            <- 10255, # malformed FDT / unresolved phandle
    ErrAlreadyBound              <- 10256, # device already has a driver
    ErrDmaMaskUnsatisfiable(u8)  <- 10257, # requested mask bits cannot be provided by the platform
    ErrAcpiEval(str)             <- 10258, # _CRS/_DSD/_PS0 AML evaluation failed
    ErrDriverInternal(str)       <- 10259
}

$fn:"driver_error_message"(DriverError err) -> str;
$fn:"driver_error_is_fatal"(DriverError err) -> bool;
```

The band `E10230..E10259` is fully allocated (30 of 30).

## 15.2 Extended MMIO, PCIe, DMA & scatter-gather APIs

```vetra
$class: "MmioRegionExt" {
    $fn:"read_u32_checked"(u64 offset) -> Result[u32, DriverError];
    $fn:"write_u32_checked"(u64 offset, u32 val) -> Result[$void, DriverError];
    $fn:"fence"(MemoryBarrierKind kind) -> $void;                                           # SYNC-GATE
    $fn:"unmap"() -> $void;
    $fn:"is_hot_unplugged"(u64 vendor_reg_offset) -> bool; # Checks 0xFFFF_FFFF
    $fn:"map_wc"(u64 phys_base, u64 size_bytes) -> Result[MmioRegion, DriverError];         # write-combining (framebuffers, prefetchable BARs)
    $fn:"copy_to_device"(u64 offset, &$buf[u8] src) -> Result[$void, DriverError];   # width-aware memcpy_toio (never uses `rep movs` on UC mappings where unsafe)
    $fn:"copy_from_device"(u64 offset, &mut $buf[u8] dst) -> Result[$void, DriverError];
    $fn:"read_u32_le"(u64 offset) -> u32;
    $fn:"read_u32_be"(u64 offset) -> u32;
    $fn:"write_u32_le"(u64 offset, u32 v) -> $void;
    $fn:"write_u32_be"(u64 offset, u32 v) -> $void;
}
```

(The PCI extended-config and DMA allocator APIs are specified in Sections 4.1 and 7.1; this block keeps the original `MmioRegionExt` name for export compatibility.)

**Edge cases**:
- Unaligned MMIO access (e.g. `read_u32` at `offset % 4 != 0`) or `offset + width > size_bytes` returns `ErrInvalidOffset` in checked mode and traps in unchecked mode.
- Reading `0xFFFF_FFFF` from a PCIe Vendor ID or status register indicates surprise hot-unplug or PCIe link down; drivers must transition `hardware_device_driver_fsm` to `$state_device_error_halted` and stop submitting DMA descriptors.
- `DmaRingBuffer.submit_transfer` returns `ErrDmaRingFull` when `(head + 1) % ring_capacity == tail`; callers must call `reap_completions()` before retrying.
- Non-cache-coherent architectures (ARM64 without CCI) require `sync_for_device` before doorbell write and `sync_for_cpu` after completion reap.
- A 64-bit BAR occupies two consecutive indexes; `bars[i+1]` is `None` and `map_bar(i+1)` returns `ErrBarUnmapped`.
- Sharing an MSI-X vector between queues is allowed only when `alloc_irq_vectors` returned fewer vectors than queues; the driver then demultiplexes in the bottom half.
- `probe` that returns `ErrProbeDefer` more than 32 consecutive times without any progress event is converted to `ErrProbeFailed("deferred forever")` (livelock guard).
- `remove` racing with an in-flight `ioctl`: the char device layer holds a read lock on the device for the call; `remove` takes the write lock and new calls return `ErrDeviceRemoved`.

---

# 16. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `MmioRegion` | yes | yes (atomic volatile ops) | Exclusive BAR mapping (`Drop` unmaps) | `O(1)` per register access |
| `RegisterBlock` | yes | yes (no interior state besides the region) | Borrows/owns one `MmioRegion` | `O(1)` hashed register lookup; `modify` is one read + one write |
| `PciDevice` | yes | no | Exclusive BDF driver handle | `O(1)` config/BAR ops |
| `UsbDevice` / `UsbInterface` | yes | no | Exclusive claim of the interface | `O(1)` submit |
| `DmaRingBuffer` | yes | yes (lock-free atomic head/tail, SPSC) | Owns pinned descriptor ring | `O(1)` submit; `O(k)` reap (`k` completions) |
| `CoherentDmaBuffer` | yes | no | Owns DMA-coherent pages | `O(1)` alloc/free; `O(n)` cache sync on non-coherent ARM |
| `IommuDomain` | yes | yes (page-table spinlock) | Owns hardware IOVA page tables | `O(log P)` map/unmap |
| `InterruptController` | yes | yes | Platform APIC/GIC/PLIC handle | `O(1)` mask/unmask/ack |
| `DriverRegistry` | yes | yes (internally locked) | Owns registered drivers | `O(D * I)` match (`D` drivers, `I` id entries) |
| `Devres` | yes | no | Owned by one `Device` | `O(R)` release (`R` registered resources) |

Memory tiers: descriptor rings, coherent buffers and DMA pools are `$vmem.$tier2_dram` (pinned, never migrated or compressed to `$tier4_zram`); MMIO is outside `$vmem` entirely (uncached device space); GPU peer-to-peer BARs map to `$tier1_vram`.

---

# 17. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C (Linux Kernel) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| MMIO volatile access | `ioremap` / `readl` / `writel` | `volatile` / none in STL | `mmap` (user space) | `volatile` / `tock-registers` | `VarHandle` / FFM | `MmioRegion` |
| PCIe BAR & config | `pci_iomap` / `pci_enable_msix` | none | none | `pci` / OS-dev crates | none | `PciDevice` |
| Coherent DMA & rings | `dma_alloc_coherent` | none | none | `dma-api` | none | `DmaAllocator`, `DmaRingBuffer` |
| IOMMU isolation | `iommu_map` | none | none | `iommu` | none | `IommuDomain` |
| Top/bottom-half IRQ | `request_threaded_irq` | none | none | custom ISR + waker | none | `InterruptController`, `pcie_dma_isr_pipeline` |
| Driver model / probe / devres | `struct device_driver`, `devm_*` | none | none | Rust-for-Linux `Driver`, `Devres` | none | `Driver`, `Device`, `Devres` |
| Register bitfields | `FIELD_PREP`, `regmap` | none | `ctypes.Structure` | `tock-registers`, `bitfield-struct` | none | `RegisterBlock`, `RegDef` |
| USB drivers / userspace | `usb_driver`, `libusb` | `libusbp` | `pyusb` | `rusb`, `nusb` | `usb4java` | `UsbDevice`, `UsbHost` |
| Device tree / ACPI | `of_*`, `acpi_*` | none | `pyfdt` | `fdt`, `acpi` crates | none | `DeviceTree`, `AcpiDevice` |
| Runtime PM / hotplug / AER | `pm_runtime_*`, `pci_hp`, `aer` | none | none | Rust-for-Linux (partial) | none | `PowerManager`, `HotplugManager`, `PciAdvanced` |
| Userspace drivers | `vfio`, `uio` | SPDK/DPDK C | none | `vfio-ioctls` | none | `VfioDevice` |
| `ioctl` / char dev | `file_operations`, `_IOC` | none | `fcntl.ioctl` | `nix::ioctl_*` | JNA | `CharDevice`, `IoctlCmd` |
| Not provided | `sysfs`/`procfs` attribute files (observability is `$std::devtools::sysdev`), GPL-only symbol exports, loadable-module ABI | -- | -- | -- | JNI | -- |

Migration notes: `dev_err(&pdev->dev, ...)` -> `Device::log`; `devm_ioremap_resource` -> `Devres::map_mem`; `devm_request_threaded_irq` -> `Devres::request_irq(top, Some(bottom))`; `pci_alloc_irq_vectors(MSIX|MSI|INTX)` -> `alloc_irq_vectors`; `dma_set_mask_and_coherent` -> `Device::set_dma_mask`; `EPROBE_DEFER` -> `ErrProbeDefer`; `readl_poll_timeout` -> `RegisterBlock::wait_for`; `iowrite32(val, base + off)` -> `MmioRegion::write_u32`.

---

# 18. PERFORMANCE & PLATFORM NOTES

- **Memory Ordering**: `MmioRegion.write_u32` uses volatile store without full barrier; always issue `memory_barrier()` (`MemoryBarrierKind.Write`) after populating `DmaDescriptor` entries and before writing the hardware doorbell register.
- **Posted Writes**: PCIe MMIO writes are posted; to ensure a device has actually observed a register write (e.g. before enabling interrupts or sleeping), perform a dummy `read_u32` on the same BAR.
- **Platforms**: Linux kernel-mode / VFIO user-space (`vfio-pci`) maps `MmioRegion` via `/dev/vfio/*` with IOMMU `IommuDomain` enforced by hardware. Bare-metal targets map physical BARs directly.
- **x86-64**: MMIO through UC pages; `sfence` orders WC/non-temporal stores, `mfence` is only needed to order UC vs WC; doorbell writes to WC BARs need an `sfence` first. IOMMU = Intel VT-d (DMAR, RMRR) / AMD-Vi (IVRS); interrupt remapping is enabled together with the DMA domain.
- **ARM64**: Device-nGnRE mappings keep program order per device but not versus normal memory: `dmb oshst` before a doorbell, `dsb sy` before a power-state change; SMMUv3 command/event queues; GICv3 ITS for MSI translation; non-coherent DMA needs explicit `dc cvac`/`dc ivac` (`sync_for_*`).
- **RISC-V**: `fence io,o`/`fence i,io` around MMIO, PLIC/APLIC+IMSIC for MSI, IOMMU spec 1.0 optional.
- **Latency budgets**: top half `<= 2 us`, `MmioRegion` access `<= 1 uncached round trip` (~300-800 ns on PCIe Gen3/4), `submit_transfer` `<= 100 ns` (cached descriptor write + fence), IOTLB invalidation wait `10-100 us` (hence batching in non-strict mode).
- **Scaling**: one MSI-X vector + one descriptor ring pair per CPU (affinity set with `set_affinity`) avoids cross-core cache-line bouncing; head/tail indices live on separate cache lines (false-sharing padding to 64 B, 128 B on Apple/POWER).

---

# 19. TESTING & BENCHMARK GUIDANCE

- Test drivers without physical silicon using `VirtPciDevice`, `MockNvmeQueue`, and the IOMMU descriptor bounds verifier in [`$std::devtools::sysdev`](../devtools/base/std-devtools-sysdev-library.md).
- Mandatory test matrix: (1) out-of-bounds MMIO offset, (2) DMA ring wrap-around at `ring_capacity`, (3) IOMMU unmapped IOVA fault, (4) `0xFFFF_FFFF` surprise hot-unplug detection, (5) MSI-X top-half ack + `$micro_routine` reap latency.
- Extended matrix: (6) probe failure at every step releases resources in LIFO order (leak check on a counting `Devres`), (7) `ErrProbeDefer` retry after the supplier appears, (8) W1C field `modify` does not clear sibling pending bits, (9) FLR during active DMA drains the ring first, (10) suspend/resume round trip restores a shadow register image, (11) USB unplug during a bulk transfer completes with `ErrDeviceRemoved`, (12) FDT parser fuzzing (random blobs never read out of bounds).
- Benchmark DMA throughput (GiB/s) and p99 interrupt-to-reap latency across 64 B, 4 KiB, and 64 KiB scatter-gather transfers.

```vetra
$test: "driver_w1c_modify_preserves_siblings" {
    $var: MockMmio mock <- MockMmio::new(4096u64);
    $var: RegisterBlock regs <- RegisterBlock::new(mock.region(), SENSOR_REGS)?;
    mock.set_u32(0x10u64, 0b0110u32);                 # INT_STATUS: two pending W1C bits
    regs.modify("INT_STATUS", "DONE", 1u64)?;          # acknowledge only bit 1 (DONE)
    assert_eq(mock.last_write_u32(0x10u64), 0b0010u32);
}

$test: "driver_devres_lifo_on_probe_failure" {
    $var: CountingDevres dr <- CountingDevres::new();
    dr.acquire("map"); dr.acquire("irq"); dr.acquire("dma");
    dr.release_all();
    assert_eq(dr.release_order(), ["dma", "irq", "map"]);
}

$bench: "driver_ring_submit_reap" {
    $var: DmaRingBuffer r <- DmaRingBuffer::new(1024u32).unwrap();
    bench_iter($lambda: r.submit_transfer(0x1000u64, 64u32, $false).unwrap(); r.reap_completions());   # target < 150 ns (host-side, descriptors pre-completed by the mock)
}
```

---

# 20. ADDITIONAL PRACTICAL EXAMPLES

## 20.1 Coherent DMA descriptor submission with write barrier

```vetra
at $env:$path::$default <- "std.driver" get {
    "MmioRegion", "MmioRegionExt", "DmaRingBuffer", "DmaAllocator",
    "CoherentDmaBuffer", "MemoryBarrierKind", "DmaDirection"
}

$fn:"submit_tx_packet"(MmioRegion &regs, DmaRingBuffer &mut ring) -> $handle[Result[u32, DriverError]] {
    $var: CoherentDmaBuffer pkt <- await DmaAllocator::alloc_coherent(4096, 4096)?;
    DmaAllocator::sync_for_device(&pkt, DmaDirection::ToDevice);
    $var: u32 slot <- ring.submit_transfer(pkt.iova_addr, 1500, true)?;
    MmioRegionExt::fence(MemoryBarrierKind::Write);
    regs.write_u32(0x0400, slot); # Ring hardware TX doorbell
    $ret Ok(slot);
}
```

## 20.2 Hot-unplug-aware polling loop with PCIe error recovery

```vetra
$fn:"watch_device"(PciDevice &mut dev, MmioRegion &regs) -> $handle[Result[$void, DriverError]] {
    while ($true) {
        $if (MmioRegionExt::is_hot_unplugged(regs, 0x0000u64)) { $ret Err(DriverError::ErrDeviceRemoved); }
        $var: AerStatus st <- await PciAdvanced::aer_read_and_clear(&mut dev_aer(), dev)?;
        $if (st.fatal) {
            await dev.reset_flr()?;                  # FSM: ERROR_HALTED -> RESETTING -> BARS_MAPPED
            await reinit_device(dev, regs)?;
        }
        await $std::time::sleep_async(Duration::from_millis(100u64));
    }
}
```

---

# 21. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $obj: { MmioRegionExt, PciDeviceExt, PciAdvanced, DmaAllocator, RegisterBlock, Devres, Device, DriverRegistry,
            UsbDevice, UsbInterface, UsbHost, DeviceTree, AcpiDevice, PlatformBus, ClockHandle,
            PowerManager, HotplugManager, CharDevice, VfioDevice };
    $struct: { ScatterGatherEntry, CoherentDmaBuffer, DmaPool, DeviceId, DeviceInfo, RegDef, BitField, PciAddress, PcieLinkStatus,
               AerStatus, UsbDeviceDescriptor, UsbInterfaceDescriptor, UsbEndpointDescriptor, UsbSetupPacket, UsbTransfer,
               DtNode, IsrContext, IrqHandle, IommuFault, IommuStats, RuntimePmPolicy, IoctlCmd, CharDeviceOps };
    $enum: { DriverError, MemoryBarrierKind, DmaDirection, BusKind, DeviceResource, IrqTrigger, IrqReturn, RegAccess,
             PciCapability, PciExtCapability, UsbSpeed, UsbTransferType, UsbDirection, UsbHotplugEvent,
             PowerState, PmMessage, AspmPolicy, HotplugEvent };
    $trait: { Driver };
    $fn: { driver_error_message, driver_error_is_fatal }
}
```

> **PENDING CONVENTION (R2-G1-07)**: register-bank generation decorator `$@RegisterMap` (see Section 3.2). **PENDING CONVENTION (R2-G1-03)**: `$stream[T]` (see the API library's open conventions) is used by `UsbHost::watch` and `HotplugManager::subscribe`. **PENDING CONVENTION (R2-G1-08)**: function-typed struct fields declared as `$fn(...) -> R name;` inside `CharDeviceOps` -- the conventions define `$fn` signatures and trait methods but no struct field of function type; Rust `fn` pointer fields, C function-pointer members (`struct file_operations`), C++ `std::function` members, Java functional-interface fields, Python callables. Proposed: `$fn(Args) -> R name;` as a field declaration, identical to the type form `$fn(Args) -> R` used for parameters.


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

A backend driver is one row of the target matrix: it implements the launch API class of its target (doc 30 Section 4), publishes a `BackendCaps` descriptor (doc 30 Section 5), and exposes copy engine, queue and event primitives to the submitter workers; it never decides placement (doc 33 Section 1).

Set: [`30`](../../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.

## Container adapters

Records of this module that cross a process, node or storage boundary are encoded as unified value container values (`docs/conventions/unified-value-container-format.md`, section 15): one sequential struct per record, never an in memory dump. Part `container` of the module; statuses are the `ERR_VALUE_CONTAINER_*` band; seal and encrypt with the crypto facing `seal_value` and `encrypt_value` of `std/crypto/secure_transport` before transfer.

| Functions | Record | Layout |
| :--- | :--- | :--- |
| `driver_container_driver_request_encode` / `_decode` | record `driver_request` | schema text `driver_request`, version 1, then the fields in parameter order |
| `driver_container_driver_reply_encode` / `_decode` | record `driver_reply` | schema text `driver_reply`, version 1, then the fields in parameter order |
