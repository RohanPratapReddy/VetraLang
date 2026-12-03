# memory_safety engine: status

Rigorous tests: written (tests/engines/memory_safety/rigorous_*: known answers, tables, seeded differential runs, mutation.sh); remaining gaps are the blocked rows below.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 2.5 pointer encoding | subset | 63 bit compact layout chosen here (40 bit index, 16 bit epoch, 3 bit tier, 4 bit tag); the 128 and 256 bit modes are not built |
| 3 borrow checker | subset | per place state machine; no lifetimes, no two part or split borrows, no scopes; named ERR_BORROW_* diagnostics use local numbers 101..104 (no registry number) |
| 1.3.1 placement | done | matrix and fallback chain |
| 4 to 10 allocator, ECC, checkpoint, pinning, controller singleton | blocked | stubs answer ERR_VMEM_NOT_IMPLEMENTED |
| 18 VmemEngineError | done | 8340..8355; 8379 used for not implemented (request a registry name); `VmemFaultCode` E8301..E8317 not defined here |
| typed part (level 8) | done | `VmemHost` trait with `NoVmemHost` and a working `BumpArena` (alloc, free with epoch bump, pin quota), `vmem_alloc_checked`, `vmem_free_checked` (encoded pointers), scoped borrows `bc_scoped` (closure), float64 `vmem_utilization`; tiers, ECC, checkpoint, real allocator blocked |

## Kernel build in `vetra/vdk/tools/vetrac/kernels/vmem` (2026-12-02)

All non-out_of_scope rows of `docs/engines/ledger/memory_safety.tsv` are `built` with module and test filled (632 built, 128 out_of_scope: compile time analysis, comparison text, toolchain). The 128 and 256 bit address modes, split and two phase borrows, regions, the allocator, ECC, checkpoint with restore, pinning, the singleton controller, the dynamic budget (Section 20), the adapters over the Ring 0 kernels (Section 21) and the supervision hooks are built; the blocked rows above are closed by `core.vtra`, `engine.vtra`, `resilience.vtra`. Not covered by this build (by design): the controller `__vctrl__` and `__pipeline__` cannot be called from the user layer (privilege lattice `E11330`); they reach `$vmem` through signed orders (`ctrl_poll_order`). Decisions: `docs/engines/ledger/vmem-decisions.md`.

Update 2026-12-03: the ledger now has 757 built rows and 3 out_of_scope rows in `memory_safety.tsv` (3.6 non lexical lifetimes and the compile fail cases of 18.7 belong to the compiler; the source lint of 18.11.7 needs the unsafe unit marker) and 108 built rows in `vmem_store.tsv`. Limits that remain in the portable build: one thread (no thread creation in the host call set), accelerator and CXL tiers are placement records, interrupt ring and traffic lanes are driven by calls, not by hardware.
