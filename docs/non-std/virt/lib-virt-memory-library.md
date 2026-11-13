# UNIVERSAL NESTED PAGING & IOMMU VIRTUALIZATION SPECIFICATION: `$lib::virt::mmu`

> **NOTE (round 2)**: This file was rewritten from the earlier drifted form (`$return`, `$let`, `//` comments, `$field: x: $u64`, four-backtick fences, `$export {` without a category, stub bodies returning constants such as `0x80000000 + offset`) into canonical Vetra. The namespace is `$lib::virt::mmu` (package `"lib.virt.mmu"`); the file name and the error prefix `ERR_VIRT_MEMORY_*` use the older `memory` spelling, and `$lib::virt::memory` is accepted as an alias of `$lib::virt::mmu`. Classes that the old thread-safety table and export list referenced but never defined (`MemoryBalloonController`, `DirtyBitmapTracker`) are now specified.
> **NOTE (execution model)**: Vetra is Hyper-Async. The **page-table commit** (the release-store that publishes a leaf entry plus the local `INVEPT`/`TLBI IPAS2E1IS` that makes it architecturally visible) is the only `SYNC-GATE` in this library (it is the "TLB/page-table commit" gate of the execution model, `< 1 us`). Everything that waits on *other* hardware threads or devices is **`ASYNC`** (`$handle[Result[T, VirtMemoryError]]`): TLB shootdown completion across vCPUs, page population/zeroing, balloon inflate/deflate, dirty-log harvest with write-protection, DMA map with pinning, IOMMU invalidation-queue completion, post-copy page fetch. Pure table walks, bit-field decoding and address arithmetic are **`COMPUTE`**.
> **NOTE (receivers)**: `&self` / `&mut self` receivers follow the dominant sibling spelling (owner receiver decision pending, `R2-A3-09`). Inherent methods of plain data structs are declared in `$impl:` blocks (conventions: `struct,classes-and-functions.md` Section 2.5).

## Table of contents

1. Architectural overview & nested memory model
2. Core struct definitions
3. Hardware formats (EPT / NPT / ARM stage-2 / VT-d / AMD-Vi / SMMUv3)
4. EPT page translation state machine
5. MMU virtualization classes & implementations
6. Memory backing, tiers & NUMA
7. Dirty tracking, live migration & post-copy
8. IOMMU, DMA remapping, SR-IOV & interrupt remapping
9. Formal public export taxonomy
10. Two-stage EPT walk & IOMMU passthrough examples
11. Typed error model & edge cases
12. Thread-safety, ownership, execution class & complexity summary
13. Equivalent features in other languages / systems (migration table)
14. Performance & platform notes
15. Testing & benchmark guidance
16. Addendum: module `$export` surface

---

## 1. Architectural Overview & Nested Memory Model

The `$lib::virt::mmu` library implements second-level address translation (SLAT) and hardware Direct Memory Access (DMA) remapping for hypervisors. It provides production-grade Extended Page Tables (`EPT` on Intel) and Nested Page Tables (`NPT` on AMD) and ARM64 stage-2 tables behind one interface, two-stage page walking (Guest Virtual -> Guest Physical -> Host Physical), copy-on-write page deduplication, on-demand physical backing, memory ballooning, dirty-page tracking for live migration, and PCIe device assignment via IOMMU (Intel VT-d / AMD-Vi / ARM SMMUv3) with SR-IOV Virtual Functions.

### Two-Stage Address Translation Flow
```text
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

- A nested walk costs up to `(g + 1) * (n + 1) - 1` memory references for `g` guest levels and `n` nested levels (`24` for 4+4 levels; `35` with 5-level guest and nested tables); paging-structure caches and the combined TLB (guest-linear -> host-physical, tagged `VPID`/`ASID`/`VMID`) make the steady-state cost one TLB lookup. Large nested pages (2 MiB/1 GiB) shorten the nested part of every guest walk step.
- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::mmu`, package `"lib.virt.mmu"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.mmu" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: vCPU run loop and VM-exit dispatch that call into this library: [`lib-virt-hypervisor-library.md`](lib-virt-hypervisor-library.md); device models and virtqueue DMA through the IOMMU: [`lib-virt-virtio-library.md`](lib-virt-virtio-library.md); encrypted guest memory (SEV/TDX) interaction with SLAT: [`lib-virt-enclave-library.md`](lib-virt-enclave-library.md); memory cgroups charging guest RAM: [`lib-virt-cgroup-library.md`](lib-virt-cgroup-library.md); engine-level `$vmem` tiers and page tables: [`memory-safety.md`](../../engines/memory-safety.md), [`process-and-hardware-control.md`](../../engines/process-and-hardware-control.md); host memory ops: [`std-memory-ops-and-casting-library.md`](../../std/core/std-memory-ops-and-casting-library.md); bus/PCI enumeration: [`std-bus-library.md`](../../std/systems/std-bus-library.md).

---

## 2. Core Struct Definitions

> **PENDING CONVENTION (R2-H2-02)**: EPT entry bits and protection flags are plain `$const: u64` masks (no typed flag-set type exists in the conventions; proposal in the gap log).

```vetra
$enum: NestedArch : u8 {
    IntelEpt = 1,         # VMX EPT, 4- or 5-level (EPTP walk length 3 or 4)
    AmdNpt = 2,           # SVM nested paging, same format as the host long-mode tables, ASID-tagged
    Arm64Stage2 = 3       # VTCR_EL2/VTTBR_EL2, 4 KiB granule, 3-4 levels, VMID-tagged
}

$enum: PageSize : u8 {
    Size4K = 0,
    Size2M = 1,
    Size1G = 2
}

$enum: EptMemoryType : u8 {
    Uncacheable = 0,
    WriteCombining = 1,
    WriteThrough = 4,
    WriteProtected = 5,
    WriteBack = 6
}

$const: u64 EPT_READ        <- 0x1;
$const: u64 EPT_WRITE       <- 0x2;
$const: u64 EPT_EXEC        <- 0x4;          # supervisor execute (or all execute when MBEC is off)
$const: u64 EPT_LARGE       <- 0x80;         # PS bit in PDPTE (1 GiB) / PDE (2 MiB)
$const: u64 EPT_ACCESSED    <- 0x100;        # needs EPTP bit 6 (A/D enable)
$const: u64 EPT_DIRTY       <- 0x200;
$const: u64 EPT_USER_EXEC   <- 0x400;        # mode-based execute control (MBEC)
$const: u64 EPT_IGNORE_PAT  <- 0x40;
$const: u64 EPT_SUPPRESS_VE <- 0x8000000000000000;
$const: u64 EPT_ADDR_MASK   <- 0x000FFFFFFFFFF000;   # bits 51:12 (clamped to MAXPHYADDR at runtime)

# Extended Page Table Entry (EPT PTE / PDE / PDPTE / PML4E)
$struct: EptPte {
    u64 raw_value;
}

$impl: EptPte {
    $fn:"is_read"(&self) -> bool { $ret (self.raw_value & 0x01) != 0; }
    $fn:"is_write"(&self) -> bool { $ret (self.raw_value & 0x02) != 0; }
    $fn:"is_execute"(&self) -> bool { $ret (self.raw_value & 0x04) != 0; }
    $fn:"is_present"(&self) -> bool { $ret (self.raw_value & 0x07) != 0; }          # present iff any of R/W/X is set
    $fn:"is_large_page"(&self) -> bool { $ret (self.raw_value & 0x80) != 0; }
    $fn:"is_accessed"(&self) -> bool { $ret (self.raw_value & 0x100) != 0; }
    $fn:"is_dirty"(&self) -> bool { $ret (self.raw_value & 0x200) != 0; }
    $fn:"physical_address"(&self) -> u64 { $ret self.raw_value & 0x000FFFFFFFFFF000; }
    $fn:"memory_type"(&self) -> u8 { $ret ((self.raw_value >> 3) & 0x07) as u8; }
    $fn:"is_misconfigured"(&self) -> bool {
        # EPT misconfiguration: W without R, or reserved memory type (2, 3, 7), or X-only without hardware support
        $var: u64 rwx <- self.raw_value & 0x07;
        $var: u8 mt <- self.memory_type();
        $ret (rwx != 0 && (rwx & 0x01) == 0 && (rwx & 0x02) != 0) || mt == 2 || mt == 3 || mt == 7;
    }
}

$struct: GuestPhysicalAddress {
    u64 address;
}

