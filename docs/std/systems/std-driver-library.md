# UNIVERSAL HARDWARE DRIVER, MMIO & DMA FRAMEWORK ($std::driver)

- **NOTE**: This specification defines the complete Universal Hardware Driver, MMIO & DMA Framework (`$std::driver`, aliased as `$std::sys::driver`). It provides Memory-Mapped I/O (`MMIO`) register bitfield mappings, PCI Express device configuration, scatter-gather DMA descriptor rings, and 24-bit compact ISR vector dispatch. For driver development tooling (MMIO trace/diff viewer, DMA/IOMMU verifier, `VirtPci`/`MockNvme` emulator, IOCTL fuzzer, hot-unplug compliance), see [`$std::devtools::sysdev`](../devtools/std-devtools-sysdev-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::driver` bridges hardware silicon registers with high-level software abstraction layers:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::driver::mmio`** | Memory-Mapped I/O volatile reads/writes with CPU memory fences (`mfence`, `dmb`) | Physical Device Registers |
| **`$std::driver::pci`**  | PCIe configuration space probing, BAR physical-to-virtual mapping, MSI-X setup | Host PCIe Root Complex |
| **`$std::driver::dma`**  | Scatter-gather DMA descriptor rings, page-locking, cache line flushing | `$vmem.$tier2_dram` (Pinned DMA) |
| **`$std::driver::irq`**  | 24-bit compact ISR vector format, top-half acknowledge, bottom-half threaded worker | CPU Interrupt Controller (APIC) |

---

# 2. MEMORY-MAPPED I/O (`MMIO`) ($std::driver::mmio)

Provides type-safe volatile access to device register banks:

```vetra
$class: "MmioRegion" {
    $field: u64 physical_base_address;
    $field: *mut u8 virtual_mapped_base;
    $field: u64 size_bytes;

    $fn:"map"(u64 phys_base, u64 size_bytes) -> Result[MmioRegion, string];
    $fn:"read_u8"(u64 offset) -> u8;
    $fn:"read_u16"(u64 offset) -> u16;
    $fn:"read_u32"(u64 offset) -> u32;
    $fn:"read_u64"(u64 offset) -> u64;
    $fn:"write_u8"(u64 offset, u8 val) -> void;
    $fn:"write_u16"(u64 offset, u16 val) -> void;
    $fn:"write_u32"(u64 offset, u32 val) -> void;
    $fn:"write_u64"(u64 offset, u64 val) -> void;
    $fn:"memory_barrier"() -> void;
}
```

---

# 3. PCI EXPRESS DEVICE DRIVER MODEL ($std::driver::pci)

```vetra
$struct: PciBarDescriptor {
    u8 bar_index;
    u64 physical_address;
    u64 length_bytes;
    bool is_mmio;
    bool is_prefetchable;
}

$class: "PciDevice" {
    $field: u16 vendor_id;
    $field: u16 device_id;
    $field: u8 bus;
    $field: u8 device;
    $field: u8 function;
    $field: $arr[Option<PciBarDescriptor>, 6]: bars;

    $fn:"probe"(u8 bus, u8 device, u8 function) -> Result[PciDevice, string];
    $fn:"enable_bus_mastering"() -> void;
    $fn:"map_bar"(u8 bar_index) -> Result[MmioRegion, string];
    $fn:"enable_msix"(u16 num_vectors) -> Result[void, string];
}
```

---

# 4. SCATTER-GATHER DMA DESCRIPTOR RINGS ($std::driver::dma)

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
    $field: $atomic[u32]: head;
    $field: $atomic[u32]: tail;

    $fn:"new"(u32 capacity) -> Result[DmaRingBuffer, string];
    $fn:"submit_transfer"(u64 physical_address, u32 length, bool interrupt) -> Result[u32, string];
    $fn:"reap_completions"() -> $list<u32>;
}
```

---

# 5. COMPACT ISR VECTORS & INTERRUPT SPLITTING ($std::driver::irq)

Encodes hardware interrupts into the standard 24-bit compact ISR vector format (`u32 ISR = MASK[4] | ID[20]`). For PCIe MSI-X vector tables (`PciDevice::enable_msix` -> `MsiXTable`), DMA completion IRQ chains (`SharedIrqChain`, `ThreadedIrqWorker`), MMIO fault traps (`IsrErrorBridge::run_trap_guarded`), multi-architecture IDT/IVT/APIC/GIC/PLIC/NVIC controllers, customizable `CustomInterruptBuilder` pipelines, `$@ InterruptHandler` decorators, and `$std::errors` fault bridges, see [`$std::interrupts`](std-interrupts-library.md):

```vetra
$struct: IsrVector {
    u32 raw_vector; # High 4 bits = class mask, low 20 bits = interrupt vector id
}

