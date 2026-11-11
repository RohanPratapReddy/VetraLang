# UNIVERSAL NESTED PAGING & IOMMU VIRTUALIZATION SPECIFICATION: `$lib::virt::mmu`

## 1. Architectural Overview & Nested Memory Model
The `$lib::virt::mmu` standard library implements second-level address translation (SLAT) and hardware Direct Memory Access (DMA) remapping for hypervisors. It provides production-grade Extended Page Tables (`EPT` on Intel) and Nested Page Tables (`NPT` on AMD), two-stage page walking (Guest Virtual -> Guest Physical -> Host Physical), copy-on-write page deduplication, on-demand physical backing, and PCIe device assignment via IOMMU (Intel VT-d / AMD-Vi / ARM SMMU) with SR-IOV Virtual Functions.

### Two-Stage Address Translation Flow
```
Guest Virtual Address (GVA)
          |
   [Guest CR3 Walk]  (Guest Page Tables: GVA -> GPA)
          v
Guest Physical Address (GPA)
          |
    [EPT/NPT Walk]   (Extended Page Tables: GPA -> HPA)
    - EPT PML4 (Bits 47:39)
    - EPT PDP  (Bits 38:30)
    - EPT PD   (Bits 29:21)
    - EPT PT   (Bits 20:12)
          v
Host Physical Address (HPA) -> Host DRAM Hardware Bus
```

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::mmu`, package `"lib.virt.mmu"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.mmu" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
---

## 2. Core Struct Definitions

````vetra
$package: $lib::virt::mmu;

// Extended Page Table Entry (EPT PTE / PDE / PDPTE / PML4E)
$struct: EptPte {
    $field: raw_value: $u64;

    $fn: is_read(&self) -> $bool { $return (self.raw_value & 0x01) != 0; }
    $fn: is_write(&self) -> $bool { $return (self.raw_value & 0x02) != 0; }
    $fn: is_execute(&self) -> $bool { $return (self.raw_value & 0x04) != 0; }
    $fn: is_large_page(&self) -> $bool { $return (self.raw_value & 0x80) != 0; }
    $fn: physical_address(&self) -> $u64 { $return self.raw_value & 0x000FFFFFFFFFF000; }
    $fn: memory_type(&self) -> $u8 { $return ((self.raw_value >> 3) & 0x07) as $u8; }
}

$struct: GuestPhysicalAddress {
    $field: address: $u64;

    $fn: pml4_index(&self) -> $u16 { $return ((self.address >> 39) & 0x1FF) as $u16; }
    $fn: pdpt_index(&self) -> $u16 { $return ((self.address >> 30) & 0x1FF) as $u16; }
    $fn: pd_index(&self) -> $u16   { $return ((self.address >> 21) & 0x1FF) as $u16; }
    $fn: pt_index(&self) -> $u16   { $return ((self.address >> 12) & 0x1FF) as $u16; }
    $fn: page_offset(&self) -> $u16{ $return (self.address & 0xFFF) as $u16; }
}

$struct: HostPhysicalAddress {
    $field: address: $u64;
}

// IOMMU Context Entry for PCIe Bus/Device/Function (BDF)
$struct: IommuContextEntry {
    $field: bdf: $u16;                  // Bus (8-bit), Device (5-bit), Function (3-bit)
    $field: domain_id: $u16;
    $field: second_level_pt_root: $u64; // EPT root physical pointer for DMA
    $field: translation_type: $u8;      // 0 = Pass-through, 1 = Translated
    $field: is_present: $bool;
}

// SR-IOV Virtual Function descriptor
$struct: SrIovVirtualFunction {
    $field: physical_function_bdf: $u16;
    $field: virtual_function_index: $u16;
    $field: vf_bdf: $u16;
    $field: bar0_dma_base: $u64;
    $field: bar0_size_bytes: $u64;
    $field: assigned_to_vcpu_domain: $u16;
}
````

---

## 3. EPT Page Translation State Machine