$impl: GuestPhysicalAddress {
    $fn:"pml4_index"(&self) -> u16 { $ret ((self.address >> 39) & 0x1FF) as u16; }
    $fn:"pdpt_index"(&self) -> u16 { $ret ((self.address >> 30) & 0x1FF) as u16; }
    $fn:"pd_index"(&self) -> u16   { $ret ((self.address >> 21) & 0x1FF) as u16; }
    $fn:"pt_index"(&self) -> u16   { $ret ((self.address >> 12) & 0x1FF) as u16; }
    $fn:"page_offset"(&self) -> u16{ $ret (self.address & 0xFFF) as u16; }
    $fn:"is_aligned"(&self, PageSize size) -> bool {
        $ret (self.address & ((1u64 << (12 + 9 * (size as u8))) - 1)) == 0;
    }
}

$struct: HostPhysicalAddress {
    u64 address;
}

# IOMMU Context Entry for PCIe Bus/Device/Function (BDF)
$struct: IommuContextEntry {
    u16 bdf;                       # Bus (8-bit), Device (5-bit), Function (3-bit)
    u16 domain_id;
    u64 second_level_pt_root;      # EPT root physical pointer for DMA
    u8 translation_type;           # 0 = Pass-through, 1 = Translated
    bool is_present;
    Option[u32] pasid;             # scalable mode / SMMU substream id for process-tagged DMA
    bool ats_enabled;
}

# SR-IOV Virtual Function descriptor
$struct: SrIovVirtualFunction {
    u16 physical_function_bdf;
    u16 virtual_function_index;
    u16 vf_bdf;
    u64 bar0_dma_base;
    u64 bar0_size_bytes;
    u16 assigned_to_vcpu_domain;
}

# Decoded EPT violation / nested page fault (VM-exit qualification on Intel, exit_info_1 on AMD, ESR_EL2.ISS on ARM)
$struct: NestedFault {
    u64 gpa;
    bool read;
    bool write;
    bool fetch;
    bool gpa_readable;             # permissions of the faulting entry (Intel: qualification bits 3..5)
    bool gpa_writable;
    bool gpa_executable;
    bool during_guest_walk;        # fault on a guest page-table access (A/D update) rather than the final access
    Option[u64] guest_linear;      # GLA when reported (bit 7 of the Intel qualification)
    u64 raw_qualification;
}

# A guest-physical memory region backed by host virtual memory (KVM memslot equivalent)
$struct: MemSlot {
    u32 slot_id;
    u64 guest_phys_start;
    u64 size_bytes;
    u64 host_virt_start;           # userspace address of the backing mapping (memfd / hugetlbfs / anonymous)
    bool read_only;                # ROM / flash: writes cause MMIO-style exits
    bool log_dirty;                # enable dirty tracking for this slot
    PageSize preferred_page_size;  # best-effort mapping size
    u8 backing_tier;               # 0..5 canonical $vmem tier index of the backing store (Section 6)
}
```

---

## 3. Hardware Formats (EPT / NPT / ARM Stage-2 / VT-d / AMD-Vi / SMMUv3)

### 3.1 Intel EPT entry fields (SDM Vol. 3C, 28.3)

| Bits | Field | Notes |
| :-: | :--- | :--- |
| 0 / 1 / 2 | Read / Write / Execute | an entry is *present* if any of the three is set; `W=1,R=0` is a misconfiguration; execute-only needs `IA32_VMX_EPT_VPID_CAP` bit 0 |
| 5:3 | EPT memory type (leaf only) | `0` UC, `1` WC, `4` WT, `5` WP, `6` WB; `2`,`3`,`7` reserved (misconfiguration) |
| 6 | Ignore PAT (leaf only) | when `1` the guest PAT is ignored and the EPT type wins |
| 7 | Page size | `1` in a PDPTE = 1 GiB leaf, in a PDE = 2 MiB leaf; must be `0` in PML4E |
| 8 / 9 | Accessed / Dirty | only when EPTP bit 6 enables A/D flags; written by hardware on guest accesses (including guest page-table walks, which are *writes* to the guest paging structures) |
| 10 | Execute for user-mode linear addresses | meaningful with MBEC ("mode-based execute control") |
| 11 | Ignored | software use |
| 51:12 | Physical address of next table / page | bits above MAXPHYADDR are reserved (misconfiguration) |
| 57 / 58 | Verify guest paging / paging-write access | sub-page and guest-paging verification features |
| 60 | Supervisor shadow stack | CET support |
| 63 | Suppress #VE | convert-EPT-violations-to-#VE control |

- **EPTP** (VMCS field): bits 2:0 memory type of the EPT paging structures (`6` WB), bits 5:3 *page-walk length minus 1* (`3` = 4-level, `4` = 5-level), bit 6 A/D enable, bit 7 supervisor-shadow-stack enable, bits 51:12 PML4 physical address.
- **Invalidation**: `INVEPT` (single-context by EPTP, or all-context) after changing/removing a present leaf or lowering permissions; *raising* permissions on a previously not-present/lower-permission entry needs no invalidation (the hardware re-walks on the resulting violation). `INVVPID` is separate (guest-linear mappings). With A/D enabled and **PML** (Page Modification Logging, 512-entry 4 KiB buffer), a dirty-bit transition appends the GPA to the log; buffer-full causes a VM exit.
- **Violation vs misconfiguration**: a not-present/insufficient-permission leaf causes an *EPT violation* (exit qualification bits 0 read, 1 write, 2 fetch, 3/4/5 entry R/W/X, 7 GLA valid, 8 final translation vs guest-walk); an invalid encoding causes an *EPT misconfiguration* exit (never silently ignored; `ERR_VIRT_MEMORY_EPT_MISCONFIGURATION(gpa)`).

### 3.2 AMD NPT and ARM stage-2

| Aspect | AMD NPT (SVM) | ARM64 stage-2 |
| :--- | :--- | :--- |
| Root register | `nCR3` in the VMCB; `NP_ENABLE` bit | `VTTBR_EL2` (+ `VMID`), `VTCR_EL2` (granule, `T0SZ`, `SL0`) |
| Entry format | the *host* long-mode PTE format (P, R/W, U/S, NX, A, D, PS) | descriptor: `S2AP[7:6]` (none/RO/WO/RW), `XN[54:53]`, `MemAttr[5:2]`, `SH`, `AF`, `DBM` (hardware dirty state), `Contiguous` |
| Tag | `ASID` (TLB flush control field in VMCB) | `VMID` (8 or 16 bit) |
| Fault info | `NPF` exit with `exit_info_1` (present, write, user, fetch, "fault during guest page-table walk" bit) and `exit_info_2` = GPA | `ESR_EL2` (EC `0x24` data abort from lower EL, `0x20` instruction abort) + `HPFAR_EL2` (IPA) |
| Dirty tracking | A/D bits (no PML); write-protect or A/D scan | `DBM`: hardware sets "writable-dirty" (S2AP write bit toggles on first write), or write-protect faults; `FEAT_HAFDBS` |
| Invalidate | `INVLPGA` / flush by ASID via VMCB `TLB_CONTROL` | `TLBI IPAS2E1IS` + `DSB ISH` + `TLBI VMALLE1IS` (stage-1 combined entries) |
| Cache coherence of stage-2 walks | hardware coherent | `FEAT_S2FWB` makes stage-2 attributes override stage-1 (needed to force WB for DMA-coherent guests) |
| Page sizes | 4 KiB / 2 MiB / 1 GiB | 4 KiB / 2 MiB / 1 GiB (4 KiB granule) |

### 3.3 IOMMU structures

| IOMMU | Root structure | Per-device entry | Translation tables | Interrupt remap | Invalidation |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Intel VT-d | root table (256 entries by bus) -> context table (256 by devfn); **scalable mode**: PASID directory/table | context entry (domain id, address width, SLPTPTR) | second-level page table (EPT-compatible format) | IRTE table (`IRTA`), 128-bit entries, posted-interrupt support | queued invalidation (IOTLB, context, device-IOTLB for ATS) |
| AMD-Vi | device table (indexed by BDF) | device table entry (DTE: domain id, page table root, mode 1-6) | 4K..1G pages, I/O page table modes | interrupt remapping table (IRTE) | command buffer (`INVALIDATE_IOMMU_PAGES`, `INVALIDATE_DEVTAB_ENTRY`) |
| ARM SMMUv3 | stream table (linear or 2-level) | STE -> CD (context descriptor, substreams) | stage-1/stage-2 (S2 = same format as CPU stage-2) | via GIC ITS / MSI doorbell translation | command queue (`CMD_TLBI_*`, `CMD_CFGI_*`, `CMD_SYNC`) |

- ACS (Access Control Services) on bridges determines IOMMU-group granularity: functions that can do peer-to-peer DMA without ACS share a group and must be assigned together. Non-coherent SMMU/IOMMU walks require cache clean (`DC CVAC`) after table writes; VT-d `ECAP.C=1` is coherent.

---

## 4. EPT Page Translation State Machine

Every state in the nested page translation lifecycle is modeled strictly as an individual `$struct`.

```vetra
$struct: $state_ept_unmapped {
    $id: 0;
    $name: "EPT_UNMAPPED";
    u64 gpa;
    u32 access_flags;
    u8 requested_size_tier;
}

