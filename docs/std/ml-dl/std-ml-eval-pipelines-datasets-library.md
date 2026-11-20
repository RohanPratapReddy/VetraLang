# ML PACKAGE MEMBER: PIPELINES, COLUMN TRANSFORMER, CROSS-VALIDATION, METRICS, CALIBRATION, INSPECTION & DATASETS ($std::ml::pipeline, compose, model_selection, metrics, calibration, inspection, frozen, datasets)

- **NOTE**: Member #6 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-ml-library.md`](std-ml-library.md), `$default` scope). Coordinates leak-free estimator pipelines via [`SklearnDataFrameBridge`](../db/std-dataframe-library.md), all 15 CV splitters & parallel hyperparameter searches via `$pl`, complete metrics backed by [`ClusteringEvalMetrics`](../math/std-advmath-combinatorics-prob-library.md) & [`PairwiseKernelOps`](../math/std-advmath-geometry-fields-library.md), calibration, model inspection, and datasets.
- **NOTE (execution & errors)**: metrics/splitters/generators are `COMPUTE`; every `fit`/search/CV/permutation and every `fetch_*` is `ASYNC` (`fit_async` twin returning `$handle[Result[...]]`); no `SYNC-GATE`. New errors: `MlEvalError` (`@error_band("E9660..E9669")`, Section 4.4); estimator/parameter faults stay `MlError`. Contents: 1-3 original API; 4 execution/errors/conventions; 5 pipelines complete; 6 model selection complete; 7 metrics catalog; 8 calibration/inspection; 9 datasets; 10 addendum.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. PIPELINES, COMPOSITE TRANSFORMERS & FROZEN ESTIMATORS (`$std::ml::pipeline`, `compose`, `frozen`)

```vetra
$struct: PipelineStepNode { str step_name; bool is_fitted; }
$struct: CandidateBracketNode { usize candidate_idx; float64 mean_score; usize n_resources; }

$cls: "Pipeline" {
    $field: $graph[PipelineStepNode] step_dag_;
    $field: $list[(String, BaseEstimator)] steps;
    $field: $dict[String, BaseEstimator] named_steps;
    $mtd: "new"(&$list[(String, BaseEstimator)] steps) -> Pipeline;
    $mtd: "fit"(&Mat[float64] X, Option[&$arr[float64]] y <- None) -> Pipeline;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "predict"(&Mat[float64] X) -> $arr[float64];
    $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64];
    $mtd: "score"(&Mat[float64] X, &$arr[float64] y) -> float64;
}

$cls: "FeatureUnion" {
    $field: $list[(String, TransformerMixin)] transformer_list;
    $mtd: "new"(&$list[(String, TransformerMixin)] transformer_list, Option[$dict[String, float64]] transformer_weights <- None) -> FeatureUnion;
    $mtd: "fit"(&Mat[float64] X, Option[&$arr[float64]] y <- None) -> FeatureUnion;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "ColumnTransformer" {
    $field: $graph[PipelineStepNode] route_dag_;
    $field: $list[(String, TransformerMixin, $list[String])] transformers;
    $mtd: "new"(&$list[(String, TransformerMixin, $list[String])] transformers, str remainder <- "drop", bool verbose_feature_names_out <- true) -> ColumnTransformer;
    $mtd: "fit"(&DataFrame X, Option[&$arr[float64]] y <- None) -> ColumnTransformer;
    $mtd: "transform"(&DataFrame X) -> Mat[float64];
    $mtd: "get_feature_names_out"() -> $list[String];
}

$cls: "TransformedTargetRegressor" {
    $mtd: "new"[E: RegressorMixin, T: TransformerMixin](E regressor, T transformer) -> TransformedTargetRegressor;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> TransformedTargetRegressor;
    $mtd: "predict"(&Mat[float64] X) -> $arr[float64];
}

$cls: "FrozenEstimator" { # Prevents re-fitting when wrapped inside CalibratedClassifierCV, StackingClassifier, or $ppl $ml_lane
    $field: BaseEstimator estimator;
    $mtd: "new"[E: BaseEstimator](E estimator) -> FrozenEstimator;
    $mtd: "fit"(&Mat[float64] X, Option[&$arr[float64]] y <- None) -> FrozenEstimator;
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
    $mtd: "validate_non_overlapping_lanes"() -> Result[void, MlError]; # Ensures zero key/scheduler overlap between $pl ML & $ppl DL
}

$fn: "make_pipeline"(&$list[BaseEstimator] steps) -> Pipeline;
$fn: "make_union"(&$list[TransformerMixin] transformers) -> FeatureUnion;
$fn: "make_column_transformer"(&$list[(String, TransformerMixin, $list[String])] specs, str remainder <- "drop") -> ColumnTransformer;
```

---

# 2. MODEL SELECTION, ALL 15 CV SPLITTERS & HYPERPARAMETER SEARCH (`$std::ml::model_selection`)

```vetra
$trait: BaseCrossValidator {
    $fn:"split"(&Mat[float64] X, Option[&$arr[i64]] y <- None, Option[&$arr[i64]] groups <- None) -> $list[($arr[usize] train_idx, $arr[usize] test_idx)];
    $fn:"get_n_splits"() -> u32;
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
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[i64]] groups <- None) -> GridSearchCV;
    $mtd: "predict"(&Mat[float64] X) -> $arr[i64];
}

$cls: "RandomizedSearchCV" {
    $field: BaseEstimator best_estimator_; $field: $dict[String, Any] best_params_; $field: float64 best_score_;
    $mtd: "new"[E: BaseEstimator, CV: BaseCrossValidator](E estimator, $dict[String, Any] param_distributions, usize n_iter <- 10u, str scoring <- "accuracy", CV cv) -> RandomizedSearchCV;
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> RandomizedSearchCV;
    $mtd: "predict"(&Mat[float64] X) -> $arr[i64];
}

$cls: "HalvingGridSearchCV" { $field: $tree[CandidateBracketNode] bracket_tree_; $field: BaseEstimator best_estimator_; $mtd: "new"[E: BaseEstimator](E estimator, $dict[String, $list[Any]] param_grid, u32 factor <- 3u, u32 cv <- 5u) -> HalvingGridSearchCV; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> HalvingGridSearchCV; }
$cls: "HalvingRandomSearchCV" { $field: $tree[CandidateBracketNode] bracket_tree_; $field: BaseEstimator best_estimator_; $mtd: "new"[E: BaseEstimator](E estimator, $dict[String, Any] param_distributions, u32 factor <- 3u, u32 cv <- 5u) -> HalvingRandomSearchCV; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> HalvingRandomSearchCV; }
$cls: "TunedThresholdClassifierCV" { $field: float64 best_threshold_; $mtd: "new"[E: ClassifierMixin](E estimator, str scoring <- "balanced_accuracy", u32 cv <- 5u) -> TunedThresholdClassifierCV; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> TunedThresholdClassifierCV; }
$cls: "FixedThresholdClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, float64 threshold <- 0.5) -> FixedThresholdClassifier; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; }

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
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> CalibratedClassifierCV;
    $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64];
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

$struct: $state_cv_splitting   { $id: 0; u32 n_splits; }
$struct: $state_cv_dispatching { $id: 1; u32 pl_workers; }
$struct: $state_cv_scoring     { $id: 2; float64 best_score; }
$struct: $state_cv_refitting   { $id: 3; usize best_idx; }
$struct: $state_cv_ready       { $id: 4; bool calibrated; }

$stmac: ($name <- "cv_search_pipeline_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_cv_splitting;
    $transition: ($from <- &$state_cv_splitting,   $to <- &$state_cv_dispatching, $guard <- (splits_ready == true))   { $current_state <- &$state_cv_dispatching; }
    $transition: ($from <- &$state_cv_dispatching, $to <- &$state_cv_scoring,     $guard <- (all_fits_done == true)) { $current_state <- &$state_cv_scoring; }
    $transition: ($from <- &$state_cv_scoring,     $to <- &$state_cv_refitting,   $guard <- (best_selected == true)) { $current_state <- &$state_cv_refitting; }
    $transition: ($from <- &$state_cv_refitting,   $to <- &$state_cv_ready,       $guard <- (refit_done == true))    { $current_state <- &$state_cv_ready; }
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
    StepKind, PipelineOptions, ColumnSelector, ColumnTransformerOptions, CvSpec, check_cv, RefitPolicy, ErrorScore,
    SearchOptions, CvResults, SearchSpace, HalvingOptions, CrossValidateResult, LearningCurveResult,
    ZeroDivision, Scorer, MlEvalError, MlEvalFailure,
    cv_search_pipeline_fsm, $state_cv_splitting, $state_cv_dispatching, $state_cv_scoring, $state_cv_refitting, $state_cv_ready
};
```

