# ML PACKAGE MEMBER: PIPELINES, COLUMN TRANSFORMER, CROSS-VALIDATION, METRICS, CALIBRATION, INSPECTION & DATASETS ($std::ml::pipeline, compose, model_selection, metrics, calibration, inspection, frozen, datasets)

- **NOTE**: Member #6 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-ml-library.md`](std-ml-library.md), `$default` scope). Coordinates leak-free estimator pipelines via [`SklearnDataFrameBridge`](../db/std-dataframe-library.md), all 15 CV splitters & parallel hyperparameter searches via `$pl`, complete metrics backed by [`ClusteringEvalMetrics`](../math/std-advmath-combinatorics-prob-library.md) & [`PairwiseKernelOps`](../math/std-advmath-geometry-fields-library.md), calibration, model inspection, and datasets.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. PIPELINES, COMPOSITE TRANSFORMERS & FROZEN ESTIMATORS (`$std::ml::pipeline`, `compose`, `frozen`)

```vetra
$struct: PipelineStepNode { $var: step_name: String; $var: is_fitted: bool; }
$struct: CandidateBracketNode { $var: candidate_idx: usize; $var: mean_score: float64; $var: n_resources: usize; }

$cls: "Pipeline" {
    $field: $graph[PipelineStepNode] step_dag_;
    $field: $list[(String, BaseEstimator)] steps;
    $field: $dict[String, BaseEstimator] named_steps;
    $mtd: "new"(&$list[(String, BaseEstimator)] steps) -> Pipeline;
    $mtd: "fit"($self_mut, &Mat[float64] X, Option[&$arr[float64]] y <- None) -> Pipeline;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "score"($self_ref, &Mat[float64] X, &$arr[float64] y) -> float64;
}

$cls: "FeatureUnion" {
    $field: $list[(String, TransformerMixin)] transformer_list;
    $mtd: "new"(&$list[(String, TransformerMixin)] transformer_list, Option[$dict[String, float64]] transformer_weights <- None) -> FeatureUnion;
    $mtd: "fit"($self_mut, &Mat[float64] X, Option[&$arr[float64]] y <- None) -> FeatureUnion;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "ColumnTransformer" {
    $field: $graph[PipelineStepNode] route_dag_;
    $field: $list[(String, TransformerMixin, $list[String])] transformers;
    $mtd: "new"(&$list[(String, TransformerMixin, $list[String])] transformers, str remainder <- "drop", bool verbose_feature_names_out <- true) -> ColumnTransformer;
    $mtd: "fit"($self_mut, &DataFrame X, Option[&$arr[float64]] y <- None) -> ColumnTransformer;
    $mtd: "transform"($self_ref, &DataFrame X) -> Mat[float64];
    $mtd: "get_feature_names_out"($self_ref) -> $list[String];
}

$cls: "TransformedTargetRegressor" {
    $mtd: "new"[E: RegressorMixin, T: TransformerMixin](E regressor, T transformer) -> TransformedTargetRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> TransformedTargetRegressor;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64];
}

$cls: "FrozenEstimator" { # Prevents re-fitting when wrapped inside CalibratedClassifierCV, StackingClassifier, or $ppl $ml_lane
    $field: BaseEstimator estimator;
    $mtd: "new"[E: BaseEstimator](E estimator) -> FrozenEstimator;
    $mtd: "fit"($self_mut, &Mat[float64] X, Option[&$arr[float64]] y <- None) -> FrozenEstimator;
}

# Collision-Free Hybrid ML + DL Pipeline & $static Freeze Adapter for $ppl Containers
$cls: "FreezePipelineForPpl" {
    $mtd: "freeze"(const &Pipeline ml_pipe, str namespace_prefix <- "ml::") -> Result[$static Pipeline, MlError];
    $mtd: "freeze_column_transformer"(const &ColumnTransformer ct, str namespace_prefix <- "ml::") -> Result[$static ColumnTransformer, MlError];
    $mtd: "freeze_feature_union"(const &FeatureUnion fu, str namespace_prefix <- "ml::") -> Result[$static FeatureUnion, MlError];
}

$cls: "HybridMlDlPipeline" {
    $field: Option[$static Pipeline] ml_pre_steps;   # Disjoint "ml::*" frozen $static preprocessing / classical ML lane
    $field: Any dl_backbone;                          # Disjoint "dl::*" $param/$preg differentiable backbone ($std::dl::Module / $ppl)
    $field: Option[$static BaseEstimator] ml_post_head;
    $field: str bridge_policy;                        # "StraightThrough" | "FeatureConditionerStopGrad"
    $mtd: "new"(Option[$static Pipeline] ml_pre_steps, Any dl_backbone, Option[$static BaseEstimator] ml_post_head <- None, str bridge_policy <- "FeatureConditionerStopGrad") -> Result[HybridMlDlPipeline, MlError];
    $mtd: "validate_non_overlapping_lanes"($self_ref) -> Result[void, MlError]; # Ensures zero key/scheduler overlap between $pl ML & $ppl DL
}

$fn: "make_pipeline"(&$list[BaseEstimator] steps) -> Pipeline;
$fn: "make_union"(&$list[TransformerMixin] transformers) -> FeatureUnion;
$fn: "make_column_transformer"(&$list[(String, TransformerMixin, $list[String])] specs, str remainder <- "drop") -> ColumnTransformer;
```

