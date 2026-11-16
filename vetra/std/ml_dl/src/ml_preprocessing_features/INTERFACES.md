# ml_preprocessing_features module: interfaces and conventions

Facade `../ml_preprocessing_features.vtra`, part `core`. Import `$import: $sm::ml_preprocessing_features;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9540..9569). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

mlp_minmax_q16, mlp_label_encode, mlp_onehot, mlp_bin_index, mlp_impute_mean, mlp_hash_bucket, mlp_power_transform (stub).
