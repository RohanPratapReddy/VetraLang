# vvm_memory: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 6 arena, stack limits | subset: validation of arena, stack and frame limits |
| 6 `$vmem` tiers, heap, safety model | subset (budget counters done): blocked: needs the vmem engine; rigorous test: tier budgets and guard behaviour |
| runtime parts in `vvm_runtime` (tier budgets) | done: Result based pure logic |

## vmem core (docs/engines/memory-safety.md; ledger docs/engines/ledger)

| Document section | Status |
| :--- | :--- |
| 1.3, 1.3.1, 4.4 tiers, matrix, chains | done (tables and pure rules), design point numbers only |
| 2.1, 2.5 address codec, tags, provenance, size classes | done; hardware tag realisations (MTE, LAM) are optional layers: software colour model always on, presence reported by the capability probe and simulated by backend_fake |
| 2.2 to 2.4 controller keys | done in `engine_controls/vmem_startup.vtra` (not duplicated) |
| 8.2, 8.4 translation and reference tables, epochs, invariants | done: open addressing index (`vtab_ix_attach`, `vtab_rx_attach`) with load limit, row scan fallback and rebuild; row crc and triple redundancy words (`resilience`); I1 to I7 checked (I7 is the model: delta rows keep a shared origin, relocation keeps the meaning flags) |
| 10.1, 10.5 ECC | subset: crc32c per page, triple redundancy, bit flip injection; scrub daemon, page retirement and hardware ecc reports not built |
| 10.3, 10.4, 10.6 checkpoint | subset: `vmem_checkpoint`, `vmem_restore` over a slot pair in caller buffers; no AEAD seal, no boot zone, no hypercompression chain, ISA neutral frames are not memory state |
| 16.1 free only invariant | subset: placement skips marked foreign ranges, `vmem_map_physical` answers E8316 |
| 16.6 gate classification | done (table); queues for the async operations in `async_ops` |
| 17 API | done over the simulation and over real regions (`vms_use_backend`): `vmem_read` and `vmem_write` need a backend (the simulation answers E8342); `vmem_alloc_async` and `vmem_fill_async` are queue models (ticket and poll); `PinGuard.bus_handle` and `into_shared` are `vmem_pin_bus_handle`, `vmem_bus_resolve`, `vmem_pin_into_shared`, `vmem_pin_share`; generics, `Result` and RAII drop stay language level |
| 19 portable backends | done: probe, record, backends, fake capability records, fallback chains; accelerator device paths (GPU, CXL) are placement records on the portable region until the closed host-call table of the VM exists; NUMA binding calls (`mbind`) are not issued, the node is recorded |
| 3, 7, 9, 11, 12, 14, 15 | not built (waves B to E) |
