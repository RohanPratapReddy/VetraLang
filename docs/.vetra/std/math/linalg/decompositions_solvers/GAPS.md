# linalg_decompositions_solvers: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests written: tests/stdlib/math/ldec_rigorous,ldec_fx_rigorous (python oracle vectors, differential cases with fixed seeds, every status code, mutation lines in mutation.table); gated names are checked against the document export list in surface_rigorous.

| Item | Status | Notes |
| :--- | :--- | :--- |
| fraction free solve and rank, inverse mod p, LU, Cholesky, power iteration (Q32.32) | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part; the count is derived from the name table; the functions of kind 1 are defined by the sibling parts and the float module `linalg_float/decompositions_solvers` |
| floating point routines (f32, f64, complex float) | blocked | float64 forms of the pipelines live in `linalg_float/decompositions_solvers` (level six); f32 and complex float remain blocked (no float32 or complex arithmetic in the std profile) |
| generic element types, closures as function slots, async, state machine `$stmac` | blocked | generics G3a, closures, async; function slots are polynomials or tables here |
| iterative Krylov solve (Jacobi preconditioned restarted GMRES) and symmetric eigen decomposition (cyclic Jacobi) on float64 | done | `linalg_float/decompositions_solvers` (krylov, eigen); tests tests/stdlib/math/linalg_float/decompositions_solvers |
| QR, SVD, Schur, least squares, ILUT and AMG preconditioners, sparse formats | blocked | not built: only the dense Jacobi preconditioned pipeline and the Jacobi eigen solver exist |
