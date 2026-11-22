# linalg_vectors_matrices: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests written: tests/stdlib/math/vmat_rigorous (python oracle vectors, differential cases with fixed seeds, every status code, mutation lines in mutation.table); gated names are checked against the document export list in surface_rigorous.

| Item | Status | Notes |
| :--- | :--- | :--- |
| dot, norms, cross, transpose, matmul (checked and Q32.32), matpow, kron, toeplitz, vandermonde, Bareiss determinant | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part; the count is derived from the name table; the functions of kind 1 are defined by the sibling parts and the float module `linalg_float/vectors_matrices` |
| floating point routines (f32, f64, complex float) | blocked | float64 forms of the pipelines live in `linalg_float/vectors_matrices` (level six); f32 and complex float remain blocked (no float32 or complex arithmetic in the std profile) |
| generic element types, closures as function slots, async, state machine `$stmac` | blocked | generics G3a, closures, async; function slots are polynomials or tables here |
| tiled matrix product on float64 (32 by 32 by 32 tiles) | done | `linalg_float/vectors_matrices/gemm.vtra`: `vmat_execute_tiled_gemm_pipeline` |
| BLAS and LAPACK routine name resolution (`get_blas_funcs`, `get_lapack_funcs`) | done | `routines.vtra`: symbolic names by dtype with the real or complex family restriction; no raw routine pointers (no function pointer table of external routines) |
| sparse formats, tiled AMX kernels, matrix functions, norms of float matrices | blocked | not built |