$class: "InterruptController" {
    $fn:"register_irq"(u32 irq_number, fn(IsrVector) -> void top_half_handler, fn() -> void bottom_half_worker) -> Result[void, string];
    $fn:"acknowledge_irq"(u32 irq_number) -> void;
    $fn:"mask_irq"(u32 irq_number) -> void;
    $fn:"unmask_irq"(u32 irq_number) -> void;
}
```

---

# 6. FORMAL STATE MACHINE: HARDWARE DEVICE DRIVER ($stmac)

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
}
```

---

# 7. IOMMU DMA PROTECTION & TOP-HALF / BOTTOM-HALF ISR PIPELINE (`$std::driver::iommu`)

Provides hardware IOMMU / VT-d / SMMU IOVA domain isolation and zero-jitter ISR top-half acknowledge to `$nano_routine` bottom-half handoff:

```vetra
$class: "IommuDomain" {
    $field: u32 domain_id;
    $fn:"create"(u16 pci_bdf) -> Result[IommuDomain, string];
    $fn:"map_iova"(u64 iova_addr, u64 phys_addr, u64 size_bytes, bool device_writable) -> Result[void, string];
    $fn:"unmap_iova"(u64 iova_addr, u64 size_bytes) -> Result[void, string];
}

$pl: ($name <- "pcie_dma_isr_pipeline"; $pipelining <- "parallel"; $parallelism <- "MIME") {
    $stage: "top_half_ack"      { $nano_routine: "ack_msix_vector"() -> void {} }
    $stage: "bottom_half_reap"  { $micro_routine: "reap_dma_descriptor_ring"() -> void {} }
}
```

---

# 8. EXPORT DECLARATIONS ($export)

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
        $state_device_error_halted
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

# 9. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. PCIe Network Controller Hardware Initialization
```vetra
at $env:$path::$default <- "std.driver" get { "PciDevice", "MmioRegion", "DmaRingBuffer" }

$fn:"initialize_ethernet_nic"() -> void {
    # Probe PCIe device at Bus 1, Device 0, Function 0
    $var: Result[PciDevice, string] nic_res <- PciDevice.probe(1, 0, 0);
    $match (nic_res) {
        Ok(mut nic) -> {
            # Map BAR 0 MMIO registers
            $var: MmioRegion regs <- nic.map_bar(0).unwrap();
            nic.enable_bus_mastering();

            # Allocate 1024-entry DMA ring
            $var: DmaRingBuffer tx_ring <- DmaRingBuffer.new(1024).unwrap();
            $std::io::println("Ethernet NIC Initialized successfully.");
        },
        Err(err) -> $std::io::println("NIC Probe failed: {err}")
    }
}
```

---

# 10. TYPED ERROR MODEL & EXTENDED DRIVER APIS

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DriverError` -> `@error_band("E10230..E10259")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 1. Typed `DriverError` Enum & Helpers