---

# 2. MODEL SELECTION, ALL 15 CV SPLITTERS & HYPERPARAMETER SEARCH (`$std::ml::model_selection`)

```vetra
$trait: BaseCrossValidator {
    $fn:"split"(&self, &Mat[float64] X, Option[&$arr[i64]] y <- None, Option[&$arr[i64]] groups <- None) -> $list[($arr[usize] train_idx, $arr[usize] test_idx)];
    $fn:"get_n_splits"(&self) -> u32;
}

$cls: "KFold"                 { $mtd: "new"(u32 n_splits <- 5u, bool shuffle <- false, Option[u64] random_state <- None) -> KFold; }
$cls: "StratifiedKFold"       { $mtd: "new"(u32 n_splits <- 5u, bool shuffle <- false, Option[u64] random_state <- None) -> StratifiedKFold; }
$cls: "GroupKFold"            { $mtd: "new"(u32 n_splits <- 5u) -> GroupKFold; }
$cls: "StratifiedGroupKFold"  { $mtd: "new"(u32 n_splits <- 5u, bool shuffle <- false) -> StratifiedGroupKFold; }
$cls: "RepeatedKFold"         { $mtd: "new"(u32 n_splits <- 5u, u32 n_repeats <- 10u) -> RepeatedKFold; }
$cls: "RepeatedStratifiedKFold"{ $mtd: "new"(u32 n_splits <- 5u, u32 n_repeats <- 10u) -> RepeatedStratifiedKFold; }
$cls: "ShuffleSplit"          { $mtd: "new"(u32 n_splits <- 10u, float64 test_size <- 0.1) -> ShuffleSplit; }
$cls: "StratifiedShuffleSplit"{ $mtd: "new"(u32 n_splits <- 10u, float64 test_size <- 0.1) -> StratifiedShuffleSplit; }
$cls: "GroupShuffleSplit"     { $mtd: "new"(u32 n_splits <- 5u, float64 test_size <- 0.2) -> GroupShuffleSplit; }
$cls: "TimeSeriesSplit"       { $mtd: "new"(u32 n_splits <- 5u, Option[usize] max_train_size <- None, usize gap <- 0u) -> TimeSeriesSplit; }
$cls: "LeaveOneOut"           { $mtd: "new"() -> LeaveOneOut; }
$cls: "LeavePOut"             { $mtd: "new"(usize p) -> LeavePOut; }
$cls: "LeaveOneGroupOut"      { $mtd: "new"() -> LeaveOneGroupOut; }
$cls: "LeavePGroupsOut"       { $mtd: "new"(usize n_groups) -> LeavePGroupsOut; }
$cls: "PredefinedSplit"       { $mtd: "new"(&$arr[i64] test_fold) -> PredefinedSplit; }

$cls: "ParameterGrid"    { $mtd: "new"(&$dict[String, $list[Any]] param_grid) -> ParameterGrid; }
$cls: "ParameterSampler" { $mtd: "new"(&$dict[String, Any] param_distributions, usize n_iter, Option[u64] random_state <- None) -> ParameterSampler; }

$cls: "GridSearchCV" {
    $field: BaseEstimator best_estimator_; $field: $dict[String, Any] best_params_; $field: float64 best_score_; $field: $dict[String, Any] cv_results_;
    $mtd: "new"[E: BaseEstimator, CV: BaseCrossValidator](E estimator, $dict[String, $list[Any]] param_grid, str scoring <- "accuracy", CV cv) -> GridSearchCV;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[i64]] groups <- None) -> GridSearchCV;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
}

$cls: "RandomizedSearchCV" {
    $field: BaseEstimator best_estimator_; $field: $dict[String, Any] best_params_; $field: float64 best_score_;
    $mtd: "new"[E: BaseEstimator, CV: BaseCrossValidator](E estimator, $dict[String, Any] param_distributions, usize n_iter <- 10u, str scoring <- "accuracy", CV cv) -> RandomizedSearchCV;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> RandomizedSearchCV;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
}

$cls: "HalvingGridSearchCV" { $field: $tree[CandidateBracketNode] bracket_tree_; $field: BaseEstimator best_estimator_; $mtd: "new"[E: BaseEstimator](E estimator, $dict[String, $list[Any]] param_grid, u32 factor <- 3u, u32 cv <- 5u) -> HalvingGridSearchCV; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> HalvingGridSearchCV; }
$cls: "HalvingRandomSearchCV" { $field: $tree[CandidateBracketNode] bracket_tree_; $field: BaseEstimator best_estimator_; $mtd: "new"[E: BaseEstimator](E estimator, $dict[String, Any] param_distributions, u32 factor <- 3u, u32 cv <- 5u) -> HalvingRandomSearchCV; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> HalvingRandomSearchCV; }
$cls: "TunedThresholdClassifierCV" { $field: float64 best_threshold_; $mtd: "new"[E: ClassifierMixin](E estimator, str scoring <- "balanced_accuracy", u32 cv <- 5u) -> TunedThresholdClassifierCV; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> TunedThresholdClassifierCV; }
$cls: "FixedThresholdClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, float64 threshold <- 0.5) -> FixedThresholdClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }

$cls: "ModelSelectionOps" {
    $mtd: "train_test_split"(&Mat[float64] X, &$arr[float64] y, float64 test_size <- 0.25, bool shuffle <- true, Option[&$arr[i64]] stratify <- None, Option[u64] random_state <- None) -> (Mat[float64] X_train, Mat[float64] X_test, $arr[float64] y_train, $arr[float64] y_test);
    $mtd: "cross_val_score"[E: BaseEstimator, CV: BaseCrossValidator](E estimator, &Mat[float64] X, &$arr[float64] y, CV cv, str scoring <- "accuracy") -> $arr[float64];
    $mtd: "cross_validate"[E: BaseEstimator, CV: BaseCrossValidator](E estimator, &Mat[float64] X, &$arr[float64] y, CV cv, &$list[String] scoring <- ["accuracy"]) -> $dict[String, $arr[float64]];
    $mtd: "cross_val_predict"[E: BaseEstimator, CV: BaseCrossValidator](E estimator, &Mat[float64] X, &$arr[float64] y, CV cv, str method <- "predict") -> $arr[float64];
    $mtd: "permutation_test_score"[E: BaseEstimator](E estimator, &Mat[float64] X, &$arr[i64] y, u32 n_permutations <- 100u) -> (float64 score, $arr[float64] perm_scores, float64 pvalue);
    $mtd: "learning_curve"[E: BaseEstimator](E estimator, &Mat[float64] X, &$arr[float64] y, &$arr[float64] train_sizes) -> ($arr[usize] train_sizes_abs, Mat[float64] train_scores, Mat[float64] test_scores);
    $mtd: "validation_curve"[E: BaseEstimator](E estimator, &Mat[float64] X, &$arr[float64] y, str param_name, &$list[Any] param_range) -> (Mat[float64] train_scores, Mat[float64] test_scores);
}
```

