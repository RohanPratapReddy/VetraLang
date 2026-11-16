# ml_core module: interfaces and conventions

Facade `../ml_core.vtra`, part `core`. Import `$import: $sm::ml_core;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9600..9619). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

mlc_check_xy, mlc_unique_sorted, mlc_is_multiclass, mlc_init, mlc_fit_done, mlc_predict_check, mlc_cross_val (stub).
