# dl_optimizers_schedules module: interfaces and conventions

Facade `../dl_optimizers_schedules.vtra`, part `core`. Import `$import: $sm::dl_optimizers_schedules;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 6330..6369). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are float64 (level six, `$lang: 6`).

opt_pow_q16, opt_step_lr, opt_multistep_lr, opt_linear_warmup, opt_poly_lr, opt_one_cycle, opt_bias_correction_q16, opt_cos, opt_cosine_lr, opt_sgd_step, opt_adam_step (float64).
