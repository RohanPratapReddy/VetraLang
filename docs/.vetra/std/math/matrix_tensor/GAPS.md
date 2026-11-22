# matrix_tensor: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests written: tests/stdlib/math/surface_rigorous (python oracle vectors, differential cases with fixed seeds, every status code, mutation lines in mutation.table); gated names are checked against the document export list in surface_rigorous.

| Item | Status | Notes |
| :--- | :--- | :--- |
| the member table of the umbrella package | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part; every function name has a stub answering `ADV_E_GATE_MATRIX_TENSOR` |
| floating point routines (f32, f64, complex float) | blocked | float rung G2f; the stubs answer the gate code |
| generic element types, closures as function slots, async, state machine `$stmac` | blocked | generics G3a, closures, async; function slots are polynomials or tables here |
| dtype promotion (`torch_promote_types`), shape broadcasting, scoped error state, pipeline machine transition function | done | `package.vtra`; UInt64 with a signed integer has no promoted type (MTEN_E_DTYPE): the behaviour of the reference for that pair was not verifiable |
| mixed precision product with compensated accumulation | done | `linalg_float/matrix_tensor/dispatch.vtra` |
| the `$stmac` declaration itself and float pipelines beyond the product | blocked | directives |
