# ml_unsupervised_manifold module: interfaces and conventions

Facade `../ml_unsupervised_manifold.vtra`, part `core`. Import `$import: $sm::ml_unsupervised_manifold;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9570..9599). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

mlu_abs_diff, mlu_assign, mlu_update, mlu_kmeans_init, mlu_kmeans, mlu_pca_fit (stub).
