# dl_layers_functional module: interfaces and conventions

Facade `../dl_layers_functional.vtra`, part `core`. Import `$import: $sm::dl_layers_functional;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 6270..6329). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are float64 (level six, `$lang: 6`).

lay_linear_params, lay_conv_params, lay_conv_out, lay_same_pad, lay_relu_q16, lay_relu6_q16, lay_hard_sigmoid_q16, lay_dropout_keep, lay_exp, lay_log, lay_sigmoid, lay_tanh, lay_relu, lay_leaky_relu, lay_softplus, lay_softmax, lay_mse, lay_mae, lay_bce, lay_cross_entropy (float64).
