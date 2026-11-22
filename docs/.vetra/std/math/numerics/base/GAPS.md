# numerics: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| splitmix, xoshiro, pcg, minstd, mt (engines match the C++ reference outputs), integer distributions, Q32.32 complex numbers, binary64 classification on bit patterns, valarray reductions | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| scalar float64 functions (constants, trig, exp, log, pow, rounding, erf, gamma) | done | moved to numerics_float (level six); no entries of those names remain here |
| float32, complex float types, fenv rounding modes | not built | not built (float64 only); no stub remains |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| PRNG seeding machine | done | `num_prng_entropy_seeding_fsm` (transition function) |
| float distributions, bigint | not built | no function exists; the document rows stay open |