---

# 3. METRICS, CALIBRATION, INSPECTION & DATASETS (`$std::ml::metrics`, `calibration`, `inspection`, `datasets`)

```vetra
$cls: "MlMetrics" {
    # Classification & Ranking Scores
    $mtd: "accuracy_score"(&$arr[i64] y_true, &$arr[i64] y_pred, bool normalize <- true) -> float64;
    $mtd: "balanced_accuracy_score"(&$arr[i64] y_true, &$arr[i64] y_pred) -> float64;
    $mtd: "top_k_accuracy_score"(&$arr[i64] y_true, &Mat[float64] y_score, u32 k <- 2u) -> float64;
    $mtd: "precision_score"(&$arr[i64] y_true, &$arr[i64] y_pred, str average <- "binary") -> float64;
    $mtd: "recall_score"(&$arr[i64] y_true, &$arr[i64] y_pred, str average <- "binary") -> float64;
    $mtd: "f1_score"(&$arr[i64] y_true, &$arr[i64] y_pred, str average <- "binary") -> float64;
    $mtd: "fbeta_score"(&$arr[i64] y_true, &$arr[i64] y_pred, float64 beta, str average <- "binary") -> float64;
    $mtd: "precision_recall_fscore_support"(&$arr[i64] y_true, &$arr[i64] y_pred) -> ($arr[float64] p, $arr[float64] r, $arr[float64] f, $arr[usize] sup);
    $mtd: "classification_report"(&$arr[i64] y_true, &$arr[i64] y_pred) -> String;
    $mtd: "confusion_matrix"(&$arr[i64] y_true, &$arr[i64] y_pred) -> Mat[usize];
    $mtd: "multilabel_confusion_matrix"(&Mat[i64] y_true, &Mat[i64] y_pred) -> Tensor[usize];
    $mtd: "roc_auc_score"(&$arr[i64] y_true, &Mat[float64] y_score, str multi_class <- "raise") -> float64;
    $mtd: "roc_curve"(&$arr[i64] y_true, &$arr[float64] y_score) -> ($arr[float64] fpr, $arr[float64] tpr, $arr[float64] thresholds);
    $mtd: "precision_recall_curve"(&$arr[i64] y_true, &$arr[float64] probas_pred) -> ($arr[float64] prec, $arr[float64] rec, $arr[float64] thresholds);
    $mtd: "average_precision_score"(&$arr[i64] y_true, &$arr[float64] y_score) -> float64;
    $mtd: "det_curve"(&$arr[i64] y_true, &$arr[float64] y_score) -> ($arr[float64] fpr, $arr[float64] fnr, $arr[float64] thresholds);
    $mtd: "log_loss"(&$arr[i64] y_true, &Mat[float64] y_pred_proba) -> float64;
    $mtd: "brier_score_loss"(&$arr[i64] y_true, &$arr[float64] y_prob) -> float64;
    $mtd: "hinge_loss"(&$arr[i64] y_true, &Mat[float64] pred_decision) -> float64;
    $mtd: "cohen_kappa_score"(&$arr[i64] y1, &$arr[i64] y2) -> float64;
    $mtd: "matthews_corrcoef"(&$arr[i64] y_true, &$arr[i64] y_pred) -> float64;
    $mtd: "jaccard_score"(&$arr[i64] y_true, &$arr[i64] y_pred, str average <- "binary") -> float64;
    $mtd: "hamming_loss"(&$arr[i64] y_true, &$arr[i64] y_pred) -> float64;
    $mtd: "ndcg_score"(&Mat[float64] y_true, &Mat[float64] y_score, Option[u32] k <- None) -> float64;

    # Regression Scores
    $mtd: "mean_squared_error"(&$arr[float64] y_true, &$arr[float64] y_pred) -> float64;
    $mtd: "root_mean_squared_error"(&$arr[float64] y_true, &$arr[float64] y_pred) -> float64;
    $mtd: "mean_absolute_error"(&$arr[float64] y_true, &$arr[float64] y_pred) -> float64;
    $mtd: "mean_absolute_percentage_error"(&$arr[float64] y_true, &$arr[float64] y_pred) -> float64;
    $mtd: "median_absolute_error"(&$arr[float64] y_true, &$arr[float64] y_pred) -> float64;
    $mtd: "r2_score"(&$arr[float64] y_true, &$arr[float64] y_pred) -> float64;
    $mtd: "explained_variance_score"(&$arr[float64] y_true, &$arr[float64] y_pred) -> float64;
    $mtd: "max_error"(&$arr[float64] y_true, &$arr[float64] y_pred) -> float64;
    $mtd: "mean_squared_log_error"(&$arr[float64] y_true, &$arr[float64] y_pred) -> float64;
    $mtd: "mean_poisson_deviance"(&$arr[float64] y_true, &$arr[float64] y_pred) -> float64;
    $mtd: "mean_tweedie_deviance"(&$arr[float64] y_true, &$arr[float64] y_pred, float64 power <- 0.0) -> float64;
    $mtd: "mean_pinball_loss"(&$arr[float64] y_true, &$arr[float64] y_pred, float64 alpha <- 0.5) -> float64;

    # Scorer Registry & Pairwise Bridges ($std::advmath::ClusteringEvalMetrics & PairwiseKernelOps)
    $mtd: "make_scorer"(Fn[float64(&$arr[float64], &$arr[float64])] score_func, bool greater_is_better <- true, str response_method <- "predict") -> Any;
    $mtd: "get_scorer"(str scoring_name) -> Any;
    $mtd: "pairwise_distances"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, str metric <- "euclidean") -> Mat[float64];
    $mtd: "pairwise_kernels"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, str metric <- "linear") -> Mat[float64];
}

$cls: "ConfusionMatrixDisplay"  { $mtd: "from_estimator"[E: ClassifierMixin](E est, &Mat[float64] X, &$arr[i64] y) -> ConfusionMatrixDisplay; }
$cls: "RocCurveDisplay"         { $mtd: "from_estimator"[E: ClassifierMixin](E est, &Mat[float64] X, &$arr[i64] y) -> RocCurveDisplay; }
$cls: "PrecisionRecallDisplay"  { $mtd: "from_estimator"[E: ClassifierMixin](E est, &Mat[float64] X, &$arr[i64] y) -> PrecisionRecallDisplay; }
$cls: "DetCurveDisplay"         { $mtd: "from_estimator"[E: ClassifierMixin](E est, &Mat[float64] X, &$arr[i64] y) -> DetCurveDisplay; }
$cls: "PredictionErrorDisplay"  { $mtd: "from_estimator"[E: RegressorMixin](E est, &Mat[float64] X, &$arr[float64] y) -> PredictionErrorDisplay; }
$cls: "CalibrationDisplay"      { $mtd: "from_estimator"[E: ClassifierMixin](E est, &Mat[float64] X, &$arr[i64] y, usize n_bins <- 5u) -> CalibrationDisplay; }
$cls: "DecisionBoundaryDisplay" { $mtd: "from_estimator"[E: ClassifierMixin](E est, &Mat[float64] X, usize grid_resolution <- 100u) -> DecisionBoundaryDisplay; }
$cls: "PartialDependenceDisplay"{ $mtd: "from_estimator"[E: BaseEstimator](E est, &Mat[float64] X, &$arr[usize] features) -> PartialDependenceDisplay; }
$cls: "LearningCurveDisplay"    { $mtd: "from_estimator"[E: BaseEstimator](E est, &Mat[float64] X, &$arr[float64] y) -> LearningCurveDisplay; }
$cls: "ValidationCurveDisplay"  { $mtd: "from_estimator"[E: BaseEstimator](E est, &Mat[float64] X, &$arr[float64] y, str param_name, &$arr[float64] param_range) -> ValidationCurveDisplay; }

# Calibration & Inspection ($std::ml::calibration, inspection)
$cls: "CalibratedClassifierCV" {
    $mtd: "new"[E: ClassifierMixin](E estimator, str method <- "sigmoid", u32 cv <- 5u) -> CalibratedClassifierCV;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> CalibratedClassifierCV;
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "InspectionOps" {
    $mtd: "calibration_curve"(&$arr[i64] y_true, &$arr[float64] y_prob, usize n_bins <- 5u, str strategy <- "uniform") -> ($arr[float64] prob_true, $arr[float64] prob_pred);
    $mtd: "permutation_importance"[E: BaseEstimator](E estimator, &Mat[float64] X, &$arr[float64] y, u32 n_repeats <- 5u) -> Bunch;
    $mtd: "partial_dependence"[E: BaseEstimator](E estimator, &Mat[float64] X, &$arr[usize] features, usize grid_resolution <- 100u) -> Bunch;
}

# Built-in & Synthetic Datasets ($std::ml::datasets)
$cls: "SklearnDatasets" {
    $mtd: "get_data_home"(Option[str] data_home <- None) -> str;
    $mtd: "clear_data_home"(Option[str] data_home <- None) -> void;
    $mtd: "load_iris"(bool as_frame <- false) -> Bunch;
    $mtd: "load_digits"(u32 n_class <- 10u, bool as_frame <- false) -> Bunch;
    $mtd: "load_wine"(bool as_frame <- false) -> Bunch;
    $mtd: "load_breast_cancer"(bool as_frame <- false) -> Bunch;
    $mtd: "load_diabetes"(bool as_frame <- false) -> Bunch;
    $mtd: "load_linnerud"(bool as_frame <- false) -> Bunch;
    $mtd: "fetch_california_housing"(bool as_frame <- false) -> Bunch;
    $mtd: "fetch_20newsgroups"(str subset <- "train") -> Bunch;
    $mtd: "fetch_20newsgroups_vectorized"(str subset <- "train", bool as_frame <- false) -> Bunch;
    $mtd: "fetch_lfw_people"(float64 resize <- 0.5, usize min_faces_per_person <- 0u) -> Bunch;
    $mtd: "fetch_lfw_pairs"(str subset <- "train") -> Bunch;
    $mtd: "fetch_olivetti_faces"() -> Bunch;
    $mtd: "fetch_covtype"(bool as_frame <- false) -> Bunch;
    $mtd: "fetch_kddcup99"(Option[str] subset <- None, bool as_frame <- false) -> Bunch;
    $mtd: "fetch_rcv1"(str subset <- "all") -> Bunch;
    $mtd: "fetch_species_distributions"() -> Bunch;
    $mtd: "fetch_openml"(str name_or_id, bool as_frame <- true) -> Bunch;
    $mtd: "make_classification"(usize n_samples <- 100u, usize n_features <- 20u, usize n_informative <- 2u, usize n_classes <- 2u, Option[u64] random_state <- None) -> (Mat[float64] X, $arr[i64] y);
    $mtd: "make_multilabel_classification"(usize n_samples <- 100u, usize n_features <- 20u, usize n_classes <- 5u) -> (Mat[float64] X, Mat[i64] Y);
    $mtd: "make_regression"(usize n_samples <- 100u, usize n_features <- 100u, usize n_informative <- 10u, float64 noise <- 0.0, Option[u64] random_state <- None) -> (Mat[float64] X, $arr[float64] y);
    $mtd: "make_friedman1"(usize n_samples <- 100u, usize n_features <- 10u, float64 noise <- 0.0) -> (Mat[float64] X, $arr[float64] y);
    $mtd: "make_friedman2"(usize n_samples <- 100u, float64 noise <- 0.0) -> (Mat[float64] X, $arr[float64] y);
    $mtd: "make_friedman3"(usize n_samples <- 100u, float64 noise <- 0.0) -> (Mat[float64] X, $arr[float64] y);
    $mtd: "make_blobs"(usize n_samples <- 100u, usize n_features <- 2u, usize centers <- 3u, float64 cluster_std <- 1.0) -> (Mat[float64] X, $arr[i64] y);
    $mtd: "make_moons"(usize n_samples <- 100u, float64 noise <- 0.0) -> (Mat[float64] X, $arr[i64] y);
    $mtd: "make_circles"(usize n_samples <- 100u, float64 noise <- 0.0, float64 factor <- 0.8) -> (Mat[float64] X, $arr[i64] y);
    $mtd: "make_biclusters"((usize, usize) shape, usize n_clusters, float64 noise <- 0.0) -> (Mat[float64] X, Mat[bool] rows, Mat[bool] cols);
    $mtd: "make_checkerboard"((usize, usize) shape, (usize, usize) n_clusters, float64 noise <- 0.0) -> (Mat[float64] X, Mat[bool] rows, Mat[bool] cols);
    $mtd: "make_swiss_roll"(usize n_samples <- 100u, float64 noise <- 0.0) -> (Mat[float64] X, $arr[float64] t);
    $mtd: "make_s_curve"(usize n_samples <- 100u, float64 noise <- 0.0) -> (Mat[float64] X, $arr[float64] t);
    $mtd: "make_spd_matrix"(usize n_dim, Option[u64] random_state <- None) -> Mat[float64];
    $mtd: "make_sparse_spd_matrix"(usize n_dim <- 1u, float64 alpha <- 0.95) -> SparseMat[float64];
    $mtd: "make_low_rank_matrix"(usize n_samples <- 100u, usize n_features <- 100u, usize effective_rank <- 10u) -> Mat[float64];
    $mtd: "make_sparse_coded_signal"(usize n_samples, usize n_components, usize n_features, usize n_nonzero_coefs) -> (Mat[float64] data, Mat[float64] dictionary, Mat[float64] code);
    $mtd: "load_svmlight_file"(str f) -> (SparseMat[float64] X, $arr[float64] y);
    $mtd: "dump_svmlight_file"(&SparseMat[float64] X, &$arr[float64] y, str f) -> void;
}

$struct: $state_cv_splitting   { $var: n_splits: u32; }
$struct: $state_cv_dispatching { $var: pl_workers: u32; }
$struct: $state_cv_scoring     { $var: best_score: float64; }
$struct: $state_cv_refitting   { $var: best_idx: usize; }
$struct: $state_cv_ready       { $var: calibrated: bool; }

$stmac: $CvSearchPipelineFSM {
    $states: [ $state_cv_splitting, $state_cv_dispatching, $state_cv_scoring, $state_cv_refitting, $state_cv_ready ];
    $initial: $state_cv_splitting;
    $transitions: [
        $state_cv_splitting -> $state_cv_dispatching,
        $state_cv_dispatching -> $state_cv_scoring,
        $state_cv_scoring -> $state_cv_refitting,
        $state_cv_refitting -> $state_cv_ready
    ];
}

$export: {
    PipelineStepNode, CandidateBracketNode,
    Pipeline, FeatureUnion, ColumnTransformer, TransformedTargetRegressor, FrozenEstimator,
    FreezePipelineForPpl, HybridMlDlPipeline,
    make_pipeline, make_union, make_column_transformer,
    BaseCrossValidator, KFold, StratifiedKFold, GroupKFold, StratifiedGroupKFold,
    RepeatedKFold, RepeatedStratifiedKFold, ShuffleSplit, StratifiedShuffleSplit, GroupShuffleSplit,
    TimeSeriesSplit, LeaveOneOut, LeavePOut, LeaveOneGroupOut, LeavePGroupsOut, PredefinedSplit,
    ParameterGrid, ParameterSampler, GridSearchCV, RandomizedSearchCV, HalvingGridSearchCV, HalvingRandomSearchCV,
    TunedThresholdClassifierCV, FixedThresholdClassifier, ModelSelectionOps,
    MlMetrics, ConfusionMatrixDisplay, RocCurveDisplay, PrecisionRecallDisplay, DetCurveDisplay, PredictionErrorDisplay,
    CalibrationDisplay, DecisionBoundaryDisplay, PartialDependenceDisplay, LearningCurveDisplay, ValidationCurveDisplay,
    CalibratedClassifierCV, InspectionOps, SklearnDatasets,
    $CvSearchPipelineFSM, $state_cv_splitting, $state_cv_dispatching, $state_cv_scoring, $state_cv_refitting, $state_cv_ready
};
```