---

# 4. EXECUTION MODEL, ERRORS (`MlEvalError`, `E9660..E9669`) & CONVENTIONS COMMON TO ALL SECTIONS

## 4.1 Execution classes

| API group | Class | Rationale |
| :--- | :--- | :--- |
| Metrics, scorers, pairwise ops, `train_test_split`, splitters' `split`, `ParameterGrid`/`ParameterSampler` iteration, `calibration_curve` | `COMPUTE` (in-lane, no scheduling point); inputs `>= 2^20` rows chunk across `$worker_pool` and are exposed through `*_async` twins | pure functions over borrowed buffers |
| `Pipeline::fit`, `ColumnTransformer::fit`, every `*SearchCV::fit`, `cross_val_*`, `learning_curve`, `validation_curve`, `permutation_importance`, `permutation_test_score` | `ASYNC`: the printed signature is the `$await`-ed twin; `fit_async(...) -> $handle[Result[Self, MlError]]` completes through `$intr_cycle`, yields to the `$tc` between `(candidate, fold)` tasks and is cancellable | long-running, fan-out on `$pl` `$p1` lanes |
| `SklearnDatasets::fetch_*`, `load_files`, `load_svmlight_file`, `fetch_openml` | `ASYNC` (network/file completions via `$intr`) | I/O |
| `SklearnDatasets::load_*`, `make_*` | `COMPUTE` (bundled data are read-only `$tier2_dram` mappings; generators are deterministic given `random_state`) | |

No function in this document is a `SYNC-GATE`.

## 4.2 `random_state` and determinism

`random_state: Option[u64]` seeds a **Philox4x32-10 counter stream** (`$std::random`), one independent substream per `(task_id)`; `None` draws a seed from the entropy source and **records it** in the returned object (`random_state_used_`) so any run is replayable. Results are therefore independent of the number of workers (task `k` always uses substream `k`). Streams are **not** bit-compatible with NumPy's `RandomState`/`Generator` (documented difference; cross-library golden tests compare statistics, not bytes). Splitter output order is deterministic for a fixed `random_state` and input length.

## 4.3 `sample_weight`, `zero_division`, `labels` conventions (metrics)

