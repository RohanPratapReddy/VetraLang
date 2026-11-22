# linalg_polynomials: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests written: tests/stdlib/math/poly_rigorous (python oracle vectors, differential cases with fixed seeds, every status code, mutation lines in mutation.table); gated names are checked against the document export list in surface_rigorous.

| Item | Status | Notes |
| :--- | :--- | :--- |
| integer polynomial arithmetic, composition, monic division, gcd mod p, resultant, Chebyshev, Hermite, Laguerre families | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part; the count is derived from the name table; the functions of kind 1 are defined by the sibling parts and the float module `linalg_float/polynomials` |
| floating point routines (f32, f64, complex float) | blocked | float64 forms of the pipelines live in `linalg_float/polynomials` (level six); f32 and complex float remain blocked (no float32 or complex arithmetic in the std profile) |
| generic element types, closures as function slots, async, state machine `$stmac` | blocked | generics G3a, closures, async; function slots are polynomials or tables here |
| Groebner bases (Buchberger, grevlex, over GF(p), p prime below 2^31) | done | `groebner.vtra`: `poly_execute_groebner_buchberger_pipeline`; coefficients over the rationals or float64 (tolerance zero test of the document) are not built |
| Sturm sequences, Pade, float roots, numpy.polynomial classes, factorisation over Z | blocked | not built |