---

# 4. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 4.1 Cross-Language Parity Map

| Capability | C / C++ (mlpack / Shark) | Python (scikit-learn) | Rust (`linfa` / `smartcore`) | Java (Weka / Tribuo) | Vetra `$std::ml::pipeline` / `model_selection` / `metrics` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Composite pipelines | custom | `Pipeline`, `ColumnTransformer`, `FeatureUnion` | `linfa::Pipeline` | `Pipeline` (Spark/Tribuo) | `Pipeline`, `ColumnTransformer`, `FeatureUnion`, `FrozenEstimator` |
| CV splitters & search | `KFold` | `KFold`, `StratifiedKFold`, `GridSearchCV`, `HalvingGridSearchCV` | `KFold` | `CrossValidation` | All 15 `BaseCrossValidator` splitters, `GridSearchCV`, `Halving*SearchCV` |
| Classification & regression metrics | `Accuracy`, `MSE` | `sklearn.metrics.*` | `ConfusionMatrix` | `Evaluation` | `MlMetrics` (classification, ranking, regression, deviance) |
| Calibration & inspection | Platt scaling | `CalibratedClassifierCV`, `permutation_importance` | custom | `Calibrator` | `CalibratedClassifierCV`, `InspectionOps` |
| Synthetic & benchmark datasets | `data::Load` | `sklearn.datasets.*` | `linfa-datasets` | `DatasetFactory` | `SklearnDatasets` (`load_*`, `fetch_*`, `make_*`) |

