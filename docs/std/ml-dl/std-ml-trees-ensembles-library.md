# ML PACKAGE MEMBER: DECISION TREES, ENSEMBLES, MULTI-OUTPUT, SEMI-SUPERVISED & MLP/RBM ($std::ml::tree, ensemble, multiclass, multioutput, semi_supervised, dummy, neural_network)

- **NOTE**: Member #4 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-ml-library.md`](std-ml-library.md), `$default` scope). Backed natively by **`$tree` & `$trees` containers** ([`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md)), **`$graph` (`StaticCsrGraph` / `DAG`)** ([`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md)), [`FeatureHistogramSplitter`](../core/std-algo-library.md), `$buf` SIMD 256-bin histogram slabs in `$vmem.$tier0_cache`, `$worker_pool` parallel tree ensembles, and **`$EnsembleFitFSM` (`$stmac`)**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. DECISION TREES & TREE STRUCTURE EXPORT (`$std::ml::tree`)

```vetra
$struct: DecisionNodePayload {
    $var: feature: i64;
    $var: threshold: float64;
    $var: impurity: float64;
    $var: n_node_samples: usize;
    $var: weighted_n_node_samples: float64;
    $var: value: Tensor[float64];
    $var: is_leaf: bool;
}

$struct: HistNodePayload {
    $var: feature_idx: i64;
    $var: bin_threshold: uint16;
    $var: num_threshold: float64;
    $var: missing_go_left: bool;
    $var: categorical_bitset: uint64;
    $var: gain: float64;
    $var: leaf_value: float64;
}

$struct: DiffusionEdge { $var: weight: float64; }
$struct: ChainDepEdge { $var: order_idx: usize; }
$struct: EnsembleStageEdge { $var: stage_name: String; $var: fold_idx: u32; }

$struct: TreeStruct {
    $field: $tree[DecisionNodePayload] nodes;     # Native $vmem-backed $tree container (.vtr serializable)
    usize node_count;
    usize max_depth;
    $mtd: "children_left"($self_ref) -> $arr[i64];
    $mtd: "children_right"($self_ref) -> $arr[i64];
    $mtd: "feature"($self_ref) -> $arr[i64];
    $mtd: "threshold"($self_ref) -> $arr[float64];
    $mtd: "impurity"($self_ref) -> $arr[float64];
    $mtd: "n_node_samples"($self_ref) -> $arr[usize];
    $mtd: "value"($self_ref) -> Tensor[float64];
}

$cls: "DecisionTreeClassifier" {
    $field: $tree[DecisionNodePayload] tree_container_; $field: TreeStruct tree_; $field: $arr[i64] classes_; $field: $arr[float64] feature_importances_;
    $mtd: "new"(str criterion <- "gini", str splitter <- "best", Option[usize] max_depth <- None, usize min_samples_split <- 2u, usize min_samples_leaf <- 1u, float64 ccp_alpha <- 0.0, Option[u64] random_state <- None) -> DecisionTreeClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> DecisionTreeClassifier;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "apply"($self_ref, &Mat[float64] X) -> $arr[usize];
    $mtd: "cost_complexity_pruning_path"($self_ref, &Mat[float64] X, &$arr[i64] y) -> ($arr[float64] ccp_alphas, $arr[float64] impurities);
}

$cls: "DecisionTreeRegressor" {
    $field: $tree[DecisionNodePayload] tree_container_; $field: TreeStruct tree_; $field: $arr[float64] feature_importances_;
    $mtd: "new"(str criterion <- "squared_error", str splitter <- "best", Option[usize] max_depth <- None, usize min_samples_split <- 2u, usize min_samples_leaf <- 1u, float64 ccp_alpha <- 0.0) -> DecisionTreeRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> DecisionTreeRegressor;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64];
    $mtd: "apply"($self_ref, &Mat[float64] X) -> $arr[usize];
}

$cls: "ExtraTreeClassifier" { $field: $tree[DecisionNodePayload] tree_container_; $mtd: "new"(str criterion <- "gini", Option[usize] max_depth <- None) -> ExtraTreeClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> ExtraTreeClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "ExtraTreeRegressor" { $field: $tree[DecisionNodePayload] tree_container_; $mtd: "new"(str criterion <- "squared_error", Option[usize] max_depth <- None) -> ExtraTreeRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> ExtraTreeRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$fn: "export_text"(const &$tree[DecisionNodePayload] tree, Option[&$list[String]] feature_names <- None, usize max_depth <- 10u) -> String;
$fn: "export_graphviz"(const &$tree[DecisionNodePayload] tree, Option[&$list[String]] feature_names <- None, bool filled <- true) -> String;
```