```vetra
@error_band("E10230..E10259")
$enum: DriverError {
    ErrDeviceNotFound,          # PCI BDF or MMIO physical range absent
    ErrBarUnmapped,             # BAR index unused or I/O-space BAR mapped as MMIO
    ErrBarSizeZero,             # BAR length_bytes == 0
    ErrInvalidOffset,           # MMIO offset + width > size_bytes or unaligned
    ErrDmaAllocFailed,          # Coherent DMA page allocation failed
    ErrDmaRingFull,             # DmaRingBuffer head/tail capacity exhausted
    ErrDmaTimeout,              # Hardware failed to set completion status within deadline
    ErrIommuFault,              # VT-d / SMMU IOVA mapping rejected or page-table fault
    ErrIrqRegisterFailed,       # MSI-X vector exhausted or IRQ line conflict
    ErrDeviceRemoved,           # PCIe surprise hot-unplug (all-ones 0xFFFF_FFFF read)
    ErrNotSupported
}

$fn:"driver_error_message"(DriverError err) -> string;
$fn:"driver_error_is_fatal"(DriverError err) -> bool;
```

## 2. Extended MMIO, PCIe, DMA & Scatter-Gather APIs

```vetra
$enum: MemoryBarrierKind {
    Full,                       # x86 mfence / ARM dmb sy
    Read,                       # x86 lfence / ARM dmb ld
    Write                       # x86 sfence / ARM dmb st
}

$enum: DmaDirection {
    ToDevice,
    FromDevice,
    Bidirectional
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
}

$class: "MmioRegionExt" {
    $fn:"read_u32_checked"(u64 offset) -> Result[u32, DriverError];
    $fn:"write_u32_checked"(u64 offset, u32 val) -> Result[void, DriverError];
    $fn:"fence"(MemoryBarrierKind kind) -> void;
    $fn:"unmap"(&mut MmioRegion self) -> void;
    $fn:"is_hot_unplugged"(&MmioRegion self, u64 vendor_reg_offset) -> bool; # Checks 0xFFFF_FFFF
}

$class: "PciDeviceExt" {
    $fn:"read_config_u16"(u16 offset) -> Result[u16, DriverError];
    $fn:"write_config_u16"(u16 offset, u16 val) -> Result[void, DriverError];
    $fn:"find_capability"(u8 cap_id) -> Option<u8>;
    $fn:"set_power_state_d0"(&mut PciDevice self) -> Result[void, DriverError];
    $fn:"reset_flr"(&mut PciDevice self) -> Result[void, DriverError]; # Function-Level Reset
}

$class: "DmaAllocator" {
    $fn:"alloc_coherent"(u64 size_bytes, u64 align_bytes) -> Result[CoherentDmaBuffer, DriverError];
    $fn:"free_coherent"(CoherentDmaBuffer buf) -> void;
    $fn:"sync_for_device"(CoherentDmaBuffer &buf, DmaDirection dir) -> void;
    $fn:"sync_for_cpu"(CoherentDmaBuffer &buf, DmaDirection dir) -> void;
    $fn:"map_scatter_gather"(IommuDomain &dom, &$buf[u8] host_buf, DmaDirection dir) -> Result[$list<ScatterGatherEntry>, DriverError];
}
```

**Edge cases**:
- Unaligned MMIO access (e.g. `read_u32` at `offset % 4 != 0`) or `offset + width > size_bytes` returns `ErrInvalidOffset` in checked mode and traps in unchecked mode.
- Reading `0xFFFF_FFFF` from a PCIe Vendor ID or status register indicates surprise hot-unplug or PCIe link down; drivers must transition `hardware_device_driver_fsm` to `$state_device_error_halted` and stop submitting DMA descriptors.
- `DmaRingBuffer.submit_transfer` returns `ErrDmaRingFull` when `(head + 1) % ring_capacity == tail`; callers must call `reap_completions()` before retrying.
- Non-cache-coherent architectures (ARM64 without CCI) require `sync_for_device` before doorbell write and `sync_for_cpu` after completion reap.

---

# 11. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `MmioRegion` | yes | yes (atomic volatile ops) | Exclusive BAR mapping (`Drop` unmaps) | `O(1)` per register access |
| `PciDevice` | yes | no | Exclusive BDF driver handle | `O(1)` config/BAR ops |
| `DmaRingBuffer` | yes | yes (lock-free atomic head/tail) | Owns pinned descriptor ring | `O(1)` submit; `O(k)` reap (`k` completions) |
| `CoherentDmaBuffer` | yes | no | Owns DMA-coherent pages | `O(1)` alloc/free; `O(n)` cache sync on non-coherent ARM |
| `IommuDomain` | yes | yes (page-table spinlock) | Owns hardware IOVA page tables | `O(log P)` map/unmap |
| `InterruptController` | yes | yes | Platform APIC/GIC/PLIC handle | `O(1)` mask/unmask/ack |

