# transforms: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| radix 2 FFT, DFT, DCT-II, power spectrum, fftshift in Q32.32 (exact modular forms are in advmath_discrete_transforms) | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part; every function name has a stub answering `ADV_E_GATE` |
| floating point routines (f32, f64, complex float) | blocked | float rung G2f; the stubs answer the gate code |
| generic element types, closures as function slots, async, state machine `$stmac` | blocked | generics G3a, closures, async; function slots are polynomials or tables here |
| Laplace, Z (symbolic), Hankel, Mellin, wavelets, STFT, float FFT plans | blocked | see the stubs |