$struct: $state_ept_page_allocated {
    $id: 1;
    $name: "EPT_PAGE_ALLOCATED";
    u64 gpa;
    u64 hpa;
    u8 page_size_tier;             # 0=4KB, 1=2MB, 2=1GB
    bool is_zeroed;
}

$struct: $state_ept_translating_active {
    $id: 2;
    $name: "EPT_TRANSLATING_ACTIVE";
    u64 gpa;
    u64 hpa;
    u64 hit_count;
    u8 permissions_mask;
}

$struct: $state_ept_violation_trapped {
    $id: 3;
    $name: "EPT_VIOLATION_TRAPPED";
    u64 gpa;
    u64 exit_qualification;
    u8 attempted_access;           # 1=Read, 2=Write, 4=Execute
    u64 trap_timestamp;
}

$struct: $state_ept_page_ballooned {
    $id: 4;
    $name: "EPT_PAGE_BALLOONED";
    u64 gpa;
    u64 reclaimed_timestamp;
    u16 memory_node_returned;
}

$struct: $state_ept_cow_shared {
    $id: 5;
    $name: "EPT_COW_SHARED";
    u64 gpa;
    u64 shared_hpa;
    u32 ref_count;
}

$stmac: ($name <- "ept_page_translation_fsm"; $model <- "slat-page") {
    $current_state: &$state_ept_unmapped;

    $transition: ($from <- &$state_ept_unmapped, $to <- &$state_ept_page_allocated, $guard <- (backing_page_populated == true)) {
        $current_state <- &$state_ept_page_allocated;
    }

    $transition: ($from <- &$state_ept_page_allocated, $to <- &$state_ept_translating_active, $guard <- (leaf_committed == true)) {
        $current_state <- &$state_ept_translating_active;
    }

    $transition: ($from <- &$state_ept_translating_active, $to <- &$state_ept_violation_trapped, $guard <- (nested_fault_raised == true)) {
        $current_state <- &$state_ept_violation_trapped;
    }

    $transition: ($from <- &$state_ept_violation_trapped, $to <- &$state_ept_page_allocated, $guard <- (fault_resolved_by_alloc == true)) {
        $current_state <- &$state_ept_page_allocated;
    }

    $transition: ($from <- &$state_ept_translating_active, $to <- &$state_ept_page_ballooned, $guard <- (balloon_reclaimed == true)) {
        $current_state <- &$state_ept_page_ballooned;
    }

    $transition: ($from <- &$state_ept_page_ballooned, $to <- &$state_ept_unmapped, $guard <- (frame_returned_to_host == true)) {
        $current_state <- &$state_ept_unmapped;
    }

    $transition: ($from <- &$state_ept_translating_active, $to <- &$state_ept_cow_shared, $guard <- (deduplicated_to_shared_frame == true)) {
        $current_state <- &$state_ept_cow_shared;
    }

    $transition: ($from <- &$state_ept_cow_shared, $to <- &$state_ept_violation_trapped, $guard <- (write_to_shared_page == true)) {
        $current_state <- &$state_ept_violation_trapped;
    }
}
```

- Round-2 fix: `$state_ept_cow_shared` was declared but unreachable. The two added edges express the KSM-style cycle: *active page deduplicated to a shared read-only frame -> first write faults -> trapped -> (copy-on-write allocates a private frame) -> allocated -> active*; the resolution edge `violation_trapped -> page_allocated` is shared with on-demand allocation (the guard differs: `fault_resolved_by_alloc`). A ballooned page that the guest later touches faults from `$state_ept_unmapped` and re-enters the allocation path.
- The machine describes **one guest page's** state, not the page table; the engine instantiates it lazily per touched page, bounded by `MemSlot.size_bytes / page_size`.

---

## 5. MMU Virtualization Classes & Implementations

```vetra
$struct: SlatConfig {
    NestedArch arch;
    u8 levels;                       # 4 or 5 (EPT/NPT) / 3 or 4 (stage-2)
    bool accessed_dirty;             # enable hardware A/D flags (EPTP bit 6, DBM)
    bool pml;                        # Page Modification Logging (Intel)
    bool mbec;                       # mode-based execute control (Intel)
    u16 tag;                         # VPID (Intel) / ASID (AMD) / VMID (ARM) allocated by the hypervisor
    EptMemoryType default_memory_type;   # WriteBack
    bool prefer_large_pages;         # try 2 MiB / 1 GiB leaves for aligned, fully-populated ranges
    u64 max_guest_phys_bits;         # e.g. 46..52, checked against the host MAXPHYADDR
}

# Extended Page Table Manager (EPT/NPT/stage-2)
$class: "ExtendedPageTable" {
    $field: u64 ept_root_physical;       # EPT PML4 base address
    $field: u64 allocated_pages_4k;
    $field: u64 allocated_pages_2m;
    $field: u64 memory_balloon_pages;
    $field: SlatConfig config;

    $fn:"new"() -> ExtendedPageTable;                                                                          # COMPUTE: Intel EPT, 4-level, WB, allocates + zeroes the root page from $tier2 frames (legacy form)
    $fn:"with_config"(SlatConfig config) -> Result[ExtendedPageTable, VirtMemoryError];                        # COMPUTE: validates arch/levels/features against host capability MSRs (ERR_VIRT_MEMORY_NOT_SUPPORTED)

    $fn:"map_page_4k"(&mut self, GuestPhysicalAddress gpa, HostPhysicalAddress hpa, bool read, bool write, bool exec) -> Result[bool, VirtMemoryError];       # SYNC-GATE (page-table commit): walks PML4->PDPT->PD->PT, creates intermediate tables on demand (zeroed, WB), publishes the leaf with a release store
    $fn:"map_large_page_2m"(&mut self, GuestPhysicalAddress gpa, HostPhysicalAddress hpa, bool read, bool write, bool exec) -> Result[bool, VirtMemoryError]; # SYNC-GATE: leaf in the PD with PS=1, requires 2 MiB alignment of both addresses
    $fn:"map_large_page_1g"(&mut self, GuestPhysicalAddress gpa, HostPhysicalAddress hpa, bool read, bool write, bool exec) -> Result[bool, VirtMemoryError]; # SYNC-GATE: leaf in the PDPT with PS=1, requires 1 GiB alignment and host support (IA32_VMX_EPT_VPID_CAP bit 17)
    $fn:"map_range"(&mut self, GuestPhysicalAddress gpa, HostPhysicalAddress hpa, u64 length, u32 prot_flags) -> $handle[Result[u64, VirtMemoryError]]; # ASYNC: chooses the largest legal page size per aligned sub-range, commits in batches, one invalidation per batch; returns pages mapped
    $fn:"unmap"(&mut self, GuestPhysicalAddress gpa, PageSize size) -> $handle[Result[HostPhysicalAddress, VirtMemoryError]]; # ASYNC: clears the leaf (page-table commit gate) then awaits INVEPT + vCPU TLB-shootdown acknowledgement before the frame may be freed
    $fn:"protect"(&mut self, GuestPhysicalAddress gpa, PageSize size, u32 prot_flags) -> $handle[Result[void, VirtMemoryError]]; # ASYNC: permission change; lowering permissions requires shootdown, raising does not
    $fn:"translate_gpa"(&self, GuestPhysicalAddress gpa) -> Result[HostPhysicalAddress, VirtMemoryError];     # COMPUTE: software walk; ERR_VIRT_MEMORY_PAGE_NOT_MAPPED(gpa) if not present; honours large leaves (adds the in-page offset of the leaf size)
    $fn:"lookup_leaf"(&self, GuestPhysicalAddress gpa) -> Option[EptLeafInfo];                                 # COMPUTE: raw entry + level + permissions + A/D
    $fn:"split_large_page"(&mut self, GuestPhysicalAddress gpa) -> $handle[Result[void, VirtMemoryError]];    # ASYNC: 2 MiB -> 512 x 4 KiB (1 GiB -> 512 x 2 MiB): new table filled first, parent entry swapped atomically (break-before-make avoided), then INVEPT
    $fn:"coalesce"(&mut self, GuestPhysicalAddress gpa) -> $handle[Result[bool, VirtMemoryError]];            # ASYNC: collapse a fully-populated, uniform-permission, contiguous 512-entry table into a large leaf; Ok(false) when ineligible
    $fn:"invalidate"(&mut self, bool all_contexts) -> $handle[Result[void, VirtMemoryError]];                 # ASYNC: INVEPT single/all-context (or TLBI IPAS2E1IS / VMID flush), completes after every vCPU has re-entered
    $fn:"reclaim_balloon_page"(&mut self, GuestPhysicalAddress gpa) -> $handle[Result[bool, VirtMemoryError]]; # ASYNC: invalidate EPT entry and return physical frame to host allocator (see MemoryBalloonController)
    $fn:"stats"(&self) -> SlatStats;                                                                           # COMPUTE
    $fn:"destroy"(&mut self) -> $handle[Result[void, VirtMemoryError]];                                       # ASYNC: unmaps everything, frees intermediate tables after the final shootdown
}

