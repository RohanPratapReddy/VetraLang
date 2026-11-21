# vvm_memory: interfaces and conventions

Facade `../memory.vtra`, part `limits.vtra`. Library document: `docs/platform/vvm/6`; limits of `docs/platform/vvm/12` section 4. Names: `vvm_memory_check`, `vvm_memory_arena_bytes`. The arena, register stack and read-only data live in the engine (`machine_state`, `machine_data`).

## vmem core (wave A of the memory safety build waves, docs/engines/ledger/coverage.md)

Import a part: `$import: $vvm::memory::store;` with roots `vvm`, `bt`, `sc`. Status values are int64: 0 or the E-number of the error band E8300..E8399 (`errors`). Tests: `tests/platform/vvm/memory` (mem_vectors, store_vectors).

| Part | Contents |
| :-- | :-- |
| errors | `VMEM_FAULT_*` (E8301..E8314), `VMEM_ERR_*` (E8315..E8317, E8340..E8355), `VMEM_E_INDEX_BOUNDS` (401), `vmem_error_band`, `vmem_error_symbol` |
| tiers | tier tables of section 1.3 (`vmt_lat_*`, `vmt_bw_*`, `vmt_coherence`, `vmt_visible_mask`), permission matrix `vmt_perm`, chains `vmt_chain_next`, `vmt_hop_legal`, `vmt_hops`, `vmt_migration_ns`, `vmt_pressure_permille` |
| address | `VmsAddr` four word 256 bit address, `VmsCtx`, compact word pack and tags, `vma_expand`, `vma_contract`, `vma_store`, `vma_load`, `vma_arith` (provenance), `vma_compare`, `vma_slot_ptr`, `vma_align_check`, `vma_size_mul`, `vma_size_class` |
| tables | translation rows (16 words), reference rows (8), region rows (6), flags `VF_*`, `vtab_*`, invariants I1 I3 to I6 |
| store | `VmemStore` and the section 17 functions (`vmem_alloc`, `vmem_alloc_zeroed`, `vmem_alloc_exact`, `vmem_alloc_secret`, `vmem_realloc`, `vmem_free`, `vmem_migrate` (+ begin and commit), `vmem_pin`, `vmem_unpin`, `vmem_lock`, `vmem_advise`, `vmem_protect`, `vmem_freeze`, `vmem_share`, `vmem_map_file`, `vmem_sync`, `vmem_stats`, `vmem_tier_info`, `vmem_translate`, reference checks) |
| gates | `vmg_class`, `vmg_gate_kind`, `vmg_op_name`: classification of 35 operations (sections 16.6 and 17) |

Compiler note found while building: a constant expression of the largest 64 bit literal (`0xFFFFFFFFFFFFFFFF // 1000`) folds wrongly in a comparison; keep such limits as written constants.