## 4.2 Contract Matrix

| Component | Complexity | Ownership & State | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `Pipeline::fit` / `predict` | Sum of step complexities | Owns `step_dag_` (`$graph[PipelineStepNode]`) | `fit` mutates `&mut self`; `predict`/`transform` concurrent-safe | `MlError` (`E9600` if unfitted) |
| `ColumnTransformer::transform` | `O(sum(transformer_cost))` | Routes column slices via `route_dag_` | Concurrent-safe after `fit` | `MlError` (missing column) |
| `GridSearchCV::fit` | `O(\|grid\| · n_splits · fit_cost)` | Clones unfitted estimator per `(candidate, fold)` via `$pl` | Parallel across folds/candidates on `$tc`; `$mut self` at root | `MlError` |
| `HalvingGridSearchCV::fit` | `O(log_factor(N) · fit_cost)` | Tracks brackets in `$tree[CandidateBracketNode]` | Parallel within each resource rung | `MlError` |
| `MlMetrics::roc_auc_score` | `O(n log n)` | Pure; allocates sorted score buffer | Thread-safe | `MlError` (single-class `y_true`) |
| `InspectionOps::permutation_importance` | `O(n_repeats · d · predict_cost)` | Pure over `&estimator` | Parallel across features/repeats | `MlError` |

