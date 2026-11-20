# thermodynamics: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 equations of state, potentials, cycles | subset | ideal gas pressure, Carnot efficiency, heat, equilibrium; van der Waals and cubic EOS, cycle solvers blocked (float gate) |
| 2 statistical mechanics | blocked | exp and log need floats |
| 3 IAPWS-IF97, psychrometrics, combustion | blocked | tables and floats, `thm_steam_table` stub |
| 4 cycle pipeline, state machine | blocked | directives |
| 6, 7 steam tables, mixtures, flash, NASA polynomials | blocked | floats |
| 8 heat transfer, exchangers, radiation | subset | Stefan-Boltzmann emissive power in integers; correlations blocked |
| 9 error model | subset | band constants |