---

# 2. RANDOM FORESTS, BOOSTING, HISTOGRAM GBDT, VOTING, STACKING & ISOLATION FOREST (`$std::ml::ensemble`)

```vetra
$cls: "RandomForestClassifier" {
    $field: $trees[DecisionTreeClassifier] estimators_; $field: $arr[float64] feature_importances_; $field: Option[float64] oob_score_;
    $mtd: "new"(usize n_estimators <- 100u, str criterion <- "gini", Option[usize] max_depth <- None, str max_features <- "sqrt", bool bootstrap <- true, bool oob_score <- false) -> RandomForestClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> RandomForestClassifier;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "RandomForestRegressor" {
    $field: $trees[DecisionTreeRegressor] estimators_; $field: $arr[float64] feature_importances_; $field: Option[float64] oob_score_;
    $mtd: "new"(usize n_estimators <- 100u, str criterion <- "squared_error", Option[usize] max_depth <- None, float64 max_features <- 1.0, bool oob_score <- false) -> RandomForestRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> RandomForestRegressor;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64];
}

$cls: "ExtraTreesClassifier" { $field: $trees[ExtraTreeClassifier] estimators_; $field: $arr[float64] feature_importances_; $mtd: "new"(usize n_estimators <- 100u, Option[usize] max_depth <- None) -> ExtraTreesClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> ExtraTreesClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "ExtraTreesRegressor" { $field: $trees[ExtraTreeRegressor] estimators_; $field: $arr[float64] feature_importances_; $mtd: "new"(usize n_estimators <- 100u, Option[usize] max_depth <- None) -> ExtraTreesRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> ExtraTreesRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$cls: "GradientBoostingClassifier" {
    $field: $trees[DecisionTreeRegressor] estimators_; $field: $arr[float64] train_score_; $field: $arr[float64] feature_importances_;
    $mtd: "new"(str loss <- "log_loss", float64 learning_rate <- 0.1, usize n_estimators <- 100u, float64 subsample <- 1.0, usize max_depth <- 3u) -> GradientBoostingClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> GradientBoostingClassifier;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "staged_predict_proba"($self_ref, &Mat[float64] X) -> $list[Mat[float64]];
}

$cls: "GradientBoostingRegressor" {
    $field: $trees[DecisionTreeRegressor] estimators_; $field: $arr[float64] train_score_; $field: $arr[float64] feature_importances_;
    $mtd: "new"(str loss <- "squared_error", float64 learning_rate <- 0.1, usize n_estimators <- 100u, usize max_depth <- 3u, float64 alpha <- 0.9) -> GradientBoostingRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> GradientBoostingRegressor;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64];
    $mtd: "staged_predict"($self_ref, &Mat[float64] X) -> $list[$arr[float64]];
}

$cls: "HistGradientBoostingClassifier" { # LightGBM-style 256-bin histogram GBDT using $trees & $buf in $vmem.$tier0_cache
    $field: $trees[HistNodePayload] forest_; $field: $buf[uint64:256] hist_bins_; $field: u32 n_iter_; $field: bool is_categorical_;
    $mtd: "new"(str loss <- "log_loss", float64 learning_rate <- 0.1, u32 max_iter <- 100u, usize max_leaf_nodes <- 31u, float64 l2_regularization <- 0.0, Option[$arr[i8]] monotonic_cst <- None) -> HistGradientBoostingClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> HistGradientBoostingClassifier;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "HistGradientBoostingRegressor" {
    $field: $trees[HistNodePayload] forest_; $field: $buf[uint64:256] hist_bins_; $field: u32 n_iter_;
    $mtd: "new"(str loss <- "squared_error", float64 learning_rate <- 0.1, u32 max_iter <- 100u, usize max_leaf_nodes <- 31u, float64 quantile <- 0.5, Option[$arr[i8]] monotonic_cst <- None) -> HistGradientBoostingRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> HistGradientBoostingRegressor;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64];
}

$cls: "AdaBoostClassifier" { $field: $trees[DecisionTreeClassifier] estimators_; $mtd: "new"(usize n_estimators <- 50u, float64 learning_rate <- 1.0) -> AdaBoostClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> AdaBoostClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "AdaBoostRegressor" { $field: $trees[DecisionTreeRegressor] estimators_; $mtd: "new"(usize n_estimators <- 50u, float64 learning_rate <- 1.0, str loss <- "linear") -> AdaBoostRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> AdaBoostRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "BaggingClassifier" { $field: $trees[BaseEstimator] estimators_; $mtd: "new"[E: ClassifierMixin](Option[E] estimator <- None, usize n_estimators <- 10u) -> BaggingClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> BaggingClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "BaggingRegressor" { $field: $trees[BaseEstimator] estimators_; $mtd: "new"[E: RegressorMixin](Option[E] estimator <- None, usize n_estimators <- 10u) -> BaggingRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> BaggingRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$cls: "VotingClassifier" { $mtd: "new"(&$list[(String, BaseEstimator)] estimators, str voting <- "hard", Option[$arr[float64]] weights <- None) -> VotingClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> VotingClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "VotingRegressor" { $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[$arr[float64]] weights <- None) -> VotingRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> VotingRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "StackingClassifier" { $field: $graph[EnsembleStageEdge] stacking_dag_; $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[BaseEstimator] final_estimator <- None, u32 cv <- 5u) -> StackingClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> StackingClassifier; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "StackingRegressor" { $field: $graph[EnsembleStageEdge] stacking_dag_; $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[BaseEstimator] final_estimator <- None, u32 cv <- 5u) -> StackingRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> StackingRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$cls: "IsolationForest" { $field: $trees[ExtraTreeRegressor] estimators_; $mtd: "new"(usize n_estimators <- 100u, str contamination <- "auto") -> IsolationForest; $mtd: "fit"($self_mut, &Mat[float64] X) -> IsolationForest; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; $mtd: "score_samples"($self_ref, &Mat[float64] X) -> $arr[float64]; $mtd: "decision_function"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "RandomTreesEmbedding" { $field: $trees[ExtraTreeClassifier] estimators_; $mtd: "new"(usize n_estimators <- 100u, usize max_depth <- 5u) -> RandomTreesEmbedding; $mtd: "fit"($self_mut, &Mat[float64] X) -> RandomTreesEmbedding; $mtd: "transform"($self_ref, &Mat[float64] X) -> SparseMat[float64]; }
```

