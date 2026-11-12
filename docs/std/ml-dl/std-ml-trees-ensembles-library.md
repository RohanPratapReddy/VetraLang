# ML PACKAGE MEMBER: DECISION TREES, ENSEMBLES, MULTI-OUTPUT, SEMI-SUPERVISED & MLP/RBM ($std::ml::tree, ensemble, multiclass, multioutput, semi_supervised, dummy, neural_network)

- **NOTE**: Member #4 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-ml-library.md`](std-ml-library.md), `$default` scope). Backed natively by [`FeatureHistogramSplitter`](../core/std-algo-library.md), SIMD 256-bin histogram builders, and `$worker_pool` parallel tree ensembles.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. DECISION TREES & TREE STRUCTURE EXPORT (`$std::ml::tree`)

```vetra
$struct: TreeStruct {
    usize node_count;
    usize max_depth;
    $arr[i64] children_left;
    $arr[i64] children_right;
    $arr[i64] feature;
    $arr[float64] threshold;
    $arr[float64] impurity;
    $arr[usize] n_node_samples;
    Tensor[float64] value;
}

$cls: "DecisionTreeClassifier" {
    $field: TreeStruct tree_; $field: $arr[i64] classes_; $field: $arr[float64] feature_importances_;
    $mtd: "new"(str criterion <- "gini", str splitter <- "best", Option[usize] max_depth <- None, usize min_samples_split <- 2u, usize min_samples_leaf <- 1u, float64 ccp_alpha <- 0.0, Option[u64] random_state <- None) -> DecisionTreeClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> DecisionTreeClassifier;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "apply"($self_ref, &Mat[float64] X) -> $arr[usize];
    $mtd: "cost_complexity_pruning_path"($self_ref, &Mat[float64] X, &$arr[i64] y) -> ($arr[float64] ccp_alphas, $arr[float64] impurities);
}

$cls: "DecisionTreeRegressor" {
    $field: TreeStruct tree_; $field: $arr[float64] feature_importances_;
    $mtd: "new"(str criterion <- "squared_error", str splitter <- "best", Option[usize] max_depth <- None, usize min_samples_split <- 2u, usize min_samples_leaf <- 1u, float64 ccp_alpha <- 0.0) -> DecisionTreeRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> DecisionTreeRegressor;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64];
    $mtd: "apply"($self_ref, &Mat[float64] X) -> $arr[usize];
}

$cls: "ExtraTreeClassifier" { $mtd: "new"(str criterion <- "gini", Option[usize] max_depth <- None) -> ExtraTreeClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> ExtraTreeClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "ExtraTreeRegressor" { $mtd: "new"(str criterion <- "squared_error", Option[usize] max_depth <- None) -> ExtraTreeRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> ExtraTreeRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$fn: "export_text"(const &TreeStruct tree, Option[&$list[String]] feature_names <- None, usize max_depth <- 10u) -> String;
$fn: "export_graphviz"(const &TreeStruct tree, Option[&$list[String]] feature_names <- None, bool filled <- true) -> String;
```

---

# 2. RANDOM FORESTS, BOOSTING, HISTOGRAM GBDT, VOTING, STACKING & ISOLATION FOREST (`$std::ml::ensemble`)