$struct: EptLeafInfo {
    EptPte entry;
    u8 level;                        # 1 = 4 KiB, 2 = 2 MiB, 3 = 1 GiB
    PageSize page_size;
    u64 hpa;
}

$struct: SlatStats {
    u64 mapped_4k;
    u64 mapped_2m;
    u64 mapped_1g;
    u64 table_pages;                 # intermediate paging-structure pages
    u64 splits;
    u64 coalesces;
    u64 invalidations;
    u64 violations_handled;
}

# Guest memory layout manager (memslots; KVM_SET_USER_MEMORY_REGION equivalent)
$class: "GuestMemoryMap" {
    $fn:"new"(&mut ExtendedPageTable slat) -> GuestMemoryMap;                                                 # COMPUTE
    $fn:"add_slot"(&mut self, MemSlot slot) -> Result[void, VirtMemoryError];                                 # COMPUTE: ERR_VIRT_MEMORY_MEMSLOT_OVERLAP / UNALIGNED_ADDRESS (4 KiB alignment of gpa, size and hva, and gpa % 4K == hva % 4K)
    $fn:"remove_slot"(&mut self, u32 slot_id) -> $handle[Result[void, VirtMemoryError]];                     # ASYNC: unmaps its GPA range, shoots down, frees
    $fn:"move_slot"(&mut self, u32 slot_id, u64 new_guest_phys_start) -> $handle[Result[void, VirtMemoryError]]; # ASYNC (PCI BAR remap)
    $fn:"find_slot"(&self, u64 gpa) -> Option[MemSlot];                                                       # COMPUTE: binary search by guest_phys_start, O(log S)
    $fn:"gpa_to_hva"(&self, GuestPhysicalAddress gpa) -> Result[u64, VirtMemoryError];                        # COMPUTE: for device emulation reads/writes (ERR_VIRT_MEMORY_GUEST_PHYSICAL_OUT_OF_RANGE)
    $fn:"set_log_dirty"(&mut self, u32 slot_id, bool enabled) -> $handle[Result[void, VirtMemoryError]];     # ASYNC: enabling write-protects the slot (or arms PML/DBM) then shoots down
}

# IOMMU Device Passthrough & Remapping Manager
$class: "IommuDeviceManager" {
    $field: u64 root_table_physical;
    $field: u32 assigned_devices_count;
    $field: u64 interrupt_remapping_table;

    $fn:"new"() -> IommuDeviceManager;                                                                        # COMPUTE: detects VT-d / AMD-Vi / SMMUv3 (ERR_VIRT_MEMORY_IOMMU_NOT_AVAILABLE)
    $fn:"assign_pci_device"(&mut self, u16 bdf, u16 domain_id, u64 ept_root) -> Result[bool, VirtMemoryError]; # COMPUTE: programs one context entry (the invalidation it needs is queued, not awaited; use assign_device_group for the awaited form); ERR_VIRT_MEMORY_INVALID_PCI_BDF / IOMMU_GROUP_BUSY
    $fn:"assign_device_group"(&mut self, u16 bdf, u16 domain_id, u64 ept_root) -> $handle[Result[$list<u16>, VirtMemoryError]]; # ASYNC: binds every function of the IOMMU group (VFIO container semantics), returns BDFs bound
    $fn:"detach_pci_device"(&mut self, u16 bdf) -> $handle[Result[void, VirtMemoryError]];                    # ASYNC: clears the context entry, queued-invalidation drain (context + IOTLB + device-IOTLB), waits for CMD_SYNC / wait descriptor
    $fn:"dma_map"(&mut self, u16 domain_id, u64 iova, u64 host_virt, u64 length, u32 prot) -> $handle[Result[void, VirtMemoryError]]; # ASYNC: pins pages (charged to RLIMIT_MEMLOCK / memory cgroup, ERR_VIRT_MEMORY_PIN_LIMIT_EXCEEDED), populates second-level table, IOTLB flush
    $fn:"dma_unmap"(&mut self, u16 domain_id, u64 iova, u64 length) -> $handle[Result[u64, VirtMemoryError]];  # ASYNC: unpin after invalidation completes; returns bytes unmapped (may unmap more if a large page was split)
    $fn:"remap_msi_interrupt"(&mut self, u16 bdf, u8 guest_vector, u32 host_cpu_apic_id) -> Result[u32, VirtMemoryError]; # COMPUTE: programs the IRTE (posted-interrupt descriptor when available); returns the remappable-format message data
    $fn:"stats"(&self) -> IommuStats;                                                                         # COMPUTE
}

$struct: IommuStats {
    u32 domains;
    u32 devices;
    u64 pinned_bytes;
    u64 dma_faults;                  # recorded from the fault-recording registers / event log
    u64 iotlb_invalidations;
}

# EPT Violation & On-Demand Allocation Engine
$class: "EptViolationHandler" {
    $field: u64 total_violations;
    $field: u64 out_of_memory_traps;

    $fn:"new"() -> EptViolationHandler;                                                                       # COMPUTE
    $fn:"decode"(&self, NestedArch arch, u64 gpa_raw, u64 qualification) -> NestedFault;                      # COMPUTE: architecture-specific exit info -> NestedFault
    $fn:"handle_violation"(&mut self, ept: &mut ExtendedPageTable, u64 gpa_raw, u64 qualification) -> $handle[Result[bool, VirtMemoryError]]; # ASYNC: classification below; page population/zeroing runs off the vCPU thread and the vCPU parks only its own routine
}

# Memory balloon (virtio-balloon: inflate/deflate, free-page hinting/reporting, statistics)
$class: "MemoryBalloonController" {
    $fn:"new"(&mut ExtendedPageTable ept, &GuestMemoryMap map) -> MemoryBalloonController;                    # COMPUTE
    $fn:"set_target_pages"(&mut self, u64 target_4k_pages) -> Result[void, VirtMemoryError];                   # COMPUTE: ERR_VIRT_MEMORY_BALLOON_TARGET_INVALID(target) when target > guest RAM or below the guest's reported minimum
    $fn:"inflate"(&mut self, u64 pages) -> $handle[Result[u64, VirtMemoryError]];                              # ASYNC: guest-provided PFNs from the inflate virtqueue are unmapped (never pinned/DMA/SR-IOV pages) and returned to the host; returns pages reclaimed
    $fn:"deflate"(&mut self, u64 pages) -> $handle[Result[u64, VirtMemoryError]];                              # ASYNC: frames are re-backed on guest touch (or eagerly when deflate_on_oom)
    $fn:"free_page_report"(&mut self, $list<u64> gpfn_ranges) -> $handle[Result[u64, VirtMemoryError]];        # ASYNC: free page reporting/hinting: MADV_DONTNEED-style discard of ranges the guest says are free (orders >= pageblock, default 2 MiB)
    $fn:"stats"(&self) -> BalloonStats;                                                                        # COMPUTE: guest-reported swap in/out, major/minor faults, free/total memory, hugetlb allocs (virtio stats vq)
}

