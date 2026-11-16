# optics: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 lenses, mirrors, ABCD, aberrations | subset | thin lens image distance and magnification, ABCD product, lens and free space matrices in Q16; lensmaker, aberration series blocked (float gate) |
| 2 Fresnel, polarization, diffraction | subset | normal incidence reflectance; angle dependent forms (Snell, `opx_snell` stub), Jones calculus, diffraction blocked (trig, complex floats) |
| 3 Gaussian beams, thin films, nonlinear, Zernike | blocked | floats |
| 4 coherent pipeline, state machine | blocked | directives |
| 6 fiber, nonlinear extensions, 7 errors | subset | band constants |