```vetra
$cls: "RandomForestClassifier" {
    $field: $list[DecisionTreeClassifier] estimators_; $field: $arr[float64] feature_importances_; $field: Option[float64] oob_score_;
    $mtd: "new"(usize n_estimators <- 100u, str criterion <- "gini", Option[usize] max_depth <- None, str max_features <- "sqrt", bool bootstrap <- true, bool oob_score <- false) -> RandomForestClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> RandomForestClassifier;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "RandomForestRegressor" {
    $field: $list[DecisionTreeRegressor] estimators_; $field: $arr[float64] feature_importances_; $field: Option[float64] oob_score_;
    $mtd: "new"(usize n_estimators <- 100u, str criterion <- "squared_error", Option[usize] max_depth <- None, float64 max_features <- 1.0, bool oob_score <- false) -> RandomForestRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> RandomForestRegressor;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64];
}

$cls: "ExtraTreesClassifier" { $field: $arr[float64] feature_importances_; $mtd: "new"(usize n_estimators <- 100u, Option[usize] max_depth <- None) -> ExtraTreesClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> ExtraTreesClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "ExtraTreesRegressor" { $field: $arr[float64] feature_importances_; $mtd: "new"(usize n_estimators <- 100u, Option[usize] max_depth <- None) -> ExtraTreesRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> ExtraTreesRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$cls: "GradientBoostingClassifier" {
    $field: $arr[float64] train_score_; $field: $arr[float64] feature_importances_;
    $mtd: "new"(str loss <- "log_loss", float64 learning_rate <- 0.1, usize n_estimators <- 100u, float64 subsample <- 1.0, usize max_depth <- 3u) -> GradientBoostingClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> GradientBoostingClassifier;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "staged_predict_proba"($self_ref, &Mat[float64] X) -> $list[Mat[float64]];
}

$cls: "GradientBoostingRegressor" {
    $field: $arr[float64] train_score_; $field: $arr[float64] feature_importances_;
    $mtd: "new"(str loss <- "squared_error", float64 learning_rate <- 0.1, usize n_estimators <- 100u, usize max_depth <- 3u, float64 alpha <- 0.9) -> GradientBoostingRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> GradientBoostingRegressor;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64];
    $mtd: "staged_predict"($self_ref, &Mat[float64] X) -> $list[$arr[float64]];
}

$cls: "HistGradientBoostingClassifier" { # LightGBM-style 256-bin histogram GBDT with native NaN & categorical splits
    $field: u32 n_iter_; $field: bool is_categorical_;
    $mtd: "new"(str loss <- "log_loss", float64 learning_rate <- 0.1, u32 max_iter <- 100u, usize max_leaf_nodes <- 31u, float64 l2_regularization <- 0.0, Option[$arr[i8]] monotonic_cst <- None) -> HistGradientBoostingClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> HistGradientBoostingClassifier;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "HistGradientBoostingRegressor" {
    $field: u32 n_iter_;
    $mtd: "new"(str loss <- "squared_error", float64 learning_rate <- 0.1, u32 max_iter <- 100u, usize max_leaf_nodes <- 31u, float64 quantile <- 0.5, Option[$arr[i8]] monotonic_cst <- None) -> HistGradientBoostingRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> HistGradientBoostingRegressor;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64];
}

$cls: "AdaBoostClassifier" { $mtd: "new"(usize n_estimators <- 50u, float64 learning_rate <- 1.0) -> AdaBoostClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> AdaBoostClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "AdaBoostRegressor" { $mtd: "new"(usize n_estimators <- 50u, float64 learning_rate <- 1.0, str loss <- "linear") -> AdaBoostRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> AdaBoostRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "BaggingClassifier" { $mtd: "new"[E: ClassifierMixin](Option[E] estimator <- None, usize n_estimators <- 10u) -> BaggingClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> BaggingClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "BaggingRegressor" { $mtd: "new"[E: RegressorMixin](Option[E] estimator <- None, usize n_estimators <- 10u) -> BaggingRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> BaggingRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$cls: "VotingClassifier" { $mtd: "new"(&$list[(String, BaseEstimator)] estimators, str voting <- "hard", Option[$arr[float64]] weights <- None) -> VotingClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> VotingClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "VotingRegressor" { $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[$arr[float64]] weights <- None) -> VotingRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> VotingRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "StackingClassifier" { $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[BaseEstimator] final_estimator <- None, u32 cv <- 5u) -> StackingClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> StackingClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "StackingRegressor" { $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[BaseEstimator] final_estimator <- None, u32 cv <- 5u) -> StackingRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> StackingRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$cls: "IsolationForest" { $mtd: "new"(usize n_estimators <- 100u, str contamination <- "auto") -> IsolationForest; $mtd: "fit"($self_mut, &Mat[float64] X) -> IsolationForest; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; $mtd: "score_samples"($self_ref, &Mat[float64] X) -> $arr[float64]; $mtd: "decision_function"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "RandomTreesEmbedding" { $mtd: "new"(usize n_estimators <- 100u, usize max_depth <- 5u) -> RandomTreesEmbedding; $mtd: "fit"($self_mut, &Mat[float64] X) -> RandomTreesEmbedding; $mtd: "transform"($self_ref, &Mat[float64] X) -> SparseMat[float64]; }
```

---

# 3. MULTI-CLASS/OUTPUT META-ESTIMATORS, SEMI-SUPERVISED, DUMMY & MLP/RBM (`$std::ml::multiclass`, `multioutput`, `semi_supervised`, `dummy`, `neural_network`)

