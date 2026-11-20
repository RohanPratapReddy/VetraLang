# dsa: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in the matching folder under `tests/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3 containers | subset | slab pool with generation handles; container kernels belong to std/core/data_structures (its vpi.vtra was absent when built) |
| 4 algorithms | subset | bounds, heap sort, union find, KMP, gcd, modpow, edit distance; no SIMD, GPU, external sort, graph or geometry kernels |
| 5 FSM | done | transition function |
