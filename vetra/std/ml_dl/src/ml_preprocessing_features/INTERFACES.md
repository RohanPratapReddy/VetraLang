# ml_preprocessing_features module: interfaces and conventions

Facade `../ml_preprocessing_features.vtra`, part `core`. Import `$import: $sm::ml_preprocessing_features;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9540..9569). Reals are float64 (level six; level eight for the closure form of ml_core) or fixed point Q16 for the older integer forms. Signatures of the float forms are in the header comment of `core.vtra`; every importing unit uses the same level.

mlp_minmax_q16, mlp_label_encode, mlp_onehot, mlp_bin_index, mlp_impute_mean, mlp_hash_bucket, mlp_power_transform (stub).
Float64: MlpScaler, mlp_standard_fit, mlp_robust_fit, mlp_scale_apply, mlp_scale_inverse, mlp_transform, mlp_minmax_f, mlp_percentile, mlp_yeo_johnson, mlp_yeo_johnson_fit, mlp_impute_fill, mlp_impute_apply, mlp_tfidf.