```vetra
$cls: "OneVsRestClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator) -> OneVsRestClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> OneVsRestClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "OneVsOneClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator) -> OneVsOneClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> OneVsOneClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "OutputCodeClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, float64 code_size <- 1.5) -> OutputCodeClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> OutputCodeClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }

$cls: "MultiOutputRegressor" { $mtd: "new"[E: RegressorMixin](E estimator) -> MultiOutputRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> MultiOutputRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "MultiOutputClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator) -> MultiOutputClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[i64] Y) -> MultiOutputClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[i64]; }
$cls: "ClassifierChain" { $mtd: "new"[E: ClassifierMixin](E base_estimator, str order <- "None") -> ClassifierChain; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[i64] Y) -> ClassifierChain; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[i64]; }
$cls: "RegressorChain" { $mtd: "new"[E: RegressorMixin](E base_estimator) -> RegressorChain; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> RegressorChain; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; }

$cls: "LabelPropagation" { $mtd: "new"(str kernel <- "rbf", float64 gamma <- 20.0, u32 n_neighbors <- 7u) -> LabelPropagation; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> LabelPropagation; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "LabelSpreading" { $mtd: "new"(str kernel <- "rbf", float64 gamma <- 20.0, float64 alpha <- 0.2) -> LabelSpreading; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> LabelSpreading; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "SelfTrainingClassifier" { $mtd: "new"[E: ClassifierMixin](E base_estimator, float64 threshold <- 0.75, str criterion <- "threshold") -> SelfTrainingClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> SelfTrainingClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }

$cls: "DummyClassifier" { $mtd: "new"(str strategy <- "prior", Option[i64] constant <- None) -> DummyClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> DummyClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "DummyRegressor" { $mtd: "new"(str strategy <- "mean", float64 quantile <- 0.5) -> DummyRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> DummyRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$cls: "MLPClassifier" {
    $field: $list[Mat[float64]] coefs_; $field: $list[$arr[float64]] intercepts_; $field: $arr[float64] loss_curve_;
    $mtd: "new"(&$arr[usize] hidden_layer_sizes <- [100u], str activation <- "relu", str solver <- "adam", float64 alpha <- 0.0001, u32 max_iter <- 200u, bool early_stopping <- false) -> MLPClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> MLPClassifier;
    $mtd: "partial_fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> MLPClassifier;
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "MLPRegressor" {
    $field: $list[Mat[float64]] coefs_; $field: $list[$arr[float64]] intercepts_;
    $mtd: "new"(&$arr[usize] hidden_layer_sizes <- [100u], str activation <- "relu", str solver <- "adam", float64 alpha <- 0.0001, u32 max_iter <- 200u) -> MLPRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> MLPRegressor;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64];
}

$cls: "BernoulliRBM" {
    $field: Mat[float64] components_; $field: $arr[float64] intercept_hidden_; $field: $arr[float64] intercept_visible_;
    $mtd: "new"(usize n_components <- 256u, float64 learning_rate <- 0.1, usize batch_size <- 10u, u32 n_iter <- 10u) -> BernoulliRBM;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> BernoulliRBM;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "gibbs"($self_mut, &Mat[float64] v) -> Mat[float64];
}

# Classical ML <-> Deep Learning Bridge ($std::ml <-> $std::dl using $param/$pbuf/$preg & collision-free $ppl lanes)
$cls: "SklearnDlBridge" {
    $mtd: "mlp_classifier_to_torch_sequential"(&MLPClassifier clf) -> Any; # Converts weights into $param layers in $std::dl::Sequential
    $mtd: "mlp_regressor_to_keras_sequential"(&MLPRegressor reg) -> Any;  # Converts weights into $param Keras Dense stack
    $mtd: "lift_linear_to_param_module"(Any linear_est) -> Any;            # ParametricLift: LogisticRegression/Ridge/ElasticNet -> $param Linear in dl::*
    $mtd: "lift_gmm_to_pbuf_module"(Any gmm_est) -> Any;                  # ParametricLift: GaussianMixture means/precisions -> $param/$pbuf density layer
    $mtd: "lift_pca_to_pbuf_projection"(Any pca_est) -> Any;              # ParametricLift: PCA components_ -> frozen $pbuf projection
    $mtd: "wrap_frozen_ml_as_ppl_expert"[E: BaseEstimator](const &E fitted_est, str slot_id, str grad_policy <- "StraightThrough") -> Any; # Wraps GBDT/RF/SVM/KMeans into disjoint ml::<slot_id> $static expert for $ppl MoE
    $mtd: "wrap_dl_classifier"(Any dl_module, str optimizer <- "adamw", float64 lr <- 1e-3, u32 max_epochs <- 20u) -> Any; # BaseEstimator-compatible wrapper
    $mtd: "wrap_dl_regressor"(Any dl_module, str optimizer <- "adamw", float64 lr <- 1e-3, u32 max_epochs <- 20u) -> Any;
}

$export: {
    TreeStruct, DecisionTreeClassifier, DecisionTreeRegressor, ExtraTreeClassifier, ExtraTreeRegressor, export_text, export_graphviz,
    RandomForestClassifier, RandomForestRegressor, ExtraTreesClassifier, ExtraTreesRegressor,
    GradientBoostingClassifier, GradientBoostingRegressor, HistGradientBoostingClassifier, HistGradientBoostingRegressor,
    AdaBoostClassifier, AdaBoostRegressor, BaggingClassifier, BaggingRegressor,
    VotingClassifier, VotingRegressor, StackingClassifier, StackingRegressor, IsolationForest, RandomTreesEmbedding,
    OneVsRestClassifier, OneVsOneClassifier, OutputCodeClassifier,
    MultiOutputRegressor, MultiOutputClassifier, ClassifierChain, RegressorChain,
    LabelPropagation, LabelSpreading, SelfTrainingClassifier, DummyClassifier, DummyRegressor,
    MLPClassifier, MLPRegressor, BernoulliRBM, SklearnDlBridge
};
```

