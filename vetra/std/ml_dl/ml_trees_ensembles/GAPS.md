# ml_trees_ensembles: status of the document

Rigorous tests still to write: known answer tables against the reference libraries (the smoke cases check an independent host oracle of the same algorithm), edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 decision trees, export | subset | Gini, entropy and squared error trees on many features (best split, midpoint thresholds, depth and leaf size limits), float table prediction, integer one feature split kept; cost complexity pruning, tree text export blocked |
| 2 forests, boosting, HistGBDT, voting, stacking, isolation | subset | bootstrap forests (all features per split, LCG), squared error gradient boosting; boosting classifiers, histogram boosting, voting, stacking, isolation blocked; `mlt_fit_forest` no argument stub kept |
| 3 meta estimators, MLP, RBM | blocked | needs the other modules as generic estimators |
| 4 importances, TreeSHAP | blocked | not built |
| 5 state machine, ML to DL bridge | blocked | directives |
