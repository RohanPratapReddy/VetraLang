# science: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 manifest, registration | blocked | `$pkg` directive |
| 2 constants | subset | the five exact SI constants as mantissa and decimal exponent; measured CODATA constants with uncertainty blocked (float gate) |
| 2 units, dimensional analysis | subset | seven exponent dimension algebra; unit conversion factors and symbolic units blocked (floats, strings) |
| 3, 6 multiphysics state machine | blocked | directives; `scc_solve_multiphysics` stub |
| 5 Buckingham Pi, GUM uncertainty | subset | quadrature combination in integers; Monte Carlo and correlated forms blocked (floats) |
| 4, 7 examples, addendum | blocked | floats |
