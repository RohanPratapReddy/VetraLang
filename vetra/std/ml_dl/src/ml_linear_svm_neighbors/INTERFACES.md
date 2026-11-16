# ml_linear_svm_neighbors module: interfaces and conventions

Facade `../ml_linear_svm_neighbors.vtra`, part `core`. Import `$import: $sm::ml_linear_svm_neighbors;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9690..9699). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

mll_ols_fit, mll_predict_q16, mll_sign, mll_perceptron_step, mll_knn_nearest, mll_fit_float (stub).
