# electrodynamics: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 electrostatics, magnetostatics, Lorentz and Maxwell solvers | blocked | floats |
| 2 multipoles, waveguides, antennas, plasma MHD | blocked | floats, special functions |
| 3 FDTD pipeline, tier bindings, state machine | subset | lattice indexing, periodic neighbor, Courant check, points per wavelength; field updates blocked (float gate), `edy_fdtd_step` stub; directives blocked |
| 5 errors | subset | band constants |
| 6 normative formulas | blocked | floats |
