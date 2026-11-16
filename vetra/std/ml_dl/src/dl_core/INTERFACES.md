# dl_core module: interfaces and conventions

Facade `../dl_core.vtra`, parts `core` and `floatops`. Import `$import: $sm::dl_core;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 6001..6099). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

dlc_numel, dlc_strides, dlc_ravel, dlc_broadcast, dlc_dtype_size, dlc_dtype_is_float, dlc_grad_exclusive, dlc_backward (stub).

Float part `floatops` (language level 6): bit casts, small float codes (f16 bf16 fp8), elementwise and broadcast ops, matmul, reductions, series sin and cos (see the header of floatops.vtra). dlc_backward stays a stub.
