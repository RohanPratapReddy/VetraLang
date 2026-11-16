# ml_trees_ensembles: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 decision trees, export | subset | Gini, one feature best split, flat table prediction; entropy and regression criteria blocked (log, floats); tree text export blocked |
| 2 forests, boosting, HistGBDT, voting, stacking, isolation | subset | majority vote; training blocked (floats, closures), `mlt_fit_forest` stub |
| 3 meta estimators, MLP, RBM | blocked | floats |
| 4 importances, TreeSHAP | blocked | floats |
| 5 state machine, ML to DL bridge | blocked | directives |
