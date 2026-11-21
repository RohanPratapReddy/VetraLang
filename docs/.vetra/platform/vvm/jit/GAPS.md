# vvm_jit: gaps

| Item | Status | Note |
| :-- | :-- | :-- |
| baseline lowering | subset | integer moves, arithmetic (add sub mul and or xor neg add-immediate), compares, jumps, fused compare jumps, return; no calls, memory, division, shifts, floats |
| optimizing tier | subset | argument speculation with a cell guard, constant folding, dead branch removal; no inlining, no register allocation |
| OSR | subset | functions of at most six registers; entry at an OSR_ENTRY loop head with the register window as parameters |
| deopt | subset | guard failure at the entry anchor (pc 0); mid-body guards and scope descriptors not built (no mid-body guards exist yet) |
| x86-64 machine code | done | host Linux x86-64 only; other targets use the simulated back-end |
| accelerator targets | blocked | placement by the vctrl controller and `platform/vdk/backends` kernels documented, not wired |
| debugger | subset | `jit_debug_force` skips compiled entries; patching compiled entries not built |
| interpreter tool | subset | `vmtool` (primitive compiled: no indirect calls, no mprotect) hosts the dispatch table, queue, baseline lowering and the simulated entries (`interpreter/jit_slots.vtra`); machine code entries are hosted by this package; the two lowerings mirror each other |
| loader and verifier | subset | the hand-off lives in `handoff` (pipe poll); loader and verifier packages are unchanged |
| rigorous tests | later | random programs against the interpreter, OSR at every iteration, eviction under load, concurrent compile threads |
