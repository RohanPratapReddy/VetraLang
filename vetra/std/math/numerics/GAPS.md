# numerics: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| splitmix, xoshiro, pcg, minstd, mt (engines match the C++ reference outputs), integer distributions, Q32.32 complex numbers, binary64 classification on bit patterns, valarray reductions | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part; every function name has a stub answering `ADV_E_GATE_NUMERICS` |
| scalar float64 functions (constants, trig, exp, log, pow, rounding, erf, gamma) | done | moved to numerics_float (level six); stubs of those names removed here |
| float32, complex float, fenv, payload and special functions | blocked | remaining stubs answer the gate code |
| generic element types, closures as function slots, async, state machine `$stmac` | blocked | generics G3a, closures, async; function slots are polynomials or tables here |
| special functions, float distributions, float complex, fenv rounding modes, bigint | blocked | see the stubs |
