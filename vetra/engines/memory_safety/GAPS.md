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
