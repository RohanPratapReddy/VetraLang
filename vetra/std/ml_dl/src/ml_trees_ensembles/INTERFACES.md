# ml_trees_ensembles module: interfaces and conventions

Facade `../ml_trees_ensembles.vtra`, part `core`. Import `$import: $sm::ml_trees_ensembles;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9620..9639). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

mlt_gini_q16, mlt_gini_pair, mlt_best_split, mlt_predict, mlt_vote, mlt_fit_forest (stub).