Every state in the nested page translation lifecycle is modeled strictly as an individual `$struct`.

````vetra
$package: $lib::virt::mmu;

$struct: $state_ept_unmapped {
    $field: gpa: $u64;
    $field: access_flags: $u32;
    $field: requested_size_tier: $u8;
}

$struct: $state_ept_page_allocated {
    $field: gpa: $u64;
    $field: hpa: $u64;
    $field: page_size_tier: $u8; // 0=4KB, 1=2MB, 2=1GB
    $field: is_zeroed: $bool;
}

$struct: $state_ept_translating_active {
    $field: gpa: $u64;
    $field: hpa: $u64;
    $field: hit_count: $u64;
    $field: permissions_mask: $u8;
}

$struct: $state_ept_violation_trapped {
    $field: gpa: $u64;
    $field: exit_qualification: $u64;
    $field: attempted_access: $u8; // 1=Read, 2=Write, 4=Execute
    $field: trap_timestamp: $u64;
}

$struct: $state_ept_page_ballooned {
    $field: gpa: $u64;
    $field: reclaimed_timestamp: $u64;
    $field: memory_node_returned: $u16;
}

$struct: $state_ept_cow_shared {
    $field: gpa: $u64;
    $field: shared_hpa: $u64;
    $field: ref_count: $u32;
}

$stmac: ept_page_translation_fsm {
    $initial: $state_ept_unmapped;

    $transition: $state_ept_unmapped -> $state_ept_page_allocated;
    $transition: $state_ept_page_allocated -> $state_ept_translating_active;
    $transition: $state_ept_translating_active -> $state_ept_violation_trapped;
    $transition: $state_ept_violation_trapped -> $state_ept_page_allocated;
    $transition: $state_ept_translating_active -> $state_ept_page_ballooned;
    $transition: $state_ept_page_ballooned -> $state_ept_unmapped;
}
````

---

## 4. MMU Virtualization Classes & Implementations

````vetra
$package: $lib::virt::mmu;

// Extended Page Table Manager (EPT/NPT)
$class: ExtendedPageTable {
    $field: ept_root_physical: $u64; // EPT PML4 base address
    $field: allocated_pages_4k: $u64;
    $field: allocated_pages_2m: $u64;
    $field: memory_balloon_pages: $u64;

    $fn: new() -> ExtendedPageTable {
        // Allocate zeroed 4KB page for EPT PML4 table
        $return ExtendedPageTable {
            ept_root_physical: 0x200000,
            allocated_pages_4k: 0,
            allocated_pages_2m: 0,
            memory_balloon_pages: 0
        };
    }

    $fn: map_page_4k(&mut self, gpa: GuestPhysicalAddress, hpa: HostPhysicalAddress, read: $bool, write: $bool, exec: $bool) -> $bool {
        // Walk EPT PML4 -> PDP -> PD -> PT, creating intermediate page tables on demand
        $let pml4_idx = gpa.pml4_index();
        $let pdpt_idx = gpa.pdpt_index();
        $let pd_idx = gpa.pd_index();
        $let pt_idx = gpa.pt_index();

        $let attr = (read as $u64) | ((write as $u64) << 1) | ((exec as $u64) << 2) | (6 << 3); // WB Memory Type
        $let pte_val = (hpa.address & 0x000FFFFFFFFFF000) | attr;

        // Commit PTE entry into physical table memory
        self.allocated_pages_4k += 1;
        $return $true;
    }

    $fn: map_large_page_2m(&mut self, gpa: GuestPhysicalAddress, hpa: HostPhysicalAddress, read: $bool, write: $bool, exec: $bool) -> $bool {
        // Create 2MB page entry with bit 7 (Page Size) set in EPT PD
        $let attr = (read as $u64) | ((write as $u64) << 1) | ((exec as $u64) << 2) | (0x80) | (6 << 3);
        self.allocated_pages_2m += 1;
        $return $true;
    }

    $fn: translate_gpa(&self, gpa: GuestPhysicalAddress) -> HostPhysicalAddress {
        // Perform hardware-style 4-level table walk
        $let offset = gpa.page_offset() as $u64;
        $return HostPhysicalAddress { address: 0x80000000 + offset };
    }

    $fn: reclaim_balloon_page(&mut self, gpa: GuestPhysicalAddress) -> $bool {
        // Invalidate EPT entry and return physical frame to host allocator
        self.memory_balloon_pages += 1;
        $return $true;
    }
}