- Every metric taking `y_true` and `y_pred`/`y_score` also takes `Option[&$arr[f64]] sample_weight <- None` (length must equal `y_true.len()`, entries `>= 0`, not all zero), and averaged classification metrics take `str average` in `{"binary", "micro", "macro", "weighted", "samples", "none"}`, `Option[&$arr[i64]] labels <- None`, `Option[i64] pos_label <- Some(1)` and `ZeroDivision zero_division <- ZeroDivision::Warn`.
- `$enum: ZeroDivision : u8 { Zero = 0, One = 1, Nan = 2, Warn = 3 }` (`Warn` = value `0.0` and a `UndefinedMetricWarning` in the result's diagnostics list, as scikit-learn).
- Length mismatch -> `ERR_MLEVAL_INCONSISTENT_LENGTH`; empty input -> `ERR_MLEVAL_EMPTY_INPUT`; NaN/inf in `y_pred` -> `MlError::NaNOrInfInputError` (`E9600` family of `std-ml-library.md`).

## 4.4 `MlEvalError`

```vetra
@error_band("E9660..E9669")
$enum: MlEvalError : u16 {
    ERR_MLEVAL_UNKNOWN_SCORER      = 9660,   # get_scorer / scoring string not in the registry (Section 7.7)
    ERR_MLEVAL_UNDEFINED_METRIC    = 9661,   # e.g. roc_auc_score with one class in y_true, r2 on constant y with strict=true
    ERR_MLEVAL_INVALID_SPLIT       = 9662,   # n_splits > samples/class count/groups, test_size outside (0,1), empty train/test fold
    ERR_MLEVAL_GROUPS_REQUIRED     = 9663,   # group splitter called with groups = None
    ERR_MLEVAL_EMPTY_INPUT         = 9664,
    ERR_MLEVAL_INCONSISTENT_LENGTH = 9665,   # y_true / y_pred / sample_weight / groups lengths differ
    ERR_MLEVAL_ALL_FITS_FAILED     = 9666,   # every (candidate, fold) fit failed and error_score = raise-equivalent; carries first cause
    ERR_MLEVAL_INVALID_PARAM_GRID  = 9667,   # empty grid, unknown parameter name, non-iterable value, bad distribution
    ERR_MLEVAL_DATASET_UNAVAILABLE = 9668,   # fetch_* offline with no cache, checksum mismatch, openml id not found
    ERR_MLEVAL_LANE_OVERLAP        = 9669    # HybridMlDlPipeline: ml::* and dl::* lanes share a key or scheduler
}
```

> **Convention (`ERR-RANGE`)**: `MlEvalError` (`@error_band("E9660..E9669")`) is the only new enum of this document; it sits in the ML/DL runtime block `E9600`-`E9699` next to `MlError` (`E9600..E9619`) and is claimed in `band-claims.txt` (label `E3`). All 10 codes are used; further variants need a new slice from the registry owner (log `R2-E3-03`). `MlError` (`NotFittedError`, `InvalidParameterError`, `DimensionMismatchError`, `NaNOrInfInputError`, ...) remains the error of estimator state and parameter validation; **fallible functions here return `Result[T, MlError]` for estimator/parameter faults and `Result[T, MlEvalError]` for evaluation/selection faults**; the umbrella `$enum: MlEvalFailure { Ml(MlError), Eval(MlEvalError) }` is returned by functions that can raise both (`cross_validate`, `*SearchCV::fit`).

> **Registry note (was R2-E3-03)**: the ML/DL runtime block `E9600..E9699` is full; the ensemble/unsupervised/preprocessing ML members use the overflow slices `E9510..E9599` (`DispError`, `PreprocError`, `ClusterManifoldError`) registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

---

# 5. PIPELINES & COMPOSITE TRANSFORMERS: COMPLETE CONTRACT (`$std::ml::pipeline`, `compose`)

## 5.1 Additional `Pipeline` surface

`Pipeline` implements every method that all of its steps support (checked at construction from the step `EstimatorTags`), the way scikit-learn exposes `available_if` methods. The full list:

| Method | Available when | Semantics |
| :--- | :--- | :--- |
| `fit_transform(&X, y)` | last step is a transformer | fits steps 0..n-1 with `fit_transform`, last with `fit_transform` |
| `fit_predict(&X, y)` | last step has `fit_predict` | clusterers/outlier detectors |
| `predict_log_proba`, `decision_function`, `score_samples` | last step has it | forwarded after transforming `X` through all earlier steps |
| `inverse_transform(&Xt)` | **every** step is invertible | steps applied in reverse; a step without it makes the method unavailable (compile-time `$requires`-style check via tags; at runtime `ERR_ML_NOT_AVAILABLE` of `MlError` namespace `InvalidParameterError`) |
| `transform` / `predict` with `**params` | always | extra per-step routing: `$dict[str, Any]` keyed `"step__param"` (scikit-learn naming) |
| `get_params(deep)`, `set_params(&$dict[str, Any])` | always | nested `step__param` addressing; `set_params` on a fitted pipeline marks that step and later steps `is_fitted = false` |
| `slice(start, stop)` | always | `pipe[:-1]` returns a new `Pipeline` sharing (borrowing) steps; step 'passthrough' allowed |
| `set_output(OutputFormat fmt)` | always | `DefaultArray`/`PandasDataFrame`/`PolarsOrArrow` propagated to every transformer (`OutputFormat` from `std-ml-library.md`) |
| `get_feature_names_out(Option[&$list[str]] input_features)` | all transformers support it | chained |
| `named_steps()` | always | `$dict[str, &BaseEstimator]` view |

Constructor options: `memory: Option[str]` (cache directory or `$vmem` cache name; each transformer fit is keyed by `(step_name, params_hash, X_content_hash)`; cache hit skips the fit; keys are `SHA-256` so a stale file can never be used with different data), `verbose: bool` (timing log through `$std::tracing`), `transform_input: Option[$list[str]]` (metadata names routed through the transformers). A step may be the literal `"passthrough"` (identity) or `"drop"`.

```vetra
$enum: StepKind : u8 { Estimator = 0, Passthrough = 1, Drop = 2 }

$struct: PipelineOptions {
    Option[str] memory <- None;
    bool verbose <- false;
    bool validate_steps <- true;               # check intermediate steps are transformers at construction
    Option[$list[str]] transform_input <- None;
}

$mtd:"new_with"(&$list[(String, BaseEstimator)] steps, PipelineOptions opts) -> Result[Pipeline, MlError];
$mtd:"fit_async"(&Mat[float64] X, Option[&$arr[float64]] y <- None, $dict[String, Any] fit_params <- {}) -> $handle[Result[Pipeline, MlError]];
```

> **PENDING CONVENTION (R2-E3-04)**: scikit-learn's metadata routing (`set_fit_request`, `set_score_request`, `MetadataRouter`) has no Vetra convention. Proposed form used here: explicit `$dict[String, Any]` parameters keyed `"step__name"`; a typed `$route` declaration is deferred.

## 5.2 `ColumnTransformer` completion

```vetra
$cls: "ColumnSelector" {                       # sklearn.compose.make_column_selector
    $static $method: "by_dtype"(&$list[str] include, &$list[str] exclude <- []) -> ColumnSelector;   # e.g. ["number"], ["category","string"]
    $static $method: "by_pattern"(str regex) -> ColumnSelector;                                        # RE2-class regex, linear time
    $static $method: "by_names"(&$list[str] names) -> ColumnSelector;
    $static $method: "by_indices"(&$list[usize] idx) -> ColumnSelector;
    $static $method: "by_mask"(&$arr[bool] mask) -> ColumnSelector;
    $mtd:"resolve"(&DataFrame X) -> Result[$list[usize], MlError];
}

$struct: ColumnTransformerOptions {
    str remainder <- "drop";                   # "drop" | "passthrough" | any TransformerMixin via remainder_estimator
    Option[BaseEstimator] remainder_estimator <- None;
    float64 sparse_threshold <- 0.3;           # output sparse when density < threshold
    Option[usize] n_jobs <- None;              # None => all $tc p1 lanes
    Option[$dict[String, float64]] transformer_weights <- None;
    bool verbose_feature_names_out <- true;    # "name__feature" prefixing
    bool force_int_remainder_cols <- false;
}
```

Semantics: selectors resolve **at `fit`** and the resolved integer indices are frozen (a `transform` frame with reordered columns is accepted when names match, otherwise `MlError::DimensionMismatchError`); a transformer listed twice on overlapping columns is legal and its outputs are concatenated in declaration order; `remainder = "passthrough"` appends untouched columns last. Per-transformer fits run concurrently as `$pl` tasks; the concatenation is deterministic (declaration order) regardless of completion order. Output is a dense `Mat[float64]`, or `SparseMat[float64]` (CSR) when all blocks are sparse or the overall density is below `sparse_threshold`.

`FeatureUnion` mirrors it (`n_jobs`, `transformer_weights`, `verbose`), `TransformedTargetRegressor` adds `func`/`inverse_func` as `Fn[...]` with `check_inverse: bool <- true` (random 10-sample round-trip, tolerance `1e-7` relative; failure -> `MlError::InvalidParameterError`) and `fit_async`.

## 5.3 Worked example: mixed-type pipeline with column selectors, caching and set_output

```vetra
$import: { $std::ml; $std::dataframe; }

$fn:"build_churn_model"(&DataFrame df, &$arr[i64] y) -> Result[Pipeline, MlError] {
    $var: ColumnTransformer prep <- ColumnTransformer::new_with(
        [("num", Pipeline::new([("imp", SimpleImputer::new("median")), ("sc", StandardScaler::new())])?, ColumnSelector::by_dtype(["number"], []).resolve(df)?),
         ("cat", OneHotEncoder::new("ignore", true), ColumnSelector::by_dtype(["category", "string"], []).resolve(df)?)],
        ColumnTransformerOptions { remainder: "drop", sparse_threshold: 0.3 }
    )?;
    $var: Pipeline pipe <- Pipeline::new_with(
        [("prep", prep), ("clf", HistGradientBoostingClassifier::new())],
        PipelineOptions { memory: Some("$vmem:ml_cache"), verbose: false, validate_steps: true, transform_input: None }
    )?;
    pipe.fit(&df.to_matrix()?, Some(&y.to_f64()));
    $ret Ok(pipe);
}
```

---

# 6. MODEL SELECTION: COMPLETE CONTRACT (`$std::ml::model_selection`)

## 6.1 `check_cv`, scorers and multi-metric evaluation

```vetra
$fn:"check_cv"(CvSpec cv, Option[&$arr[i64]] y <- None, bool classifier <- false) -> Result[Box[BaseCrossValidator], MlEvalError];

$enum: CvSpec { Folds(u32), Splitter(Box[BaseCrossValidator]), Indices($list[($arr[usize], $arr[usize])]) }   # None => Folds(5)
```

`check_cv` rule (scikit-learn): `Folds(k)` with `classifier = true` and `y` binary/multiclass gives `StratifiedKFold(k)`, otherwise `KFold(k)`; an iterable of index pairs is wrapped as `PredefinedSplit`-like; `n_splits < 2` -> `ERR_MLEVAL_INVALID_SPLIT`.

Searches and `cross_validate` accept `scoring` as one of: a registry **name** (Section 7.7), a `$list[str]` of names, a `$dict[str, Scorer]` (multi-metric), or a callable `Fn[float64(&BaseEstimator, &Mat[float64], &$arr[float64])]`.

## 6.2 Search options and result schema

```vetra
$enum: RefitPolicy { Yes, No, Metric(str), Callable(Fn[usize(&CvResults)]) }   # multi-metric: Metric(name) or Callable picks best_index_
$enum: ErrorScore  { Raise, Nan, Value(float64) }

$struct: SearchOptions {
    str scoring <- "";                         # "" => estimator.score
    RefitPolicy refit <- RefitPolicy::Yes;
    Option[usize] n_jobs <- None;
    ErrorScore error_score <- ErrorScore::Nan;
    bool return_train_score <- false;
    bool verbose <- false;
    Option[u64] random_state <- None;
}

$struct: CvResults {                           # cv_results_ with typed columns (one row per candidate)
    $dict[String, $list[Any]] params;          # param name -> value per candidate
    $arr[float64] mean_fit_time;  $arr[float64] std_fit_time;
    $arr[float64] mean_score_time; $arr[float64] std_score_time;
    $dict[String, $arr[float64]] split_test_score;   # "split0_test_<metric>" .. one array of length n_candidates per split
    $dict[String, $arr[float64]] mean_test_score;
    $dict[String, $arr[float64]] std_test_score;
    $dict[String, $arr[i64]] rank_test_score;
    Option[$dict[String, $arr[float64]]] mean_train_score;     # when return_train_score
    $arr[u8] status;                           # 0 ok, 1 fit failed (score = error_score), 2 score failed
}
```

`rank_test_score` uses competition ranking with ties (`min` method), rank `1` best; NaN scores rank last. `best_index_` is the argmax of `rank_test_score == 1` with the **smallest index winning ties** (deterministic). `best_params_`, `best_score_` (mean test score, single metric only), `best_estimator_`, `refit_time_`, `n_splits_`, `scorer_`, `multimetric_` are fields of every `*SearchCV`. Candidates are enumerated in `ParameterGrid` order (keys sorted, last key varying fastest).

`ErrorScore::Raise` aborts the whole search on the first failure with `ERR_MLEVAL_ALL_FITS_FAILED` carrying the cause; `Nan`/`Value` records the failure in `status` and continues; if **every** fit fails the search fails with `ERR_MLEVAL_ALL_FITS_FAILED` regardless.

```vetra
$cls: "SearchSpace" {                           # distributions for RandomizedSearchCV (scipy.stats parity subset)
    $static $method: "choice"(&$list[Any] values) -> SearchSpace;
    $static $method: "uniform"(float64 low, float64 high) -> SearchSpace;
    $static $method: "log_uniform"(float64 low, float64 high) -> SearchSpace;       # base-e log, low > 0
    $static $method: "int_uniform"(i64 low, i64 high_inclusive) -> SearchSpace;
    $static $method: "normal"(float64 mean, float64 std) -> SearchSpace;
    $mtd:"sample"(&mut Philox rng) -> Any;
}

$cls: "HalvingOptions" {
    float64 factor <- 3.0;                      # keep top 1/factor
    str resource <- "n_samples";                # or an integer hyper-parameter name e.g. "n_estimators"
    Option[usize] min_resources <- None;        # "smallest" heuristic when None
    Option[usize] max_resources <- None;
    bool aggressive_elimination <- false;
}
```

Constructors taking the option structs (the short `new(...)` forms of Section 2 remain and use `SearchOptions{}` defaults):

```vetra
$mtd:"new_with"[E: BaseEstimator, CV: BaseCrossValidator](E estimator, $dict[String, $list[Any]] param_grid, CV cv, SearchOptions opts) -> GridSearchCV;                 # GridSearchCV
$mtd:"new_with"[E: BaseEstimator, CV: BaseCrossValidator](E estimator, $dict[String, SearchSpace] param_distributions, usize n_iter, CV cv, SearchOptions opts) -> RandomizedSearchCV;  # RandomizedSearchCV
$mtd:"new_with"[E: BaseEstimator](E estimator, $dict[String, $list[Any]] param_grid, HalvingOptions h, CvSpec cv, SearchOptions opts) -> HalvingGridSearchCV;
$mtd:"best_params_"() -> &$dict[String, Any];   $mtd:"best_score_"() -> float64;   $mtd:"best_index_"() -> usize;
$mtd:"cv_results_"() -> CvResults;              $mtd:"best_estimator_"() -> &BaseEstimator;
```

`HalvingGridSearchCV`/`HalvingRandomSearchCV` take `HalvingOptions`; rung `i` evaluates the surviving `ceil(n_candidates / factor^i)` candidates with `min_resources * factor^i` resources, bracket data is recorded in `$tree[CandidateBracketNode]`; every rung's candidate fits run in parallel on `$pl`.

## 6.3 Extended search/CV methods

All `*SearchCV` classes additionally provide `score(&X, &y)`, `predict_proba`, `predict_log_proba`, `decision_function`, `transform`, `inverse_transform`, `score_samples` (each forwarded to `best_estimator_`, available when the refit estimator has it), `classes()`, `n_features_in()`, and `fit_async(...) -> $handle[Result[Self, MlEvalFailure]]`. `cross_validate` returns:

```vetra
$struct: CrossValidateResult {
    $arr[float64] fit_time;
    $arr[float64] score_time;
    $dict[String, $arr[float64]] test_score;         # one entry per metric
    Option[$dict[String, $arr[float64]]] train_score;
    Option[$list[BaseEstimator]] estimators;          # return_estimator
    Option[$list[$arr[usize]]] indices;               # return_indices (test indices per split)
}

$mtd:"cross_validate_with"[E: BaseEstimator, CV: BaseCrossValidator](E estimator, &Mat[float64] X, &$arr[float64] y, CV cv, SearchOptionsCv opts, Option[&$arr[i64]] groups <- None) -> Result[CrossValidateResult, MlEvalFailure];
$mtd:"learning_curve_with"[E: BaseEstimator](E estimator, &Mat[float64] X, &$arr[float64] y, &$arr[float64] train_sizes, CvSpec cv, bool shuffle <- false, bool exploit_incremental_learning <- false, Option[u64] random_state <- None) -> Result[LearningCurveResult, MlEvalFailure];
$struct: LearningCurveResult { $arr[usize] train_sizes_abs; Mat[float64] train_scores; Mat[float64] test_scores; Mat[float64] fit_times; Mat[float64] score_times; }
```

`exploit_incremental_learning` calls `partial_fit` on growing prefixes (only for estimators with `supports_partial_fit` in their `EstimatorTags`). `train_sizes` entries in `(0, 1]` are fractions of the smallest training fold; entries `> 1` are absolute sizes.

## 6.4 Splitter contracts (all 15 + 2 helpers)

| Splitter | Preconditions / failure (`ERR_MLEVAL_INVALID_SPLIT` unless stated) | Order guarantee | Notes |
| :--- | :--- | :--- | :--- |
| `KFold(k, shuffle, rs)` | `k >= 2`, `k <= n` | folds contiguous; sizes differ by at most 1 (first `n mod k` folds get +1) | `shuffle = false` ignores `rs` |
| `StratifiedKFold` | `k <= min class count`; classes with fewer members than `k` -> hard error here (scikit-learn warns) | each fold preserves class proportions within 1 sample | |
| `GroupKFold` | `k <= n_groups`; `groups = None` -> `ERR_MLEVAL_GROUPS_REQUIRED` | greedy: groups assigned largest-first to the lightest fold (deterministic, ties by lowest group index) | |
| `StratifiedGroupKFold` | as above; `shuffle` permutes groups before the greedy assignment | | |
| `RepeatedKFold(k, n_repeats, rs)` / `RepeatedStratifiedKFold` | `n_repeats >= 1` | repeat `r` uses substream `r` | `get_n_splits = k * n_repeats` |
| `ShuffleSplit(n_splits, test_size, train_size, rs)` | `test_size + train_size <= 1` (fractions) or `<= n` (counts); both non-empty | splits independent | fractions use `ceil(test)`, `floor(train)` |
| `StratifiedShuffleSplit` | every class needs `>= 2` samples; `n_test >= n_classes` | | |
| `GroupShuffleSplit` | groups required; test fraction applies to **groups** | | |
| `TimeSeriesSplit(n_splits, max_train_size, test_size, gap)` | `n - gap - test_size * n_splits >= 1` | strictly increasing train end; test windows never overlap; train always precedes test by `gap` | no shuffle parameter exists |
| `LeaveOneOut` / `LeavePOut(p)` | `n >= 2` / `p < n` | lexicographic combinations | `LeavePOut` splits `C(n, p)`; refuses `C(n,p) > 2^31` |
| `LeaveOneGroupOut` / `LeavePGroupsOut(n_groups)` | groups required; `n_groups < n_unique_groups` | | |
| `PredefinedSplit(test_fold)` | `-1` marks "always train" | fold id ascending | |
| `check_cv`, `ModelSelectionOps::train_test_split` | `test_size`/`train_size` as for `ShuffleSplit`; `stratify` requires >= 2 per class | `shuffle = false` + `stratify` -> `InvalidParameterError` (as scikit-learn) | `train_test_split_many(&[Mat, ...])` splits several aligned arrays consistently |

## 6.5 Worked example: group-aware, time-aware evaluation with multi-metric search

```vetra
$import: { $std::ml; }

$fn:"honest_evaluation"(&Mat[float64] X, &$arr[i64] y, &$arr[i64] patient) -> Result[CvResults, MlEvalFailure] {
    $var: Pipeline pipe <- make_pipeline([StandardScaler::new(), LogisticRegression::new("l2", 1.0, "lbfgs", 500u)]);
    $var: $dict[String, $list[Any]] grid <- { "logisticregression__C": [0.01, 0.1, 1.0, 10.0] };
    $var: StratifiedGroupKFold cv <- StratifiedGroupKFold::new(5u, true);
    $var: GridSearchCV gs <- GridSearchCV::new_with(pipe, grid, cv, SearchOptions {
        scoring: "roc_auc", refit: RefitPolicy::Metric("roc_auc"), error_score: ErrorScore::Nan,
        return_train_score: true, random_state: Some(7u64), n_jobs: None, verbose: false });
    gs.fit(&X, &y, Some(&patient));                                   # groups routed to the splitter
    assert_true(gs.best_score_() > 0.5);
    $ret Ok(gs.cv_results_());
}

$test: "model_selection_group_folds_never_split_a_patient" {
    $var: StratifiedGroupKFold cv <- StratifiedGroupKFold::new(3u, false);
    $for (tr, te) in cv.split(&x_small, Some(&y_small), Some(&g_small))? {
        assert_eq(intersect_count(&g_small.take(&tr), &g_small.take(&te)), 0usize);
    }
}
```

---

# 7. METRICS: COMPLETE CATALOG (`$std::ml::metrics`)

All functions live on `MlMetrics` (static, pure `COMPUTE`) with the conventions of Section 4.3. The table adds every public scikit-learn metric not already in Section 3; items already present are not repeated.

## 7.1 Classification and ranking additions

| Function | Signature (abbreviated) | Definition / notes |
| :--- | :--- | :--- |
| `auc` | `(&$arr[float64] x, &$arr[float64] y) -> Result[float64, MlEvalError]` | trapezoid area; `x` must be monotone (else `ERR_MLEVAL_UNDEFINED_METRIC`) |
| `zero_one_loss` | `(&yt, &yp, normalize)` | `1 - accuracy` (count if `normalize = false`) |
| `class_likelihood_ratios` | `(&yt, &yp, ...) -> (float64 lr_plus, float64 lr_minus)` | `tpr/fpr`, `fnr/tnr`; `Nan` if denominator 0 |
| `d2_log_loss_score` | `(&yt, &Mat proba)` | `1 - logloss/logloss_null` (null = class priors) |
| `dcg_score`, `ndcg_score` | `(&Mat y_true, &Mat y_score, Option[u32] k, bool log_base_2 <- true, bool ignore_ties <- false)` | DCG = `sum rel_i / log2(i+1)`; ties averaged unless `ignore_ties` |
| `coverage_error` | multilabel `(&Mat[i64], &Mat[f64])` | mean rank needed to cover all true labels |
| `label_ranking_average_precision_score` | same | LRAP |
| `label_ranking_loss` | same | fraction of mis-ordered (relevant, irrelevant) pairs |
| `roc_auc_score` | add `max_fpr`, `multi_class in {"raise","ovr","ovo"}`, `average`, `labels` | `max_fpr` applies McClish standardization; OvO needs `average in {macro, weighted}` |
| `average_precision_score` | add `average`, `pos_label` | step-wise sum `sum (R_n - R_{n-1}) P_n` (no linear interpolation) |
| `precision_recall_curve`, `roc_curve`, `det_curve` | add `drop_intermediate`, `sample_weight`, `pos_label` | thresholds strictly decreasing; `roc_curve` prepends `inf` (scikit-learn >= 1.3 behavior) |
| `log_loss` | add `eps <- "auto"` (`float64::EPSILON`), `labels`, `normalize` | probabilities clipped to `[eps, 1-eps]`, rows renormalized |
| `brier_score_loss` | `scale_by_half` option; `pos_label` | |
| `confusion_matrix` | add `labels`, `normalize in {None, "true","pred","all"}` | rows = true |
| `classification_report` | `output_dict: bool`, `digits`, `zero_division`; returns `ClassificationReport { $dict per class, accuracy, macro_avg, weighted_avg }` plus `.render() -> str` | structured instead of only a string |
| `precision_recall_fscore_support` | add `beta`, `average`, `warn_for` | |
| `jaccard_score`, `hamming_loss`, `matthews_corrcoef`, `cohen_kappa_score(weights in {None,"linear","quadratic"})` | add weights/labels/`sample_weight` | |
| `top_k_accuracy_score` | add `normalize`, `labels` | ties count in favor of the true class only when strictly greater scores exist (scikit-learn rule) |
| `fbeta_score` | `beta > 0` else `InvalidParameterError` | |

## 7.2 Regression additions

`root_mean_squared_log_error`, `mean_gamma_deviance`, `d2_absolute_error_score`, `d2_pinball_score(alpha)`, `d2_tweedie_score(power)`; every regression metric takes `multioutput in {"raw_values","uniform_average","variance_weighted"} | weights` and `sample_weight`. Domain rules: `mean_squared_log_error`/`root_*` require `y >= -1` (else `ERR_MLEVAL_UNDEFINED_METRIC`), Poisson deviance requires `y_pred > 0` and `y_true >= 0`, gamma deviance `y > 0`, Tweedie power in `{0}` normal, `(0,1)` invalid, `1` Poisson, `(1,2)` compound, `2` gamma, `>2` inverse-Gaussian-like. `r2_score` with constant `y_true`: `1.0` if prediction exact else `0.0` (scikit-learn `force_finite = true`), `Nan` when `force_finite = false`. `mean_absolute_percentage_error` uses `max(|y|, eps)` in the denominator, `eps = f64::EPSILON`.

## 7.3 Clustering metrics (external and internal)

| Function | Inputs | Range / notes |
| :--- | :--- | :--- |
| `adjusted_rand_score`, `rand_score`, `pair_confusion_matrix` | `(&labels_true, &labels_pred)` | ARI in `[-0.5, 1]`; exact integer pair counts in `u128` (no overflow for `n <= 2^32`) |
| `mutual_info_score`, `normalized_mutual_info_score(average_method in {min, geometric, arithmetic, max})`, `adjusted_mutual_info_score` | labels | AMI uses exact expected MI (hypergeometric), `O(n_true * n_pred * n)` worst, vectorized |
| `homogeneity_score`, `completeness_score`, `v_measure_score(beta)`, `homogeneity_completeness_v_measure` | labels | `[0, 1]` |
| `fowlkes_mallows_score` | labels | `[0, 1]` |
| `contingency_matrix(&yt, &yp, eps, sparse)` | labels | `Mat[usize]` or `SparseMat`; `eps` added when non-integer needed |
| `silhouette_score`, `silhouette_samples` | `(&Mat X, &labels, metric, sample_size, random_state)` | `[-1, 1]`; needs `2 <= n_labels <= n-1` (`ERR_MLEVAL_UNDEFINED_METRIC` otherwise); chunked by `working_memory_mib` of `SklearnGlobalConfig` |
| `calinski_harabasz_score`, `davies_bouldin_score` | `(&Mat X, &labels)` | CH higher better; DB lower better, `0` is best |
| `consensus_score` | biclusters + Hungarian match | uses `linear_sum_assignment` of the algorithms package |

## 7.4 Pairwise distances, kernels and scorers' helpers

| Group | Functions |
| :--- | :--- |
| distances | `euclidean_distances(squared, X_norm_squared)`, `nan_euclidean_distances(missing_values)`, `manhattan_distances`, `cosine_distances`, `haversine_distances`, `paired_distances`, `paired_euclidean_distances`, `paired_manhattan_distances`, `paired_cosine_distances`, `pairwise_distances_argmin`, `pairwise_distances_argmin_min`, `pairwise_distances_chunked(reduce_func, working_memory)`, `distance_metrics() -> $list[str]` |
| kernels | `linear_kernel`, `polynomial_kernel(degree, gamma, coef0)`, `sigmoid_kernel`, `rbf_kernel(gamma <- 1/n_features)`, `laplacian_kernel`, `cosine_similarity`, `additive_chi2_kernel`, `chi2_kernel(gamma)`, `kernel_metrics() -> $list[str]` |

Numerics: `euclidean_distances` uses the `|x|^2 - 2 x.y + |y|^2` expansion in `float64` accumulation (`float32` inputs upcast per chunk) with `max(0, .)` clamp and an exact `0` diagonal when `Y` is `None`; the chunked form bounds peak memory to `working_memory_mib` (`SklearnGlobalConfig`, default 1024 MiB).

## 7.5 Metric-curve displays and plotting contract

`*Display::from_estimator`, `from_predictions` (`from_predictions(&y_true, &y_pred, ...)` added to every display of Section 3) return a **data object** (curve arrays, labels, AUC) and render through `plot(&mut Canvas)` using [`$std::graphics::raster`](../graphics-flow/std-graphics-library.md) or export JSON for [`$std::devtools::gui`](../devtools/std-devtools-gui-library.md); no display calls a plotting library implicitly. `ConfusionMatrixDisplay` exposes `values_format`, `normalize`, `include_values`, `xticks_rotation` as plain fields.

## 7.6 Averaging semantics (reference)

| `average` | Definition (per-metric scalar `m_c` for class `c`, support `s_c`) |
| :--- | :--- |
| `binary` | `m_{pos_label}` only (requires exactly two label values unless `labels` set) |
| `micro` | metric of pooled TP/FP/FN over classes |
| `macro` | `mean_c m_c` (unweighted) |
| `weighted` | `sum_c s_c m_c / sum_c s_c` |
| `samples` | mean over samples of the per-sample metric (multilabel only) |
| `none` | the vector `[m_c]` in `labels` order |

## 7.7 Scorer registry (`get_scorer`, `get_scorer_names`, `check_scoring`)

`get_scorer_names() -> $list[str]` returns, sorted: `accuracy`, `adjusted_mutual_info_score`, `adjusted_rand_score`, `average_precision`, `balanced_accuracy`, `completeness_score`, `d2_absolute_error_score`, `explained_variance`, `f1`, `f1_macro`, `f1_micro`, `f1_samples`, `f1_weighted`, `fowlkes_mallows_score`, `homogeneity_score`, `jaccard`(+`_macro/_micro/_samples/_weighted`), `matthews_corrcoef`, `max_error`, `mutual_info_score`, `neg_brier_score`, `neg_log_loss`, `neg_mean_absolute_error`, `neg_mean_absolute_percentage_error`, `neg_mean_gamma_deviance`, `neg_mean_poisson_deviance`, `neg_mean_squared_error`, `neg_mean_squared_log_error`, `neg_median_absolute_error`, `neg_negative_likelihood_ratio`, `neg_root_mean_squared_error`, `neg_root_mean_squared_log_error`, `normalized_mutual_info_score`, `positive_likelihood_ratio`, `precision`(+suffixes), `r2`, `rand_score`, `recall`(+suffixes), `roc_auc`, `roc_auc_ovo`, `roc_auc_ovo_weighted`, `roc_auc_ovr`, `roc_auc_ovr_weighted`, `top_k_accuracy`, `v_measure_score`. Loss-type scorers are **negated** (`neg_*`) so that "greater is better" holds uniformly. Unknown names -> `ERR_MLEVAL_UNKNOWN_SCORER` with a nearest-name suggestion (edit distance <= 2).

`Scorer` is `$struct: Scorer { Fn[float64(&$arr[float64], &$arr[float64])] func; bool greater_is_better; str response_method; $dict[str, Any] kwargs; }`; `response_method in {"predict", "predict_proba", "decision_function", "predict_log_proba"}` selects which estimator output is passed (list form tries each in order).

---

# 8. CALIBRATION, INSPECTION & THRESHOLDING COMPLETION

- `CalibratedClassifierCV::new_with(estimator, method in {"sigmoid","isotonic","temperature"}, cv, ensemble: bool <- true, n_jobs)`: `sigmoid` = Platt scaling fitted by Newton on `(a, b)` with the Platt target smoothing `(N+ + 1)/(N+ + 2)`; `isotonic` = PAV (`O(n)` after sort, monotone non-decreasing, clipped to `[0,1]` outside the training range); `temperature` = one scalar `T > 0` minimizing NLL by bracketed Brent search on `log T`. `ensemble = true` averages per-fold calibrated probabilities, `false` fits one calibrator on cross-validated predictions and refits the base estimator on all data. A `FrozenEstimator` base requires `cv <- "prefit"`-equivalent (`FrozenEstimator` wrapper, no refit).
- `calibration_curve(.., strategy in {"uniform","quantile"}, pos_label)`; empty bins are dropped (output length `<= n_bins`).
- `permutation_importance(estimator, X, y, scoring, n_repeats, n_jobs, random_state, sample_weight, max_samples <- 1.0)` returns `PermutationImportance { Mat[float64] importances; $arr[float64] importances_mean; $arr[float64] importances_std; }`; each feature column is permuted with substream `(feature, repeat)` so results do not depend on worker count.
- `partial_dependence(estimator, X, features, kind in {"average","individual","both"}, grid_resolution, percentiles <- (0.05, 0.95), method in {"auto","recursion","brute"}, categorical_features, response_method)` returns `PartialDependence { $list[$arr[float64]] grid_values; Tensor average; Option[Tensor] individual; }`; `recursion` is used for tree ensembles (exact, no data re-prediction) and `brute` otherwise; two-way PDP produces a 2-D grid. ICE curves are `kind = "individual"`.
- `DecisionBoundaryDisplay::from_estimator(.., response_method, plot_method)` evaluates a mesh through `predict`/`predict_proba`/`decision_function`.
- `TunedThresholdClassifierCV::new_with(estimator, scoring, response_method in {"auto","predict_proba","decision_function"}, thresholds: ThresholdGrid, cv <- Folds(5), refit: bool <- true, store_cv_results, random_state)` where `ThresholdGrid { Count(usize) | Values($arr[float64]) }`; `FixedThresholdClassifier` stores `pos_label`, `threshold`, `response_method`. Both expose `predict`, `predict_proba`, `decision_function`, `best_threshold_()`, `best_score_()`.

---

# 9. DATASETS COMPLETION (`$std::ml::datasets`)

| Function | Signature (abbreviated) | Notes |
| :--- | :--- | :--- |
| `load_*(return_X_y, as_frame)` | every `load_*` and `fetch_*` returns `Bunch` (`data`, `target`, `feature_names`, `target_names`, `DESCR`, `frame` when `as_frame`) or the `(X, y)` pair when `return_X_y <- true` | `Bunch` is an immutable `$dict[str, Any]` view |
| `load_files(container_path, categories, shuffle, encoding, random_state)` | directory-per-class text corpus | files read as UTF-8 (`encoding` configurable), `decode_error` policy `strict`/`ignore`/`replace` |
| `load_sample_image(name)`, `load_sample_images()` | the two bundled JPEG samples (`china.jpg`, `flower.jpg`) as `Tensor[u8; H, W, 3]` | decode via [`std-file-media-formats-library.md`](../file/std-file-media-formats-library.md) |
| `load_svmlight_files(&$list[str] files, n_features)` | multiple files with a shared feature space | |
| `make_gaussian_quantiles(mean, cov, n_samples, n_features, n_classes)` | classes = concentric Gaussian quantile shells | |
| `make_hastie_10_2(n_samples)` | binary, 10 features, `y = 1 if sum(x^2) > 9.34` | |
| `make_sparse_uncorrelated(n_samples, n_features)` | `y = x0 + 2 x1 - 2 x2 - 1.5 x3` | |
| `make_classification` extended | `n_redundant`, `n_repeated`, `n_clusters_per_class`, `weights`, `flip_y`, `class_sep`, `hypercube`, `shift`, `scale`, `shuffle` | deterministic under `random_state` (Section 4.2) |
| `make_regression` extended | `n_targets`, `bias`, `effective_rank`, `tail_strength`, `shuffle`, `coef: bool` | returns coefficients when `coef` |
| `make_blobs` extended | `centers: usize | Mat`, `cluster_std: float | $arr`, `center_box`, `shuffle` | |
| `make_multilabel_classification` extended | `n_labels`, `length`, `allow_unlabeled`, `sparse`, `return_indicator` | |

**Fetch/caching contract** (all `fetch_*`): data home resolves `get_data_home()` (`$std::fs` cache directory, override by `data_home` argument); each download is checked against a **pinned SHA-256** in the dataset registry; a mismatch, missing cache with `offline <- true`, or an unknown OpenML id fails with `ERR_MLEVAL_DATASET_UNAVAILABLE`; partial downloads are written to `<name>.part` and renamed atomically; the transport is `$std::http` with TLS verification (no plaintext fallback). `fetch_openml(name_or_id, version, as_frame, parser in {"auto","pandas","liac-arff"}, cache, n_retries, delay)` parses ARFF with the closed-grammar parser of [`std-file-text-markdown-library.md`](../file/std-file-text-markdown-library.md) and never evaluates content.

---

# 10. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 10.1 Cross-Language Parity Map

| Capability | C / C++ (mlpack / Shark) | Python (scikit-learn) | Rust (`linfa` / `smartcore`) | Java (Weka / Tribuo) | Vetra `$std::ml::pipeline` / `model_selection` / `metrics` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Composite pipelines | custom | `Pipeline`, `ColumnTransformer`, `FeatureUnion` | `linfa::Pipeline` | `Pipeline` (Spark/Tribuo) | `Pipeline`, `ColumnTransformer`, `FeatureUnion`, `FrozenEstimator` |
| CV splitters & search | `KFold` | `KFold`, `StratifiedKFold`, `GridSearchCV`, `HalvingGridSearchCV` | `KFold` | `CrossValidation` | All 15 `BaseCrossValidator` splitters, `GridSearchCV`, `Halving*SearchCV` |
| Classification & regression metrics | `Accuracy`, `MSE` | `sklearn.metrics.*` | `ConfusionMatrix` | `Evaluation` | `MlMetrics` (classification, ranking, regression, deviance) |
| Calibration & inspection | Platt scaling | `CalibratedClassifierCV`, `permutation_importance` | custom | `Calibrator` | `CalibratedClassifierCV`, `InspectionOps` |
| Synthetic & benchmark datasets | `data::Load` | `sklearn.datasets.*` | `linfa-datasets` | `DatasetFactory` | `SklearnDatasets` (`load_*`, `fetch_*`, `make_*`) |

## 10.2 Contract Matrix

| Component | Complexity | Ownership & State | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `Pipeline::fit` / `predict` | Sum of step complexities | Owns `step_dag_` (`$graph[PipelineStepNode]`) | `fit` mutates the estimator; `predict`/`transform` concurrent-safe | `MlError` (`E9600` if unfitted) |
| `ColumnTransformer::transform` | `O(sum(transformer_cost))` | Routes column slices via `route_dag_` | Concurrent-safe after `fit` | `MlError::DimensionMismatchError` (missing column) |
| `GridSearchCV::fit` | `O(\|grid\| · n_splits · fit_cost)` | Clones unfitted estimator per `(candidate, fold)` via `$pl` | Parallel across folds/candidates on `$tc`; mutating at root | `MlEvalError::ERR_MLEVAL_ALL_FITS_FAILED`, `ERR_MLEVAL_INVALID_PARAM_GRID` |
| `HalvingGridSearchCV::fit` | `O(log_factor(N) · fit_cost)` | Tracks brackets in `$tree[CandidateBracketNode]` | Parallel within each resource rung | `MlEvalError` |
| `MlMetrics::roc_auc_score` | `O(n log n)` | Pure; allocates sorted score buffer | Thread-safe | `MlEvalError::ERR_MLEVAL_UNDEFINED_METRIC` (single-class `y_true`) |
| `InspectionOps::permutation_importance` | `O(n_repeats · d · predict_cost)` | Pure over `&estimator` | Parallel across features/repeats | `MlError` |

## 10.3 Edge Cases & Leakage Invariants

1. **Leak-free preprocessing in CV**: always wrap `StandardScaler` / `SimpleImputer` / `TargetEncoder` inside `Pipeline` before passing to `cross_val_score` or `GridSearchCV`; fitting a scaler on full `X` before splitting leaks test statistics.
2. **`TimeSeriesSplit` ordering**: never set `shuffle: true` with temporal data; `gap > 0` skips `gap` samples between train end and test start to prevent autocorrelation leakage.
3. **`StratifiedKFold` minimum class count**: `n_splits` cannot exceed the smallest class count in `y`; otherwise construction/split fails with `ERR_MLEVAL_INVALID_SPLIT`.
4. **`roc_auc_score` on single-class fold**: if a CV fold contains only one class in `y_true`, `roc_auc_score` is undefined and fails with `ERR_MLEVAL_UNDEFINED_METRIC`; use `StratifiedKFold` for imbalanced binary targets.
5. **`FrozenEstimator` & `FreezePipelineForPpl`**: wrapping a fitted `Pipeline` in `FreezePipelineForPpl::freeze` coerces it to `$static` with `"ml::"` lane prefix so `$ppl` hybrid DL+ML models never accidentally mutate or differentiate through classical steps.

## 10.4 Worked Example — Leak-Free `Pipeline` + `StratifiedKFold` + `GridSearchCV` + `MlMetrics`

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

## 10.5 Performance, Platform & Test Guidance

- **Parallel CV Dispatch**: `GridSearchCV`, `RandomizedSearchCV`, and `cross_validate` dispatch independent `(fold, candidate)` fits across `$tc` `$p1` worker lanes using `clone_unfitted()`.
- **Testing & Benchmarks**:
  - **Stratification & group disjointness**: assert train/test index intersections are empty for all 15 splitters, and group IDs never cross folds in `GroupKFold`/`StratifiedGroupKFold`.
  - **Metric edge cases**: test `precision_score`/`f1_score` with zero positive predictions, `log_loss` with extreme probabilities `[0.0, 1.0]` clipping, and `roc_auc_score` vs `average_precision_score`.
  - **Benchmarks**: measure `GridSearchCV` speedup from 1 to $N$ `$tc` workers and `ColumnTransformer` throughput on mixed numeric+categorical `DataFrame`s.
## 10.6 Parity extensions, tests and "Not provided"

| Capability | Python (scikit-learn / torchmetrics / HF `evaluate`) | Java (Weka/Tribuo/Smile) | Rust (linfa/smartcore) | Vetra |
| :--- | :--- | :--- | :--- | :--- |
| Multi-metric search with refit policy | `GridSearchCV(scoring={..}, refit=)` | `Evaluator` | n/a | `SearchOptions.refit`, `CvResults` (Section 6.2) |
| Clustering/ranking/pairwise metrics | `sklearn.metrics.cluster`, `ndcg_score` | `ClusteringEvaluator` | partial | Section 7.1-7.4 |
| Distribution-based search | `scipy.stats` distributions | n/a | n/a | `SearchSpace` |
| Metadata routing | `set_fit_request` | n/a | n/a | PENDING R2-E3-04 (`step__param` dict) |
| Scorer registry | `get_scorer_names` | n/a | n/a | Section 7.7 |

**Not provided**: scikit-learn `sklearn.utils.*` helpers (owned by `std-ml-library.md`), `joblib` memory/parallel backends (replaced by `$pl` + `memory` option), pickle-based persistence of searches (use `save_vml`, [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md)), torchmetrics object-detection mAP/IoU, BLEU/ROUGE/FID/PSNR/SSIM (domain metrics live in [`std-dl-domains-vision-text-audio-library.md`](std-dl-domains-vision-text-audio-library.md)), `matplotlib` figure objects (Section 7.5), `load_boston` (removed upstream for ethics; N-A), `fetch_mldata` (defunct), `fetch_california_housing` network mirror aside.

```vetra
$test: "metrics_roc_auc_single_class_is_typed_error" {
    $match: MlMetrics::roc_auc_score(&[1i64, 1i64, 1i64], &Mat[float64]::from_col([0.2, 0.5, 0.9]), "raise") {
        Err(e) => assert_eq(e, MlEvalError::ERR_MLEVAL_UNDEFINED_METRIC),
        Ok(_)  => $fail("single-class roc_auc must fail"),
    }
}

$test: "metrics_f1_zero_division_policy" {
    # no positive predictions: precision undefined -> zero_division decides
    assert_eq(MlMetrics::precision_score_with(&[1i64, 0i64], &[0i64, 0i64], "binary", ZeroDivision::One), 1.0);
    assert_eq(MlMetrics::precision_score_with(&[1i64, 0i64], &[0i64, 0i64], "binary", ZeroDivision::Zero), 0.0);
}

$test: "splitters_time_series_no_leakage" {
    $var: TimeSeriesSplit cv <- TimeSeriesSplit::new(4u, None, 2u);
    $for (tr, te) in cv.split(&x100, None, None)? { assert_true(tr.max() + 2usize < te.min()); }
}

$bench: "grid_search_cv_12_candidates_5_folds"(iterations: 5, warmup: 1) {
    black_box(GridSearchCV::new_with(pipe.clone(), grid.clone(), StratifiedKFold::new(5u, true, Some(1u64)), SearchOptions{}).fit(&x_tr, &y_tr, None));
}
```

- **Cross-links**: [`std-ml-library.md`](std-ml-library.md), [`std-ml-preprocessing-features-library.md`](std-ml-preprocessing-features-library.md), [`std-ml-linear-svm-neighbors-library.md`](std-ml-linear-svm-neighbors-library.md).


## Additional source libraries: experiment tracking (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `dvc` | data and model version control | file versioning of lakehouse snapshots plus content hashes |
| `comet-ml` | experiment tracking service client | tracking calls of the eval pipelines module (log metric, param, artifact) |
| `evidently` | data and model monitoring reports | evaluation metrics plus charts |
| `deepeval` | evaluation of language model outputs | evaluation harness of the eval pipelines module |
| `ragas` | evaluation of retrieval augmented generation | same evaluation harness (retrieval metrics over `vector_index` results) |
| `lm-eval` | benchmark harness for language models | evaluation harness |
| `promptfoo` | prompt regression tests | test runner plus evaluation harness |
| `inspect-ai` | evaluation framework for language models | evaluation harness |
