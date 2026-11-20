# quantum: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 postulates, uncertainty, Schrodinger, approximations | subset | oscillator, box and hydrogen level tables in integers; solvers blocked (floats) |
| 2 relativistic QM, Dirac, QED, qubits, VQE | subset | real amplitude X, Z, H, CNOT gates, probabilities, measurement; complex amplitudes, rotations, VQE blocked (complex floats) |
| 3 Lindblad, fermionic many body, Kerr | blocked | floats, `qtm_lindblad` stub |
| 4 Liouville pipeline, state machine | blocked | directives |
| 6, 7 exports, formulas | blocked | floats |
