# STANDARD MACHINE LEARNING PACKAGE SPECIFICATION ($std::ml / $std::sklearn / pkg: std-ml)

- **NOTE**: This specification defines the **`std-ml` (`$std::ml`, aliased as `$std::sklearn`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.ml" get .` or `at $env:$path::$default <- "std.sklearn" get .`).
- **NOTE**: **`std-ml`** is structured as a modular **6-file Standard Library Package Collection** providing complete **Python `scikit-learn` (`sklearn`)** class and functional parity across **Base Estimator Traits & Utils**, **Preprocessing, Imputation, Feature Extraction & Selection**, **Linear Models, GLMs, Isotonic, SVM, Kernel Approximation, Neighbors, Naive Bayes, Discriminant Analysis, Gaussian Processes & Cross-Decomposition**, **Decision Trees, Random Forests, Gradient/Histogram Boosting, Stacking/Voting Ensembles, Multi-Class/Multi-Output, Semi-Supervised, Dummy & MLP/RBM Models**, **Clustering, Biclustering, Gaussian Mixtures, Covariance Estimators, Decomposition/Matrix Factorization, Manifold Learning & Random Projections**, and **Pipelines, `ColumnTransformer`, Cross-Validation Splitters/Search, Metrics, Calibration, Model Inspection & Synthetic/Built-In Datasets**—powered natively by [`$std::linalg`](../math/std-matrix-tensor-library.md), [`$std::advmath`](../math/std-advanced-math-library.md), [`$std::dataframe`](../db/std-dataframe-library.md), [`$std::algo`](../core/std-algo-library.md), [`$std::routines`](../core/std-routines-library.md), and [`$std::flowchart`](../graphics-flow/std-flowchart-library.md). For Vetra-native model serialization (`.vml`, `.vts`, `.vtm`, `.vpl`, `.vckpt`), see [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+----------------------------------------------------------------------------------------------------------+
|  std-ml Package Architecture ($default Scope -> Linalg/AdvMath Solvers, DataFrame, AVX-512/GPU, $pl)     |
|                                                                                                          |
|  [std-ml-library.md]                     Umbrella $pkg: "std-ml", BaseEstimator/Mixins, $stmac FSM, $pl  |
|   ├── std-ml-preprocessing-features-library.md  ::preprocessing, ::impute, ::feature_extraction, ::sel   |
|   ├── std-ml-linear-svm-neighbors-library.md    ::linear_model, ::svm, ::neighbors, ::nb, ::lda, ::gp    |
|   ├── std-ml-trees-ensembles-library.md         ::tree, ::ensemble, ::multiclass, ::semi_sup, ::neural   |
|   ├── std-ml-unsupervised-manifold-library.md   ::cluster, ::mixture, ::covariance, ::decomp, ::manifold |
|   └── std-ml-eval-pipelines-datasets-library.md ::pipeline, ::compose, ::model_selection, ::metrics, ::ds|
+----------------------------------------------------------------------------------------------------------+
```

## 1. Package File Collection Layout (`std-ml`)

|   #   | Member Spec File                                                                         | `sklearn` Sub-Namespaces Exported                                                                                                                                         | Primary Domain Coverage                                                                                                                                                                                                                                                                                             |
| :---: | :--------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **1** | [`std-ml-library.md`](std-ml-library.md)                                                 | Package Umbrella (`$std::ml` / `$std::sklearn`), `base`, `utils`, `config`, `exceptions`                                                                                  | `$pkg: "std-ml"`, `BaseEstimator` & all 11 Mixin traits, `clone`, `check_is_fitted`, validation utils, `$stmac`, `$pl` CV runner                                                                                                                                                                                    |
| **2** | [`std-ml-preprocessing-features-library.md`](std-ml-preprocessing-features-library.md)   | `preprocessing`, `impute`, `feature_extraction`, `feature_selection`                                                                                                      | Scalers, encoders, splines, `SimpleImputer`/`IterativeImputer`/`KNNImputer`, `TfidfVectorizer`/`CountVectorizer`, `RFE`/`SelectFromModel`                                                                                                                                                                           |
| **3** | [`std-ml-linear-svm-neighbors-library.md`](std-ml-linear-svm-neighbors-library.md)       | `linear_model`, `isotonic`, `svm`, `kernel_ridge`, `kernel_approximation`, `neighbors`, `naive_bayes`, `discriminant_analysis`, `gaussian_process`, `cross_decomposition` | OLS/Ridge/Lasso/ElasticNet/Lars/OMP/Logistic/SGD/GLM/Huber/RANSAC/Quantile, `SVC`/`SVR`/`OneClassSVM`/`RBFSampler`/`Nystroem`, `KNeighbors*`/`LOF`/`NCA`/`KDE`, LDA/QDA/NB, `GaussianProcess*`, `PLSRegression`/`CCA`                                                                                               |
| **4** | [`std-ml-trees-ensembles-library.md`](std-ml-trees-ensembles-library.md)                 | `tree`, `ensemble`, `multiclass`, `multioutput`, `semi_supervised`, `dummy`, `neural_network`                                                                             | `DecisionTree*`, `RandomForest*`, `ExtraTrees*`, `GradientBoosting*`, `HistGradientBoosting*`, `AdaBoost*`, `Bagging*`, `Voting*`, `Stacking*`, `IsolationForest`, `OneVsRest*`, `LabelPropagation`, `MLPClassifier`/`MLPRegressor`/`BernoulliRBM`                                                                  |
| **5** | [`std-ml-unsupervised-manifold-library.md`](std-ml-unsupervised-manifold-library.md)     | `cluster`, `mixture`, `covariance`, `decomposition`, `manifold`, `random_projection`                                                                                      | `KMeans`/`MiniBatchKMeans`/`BisectingKMeans`/`DBSCAN`/`HDBSCAN`/`OPTICS`/`MeanShift`/`SpectralClustering`/`Agglomerative*`/`Birch`, `GaussianMixture`/`BayesianGaussianMixture`, `GraphicalLasso`/`LedoitWolf`/`MinCovDet`, `PCA`/`TruncatedSVD`/`NMF`/`FastICA`/`LDA`, `TSNE`/`Isomap`/`LLE`/`MDS`, JL Projections |
| **6** | [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md) | `pipeline`, `compose`, `model_selection`, `metrics`, `calibration`, `inspection`, `frozen`, `datasets`                                                                    | `Pipeline`/`FeatureUnion`/`ColumnTransformer`, all 15 CV splitters, `GridSearchCV`/`HalvingGridSearchCV`, all metrics & displays, `CalibratedClassifierCV`, `permutation_importance`/`partial_dependence`, `FrozenEstimator`, all synthetic & built-in datasets                                                     |

## 2. Declarative `$pkg` Manifest & Prelude Registration

```vetra
$pkg: {
    $name: "std-ml",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language & Machine Learning Group"],
    $license: "Apache-2.0",

    $workspace: {
        $members: [
            "std-ml-preprocessing-features-library.md",
            "std-ml-linear-svm-neighbors-library.md",
            "std-ml-trees-ensembles-library.md",
            "std-ml-unsupervised-manifold-library.md",
            "std-ml-eval-pipelines-datasets-library.md"
        ]
    },

    $dependencies: {
        "std-linalg":    "$default",  # Mat, SparseMat, Decompositions, RandomizedSvdEngine, NonNegativeMatrixSolvers, LinearPathSolvers, TorchTensor
        "std-advmath":   "$default",  # Optimize/CoordinateDescentMl/SmoQuadraticSolver, Stats/ClusteringEvalMetrics/FeatureStatScorer, BallTree/PairwiseKernelOps
        "std-dataframe": "$default",  # DataFrame/Series, SklearnDataFrameBridge (set_output="pandas")
        "std-algo":       "$default",  # FeatureHistogramSplitter, AffinityGraphBuilder, Floyd-Warshall, KDTree
        "std-graph-tree": "$default",  # $tree/$trees (Decision/Hist/CF/Dendrogram/Trie/BTree) & $graph (StaticCsrGraph/DAG/Bipartite)
        "std-routines":   "$default",  # $pl parallel CV fold workers & $tc execution
        "std-flowchart":  "$default"   # $stmac training/calibration/inference lifecycle
    },

    $prelude_exports: {
        "$std::ml": {
            "base":               "$std::ml::base",
            "preprocessing":      "$std::ml::preprocessing",
            "impute":             "$std::ml::impute",
            "feature_extraction": "$std::ml::feature_extraction",
            "feature_selection":  "$std::ml::feature_selection",
            "linear_model":       "$std::ml::linear_model",
            "isotonic":           "$std::ml::isotonic",
            "svm":                "$std::ml::svm",
            "kernel_ridge":       "$std::ml::kernel_ridge",
            "kernel_approx":      "$std::ml::kernel_approximation",
            "neighbors":          "$std::ml::neighbors",
            "naive_bayes":        "$std::ml::naive_bayes",
            "discriminant":       "$std::ml::discriminant_analysis",
            "gaussian_process":   "$std::ml::gaussian_process",
            "cross_decomp":       "$std::ml::cross_decomposition",
            "tree":               "$std::ml::tree",
            "ensemble":           "$std::ml::ensemble",
            "multiclass":         "$std::ml::multiclass",
            "multioutput":        "$std::ml::multioutput",
            "semi_supervised":    "$std::ml::semi_supervised",
            "dummy":              "$std::ml::dummy",
            "neural_network":     "$std::ml::neural_network",
            "cluster":            "$std::ml::cluster",
            "mixture":            "$std::ml::mixture",
            "covariance":         "$std::ml::covariance",
            "decomposition":      "$std::ml::decomposition",
            "manifold":           "$std::ml::manifold",
            "random_projection":  "$std::ml::random_projection",
            "pipeline":           "$std::ml::pipeline",
            "compose":            "$std::ml::compose",
            "model_selection":    "$std::ml::model_selection",
            "metrics":            "$std::ml::metrics",
            "calibration":        "$std::ml::calibration",
            "inspection":         "$std::ml::inspection",
            "frozen":             "$std::ml::frozen",
            "datasets":           "$std::ml::datasets"
        }
    }
}

# Alias: $std::sklearn == $std::ml
at $env:$path::$default <- "std.ml" get .
at $env:$path::$default <- "std.sklearn" get .
```

---

# 2. ESTIMATOR BASE TRAITS, MIXINS, TAGS, CONFIG & VALIDATION UTILS (`$std::ml::base`, `utils`, `config`, `exceptions`)

```vetra
$enum: EstimatorKind { Classifier, Regressor, Clusterer, Transformer, DensityEstimator, OutlierDetector, Biclusterer }
$enum: OutputFormat  { DefaultArray, PandasDataFrame, PolarsOrArrow }
$enum: DisplayMode   { Text, Diagram }

@error_band("E9600..E9619")
$enum: MlError {
    NotFittedError, ConvergenceWarning, DataConversionWarning,
    FitFailedWarning, UndefinedMetricWarning, EfficiencyWarning,
    DimensionMismatchError, NaNOrInfInputError, InvalidParameterError
}

$struct: InputTags {
    bool two_d_array <- true;
    bool one_d_array <- false;
    bool sparse <- false;
    bool categorical <- false;
    bool allow_nan <- false;
    bool positive_only <- false;
}

$struct: TargetTags {
    bool required <- true;
    bool one_d_labels <- false;
    bool two_d_labels <- false;
    bool multi_output <- false;
}

$struct: EstimatorTags {
    EstimatorKind estimator_type;
    bool requires_fit <- true;
    bool non_deterministic <- false;
    InputTags input_tags;
    TargetTags target_tags;
    bool supports_partial_fit <- false;
    bool supports_sample_weight <- false;
}

$struct: SklearnGlobalConfig {
    bool assume_finite <- false;
    uint64 working_memory_mib <- 1024u;
    bool print_changed_only <- true;
    DisplayMode display <- DisplayMode::Diagram;
    bool pairwise_dist_chunk_size <- true;
    bool enable_metadata_routing <- false;
    bool skip_parameter_validation <- false;
    OutputFormat transform_output <- OutputFormat::DefaultArray;
}

$struct: Bunch {
    Mat[float64] data;
    $arr[float64] target;
    Option[DataFrame] frame;
    $list[String] feature_names;
    $list[String] target_names;
    String DESCR;
    $dict[String, Any] extras;
}

$trait: BaseEstimator {
    $fn:"get_params"(&self, bool deep <- true) -> $dict[String, Any];
    $fn:"set_params"(mut &self, $dict[String, Any] params) -> Result[void, MlError];
    $fn:"$sklearn_tags"(&self) -> EstimatorTags;
    $fn:"set_output"(mut &self, OutputFormat transform <- OutputFormat::DefaultArray) -> void;
}

$trait: ClassifierMixin: BaseEstimator {
    $fn:"fit"(mut &self, const &Mat[float64] X, const &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[void, MlError];
    $fn:"predict"(&self, const &Mat[float64] X) -> Result[$arr[i64], MlError];
    $fn:"score"(&self, const &Mat[float64] X, const &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[float64, MlError];
}

$trait: RegressorMixin: BaseEstimator {
    $fn:"fit"(mut &self, const &Mat[float64] X, const &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[void, MlError];
    $fn:"predict"(&self, const &Mat[float64] X) -> Result[$arr[float64], MlError];
    $fn:"score"(&self, const &Mat[float64] X, const &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[float64, MlError]; # R^2 coefficient
}

$trait: TransformerMixin: BaseEstimator {
    $fn:"fit_transform"(mut &self, const &Mat[float64] X, Option[&$arr[float64]] y <- None) -> Result[Mat[float64], MlError];
    $fn:"transform"(&self, const &Mat[float64] X) -> Result[Mat[float64], MlError];
}

$trait: ClusterMixin: BaseEstimator {
    $fn:"fit_predict"(mut &self, const &Mat[float64] X) -> Result[$arr[i64], MlError];
}

$trait: DensityMixin: BaseEstimator {
    $fn:"score"(&self, const &Mat[float64] X) -> Result[float64, MlError];
}

$trait: OutlierMixin: BaseEstimator {
    $fn:"fit_predict"(mut &self, const &Mat[float64] X) -> Result[$arr[i64], MlError]; # +1 inlier, -1 outlier
}

$trait: MetaEstimatorMixin: BaseEstimator {}
$trait: BiclusterMixin: BaseEstimator { $fn:"get_indices"(&self, usize i) -> ($arr[usize] rows, $arr[usize] cols); $fn:"get_shape"(&self, usize i) -> (usize n_rows, usize n_cols); }
$trait: MultiOutputMixin: BaseEstimator {}
$trait: ClassNamePrefixFeaturesOutMixin: BaseEstimator { $fn:"get_feature_names_out"(&self, Option[&$list[String]] input_features <- None) -> $list[String]; }

$cls: "SklearnUtils" {
    $mtd: "clone"[E: BaseEstimator](const &E estimator, bool safe <- true) -> E;
    $mtd: "is_classifier"[E: BaseEstimator](const &E est) -> bool;
    $mtd: "is_regressor"[E: BaseEstimator](const &E est) -> bool;
    $mtd: "is_clusterer"[E: BaseEstimator](const &E est) -> bool;
    $mtd: "is_outlier_detector"[E: BaseEstimator](const &E est) -> bool;
    $mtd: "check_is_fitted"[E: BaseEstimator](const &E est, Option[&$list[String]] attributes <- None) -> Result[void, MlError];
    $mtd: "check_array"(const &Mat[float64] array, bool accept_sparse <- false, bool ensure_all_finite <- true, usize ensure_min_samples <- 1u) -> Result[Mat[float64], MlError];
    $mtd: "check_X_y"(const &Mat[float64] X, const &$arr[float64] y, bool accept_sparse <- false, bool multi_output <- false) -> Result[(Mat[float64] X_val, $arr[float64] y_val), MlError];
    $mtd: "compute_class_weight"(str class_weight <- "balanced", const &$arr[i64] classes, const &$arr[i64] y) -> $arr[float64];
    $mtd: "compute_sample_weight"(str class_weight <- "balanced", const &$arr[i64] y) -> $arr[float64];
    $mtd: "shuffle"(const &Mat[float64] X, const &$arr[float64] y, Option[u64] random_state <- None) -> (Mat[float64] X_shuf, $arr[float64] y_shuf);
    $mtd: "resample"(const &Mat[float64] X, Option[usize] n_samples <- None, bool replace <- true, Option[&$arr[i64]] stratify <- None, Option[u64] random_state <- None) -> Mat[float64];
    $mtd: "set_config"(SklearnGlobalConfig cfg) -> void;
    $mtd: "get_config"() -> SklearnGlobalConfig;
}

# Hybrid ML + DL $ppl Lane Isolation Contract (prevents ml::* and dl::* collision inside $parampipeline)
$enum: HybridGradPolicy { StraightThrough, GumbelSoftmaxRouter, ParametricLift, FeatureConditionerStopGrad }

$cls: "MlPplLaneIsolation" {
    $mtd: "freeze_for_parampipeline"[E: BaseEstimator](const &E fitted_est, str lane_prefix <- "ml::", HybridGradPolicy grad_policy <- HybridGradPolicy::StraightThrough) -> Result[Any, MlError]; # Promotes to immutable $static ML handle; rejects $state_ml_unfitted (E6005)
    $mtd: "assert_disjoint_lane_keys"(&$arr[str] ml_step_keys, &$arr[str] dl_param_keys) -> Result[void, MlError]; # Rejects overlapping prefixes/slots (E6004 ERR_PPL_ML_DL_LANE_COLLISION)
}
```

---

# 3. FORMAL ML LIFECYCLE STATE MACHINE (`$stmac`) & PARALLEL `$pl` CV ENGINE

- **Strict Invariant**: Every state inside `MlEstimatorLifecycleStateMachine` MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_ml_unfitted         { $id: 0; $name: "ML_UNFITTED";         $params_hash: u64; }
$struct: $state_ml_validating_schema{ $id: 1; $name: "ML_VALIDATING_SCHEMA";$n_samples: usize; $n_features: usize; }
$struct: $state_ml_fitting_solver   { $id: 2; $name: "ML_FITTING_SOLVER";   $solver_iter: u32; $objective_val: float64; }
$struct: $state_ml_cv_tuning_grid   { $id: 3; $name: "ML_CV_TUNING_GRID";   $fold_idx: u32; $candidate_idx: u32; }
$struct: $state_ml_fitted_ready     { $id: 4; $name: "ML_FITTED_READY";     $train_score: float64; }
$struct: $state_ml_calibrating      { $id: 5; $name: "ML_CALIBRATING";      $cv_folds_done: u32; }
$struct: $state_ml_predicting_batch { $id: 6; $name: "ML_PREDICTING_BATCH"; $batch_rows: usize; }
$struct: $state_ml_convergence_fault{ $id: 7; $name: "ML_CONVERGENCE_FAULT";$error_kind: MlError; }

$stmac: ($name <- "MlEstimatorLifecycleStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_ml_unfitted;

    $transition: ($from <- &$state_ml_unfitted, $to <- &$state_ml_validating_schema, $guard <- (fit_called == true)) {
        $current_state <- &$state_ml_validating_schema;
    }
    $transition: ($from <- &$state_ml_validating_schema, $to <- &$state_ml_fitting_solver, $guard <- (schema_valid == true)) {
        $current_state <- &$state_ml_fitting_solver;
    }
    $transition: ($from <- &$state_ml_validating_schema, $to <- &$state_ml_convergence_fault, $guard <- (schema_valid == false)) {
        $current_state <- &$state_ml_convergence_fault;
    }
    $transition: ($from <- &$state_ml_fitting_solver, $to <- &$state_ml_fitted_ready, $guard <- (solver_converged == true)) {
        $current_state <- &$state_ml_fitted_ready;
    }
    $transition: ($from <- &$state_ml_fitting_solver, $to <- &$state_ml_cv_tuning_grid, $guard <- (grid_search_active == true)) {
        $current_state <- &$state_ml_cv_tuning_grid;
    }
    $transition: ($from <- &$state_ml_cv_tuning_grid, $to <- &$state_ml_fitted_ready, $guard <- (refit_complete == true)) {
        $current_state <- &$state_ml_fitted_ready;
    }
    $transition: ($from <- &$state_ml_fitted_ready, $to <- &$state_ml_calibrating, $guard <- (calibration_requested == true)) {
        $current_state <- &$state_ml_calibrating;
    }
    $transition: ($from <- &$state_ml_calibrating, $to <- &$state_ml_fitted_ready, $guard <- (calibration_done == true)) {
        $current_state <- &$state_ml_fitted_ready;
    }
    $transition: ($from <- &$state_ml_fitted_ready, $to <- &$state_ml_predicting_batch, $guard <- (predict_called == true)) {
        $current_state <- &$state_ml_predicting_batch;
    }
    $transition: ($from <- &$state_ml_predicting_batch, $to <- &$state_ml_fitted_ready, $guard <- (batch_done == true)) {
        $current_state <- &$state_ml_fitted_ready;
    }
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "execute_ml_cv_pipeline"[E: BaseEstimator](
    E estimator, const &Mat[float64] X, const &$arr[float64] y, u32 n_folds <- 5u
) -> Result[$arr[float64], MlError] {
    $var: $arr[float64] fold_scores <- zeros(n_folds as usize);
    $pl: (parallel, MIME) {
        $stage: "clone_and_split_fold" {
            # Zero-copy Stratified/KFold view per worker thread
        }
        $stage: "fit_pipeline_transform_and_estimator" {
            # Fit scaler + model inside fold without data leakage
        }
        $stage: "score_validation_split" {
            # Record CV validation metric into fold_scores
        }
    }
    $ret Ok(fold_scores);
}
```

---

# 4. COMPLETE PACKAGE `$export` & MULTI-MODULE WORKED EXAMPLE

```vetra
$export: {
    EstimatorKind, OutputFormat, DisplayMode, MlError,
    InputTags, TargetTags, EstimatorTags, SklearnGlobalConfig, Bunch,
    BaseEstimator, ClassifierMixin, RegressorMixin, TransformerMixin,
    ClusterMixin, DensityMixin, OutlierMixin, MetaEstimatorMixin,
    BiclusterMixin, MultiOutputMixin, ClassNamePrefixFeaturesOutMixin,
    SklearnUtils, HybridGradPolicy, MlPplLaneIsolation,
    $state_ml_unfitted, $state_ml_validating_schema, $state_ml_fitting_solver,
    $state_ml_cv_tuning_grid, $state_ml_fitted_ready, $state_ml_calibrating,
    $state_ml_predicting_batch, $state_ml_convergence_fault,
    MlEstimatorLifecycleStateMachine, execute_ml_cv_pipeline
};
```

```vetra
at $env:$path::$default <- "std.ml" get .
at $env:$path::$default <- "std.dataframe" get { "DataFrame", "to_feature_matrix_target" }

# End-to-End Scikit-Learn Parity Pipeline: DataFrame -> ColumnTransformer -> HistGradientBoosting + GridSearchCV
$var: DataFrame raw_tbl <- $std::dataframe::io::read_parquet("credit_risk.parquet", None, None).unwrap();
$var: MlFeatureTargetSplit split <-- to_feature_matrix_target(raw_tbl, "default_flag", false).unwrap();

$var: ColumnTransformer pre <- make_column_transformer([
    ("num", make_pipeline([SimpleImputer::new("median"), StandardScaler::new(true, true)]), ["income", "debt_ratio", "age"]),
    ("cat", make_pipeline([SimpleImputer::new("most_frequent"), OneHotEncoder::new("ignore", true)]), ["home_ownership", "grade"])
], "drop");

$var: Pipeline clf_pipe <- make_pipeline([pre, LogisticRegression::new("l2", 1.0, "lbfgs", 1000u)]);
$var: GridSearchCV gs <- GridSearchCV::new(clf_pipe, { "logisticregression__C": [0.01, 0.1, 1.0, 10.0] }, "roc_auc", StratifiedKFold::new(5u, true, Some(42u)));
gs.fit(split.X_features.to_matrix(), split.y_target.unwrap().to_arr_i64(), None).unwrap();
```

---

# 5. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 5.1 Cross-Language Parity Map (scikit-learn core API → Vetra `$std::ml`)

| Concept | C / C++ | Python (scikit-learn) | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Estimator protocol | hand-written `fit`/`predict` | `BaseEstimator`, `fit`/`predict`/`transform` | `linfa::Fit`, `Predict` traits | Weka `Classifier`, Smile `Classifier` | `BaseEstimator` + `ClassifierMixin` / `RegressorMixin` / `TransformerMixin` |
| Hyperparameter introspection | none | `get_params`, `set_params`, `clone` | derive macros | JavaBeans | `get_params`, `set_params`, `clone_unfitted` |
| Fitted-state check | none | `check_is_fitted` | typestate (`Fit` returns new type) | boolean flags | `$state_ml_unfitted` → `$state_ml_fitted_ready` (typestate via `$stmac`) |
| Global config | none | `sklearn.set_config` | none | `System.setProperty` | `SklearnGlobalConfig` |
| Result containers | `struct` | `Bunch` | `struct` | `Map` | `Bunch` |
| Tags / capabilities | none | `__sklearn_tags__` | trait bounds | annotations | `EstimatorTags`, `InputTags`, `TargetTags` |

## 5.2 Lifecycle Contract

| Method | Precondition | Postcondition | Complexity | Thread-safety |
| :--- | :--- | :--- | :--- | :--- |
| `fit(X, y, sample_weight)` | `X` finite (unless tag `allow_nan`), `X.rows == y.len`, state `unfitted` or refit allowed | State `fitted_ready`; learned attributes set | estimator specific, documented per module | Mutates `self`; **not** safe concurrently with any other call on the same object |
| `predict(X)` | State `fitted_ready`, `X.cols == n_features_in` | Pure; no state change | `O(n·model_size)` | Safe from many threads (shared `&self`) |
| `transform(X)` | Same as `predict` | Pure | `O(n·d)` | Safe from many threads |
| `partial_fit` | Estimator tag `supports_partial_fit` | Incremental update | per-batch | Not safe concurrently |
| `clone_unfitted()` | any state | Fresh object with identical hyperparameters, no learned state | `O(params)` | Safe |
| `score(X, y)` | `fitted_ready` | Default metric (accuracy / R²) | `O(predict)` | Safe |

## 5.3 Edge Cases

1. **Calling `predict` before `fit`** transitions to `$state_ml_convergence_fault`-free error `E9600` (unfitted use) rather than returning garbage.
2. **Feature-count mismatch** between `fit` and `predict` fails with a typed `MlError` reporting expected and actual `n_features_in`.
3. **NaN / Inf in `X`** is rejected during `$state_ml_validating_schema` unless the estimator advertises `allow_nan`.
4. **Single-class targets** are rejected by classifiers that need at least two classes; `DummyClassifier` is the documented exception.
5. **Zero-variance features** are legal; scalers set the scale to `1.0` for them.
6. **`sample_weight` of all zeros** is an error; negative weights are rejected unless the tag `allow_negative_weight` is set.
7. **`random_state`**: `Some(seed)` makes fitting reproducible; `None` draws from the environment RNG. Pass the same seed through `clone_unfitted()` for repeatable experiments.
8. **Fit non-convergence** emits a warning state (`$state_ml_convergence_fault` is terminal only when `strict_convergence: true`).
9. **Hybrid ML+DL pipelines**: an unfitted ML component entering a `$ppl` is rejected with `E6005` / `FPE-E011` (see [`std-flowchart-library.md`](../graphics-flow/std-flowchart-library.md)); freeze via `FreezePipelineForPpl` first.

## 5.4 Worked Example — Typestate-Checked Fit/Predict With Clone and Persistence

```vetra
$import: { $std::ml; $std::model; }

$fn: train_and_persist(&Matrix[f64] x, &$arr[i64] y) -> Result[void, MlError] {
    $var: LogisticRegression proto <- LogisticRegression::new("l2", 1.0, "lbfgs", 500u);
    $var: LogisticRegression a <- proto.clone_unfitted();
    $var: LogisticRegression b <- proto.clone_unfitted();

    a.fit(x, y, None)?;
    b.fit(x, y, None)?;

    # Same seed + same data ⇒ identical coefficients.
    assert_eq(a.coef(), b.coef());

    $std::model::save_vml(a, "artifacts/logreg.vml", compress: "zstd")?;
    $ret Ok(());
}

$test: "predict_before_fit_is_rejected" {
    $var: LogisticRegression m <- LogisticRegression::new("l2", 1.0, "lbfgs", 10u);
    $match: m.predict(&x_small) {
        Err(e) => assert_eq(e.code, "E9600"),
        Ok(_)  => $fail("unfitted predict must fail"),
    }
}
```

## 5.5 Test & Benchmark Guidance

- **Estimator conformance suite** (analogue of `check_estimator`): run every exported estimator through clone/refit idempotence, `n_features_in` checks, NaN handling, determinism under fixed seed, and `predict` thread-safety.
- **Numerical parity**: compare against reference datasets with documented tolerances per estimator family.
- **Benchmarks**: fit and predict wall time against rows × features grids; report scaling exponent; record peak `$vmem` usage.
- **Cross-links**: [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md), [`std-ml-preprocessing-features-library.md`](std-ml-preprocessing-features-library.md), [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md).

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MlError` -> `@error_band("E9600..E9619")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.
