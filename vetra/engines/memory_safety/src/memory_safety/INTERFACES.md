# memory_safety engine: interfaces

Import `$import: $en::memory_safety;` with roots `en` (`engines/memory_safety/src`), `bt` (`bootstrap/lib`), `ec` (`engine_controls/src`), `tk` (test kit) for tests. Status values are `int64`: 0 success, else an error code of the `errors` part.

| Part | Functions and records |
| :-- | :-- |
| errors | `ERR_VMEM_*`, `vmem_error_name` |
| borrow | `BcPlace`, `bc_new/use/borrow/end_borrow/assign/move/move_out_of_borrow/drop`, `BC_*` diagnostics |
| pointers | `ptr_encode/index/epoch/tier/tag/check`, `mem_check_alloc`, `mem_check_protect` |
| placement | `mem_perm`, `mem_place`, `VC_*` value classes |
| stubs | `vmem_alloc` (checked, then stub), `vmem_free/compact/ecc_scrub/pin/checkpoint/restore` |

Enums are `$const` values with a name function; `Result[T, E]` is an `int64` status with out parameters (no payload enums at this language level).

`typed` (level 8): `Option`, `Result`, `VmemHost`, `NoVmemHost`, `BumpArena`, `bump_init`, `vmem_alloc_checked`, `vmem_free_checked`, `bc_scoped`, `vmem_utilization`.