---

# 3. MULTI-CLASS/OUTPUT META-ESTIMATORS, SEMI-SUPERVISED, DUMMY & MLP/RBM (`$std::ml::multiclass`, `multioutput`, `semi_supervised`, `dummy`, `neural_network`)

```vetra
$cls: "OneVsRestClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator) -> OneVsRestClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> OneVsRestClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "OneVsOneClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator) -> OneVsOneClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> OneVsOneClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "OutputCodeClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, float64 code_size <- 1.5) -> OutputCodeClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> OutputCodeClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }

$cls: "MultiOutputRegressor" { $mtd: "new"[E: RegressorMixin](E estimator) -> MultiOutputRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> MultiOutputRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "MultiOutputClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator) -> MultiOutputClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[i64] Y) -> MultiOutputClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[i64]; }
$cls: "ClassifierChain" { $field: $graph[ChainDepEdge] dependency_dag_; $mtd: "new"[E: ClassifierMixin](E base_estimator, str order <- "None") -> ClassifierChain; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[i64] Y) -> ClassifierChain; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[i64]; }
$cls: "RegressorChain" { $field: $graph[ChainDepEdge] dependency_dag_; $mtd: "new"[E: RegressorMixin](E base_estimator) -> RegressorChain; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> RegressorChain; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; }

$cls: "LabelPropagation" { $field: $graph[DiffusionEdge] affinity_graph_; $mtd: "new"(str kernel <- "rbf", float64 gamma <- 20.0, u32 n_neighbors <- 7u) -> LabelPropagation; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> LabelPropagation; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "LabelSpreading" { $field: $graph[DiffusionEdge] affinity_graph_; $mtd: "new"(str kernel <- "rbf", float64 gamma <- 20.0, float64 alpha <- 0.2) -> LabelSpreading; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> LabelSpreading; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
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

$struct: $state_ens_init          { $var: n_estimators: usize; }
$struct: $state_ens_bootstrapping { $var: sample_seed: uint64; }
$struct: $state_ens_growing_trees { $var: trees_built: usize; $var: max_depth: usize; }
$struct: $state_ens_pruning       { $var: ccp_alpha: float64; }
$struct: $state_ens_oob_scoring   { $var: oob_score: float64; }
$struct: $state_ens_fitted        { $var: total_nodes: uint64; }
$struct: $state_ens_failed        { $var: err_msg: string; }

$stmac: $EnsembleFitFSM {
    $states: [
        $state_ens_init, $state_ens_bootstrapping, $state_ens_growing_trees,
        $state_ens_pruning, $state_ens_oob_scoring, $state_ens_fitted, $state_ens_failed
    ];
    $initial: $state_ens_init;
    $transitions: [
        $state_ens_init -> $state_ens_bootstrapping,
        $state_ens_bootstrapping -> $state_ens_growing_trees,
        $state_ens_growing_trees -> $state_ens_pruning,
        $state_ens_growing_trees -> $state_ens_oob_scoring,
        $state_ens_pruning -> $state_ens_fitted,
        $state_ens_oob_scoring -> $state_ens_fitted,
        $state_ens_growing_trees -> $state_ens_failed
    ];
}

$export: {
    DecisionNodePayload, HistNodePayload, DiffusionEdge, ChainDepEdge, EnsembleStageEdge,
    TreeStruct, DecisionTreeClassifier, DecisionTreeRegressor, ExtraTreeClassifier, ExtraTreeRegressor, export_text, export_graphviz,
    RandomForestClassifier, RandomForestRegressor, ExtraTreesClassifier, ExtraTreesRegressor,
    GradientBoostingClassifier, GradientBoostingRegressor, HistGradientBoostingClassifier, HistGradientBoostingRegressor,
    AdaBoostClassifier, AdaBoostRegressor, BaggingClassifier, BaggingRegressor,
    VotingClassifier, VotingRegressor, StackingClassifier, StackingRegressor, IsolationForest, RandomTreesEmbedding,
    OneVsRestClassifier, OneVsOneClassifier, OutputCodeClassifier,
    MultiOutputRegressor, MultiOutputClassifier, ClassifierChain, RegressorChain,
    LabelPropagation, LabelSpreading, SelfTrainingClassifier, DummyClassifier, DummyRegressor,
    MLPClassifier, MLPRegressor, BernoulliRBM, SklearnDlBridge,
    $EnsembleFitFSM, $state_ens_init, $state_ens_bootstrapping, $state_ens_growing_trees,
    $state_ens_pruning, $state_ens_oob_scoring, $state_ens_fitted, $state_ens_failed
};
```

