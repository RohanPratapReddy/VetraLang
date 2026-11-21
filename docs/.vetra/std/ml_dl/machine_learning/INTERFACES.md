# machine_learning: interfaces

## preprocessing and features (parts `preprocessing_features`)

Import `$import: $sm::machine_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 9540..9569). Reals are float64 (level six; level eight for the closure form of ml_core) or fixed point Q16 for the older integer forms. Signatures of the float forms are in the header comment of `core.vtra`; every importing unit uses the same level.

mlp_minmax_q16, mlp_label_encode, mlp_onehot, mlp_bin_index, mlp_impute_mean, mlp_hash_bucket, mlp_power_transform (stub).
Float64: MlpScaler, mlp_standard_fit, mlp_robust_fit, mlp_scale_apply, mlp_scale_inverse, mlp_transform, mlp_minmax_f, mlp_percentile, mlp_yeo_johnson, mlp_yeo_johnson_fit, mlp_impute_fill, mlp_impute_apply, mlp_tfidf.

## linear models, support vector machines, neighbors (parts `linear_support_vector_neighbors`)

Import `$import: $sm::machine_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 9690..9699). Reals are float64 (level six; level eight for the closure form of ml_core) or fixed point Q16 for the older integer forms. Signatures of the float forms are in the header comment of `core.vtra`; every importing unit uses the same level.

mll_ols_fit, mll_predict_q16, mll_sign, mll_perceptron_step, mll_knn_nearest, mll_fit_float (stub).
Float64: mll_gauss, mll_ridge_fit, mll_enet_fit, mll_predict_f, mll_logistic_fit, mll_logistic_proba, mll_svm_fit, mll_svm_decision, mll_knn_classify, mll_knn_regress, mll_gnb_fit, mll_gnb_predict, mll_lda_fit, mll_lda_predict.

## trees and ensembles (parts `trees_ensembles`)

Import `$import: $sm::machine_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 9620..9639). Reals are float64 (level six; level eight for the closure form of ml_core) or fixed point Q16 for the older integer forms. Signatures of the float forms are in the header comment of `core.vtra`; every importing unit uses the same level.

mlt_gini_q16, mlt_gini_pair, mlt_best_split, mlt_predict, mlt_vote, mlt_fit_forest (stub).
Float64: mlt_gini_f, mlt_entropy, mlt_tree_fit, mlt_predict_f, mlt_forest_fit, mlt_forest_predict, mlt_gbm_fit, mlt_gbm_predict.

## unsupervised and manifold (parts `unsupervised_manifold`)

Import `$import: $sm::machine_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 9570..9599). Reals are float64 (level six; level eight for the closure form of ml_core) or fixed point Q16 for the older integer forms. Signatures of the float forms are in the header comment of `core.vtra`; every importing unit uses the same level.

mlu_abs_diff, mlu_assign, mlu_update, mlu_kmeans_init, mlu_kmeans, mlu_pca_fit (stub).
Float64: mlu_kmeans_f, mlu_pca_fit_f, mlu_pca_transform, mlu_dbscan, mlu_gmm_fit, mlu_gmm_predict.

## evaluation, pipelines, datasets (parts `evaluation_pipelines_datasets`)

Import `$import: $sm::machine_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 9660..9669). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are float64 (level six, `$lang: 6`).

mev_confusion, mev_accuracy/precision/recall/f1_q16, mev_kfold_bounds, mev_split_sizes, mev_ln, mev_log_loss, mev_mse, mev_mae, mev_r2, mev_auc (float64).
