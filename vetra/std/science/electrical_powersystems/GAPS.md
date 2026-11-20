# electrical_powersystems: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 circuits, phasors, multi wire | subset | series and parallel, divider, line to wye factor, complex product and Fortescue operator in Q16; polar phasors and transforms blocked (trig, float gate) |
| 2 transformers, motors, generators | blocked | floats |
| 3, 4, 5 load flow, faults, protection, Newton-Raphson, LTI control | blocked | floats and linear algebra; `ele_newton_raphson` stub |
| 5 state machine | blocked | directive |
| 7, 8, 9, 10 conventions and formulas | subset | per unit, power factor, apparent power |
| 11 error model | subset | band constants |