---

# 4. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 4.1 Cross-Language Parity Map

| Capability | C / C++ (XGBoost / LightGBM / Ranger) | Python (scikit-learn) | Rust (`smartcore` / `linfa-trees`) | Java (Smile / Tribuo / XGBoost4J) | Vetra `$std::ml::tree` / `ensemble` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Decision trees & pruning | `mlpack::DecisionTree` | `DecisionTreeClassifier`, `ExtraTree*`, `ccp_alpha` | `linfa_trees::DecisionTree` | `DecisionTree` | `DecisionTreeClassifier`, `DecisionTreeRegressor`, `ExtraTree*` (`$tree`) |
| Bagging & Random Forests | `ranger` | `RandomForest*`, `ExtraTrees*`, `Bagging*` | `RandomForestClassifier` | `RandomForest` | `RandomForest*`, `ExtraTrees*`, `Bagging*` (`$trees`) |
| Histogram GBDT | `LightGBM` (256-bin) | `HistGradientBoostingClassifier`, `Regressor` | custom | `GradientTreeBoost` | `HistGradientBoostingClassifier`, `Regressor` (`$buf[uint64:256]`) |
| Meta-ensembles & chains | custom | `Voting*`, `Stacking*`, `ClassifierChain` | custom | `Ensemble` | `Voting*`, `Stacking*` (`$graph`), `ClassifierChain`, `OneVsRestClassifier` |
| Semi-supervised & MLP | custom | `LabelPropagation`, `MLPClassifier`, `BernoulliRBM` | custom | `MLP` | `LabelPropagation`, `LabelSpreading`, `MLPClassifier`, `SklearnDlBridge` |

## 4.2 Contract Matrix

