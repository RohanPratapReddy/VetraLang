# ml_unsupervised_manifold module: interfaces and conventions

Facade `../ml_unsupervised_manifold.vtra`, part `core`. Import `$import: $sm::ml_unsupervised_manifold;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9570..9599). Reals are float64 (level six; level eight for the closure form of ml_core) or fixed point Q16 for the older integer forms. Signatures of the float forms are in the header comment of `core.vtra`; every importing unit uses the same level.

mlu_abs_diff, mlu_assign, mlu_update, mlu_kmeans_init, mlu_kmeans, mlu_pca_fit (stub).
Float64: mlu_kmeans_f, mlu_pca_fit_f, mlu_pca_transform, mlu_dbscan, mlu_gmm_fit, mlu_gmm_predict.
