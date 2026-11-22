# signals: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests written: tests/stdlib/math/sig_rigorous (python oracle vectors, differential cases with fixed seeds, every status code, mutation lines in mutation.table); gated names are checked against the document export list in surface_rigorous.

| Item | Status | Notes |
| :--- | :--- | :--- |
| integer FIR and IIR, moving average, correlation, decimate, upsample, peaks, windows and Goertzel in Q32.32 | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part (`*_surface_name`, `*_surface_kind`, counts checked by `surface_counts_cases`); the functions are declared in the module family, the float64 routines and solvers in the level six parts; no stub answers remain in the surface part |
| floating point routines | done for float64 | level six parts (advanced_math/float, numerics/float); float32 and a complex float value type are not built here (float64 only; complex values travel as separate re, im float64 parts) |
| generic element types, closures as function slots, async twins | blocked | generics, closures, async (docs/std/language-feature-requests.md); function slots are expression text, polynomials or tables here |
| state machines `$stmac` | done as functions | the machine directive `$stmac` is not available in the compiler this library builds with: each machine is a pure transition function `<prefix>_fsm(state, event, guards)` (or `(state, guards)` where the document has no events) plus a state name function, tested against the transition list of the document |
| DSP pipeline machine | done | `sig_signal_acquisition_dsp_pipeline_fsm` (transition function) |
| filter design, spectral estimation, resampling on floats, streaming pipelines | not built | no function exists; the document rows stay open |
