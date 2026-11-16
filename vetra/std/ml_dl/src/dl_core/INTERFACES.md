# dl_core module: interfaces and conventions

Facade `../dl_core.vtra`, part `core`. Import `$import: $sm::dl_core;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 6001..6099). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

dlc_numel, dlc_strides, dlc_ravel, dlc_broadcast, dlc_dtype_size, dlc_dtype_is_float, dlc_grad_exclusive, dlc_backward (stub).
