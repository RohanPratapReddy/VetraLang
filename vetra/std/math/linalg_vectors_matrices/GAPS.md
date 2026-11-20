# linalg_vectors_matrices: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests written: tests/stdlib/math/vmat_rigorous (python oracle vectors, differential cases with fixed seeds, every status code, mutation lines in mutation.table); gated names are checked against the document export list in surface_rigorous.

| Item | Status | Notes |
| :--- | :--- | :--- |
| dot, norms, cross, transpose, matmul (checked and Q32.32), matpow, kron, toeplitz, vandermonde, Bareiss determinant | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part; every function name has a stub answering `ADV_E_GATE_MATRIX_TENSOR` |
| floating point routines (f32, f64, complex float) | blocked | float rung G2f; the stubs answer the gate code |
| generic element types, closures as function slots, async, state machine `$stmac` | blocked | generics G3a, closures, async; function slots are polynomials or tables here |
| sparse formats, BLAS and LAPACK bridge, tiled AMX kernels, matrix functions, norms of float matrices | blocked | see the stubs |