$struct: BalloonStats {
    u64 target_pages;
    u64 actual_pages;
    u64 guest_free_bytes;
    u64 guest_total_bytes;
    u64 swap_in;
    u64 swap_out;
    u64 major_faults;
    u64 minor_faults;
}
```

## 5.1 Violation classification (`handle_violation`)

| Condition | Action | Result |
| :--- | :--- | :--- |
| GPA inside a `MemSlot`, entry not present | allocate/populate backing page (prefer a 2 MiB leaf if the 2 MiB-aligned range is entirely inside the slot, unpopulated and the host has a free huge frame), map R/W/X per slot flags, `$state_ept_unmapped -> allocated -> active` | `Ok(true)`: resume guest |
| write to read-only/shared (CoW) leaf | allocate private frame, copy 4 KiB (or split a shared huge page first), swap the leaf, shoot down | `Ok(true)` |
| write to dirty-logged slot (write-protected) | mark dirty bit in bitmap, restore write permission for that page (4 KiB granularity after split), no shootdown needed for raising permission | `Ok(true)` |
| fault in MMIO window / read-only slot write | not handled here: returned as `Ok(false)` so the hypervisor dispatches an MMIO/PIO exit to the device model | `Ok(false)` |
| GPA outside every slot | `ERR_VIRT_MEMORY_GUEST_PHYSICAL_OUT_OF_RANGE(gpa)` (the hypervisor injects a machine check/abort, or terminates the VM per policy) | `Err` |
| misconfigured entry observed | `ERR_VIRT_MEMORY_EPT_MISCONFIGURATION(gpa)` (a bug in the library or hardware fault; fatal for the VM) | `Err` |
| host out of memory and balloon/cgroup reclaim cannot satisfy | `ERR_VIRT_MEMORY_OUT_OF_HOST_MEMORY`, `out_of_memory_traps += 1` | `Err` |
| userfaultfd-registered range (post-copy) | queue fetch from the migration source, vCPU routine parks until the page arrives (Section 7.3) | `Ok(true)` after fetch |

---

## 6. Memory Backing, Tiers & NUMA

- **Backing stores and canonical `$vmem` tiers**: anonymous/hugetlb memory resident in DRAM is `$tier2_dram`; CXL.mem expansion is `$tier3_cxl` (guest RAM may be placed there by NUMA node policy; it appears as a CPU-less NUMA node); compressed/ballooned-cold pages kept in a compressed pool are `$tier4_zram`; swap files, memory-backed-by-file guests and the migration source for post-copy are `$tier5_storage`. `$tier0_cache`/`$tier1_vram` hold the library's own hot metadata (the per-vCPU TLB-shootdown flags, PML buffers). `MemSlot.backing_tier` records the *current* tier index (0..5) of the slot's pages; tier migration is the engine's `page_migrate` (ASYNC) and is followed by an EPT leaf update (a page-table commit).
- **Backing selection**: guest RAM defaults to `memfd_create(MFD_HUGETLB)`/`hugetlbfs` when `preferred_page_size >= Size2M` and enough huge pages are reserved (`ERR_VIRT_MEMORY_HUGEPAGE_POOL_EXHAUSTED` otherwise unless `allow_fallback_4k`), with transparent huge pages (`madvise(MADV_HUGEPAGE)`) as the fallback; memory shared with device processes (vhost-user) must be `memfd`/file backed and passed with `SCM_RIGHTS`.
- **NUMA**: vCPU memory should be allocated on the NUMA node of the pinned vCPUs (`mbind(MPOL_BIND)` / `set_mempolicy`), matched by the cgroup `cpuset.mems` of [`lib-virt-cgroup-library.md`](lib-virt-cgroup-library.md); automatic NUMA balancing is disabled for pinned VMs (migration of guest pages invalidates EPT entries and costs shootdowns).
- **Zero pages**: first-touch of an unbacked page maps the shared read-only host zero page for *reads* of never-written memory (saves frames for sparse guests) and takes a CoW fault on first write; `MemSlot` option `zero_page_reads = true` (default).
- **Page sharing / dedup (KSM)**: `KSM`-style scanning merges identical 4 KiB pages into one read-only frame (`$state_ept_cow_shared`); it is a side-channel risk (timing of CoW faults) and is **off by default for multi-tenant VMs and always off for encrypted guests**.
- **Memory hotplug**: virtio-mem style devices add/remove memory in `block_size` units (default 2 MiB) by adding `MemSlot`s; unplug needs the guest to offline the block first, then `remove_slot`.

---

## 7. Dirty Tracking, Live Migration & Post-Copy

```vetra
$enum: DirtyMode : u8 {
    WriteProtect = 1,        # write-protect pages, take a fault on first write (works everywhere, 4 KiB granularity after split)
    AccessedDirtyBits = 2,   # EPT/NPT A/D bits or ARM DBM; scan + clear (no write faults)
    Pml = 3,                 # Intel Page Modification Logging: hardware appends dirtied GPAs
    DirtyRing = 4            # per-vCPU ring (KVM dirty ring): bounded, harvest per ring
}

$struct: DirtyBitmap {
    u64 base_gpa;
    u64 pages;               # tracked 4 KiB pages
    $buf[u64] bits;          # one bit per page, 64 pages per word
}