## 4.3 Edge Cases & Leakage Invariants

1. **Leak-free preprocessing in CV**: always wrap `StandardScaler` / `SimpleImputer` / `TargetEncoder` inside `Pipeline` before passing to `cross_val_score` or `GridSearchCV`; fitting a scaler on full `X` before splitting leaks test statistics.
2. **`TimeSeriesSplit` ordering**: never set `shuffle: true` with temporal data; `gap > 0` skips `gap` samples between train end and test start to prevent autocorrelation leakage.
3. **`StratifiedKFold` minimum class count**: `n_splits` cannot exceed the smallest class count in `y`; otherwise construction/split fails with `MlError`.
4. **`roc_auc_score` on single-class fold**: if a CV fold contains only one class in `y_true`, `roc_auc_score` is undefined and raises `MlError`; use `StratifiedKFold` for imbalanced binary targets.
5. **`FrozenEstimator` & `FreezePipelineForPpl`**: wrapping a fitted `Pipeline` in `FreezePipelineForPpl::freeze` coerces it to `$static` with `"ml::"` lane prefix so `$ppl` hybrid DL+ML models never accidentally mutate or differentiate through classical steps.

## 4.4 Worked Example — Leak-Free `Pipeline` + `StratifiedKFold` + `GridSearchCV` + `MlMetrics`

