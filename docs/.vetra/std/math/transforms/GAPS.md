# transforms: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| radix 2 FFT, DFT, DCT-II, power spectrum, fftshift in Q32.32 (exact modular forms are in advmath_discrete_transforms) | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| transform engine pipeline machine | done | `tr_transform_engine_pipeline_fsm` (transition function over guard bits) |
| fast Hankel transform, residuez | done | numerics/float/transform (`tr_fht`, `tr_ifht`, `tr_fhtoffset`, `tr_residuez`, `tr_cloggamma`); float FFT, STFT, wavelets are there too (see numerics_float); Laplace, Z, Hankel and Mellin pair rules are `acat_*_rule` (advanced_math/float/rules) |
| symbolic Laplace and Z solvers, float FFT plans objects | not built | no function exists; the document rows stay open |