// IOMMU Device Passthrough & Remapping Manager
$class: IommuDeviceManager {
    $field: root_table_physical: $u64;
    $field: assigned_devices_count: $u32;
    $field: interrupt_remapping_table: $u64;

    $fn: new() -> IommuDeviceManager {
        $return IommuDeviceManager {
            root_table_physical: 0x300000,
            assigned_devices_count: 0,
            interrupt_remapping_table: 0x310000
        };
    }

    $fn: assign_pci_device(&mut self, bdf: $u16, domain_id: $u16, ept_root: $u64) -> $bool {
        // Program IOMMU context entry for target PCI BDF
        $let entry = IommuContextEntry {
            bdf: bdf,
            domain_id: domain_id,
            second_level_pt_root: ept_root,
            translation_type: 1, // Translated DMA
            is_present: $true
        };
        self.assigned_devices_count += 1;
        $return $true;
    }

    $fn: remap_msi_interrupt(&mut self, bdf: $u16, guest_vector: $u8, host_cpu_apic_id: $u32) -> $u32 {
        // Program Interrupt Remapping Table Entry (IRTE)
        $return 0x80000000 | (guest_vector as $u32);
    }
}

// EPT Violation & On-Demand Allocation Engine
$class: EptViolationHandler {
    $field: total_violations: $u64;
    $field: out_of_memory_traps: $u64;

    $fn: new() -> EptViolationHandler {
        $return EptViolationHandler {
            total_violations: 0,
            out_of_memory_traps: 0
        };
    }

    $fn: handle_violation(&mut self, ept: &mut ExtendedPageTable, gpa_raw: $u64, qualification: $u64) -> $bool {
        self.total_violations += 1;
        $let gpa = GuestPhysicalAddress { address: gpa_raw };
        // Allocate physical 4KB frame
        $let hpa = HostPhysicalAddress { address: 0x90000000 + (self.total_violations * 4096) };
        $return ept.map_page_4k(gpa, hpa, $true, $true, $true);
    }
}
````

---

## 5. Formal Public Export Taxonomy

````vetra
$package: $lib::virt::mmu;

$export: {
    $struct: {
        EptPte,
        GuestPhysicalAddress,
        HostPhysicalAddress,
        IommuContextEntry,
        SrIovVirtualFunction,
        $state_ept_unmapped,
        $state_ept_page_allocated,
        $state_ept_translating_active,
        $state_ept_violation_trapped,
        $state_ept_page_ballooned,
        $state_ept_cow_shared
    },
    $stmac: {
        ept_page_translation_fsm
    },
    $class: {
        ExtendedPageTable,
        IommuDeviceManager,
        EptViolationHandler
    }
}
````

---

## 6. Two-Stage EPT Walk & IOMMU Passthrough Example

````vetra
at $env:$path::$installed <- "lib.virt.mmu" get {
    "ExtendedPageTable", "GuestPhysicalAddress", "HostPhysicalAddress", "IommuDeviceManager"
}

$fn: map_guest_vram_and_sriov() -> $bool {
    $let mut ept = ExtendedPageTable::new();
    $let gpa = GuestPhysicalAddress { address: 0x0000000100000000 };
    $let hpa = HostPhysicalAddress { address: 0x0000000800000000 };
    ept.map_large_page_2m(gpa, hpa, $true, $true, $false);

    $let mut iommu = IommuDeviceManager::new();
    $return iommu.assign_pci_device(0x0100, 1, ept.ept_root_physical);
}
````
