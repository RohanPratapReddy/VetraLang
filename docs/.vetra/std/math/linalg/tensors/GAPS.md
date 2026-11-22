# linalg_tensors: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests written: tests/stdlib/math/ten_rigorous (python oracle vectors, differential cases with fixed seeds, every status code, mutation lines in mutation.table); gated names are checked against the document export list in surface_rigorous.

| Item | Status | Notes |
| :--- | :--- | :--- |
| shape model: numel, strides, broadcast, ravel, unravel, permute, axis sum, transpose, tensordot as matmul | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part; the count is derived from the name table; the functions of kind 1 are defined by the sibling parts and the float module `linalg_float/tensors` |
| floating point routines (f32, f64, complex float) | blocked | float64 forms of the pipelines live in `linalg_float/tensors` (level six); f32 and complex float remain blocked (no float32 or complex arithmetic in the std profile) |
| generic element types, closures as function slots, async, state machine `$stmac` | blocked | generics G3a, closures, async; function slots are polynomials or tables here |
| einsum over float64 (up to four operands, rank at most eight, no ellipsis, size one broadcasting, diagonals, summed labels, implicit output) | done | `linalg_float/tensors/einsum.vtra`: `ten_execute_einsum_contraction_pipeline`; the contraction cost is the product of all label extents (no contraction path optimiser) |
| einsum ellipsis, tensor decompositions (CP, Tucker, TT), t-product | blocked | not built |