---

# 12. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C (Linux Kernel) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| MMIO volatile access | `ioremap` / `readl` / `writel` | `volatile` / none in STL | `mmap` (user space) | `volatile` / `tock-registers` | `VarHandle` / FFM | `MmioRegion` |
| PCIe BAR & config | `pci_iomap` / `pci_enable_msix` | none | none | `pci` / OS-dev crates | none | `PciDevice` |
| Coherent DMA & rings | `dma_alloc_coherent` | none | none | `dma-api` | none | `DmaAllocator`, `DmaRingBuffer` |
| IOMMU isolation | `iommu_map` | none | none | `iommu` | none | `IommuDomain` |
| Top/bottom-half IRQ | `request_threaded_irq` | none | none | custom ISR + waker | none | `InterruptController`, `pcie_dma_isr_pipeline` |

---

# 13. PERFORMANCE & PLATFORM NOTES

- **Memory Ordering**: `MmioRegion.write_u32` uses volatile store without full barrier; always issue `memory_barrier()` (`MemoryBarrierKind.Write`) after populating `DmaDescriptor` entries and before writing the hardware doorbell register.
- **Posted Writes**: PCIe MMIO writes are posted; to ensure a device has actually observed a register write (e.g. before enabling interrupts or sleeping), perform a dummy `read_u32` on the same BAR.
- **Platforms**: Linux kernel-mode / VFIO user-space (`vfio-pci`) maps `MmioRegion` via `/dev/vfio/*` with IOMMU `IommuDomain` enforced by hardware. Bare-metal targets map physical BARs directly.

---

# 14. TESTING & BENCHMARK GUIDANCE

- Test drivers without physical silicon using `VirtPciDevice`, `MockNvmeQueue`, and the IOMMU descriptor bounds verifier in [`$std::devtools::sysdev`](../devtools/std-devtools-sysdev-library.md).
- Mandatory test matrix: (1) out-of-bounds MMIO offset, (2) DMA ring wrap-around at `ring_capacity`, (3) IOMMU unmapped IOVA fault, (4) `0xFFFF_FFFF` surprise hot-unplug detection, (5) MSI-X top-half ack + `$micro_routine` reap latency.
- Benchmark DMA throughput (GiB/s) and p99 interrupt-to-reap latency across 64 B, 4 KiB, and 64 KiB scatter-gather transfers.

---

# 15. ADDITIONAL PRACTICAL EXAMPLES

## 2. Coherent DMA Descriptor Submission with Write Barrier
```vetra
at $env:$path::$default <- "std.driver" get {
    "MmioRegion", "MmioRegionExt", "DmaRingBuffer", "DmaAllocator",
    "CoherentDmaBuffer", "MemoryBarrierKind", "DmaDirection"
}

$fn:"submit_tx_packet"(MmioRegion &regs, DmaRingBuffer &mut ring) -> Result[u32, DriverError] {
    $var: CoherentDmaBuffer pkt <- DmaAllocator.alloc_coherent(4096, 4096)?;
    DmaAllocator.sync_for_device(&pkt, DmaDirection.ToDevice);
    $var: u32 slot <- ring.submit_transfer(pkt.iova_addr, 1500, true)?;
    MmioRegionExt.fence(MemoryBarrierKind.Write);
    regs.write_u32(0x0400, slot); # Ring hardware TX doorbell
    $ret Ok(slot);
}
```

---

# 16. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $obj: { MmioRegionExt, PciDeviceExt, DmaAllocator };
    $struct: { ScatterGatherEntry, CoherentDmaBuffer };
    $enum: { DriverError, MemoryBarrierKind, DmaDirection };
    $fn: { driver_error_message, driver_error_is_fatal }
}
```