```vetra
$import: { $std::ml; }

$fn: tune_and_evaluate() -> Result[float64, MlError] {
    $var: (Mat[float64] X, $arr[i64] y) <- SklearnDatasets::make_classification(500u, 20u, 8u, 2u, Some(42u));
    $var: (Mat[float64] X_tr, Mat[float64] X_te, $arr[i64] y_tr, $arr[i64] y_te) <-
        ModelSelectionOps::train_test_split(&X, &y, 0.25, true, Some(&y), Some(42u));

    $var: Pipeline pipe <- make_pipeline([StandardScaler::new(), LogisticRegression::new("l2", 1.0, "lbfgs", 300u)]);
    $var: StratifiedKFold cv <- StratifiedKFold::new(5u, true, Some(42u));
    $var: $dict[String, $list[Any]] grid <- { "logisticregression__C": [0.1, 1.0, 10.0] };

    $var: GridSearchCV gs <- GridSearchCV::new(pipe, grid, "roc_auc", cv);
    gs.fit(&X_tr, &y_tr, None);

    $var: $arr[i64] preds <- gs.predict(&X_te);
    $var: float64 acc <- MlMetrics::accuracy_score(&y_te, &preds, true);
    $ret Ok(acc);
}
```

## 4.5 Performance, Platform & Test Guidance

- **Parallel CV Dispatch**: `GridSearchCV`, `RandomizedSearchCV`, and `cross_validate` dispatch independent `(fold, candidate)` fits across `$tc` `$p1` worker lanes using `clone_unfitted()`.
- **Testing & Benchmarks**:
  - **Stratification & group disjointness**: assert train/test index intersections are empty for all 15 splitters, and group IDs never cross folds in `GroupKFold`/`StratifiedGroupKFold`.
  - **Metric edge cases**: test `precision_score`/`f1_score` with zero positive predictions, `log_loss` with extreme probabilities `[0.0, 1.0]` clipping, and `roc_auc_score` vs `average_precision_score`.
  - **Benchmarks**: measure `GridSearchCV` speedup from 1 to $N$ `$tc` workers and `ColumnTransformer` throughput on mixed numeric+categorical `DataFrame`s.
- **Cross-links**: [`std-ml-library.md`](std-ml-library.md), [`std-ml-preprocessing-features-library.md`](std-ml-preprocessing-features-library.md), [`std-ml-linear-svm-neighbors-library.md`](std-ml-linear-svm-neighbors-library.md).
