# ml_trees_ensembles module: interfaces and conventions

Facade `../ml_trees_ensembles.vtra`, part `core`. Import `$import: $sm::ml_trees_ensembles;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9620..9639). Reals are float64 (level six; level eight for the closure form of ml_core) or fixed point Q16 for the older integer forms. Signatures of the float forms are in the header comment of `core.vtra`; every importing unit uses the same level.

mlt_gini_q16, mlt_gini_pair, mlt_best_split, mlt_predict, mlt_vote, mlt_fit_forest (stub).
Float64: mlt_gini_f, mlt_entropy, mlt_tree_fit, mlt_predict_f, mlt_forest_fit, mlt_forest_predict, mlt_gbm_fit, mlt_gbm_predict.
