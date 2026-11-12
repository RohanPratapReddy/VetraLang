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

    $fn:"map"(u64 phys_base, u64 size_bytes) -> Result<MmioRegion, string>;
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

    $fn:"probe"(u8 bus, u8 device, u8 function) -> Result<PciDevice, string>;
    $fn:"enable_bus_mastering"() -> void;
    $fn:"map_bar"(u8 bar_index) -> Result<MmioRegion, string>;
    $fn:"enable_msix"(u16 num_vectors) -> Result<void, string>;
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

    $fn:"new"(u32 capacity) -> Result<DmaRingBuffer, string>;
    $fn:"submit_transfer"(u64 physical_address, u32 length, bool interrupt) -> Result<u32, string>;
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
    $fn:"register_irq"(u32 irq_number, fn(IsrVector) -> void top_half_handler, fn() -> void bottom_half_worker) -> Result<void, string>;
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
    $fn:"create"(u16 pci_bdf) -> Result<IommuDomain, string>;
    $fn:"map_iova"(u64 iova_addr, u64 phys_addr, u64 size_bytes, bool device_writable) -> Result<void, string>;
    $fn:"unmap_iova"(u64 iova_addr, u64 size_bytes) -> Result<void, string>;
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
    $var: Result<PciDevice, string> nic_res <- PciDevice.probe(1, 0, 0);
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
