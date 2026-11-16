# virt_memory: status of the document sections

Rigorous tests still to write: EPT entry corpus against SDM, four level walk with huge pages, memslot overlap table, balloon limits, dirty bitmap against a reference, IOMMU and SR-IOV cases.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2, 3.1 EPT entry | subset | encode, decode, misconfiguration check; NPT and ARM stage two blocked |
| 4 translation state machine | blocked | needs live page tables and vCPU exits |
| 5 EPT manager, violation engine | blocked | needs guest memory and the host MMU |
| 5 memslots | subset | eight slots, overlap and translate |
| 5 balloon | subset | target range check only |
| 6 hugepages, NUMA | blocked | host pool stubs not built |
| 7 dirty tracking | subset | bitmap set and count; migration and userfaultfd blocked |
| 8 IOMMU, SR-IOV | blocked | needs PCIe and host IOMMU |
| 11 errors | done | constants 10900 .. 10919 |
| typed part (level 8) | done | `IommuHost` trait with `NoIommu`, `vmem_translate`, `vmem_dma_map`, float64 `vmem_balloon_ratio`, `vmem_dirty_fraction`, `vmem_slot_find`; page tables, host pool, IOMMU still need the host |
