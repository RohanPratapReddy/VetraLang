# signals: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests written: tests/stdlib/math/sig_rigorous (python oracle vectors, differential cases with fixed seeds, every status code, mutation lines in mutation.table); gated names are checked against the document export list in surface_rigorous.

| Item | Status | Notes |
| :--- | :--- | :--- |
| integer FIR and IIR, moving average, correlation, decimate, upsample, peaks, windows and Goertzel in Q32.32 | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part; every function name has a stub answering `ADV_E_GATE` |
| floating point routines (f32, f64, complex float) | blocked | float rung G2f; the stubs answer the gate code |
| generic element types, closures as function slots, async, state machine `$stmac` | blocked | generics G3a, closures, async; function slots are polynomials or tables here |
| filter design, spectral estimation, resampling on floats, streaming pipelines | blocked | see the stubs |
