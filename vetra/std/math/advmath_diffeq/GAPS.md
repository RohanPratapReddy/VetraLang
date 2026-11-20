# advmath_diffeq: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| rational Butcher tableaus (five methods), explicit RK on linear systems, exact linear recurrences | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part; every function name has a stub answering `ADV_E_GATE_DIFFEQ` |
| floating point routines (f32, f64, complex float) | blocked | float rung G2f; the stubs answer the gate code |
| generic element types, closures as function slots, async, state machine `$stmac` | blocked | generics G3a, closures, async; function slots are polynomials or tables here |
| implicit and adaptive integrators, symplectic, DAE, PDE, boundary value, Sturm-Liouville | blocked | see the stubs |
