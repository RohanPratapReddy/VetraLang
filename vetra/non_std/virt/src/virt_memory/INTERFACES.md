# virt_memory module: interfaces and conventions

Facade `../virt_memory.vtra`, parts `errors`, `mmu`. Import `$import: $ns::virt_memory;` (compile with `--root ns=<vetra>/non_std/virt/src`). Status values are `int64`: 0 success, else the band number 10900 .. 10919. Final spelling `Result[T, VirtMemoryError]` becomes the status plus an out argument until payload enums and generics exist. The memslot table is a fixed record of eight slots (no arrays in structs). Functions are listed at the top of `mmu/` source `mmu.vtra`.

`typed` (level 8): `Option`, `Result`, `IommuHost`, `NoIommu`, `vmem_translate`, `vmem_dma_map`, `vmem_balloon_ratio`, `vmem_dirty_fraction`, `vmem_slot_find`.
