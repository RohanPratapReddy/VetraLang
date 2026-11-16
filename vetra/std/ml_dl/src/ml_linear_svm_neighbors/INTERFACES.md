# ml_linear_svm_neighbors module: interfaces and conventions

Facade `../ml_linear_svm_neighbors.vtra`, part `core`. Import `$import: $sm::ml_linear_svm_neighbors;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9690..9699). Reals are float64 (level six; level eight for the closure form of ml_core) or fixed point Q16 for the older integer forms. Signatures of the float forms are in the header comment of `core.vtra`; every importing unit uses the same level.

mll_ols_fit, mll_predict_q16, mll_sign, mll_perceptron_step, mll_knn_nearest, mll_fit_float (stub).
Float64: mll_gauss, mll_ridge_fit, mll_enet_fit, mll_predict_f, mll_logistic_fit, mll_logistic_proba, mll_svm_fit, mll_svm_decision, mll_knn_classify, mll_knn_regress, mll_gnb_fit, mll_gnb_predict, mll_lda_fit, mll_lda_predict.
