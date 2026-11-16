# ml_core module: interfaces and conventions

Facade `../ml_core.vtra`, part `core`. Import `$import: $sm::ml_core;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9600..9619). Reals are float64 (level six; level eight for the closure form of ml_core) or fixed point Q16 for the older integer forms. Signatures of the float forms are in the header comment of `core.vtra`; every importing unit uses the same level.

mlc_check_xy, mlc_unique_sorted, mlc_is_multiclass, mlc_init, mlc_fit_done, mlc_predict_check, mlc_cross_val (stub).
Float64 and closure forms: mlc_cross_val_fn (closure over folds), mlc_mean, mlc_variance, mlc_check_xy_f.