$class: "DirtyBitmapTracker" {
    $fn:"new"(DirtyMode mode, &GuestMemoryMap map) -> Result[DirtyBitmapTracker, VirtMemoryError];             # COMPUTE: ERR_VIRT_MEMORY_NOT_SUPPORTED when mode needs missing hardware (e.g. Pml on AMD)
    $fn:"start"(&mut self, u32 slot_id) -> $handle[Result[void, VirtMemoryError]];                            # ASYNC: arm tracking (write-protect/clear A-D/enable PML) + shootdown
    $fn:"harvest"(&mut self, u32 slot_id, u64 first_page, u64 page_count) -> $handle[Result[DirtyBitmap, VirtMemoryError]]; # ASYNC: atomically fetch-and-clear dirty bits (word-wise exchange with 0), re-arm protection for the harvested range; ERR_VIRT_MEMORY_INVALID_DIRTY_BITMAP_RANGE(page) if out of the slot
    $fn:"peek"(&self, u32 slot_id) -> Result[DirtyBitmap, VirtMemoryError];                                    # COMPUTE: non-destructive snapshot
    $fn:"count_dirty"(&self, &DirtyBitmap bm) -> u64;                                                          # COMPUTE: popcount (AVX-512 VPOPCNTQ / NEON CNT)
    $fn:"stop"(&mut self, u32 slot_id) -> $handle[Result[void, VirtMemoryError]];                             # ASYNC: restore normal permissions, drain PML buffers
}
```

- **Pre-copy loop** (used by the migration orchestrator): `start` -> copy all pages -> repeat { `harvest`, send dirty pages } until the dirty set is small enough to meet the downtime budget (`dirty_pages * page_size / link_bandwidth < max_downtime_ms`) or `max_iterations` -> stop vCPUs -> final `harvest` -> send -> resume on destination. Convergence requires `dirty_rate < link_bandwidth`; otherwise throttle vCPUs (auto-converge) or switch to post-copy.
- **Harvest atomicity**: each 64-page word is read with an atomic exchange to zero so a page dirtied *during* harvest is reported in this or the next round, never lost; write-protect mode re-protects pages after harvesting under the same shootdown rules (lowering permission needs invalidation, *so a batch of harvested pages is invalidated once*).
- **PML specifics**: 512 entries per vCPU (4 KiB buffer, index counts down 511 -> 0), buffer-full VM exit drains it into the bitmap; PML does not report dirtying through guest page-table updates on EPT without A/D for guest paging structures unless EPTP bit 6 is set; IA32 `IA32_VMX_PROCBASED_CTLS2` bit "enable PML" must be allowed.
- **Dirty ring** (per vCPU ring of `(slot, offset)` entries, default 4096): full ring forces a vCPU exit; userspace harvests and `reset`s (write-protects) those pages in a batch, which scales better than per-slot bitmaps for multi-TB guests.

### 7.3 Post-copy via userfaultfd

`UserfaultBackend` (a small helper of `EptViolationHandler`) registers the guest-RAM `MemSlot`s with `userfaultfd` (`UFFDIO_REGISTER_MODE_MISSING`, optionally `WP`); a missing page parks the faulting vCPU routine (ASYNC), requests the page from the migration source with priority over background push, and resolves it with `UFFDIO_COPY` (or `UFFDIO_CONTINUE` for shared memory); total order of source pages is *demand-first*, then background sequential. `ERR_VIRT_MEMORY_PAGE_NOT_MAPPED(gpa)` is returned by `handle_violation` only if the page is permanently lost (source gone) — then the VM must be paused.

---

## 8. IOMMU, DMA Remapping, SR-IOV & Interrupt Remapping

- **Domain model**: one IOMMU *domain* per assigned-device group per VM (shared across devices of the same VM to save page-table memory); a domain's second-level table is either **shared with the CPU EPT** (same format, saves memory and keeps CPU/DMA views identical, requires `ECAP.SMTS`/`SLADE` compatibility; changes need both `INVEPT` and an IOTLB flush) or **private** (`dma_map`-driven, required when the guest uses a vIOMMU or memory is partially pinned).
- **Pinning**: DMA-visible pages must not move or be reclaimed: they are pinned (`FOLL_PIN` semantics), charged to `RLIMIT_MEMLOCK`/the memory cgroup, and **excluded from ballooning, KSM, swap and compaction**; pinned guest RAM can therefore equal 100% of guest memory with device assignment (documented operational cost) unless the device supports ATS/PRI with I/O page faults.
- **Interrupt remapping**: MSI/MSI-X messages from assigned devices are remapped through the IRTE table (VT-d `IRTA`, AMD-Vi IRT, ARM GICv3 ITS/GICv4 vLPIs); *posted interrupts* deliver directly into the vCPU's posted-interrupt descriptor without a VM exit when the vCPU is running (`remap_msi_interrupt` programs `vector`, `destination`, `PI descriptor address`, `urgent` bit); without interrupt remapping a malicious device can inject arbitrary vectors, so the library **refuses to assign devices when remapping is unavailable** unless `allow_unsafe_interrupts = true` (`ERR_VIRT_MEMORY_IOMMU_NOT_AVAILABLE`).
- **SR-IOV**: a PF owns VFs `1..TotalVFs` (BDF = PF BDF + `FirstVFOffset` + `index * VFStride`; ARI enabled for `> 8` functions); each VF gets its own context entry/domain so VFs of one PF can be assigned to *different* VMs (isolation holds because VFs have unique requester IDs; ACS on the upstream switch/root port keeps them in separate IOMMU groups). VF BARs (`bar0_dma_base`, `bar0_size_bytes`) are mapped as device memory (UC/WC, never WB) into the guest with `EptMemoryType.Uncacheable`.
- **ATS/PRI/PASID**: with `ats_enabled`, the device caches translations (device IOTLB), so every `dma_unmap` must also issue a device-IOTLB invalidation and wait for its completion before pages are unpinned; PASID-tagged contexts enable shared virtual addressing (SVA) for process-bound DMA.
- **Isolation rule**: **assigning a device binds its entire IOMMU group**; partial group assignment returns `ERR_VIRT_MEMORY_IOMMU_GROUP_BUSY(group)`; a device behind a conventional PCI bridge or a switch without ACS shares its group with everything behind that bridge.

---

## 9. Formal Public Export Taxonomy

```vetra
$export: {
    $struct: {
        EptPte,
        GuestPhysicalAddress,
        HostPhysicalAddress,
        IommuContextEntry,
        SrIovVirtualFunction,
        NestedFault,
        MemSlot,
        SlatConfig,
        EptLeafInfo,
        SlatStats,
        IommuStats,
        BalloonStats,
        DirtyBitmap,
        $state_ept_unmapped,
        $state_ept_page_allocated,
        $state_ept_translating_active,
        $state_ept_violation_trapped,
        $state_ept_page_ballooned,
        $state_ept_cow_shared
    };
    $enum: {
        NestedArch,
        PageSize,
        EptMemoryType,
        DirtyMode
    };
    $const: {
        EPT_READ, EPT_WRITE, EPT_EXEC, EPT_LARGE, EPT_ACCESSED, EPT_DIRTY, EPT_USER_EXEC,
        EPT_IGNORE_PAT, EPT_SUPPRESS_VE, EPT_ADDR_MASK
    };
    $stmac: {
        ept_page_translation_fsm
    };
    $class: {
        ExtendedPageTable,
        GuestMemoryMap,
        IommuDeviceManager,
        EptViolationHandler,
        MemoryBalloonController,
        DirtyBitmapTracker
    }
}
```

---

## 10. Two-Stage EPT Walk & IOMMU Passthrough Examples

### 10.1 Map guest VRAM and assign an SR-IOV function
```vetra
at $env:$path::$installed <- "lib.virt.mmu" get {
    "ExtendedPageTable", "GuestPhysicalAddress", "HostPhysicalAddress", "IommuDeviceManager", "VirtMemoryError"
}

$fn:"map_guest_vram_and_sriov"() -> Result[bool, VirtMemoryError] {
    $var: ExtendedPageTable ept <- ExtendedPageTable.new();
    $var: GuestPhysicalAddress gpa <- GuestPhysicalAddress(address: 0x0000000100000000);
    $var: HostPhysicalAddress hpa <- HostPhysicalAddress(address: 0x0000000800000000);
    ept.map_large_page_2m(gpa, hpa, true, true, false)?;           # SYNC-GATE page-table commit; 2 MiB aligned both sides

    $var: IommuDeviceManager iommu <- IommuDeviceManager.new();
    $ret iommu.assign_pci_device(0x0100, 1, ept.ept_root_physical);
}
```

### 10.2 VM RAM bring-up with memslots, huge pages, dirty logging and DMA map (ASYNC)
```vetra
at $env:$path::$installed <- "lib.virt.mmu" get {
    "ExtendedPageTable", "SlatConfig", "NestedArch", "EptMemoryType", "GuestMemoryMap", "MemSlot", "PageSize",
    "IommuDeviceManager", "DirtyBitmapTracker", "DirtyMode", "VirtMemoryError"
}

$async $fn:"bring_up_vm_memory"(u64 host_va, u64 ram_bytes) -> Result[ExtendedPageTable, VirtMemoryError] {
    $var: ExtendedPageTable ept <- ExtendedPageTable.with_config(SlatConfig(
        arch: NestedArch.IntelEpt, levels: 4, accessed_dirty: true, pml: true, mbec: false, tag: 7,
        default_memory_type: EptMemoryType.WriteBack, prefer_large_pages: true, max_guest_phys_bits: 46
    ))?;
    $var: GuestMemoryMap map <- GuestMemoryMap.new(&mut ept);
    map.add_slot(MemSlot(
        slot_id: 0, guest_phys_start: 0, size_bytes: ram_bytes, host_virt_start: host_va,
        read_only: false, log_dirty: false, preferred_page_size: PageSize.Size2M, backing_tier: 2
    ))?;

    # populate the first 1 GiB eagerly with 2 MiB leaves; the rest faults in on demand
    $var: u64 pages <- await ept.map_range(GuestPhysicalAddress(address: 0), HostPhysicalAddress(address: host_pa_of(host_va)), 1073741824, 0x7)?;
    $std::io::println("mapped {pages} leaves (2 MiB where aligned)");

    # DMA for an assigned NIC through the IOMMU, pinned and invalidated asynchronously
    $var: IommuDeviceManager iommu <- IommuDeviceManager.new();
    await iommu.dma_map(1, 0x0, host_va, 268435456, 0x3)?;        # IOVA 0.. (identity), RW

    # live-migration readiness
    $var: DirtyBitmapTracker dirty <- DirtyBitmapTracker.new(DirtyMode.Pml, &map)?;
    await dirty.start(0)?;
    $ret Ok(ept);
}
```

### 10.3 Pre-copy round with downtime budget
```vetra
$async $fn:"precopy_round"(DirtyBitmapTracker t, u64 pages, u64 link_bytes_per_sec, u64 max_downtime_ms) -> Result[bool, VirtMemoryError] {
    $var: DirtyBitmap bm <- await t.harvest(0, 0, pages)?;                 # fetch-and-clear
    $var: u64 dirty <- t.count_dirty(&bm);
    $var: u64 est_ms <- (dirty * 4096 * 1000) / link_bytes_per_sec;
    $ret Ok(est_ms <= max_downtime_ms);                                    # true: stop the VM and send the final delta
}
```

---

## 11. Typed Error Model & Edge Cases

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `VirtMemoryError` -> `@error_band("E10900..E10919")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is full (20 of 20).

