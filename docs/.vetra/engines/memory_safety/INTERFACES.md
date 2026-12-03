# memory_safety engine: interfaces

Import `$import: $en::memory_safety;` with roots `en` (`engines/memory_safety`), `bt` (`platform/vdk/lib`), `ec` (`engine_controls`), `tk` (test kit) for tests. Status values are `int64`: 0 success, else an error code of the `errors` part.

| Part | Functions and records |
| :-- | :-- |
| errors | `ERR_VMEM_*`, `vmem_error_name` |
| borrow | `BcPlace`, `bc_new/use/borrow/end_borrow/assign/move/move_out_of_borrow/drop`, `BC_*` diagnostics |
| pointers | `ptr_encode/index/epoch/tier/tag/check`, `mem_check_alloc`, `mem_check_protect` |
| placement | `mem_perm`, `mem_place`, `VC_*` value classes |
| stubs | `vmem_alloc` (checked, then stub), `vmem_free/compact/ecc_scrub/pin/checkpoint/restore` |

Enums are `$const` values with a name function; `Result[T, E]` is an `int64` status with out parameters (no payload enums at this language level).

`typed` (level 8): `Option`, `Result`, `VmemHost`, `NoVmemHost`, `BumpArena`, `bump_init`, `vmem_alloc_checked`, `vmem_free_checked`, `bc_scoped`, `vmem_utilization`.

## Kernel surface (2026-12-02)

`vetra/vdk/tools/vetrac/kernels/vmem/vpi.vtra` exports `core`, `store`, `resilience`, `engine`; `bridge.vtra` binds the adapters to `__vmmu__` and `__vetragot__`. Budget: `vmem_set_budget`, `vmem_budget_stats`. Supervision: `vmem_health`, `vmem_quiesce`, `vmem_drain`, `vmem_resume`, `vmem_reset`, `vmem_on_signal`, `vmem_status` (and `vmem_bridge_*`). Adapter names: allocate_frames, free_frames, resize_tier, retire_frame, compact_tier, map, unmap, translate, reverse_translate, pin, unpin, shootdown, info, got_seal, got_unseal, got_rotate, dedup_lookup, dedup_register, dependency, ctrl_event, ctrl_poll_order, ctrl_budget, ctrl_heartbeat, notify_free.