| Component | Fit Complexity | Predict Complexity | Ownership (`$vmem` / `$tree`) | Thread-Safety |
| :--- | :--- | :--- | :--- | :--- |
| `DecisionTreeClassifier` / `Regressor` | `O(n d log n)` | `O(m · depth)` | Owns `$tree[DecisionNodePayload]` | `fit` `&mut self`; `predict` concurrent-safe |
| `RandomForest*` / `ExtraTrees*` | `O(T · n_sub · d_sub log n)` | `O(m · T · depth)` | Owns `$trees[DecisionTree*]` | Trees built in parallel on `$worker_pool`; `predict` concurrent-safe |
| `HistGradientBoosting*` | `O(max_iter · n · d)` (256-bin `$buf`) | `O(m · max_iter · depth)` | Owns `$trees[HistNodePayload]` + `$tier0_cache` `$buf[uint64:256]` | Histogram accumulation parallelized across `$worker_pool` |
| `StackingClassifier` / `Regressor` | `O(cv · sum(base_fit) + final_fit)` | `O(sum(base_pred) + final_pred)` | Owns `$graph[EnsembleStageEdge]` | Base estimators fit in parallel; `predict` concurrent-safe |
| `IsolationForest` | `O(T · psi log psi)` (`psi = 256`) | `O(m · T · log psi)` | Owns `$trees[ExtraTreeRegressor]` | `predict` / `score_samples` concurrent-safe |
| `MLPClassifier` / `Regressor` | `O(epochs · n · sum(layer_ops))` | `O(m · sum(layer_ops))` | Owns `coefs_`, `intercepts_` | `partial_fit` `&mut self`; `predict` concurrent-safe |

## 4.3 Edge Cases & Invariants

1. **OOB score requires `bootstrap: true`**: setting `oob_score: true` with `bootstrap: false` on `RandomForest*` raises `MlError`; with small `n_estimators` (`< 10`), some samples may never be out-of-bag, producing a warning.
2. **Missing values (`NaN`)**: `HistGradientBoosting*` natively handles `NaN` via `HistNodePayload::missing_go_left` learned per split; classic `DecisionTree*` and `RandomForest*` reject `NaN` unless imputed first.
3. **Monotonic constraints (`monotonic_cst`)**: length of `monotonic_cst` (`-1`, `0`, `+1`) must equal `X.cols()`; mismatch raises `MlError`.
4. **Tree serialization (`.vtr` / `.vml`)**: `$tree[DecisionNodePayload]` and `$trees[*]` serialize deterministically without Python `pickle` or unsafe pointers.
5. **Hybrid ML+DL Bridge (`SklearnDlBridge`)**: `wrap_frozen_ml_as_ppl_expert` freezes fitted GBDT/RF ensembles as `$static` `"ml::*"` experts so `$ppl` MoE graphs never backpropagate through non-differentiable tree splits.

## 4.4 Worked Example — `RandomForestClassifier` (OOB) + `HistGradientBoostingClassifier` + `export_text`

```vetra
$import: { $std::ml; }

$fn: train_tree_ensembles(&Mat[float64] X_tr, &$arr[i64] y_tr, &Mat[float64] X_te) -> Result[void, MlError] {
    # 1. Random Forest with OOB validation
    $var: RandomForestClassifier rf <- RandomForestClassifier::new(100u, "gini", Some(12u), "sqrt", true, true);
    rf.fit(&X_tr, &y_tr, None);
    assert_true(rf.oob_score_.is_some());

    # 2. Histogram GBDT with L2 regularization and monotonic constraint
    $var: HistGradientBoostingClassifier hgb <- HistGradientBoostingClassifier::new("log_loss", 0.1, 100u, 31u, 1.0, None);
    hgb.fit(&X_tr, &y_tr);
    $var: Mat[float64] probs <- hgb.predict_proba(&X_te);
    assert_eq(probs.rows(), X_te.rows());
    $ret Ok(());
}
```

## 4.5 Performance, Platform & Test Guidance

- **L1/Cache-Resident Histograms**: `HistGradientBoosting*` pins 256-bin gradient/hessian histograms (`$buf[uint64:256]`) in `$vmem.$tier0_cache` and subtracts sibling histograms (`parent - left = right`) to halve bin-building work.
- **Testing & Benchmarks**:
  - **Invariants**: verify `feature_importances_.sum() ≈ 1.0` (when tree has splits), `predict_proba` rows sum to `1.0`, and `monotonic_cst = [+1, ...]` yields non-decreasing predictions when feature 0 increases.
  - **Benchmarks**: measure `HistGradientBoostingClassifier` vs `RandomForestClassifier` fit/predict throughput across `n = 10^4..10^6` rows.
- **Cross-links**: [`std-ml-library.md`](std-ml-library.md), [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md), [`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md).