```vetra
@error_band("E10900..E10919")
$enum: VirtMemoryError : uint16 {
    ERR_VIRT_MEMORY_UNALIGNED_ADDRESS(u64),            # 10900: address violates the page-size alignment (legacy UnalignedAddress)
    ERR_VIRT_MEMORY_GUEST_PHYSICAL_OUT_OF_RANGE(u64),  # 10901: GPA outside every memslot / beyond max_guest_phys_bits (legacy GuestPhysicalOutOfRange)
    ERR_VIRT_MEMORY_PAGE_ALREADY_MAPPED(u64),          # 10902: leaf present and not identical (legacy PageAlreadyMapped)
    ERR_VIRT_MEMORY_PAGE_NOT_MAPPED(u64),              # 10903: translate/unmap of an absent leaf (legacy PageNotMapped)
    ERR_VIRT_MEMORY_IOMMU_GROUP_BUSY(u64),             # 10904: group partially owned / already assigned; carries group id (legacy IommuGroupBusy)
    ERR_VIRT_MEMORY_INVALID_PCI_BDF(u64),              # 10905: bus/dev/fn not present or not assignable (legacy InvalidPciBdf)
    ERR_VIRT_MEMORY_HUGEPAGE_POOL_EXHAUSTED(u64),      # 10906: no free 2M/1G frames; carries page size in bytes (legacy HugepagePoolExhausted)
    ERR_VIRT_MEMORY_BALLOON_TARGET_INVALID(u64),       # 10907: target outside [guest minimum, guest RAM] (legacy BalloonTargetInvalid)
    ERR_VIRT_MEMORY_INVALID_DIRTY_BITMAP_RANGE(u64),   # 10908: range outside the slot; carries first bad page (legacy InvalidDirtyBitmapRange)
    ERR_VIRT_MEMORY_TLB_SHOOTDOWN_TIMEOUT(u64),        # 10909: vCPU did not acknowledge invalidation; carries vCPU id (legacy TlbShootdownTimeout)
    ERR_VIRT_MEMORY_EPT_MISCONFIGURATION(u64),         # 10910: invalid entry encoding observed; carries GPA
    ERR_VIRT_MEMORY_PERMISSION_FAULT(u64),             # 10911: access violates slot/entry permissions and is not resolvable; carries GPA
    ERR_VIRT_MEMORY_OUT_OF_HOST_MEMORY,                # 10912: no frames after balloon/reclaim
    ERR_VIRT_MEMORY_PIN_LIMIT_EXCEEDED(u64),           # 10913: RLIMIT_MEMLOCK / memcg limit; carries bytes requested
    ERR_VIRT_MEMORY_IOMMU_NOT_AVAILABLE,               # 10914: no IOMMU / no interrupt remapping
    ERR_VIRT_MEMORY_DMA_MAPPING_CONFLICT(u64),         # 10915: IOVA range already mapped differently; carries IOVA
    ERR_VIRT_MEMORY_MEMSLOT_OVERLAP(u64),              # 10916: slot overlaps another; carries slot id
    ERR_VIRT_MEMORY_NOT_SUPPORTED,                     # 10917: feature absent on host CPU/IOMMU/OS
    ERR_VIRT_MEMORY_INVALID_CONFIG(string),            # 10918: bad SlatConfig / MemSlot / policy
    ERR_VIRT_MEMORY_CANCELLED                          # 10919: handle dropped
}

$fn:"virt_memory_error_message"(VirtMemoryError err) -> string;
$fn:"virt_memory_error_is_fatal_for_vm"(VirtMemoryError err) -> bool;   # true: EPT_MISCONFIGURATION, PERMISSION_FAULT, GUEST_PHYSICAL_OUT_OF_RANGE (unless MMIO), TLB_SHOOTDOWN_TIMEOUT
```

### Key Edge Cases
- **Alignment Enforcement**: 4 KiB pages require 12-bit zero low bits, 2 MiB large pages require 21-bit zero low bits (`address & 0x1FFFFF == 0`), and 1 GiB hugepages require 30-bit alignment (`address & 0x3FFFFFFF == 0`); unaligned `gpa` or `hpa` values fail with `VirtMemoryError::ERR_VIRT_MEMORY_UNALIGNED_ADDRESS`. *Both* GPA and HPA must be aligned for a large leaf.
- **EPT / NPT Split & Coalesce**: Unmapping or changing permissions on a 4 KiB sub-region inside a 2 MiB EPT leaf requires splitting the 2 MiB page into 512 4 KiB PTEs before invalidation (`INVEPT` single-context or all-context), preventing stale TLB entries across vCPUs. Splitting installs the new table **before** replacing the parent entry (no window where the range is unmapped), and the processor may keep using the old 2 MiB translation until `INVEPT`, which is harmless because the split preserves the mapping.
- **IOMMU Group Isolation**: Assigning a PCIe device via VFIO/IOMMU binds the entire IOMMU group; attempting to assign one function in a multi-function group without ACS isolation returns `VirtMemoryError::ERR_VIRT_MEMORY_IOMMU_GROUP_BUSY`.
- **Dirty Page Tracking & Ballooning**: Balloon inflation must never reclaim pinned DMA/SR-IOV guest pages; dirty-bit harvesting (`PML` / EPT A/D bits) clears dirty bits atomically before returning the bitmap to live-migration callers.
- **Break-before-make (ARM)**: changing a stage-2 descriptor's output address, size or memory attributes while valid requires invalidate-then-write (BBM) unless `FEAT_BBM` level 1/2 is advertised; the ARM backend always uses BBM, with the unmapped window covered by vCPU parking of just the affected range's faulting routines.
- **A/D updates by guest walks**: with EPT A/D enabled the CPU *writes* the guest's own page-table A/D bits, which therefore appear as writes in dirty tracking and as write faults in write-protect mode; the library write-protects guest page-table pages like any other page (PML/A-D modes avoid the faults).
- **MMIO vs RAM**: a fault inside no memslot and inside a registered MMIO region is *not* an error: `handle_violation` returns `Ok(false)` and the hypervisor dispatches to the device model (Section 5.1); the error `GUEST_PHYSICAL_OUT_OF_RANGE` is only for addresses with no owner at all.
- **Re-entrancy**: invalidation must not run while holding the page-table commit lock for a long time; `unmap`/`protect` release the lock after publishing the entry and *then* await the shootdown acknowledgement, so other vCPUs are not blocked on a slow target vCPU (a vCPU that never acknowledges, e.g. stuck in a long-running exit, raises `ERR_VIRT_MEMORY_TLB_SHOOTDOWN_TIMEOUT(vcpu)` after `shootdown_timeout_ms`, default 100).
- **Encrypted guests** (SEV-SNP/TDX): the hypervisor cannot read or write private guest pages; `translate_gpa` still works for *shared* pages (C-bit clear / shared GPA bit), private-page mappings go through the enclave library's RMP/SEPT APIs, and dirty tracking uses the vendor's migration protocol rather than EPT A/D.

---

## 12. Thread-Safety, Ownership, Execution Class & Complexity Summary

| Component | Thread-Safety | Exec class | Ownership / Lifetime | Time Complexity |
| :--- | :--- | :-: | :--- | :--- |
| `ExtendedPageTable` | External lock (`Mutex`) for concurrent map/unmap; lock-free hardware walk; software `translate_gpa` is lock-free (RCU-style read of published entries) | SYNC-GATE commit / ASYNC shootdown / COMPUTE walk | Owns EPT/NPT page-table hierarchy; frees intermediate tables on drop | $O(1)$ (4-level walk, max 4 steps; 5 for 5-level) |
| `GuestMemoryMap` | Reader-writer: lookups lock-free over an immutable sorted array swapped atomically on add/remove | COMPUTE / ASYNC | Owns slot table; borrows host mappings | $O(\log S)$ lookup |
| `IommuDeviceManager` | Synchronized per-IOMMU-domain spinlock | COMPUTE bind / ASYNC map+invalidate | Holds VFIO container/group handles; detaches devices on drop | $O(1)$ per device bind / DMA map |
| `EptViolationHandler` | Per-vCPU instance, no shared mutable state except atomics | ASYNC | Borrows `ExtendedPageTable` for the duration of a fault | $O(1)$ + page populate |
| `MemoryBalloonController` | Atomic target-page counter; serialized inflate/deflate queue | ASYNC | Borrows guest GPA allocator; releases host pages on deflate | $O(k)$ for $k$ reclaimed 4 KiB pages |
| `DirtyBitmapTracker` | Lock-free atomic bit-test-and-clear per 64-page word | ASYNC harvest / COMPUTE count | Owns host dirty bitmap buffer | $O(N / 64)$ for $N$ tracked pages |

---

## 13. Equivalent Features in Other Languages / Systems (Migration Table)

| Concept | Vetra (`lib::virt::mmu`) | C / Linux KVM | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Second-stage paging | `ExtendedPageTable` | KVM internal MMU; `KVM_SET_USER_MEMORY_REGION` | `libkvm` / QEMU `MemoryRegion` | `ctypes` + `ioctl` | `kvm_ioctls::VmFd::set_user_memory_region`, `vm-memory` | JNI over `libkvm` |
| Memslots / guest memory map | `GuestMemoryMap` | `KVM_SET_USER_MEMORY_REGION2` (+ `guest_memfd`) | QEMU `AddressSpace` | none | `vm-memory::GuestMemoryMmap` | none |
| PCIe DMA passthrough | `IommuDeviceManager` | `VFIO_IOMMU_MAP_DMA`, IOMMUFD | `vfio-cpp` wrappers | `pyvfio` / `ioctl` | `vfio-ioctls` | Project Panama FFM |
| Guest ballooning / free-page reporting | `MemoryBalloonController` | `virtio_balloon` kernel driver | QEMU `VirtIOBalloon` | `libvirt.setMemory` | `virtio-balloon` (`rust-vmm`) | `libvirt-java` |
| Dirty-page logging | `DirtyBitmapTracker` | `KVM_GET_DIRTY_LOG` / PML / dirty ring | QEMU `MemoryListener` | `libvirt` migration stats | `kvm_ioctls::get_dirty_log` | N/A (external VMM) |
| Post-copy | Section 7.3 | `userfaultfd` | QEMU postcopy | none | `userfaultfd` crate | N/A |
| Interrupt remapping / posted interrupts | `remap_msi_interrupt` | VFIO + KVM irqbypass | QEMU vfio-pci | none | `vfio-ioctls` | none |
| Memory hotplug | virtio-mem style (Section 6) | `virtio-mem`, ACPI hotplug | QEMU `virtio-mem-pci` | libvirt | `rust-vmm` virtio-mem (in progress) | none |
| Page dedup | KSM-style (Section 6) | KSM (`/sys/kernel/mm/ksm`) | none | none | none | none |
| Windows WHP / macOS Hypervisor.framework memory APIs | not provided | `WHvMapGpaRange` | same | none | `whp` crate | none |

Not provided: shadow paging (software MMU for hosts without SLAT), nested virtualization of EPT (L1 hypervisor's EPT merged into L0's "shadow EPT"), vIOMMU emulation for the guest (guest-visible VT-d/AMD-Vi/SMMU), `guest_memfd` private-memory management beyond the enclave library, and CXL.mem hotplug orchestration (the tier is addressed through `$tier3_cxl`).

---

## 14. Performance & Platform Notes
- **2 MiB / 1 GiB Hugepages**: Mapping guest RAM with 2 MiB EPT pages cuts 4-level EPT walk depth from 4 memory references to 3 and dramatically reduces EPT TLB misses; 1 GiB pages cut walks to 2 levels on x86_64 (`PDPE.PS=1`) and ARM64 (`VTCR_EL2` 4 KiB granule). Typical measured gain on memory-intensive guests: 5-20% throughput; the *combined* guest/host mapping size determines the TLB entry size (a 2 MiB host leaf under 4 KiB guest pages still yields 4 KiB TLB entries).
- **Hardware A/D & PML**: On Intel Haswell+ with Page Modification Logging (PML), dirty GPAs are appended to a 4 KiB hardware buffer without VM exits until buffer full, cutting live-migration tracking overhead by >10x vs write-protecting guest pages.
- **NUMA & Cache Coherency**: IOMMU page-table walks on non-coherent ARM SMMUv3 implementations require explicit cache clean (`DC CVAC`) after modifying `STE`/`CD` or IOVA PTEs; x86 VT-d with `ECAP.C=1` is hardware-coherent.
- **Shootdown cost**: `INVEPT` itself is ~ 100-500 cycles; the dominant cost is the IPI round trip to running vCPUs (~ 1-3 us per vCPU on the same socket); batching invalidations per `map_range`/`protect` call and tracking per-vCPU "last EPT generation" lets idle (halted) vCPUs skip the IPI and flush on next entry.
- **Table memory**: 4-level EPT for fully 4 KiB-mapped RAM costs `0.2%` (`8 B / 4096 B`) plus upper levels; with 2 MiB leaves 0.0004%. A 1 TiB guest at 4 KiB needs ~ 2 GiB of EPT; at 2 MiB ~ 4 MiB (hence large-page preference).
- **Population speed**: on-demand faults cost ~ 3-8 us (zero + map) each; pre-population with `map_range` of 2 MiB leaves runs at ~ 10-15 GiB/s zeroing bandwidth per core. First-touch latency spikes are the reason latency-sensitive VMs prefault and pin (`mlock`).
- **ARM64**: stage-2 uses the same `$state_ept_*` machine; `FEAT_S2FWB` is required to avoid cache maintenance on guest memory type changes; `FEAT_HAFDBS` provides hardware dirty tracking without write-protect faults.

---

## 15. Testing & Benchmark Guidance

- Mandatory test matrix: (1) alignment rejection for 4K/2M/1G on GPA *and* HPA, (2) split-then-unmap of one 4 KiB page inside a 2 MiB leaf leaves 511 pages mapped and issues one invalidation, (3) coalesce round trip restores the large leaf, (4) EPT misconfiguration detection by `is_misconfigured` for `W-without-R` and reserved memory types, (5) dirty harvest does not lose pages written concurrently (stress with writer routines), (6) balloon never reclaims pinned pages, (7) IOMMU group all-or-nothing assignment, (8) shootdown timeout surfaced, (9) CoW break on KSM-merged page, (10) nested walk reference-count model against a software reference walker for random GPAs (fuzz).

```vetra
$test: "ept_alignment_and_2m_mapping" {
    $var: ExtendedPageTable ept <- ExtendedPageTable.new();
    $var: GuestPhysicalAddress gpa <- GuestPhysicalAddress(address: 0x0000000200000000);
    $var: HostPhysicalAddress hpa <- HostPhysicalAddress(address: 0x0000000400000000);
    assert_eq(ept.map_large_page_2m(gpa, hpa, true, true, false), Ok(true));
    assert(ept.ept_root_physical != 0);
    assert_eq(ept.translate_gpa(GuestPhysicalAddress(address: 0x0000000200000000 + 0x1234)).unwrap().address, 0x0000000400000000 + 0x1234);
    $match (ept.map_large_page_2m(GuestPhysicalAddress(address: 0x200000 + 0x1000), hpa, true, true, false)) {
        Err(VirtMemoryError::ERR_VIRT_MEMORY_UNALIGNED_ADDRESS(a)) -> { assert_eq(a, 0x201000u64); },
        other -> { $panic("expected UNALIGNED_ADDRESS, got {other}"); }
    }
}

$test: "ept_pte_misconfiguration_rules" {
    assert(EptPte(raw_value: 0x2).is_misconfigured());                 # W without R
    assert(EptPte(raw_value: 0x1 | (2u64 << 3)).is_misconfigured());    # reserved memory type 2
    assert(!EptPte(raw_value: 0x7 | (6u64 << 3)).is_misconfigured());   # RWX + WB is valid
}

$test: "split_large_page_keeps_other_pages_mapped" {
    $var: ExtendedPageTable ept <- test_ept_with_2m_leaf(0x40000000);
    ept.split_large_page(GuestPhysicalAddress(address: 0x40000000)).await_blocking_in_test().unwrap();
    ept.unmap(GuestPhysicalAddress(address: 0x40001000), PageSize.Size4K).await_blocking_in_test().unwrap();
    assert_eq(ept.stats().mapped_4k, 511u64);
}

$bench: "ept_4k_map_1000"(iterations: 100, warmup: 10) {
    $var: ExtendedPageTable ept <- ExtendedPageTable.new();
    for (i in 0..1000) {
        $var: u64 addr <- 0x10000000 + (i as u64 * 4096);
        black_box(ept.map_page_4k(GuestPhysicalAddress(address: addr), HostPhysicalAddress(address: addr + 0x80000000), true, true, false));
    }
}

$bench: "dirty_harvest_1gib"(iterations: 100, warmup: 10) {
    $var: DirtyBitmapTracker t <- bench_tracker(262144);                 # 1 GiB of 4 KiB pages
    black_box(t.harvest(0, 0, 262144).await_blocking_in_test());
}
```

---

## 16. Addendum: Module `$export` Surface

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { VirtMemoryError };
    $fn: { map_guest_vram_and_sriov, virt_memory_error_message, virt_memory_error_is_fatal_for_vm }
}
```
