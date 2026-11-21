# STANDARD MACHINE LEARNING PACKAGE SPECIFICATION ($std::ml / $std::sklearn / pkg: std-ml)

- **NOTE**: This specification defines the **`std-ml` (`$std::ml`, aliased as `$std::sklearn`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.ml" get .` or `at $env:$path::$default <- "std.sklearn" get .`).
- **NOTE**: **`std-ml`** is structured as a modular **6-file Standard Library Package Collection** providing complete **Python `scikit-learn` (`sklearn`)** class and functional parity across **Base Estimator Traits & Utils**, **Preprocessing, Imputation, Feature Extraction & Selection**, **Linear Models, GLMs, Isotonic, SVM, Kernel Approximation, Neighbors, Naive Bayes, Discriminant Analysis, Gaussian Processes & Cross-Decomposition**, **Decision Trees, Random Forests, Gradient/Histogram Boosting, Stacking/Voting Ensembles, Multi-Class/Multi-Output, Semi-Supervised, Dummy & MLP/RBM Models**, **Clustering, Biclustering, Gaussian Mixtures, Covariance Estimators, Decomposition/Matrix Factorization, Manifold Learning & Random Projections**, and **Pipelines, `ColumnTransformer`, Cross-Validation Splitters/Search, Metrics, Calibration, Model Inspection & Synthetic/Built-In Datasets**—powered natively by [`$std::linalg`](../math/std-matrix-tensor-library.md), [`$std::advmath`](../math/std-advanced-math-library.md), [`$std::dataframe`](../db/std-dataframe-library.md), [`$std::algo`](../core/std-algorithms-library.md), [`$std::routines`](../core/std-routines-library.md), and [`$std::flowchart`](../core/std-flowchart-library.md). For Vetra-native model serialization (`.vml`, `.vts`, `.vtm`, `.vpl`, `.vckpt`), see [`std-deep-learning-library.md`](std-deep-learning-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution model, Hyper-Async)**: every estimator method in the `std-ml` collection is class `COMPUTE` (runs on the calling routine and never parks it) except work-farming calls (`n_jobs != 1`, CV folds, grid-search candidates, model persistence), which are `ASYNC` and have an `*_async` twin returning `$handle[Result[T, MlError]]` that completes via `$intr_cycle`. A synchronous-looking name on an `ASYNC` call is sugar for `x_async(...).await?` on the calling routine. **No API of this package is a `SYNC-GATE`**; the only gates touched indirectly are the TLB/page-table commit when a `$vmem` slab grows and the atomic `__pipeline__` slot commit when a fit is scheduled on a `$pl`, both engine-owned. See Section 2.1.
- **NOTE (error band)**: this document owns `MlError` (`@error_band("E9600..E9619")`). The other `std-ml` members own their own slices (`ClusterManifoldError` `E9570..E9599`, `TreeEnsembleError` `E9620..E9639`, `MlEvalError` `E9660..E9669`, `LinearNeighborsError` `E9690..E9699`; the preprocessing member owns `PreprocError` `E9540..E9569`). Section 2.7 lists the full table.
- **NOTE (receiver notation)**: signatures carry no explicit receiver parameter; bodies reach the instance through `$cslf`. Closure literals are written as `$lambda`.

---

## Table of contents

1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION
2. ESTIMATOR BASE TRAITS, MIXINS, TAGS, CONFIG & VALIDATION UTILS (`$std::ml::base`, `utils`, `config`, `exceptions`)
3. FORMAL ML LIFECYCLE STATE MACHINE (`$stmac`) & PARALLEL `$pl` CV ENGINE
4. COMPLETE PACKAGE `$export` & MULTI-MODULE WORKED EXAMPLE
5. Reference Addendum: Api Contracts, Parity Map, Edge Cases & Test Guidance

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+----------------------------------------------------------------------------------------------------------+
|  std-ml Package Architecture ($default Scope -> Linalg/AdvMath Solvers, DataFrame, AVX-512/GPU, $pl)     |
|                                                                                                          |
|  [std-machine-learning-library.md]                     Umbrella $pkg: "std-ml", BaseEstimator/Mixins, $stmac FSM, $pl  |
|   ├── std-machine-learning-library.md  ::preprocessing, ::impute, ::feature_extraction, ::sel   |
|   ├── std-machine-learning-library.md    ::linear_model, ::svm, ::neighbors, ::nb, ::lda, ::gp    |
|   ├── std-machine-learning-library.md         ::tree, ::ensemble, ::multiclass, ::semi_sup, ::neural   |
|   ├── std-machine-learning-library.md   ::cluster, ::mixture, ::covariance, ::decomp, ::manifold |
|   └── std-machine-learning-library.md ::pipeline, ::compose, ::model_selection, ::metrics, ::ds|
+----------------------------------------------------------------------------------------------------------+
```

## 1.1 Package File Collection Layout (`std-ml`)

|   #   | Member Spec File                                                                         | `sklearn` Sub-Namespaces Exported                                                                                                                                         | Primary Domain Coverage                                                                                                                                                                                                                                                                                             |
| :---: | :--------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **1** | [`std-machine-learning-library.md`](std-machine-learning-library.md)                                                 | Package Umbrella (`$std::ml` / `$std::sklearn`), `base`, `utils`, `config`, `exceptions`                                                                                  | `$pkg: "std-ml"`, `BaseEstimator` & all 11 Mixin traits, `clone`, `check_is_fitted`, validation utils, `$stmac`, `$pl` CV runner                                                                                                                                                                                    |
| **2** | [`std-machine-learning-library.md`](std-machine-learning-library.md)   | `preprocessing`, `impute`, `feature_extraction`, `feature_selection`                                                                                                      | Scalers, encoders, splines, `SimpleImputer`/`IterativeImputer`/`KNNImputer`, `TfidfVectorizer`/`CountVectorizer`, `RFE`/`SelectFromModel`                                                                                                                                                                           |
| **3** | [`std-machine-learning-library.md`](std-machine-learning-library.md)       | `linear_model`, `isotonic`, `svm`, `kernel_ridge`, `kernel_approximation`, `neighbors`, `naive_bayes`, `discriminant_analysis`, `gaussian_process`, `cross_decomposition` | OLS/Ridge/Lasso/ElasticNet/Lars/OMP/Logistic/SGD/GLM/Huber/RANSAC/Quantile, `SVC`/`SVR`/`OneClassSVM`/`RBFSampler`/`Nystroem`, `KNeighbors*`/`LOF`/`NCA`/`KDE`, LDA/QDA/NB, `GaussianProcess*`, `PLSRegression`/`CCA`                                                                                               |
| **4** | [`std-machine-learning-library.md`](std-machine-learning-library.md)                 | `tree`, `ensemble`, `multiclass`, `multioutput`, `semi_supervised`, `dummy`, `neural_network`                                                                             | `DecisionTree*`, `RandomForest*`, `ExtraTrees*`, `GradientBoosting*`, `HistGradientBoosting*`, `AdaBoost*`, `Bagging*`, `Voting*`, `Stacking*`, `IsolationForest`, `OneVsRest*`, `LabelPropagation`, `MLPClassifier`/`MLPRegressor`/`BernoulliRBM`                                                                  |
| **5** | [`std-machine-learning-library.md`](std-machine-learning-library.md)     | `cluster`, `mixture`, `covariance`, `decomposition`, `manifold`, `random_projection`                                                                                      | `KMeans`/`MiniBatchKMeans`/`BisectingKMeans`/`DBSCAN`/`HDBSCAN`/`OPTICS`/`MeanShift`/`SpectralClustering`/`Agglomerative*`/`Birch`, `GaussianMixture`/`BayesianGaussianMixture`, `GraphicalLasso`/`LedoitWolf`/`MinCovDet`, `PCA`/`TruncatedSVD`/`NMF`/`FastICA`/`LDA`, `TSNE`/`Isomap`/`LLE`/`MDS`, JL Projections |
| **6** | [`std-machine-learning-library.md`](std-machine-learning-library.md) | `pipeline`, `compose`, `model_selection`, `metrics`, `calibration`, `inspection`, `frozen`, `datasets`                                                                    | `Pipeline`/`FeatureUnion`/`ColumnTransformer`, all 15 CV splitters, `GridSearchCV`/`HalvingGridSearchCV`, all metrics & displays, `CalibratedClassifierCV`, `permutation_importance`/`partial_dependence`, `FrozenEstimator`, all synthetic & built-in datasets                                                     |

## 1.2 Declarative `$pkg` Manifest & Prelude Registration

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
            "std-machine-learning-library.md",
            "std-machine-learning-library.md",
            "std-machine-learning-library.md",
            "std-machine-learning-library.md",
            "std-machine-learning-library.md"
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
$enum: MlError : uint16 {
    # Legacy names kept verbatim: they are cited by the sibling std-ml members (MlError::NotFittedError, ...)
    NotFittedError          = 9600,   # predict/transform/score/attribute access before fit (check_is_fitted)
    ConvergenceWarning      = 9601,   # solver hit max_iter without meeting tol; error only with strict_convergence
    DataConversionWarning   = 9602,   # implicit dtype/shape conversion (e.g. column-vector y -> 1-d)
    FitFailedWarning        = 9603,   # one CV fit failed and error_score != "raise"
    UndefinedMetricWarning  = 9604,   # precision/recall with zero denominator, R^2 with n < 2
    EfficiencyWarning       = 9605,   # sparse<->dense round trip, O(n^2) pairwise on very large n
    DimensionMismatchError  = 9606,   # X.cols != n_features_in_, X.rows != y.len
    NaNOrInfInputError      = 9607,   # NaN/Inf in X/y and tag allow_nan == false
    InvalidParameterError   = 9608,   # constructor / set_params value outside its declared domain
    # New symbolic members (ERR_ML_*): sequential from 9609
    ERR_ML_SPARSE_UNSUPPORTED   = 9609,  # CsrMat/CscMat given to an estimator whose InputTags.sparse == false
    ERR_ML_TARGET_TYPE_MISMATCH = 9610,  # type_of_target(y) not accepted (e.g. "continuous" given to a classifier)
    ERR_ML_INCONSISTENT_LENGTH  = 9611,  # check_consistent_length: arrays disagree on first dimension
    ERR_ML_METADATA_ROUTING     = 9612,  # metadata routing enabled and a consumer/router mismatch was found
    ERR_ML_UNSET_METADATA       = 9613,  # a metadata key was passed but no consumer requested it (UnsetMetadataPassedError)
    ERR_ML_NOT_PSD              = 9614,  # kernel / covariance matrix has a negative eigenvalue below -tol (PositiveSpectrumWarning escalated)
    ERR_ML_VERSION_MISMATCH     = 9615,  # estimator loaded from a .vml written by a different std-ml minor version (InconsistentVersionWarning)
    ERR_ML_UNKNOWN_ESTIMATOR    = 9616,  # all_estimators filter / registry lookup by name found nothing
    ERR_ML_CONFIG_INVALID       = 9617,  # SklearnGlobalConfig field out of range (e.g. working_memory_mib == 0)
    ERR_ML_ESTIMATOR_CHECK      = 9618,  # check_estimator conformance failure (carries the check name)
    ERR_ML_CANCELLED            = 9619   # *_async handle dropped / cancelled at an iteration boundary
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
    $fn:"get_params"(bool deep <- true) -> $dict[String, Any];
    $fn:"set_params"($dict[String, Any] params) -> Result[void, MlError];
    $fn:"$sklearn_tags"() -> EstimatorTags;
    $fn:"set_output"(OutputFormat transform <- OutputFormat::DefaultArray) -> void;
    $fn:"clone_unfitted"() -> Self;                       # hyperparameters only; learned `*_` attributes are not copied
}

$trait: ClassifierMixin: BaseEstimator {
    $fn:"fit"(const &Mat[float64] X, const &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[void, MlError];
    $fn:"predict"(const &Mat[float64] X) -> Result[$arr[i64], MlError];
    $fn:"score"(const &Mat[float64] X, const &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[float64, MlError];
}

$trait: RegressorMixin: BaseEstimator {
    $fn:"fit"(const &Mat[float64] X, const &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[void, MlError];
    $fn:"predict"(const &Mat[float64] X) -> Result[$arr[float64], MlError];
    $fn:"score"(const &Mat[float64] X, const &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[float64, MlError]; # R^2 coefficient
}

$trait: TransformerMixin: BaseEstimator {
    $fn:"fit_transform"(const &Mat[float64] X, Option[&$arr[float64]] y <- None) -> Result[Mat[float64], MlError];
    $fn:"transform"(const &Mat[float64] X) -> Result[Mat[float64], MlError];
}

$trait: ClusterMixin: BaseEstimator {
    $fn:"fit_predict"(const &Mat[float64] X) -> Result[$arr[i64], MlError];
}

$trait: DensityMixin: BaseEstimator {
    $fn:"score"(const &Mat[float64] X) -> Result[float64, MlError];
}

$trait: OutlierMixin: BaseEstimator {
    $fn:"fit_predict"(const &Mat[float64] X) -> Result[$arr[i64], MlError]; # +1 inlier, -1 outlier
}

$trait: MetaEstimatorMixin: BaseEstimator {}
$trait: BiclusterMixin: BaseEstimator { $fn:"get_indices"(usize i) -> ($arr[usize] rows, $arr[usize] cols); $fn:"get_shape"(usize i) -> (usize n_rows, usize n_cols); }
$trait: MultiOutputMixin: BaseEstimator {}
$trait: OneToOneFeatureMixin: BaseEstimator { $fn:"get_feature_names_out"(Option[&$list[String]] input_features <- None) -> $list[String]; }   # n_features_out == n_features_in
$trait: ClassNamePrefixFeaturesOutMixin: BaseEstimator { $fn:"get_feature_names_out"(Option[&$list[String]] input_features <- None) -> $list[String]; }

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
    $mtd: "config_context"(SklearnGlobalConfig cfg) -> ConfigScope;   # RAII: restores the previous config at scope exit
}

# Hybrid ML + DL $ppl Lane Isolation Contract (prevents ml::* and dl::* collision inside $parampipeline)
$enum: HybridGradPolicy { StraightThrough, GumbelSoftmaxRouter, ParametricLift, FeatureConditionerStopGrad }

$cls: "MlPplLaneIsolation" {
    $mtd: "freeze_for_parampipeline"[E: BaseEstimator](const &E fitted_est, str lane_prefix <- "ml::", HybridGradPolicy grad_policy <- HybridGradPolicy::StraightThrough) -> Result[Any, MlError]; # Promotes to immutable $static ML handle; rejects $state_ml_unfitted (E6005)
    $mtd: "assert_disjoint_lane_keys"(&$arr[str] ml_step_keys, &$arr[str] dl_param_keys) -> Result[void, MlError]; # Rejects overlapping prefixes/slots (E6004 ERR_PPL_ML_DL_LANE_COLLISION)
}
```

## 2.1 Execution classes of the package surface

| API group | Class | Rationale | `*_async` twin |
| :--- | :--- | :--- | :--- |
| `fit`, `partial_fit`, `fit_transform`, `fit_predict` with `n_jobs == Some(1)` or a sequential solver | `COMPUTE` | runs on the caller; iterative solvers `$yield` to the `$tc` every 64 iterations / epoch so a long fit never starves other routines | `fit_async` |
| `fit` of a forest/bagging/Voting/Stacking/grid-search/CV runner (`n_jobs != Some(1)`) | `ASYNC` | tasks fanned out on the `$worker_pool`; reduction in deterministic task order | `fit_async` (always available) |
| `predict`, `predict_proba`, `decision_function`, `transform`, `score_samples`, `score` | `COMPUTE` | pure traversal/GEMM, no waits; `ASYNC` only when `X` resides on `$tier1_vram`/`$tier5_storage` and must be staged first | `predict_async` |
| `check_array`, `check_X_y`, `check_consistent_length`, `type_of_target`, `compute_*_weight`, `shuffle`, `resample`, extmath helpers | `COMPUTE` | pure, `O(n)` or `O(n d)` | none |
| `clone`, `clone_unfitted`, `get_params`, `set_params`, `set_output`, `get_config`, `set_config`, `config_context` | `COMPUTE` (`O(params)`) | allocate only parameter dictionaries | none |
| `Memory::cache` hit/miss, estimator save/load, `Bunch` dataset fetch | `ASYNC` | storage/network I/O | `*_async` is the primary form |
| `execute_ml_cv_pipeline` | `ASYNC` | fold fan-out | `execute_ml_cv_pipeline_async` |

`SYNC-GATE`: none. **Cancellation**: dropping the `$handle` of any `*_async` call cancels at the next iteration/tree/fold boundary, returns `ERR_ML_CANCELLED` to waiters, and leaves the estimator in `$state_ml_unfitted` (a cancelled fit never exposes half-learned attributes: attributes are published by one atomic pointer swap when `fit` completes).

## 2.2 Validation and utility surface (`sklearn.utils` / `sklearn.utils.validation` / `sklearn.utils.multiclass`)

```vetra
$enum: TargetType { Binary, Multiclass, MulticlassMultioutput, MultilabelIndicator, Continuous, ContinuousMultioutput, Unknown }

$cls: "SklearnValidation" {
    # all COMPUTE, pure, O(n d) or better
    $mtd: "check_random_state"(Option[u64] seed <- None) -> RandomState;                                   # None -> environment RNG; Some(s) -> splitmix64(s) seeded state
    $mtd: "check_scalar"(float64 x, str name, float64 min_val, float64 max_val, bool include_min <- true, bool include_max <- true) -> Result[float64, MlError];   # ERR InvalidParameterError
    $mtd: "check_consistent_length"(&$list[usize] lengths) -> Result[void, MlError];                       # ERR_ML_INCONSISTENT_LENGTH
    $mtd: "column_or_1d"(const &Mat[float64] y, bool warn <- false) -> Result[$arr[float64], MlError];     # (n,1) -> (n,) ; warn emits DataConversionWarning diagnostic
    $mtd: "assert_all_finite"(const &Mat[float64] X, bool allow_nan <- false) -> Result[void, MlError];                       # MlError::NaNOrInfInputError
    $mtd: "as_float_array"(const &Mat[float64] X, bool copy <- true) -> Mat[float64];
    $mtd: "check_symmetric"(const &Mat[float64] A, float64 tol <- 1e-10, bool raise_exception <- false) -> Result[Mat[float64], MlError];
    $mtd: "check_non_negative"(const &Mat[float64] X, str whom) -> Result[void, MlError];                  # chi2, NMF, MultinomialNB gate
    $mtd: "has_fit_parameter"[E: BaseEstimator](const &E est, str param) -> bool;                          # e.g. "sample_weight"
    $mtd: "validate_data"[E: BaseEstimator](mut &E est, const &Mat[float64] X, Option[&$arr[float64]] y <- None, bool reset <- true) -> Result[(Mat[float64], Option[$arr[float64]]), MlError];  # sets n_features_in_ / feature_names_in_ when reset
    $mtd: "type_of_target"(const &$arr[float64] y) -> TargetType;
    $mtd: "unique_labels"(&$list[$arr[i64]] ys) -> Result[$arr[i64], MlError];
    $mtd: "is_multilabel"(const &Mat[float64] y) -> bool;
    $mtd: "check_classification_targets"(const &$arr[float64] y) -> Result[void, MlError];                 # ERR_ML_TARGET_TYPE_MISMATCH for "continuous"
}
```

```vetra
$cls: "SklearnArrayOps" {
    $mtd: "indexable"(&$list[Mat[float64]] arrays) -> Result[$list[Mat[float64]], MlError];                # consistent-length + CSR->row-indexable
    $mtd: "safe_indexing"(const &Mat[float64] X, const &$arr[usize] indices, u8 axis <- 0u) -> Mat[float64];
    $mtd: "gen_batches"(usize n, usize batch_size, usize min_batch_size <- 0u) -> $iter[(usize, usize)];    # half-open [start, stop)
    $mtd: "gen_even_slices"(usize n, usize n_packs, Option[usize] n_samples <- None) -> $iter[(usize, usize)];
    $mtd: "murmurhash3_32"(&$buf[u8] key, u32 seed <- 0u32, bool positive <- false) -> i64;                 # 32-bit MurmurHash3_x86_32, matches FeatureHasher
    $mtd: "sample_without_replacement"(usize n_population, usize n_samples, str method <- "auto", Option[u64] random_state <- None) -> $arr[usize];   # "tracking_selection" | "reservoir_sampling" | "pool"
    $mtd: "tosequence"(const &Mat[float64] x) -> $list[$arr[float64]];
}

$cls: "SklearnExtmath" {                                 # sklearn.utils.extmath, backed by $std::linalg
    $mtd: "randomized_svd"(const &Mat[float64] M, usize n_components, usize n_oversamples <- 10u, Option[usize] n_iter <- None, str power_iteration_normalizer <- "auto", Option[u64] random_state <- None) -> Result[(Mat[float64], $arr[float64], Mat[float64]), MlError];   # Halko et al. 2011; n_iter default 7 if n_components < 0.1*min(M.shape) else 4
    $mtd: "randomized_range_finder"(const &Mat[float64] A, usize size, usize n_iter, str normalizer <- "auto", Option[u64] random_state <- None) -> Mat[float64];
    $mtd: "safe_sparse_dot"(const &Mat[float64] a, const &Mat[float64] b, bool dense_output <- false) -> Mat[float64];
    $mtd: "row_norms"(const &Mat[float64] X, bool squared <- false) -> $arr[float64];
    $mtd: "softmax"(mut &Mat[float64] X, bool copy <- true) -> Mat[float64];                                # max-shifted, row-wise
    $mtd: "cartesian"(&$list[$arr[float64]] arrays) -> Mat[float64];
    $mtd: "density"(const &Mat[float64] w) -> float64;                                                       # fraction of non-zeros
    $mtd: "weighted_mode"(const &Mat[float64] a, const &Mat[float64] w, i32 axis <- 0) -> (Mat[float64], Mat[float64]);
    $mtd: "stable_cumsum"(const &$arr[float64] a, float64 rtol <- 1e-05, float64 atol <- 1e-08) -> Result[$arr[float64], MlError];   # compares last element with Kahan sum
    $mtd: "svd_flip"(mut &Mat[float64] u, mut &Mat[float64] v, bool u_based_decision <- true) -> void;      # deterministic sign convention
    $mtd: "squared_norm"(const &$arr[float64] x) -> float64;
    $mtd: "log_logistic"(const &Mat[float64] X) -> Mat[float64];                                             # -log(1 + exp(-x)), numerically stable
    $mtd: "mean_variance_axis"(const &Mat[float64] X, u8 axis, Option[&$arr[float64]] weights <- None) -> ($arr[float64], $arr[float64]);   # sparsefuncs
    $mtd: "inplace_column_scale"(mut &Mat[float64] X, const &$arr[float64] scale) -> void;
    $mtd: "min_max_axis"(const &Mat[float64] X, u8 axis) -> ($arr[float64], $arr[float64]);
}
```

Notes: `svd_flip` fixes the sign ambiguity of SVD/eigen decompositions so `PCA`, `TruncatedSVD`, `LSA` and `CCA` outputs are bit-reproducible across x86-64 and ARM64 (largest-absolute-value entry of each `u` column forced positive). `randomized_svd` is `ASYNC` only when `M` is on `$tier5_storage` (`randomized_svd_async` stages row blocks); otherwise `COMPUTE`.

## 2.3 Metadata routing (`sklearn.utils.metadata_routing`)

Metadata routing lets `sample_weight`, `groups`, `classes` etc. flow through meta-estimators (`Pipeline`, `GridSearchCV`, `cross_validate`, `Stacking*`, `Bagging*`) to the consumers that asked for them. It is off by default (`SklearnGlobalConfig::enable_metadata_routing`).



```vetra
$enum: MetadataRequest { Unrequested, Requested, Alias }          # sklearn's None / True|False / str alias

$struct: MethodMetadataRequest { str method; $dict[String, MetadataRequest] params; $dict[String, String] aliases; }

$cls: "MetadataRouter" {
    $mtd: "new"(str owner) -> MetadataRouter;
    $mtd: "add_self_request"(&MethodMetadataRequest req) -> &$cslf;
    $mtd: "add"(str name, &MethodMetadataRequest callee_request, &$dict[String, String] mapping) -> &$cslf;   # mapping = {caller_method: callee_method}
    $mtd: "validate_metadata"(str method, &$dict[String, Any] params) -> Result[void, MlError];                      # ERR_ML_UNSET_METADATA
    $mtd: "route_params"(str caller, &$dict[String, Any] params) -> Result[$dict[String, $dict[String, Any]], MlError];   # ERR_ML_METADATA_ROUTING
}

$cls: "MetadataRouting" {
    $mtd: "get_routing_for_object"[E: BaseEstimator](const &E est) -> MetadataRouter;
    $mtd: "process_routing"[E: BaseEstimator](const &E router, str method, &$dict[String, Any] params) -> Result[$dict[String, $dict[String, Any]], MlError];
}
```

Meta-estimators (`Pipeline`, `GridSearchCV`, `RandomizedSearchCV`, `Stacking*`, `Bagging*`, `cross_validate`) expose `fit_with_metadata(X, y, params: &$dict[String, Any])`, the explicit-metadata form of `fit(X, y, **params)`; `Mat::zeros`, `Mat::from_col` and `assert_close` used in the examples are the helper names tracked by gap `R2-D1-05`. Every estimator exposes `set_fit_request(sample_weight: MetadataRequest)`, `set_score_request(...)`, `set_predict_request(...)` style setters; they are generated per method from the signature (a parameter named in `fit(X, y, sample_weight)` beyond `X`/`y` is routable). Passing a routable key to a router whose consumer left it `Unrequested` is `ERR_ML_UNSET_METADATA` (never silently dropped; this is the main behavioural difference from legacy scikit-learn `fit_params`).

## 2.4 Estimator conformance checks and discovery

```vetra
$struct: EstimatorCheck { str name; bool passed; Option[String] detail; u64 elapsed_ns; }

$cls: "EstimatorChecks" {
    $mtd: "check_estimator"[E: BaseEstimator](const &E proto, bool generate_only <- false) -> Result[$list[EstimatorCheck], MlError];   # ERR_ML_ESTIMATOR_CHECK on first failure unless generate_only
    $mtd: "parametrize_with_checks"[E: BaseEstimator](&$list[E] protos) -> $list[(E, str)];                                            # feeds $test:
    $mtd: "all_estimators"(Option[EstimatorKind] type_filter <- None) -> $list[(String, str)];                                         # (name, fully-qualified path)
    $mtd: "all_displays"() -> $list[(String, str)];
    $mtd: "all_functions"() -> $list[(String, str)];
}
```

The conformance suite (`check_estimator`) runs, in this order: constructor stores parameters unchanged and has no side effects; `get_params`/`set_params` round trip; `clone_unfitted` equals the original; attribute naming (`*_` only after fit); `fit` on tiny `n=1` / single-feature / constant-feature data; NaN/Inf rejection or support per `InputTags::allow_nan`; sparse input per `InputTags::sparse`; `n_features_in_` mismatch error at `predict`; `fit` idempotence (second `fit` fully resets); `sample_weight` invariance (`weight 2` == duplicated row, `weight 0` == removed row) when `supports_sample_weight`; determinism under fixed `random_state`; `predict` thread safety (64 concurrent callers); pickling round trip through `.vml`; `partial_fit` consistency when `supports_partial_fit`; `set_output` equivalence between `DefaultArray` and `PandasDataFrame`. Each check is a named `$test:` generated by `parametrize_with_checks`.

## 2.5 Caching, parallel backends and scoped config (`joblib` / `threadpoolctl` parity)

```vetra
$cls: "Memory" {                                       # joblib.Memory: on-disk memoization of pure transformer fits (Pipeline(memory=...))
    $mtd: "new"(Option[str] location <- None, u32 verbose <- 0u) -> Memory;
    $mtd: "cache_fit_async"[E: BaseEstimator](E est, const &Mat[float64] X, Option[&$arr[float64]] y) -> $handle[Result[E, MlError]];   # key = hash(params, X digest, y digest); ASYNC (storage I/O)
    $mtd: "clear"() -> $handle[Result[void, MlError]];
}

$struct: ConfigScope { SklearnGlobalConfig previous; }       # dropped => previous config restored (deterministic destructor)

$enum: ParallelBackend { WorkerPool, Inline }                # joblib "loky"/"threading"/"multiprocessing" collapse to the $worker_pool; "sequential" == Inline
$cls: "ParallelCtx" {
    $mtd: "parallel_backend"(ParallelBackend backend, Option[usize] n_jobs <- None) -> ParallelScope;
    $mtd: "effective_n_jobs"(Option[usize] n_jobs) -> usize;      # None -> lanes granted by the $tc; never exceeds the $worker_pool size
}
```

There is no GIL and no process pool: threads of the `$worker_pool` share `$vmem` slabs by borrow (`const &Mat`), so scikit-learn's pickling-based `loky` copy of `X` per worker (and its memmapping workaround) is not needed; `X` is shared zero-copy and `fit` receives only a read borrow.

## 2.6 `sklearn.exceptions` mapping

| scikit-learn symbol | Vetra | Code |
| :--- | :--- | :--- |
| `NotFittedError` | `MlError::NotFittedError` | `E9600` |
| `ConvergenceWarning` | `MlError::ConvergenceWarning` (diagnostic `W_ML_CONVERGENCE`; error under `strict_convergence`) | `E9601` |
| `DataConversionWarning` | `MlError::DataConversionWarning` | `E9602` |
| `FitFailedWarning` | `MlError::FitFailedWarning` | `E9603` |
| `UndefinedMetricWarning` | `MlError::UndefinedMetricWarning` | `E9604` |
| `EfficiencyWarning` | `MlError::EfficiencyWarning` | `E9605` |
| `DataDimensionalityWarning` | `MlError::DimensionMismatchError` is the hard error; the *warning* (`n_components` above the Johnson-Lindenstrauss bound) is diagnostic `W_ML_JL_DIM` | none |
| `InconsistentVersionWarning` | `ERR_ML_VERSION_MISMATCH` | `E9615` |
| `PositiveSpectrumWarning` | `ERR_ML_NOT_PSD` (error only when `strict` flag set; otherwise diagnostic `W_ML_NOT_PSD`) | `E9614` |
| `UnsetMetadataPassedError` | `ERR_ML_UNSET_METADATA` | `E9613` |
| `SkipTestWarning`, `EstimatorCheckFailedWarning` | `EstimatorCheck::detail` of a skipped / failed check | n/a (`E9618` on failure) |
| `ValueError` (invalid parameter) | `MlError::InvalidParameterError` | `E9608` |
| `ValueError` (shape/length) | `DimensionMismatchError` / `ERR_ML_INCONSISTENT_LENGTH` | `E9606` / `E9611` |

## 2.7 ML runtime band allocation (read-only summary)

| Band | Enum | Owner member |
| :--- | :--- | :--- |
| `E9540..E9569` | `PreprocError` | [`std-machine-learning-library.md`](std-machine-learning-library.md) |
| `E9570..E9599` | `ClusterManifoldError` | [`std-machine-learning-library.md`](std-machine-learning-library.md) |
| `E9600..E9619` | `MlError` | this file |
| `E9620..E9639` | `TreeEnsembleError` | [`std-machine-learning-library.md`](std-machine-learning-library.md) |
| `E9640..E9659` | `QuantError` | [`std-deep-learning-library.md`](std-deep-learning-library.md) |
| `E9660..E9669` | `MlEvalError` | [`std-machine-learning-library.md`](std-machine-learning-library.md) |
| `E9690..E9699` | `LinearNeighborsError` | [`std-machine-learning-library.md`](std-machine-learning-library.md) |

Generic input problems always use `MlError`; member enums wrap a generic kind as their first variants so `?` converts between them.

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

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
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

# Execution class: ASYNC (fold fan-out on the $worker_pool). The sync name above is sugar for `.await?` on this call.
$fn: "execute_ml_cv_pipeline_async"[E: BaseEstimator](
    E estimator, const &Mat[float64] X, const &$arr[float64] y, u32 n_folds <- 5u
) -> $handle[Result[$arr[float64], MlError]];
```

Determinism of the CV runner: fold `k` is assigned a sub-seed `splitmix64(seed, k)`; fold scores are written to `fold_scores[k]` (not appended), so the result vector is independent of worker completion order. Each worker clones the estimator with `clone_unfitted()` (hyperparameters only) and receives read-only borrows of `X`/`y`; leakage is impossible because every learned attribute is written into the per-fold clone.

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
    MlEstimatorLifecycleStateMachine, execute_ml_cv_pipeline, execute_ml_cv_pipeline_async,
    OneToOneFeatureMixin, ConfigScope, TargetType, SklearnValidation, SklearnArrayOps, SklearnExtmath,
    MetadataRequest, MethodMetadataRequest, MetadataRouter, MetadataRouting,
    EstimatorCheck, EstimatorChecks, Memory, ParallelBackend, ParallelCtx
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
| Hyperparameter introspection | none | `get_params`, `set_params`, `clone` | derive macros | JavaBeans | `get_params`, `set_params`, `clone_unfitted` / `SklearnUtils::clone` |
| Fitted-state check | none | `check_is_fitted` | typestate (`Fit` returns new type) | boolean flags | `$state_ml_unfitted` → `$state_ml_fitted_ready` (typestate via `$stmac`) |
| Global config | none | `sklearn.set_config` | none | `System.setProperty` | `SklearnGlobalConfig` |
| Result containers | `struct` | `Bunch` | `struct` | `Map` | `Bunch` |
| Tags / capabilities | none | `__sklearn_tags__` | trait bounds | annotations | `EstimatorTags`, `InputTags`, `TargetTags` (`$sklearn_tags`) |
| Input validation | manual | `check_array`, `check_X_y`, `validate_data`, `check_scalar`, `column_or_1d` | manual `ndarray` shape asserts | `Preconditions` | `SklearnValidation`, `SklearnUtils::check_array` / `check_X_y` |
| Target typing | none | `type_of_target`, `unique_labels`, `is_multilabel` | none | none | `SklearnValidation::type_of_target` -> `TargetType` |
| Randomised linear algebra | LAPACK `gesdd` | `utils.extmath.randomized_svd`, `svd_flip` | `linfa-reduction` | EJML | `SklearnExtmath::randomized_svd`, `svd_flip` |
| Metadata routing | none | `metadata_routing.MetadataRouter`, `set_fit_request` | none | none | `MetadataRouter`, `MetadataRouting::process_routing` |
| Conformance checks | none | `check_estimator`, `parametrize_with_checks` | none | none | `EstimatorChecks::check_estimator` |
| Caching / parallelism | OpenMP | `joblib.Memory`, `Parallel`, `parallel_backend` | `rayon` | `ForkJoinPool` | `Memory`, `ParallelCtx` over `$worker_pool` |
| Exceptions | `errno` | `sklearn.exceptions.*` | `thiserror` enums | checked exceptions | `MlError` (Section 2.6) |
| Estimator discovery | none | `utils.discovery.all_estimators` | none | classpath scan | `EstimatorChecks::all_estimators` |

## 5.2 Lifecycle Contract

| Method | Precondition | Postcondition | Complexity | Thread-safety |
| :--- | :--- | :--- | :--- | :--- |
| `fit(X, y, sample_weight)` | `X` finite (unless tag `allow_nan`), `X.rows == y.len`, state `unfitted` or refit allowed | State `fitted_ready`; learned attributes set | estimator specific, documented per module | Mutates the estimator through `$cslf`; **not** safe concurrently with any other call on the same object |
| `predict(X)` | State `fitted_ready`, `X.cols == n_features_in` | Pure; no state change | `O(n·model_size)` | Safe from many threads (read-only operation) |
| `transform(X)` | Same as `predict` | Pure | `O(n·d)` | Safe from many threads |
| `partial_fit` | Estimator tag `supports_partial_fit` | Incremental update | per-batch | Not safe concurrently |
| `clone_unfitted()` | any state | Fresh object with identical hyperparameters, no learned state | `O(params)` | Safe |
| `score(X, y)` | `fitted_ready` | Default metric (accuracy / R²) | `O(predict)` | Safe |

## 5.3 Edge Cases

1. **Calling `predict` before `fit`** returns `Err(MlError::NotFittedError)` (`E9600`) without leaving `$state_ml_unfitted`; it never transitions to `$state_ml_convergence_fault` and never returns uninitialised output.
2. **Feature-count mismatch** between `fit` and `predict` fails with a typed `MlError` reporting expected and actual `n_features_in`.
3. **NaN / Inf in `X`** is rejected during `$state_ml_validating_schema` unless the estimator advertises `allow_nan`.
4. **Single-class targets** are rejected by classifiers that need at least two classes; `DummyClassifier` is the documented exception.
5. **Zero-variance features** are legal; scalers set the scale to `1.0` for them.
6. **`sample_weight` of all zeros** is an error; negative weights are rejected unless the tag `allow_negative_weight` is set.
7. **`random_state`**: `Some(seed)` makes fitting reproducible; `None` draws from the environment RNG. Pass the same seed through `clone_unfitted()` for repeatable experiments.
8. **Fit non-convergence** emits a warning state (`$state_ml_convergence_fault` is terminal only when `strict_convergence: true`).
9. **Hybrid ML+DL pipelines**: an unfitted ML component entering a `$ppl` is rejected with `E6005` / `FPE-E011` (see [`std-flowchart-library.md`](../core/std-flowchart-library.md)); freeze via `MlPplLaneIsolation::freeze_for_parampipeline` first.

## 5.4 Worked Example — Typestate-Checked Fit/Predict With Clone and Persistence

```vetra
$import: { $std::ml; $std::model; }

$fn: train_and_persist(const &Mat[float64] x, const &$arr[i64] y) -> Result[void, MlError] {
    $var: LogisticRegression proto <- LogisticRegression::new("l2", 1.0, "lbfgs", 500u);
    $var: LogisticRegression a <- proto.clone_unfitted();
    $var: LogisticRegression b <- proto.clone_unfitted();

    a.fit(x, y, None)?;
    b.fit(x, y, None)?;

    # Same seed + same data ⇒ identical coefficients.
    assert_eq(a.coef(), b.coef());

    # save_vml is ASYNC (file I/O); the sync-looking call is sugar for save_vml_async(...).await?
    $std::model::save_vml(a, "artifacts/logreg.vml", compress: "zstd")?;
    $ret Ok(());
}

$test: "predict_before_fit_is_rejected" {
    $var: LogisticRegression m <- LogisticRegression::new("l2", 1.0, "lbfgs", 10u);
    $var: Mat[float64] x_small <- Mat::zeros(4u, 3u);
    $match: m.predict(&x_small) {
        Err(e) => assert_eq(e.code, 9600u),
        Ok(_)  => $fail("unfitted predict must fail"),
    }
}
```

## 5.5 Worked Example — Validation, Metadata Routing and a Conformance Run

```vetra
$import: { $std::ml; }

$fn: validated_weighted_fit(const &Mat[float64] x, const &$arr[float64] y, const &$arr[float64] w) -> Result[$arr[float64], MlError] {
    # 1. Validate once at the boundary; estimators trust their inputs afterwards.
    SklearnValidation::check_consistent_length(&[x.rows(), y.len(), w.len()])?;
    SklearnValidation::check_non_negative(&Mat::from_col(w), "sample_weight")?;
    $var: TargetType tt <- SklearnValidation::type_of_target(y);
    $match: tt {
        TargetType::Continuous => {},
        _ => $ret Err(MlError::ERR_ML_TARGET_TYPE_MISMATCH),
    }

    # 2. Route sample_weight explicitly through a Pipeline -> Ridge chain (metadata routing enabled).
    $var: SklearnGlobalConfig cfg <- SklearnUtils::get_config();
    cfg.enable_metadata_routing <- true;
    $var: ConfigScope scope <- SklearnUtils::config_context(cfg);        # restored when `scope` is dropped
    $var: Ridge ridge <- Ridge::new(1.0);
    ridge.set_fit_request("sample_weight", MetadataRequest::Requested);
    $var: Pipeline pipe <- make_pipeline([StandardScaler::new(true, true), ridge]);
    pipe.fit_with_metadata(x, y, { "sample_weight": w })?;               # Unrequested key -> ERR_ML_UNSET_METADATA
    $ret pipe.predict(x);
}

$test: "ridge_conforms_to_estimator_contract" {
    $var: $list[EstimatorCheck] report <- EstimatorChecks::check_estimator(&Ridge::new(1.0), false).unwrap();
    assert(report.iter().all($lambda(c): c.passed));
}

$test: "sample_weight_two_equals_duplicated_row" {
    $var: Ridge a <- Ridge::new(1.0).clone_unfitted();
    $var: Ridge b <- Ridge::new(1.0).clone_unfitted();
    a.fit(&x_dup, &y_dup, None).unwrap();                                 # row 3 physically duplicated
    b.fit(&x_base, &y_base, Some(&[1.0, 1.0, 1.0, 2.0])).unwrap();        # row 3 weight 2
    assert_close(a.coef(), b.coef(), 1e-12, 1e-15);
}
```

> **PENDING CONVENTION (R2-A3-12)**: the `$lambda(c): c.passed` lambda above follows the owner's lambda form (conventions Section 30.1).

## 5.6 Edge cases, numerics and determinism (extended)

1. **`n_features_in_` / `feature_names_in_`**: set by `validate_data(reset: true)` on the first `fit`; `partial_fit` uses `reset: false` and a later batch with a different width fails with `DimensionMismatchError`. If the training frame had named columns, `predict` on a frame whose names differ or are reordered fails with `InvalidParameterError` naming the offending columns (positional matrices skip the check).
2. **`set_output(PandasDataFrame)`**: only `transform`/`fit_transform`/`predict_proba` of transformers with `get_feature_names_out` can emit a `DataFrame`; the index of the input frame is preserved row-for-row. Estimators without feature names raise `InvalidParameterError` at `set_output`, not at `transform`.
3. **`SklearnUtils::shuffle` / `resample`**: `resample(replace: true, n_samples: None)` draws `X.rows` indices with the `check_random_state` stream, so `Some(seed)` is reproducible and identical on all targets; `stratify` draws per class proportionally and rounds with largest-remainder.
4. **`compute_class_weight("balanced")`**: `n_samples / (n_classes * bincount(y))`; a class absent from `y` but listed in `classes` raises `InvalidParameterError`; with an explicit `$dict[i64, float64]` unlisted classes default to weight `1.0`.
5. **Randomised SVD determinism**: `randomized_svd` draws its Gaussian test matrix from `splitmix64(seed)` in fixed 256-column blocks, orthonormalises with Householder QR (no Gram-Schmidt re-ordering), and applies `svd_flip`; results are bit-identical for equal `random_state` and independent of `n_jobs`.
6. **Float width**: all estimators operate on `float64`; `float32` input is up-cast on entry (`DataConversionWarning` diagnostic) except estimators whose tags advertise `float32` support (`dtype` preserved for `StandardScaler`, `PCA`, `KMeans`, `SGD*`).
7. **Memory**: `working_memory_mib` bounds chunked pairwise computations (`pairwise_distances_chunked`, `KNeighbors*`, `silhouette_score`); chunk rows = `floor(working_memory_mib * 2^20 / (8 * n_cols_other))`, minimum 1.
8. **Cancellation during `fit`**: see Section 2.1; no learned attribute is observable until the atomic publish at the end of `fit`.

## 5.7 Migration table (scikit-learn -> Vetra)

| scikit-learn call | Vetra | Difference |
| :--- | :--- | :--- |
| `from sklearn.base import clone; clone(est)` | `SklearnUtils::clone(&est, true)` or `est.clone_unfitted()` | `safe: true` rejects non-estimator parameters |
| `est.fit(X, y).predict(X)` | `est.fit(&X, &y, None)?; est.predict(&X)?` | `fit` returns `Result`, not the estimator; chain via `?` |
| `check_is_fitted(est)` | `SklearnUtils::check_is_fitted(&est, None)?` | typestate: unfitted calls fail with `E9600` |
| `sklearn.set_config(assume_finite=True)` | `SklearnUtils::set_config(cfg)` | struct instead of kwargs; `config_context` is RAII |
| `with config_context(...):` | `$var: ConfigScope s <- SklearnUtils::config_context(cfg);` | restored at scope exit |
| `utils.validation.check_array(X, ensure_all_finite=...)` | `SklearnUtils::check_array(&X, false, true, 1u)?` | |
| `utils.extmath.randomized_svd` | `SklearnExtmath::randomized_svd(...)` | seeded `splitmix64`, sign-flipped |
| `joblib.Parallel(n_jobs=-1)` | `n_jobs: None` on the estimator / `ParallelCtx::parallel_backend` | `$worker_pool`, zero-copy `X` |
| `joblib.Memory(...)` | `Memory::new(Some("cache/"), 0u)` | `ASYNC` |
| `sklearn.utils.estimator_checks.check_estimator` | `EstimatorChecks::check_estimator(&proto, false)?` | returns the report; no pytest dependency |
| `sklearn.exceptions.NotFittedError` | `MlError::NotFittedError` | numeric `E9600` |
| `all_estimators(type_filter="classifier")` | `EstimatorChecks::all_estimators(Some(EstimatorKind::Classifier))` | |

## 5.8 Test & Benchmark Guidance

- **Estimator conformance suite** (analogue of `check_estimator`): run every exported estimator through clone/refit idempotence, `n_features_in` checks, NaN handling, determinism under fixed seed, and `predict` thread-safety.
- **Numerical parity**: compare against reference datasets with documented tolerances per estimator family.
- **Benchmarks**: fit and predict wall time against rows × features grids; report scaling exponent; record peak `$vmem` usage.

```vetra
$bench: "randomized_svd_10k_x_512_k32"(iterations: 20, warmup: 3) {
    black_box(SklearnExtmath::randomized_svd(&M_10k_x_512, 32u, 10u, None, "auto", Some(7u)).unwrap());
}
$bench: "check_array_1e6_x_64"(iterations: 50, warmup: 5) {
    black_box(SklearnUtils::check_array(&X_1e6_x_64, false, true, 1u).unwrap());      # one finite-scan pass, SIMD
}
```
- **Cross-links**: [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-deep-learning-library.md`](std-deep-learning-library.md).

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MlError` -> `@error_band("E9600..E9619")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.


## Additional source libraries: classical ml (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `optuna` | hyperparameter search with samplers and pruners | search loops of the training pipeline docs (random, grid, successive halving); no sampler classes yet |
| `imbalanced-learn` | resampling for skewed classes | preprocessing and feature module resamplers (over and under sampling) |
| `mlxtend` | extra estimators, plotting and feature selection helpers | feature selection of the preprocessing module; plotting via charts |
| `yellowbrick` | visual diagnostics of models | evaluation metrics plus charts marks |
| `eli5` | explains model predictions | permutation importance of the evaluation module |
| `hyperopt` | sequential model based hyperparameter search | same search loops as optuna rows |
| `pycaret` | low code wrapper over many estimators | pipeline composition of the eval pipelines module |
| `flaml` | automated machine learning with cost control | same search loops and the pipeline module |
| `autosklearn` | automated model selection and ensembling | ensembles module plus search loops |
| `pingouin` | statistical tests and effect sizes | statistics of `std-stats-basic-library.md` and the numerics module (t tests, anova, correlation) |
| `lifelines` | survival analysis (Kaplan Meier, Cox) | statistics module; survival estimators are stubs |
| `linearmodels` | panel and instrumental variable regression | linear models of the ml linear module (ordinary least squares); panel estimators stubs |
| `numpyro` | probabilistic programming over jax | distributions of the data and distributions doc; inference engines stubs |
| `tensorflow-probability` | distributions and bayesian layers | distributions of `std-deep-learning-library.md` |
| `category_encoders` | encodings of categorical features | encoders of the preprocessing features module (one hot, ordinal, target) |
| `feature-engine` | transformers for feature creation and imputation | imputers and transformers of the preprocessing module |
| `tsfresh` | extracts features from time series | statistics plus the time_series module aggregates |
| `neuralforecast` | neural time series forecasting | dl training with time_series input shaping |
| `darts` | forecasting library with many models | ml models over time_series input shaping |
| `pmdarima` | automatic ARIMA | time series models of the numerics and science docs; model selection loops stubs |

---

# 6. ML PACKAGE MEMBER: PREPROCESSING, IMPUTATION, FEATURE EXTRACTION & SELECTION ($std::ml::preprocessing, impute, feature_extraction, feature_selection)

- **NOTE**: Member #2 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-machine-learning-library.md`](std-machine-learning-library.md), `$default` scope). Provides full parity with `sklearn.preprocessing`, `sklearn.impute`, `sklearn.feature_extraction` (`dict`/`text`/`image`), and `sklearn.feature_selection`, accelerated by `$std::simd` vectorization, [`$std::dataframe`](../db/std-dataframe-library.md), and [`FeatureStatScorer`](../math/std-advanced-math-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution model, Hyper-Async)**: `fit`, `partial_fit`, `transform`, `inverse_transform` and the functional helpers are class `COMPUTE` (run on the calling routine, never park it; long loops `$yield` to the `$tc` every 64k rows). `ASYNC` calls (each with an `*_async` twin returning `$handle[Result[T, PreprocError]]` completing via `$intr_cycle`): `RFE`/`RFECV`/`SequentialFeatureSelector` `fit` (candidate fits fan out on the `$worker_pool`), `IterativeImputer::fit` with `n_jobs != Some(1)`, `mutual_info_*` with `n_jobs != Some(1)`, `*Vectorizer::fit_transform` over an `$iter` of documents that is backed by `$tier5_storage`, and every save/load. **No call in this document is a `SYNC-GATE`.**
- **NOTE (error band)**: this document owns `PreprocError` (`@error_band("E9540..E9569")`, claimed in `band-claims.txt`; the ML band `E9600..E9699` is fully allocated, see [`std-machine-learning-library.md`](std-machine-learning-library.md) Section 8.7). Generic problems (`NotFittedError`, `DimensionMismatchError`, `NaNOrInfInputError`, `InvalidParameterError`) keep using `MlError`; `PreprocError` repeats the four as its first variants so both convert with `?`. See Section 10.1.
- **NOTE (signatures)**: the one-line class declarations of Sections 7-3 use the *shape* form `fit(...) -> Self`; the normative fallible form is `Result[Self, PreprocError]` (per `R2-E2-01` in the sibling linear/SVM member). Methods carry no explicit receiver parameter (`$cslf` in bodies); closure literals are written as `$lambda`.

---

# 7. SCALERS, NON-LINEAR TRANSFORMS, ENCODERS & DISCRETIZERS (`$std::ml::preprocessing`)

```vetra
# 1. Centering, Scaling & Normalization
$cls: "StandardScaler" { # z = (x - u) / s
    $field: Option[$arr[float64]] mean_; $field: Option[$arr[float64]] scale_; $field: Option[$arr[float64]] var_; $field: usize n_samples_seen_;
    $mtd: "new"(bool with_mean <- true, bool with_std <- true) -> StandardScaler;
    $mtd: "fit"(&Mat[float64] X) -> StandardScaler;
    $mtd: "partial_fit"(&Mat[float64] X) -> StandardScaler;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "MinMaxScaler" {
    $field: $arr[float64] data_min_; $field: $arr[float64] data_max_; $field: $arr[float64] scale_; $field: $arr[float64] min_;
    $mtd: "new"((float64, float64) feature_range <- (0.0, 1.0), bool clip <- false) -> MinMaxScaler;
    $mtd: "fit"(&Mat[float64] X) -> MinMaxScaler;
    $mtd: "partial_fit"(&Mat[float64] X) -> MinMaxScaler;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "MaxAbsScaler" {
    $field: $arr[float64] max_abs_; $field: $arr[float64] scale_;
    $mtd: "new"() -> MaxAbsScaler;
    $mtd: "fit"(&Mat[float64] X) -> MaxAbsScaler;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "RobustScaler" {
    $field: $arr[float64] center_; $field: $arr[float64] scale_;
    $mtd: "new"(bool with_centering <- true, bool with_scaling <- true, (float64, float64) quantile_range <- (25.0, 75.0)) -> RobustScaler;
    $mtd: "fit"(&Mat[float64] X) -> RobustScaler;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "Normalizer" { # Row-wise l1, l2 or max norm scaling
    $mtd: "new"(str norm <- "l2") -> Normalizer;
    $mtd: "fit"(&Mat[float64] X) -> Normalizer;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "KernelCenterer" {
    $field: $arr[float64] K_fit_rows_; $field: float64 K_fit_all_;
    $mtd: "new"() -> KernelCenterer;
    $mtd: "fit"(&Mat[float64] K) -> KernelCenterer;
    $mtd: "transform"(&Mat[float64] K) -> Mat[float64];
}

# 2. Non-Linear, Quantile, Power, Discretization, Polynomial & Spline Generators
$cls: "QuantileTransformer" {
    $field: $arr[float64] quantiles_; $field: $arr[float64] references_;
    $mtd: "new"(usize n_quantiles <- 1000u, str output_distribution <- "uniform", Option[u64] random_state <- None) -> QuantileTransformer;
    $mtd: "fit"(&Mat[float64] X) -> QuantileTransformer;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "PowerTransformer" { # Yeo-Johnson (supports negative values) & Box-Cox (positive only) MLE
    $field: $arr[float64] lambdas_;
    $mtd: "new"(str method <- "yeo-johnson", bool standardize <- true) -> PowerTransformer;
    $mtd: "fit"(&Mat[float64] X) -> PowerTransformer;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "KBinsDiscretizer" {
    $field: $tree[float64] bin_edge_tree_;        # BTree / OrderStatisticTree bin boundary lookup
    $field: $arr[$arr[float64]] bin_edges_;
    $mtd: "new"(usize n_bins <- 5u, str encode <- "onehot", str strategy <- "quantile") -> KBinsDiscretizer;
    $mtd: "fit"(&Mat[float64] X) -> KBinsDiscretizer;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"(&Mat[float64] Xt) -> Mat[float64];
}

$cls: "Binarizer" {
    $mtd: "new"(float64 threshold <- 0.0) -> Binarizer;
    $mtd: "fit"(&Mat[float64] X) -> Binarizer;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "PolynomialFeatures" {
    $field: Mat[usize] powers_;
    $mtd: "new"(u32 degree <- 2u, bool interaction_only <- false, bool include_bias <- true) -> PolynomialFeatures;
    $mtd: "fit"(&Mat[float64] X) -> PolynomialFeatures;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "get_feature_names_out"(Option[&$list[String]] input_features <- None) -> $list[String];
}

$cls: "SplineTransformer" {
    $field: $list[$arr[float64]] bsplines_knots_;
    $mtd: "new"(usize n_knots <- 5u, u32 degree <- 3u, str knots <- "uniform", str extrapolation <- "constant", bool include_bias <- true) -> SplineTransformer;
    $mtd: "fit"(&Mat[float64] X) -> SplineTransformer;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "FunctionTransformer" {
    $field: Fn[Mat[float64](&Mat[float64])] func;
    $field: Option[Fn[Mat[float64](&Mat[float64])]] inverse_func;
    $mtd: "new"(Fn[Mat[float64](&Mat[float64])] func, Option[Fn[Mat[float64](&Mat[float64])]] inverse_func <- None) -> FunctionTransformer;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Mat[float64];
}

# 3. Categorical & Target Encoders
$cls: "OneHotEncoder" {
    $field: $list[$arr[String]] categories_;
    $mtd: "new"(str handle_unknown <- "error", bool sparse_output <- true, Option[str] drop <- None) -> OneHotEncoder;
    $mtd: "fit"(&Mat[String] X) -> OneHotEncoder;
    $mtd: "transform"(&Mat[String] X) -> Mat[float64];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Mat[String];
}

$cls: "OrdinalEncoder" {
    $field: $list[$arr[String]] categories_;
    $mtd: "new"(str handle_unknown <- "error", Option[float64] unknown_value <- None, float64 encoded_missing_value <- -1.0) -> OrdinalEncoder;
    $mtd: "fit"(&Mat[String] X) -> OrdinalEncoder;
    $mtd: "transform"(&Mat[String] X) -> Mat[float64];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Mat[String];
}

$cls: "LabelEncoder" {
    $field: $arr[String] classes_;
    $mtd: "new"() -> LabelEncoder;
    $mtd: "fit"(&$arr[String] y) -> LabelEncoder;
    $mtd: "transform"(&$arr[String] y) -> $arr[i64];
    $mtd: "inverse_transform"(&$arr[i64] y) -> $arr[String];
}

$cls: "LabelBinarizer" {
    $field: $arr[i64] classes_;
    $mtd: "new"(i64 neg_label <- 0, i64 pos_label <- 1, bool sparse_output <- false) -> LabelBinarizer;
    $mtd: "fit"(&$arr[i64] y) -> LabelBinarizer;
    $mtd: "transform"(&$arr[i64] y) -> Mat[i64];
    $mtd: "inverse_transform"(&Mat[float64] Y, Option[float64] threshold <- None) -> $arr[i64];
}

$cls: "MultiLabelBinarizer" {
    $field: $arr[String] classes_;
    $mtd: "new"(bool sparse_output <- false) -> MultiLabelBinarizer;
    $mtd: "fit"(&$list[$arr[String]] y) -> MultiLabelBinarizer;
    $mtd: "transform"(&$list[$arr[String]] y) -> Mat[i64];
    $mtd: "inverse_transform"(&Mat[i64] yt) -> $list[$arr[String]];
}

$cls: "TargetEncoder" { # Cross-fitted empirical-Bayes smoothed target mean encoding
    $field: $list[$arr[float64]] encodings_;
    $mtd: "new"(u32 cv <- 5u, str smooth <- "auto", str target_type <- "auto", Option[u64] random_state <- None) -> TargetEncoder;
    $mtd: "fit"(&Mat[String] X, &$arr[float64] y) -> TargetEncoder;
    $mtd: "fit_transform"(&Mat[String] X, &$arr[float64] y) -> Mat[float64];
    $mtd: "transform"(&Mat[String] X) -> Mat[float64];
}

# Functional preprocessing helpers
$cls: "PreprocessingOps" {
    $mtd: "scale"(&Mat[float64] X, bool with_mean <- true, bool with_std <- true) -> Mat[float64];
    $mtd: "minmax_scale"(&Mat[float64] X, (float64, float64) feature_range <- (0.0, 1.0)) -> Mat[float64];
    $mtd: "maxabs_scale"(&Mat[float64] X) -> Mat[float64];
    $mtd: "robust_scale"(&Mat[float64] X, bool with_centering <- true, bool with_scaling <- true) -> Mat[float64];
    $mtd: "normalize"(&Mat[float64] X, str norm <- "l2", u8 axis <- 1u) -> Mat[float64];
    $mtd: "binarize"(&Mat[float64] X, float64 threshold <- 0.0) -> Mat[float64];
    $mtd: "quantile_transform"(&Mat[float64] X, usize n_quantiles <- 1000u, str output_distribution <- "uniform") -> Mat[float64];
    $mtd: "power_transform"(&Mat[float64] X, str method <- "yeo-johnson", bool standardize <- true) -> Mat[float64];
    $mtd: "add_dummy_feature"(&Mat[float64] X, float64 value <- 1.0) -> Mat[float64];
}
```

---

# 8. MISSING VALUE IMPUTATION (`$std::ml::impute`)

```vetra
$cls: "SimpleImputer" {
    $field: $arr[float64] statistics_;
    $mtd: "new"(str strategy <- "mean", Option[float64] fill_value <- None, bool add_indicator <- false) -> SimpleImputer;
    $mtd: "fit"(&Mat[float64] X) -> SimpleImputer;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "IterativeImputer" { # Multivariate Imputation by Chained Equations (MICE)
    $field: u32 n_iter_; $field: Mat[float64] initial_imputer_stats_;
    $mtd: "new"(u32 max_iter <- 10u, float64 tol <- 1e-3, u32 n_nearest_features <- 0u, str initial_strategy <- "mean", str imputation_order <- "ascending") -> IterativeImputer;
    $mtd: "fit"(&Mat[float64] X) -> IterativeImputer;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "KNNImputer" {
    $mtd: "new"(u32 n_neighbors <- 5u, str weights <- "uniform", str metric <- "nan_euclidean") -> KNNImputer;
    $mtd: "fit"(&Mat[float64] X) -> KNNImputer;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "MissingIndicator" {
    $field: $arr[usize] features_;
    $mtd: "new"(str features <- "missing-only") -> MissingIndicator;
    $mtd: "fit"(&Mat[float64] X) -> MissingIndicator;
    $mtd: "transform"(&Mat[float64] X) -> Mat[bool];
}
```

---

# 9. FEATURE EXTRACTION (`$std::ml::feature_extraction`) & FEATURE SELECTION (`$std::ml::feature_selection`)

```vetra
# 1. Feature Extraction: Dicts, Feature Hashing, Text (BoW / TF-IDF) & Image Patches/Graphs
$cls: "DictVectorizer" {
    $field: $dict[String, usize] vocabulary_;
    $mtd: "new"(bool sparse <- true, bool sort <- true) -> DictVectorizer;
    $mtd: "fit"(&$list[$dict[String, float64]] X) -> DictVectorizer;
    $mtd: "transform"(&$list[$dict[String, float64]] X) -> SparseMat[float64];
    $mtd: "inverse_transform"(&SparseMat[float64] X) -> $list[$dict[String, float64]];
}

$cls: "FeatureHasher" { # MurmurHash3 feature hashing trick
    $mtd: "new"(usize n_features <- 1048576u, bool alternate_sign <- true) -> FeatureHasher;
    $mtd: "transform"(&$list[$dict[String, float64]] raw_X) -> SparseMat[float64];
}

$cls: "CountVectorizer" {
    $field: $tree[u32] vocab_trie_;                # PrefixTrie / CompressedRadixTree token & n-gram index
    $field: $dict[String, usize] vocabulary_;
    $mtd: "new"(bool lowercase <- true, str analyzer <- "word", (u32, u32) ngram_range <- (1u, 1u), Option[usize] max_features <- None, float64 min_df <- 1.0, float64 max_df <- 1.0) -> CountVectorizer;
    $mtd: "fit"(&$list[String] raw_documents) -> CountVectorizer;
    $mtd: "transform"(&$list[String] raw_documents) -> SparseMat[float64];
}

$cls: "TfidfTransformer" {
    $field: $arr[float64] idf_;
    $mtd: "new"(Option[str] norm <- Some("l2"), bool use_idf <- true, bool smooth_idf <- true, bool sublinear_tf <- false) -> TfidfTransformer;
    $mtd: "fit"(&SparseMat[float64] X) -> TfidfTransformer;
    $mtd: "transform"(&SparseMat[float64] X) -> SparseMat[float64];
}

$cls: "TfidfVectorizer" {
    $field: $tree[u32] vocab_trie_; $field: $dict[String, usize] vocabulary_; $field: $arr[float64] idf_;
    $mtd: "new"(bool lowercase <- true, (u32, u32) ngram_range <- (1u, 1u), Option[usize] max_features <- None, bool sublinear_tf <- false) -> TfidfVectorizer;
    $mtd: "fit"(&$list[String] raw_documents) -> TfidfVectorizer;
    $mtd: "fit_transform"(&$list[String] raw_documents) -> SparseMat[float64];
    $mtd: "transform"(&$list[String] raw_documents) -> SparseMat[float64];
}

$cls: "HashingVectorizer" {
    $mtd: "new"(usize n_features <- 1048576u, (u32, u32) ngram_range <- (1u, 1u), str norm <- "l2", bool alternate_sign <- true) -> HashingVectorizer;
    $mtd: "transform"(&$list[String] raw_documents) -> SparseMat[float64];
}

$cls: "PatchExtractor" {
    $mtd: "new"(Option[(usize, usize)] patch_size <- None, Option[usize] max_patches <- None, Option[u64] random_state <- None) -> PatchExtractor;
    $mtd: "transform"(&Tensor[float64] images) -> Tensor[float64];
}

$cls: "ImageFeatureOps" {
    $mtd: "extract_patches_2d"(&Mat[float64] image, (usize, usize) patch_size, Option[usize] max_patches <- None) -> Tensor[float64];
    $mtd: "reconstruct_from_patches_2d"(&Tensor[float64] patches, (usize, usize) image_size) -> Mat[float64];
    $mtd: "img_to_graph"(&Tensor[float64] img, Option[&Tensor[bool]] mask <- None) -> SparseMat[float64];
    $mtd: "grid_to_graph"(usize n_x, usize n_y, usize n_z <- 1u) -> SparseMat[float64];
}

# 2. Feature Selection (Univariate Filters, Recursive Elimination, Model-Based & Sequential)
$trait: SelectorMixin: TransformerMixin {
    $fn:"get_support"(bool indices <- false) -> $arr[usize];
    $fn:"inverse_transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "VarianceThreshold" {
    $field: $arr[float64] variances_;
    $mtd: "new"(float64 threshold <- 0.0) -> VarianceThreshold;
    $mtd: "fit"(&Mat[float64] X) -> VarianceThreshold;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "SelectKBest" {
    $field: $arr[float64] scores_; $field: $arr[float64] pvalues_;
    $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, usize k <- 10u) -> SelectKBest;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> SelectKBest;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "SelectPercentile" {
    $field: $arr[float64] scores_; $field: $arr[float64] pvalues_;
    $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, float64 percentile <- 10.0) -> SelectPercentile;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> SelectPercentile;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "SelectFpr" { $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, float64 alpha <- 0.05) -> SelectFpr; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> SelectFpr; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
$cls: "SelectFdr" { $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, float64 alpha <- 0.05) -> SelectFdr; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> SelectFdr; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
$cls: "SelectFwe" { $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, float64 alpha <- 0.05) -> SelectFwe; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> SelectFwe; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
$cls: "GenericUnivariateSelect" { $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, str mode <- "percentile", float64 param <- 1e-5) -> GenericUnivariateSelect; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> GenericUnivariateSelect; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }

$cls: "RFE" { # Recursive Feature Elimination
    $field: usize n_features_; $field: $arr[bool] support_; $field: $arr[usize] ranking_;
    $mtd: "new"[E: BaseEstimator](E estimator, Option[usize] n_features_to_select <- None, float64 step <- 1.0) -> RFE;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> RFE;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "RFECV" {
    $field: usize n_features_; $field: $arr[bool] support_; $field: $arr[usize] ranking_; $field: $dict[String, Any] cv_results_;
    $mtd: "new"[E: BaseEstimator](E estimator, u32 cv <- 5u, Option[str] scoring <- None, usize min_features_to_select <- 1u) -> RFECV;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> RFECV;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "SelectFromModel" {
    $mtd: "new"[E: BaseEstimator](E estimator, Option[str] threshold <- None, bool prefit <- false, Option[usize] max_features <- None) -> SelectFromModel;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> SelectFromModel;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

$cls: "SequentialFeatureSelector" {
    $field: $arr[bool] support_;
    $mtd: "new"[E: BaseEstimator](E estimator, Option[usize] n_features_to_select <- None, str direction <- "forward", u32 cv <- 5u) -> SequentialFeatureSelector;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> SequentialFeatureSelector;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
}

# Re-exported statistical scorers backed by $std::advmath::FeatureStatScorer
$fn: "chi2"(&Mat[float64] X, &$arr[i64] y) -> ($arr[float64] chi2_stats, $arr[float64] pvalues);

$struct: $state_feat_unfitted     { $var: transformer_kind: string; }
$struct: $state_feat_scanning     { $var: n_samples: usize; $var: simd_buf_bytes: usize; }
$struct: $state_feat_fitted       { $var: n_features_out: usize; }
$struct: $state_feat_transforming { $var: batch_rows: usize; }

$stmac: ($name <- "FeatureFitTransformFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_feat_unfitted, $struct:$state_feat_scanning, $struct:$state_feat_fitted, $struct:$state_feat_transforming];
    $init: $struct:$state_feat_unfitted;
    $transition: (from: $state_feat_unfitted, to: $state_feat_scanning, on: trigger);
    $transition: (from: $state_feat_scanning, to: $state_feat_fitted, on: trigger);
    $transition: (from: $state_feat_fitted, to: $state_feat_transforming, on: trigger);
    $transition: (from: $state_feat_transforming, to: $state_feat_fitted, on: trigger);
}

$export: {
    StandardScaler, MinMaxScaler, MaxAbsScaler, RobustScaler, Normalizer, KernelCenterer,
    QuantileTransformer, PowerTransformer, KBinsDiscretizer, Binarizer, PolynomialFeatures, SplineTransformer, FunctionTransformer,
    OneHotEncoder, OrdinalEncoder, LabelEncoder, LabelBinarizer, MultiLabelBinarizer, TargetEncoder, PreprocessingOps,
    SimpleImputer, IterativeImputer, KNNImputer, MissingIndicator,
    DictVectorizer, FeatureHasher, CountVectorizer, TfidfTransformer, TfidfVectorizer, HashingVectorizer, PatchExtractor, ImageFeatureOps,
    SelectorMixin, VarianceThreshold, SelectKBest, SelectPercentile, SelectFpr, SelectFdr, SelectFwe, GenericUnivariateSelect,
    RFE, RFECV, SelectFromModel, SequentialFeatureSelector, chi2,
    PreprocError, OneHotOptions, OrdinalOptions, ImputerOptions, IterativeImputerOptions, TextOptions,
    PreprocessingExtras, FeatureScorers, TextAnalyzers,
    $FeatureFitTransformFSM, $state_feat_unfitted, $state_feat_scanning, $state_feat_fitted, $state_feat_transforming
};
```

---

# 10. ERRORS, EXECUTION CLASSES, PARAMETER REFERENCE & EXTENDED API

## 10.1 Error enum (`PreprocError`, `E9540..E9569`)

```vetra
@error_band("E9540..E9569")
$enum: PreprocError : uint16 {
    ERR_PRE_NOT_FITTED = 9540,               # transform/inverse_transform before fit (mirrors MlError::NotFittedError, E9600)
    ERR_PRE_INVALID_PARAM = 9541,            # unknown strategy/norm/encode string, n_bins < 2, quantile_range outside (0,100), ... (mirrors E9608)
    ERR_PRE_FEATURE_MISMATCH = 9542,         # X.cols != n_features_in_ (mirrors E9606)
    ERR_PRE_NAN_INPUT = 9543,                # NaN/Inf where the transformer has no missing-value support (mirrors E9607)
    ERR_PRE_UNKNOWN_CATEGORY = 9544,         # handle_unknown == "error" and an unseen category at transform
    ERR_PRE_BOXCOX_NONPOSITIVE = 9545,       # PowerTransformer("box-cox") given x <= 0
    ERR_PRE_NEGATIVE_INPUT = 9546,           # chi2 / MultinomialNB-style scorer given x < 0
    ERR_PRE_EMPTY_VOCABULARY = 9547,         # min_df/max_df/max_features pruned every term
    ERR_PRE_DF_RANGE = 9548,                 # max_df < min_df
    ERR_PRE_DROP_CATEGORY_MISSING = 9549,    # OneHotEncoder drop=[...] names a category absent from the data
    ERR_PRE_SPLINE_KNOTS = 9550,             # SplineTransformer knots not strictly increasing, or n_knots < 2
    ERR_PRE_TARGET_TYPE = 9551,              # TargetEncoder target_type incompatible with y (e.g. "binary" with 3 classes)
    ERR_PRE_ALL_MISSING_COLUMN = 9552,       # imputer column fully missing and keep_empty_features == false (column dropped; error only in strict mode)
    ERR_PRE_FILL_TYPE = 9553,                # SimpleImputer fill_value dtype incompatible with column dtype
    ERR_PRE_SCORE_FUNC = 9554,               # score_func returned wrong length / non-finite p-values
    ERR_PRE_N_FEATURES_RANGE = 9555,         # n_features_to_select/k outside [1, n_features]
    ERR_PRE_NO_FEATURE_SELECTED = 9556,      # selector removed every column (VarianceThreshold, SelectFpr, ...)
    ERR_PRE_POLY_EXPLOSION = 9557,           # C(d + degree, degree) output columns exceed usize / working_memory_mib
    ERR_PRE_HASH_DIM = 9558,                 # n_features == 0 for hashing trick
    ERR_PRE_ANALYZER_FAILED = 9559,          # user preprocessor/tokenizer/analyzer Fn returned Err
    ERR_PRE_PATCH_SIZE = 9560,               # patch larger than image, or max_patches <= 0
    ERR_PRE_SPARSE_UNSUPPORTED = 9561,       # sparse input to a transformer that must densify (PolynomialFeatures(include_bias) on CSR is allowed; KernelCenterer is not)
    ERR_PRE_INVERSE_UNAVAILABLE = 9562,      # inverse_transform on a lossy transform (Binarizer, KBins with encode="onehot" and unseen bins)
    ERR_PRE_CANCELLED = 9563,                # *_async handle dropped at a row-block boundary
    ERR_PRE_SERIALIZE = 9564                 # .vml save/load failure wrapped from std::model
}
```

Warnings (`QuantileTransformer` with `n_quantiles > n_samples`, `KBinsDiscretizer` removing near-constant bins, `StandardScaler` zero variance) are diagnostics `W_ML_*`, not enum variants. `9565..9569` are reserved headroom.

## 10.2 Execution class table

| API | Class | Notes | Twin |
| :--- | :--- | :--- | :--- |
| scalers, normalizers, encoders, discretizers, `PolynomialFeatures`, `SplineTransformer`, `FunctionTransformer` `fit`/`transform` | `COMPUTE` | single pass (`fit` of `QuantileTransformer`/`RobustScaler`/`KBins("quantile")` is `O(n log n d)` sort per column); `$yield` every 64k rows | `fit_async` |
| `partial_fit` | `COMPUTE` | mutating, per batch | none |
| `SimpleImputer`, `KNNImputer`, `MissingIndicator` | `COMPUTE` | `KNNImputer::transform` is `O(m n d)`; chunked by `working_memory_mib` | `transform_async` |
| `IterativeImputer::fit` | `COMPUTE` (`ASYNC` with `n_jobs != Some(1)`: per-feature regressors fit in parallel inside one round, rounds stay sequential) | | `fit_async` |
| `CountVectorizer`/`TfidfVectorizer`/`HashingVectorizer` over an in-memory `$list[String]` | `COMPUTE` | tokenise + trie insert | `fit_transform_async` |
| same, over a storage-backed `$iter[String]` | `ASYNC` | documents are staged from `$tier5_storage` in 4 MiB blocks | `fit_transform_async` (primary) |
| `chi2`, `f_classif`, `f_regression`, `f_oneway`, `r_regression` | `COMPUTE` | column-parallel only on `$worker_pool` when `n_jobs != Some(1)` | `*_async` |
| `mutual_info_classif`/`regression` | `COMPUTE` (`ASYNC` when `n_jobs != Some(1)`) | per-feature kNN estimator | `*_async` |
| `RFE`, `RFECV`, `SequentialFeatureSelector`, `SelectFromModel::fit` | `ASYNC` (`COMPUTE` when `n_jobs == Some(1)` and `cv == 1`) | candidate/fold fan-out | `fit_async` |
| `inverse_transform`, `get_feature_names_out`, `get_support` | `COMPUTE` | pure | none |
| save/load | `ASYNC` | see [`std-deep-learning-library.md`](std-deep-learning-library.md) | primary |

`SYNC-GATE`: none. Dropping a `$handle` cancels at the next row block, feature, round or fold; the transformer stays in `$state_feat_unfitted`.

## 10.3 Parameter reference (options absent from the one-line declarations above)

Option structs keep constructors short; every field has the scikit-learn default shown.

```vetra
$struct: OneHotOptions {
    $list[$arr[String]] categories <- [];            # [] == "auto" (learned, sorted per column)
    str drop <- "none";                              # "none" | "first" | "if_binary"; explicit per-column drops: drop_idx: Option[$arr[i64]]
    Option[$arr[i64]] drop_idx <- None;
    str handle_unknown <- "error";                   # "error" | "ignore" | "infrequent_if_exist" | "warn"
    float64 min_frequency <- 0.0;                    # <1.0 fraction, >=1.0 count; categories below it collapse into one "infrequent" column
    Option[usize] max_categories <- None;            # cap including the infrequent bucket
    bool sparse_output <- true;
    Option[Fn[String(String, String)]] feature_name_combiner <- None;   # default "col_cat"
}

$struct: OrdinalOptions {
    $list[$arr[String]] categories <- [];
    str handle_unknown <- "error";                   # "error" | "use_encoded_value"
    Option[float64] unknown_value <- None;           # required with use_encoded_value (must not collide with a learned code)
    float64 encoded_missing_value <- -1.0;           # NaN allowed
    float64 min_frequency <- 0.0;
    Option[usize] max_categories <- None;
}

$struct: ImputerOptions {
    float64 missing_values <- NaN;                   # sentinel; any finite value is allowed (e.g. -1.0); strings via the String variants
    bool keep_empty_features <- false;               # true => all-missing column imputed with fill (0.0 / "missing_value")
    bool add_indicator <- false;                     # appends MissingIndicator columns
}

$struct: IterativeImputerOptions {
    u32 max_iter <- 10u;
    float64 tol <- 1e-3;
    str initial_strategy <- "mean";                  # "mean" | "median" | "most_frequent" | "constant"
    str imputation_order <- "ascending";             # "ascending" | "descending" | "roman" | "arabic" | "random"
    bool sample_posterior <- false;                  # needs a regressor with return_std (BayesianRidge default)
    Option[float64] min_value <- None;               # clip imputed values; per-feature arrays via min_values
    Option[float64] max_value <- None;
    bool skip_complete <- false;                     # skip features without missing values at fit
    u32 n_nearest_features <- 0u;                    # 0 == all
    Option[u64] random_state <- None;
}

$struct: TextOptions {
    str input <- "content";                          # "content" | "filename" | "file"
    str encoding <- "utf-8";
    str decode_error <- "strict";                    # "strict" | "ignore" | "replace"
    Option[str] strip_accents <- None;               # None | "ascii" (fast) | "unicode" (NFKD)
    bool lowercase <- true;
    Option[Fn[String(String)]] preprocessor <- None;
    Option[Fn[$list[String](String)]] tokenizer <- None;   # tokenizer + analyzer != "word" is ERR_PRE_INVALID_PARAM
    Option[Fn[$list[String](String)]] analyzer <- None;
    Option[$list[String]] stop_words <- None;        # or Some(TextAnalyzers::english_stop_words()); 318 words as in scikit-learn
    str token_pattern <- "(?u)\\b\\w\\w+\\b";        # std::regex RE2-class syntax; 2+ word characters
    bool binary <- false;                            # counts clipped to 1
    Option[$dict[String, usize]] vocabulary <- None; # fixed vocabulary => fit learns nothing
}

```

Parameter semantics worth stating:

| Transformer | Parameter | Behaviour |
| :--- | :--- | :--- |
| `StandardScaler::fit` | `sample_weight: Option[&$arr[float64]]` | weighted mean/variance (`ddof = 0`); `n_samples_seen_` is the weight sum when weights are given |
| `MinMaxScaler` | `clip` | after scaling, clamp `transform` output to `feature_range` (does not affect `fit`) |
| `RobustScaler` | `unit_variance` | divides by the IQR of a standard normal (1.349) so scale approximates the std |
| `Normalizer` / `normalize` | `norm` | `"l1"`, `"l2"`, `"max"`; zero rows stay zero (no division) |
| `QuantileTransformer` | `subsample`, `ignore_implicit_zeros` | `subsample = 10_000` rows for quantile estimation (deterministic with `random_state`); sparse implicit zeros ignored when requested |
| `KBinsDiscretizer` | `quantile_method`, `subsample`, `dtype` | `"averaged_inverted_cdf"` default (matches NumPy `method`), `"uniform"` / `"quantile"` / `"kmeans"` strategies; `encode` in `"onehot"`, `"onehot-dense"`, `"ordinal"` |
| `PolynomialFeatures` | `order` | `"C"`/`"F"` memory layout of the output; column order is graded-lex like scikit-learn |
| `SplineTransformer` | `knots`, `extrapolation`, `sparse_output` | `extrapolation` in `"error"`, `"constant"`, `"linear"`, `"continue"`, `"periodic"`; `knots` `"uniform"`, `"quantile"` or an explicit increasing `Mat` |
| `TargetEncoder` | `smooth` | `"auto"` = empirical-Bayes shrinkage `lambda_i = n_i * var(y) / (n_i * var(y) + var_within_i)`; or a float; `cv` folds shuffled with `random_state` |
| `LabelBinarizer` | `neg_label`, `pos_label` | `sparse_output` requires `neg_label == 0` |
| `FeatureHasher` | `input_type` | `"dict"`, `"pair"`, `"string"` |
| `KNNImputer` | `keep_empty_features`, `add_indicator`, `metric` | `nan_euclidean`: `sqrt(w * sum_{valid} (x_i - y_i)^2)` with `w = d / n_valid` |

## 10.4 Additional functions and scorers

```vetra
$cls: "PreprocessingExtras" {
    $mtd: "label_binarize"(&$arr[i64] y, &$arr[i64] classes, i64 neg_label <- 0, i64 pos_label <- 1, bool sparse_output <- false) -> Result[Mat[i64], PreprocError];
    $mtd: "standard_scale_column_stats"(&Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> ($arr[float64] mean, $arr[float64] var);   # Welford/Chan pairwise, f64
}

$cls: "FeatureScorers" {                       # all return (scores, p_values); p-values are NaN when the null distribution is undefined
    $mtd: "chi2"(&Mat[float64] X, &$arr[i64] y) -> Result[($arr[float64], $arr[float64]), PreprocError];            # ERR_PRE_NEGATIVE_INPUT for x < 0
    $mtd: "f_classif"(&Mat[float64] X, &$arr[i64] y) -> Result[($arr[float64], $arr[float64]), PreprocError];       # one-way ANOVA F per feature
    $mtd: "f_oneway"(&$list[$arr[float64]] groups) -> Result[(float64, float64), PreprocError];
    $mtd: "f_regression"(&Mat[float64] X, &$arr[float64] y, bool center <- true) -> Result[($arr[float64], $arr[float64]), PreprocError];   # univariate linear regression F
    $mtd: "r_regression"(&Mat[float64] X, &$arr[float64] y, bool center <- true, bool force_finite <- true) -> Result[$arr[float64], PreprocError];   # Pearson r
    $mtd: "mutual_info_classif"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[bool]] discrete_features <- None, u32 n_neighbors <- 3u, bool copy <- true, Option[u64] random_state <- None) -> Result[$arr[float64], PreprocError];   # Kraskov kNN estimator
    $mtd: "mutual_info_regression"(&Mat[float64] X, &$arr[float64] y, Option[&$arr[bool]] discrete_features <- None, u32 n_neighbors <- 3u, bool copy <- true, Option[u64] random_state <- None) -> Result[$arr[float64], PreprocError];
}

$cls: "TextAnalyzers" {                        # public analyzer builders so users can test tokenisation without fitting
    $mtd: "build_analyzer"(&TextOptions opts, str analyzer <- "word", (u32, u32) ngram_range <- (1u, 1u)) -> Fn[$list[String](String)];
    $mtd: "build_tokenizer"(&TextOptions opts) -> Fn[$list[String](String)];
    $mtd: "build_preprocessor"(&TextOptions opts) -> Fn[String(String)];
    $mtd: "get_stop_words"(&TextOptions opts) -> $list[String];
    $mtd: "english_stop_words"() -> $list[String];      # built-in 318-word list (data bundled with the stdlib, not code)
}
```

`FeatureScorers::chi2` replaces the single free function `chi2` of Section 9 (the free name remains as an alias). Scorers are `COMPUTE`; each result vector is deterministic and independent of `n_jobs` (column order fixed).

Other `CountVectorizer`/`TfidfVectorizer` surface: `get_feature_names_out`, `inverse_transform` (sparse row -> terms), `fit_transform` (single pass over the corpus), `stop_words_` (terms pruned by `min_df`/`max_df`/`max_features`, kept for inspection; may be cleared to save memory with `clear_stop_words_()`), `analyzer` in `"word"`, `"char"`, `"char_wb"`, `smooth_idf`: `idf = ln((1 + n) / (1 + df)) + 1`, `norm` applied after `sublinear_tf: tf -> 1 + ln(tf)`.

## 10.5 Worked example: leak-free encoding, imputation and selection with early cancellation

```vetra
$import: { $std::ml; }

$fn: build_features(const &Mat[String] cats, const &Mat[float64] nums, const &$arr[float64] y)
    -> Result[Mat[float64], PreprocError] {
    # 1. Categorical: rare levels collapse into an "infrequent" column, unknown levels at inference are ignored.
    $var: OneHotOptions oh_opts <- OneHotOptions { min_frequency: 0.01, handle_unknown: "infrequent_if_exist", drop: "if_binary" };
    $var: OneHotEncoder oh <- OneHotEncoder::with_options(oh_opts);
    $var: Mat[float64] x_cat <- oh.fit(cats)?.transform(cats)?;

    # 2. Numeric: MICE with posterior sampling disabled, clipped to the observed range.
    $var: IterativeImputerOptions imp_opts <- IterativeImputerOptions { max_iter: 5u, min_value: Some(0.0), random_state: Some(7u64) };
    $var: IterativeImputer imp <- IterativeImputer::with_options(imp_opts);
    $var: Mat[float64] x_num <- imp.fit(nums)?.transform(nums)?;

    # 3. Select numerics by mutual information (kNN estimator), keep top 8.
    $var: $arr[float64] mi <- FeatureScorers::mutual_info_regression(&x_num, y, None, 3u, true, Some(7u64))?;
    $var: usize k <- 8u;
    $var: $arr[usize] top <- argsort_desc(&mi).take(k);
    $var: Mat[float64] x_sel <- x_num.select_columns(&top);
    $ret Ok(hstack(&[x_cat, x_sel]));
}

$test: "one_hot_unknown_ignored_and_zero_row" {
    $var: OneHotEncoder enc <- OneHotEncoder::new("ignore", false, None);
    enc.fit(&Mat::from_strs([["a"], ["b"]])).unwrap();
    $var: Mat[float64] out <- enc.transform(&Mat::from_strs([["zzz"]])).unwrap();
    assert_eq(out.row(0), [0.0, 0.0]);
}

$test: "boxcox_rejects_nonpositive" {
    $var: PowerTransformer pt <- PowerTransformer::new("box-cox", true);
    $match: pt.fit(&Mat::from_rows([[1.0], [0.0]])) {
        Err(e) => assert_eq(e, PreprocError::ERR_PRE_BOXCOX_NONPOSITIVE),
        Ok(_)  => $fail("box-cox must reject x <= 0"),
    }
}

$test: "partial_fit_matches_batch_fit" {
    $var: StandardScaler a <- StandardScaler::new(true, true);
    $var: StandardScaler b <- StandardScaler::new(true, true);
    a.fit(&x_all);
    b.partial_fit(&x_first_half); b.partial_fit(&x_second_half);
    assert_close(a.mean_(), b.mean_(), 1e-12, 1e-15);
    assert_close(a.var_(), b.var_(), 1e-12, 1e-15);
}

$bench: "tfidf_fit_transform_100mb"(iterations: 5, warmup: 1) {
    black_box(TfidfVectorizer::new(true, (1u, 2u), Some(100000u), true).fit_transform(&docs_100mb));
}
```

> **PENDING CONVENTION (R2-A3-12)**: `Fn[...]` option fields follow the dominant sibling-doc form; closures use the `$lambda` form (conventions Section 36.1). `Mat::from_strs` / `Mat::from_rows`, `argsort_desc`, `hstack`, `select_columns`, `assert_close` are helper names tracked by `R2-D1-05`.

## 10.6 Numerics and determinism

- Means/variances use Chan's pairwise update in `float64` (never the naive `E[x^2] - E[x]^2`); `partial_fit` of any split of the data equals one `fit` within `1e-12` relative.
- Quantile estimation (`QuantileTransformer`, `KBins("quantile")`, `RobustScaler`) uses the linear-interpolation estimator (type 7); `subsample` selection uses `splitmix64(random_state, column_index)` so results do not depend on thread order.
- `PowerTransformer` lambdas are found by Brent's method on the profile log-likelihood over `[-5, 5]` (bracketed; `tol = 1e-12`); `standardize` applies after the transform; Yeo-Johnson uses the piecewise form with `log1p`/`expm1` to stay stable near `lambda = 0, 2`.
- `FeatureHasher`/`HashingVectorizer` use 32-bit MurmurHash3 (`SklearnArrayOps::murmurhash3_32`); with `alternate_sign: true` the sign comes from the top bit of the same hash, so collisions cancel in expectation.
- Sparse inputs (`CsrMat`) are preserved by `MaxAbsScaler`, `StandardScaler(with_mean: false)`, `Normalizer`, `Binarizer`, `SimpleImputer` (`missing_values != 0`), `PolynomialFeatures`, `OneHotEncoder`; others return `ERR_PRE_SPARSE_UNSUPPORTED` rather than silently densifying (an explicit `to_dense()` is required).

## 10.7 Migration table (scikit-learn -> Vetra)

| scikit-learn | Vetra | Difference |
| :--- | :--- | :--- |
| `StandardScaler().fit_transform(X)` | `StandardScaler::new(true, true).fit(&X)?.transform(&X)?` | `Result`; `fit_transform` also provided via `TransformerMixin` |
| `OneHotEncoder(handle_unknown="ignore", min_frequency=0.01)` | `OneHotEncoder::with_options(OneHotOptions{...})` | option struct instead of kwargs |
| `SimpleImputer(missing_values=-1)` | `ImputerOptions{ missing_values: -1.0 }` | |
| `IterativeImputer(estimator=BayesianRidge())` | `IterativeImputer::with_estimator(est, opts)` | estimator must satisfy `RegressorMixin` |
| `CountVectorizer(stop_words="english")` | `TextOptions{ stop_words: Some(TextAnalyzers::english_stop_words()) }` | list is data in the stdlib bundle |
| `mutual_info_classif(X, y)` | `FeatureScorers::mutual_info_classif(&X, &y, ...)?` | deterministic with `random_state` |
| `RFECV(est, cv=5).fit(X, y)` | `RFECV::new(est, 5u, None, 1u).fit_async(&X, &y).await?` | `ASYNC`, folds on the `$worker_pool` |
| `sklearn.feature_extraction.image.extract_patches_2d` | `ImageFeatureOps::extract_patches_2d` | returns `Tensor`; `ERR_PRE_PATCH_SIZE` on oversize |
| `FunctionTransformer(np.log1p, inverse_func=np.expm1)` | `FunctionTransformer::new(log1p_fn, Some(expm1_fn))` | functions are `Fn[Mat[float64](&Mat[float64])]` |

---

# 11. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 11.1 Cross-Language Parity Map

| Capability | C / C++ (mlpack / Dlib) | Python (scikit-learn) | Rust (`linfa-preprocessing` / `tfidf`) | Java (Smile / Weka) | Vetra `$std::ml::preprocessing` / `impute` / `feature_*` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Scalers & normalizers | `mlpack::StandardScaler` | `StandardScaler`, `MinMaxScaler`, `RobustScaler`, `Normalizer` | `linfa_preprocessing::linear_scaling` | `Standardizer`, `Scaler` | `StandardScaler`, `MinMaxScaler`, `MaxAbsScaler`, `RobustScaler`, `Normalizer` |
| Non-linear & splines | custom | `QuantileTransformer`, `PowerTransformer`, `SplineTransformer` | custom | `BoxCox` | `QuantileTransformer`, `PowerTransformer`, `KBinsDiscretizer`, `SplineTransformer` |
| Categorical & target enc | custom | `OneHotEncoder`, `OrdinalEncoder`, `TargetEncoder` | `OneHotEncoder` | `OneHotEncoder` | `OneHotEncoder`, `OrdinalEncoder`, `LabelEncoder`, `TargetEncoder` |
| Imputation | custom | `SimpleImputer`, `IterativeImputer`, `KNNImputer` | custom | `MissingValueImputation` | `SimpleImputer`, `IterativeImputer`, `KNNImputer`, `MissingIndicator` |
| Text & feature hashing | custom | `CountVectorizer`, `TfidfVectorizer`, `HashingVectorizer` | `CountVectorizer`, `TfIdf` | `BagOfWords`, `TFIDF` | `CountVectorizer`, `TfidfVectorizer`, `HashingVectorizer` (`$tree` trie) |
| Feature selection | custom | `VarianceThreshold`, `SelectKBest`, `RFE`, `SelectFromModel` | custom | `InformationGain` | `VarianceThreshold`, `SelectKBest`, `RFE`, `RFECV`, `SequentialFeatureSelector` |
| Univariate scorers | custom | `chi2`, `f_classif`, `f_regression`, `r_regression`, `mutual_info_*` | custom | `InformationGain` | `FeatureScorers` |
| Image patches | `cv::` custom | `feature_extraction.image` | `ndarray::windows` | `BufferedImage` loops | `PatchExtractor`, `ImageFeatureOps` |
| Text analyzers | custom | `build_analyzer`, `ENGLISH_STOP_WORDS` (`english_stop_words()`) | `tfidf` crate | Lucene `Analyzer` | `TextAnalyzers`, `TextOptions` |

## 11.2 Contract Matrix

| Component | Fit Complexity | Transform Complexity | Ownership & State | Thread-Safety |
| :--- | :--- | :--- | :--- | :--- |
| `StandardScaler` / `MinMaxScaler` | `O(n d)` (Welford / SIMD) | `O(m d)` | Owns `mean_`, `scale_`, `var_` | `partial_fit` mutating; `transform` concurrent-safe |
| `QuantileTransformer` | `O(n log n · d)` | `O(m d log n_quantiles)` | Owns `quantiles_`, `references_` | `transform` concurrent-safe |
| `OneHotEncoder` | `O(n d)` | `O(m d)` (sparse or dense) | Owns `categories_` | `transform` concurrent-safe |
| `TargetEncoder` | `O(cv · n d)` (out-of-fold) | `O(m d)` | Owns smoothed `encodings_` | `fit_transform` uses internal CV; `transform` concurrent-safe |
| `IterativeImputer` (MICE) | `O(max_iter · d · reg_fit)` | `O(max_iter · d · reg_pred)` | Owns per-feature regressors & `initial_imputer_stats_` | `transform` concurrent-safe |
| `TfidfVectorizer` (`$tree`) | `O(total_tokens)` | `O(query_tokens)` | Owns `$tree[u32]` `vocab_trie_`, `vocabulary_`, `idf_` | `transform` concurrent-safe |
| `RFE` / `RFECV` | `O((d / step) · est_fit)` | `O(m · k)` | Owns `support_`, `ranking_` | `transform` concurrent-safe |

## 11.3 Edge Cases & Invariants

1. **Zero-variance columns in `StandardScaler` / `MinMaxScaler`**: when a feature has `std == 0` or `data_max == data_min`, `scale_` is set to `1.0` so `transform` produces `0.0` rather than `NaN` from `0 / 0`.
2. **Unknown categories in `OneHotEncoder` / `OrdinalEncoder`**: `handle_unknown: "error"` fails at `transform` on unseen categories; set `handle_unknown: "ignore"` (all-zero row for one-hot) or `"use_encoded_value"` (`unknown_value`) for production inference.
3. **`PowerTransformer(method: "box-cox")`**: strictly requires `X > 0`; negative or zero entries raise `ERR_PRE_BOXCOX_NONPOSITIVE`—use `"yeo-johnson"` when zero or negative values are possible.
4. **`TargetEncoder` leakage**: always use `fit_transform(X_train, y_train)` (which performs internal `cv`-fold out-of-fold encoding) rather than `fit(X_train, y_train)` followed by `transform(X_train)`.
5. **`CountVectorizer` / `TfidfVectorizer` `min_df` / `max_df` pruning**: if `min_df > max_df` (`ERR_PRE_DF_RANGE`) or all tokens are pruned (`ERR_PRE_EMPTY_VOCABULARY`), `fit` fails.
6. **`chi2` non-negativity**: `chi2(X, y)` requires non-negative features (`X >= 0`); negative entries return `PreprocError::ERR_PRE_NEGATIVE_INPUT`.
7. **`handle_unknown: "infrequent_if_exist"`**: unseen categories map to the infrequent bucket if one exists, else behave as `"ignore"`.
8. **`drop: "if_binary"`** drops the first category only for 2-category columns; `inverse_transform` of an all-zero row for a dropped column returns the dropped category.
9. **Constant columns** in `SelectKBest`/`f_classif` yield `NaN` F-statistics; `SelectKBest` ranks `NaN` last (never selected before a finite score).

## 11.4 Worked Example — Imputation + Scaling + `SelectKBest` & `TfidfVectorizer`

```vetra
$import: { $std::ml; }

$fn: preprocess_tabular_and_text(
    &Mat[float64] X_num,
    &$arr[float64] y_num,
    &$list[String] docs
) -> Result[(Mat[float64], SparseMat[float64]), MlError] {
    # 1. Numeric pipeline: Median impute -> StandardScale -> Top-5 chi2/f_classif
    $var: SimpleImputer imp <- SimpleImputer::new("median", None, false);
    $var: Mat[float64] X_imp <- imp.fit(&X_num).transform(&X_num);
    $var: StandardScaler scaler <- StandardScaler::new(true, true);
    $var: Mat[float64] X_scaled <- scaler.fit(&X_imp).transform(&X_imp);

    # 2. Text pipeline: 1-2 gram TF-IDF backed by $tree[u32] radix trie
    $var: TfidfVectorizer tfidf <- TfidfVectorizer::new(true, (1u, 2u), Some(10000u), true);
    $var: SparseMat[float64] X_text <- tfidf.fit_transform(&docs);
    $ret Ok((X_scaled, X_text));
}
```

## 11.5 Performance, Platform & Test Guidance

- **SIMD & Radix-Trie Acceleration**: `StandardScaler`, `MinMaxScaler`, and `Normalizer` execute in streaming `$std::simd` AVX-512/NEON loops; `CountVectorizer` and `TfidfVectorizer` index n-grams in cache-friendly `$tree[u32]` radix tries.
- **Testing & Benchmarks**:
  - **Invertibility tests**: verify `scaler.inverse_transform(scaler.transform(X))` recovers `X` within `1e-12` (`f64`) for all invertible scalers and encoders.
  - **Streaming `partial_fit`**: verify `StandardScaler::partial_fit` over mini-batches matches batch `fit` within `1e-12`.
  - **Benchmarks**: measure `TfidfVectorizer` throughput (`MB/s` of raw UTF-8 documents) and `KNNImputer` vs `IterativeImputer` wall time on 20% missingness matrices.
- **Cross-links**: [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-data-structures-library.md`](../core/std-data-structures-library.md).

---

# 12. ML PACKAGE MEMBER: LINEAR MODELS, SVM, KERNELS, NEIGHBORS, NB, LDA & GAUSSIAN PROCESSES ($std::ml::linear_model, svm, neighbors, nb, discriminant, gp, cross_decomp)

- **NOTE**: Member #3 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-machine-learning-library.md`](std-machine-learning-library.md), `$default` scope). Powered natively by [`CoordinateDescentMl`](../math/std-advanced-math-library.md), [`StochasticGradientSolver`](../math/std-advanced-math-library.md), [`LiblinearDualCd`](../math/std-advanced-math-library.md), [`SmoQuadraticSolver`](../math/std-advanced-math-library.md), [`LinearPathSolvers`](../math/std-linalg-decompositions-solvers-library.md), [`BallTree`](../math/std-advanced-math-library.md), and [`PairwiseKernelOps`](../math/std-advanced-math-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

- **NOTE (round 2)**: every class below follows the estimator protocol of [`std-machine-learning-library.md`](std-machine-learning-library.md) (`BaseEstimator`, `ClassifierMixin`, `RegressorMixin`, `TransformerMixin`, `check_is_fitted`). Methods carry no explicit receiver parameter. Printed return types are the scikit-learn-style shorthand: the *effective* return type of every `fit`/`partial_fit`/`predict*`/`transform`/`score*` is `Result[R, MlError]` (or `Result[R, LinearNeighborsError]` where Section 13.4 says so), consumed with `?` (see the `PENDING CONVENTION` below).

> **PENDING CONVENTION (R2-E2-01)**: a method printed as `-> R` that can fail is implicitly lifted to `Result[R, E]` with `E` taken from the error table of the owning section. C/C++ return error codes or throw (`libsvm` returns `NULL` + message, `mlpack` throws `std::invalid_argument`), Java throws unchecked `IllegalArgumentException`, Python raises `ValueError`/`NotFittedError`, Rust `linfa` returns `Result<_, Error>`. Proposed Vetra form: always write `-> Result[R, E]`; this document keeps the shorthand so that signatures stay comparable with the upstream API lists in the ledger.

## 12.0 Sub-table of contents

13. Estimator protocol, execution classes, determinism, errors (`LinearNeighborsError`)
14. Linear models, GLMs & isotonic regression (1.1 catalogue, 1.2 objectives & solvers, 1.3 path functions, 1.4 parameter reference, 1.5 worked example)
15. SVM, kernel ridge & kernel approximations (2.1 SMO/liblinear internals, 2.2 kernels, 2.3 probability & decision shapes, 2.4 approximators, 2.5 worked example)
16. Neighbors, naive Bayes, LDA/QDA, Gaussian processes & cross-decomposition (3.1 spatial indexes & metrics, 3.2 neighbor estimators, 3.3 NB, 3.4 discriminant analysis, 3.5 GP kernels & inference, 3.6 PLS/CCA, 3.7 solver FSM)
17. Reference: parity map, contract matrix, edge cases, worked example, performance/testing, migration table

---

# 13. ESTIMATOR PROTOCOL, EXECUTION CLASSES, DETERMINISM & ERRORS

## 13.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | every `fit`, `partial_fit`, `predict`, `predict_proba`, `predict_log_proba`, `decision_function`, `transform`, `score`, `score_samples`, `kneighbors`, `radius_neighbors`, `sample`, `sample_y`, path functions of 1.3 | runs on the calling `$routine`, never parks it, takes no lock, touches no `SYNC-GATE`. Long solvers are cooperative: they insert a `$yield` every `2^14` inner-loop iterations (coordinate-descent sweep, SMO working-set selection, tree-query batch) so `$tc` preemption stays under its `preempt_quantum_us`. |
| **ASYNC** | `fit_async`, `predict_async`, `predict_proba_async`, `kneighbors_async` (all return `$handle[Result[R, E]]`), `n_jobs > 1` cross-validation inside `*CV` estimators, one-vs-rest/one-vs-one fan-out in `SVC`/`LogisticRegression(multi_class="ovr")` | work is split into `$tc` work-stealing tasks; completion is delivered via `$intr_cycle`; `$await (h)` parks only the awaiting routine. Each task owns a private scratch arena, so there is no shared mutable state between tasks. |
| **SYNC-GATE** | none | no estimator in this file owns a top-half ISR, page-table commit, capability trap, zeroization or durability fence. Allocation of large scratch (kernel cache, Gram matrix) goes through the `$vmem` allocator, whose TLB commit is the allocator's gate, not this library's. |

## 13.2 Fitted-state attributes, `$vmem` ownership and tiers

- Attributes ending in `_` (`coef_`, `intercept_`, `support_vectors_`, `n_iter_`, ...) exist only after a successful `fit`; reading them before that is `MlError::NotFittedError` (`check_is_fitted`). `n_features_in_: usize` and `feature_names_in_: Option[$arr[str]]` are set by every `fit`; a `predict` whose column count differs returns `MlError::DimensionMismatchError`.
- `&Mat[float64]` arguments are **borrowed, never copied**, unless the algorithm needs a different layout: LIBLINEAR-style dual coordinate descent and `SVC` with a sparse kernel request a row-major copy in `$tier2_dram` (documented per estimator in the contract matrix of Section 17.2). Fitted parameter matrices are owned by the estimator in `$tier2_dram`; the SMO kernel cache (`cache_size`, default 200 MiB) lives in `$tier2_dram` and is spilled to `$tier3_cxl`/`$tier5_storage` only when the caller sets `cache_tier`.
- `fit` on a borrowed `X` holds a shared borrow for the duration of the call; `predict*` are read-only operations, so any number of routines may predict concurrently on one fitted model. `fit`/`partial_fit` are mutating operations (exclusive).
- NaN/Inf: unless an estimator's tags set `allow_nan`, `fit`/`predict` reject non-finite input with `MlError::NaNOrInfInputError` (one pass, vectorised, `O(n d)`; skipped under `assume_finite` in `config_context`).

## 13.3 Determinism and numerics

- Every stochastic estimator takes `Option[u64] random_state`. `None` draws a seed from `$std::random` once at construction and stores it in `random_state_` so the run is reproducible after the fact; `Some(s)` is bit-exact reproducible on a fixed `$tc` worker count. Cross-validation estimators derive per-fold seeds as `splitmix64(random_state + fold)`.
- Reductions (`X^T X`, gradients, decision functions) use pairwise summation with `float64` accumulators; `float32` inputs are upcast for accumulation only. Results are bit-identical across `n_jobs` because folds/classes are reduced in index order, not completion order.
- Solvers are deterministic given `random_state`; coordinate-descent feature order is `cyclic` by default and `random` draws from a xoshiro256++ stream seeded by `random_state`.

## 13.4 Errors (`LinearNeighborsError`, band `E9690..E9699`)

```vetra
@error_band("E9690..E9699")
$enum: LinearNeighborsError {
    ERR_LINNB_SINGULAR_DESIGN,        # X^T X (+ alpha I) is rank-deficient and the solver cannot regularise (solver="cholesky", alpha=0)
    ERR_LINNB_SOLVER_PENALTY_MISMATCH,# penalty/solver combination unsupported (e.g. penalty="l1" with solver="lbfgs")
    ERR_LINNB_NOT_POSITIVE_DEFINITE,  # Cholesky of K + alpha I failed even after jitter escalation (GaussianProcess*)
    ERR_LINNB_INFEASIBLE_NU,          # NuSVC/NuSVR/OneClassSVM: nu outside the feasible interval for the class counts
    ERR_LINNB_SMO_NO_PROGRESS,        # SMO working set has no violating pair but dual gap > tol (kernel not PSD)
    ERR_LINNB_EMPTY_NEIGHBORHOOD,     # radius query returned zero neighbours and outlier_label is None
    ERR_LINNB_INVALID_METRIC,         # unknown metric, or metric not valid for the chosen index (e.g. cosine with kd_tree)
    ERR_LINNB_NEGATIVE_FEATURE,       # negative value in X for MultinomialNB / ComplementNB / CategoricalNB
    ERR_LINNB_SINGLE_CLASS,           # classifier fit with fewer than 2 distinct classes
    ERR_LINNB_KERNEL_PARAMETER        # invalid kernel hyperparameter (length_scale <= 0, nu <= 0 for Matern, degree < 1)
}
```

The ten variants are numbered `E9690`..`E9699` in declaration order. Generic input problems keep using `MlError` (`E9600..E9619`: `DimensionMismatchError`, `NaNOrInfInputError`, `InvalidParameterError`, `NotFittedError`); convergence failures use `MlError::ConvergenceWarning` (`E9601`, raised only when `strict_convergence` is set, otherwise recorded in `n_iter_` and the `$IterativeSolverFSM` terminal state `$state_sol_max_iter_warn`). The band is the last free slice of the ML runtime band `E9600..E9699`; ten variants is the hard cap until the registrar extends the band (gap `R2-E2-02`).

---


# 14. COMPLETE LINEAR MODELS, GLMs & ISOTONIC REGRESSION (`$std::ml::linear_model`, `isotonic`)

```vetra
# 1. Ordinary Least Squares, Ridge, Lasso, ElasticNet, LARS & OMP
$cls: "LinearRegression" {
    $field: Mat[float64] coef_; $field: $arr[float64] intercept_; $field: u32 rank_; $field: $arr[float64] singular_;
    $mtd: "new"(bool fit_intercept <- true, bool positive <- false) -> LinearRegression;
    $mtd: "fit"(&Mat[float64] X, &Mat[float64] y, Option[&$arr[float64]] sample_weight <- None) -> LinearRegression;
    $mtd: "predict"(&Mat[float64] X) -> Mat[float64];
}

$cls: "Ridge" { $field: Mat[float64] coef_; $field: $arr[float64] intercept_; $mtd: "new"(float64 alpha <- 1.0, str solver <- "auto", float64 tol <- 1e-4) -> Ridge; $mtd: "fit"(&Mat[float64] X, &Mat[float64] y) -> Ridge; $mtd: "predict"(&Mat[float64] X) -> Mat[float64]; }
$cls: "RidgeCV" { $field: Mat[float64] coef_; $field: float64 alpha_; $mtd: "new"(&$arr[float64] alphas <- [0.1, 1.0, 10.0], Option[u32] cv <- None) -> RidgeCV; $mtd: "fit"(&Mat[float64] X, &Mat[float64] y) -> RidgeCV; $mtd: "predict"(&Mat[float64] X) -> Mat[float64]; }
$cls: "RidgeClassifier" { $field: Mat[float64] coef_; $field: $arr[i64] classes_; $mtd: "new"(float64 alpha <- 1.0, Option[str] class_weight <- None) -> RidgeClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> RidgeClassifier; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; $mtd: "decision_function"(&Mat[float64] X) -> Mat[float64]; }
$cls: "RidgeClassifierCV" { $field: float64 alpha_; $mtd: "new"(&$arr[float64] alphas <- [0.1, 1.0, 10.0], Option[u32] cv <- None) -> RidgeClassifierCV; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> RidgeClassifierCV; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; }

$cls: "Lasso" { $field: $arr[float64] coef_; $field: float64 intercept_; $mtd: "new"(float64 alpha <- 1.0, u32 max_iter <- 1000u, float64 tol <- 1e-4, bool positive <- false) -> Lasso; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> Lasso; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "LassoCV" { $field: float64 alpha_; $field: $arr[float64] alphas_; $mtd: "new"(u32 n_alphas <- 100u, u32 cv <- 5u) -> LassoCV; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> LassoCV; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "ElasticNet" { $field: $arr[float64] coef_; $mtd: "new"(float64 alpha <- 1.0, float64 l1_ratio <- 0.5, u32 max_iter <- 1000u) -> ElasticNet; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> ElasticNet; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "ElasticNetCV" { $field: float64 alpha_; $field: float64 l1_ratio_; $mtd: "new"(&$arr[float64] l1_ratio <- [0.5], u32 cv <- 5u) -> ElasticNetCV; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> ElasticNetCV; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }

$cls: "Lars" { $mtd: "new"(u32 n_nonzero_coefs <- 500u) -> Lars; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> Lars; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "LarsCV" { $mtd: "new"(u32 cv <- 5u) -> LarsCV; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> LarsCV; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "LassoLars" { $mtd: "new"(float64 alpha <- 1.0, u32 max_iter <- 500u) -> LassoLars; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> LassoLars; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "LassoLarsCV" { $mtd: "new"(u32 cv <- 5u) -> LassoLarsCV; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> LassoLarsCV; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "LassoLarsIC" { $field: float64 alpha_; $mtd: "new"(str criterion <- "aic") -> LassoLarsIC; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> LassoLarsIC; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "OrthogonalMatchingPursuit" { $mtd: "new"(Option[usize] n_nonzero_coefs <- None, Option[float64] tol <- None) -> OrthogonalMatchingPursuit; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> OrthogonalMatchingPursuit; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "OrthogonalMatchingPursuitCV" { $mtd: "new"(u32 cv <- 5u) -> OrthogonalMatchingPursuitCV; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> OrthogonalMatchingPursuitCV; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "MultiTaskLasso" { $field: Mat[float64] coef_; $mtd: "new"(float64 alpha <- 1.0) -> MultiTaskLasso; $mtd: "fit"(&Mat[float64] X, &Mat[float64] Y) -> MultiTaskLasso; $mtd: "predict"(&Mat[float64] X) -> Mat[float64]; }
$cls: "MultiTaskLassoCV" { $mtd: "new"(u32 cv <- 5u) -> MultiTaskLassoCV; $mtd: "fit"(&Mat[float64] X, &Mat[float64] Y) -> MultiTaskLassoCV; $mtd: "predict"(&Mat[float64] X) -> Mat[float64]; }
$cls: "MultiTaskElasticNet" { $field: Mat[float64] coef_; $mtd: "new"(float64 alpha <- 1.0, float64 l1_ratio <- 0.5) -> MultiTaskElasticNet; $mtd: "fit"(&Mat[float64] X, &Mat[float64] Y) -> MultiTaskElasticNet; $mtd: "predict"(&Mat[float64] X) -> Mat[float64]; }
$cls: "MultiTaskElasticNetCV" { $mtd: "new"(u32 cv <- 5u) -> MultiTaskElasticNetCV; $mtd: "fit"(&Mat[float64] X, &Mat[float64] Y) -> MultiTaskElasticNetCV; $mtd: "predict"(&Mat[float64] X) -> Mat[float64]; }

# 2. Logistic, SGD, Online, Bayesian, Robust, Quantile, GLM & Isotonic Models
$cls: "LogisticRegression" {
    $field: Mat[float64] coef_; $field: $arr[float64] intercept_; $field: $arr[i64] classes_; $field: $arr[u32] n_iter_;
    $mtd: "new"(str penalty <- "l2", float64 C <- 1.0, str solver <- "lbfgs", u32 max_iter <- 100u, Option[float64] l1_ratio <- None, Option[str] class_weight <- None) -> LogisticRegression;
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> LogisticRegression;
    $mtd: "predict"(&Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64];
    $mtd: "predict_log_proba"(&Mat[float64] X) -> Mat[float64];
    $mtd: "decision_function"(&Mat[float64] X) -> Mat[float64];
}

$cls: "LogisticRegressionCV" { $field: $arr[float64] C_; $mtd: "new"(u32 Cs <- 10u, u32 cv <- 5u, str solver <- "lbfgs") -> LogisticRegressionCV; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> LogisticRegressionCV; $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64]; }
$cls: "SGDClassifier" { $mtd: "new"(str loss <- "hinge", str penalty <- "l2", float64 alpha <- 0.0001, u32 max_iter <- 1000u) -> SGDClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> SGDClassifier; $mtd: "partial_fit"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[i64]] classes <- None) -> SGDClassifier; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; }
$cls: "SGDRegressor" { $mtd: "new"(str loss <- "squared_error", str penalty <- "l2", float64 alpha <- 0.0001, u32 max_iter <- 1000u) -> SGDRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> SGDRegressor; $mtd: "partial_fit"(&Mat[float64] X, &$arr[float64] y) -> SGDRegressor; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "SGDOneClassSVM" { $mtd: "new"(float64 nu <- 0.5, u32 max_iter <- 1000u) -> SGDOneClassSVM; $mtd: "fit"(&Mat[float64] X) -> SGDOneClassSVM; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; }
$cls: "Perceptron" { $mtd: "new"(Option[str] penalty <- None, float64 alpha <- 0.0001, u32 max_iter <- 1000u) -> Perceptron; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Perceptron; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; }
$cls: "PassiveAggressiveClassifier" { $mtd: "new"(float64 C <- 1.0, str loss <- "hinge") -> PassiveAggressiveClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> PassiveAggressiveClassifier; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; }
$cls: "PassiveAggressiveRegressor" { $mtd: "new"(float64 C <- 1.0, str loss <- "epsilon_insensitive") -> PassiveAggressiveRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> PassiveAggressiveRegressor; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }

$cls: "BayesianRidge" { $field: $arr[float64] coef_; $field: Mat[float64] sigma_; $mtd: "new"(u32 max_iter <- 300u, bool compute_score <- false) -> BayesianRidge; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> BayesianRidge; $mtd: "predict"(&Mat[float64] X, bool return_std <- false) -> ($arr[float64] y_mean, Option[$arr[float64]] y_std); }
$cls: "ARDRegression" { $field: $arr[float64] lambda_; $field: float64 alpha_; $mtd: "new"(u32 max_iter <- 300u, float64 threshold_lambda <- 1e4) -> ARDRegression; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> ARDRegression; $mtd: "predict"(&Mat[float64] X, bool return_std <- false) -> ($arr[float64] y_mean, Option[$arr[float64]] y_std); }

$cls: "HuberRegressor" { $field: $arr[bool] outliers_; $mtd: "new"(float64 epsilon <- 1.35, float64 alpha <- 0.0001) -> HuberRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> HuberRegressor; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "RANSACRegressor" { $field: $arr[bool] inlier_mask_; $mtd: "new"[E: BaseEstimator](Option[E] estimator <- None, Option[float64] residual_threshold <- None, u32 max_trials <- 100u) -> RANSACRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> RANSACRegressor; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "TheilSenRegressor" { $mtd: "new"(u32 max_subpopulation <- 10000u) -> TheilSenRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> TheilSenRegressor; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "QuantileRegressor" { $mtd: "new"(float64 quantile <- 0.5, float64 alpha <- 1.0, str solver <- "highs") -> QuantileRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> QuantileRegressor; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "PoissonRegressor" { $mtd: "new"(float64 alpha <- 1.0, str solver <- "lbfgs") -> PoissonRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> PoissonRegressor; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "GammaRegressor" { $mtd: "new"(float64 alpha <- 1.0, str solver <- "lbfgs") -> GammaRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> GammaRegressor; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "TweedieRegressor" { $mtd: "new"(float64 power <- 0.0, float64 alpha <- 1.0, str link <- "auto") -> TweedieRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> TweedieRegressor; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }

$cls: "IsotonicRegression" { # Pool Adjacent Violators Algorithm (PAVA) via SciPyOptimizeSuite::isotonic_regression
    $field: $arr[float64] X_thresholds_; $field: $arr[float64] y_thresholds_;
    $mtd: "new"(Option[float64] y_min <- None, Option[float64] y_max <- None, str increasing <- "true", str out_of_bounds <- "nan") -> IsotonicRegression;
    $mtd: "fit"(&$arr[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> IsotonicRegression;
    $mtd: "predict"(&$arr[float64] T) -> $arr[float64];
}

$fn: "ridge_regression"(&Mat[float64] X, &$arr[float64] y, float64 alpha <- 1.0, str solver <- "auto") -> $arr[float64];
```


## 14.1 Catalogue: objective, solver and capabilities per estimator

`n` = samples, `d` = features, `k` = classes/targets, `L` = `n_nonzero_coefs`. "sw" = accepts `sample_weight`; "ws" = `warm_start`; "pf" = `partial_fit`; "mo" = multi-output natively.

| Estimator | Objective (minimised) | Default solver | Penalty | sw | ws | pf | mo |
| :--- | :--- | :--- | :--- | :-: | :-: | :-: | :-: |
| `LinearRegression` | `‖y - Xw - b‖²` | SVD (`gelsd`), NNLS when `positive` | none | yes | no | no | yes |
| `Ridge` / `RidgeCV` | `‖y - Xw‖² + alpha‖w‖²` | `auto` -> cholesky (dense), sparse_cg (sparse), lsqr, sag, saga, lbfgs (positive) | L2 | yes | no | no | yes |
| `RidgeClassifier(CV)` | ridge on `{-1,+1}` targets | as `Ridge` | L2 | yes | no | no | yes |
| `Lasso` / `LassoCV` | `1/(2n)‖y - Xw‖² + alpha‖w‖₁` | coordinate descent | L1 | yes | yes | no | no |
| `ElasticNet(CV)` | `1/(2n)‖y-Xw‖² + alpha·l1_ratio‖w‖₁ + alpha(1-l1_ratio)/2‖w‖²` | coordinate descent (covariance/naive update) | L1+L2 | yes | yes | no | no |
| `MultiTask*` | row-wise `ℓ2,1` group norm over the `k` targets | coordinate descent | L2,1 | no | yes | no | yes |
| `Lars` / `LassoLars(CV/IC)` | piecewise-linear solution path | LARS (`lars_path`) | L1 | no | no | no | no |
| `OrthogonalMatchingPursuit(CV)` | `‖y - Xw‖²` s.t. `‖w‖₀ <= L` | greedy + Cholesky downdate | L0 | no | no | no | yes |
| `LogisticRegression(CV)` | `C·Σ log-loss + penalty` | `lbfgs` | none/L2/L1/ElasticNet | yes | yes | no | multinomial |
| `SGDClassifier` / `SGDRegressor` | per-sample SGD of `loss + alpha·R(w)` | SGD with `optimal` learning rate | L1/L2/ElasticNet | yes | yes | yes | OvR |
| `SGDOneClassSVM` | linear OC-SVM via SGD | SGD | L2 | yes | yes | yes | no |
| `Perceptron` | hinge, `eta0=1`, no regularisation by default | SGD | optional | yes | yes | yes | OvR |
| `PassiveAggressive*` | PA-I / PA-II closed-form step | online | `C` | yes | yes | yes | OvR |
| `BayesianRidge` | evidence maximisation (Tipping), Gamma hyperpriors | iterative (MacKay) | L2 (learned) | yes | no | no | no |
| `ARDRegression` | per-feature precision `lambda_j`, pruned at `threshold_lambda` | iterative | ARD | no | no | no | no |
| `HuberRegressor` | `Σ H_epsilon((y-Xw-c)/σ)σ + alpha‖w‖²` | L-BFGS-B | L2 | yes | yes | no | no |
| `RANSACRegressor` | consensus set maximisation | random sampling | - | yes | no | no | no |
| `TheilSenRegressor` | spatial median of subpopulation OLS fits | `O(max_subpopulation)` | - | no | no | no | no |
| `QuantileRegressor` | pinball loss `+ alpha‖w‖₁` | `highs` (simplex/IPM) | L1 | yes | no | no | no |
| `Poisson/Gamma/TweedieRegressor` | unit deviance with log link (power link for Tweedie `power != 0`) `+ alpha/2‖w‖²` | `lbfgs` / `newton-cholesky` | L2 | yes | yes | no | no |
| `IsotonicRegression` | `Σ w_i (y_i - f(x_i))²`, `f` monotone | PAVA | - | yes | no | no | no |

## 14.2 Objectives, solvers and stopping criteria

```text
Ridge, closed form         w = (X^T X + alpha I)^-1 X^T y                  Cholesky O(n d^2 + d^3), d <= n/4 favoured
Ridge, n < d (dual)        w = X^T (X X^T + alpha I)^-1 y                  O(n^2 d + n^3)
Lasso, CD update           w_j <- S(rho_j, n·alpha) / (‖X_j‖² )            S = soft threshold, rho_j = X_j^T (r + X_j w_j)
Stopping (CD)              max_j |Δw_j| < tol · max_j |w_j|  AND  duality gap < tol · ‖y‖²   (gap checked every sweep)
ElasticNet, CD update      w_j <- S(rho_j, n·alpha·l1_ratio) / (‖X_j‖² + n·alpha·(1 - l1_ratio))
Logistic, binary           min  C Σ s_i log(1 + exp(-y_i(x_i^T w + b))) + R(w)     y in {-1,+1}
Logistic, multinomial      softmax cross-entropy over W in R^{k x d}, R(W) = 1/2 ‖W‖_F² (L2) or ElasticNet
Huber                      H_e(z) = z² if |z| < e else 2e|z| - e²
Quantile (pinball)         ρ_q(r) = q·max(r,0) + (1-q)·max(-r,0)
Tweedie deviance           d(y,μ) = 2( y^(2-p)/((1-p)(2-p)) - y μ^(1-p)/(1-p) + μ^(2-p)/(2-p) ),  p = power
                           p=0 normal, 1 Poisson, 2 Gamma, 3 inverse Gaussian; p in (1,2) compound Poisson-Gamma
Isotonic (PAVA)            pool adjacent blocks while mean(block_i) > mean(block_{i+1}); O(n) after sorting
```

**Solver compatibility (`LogisticRegression`)**

| `solver` | penalties | multinomial | sparse `X` | notes |
| :--- | :--- | :-: | :-: | :--- |
| `lbfgs` (default) | none, L2 | yes | yes | memory 10 vector pairs; `max_iter <- 100u`, `tol <- 1e-4` on `‖∇‖∞` |
| `newton-cholesky` | none, L2 | OvR only (binary Hessian) | no | best when `n >> d`; Hessian `O(n d²)` per iteration |
| `liblinear` | L1, L2 | OvR only | yes | dual CD (`dual <- true` only for `L2` with `n < d`); intercept is penalised |
| `sag` | none, L2 | yes | yes | needs scaled features; `O(n)` gradient memory |
| `saga` | none, L1, L2, ElasticNet | yes | yes | the only solver for `ElasticNet`; unbiased variance-reduced |

An unsupported pair returns `LinearNeighborsError::ERR_LINNB_SOLVER_PENALTY_MISMATCH` at `fit` (not at construction, so grid search can enumerate freely). `penalty <- "none"` with `C` set is accepted and `C` is ignored.

**`Ridge` solver table**: `auto` selects `cholesky` for dense `X` with `d <= n`, `sparse_cg` for sparse `X` with `fit_intercept`, `sag` for `n > 10_000 && d > 10_000` after centering, and `lbfgs` whenever `positive <- true` (only L-BFGS supports the bound). `svd` is the most numerically robust (handles rank-deficient `X` and `alpha <- 0`); `cholesky` with `alpha <- 0` on a rank-deficient `X` returns `ERR_LINNB_SINGULAR_DESIGN` rather than a garbage solution.

**`SGD*` details**: losses `hinge`, `log_loss`, `modified_huber`, `squared_hinge`, `perceptron`, plus regression losses `squared_error`, `huber`, `epsilon_insensitive`, `squared_epsilon_insensitive`; `learning_rate` in `constant` (`eta0`), `optimal` (`eta = 1/(alpha (t + t0))`, `t0` from Bottou's heuristic), `invscaling` (`eta0 / t^power_t`, `power_t <- 0.25`), `adaptive`; `early_stopping` holds out `validation_fraction <- 0.1` and stops after `n_iter_no_change <- 5`; `average <- true` returns the Polyak–Ruppert iterate. `partial_fit` performs exactly one epoch over the supplied batch with the schedule's global step counter kept in `t_` (so interleaved batches continue the same schedule).

## 14.3 Path functions, one-shot solvers and helpers

```vetra
# Regularisation paths (COMPUTE). All return the full coefficient path; Lasso/ElasticNet paths use warm starts along a log-spaced alpha grid.
$fn:"lasso_path"(&Mat[float64] X, &$arr[float64] y, float64 eps <- 1e-3, usize n_alphas <- 100u, Option[&$arr[float64]] alphas <- None, bool positive <- false) -> ($arr[float64] alphas, Mat[float64] coefs, $arr[float64] dual_gaps);
$fn:"enet_path"(&Mat[float64] X, &$arr[float64] y, float64 l1_ratio <- 0.5, float64 eps <- 1e-3, usize n_alphas <- 100u, Option[&$arr[float64]] alphas <- None) -> ($arr[float64] alphas, Mat[float64] coefs, $arr[float64] dual_gaps);
$fn:"lars_path"(&Mat[float64] X, &$arr[float64] y, str method <- "lar", usize max_iter <- 500u, float64 alpha_min <- 0.0) -> ($arr[float64] alphas, $arr[usize] active, Mat[float64] coefs, u32 n_iter);
$fn:"lars_path_gram"(&Mat[float64] Xy_gram, &$arr[float64] Xy, usize n_samples, str method <- "lar", usize max_iter <- 500u) -> ($arr[float64] alphas, $arr[usize] active, Mat[float64] coefs);
$fn:"orthogonal_mp"(&Mat[float64] X, &$arr[float64] y, Option[usize] n_nonzero_coefs <- None, Option[float64] tol <- None) -> $arr[float64];
$fn:"orthogonal_mp_gram"(&Mat[float64] gram, &$arr[float64] Xy, Option[usize] n_nonzero_coefs <- None, Option[float64] tol <- None) -> $arr[float64];
$fn:"isotonic_regression"(&$arr[float64] y, Option[&$arr[float64]] sample_weight <- None, Option[float64] y_min <- None, Option[float64] y_max <- None, bool increasing <- true) -> $arr[float64];
$fn:"check_increasing"(&$arr[float64] x, &$arr[float64] y) -> bool;       # Spearman sign test with Fisher-z 95% CI, as scikit-learn
$fn:"l1_min_c"(&Mat[float64] X, &$arr[i64] y, str loss <- "squared_hinge", bool fit_intercept <- true) -> float64;   # smallest C for which L1 LinearSVC/LogisticRegression is non-null
$fn:"ridge_regression_path"(&Mat[float64] X, &$arr[float64] y, &$arr[float64] alphas) -> Mat[float64];   # one SVD, all alphas: w(alpha) = V diag(s/(s²+alpha)) U^T y
```

- `lasso_path` default grid: `alpha_max = max_j |X_j^T y| / n` (after centering), then `n_alphas` values log-spaced down to `eps · alpha_max`. Passing `alphas` overrides the grid (must be descending for warm starts to be effective; ascending input is sorted and the result re-ordered).
- `lars_path(method <- "lasso")` enforces the Lasso sign condition by dropping a variable whose coefficient crosses zero; `method <- "lar"` never drops. The returned `active` array lists variables in order of entry.
- `l1_min_c` follows `C_min = 1 / max_j |X_j^T (y_±)|` with the `squared_hinge` (factor `2`) and `log` (factor `1/2`) scalings; below it every L1 solution is exactly `0`.
- Errors: `MlError::DimensionMismatchError` (shape mismatch), `MlError::NaNOrInfInputError`, `MlError::InvalidParameterError` (`l1_ratio` outside `(0, 1]`, `eps <= 0`, `n_alphas == 0`).

## 14.4 Parameter reference and validation rules (key estimators)

| Class | Parameter | Default | Valid range / meaning |
| :--- | :--- | :--- | :--- |
| `LinearRegression` | `fit_intercept` | `true` | when `false`, `X`/`y` are assumed centred; `intercept_` stays `0` |
| `Ridge` | `alpha` | `1.0` | `>= 0`; array form (one per target) allowed through `RidgeCV` |
| `RidgeCV` | `alphas` | `[0.1, 1, 10]` | efficient leave-one-out via SVD of `X` (`O(n d min(n,d))`, `cv <- None`); `cv <- Some(k)` switches to k-fold |
| `Lasso` | `alpha` | `1.0` | `0` gives OLS via CD (warns: use `LinearRegression`) |
| `Lasso` | `tol` | `1e-4` | relative to `‖y‖²` for the dual gap |
| `ElasticNet` | `l1_ratio` | `0.5` | `[0, 1]`; `0` is Ridge-like CD, `1` is Lasso |
| `LogisticRegression` | `C` | `1.0` | `> 0`; inverse regularisation (`C = 1/alpha` up to the `n` scaling) |
| `LogisticRegression` | `class_weight` | `None` | `"balanced"` -> `n / (k · bincount(y))`; or a `$dict[i64, float64]` |
| `SGDClassifier` | `alpha` | `1e-4` | `>= 0`; with `learning_rate="optimal"` must be `> 0` |
| `HuberRegressor` | `epsilon` | `1.35` | `>= 1.0`; 95% asymptotic efficiency at the normal |
| `RANSACRegressor` | `min_samples` | `None` | `None` -> `d + 1`; or count, or fraction in `(0, 1)` |
| `RANSACRegressor` | `max_trials` | `100` | stop early when `stop_probability <- 0.99` of an all-inlier sample is reached |
| `QuantileRegressor` | `quantile` | `0.5` | open interval `(0, 1)` |
| `TweedieRegressor` | `power` | `0.0` | `power in (0,1)` is rejected (no such distribution); `link <- "auto"` is identity for `power <= 0`, log otherwise |
| `IsotonicRegression` | `out_of_bounds` | `"nan"` | `"nan"`, `"clip"`, `"raise"` (`raise` -> `MlError::InvalidParameterError`) |

Every class also exposes the inherited `get_params() -> $dict`, `set_params(&$dict)`, `score(&Mat[float64] X, y, sample_weight) -> float64` (R² for regressors, accuracy for classifiers) from `BaseEstimator` / the mixins.

## 14.5 Worked example: regularisation path, CV model selection and a robust fit

```vetra
$import: { $std::ml; }

# Pick alpha by 5-fold CV, then compare the sparse model against Huber on data with outliers.
$fn:"select_and_compare"(&Mat[float64] X, &$arr[float64] y) -> Result[$tuple[float64, usize, float64], MlError] {
    $var: StandardScaler sc <- StandardScaler::new();
    $var: Mat[float64] Xs <- sc.fit_transform(X)?;

    # (1) path + CV: LassoCV internally runs lasso_path once per fold on a shared alpha grid
    $var: LassoCV cv <- LassoCV::new(100u, 5u);
    cv.fit(&Xs, y)?;
    $var: usize nnz <- cv.coef_.iter().filter($lambda(c): c != 0.0).count();

    # (2) robust alternative: Huber is insensitive to the 5% gross outliers that bias OLS
    $var: HuberRegressor hub <- HuberRegressor::new(1.35, 1e-4);
    hub.fit(&Xs, y)?;
    $var: float64 r2_hub <- hub.score(&Xs, y)?;
    $ret Ok((cv.alpha_, nnz, r2_hub));
}

# ASYNC form: fit several penalties concurrently, results joined in index order (deterministic)
$async $fn:"fit_alphas"(&Mat[float64] X, &$arr[float64] y, &$arr[float64] alphas) -> Result[$list[Lasso], MlError] {
    $var: $list[$handle[Result[Lasso, MlError]]] hs <- $list::new();
    for (a in alphas) { hs.push(Lasso::new(a, 1000u, 1e-4, false).fit_async(X, y)); }
    $var: $list[Lasso] out <- $list::new();
    for (h in hs) { out.push($await (h)?); }
    $ret Ok(out);
}

$test: "lasso_path_is_monotone_in_support" {
    $var: (Mat[float64] X, $arr[float64] y) <- make_regression(200u, 20u, 5u, 0.1, Some(0x5EEDu64));
    $var: ($arr[float64] alphas, Mat[float64] coefs, $arr[float64] gaps) <- lasso_path(&X, &y, 1e-3, 50u, None, false);
    assert(alphas[0] > alphas[49]);                          # descending grid
    assert_eq(count_nonzero(coefs.col(0)), 0usize);          # alpha_max: empty model
    assert(count_nonzero(coefs.col(49)) >= 5usize);          # tiny alpha recovers the 5 informative features
    assert(gaps.iter().all($lambda(g): g <= 1e-4));                  # every point converged
}

$bench: "lasso_cd_n10k_d200"(iterations: 10, warmup: 2) {
    $var: (Mat[float64] X, $arr[float64] y) <- make_regression(10000u, 200u, 20u, 0.1, Some(0x5EEDu64));
    black_box(Lasso::new(0.1, 1000u, 1e-4, false).fit(&X, &y));
}
```

`make_regression` returns `(X, y)` as documented in [`std-machine-learning-library.md`](std-machine-learning-library.md); `count_nonzero` is the `$std::ml::utils` helper.

---

# 15. SVM, KERNEL RIDGE & KERNEL APPROXIMATIONS (`$std::ml::svm`, `kernel_ridge`, `kernel_approximation`)

```vetra
$cls: "SVC" { # Platt SMO solver via $std::advmath::SmoQuadraticSolver
    $field: Mat[float64] support_vectors_; $field: $arr[usize] support_; $field: Mat[float64] dual_coef_; $field: $arr[float64] intercept_;
    $mtd: "new"(float64 C <- 1.0, str kernel <- "rbf", u32 degree <- 3u, str gamma <- "scale", float64 coef0 <- 0.0, bool probability <- false) -> SVC;
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> SVC;
    $mtd: "predict"(&Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64];
    $mtd: "decision_function"(&Mat[float64] X) -> Mat[float64];
}

$cls: "NuSVC" { $mtd: "new"(float64 nu <- 0.5, str kernel <- "rbf", bool probability <- false) -> NuSVC; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> NuSVC; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; }
$cls: "LinearSVC" { $field: Mat[float64] coef_; $mtd: "new"(str penalty <- "l2", str loss <- "squared_hinge", float64 C <- 1.0, str dual <- "auto") -> LinearSVC; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> LinearSVC; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; }
$cls: "SVR" { $mtd: "new"(str kernel <- "rbf", float64 C <- 1.0, float64 epsilon <- 0.1, str gamma <- "scale") -> SVR; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> SVR; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "NuSVR" { $mtd: "new"(float64 nu <- 0.5, float64 C <- 1.0, str kernel <- "rbf") -> NuSVR; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> NuSVR; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "LinearSVR" { $field: $arr[float64] coef_; $mtd: "new"(float64 epsilon <- 0.0, float64 C <- 1.0) -> LinearSVR; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> LinearSVR; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "OneClassSVM" { $mtd: "new"(str kernel <- "rbf", float64 nu <- 0.5, str gamma <- "scale") -> OneClassSVM; $mtd: "fit"(&Mat[float64] X) -> OneClassSVM; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; $mtd: "score_samples"(&Mat[float64] X) -> $arr[float64]; }

$cls: "KernelRidge" { $field: Mat[float64] dual_coef_; $mtd: "new"(float64 alpha <- 1.0, str kernel <- "linear", Option[float64] gamma <- None) -> KernelRidge; $mtd: "fit"(&Mat[float64] X, &Mat[float64] y) -> KernelRidge; $mtd: "predict"(&Mat[float64] X) -> Mat[float64]; }
$cls: "RBFSampler" { $mtd: "new"(float64 gamma <- 1.0, usize n_components <- 100u, Option[u64] random_state <- None) -> RBFSampler; $mtd: "fit"(&Mat[float64] X) -> RBFSampler; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
$cls: "Nystroem" { $field: Mat[float64] normalization_; $mtd: "new"(str kernel <- "rbf", Option[float64] gamma <- None, usize n_components <- 100u) -> Nystroem; $mtd: "fit"(&Mat[float64] X) -> Nystroem; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
$cls: "AdditiveChi2Sampler" { $mtd: "new"(u32 sample_steps <- 2u, Option[float64] sample_interval <- None) -> AdditiveChi2Sampler; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
$cls: "SkewedChi2Sampler" { $mtd: "new"(float64 skewedness <- 1.0, usize n_components <- 100u) -> SkewedChi2Sampler; $mtd: "fit"(&Mat[float64] X) -> SkewedChi2Sampler; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
$cls: "PolynomialCountSketch" { $mtd: "new"(float64 gamma <- 1.0, u32 degree <- 2u, usize n_components <- 100u) -> PolynomialCountSketch; $mtd: "fit"(&Mat[float64] X) -> PolynomialCountSketch; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
```


## 15.1 Solver internals: SMO (libsvm family) and dual coordinate descent (liblinear family)

| Estimator | Algorithm | Stopping | Memory |
| :--- | :--- | :--- | :--- |
| `SVC`, `NuSVC`, `SVR`, `NuSVR`, `OneClassSVM` | SMO with second-order working-set selection (WSS2, Fan-Chen-Lin 2005), shrinking, LRU kernel-row cache | `max_j (-y_j ∇f_j) - min_i (-y_i ∇f_i) < tol` with `tol <- 1e-3`; `max_iter <- -1` (unbounded) | `n_sv · d` for the model + `cache_size` MiB of kernel rows (`<- 200.0`) |
| `LinearSVC` | dual coordinate descent (Hsieh et al. 2008) for `L2` penalty; primal trust-region Newton for `squared_hinge` with `dual <- false`; coordinate descent for `L1` penalty | projected-gradient gap `< tol <- 1e-4`, `max_iter <- 1000u` | `O(nnz)` + `n` duals |
| `LinearSVR` | same dual CD on the `epsilon_insensitive` / `squared_epsilon_insensitive` loss | as `LinearSVC` | as `LinearSVC` |
| `SGDOneClassSVM` | online SGD on the OC-SVM primal (see 1.2) | epoch loss change `< tol` | `O(d)` |

Dual problem solved by `SVC` (binary): `min_α ½ αᵀQα - eᵀα` s.t. `0 <= α_i <= C_i`, `yᵀα = 0`, `Q_ij = y_i y_j K(x_i, x_j)`; `C_i = C · class_weight[y_i] · sample_weight_i`. Prediction `f(x) = Σ_i α_i y_i K(x_i, x) + b`; `support_`, `dual_coef_` (= `α_i y_i`), `intercept_` (`b`), `n_support_` (per class) and `support_vectors_` are stored. Multi-class is **one-vs-one**: `k(k-1)/2` binary SVMs, voting with ties broken by lower class index; `dual_coef_` has shape `[k-1, n_sv]` as in libsvm. `decision_function_shape <- "ovr"` (default) post-processes the OvO scores into `[n, k]` by the monotonic transformation of the vote counts plus the normalised aggregated confidences; `"ovo"` returns the raw `[n, k(k-1)/2]` scores. `break_ties <- true` resolves `predict` ties with the `ovr` scores (argmax) at an extra `O(n k)` cost.

`NuSVC` replaces `C` by `nu in (0, 1]`: an upper bound on the fraction of margin errors and lower bound on the fraction of support vectors. It is feasible only if `nu · n / 2 <= min(n_class_a, n_class_b)` for every class pair; otherwise `fit` returns `ERR_LINNB_INFEASIBLE_NU`. `OneClassSVM` requires `nu in (0, 1]`; `predict` returns `+1` inliers / `-1` outliers, `score_samples` is `f(x) + ρ` (the offset-shifted decision value), `decision_function` is `f(x)`.

SMO convergence caveat: a non-PSD kernel (`sigmoid` with arbitrary `gamma`/`coef0`, or a user-supplied indefinite precomputed matrix) can leave a duality gap with no violating pair; the solver then terminates with `ERR_LINNB_SMO_NO_PROGRESS` (`strict_convergence`) or the `$state_sol_max_iter_warn` terminal state otherwise.

## 15.2 Kernels

```vetra
$enum: KernelKind { Linear, Poly, Rbf, Sigmoid, Precomputed, Callable }

# Kernel specification shared by SVC/NuSVC/SVR/NuSVR/OneClassSVM/KernelRidge/Nystroem/KernelPCA-style consumers.
$struct: KernelSpec {
    KernelKind kind <- KernelKind::Rbf;
    u32 degree <- 3u;                    # Poly only; >= 1
    float64 gamma <- 0.0;                # 0.0 = resolve from gamma_mode
    str gamma_mode <- "scale";           # "scale" = 1/(d·Var(X)), "auto" = 1/d
    float64 coef0 <- 0.0;                # Poly, Sigmoid
    Option[Fn[Mat[float64](&Mat[float64], &Mat[float64])]] callable <- None;   # Callable only: returns the [n_a, n_b] Gram block
}
```

| Kernel | `K(x, z)` | Parameters | PSD |
| :--- | :--- | :--- | :-: |
| `linear` | `xᵀz` | - | yes |
| `poly` | `(γ xᵀz + coef0)^degree` | `degree`, `gamma`, `coef0` | yes for `γ > 0`, `coef0 >= 0` |
| `rbf` | `exp(-γ ‖x - z‖²)` | `gamma` | yes |
| `sigmoid` | `tanh(γ xᵀz + coef0)` | `gamma`, `coef0` | no (conditionally PSD at best) |
| `precomputed` | caller supplies Gram matrix | `fit` takes `[n, n]`, `predict` takes `[m, n]` | caller's responsibility |
| callable | user function | - | caller's responsibility |

`gamma <- "scale"` evaluates `1 / (d · X.var())` (global variance over all entries, computed once in `fit` and stored in `gamma_`); `"auto"` evaluates `1 / d`. `gamma_` is the resolved value and is what `predict` uses. Laplacian, chi-squared, cosine and additive-chi2 kernels are available as functions (`PairwiseKernelOps::laplacian_kernel`, `chi2_kernel`, `cosine_similarity`, ...) in [`std-advanced-math-library.md`](../math/std-advanced-math-library.md) (`PairwiseKernelOps`) and plug into `SVC` through `precomputed` or `callable`. Sparse inputs use a sparse dot product inside the kernel row computation; dense and sparse `X` give identical `float64` results up to summation order.

## 15.3 Probability, class weights and decision shapes

- **Platt scaling** (`probability <- true`): after the main fit, a 5-fold internal CV yields out-of-fold decision values `f_i`; a sigmoid `P(y=1|f) = 1/(1 + exp(A f + B))` is fitted by regularised maximum likelihood with Lin-Lin-Weng's Newton method (targets `t_i = (N_+ + 1)/(N_+ + 2)` / `1/(N_- + 2)` to avoid `0/1`). Multi-class probabilities couple the pairwise estimates with Wu-Lin-Weng's second method. Cost: `~5x` the fit time and one extra `O(n_sv)` per predicted pair; `predict_proba` and `predict` can disagree on boundary points because the sigmoid is monotone but pairwise coupling is not argmax-consistent.
- `class_weight` accepts `None`, `"balanced"` (`n / (k · count_c)`), or `$dict[i64, float64]`; it scales `C` per class. `sample_weight` scales `C` per sample (weights `0` remove the sample from the dual).
- `LinearSVC` multi-class is one-vs-rest (`k` binary problems, `crammer_singer` available as `multi_class <- "crammer_singer"` for the joint formulation); it has no `predict_proba` (wrap in `CalibratedClassifierCV`, see [`std-machine-learning-library.md`](std-machine-learning-library.md)).

## 15.4 Kernel approximation: map once, then use a linear model

| Class | Feature map | `n_components` default | Notes |
| :--- | :--- | :-: | :--- |
| `RBFSampler` | Random Fourier features `√(2/D) cos(Wx + b)`, `W ~ N(0, 2γ I)`, `b ~ U(0, 2π)` | 100 | approximation error `O(1/√D)`; deterministic given `random_state` |
| `Nystroem` | `K_nm K_mm^{-1/2}` with `m` landmark rows chosen uniformly (or by `random_state`) | 100 | any kernel in 2.2; `normalization_` caches `K_mm^{-1/2}` via SVD with `1e-12` floor |
| `AdditiveChi2Sampler` | closed-form `2k-1` features per input per `sample_steps` | `d · (2·steps - 1)` | non-negative input only (else `ERR_LINNB_NEGATIVE_FEATURE`) |
| `SkewedChi2Sampler` | random features for the skewed chi-squared kernel | 100 | `skewedness > -min(X)` |
| `PolynomialCountSketch` | TensorSketch of the degree-`p` polynomial kernel via FFT of Count Sketches | 100 | `O(nnz + D log D)` per sample, approximates `(γ xᵀz + coef0)^degree` |

All approximators are `TransformerMixin`s: `fit` (COMPUTE) stores the random projection or landmarks; `transform` is pure and thread-safe. `Nystroem.fit` returns `ERR_LINNB_KERNEL_PARAMETER` for `gamma <= 0` or `degree < 1`, and `MlError::InvalidParameterError` for `n_components > n_samples` (`n_components` is clipped with a warning in `lenient` mode only).

## 15.5 Worked example: precomputed-kernel SVC with calibration and a feasibility check

```vetra
$import: { $std::ml; }

$fn:"fit_calibrated_svc"(&Mat[float64] X_tr, &$arr[i64] y_tr, &Mat[float64] X_te) -> Result[Mat[float64], MlError] {
    # (1) scale inside a pipeline so test data never leaks into the scaler
    $var: StandardScaler sc <- StandardScaler::new();
    $var: Mat[float64] A <- sc.fit_transform(&X_tr)?;
    $var: Mat[float64] B <- sc.transform(&X_te)?;

    # (2) RBF Gram matrices computed once and reused across the C grid (GridSearchCV over `precomputed` reuses them)
    $var: float64 gamma <- 1.0 / (A.cols() as float64 * A.variance());
    $var: Mat[float64] K_tr <- PairwiseKernelOps::rbf_kernel(&A, Some(&A), Some(gamma));
    $var: Mat[float64] K_te <- PairwiseKernelOps::rbf_kernel(&B, Some(&A), Some(gamma));

    $var: SVC svc <- SVC::new(10.0, "precomputed", 3u, "scale", 0.0, true);   # probability <- true: Platt + pairwise coupling
    svc.fit(&K_tr, &y_tr, None)?;
    $ret Ok(svc.predict_proba(&K_te)?);
}

$test: "svc_kkt_conditions_hold" {
    $var: (Mat[float64] X, $arr[i64] y) <- make_classification(300u, 8u, 4u, 2u, Some(7u64));
    $var: SVC svc <- SVC::new(1.0, "rbf", 3u, "scale", 0.0, false);
    svc.fit(&X, &y, None).unwrap();
    $var: float64 box <- svc.dual_coef_.abs().max();
    assert(box <= 1.0 + 1e-9);                                  # 0 <= alpha_i <= C
    assert(svc.dual_coef_.sum().abs() < 1e-6);                  # sum_i alpha_i y_i = 0 (binary)
}

$test: "nusvc_rejects_infeasible_nu" {
    $var: Mat[float64] X <- Mat::from_rows([[0.0], [1.0], [2.0], [3.0], [4.0], [5.0]]);
    $var: $arr[i64] y <- [0, 0, 0, 0, 0, 1];                    # minority class has 1 sample
    assert_eq(NuSVC::new(0.9, "rbf", false).fit(&X, &y), Err(LinearNeighborsError::ERR_LINNB_INFEASIBLE_NU));
}

$bench: "svc_rbf_fit_n5k_d50"(iterations: 5, warmup: 1) {
    $var: (Mat[float64] X, $arr[i64] y) <- make_classification(5000u, 50u, 10u, 2u, Some(1u64));
    black_box(SVC::new(1.0, "rbf", 3u, "scale", 0.0, false).fit(&X, &y, None));
}
```

---

# 16. NEIGHBORS, NAIVE BAYES, LDA/QDA, GAUSSIAN PROCESSES & CROSS-DECOMPOSITION

```vetra
# 1. Nearest Neighbors ($std::ml::neighbors — backed by $tree[SpatialNeighborLeaf] KDTree/BallTree & $graph[NeighborEdge] StaticCsrGraph)
$struct: SpatialNeighborLeaf { $arr[usize] point_indices; $arr[float64] centroid; float64 radius; }
$struct: NeighborEdge { float64 distance; }
$struct: KernelEdge { float64 similarity; }

$cls: "NearestNeighbors" {
    $field: $tree[SpatialNeighborLeaf] spatial_tree_; $field: $graph[NeighborEdge] knn_graph_;
    $mtd: "new"(u32 n_neighbors <- 5u, float64 radius <- 1.0, str algorithm <- "auto", str metric <- "minkowski", u32 p <- 2u) -> NearestNeighbors;
    $mtd: "fit"(&Mat[float64] X) -> NearestNeighbors;
    $mtd: "kneighbors"(Option[&Mat[float64]] X <- None, Option[u32] n_neighbors <- None, bool return_distance <- true) -> (Mat[float64] dist, Mat[usize] indices);
    $mtd: "radius_neighbors"(Option[&Mat[float64]] X <- None, Option[float64] radius <- None) -> ($arr[$arr[float64]] dist, $arr[$arr[usize]] indices);
    $mtd: "kneighbors_graph"(Option[&Mat[float64]] X <- None, str mode <- "connectivity") -> $graph[NeighborEdge];
}

$cls: "KNeighborsClassifier" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $mtd: "new"(u32 n_neighbors <- 5u, str weights <- "uniform", str metric <- "minkowski") -> KNeighborsClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> KNeighborsClassifier; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64]; }
$cls: "KNeighborsRegressor" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $mtd: "new"(u32 n_neighbors <- 5u, str weights <- "uniform", str metric <- "minkowski") -> KNeighborsRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> KNeighborsRegressor; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "RadiusNeighborsClassifier" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $mtd: "new"(float64 radius <- 1.0, str weights <- "uniform") -> RadiusNeighborsClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> RadiusNeighborsClassifier; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; }
$cls: "RadiusNeighborsRegressor" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $mtd: "new"(float64 radius <- 1.0, str weights <- "uniform") -> RadiusNeighborsRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> RadiusNeighborsRegressor; $mtd: "predict"(&Mat[float64] X) -> $arr[float64]; }
$cls: "KNeighborsTransformer" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $field: $graph[NeighborEdge] knn_graph_; $mtd: "new"(str mode <- "distance", u32 n_neighbors <- 5u) -> KNeighborsTransformer; $mtd: "fit"(&Mat[float64] X) -> KNeighborsTransformer; $mtd: "transform"(&Mat[float64] X) -> SparseMat[float64]; }
$cls: "RadiusNeighborsTransformer" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $field: $graph[NeighborEdge] knn_graph_; $mtd: "new"(str mode <- "distance", float64 radius <- 1.0) -> RadiusNeighborsTransformer; $mtd: "fit"(&Mat[float64] X) -> RadiusNeighborsTransformer; $mtd: "transform"(&Mat[float64] X) -> SparseMat[float64]; }
$cls: "LocalOutlierFactor" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $field: $arr[float64] negative_outlier_factor_; $mtd: "new"(u32 n_neighbors <- 20u, str contamination <- "auto", bool novelty <- false) -> LocalOutlierFactor; $mtd: "fit_predict"(&Mat[float64] X) -> $arr[i64]; $mtd: "score_samples"(&Mat[float64] X) -> $arr[float64]; }
$cls: "NeighborhoodComponentsAnalysis" { $field: Mat[float64] components_; $mtd: "new"(Option[usize] n_components <- None, str init <- "auto", u32 max_iter <- 50u) -> NeighborhoodComponentsAnalysis; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> NeighborhoodComponentsAnalysis; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
$cls: "NearestCentroid" { $field: Mat[float64] centroids_; $mtd: "new"(str metric <- "euclidean", Option[float64] shrink_threshold <- None) -> NearestCentroid; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> NearestCentroid; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; }
$cls: "KernelDensity" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $mtd: "new"(float64 bandwidth <- 1.0, str algorithm <- "auto", str kernel <- "gaussian", str metric <- "euclidean") -> KernelDensity; $mtd: "fit"(&Mat[float64] X) -> KernelDensity; $mtd: "score_samples"(&Mat[float64] X) -> $arr[float64]; $mtd: "sample"(usize n_samples <- 1u) -> Mat[float64]; }

# 2. Naive Bayes & Discriminant Analysis ($std::ml::naive_bayes, discriminant_analysis)
$cls: "GaussianNB" { $field: Mat[float64] theta_; $field: Mat[float64] var_; $field: $arr[float64] class_prior_; $mtd: "new"(float64 var_smoothing <- 1e-9) -> GaussianNB; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> GaussianNB; $mtd: "partial_fit"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[i64]] classes <- None) -> GaussianNB; $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64]; }
$cls: "MultinomialNB" { $field: Mat[float64] feature_log_prob_; $mtd: "new"(float64 alpha <- 1.0, bool fit_prior <- true) -> MultinomialNB; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> MultinomialNB; $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64]; }
$cls: "ComplementNB" { $mtd: "new"(float64 alpha <- 1.0, bool norm <- false) -> ComplementNB; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> ComplementNB; $mtd: "predict"(&Mat[float64] X) -> $arr[i64]; }
$cls: "BernoulliNB" { $mtd: "new"(float64 alpha <- 1.0, Option[float64] binarize <- Some(0.0)) -> BernoulliNB; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> BernoulliNB; $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64]; }
$cls: "CategoricalNB" { $mtd: "new"(float64 alpha <- 1.0) -> CategoricalNB; $mtd: "fit"(&Mat[i64] X, &$arr[i64] y) -> CategoricalNB; $mtd: "predict_proba"(&Mat[i64] X) -> Mat[float64]; }

$cls: "LinearDiscriminantAnalysis" {
    $field: Mat[float64] coef_; $field: Mat[float64] scalings_; $field: $arr[float64] explained_variance_ratio_;
    $mtd: "new"(str solver <- "svd", Option[float64] shrinkage <- None, Option[usize] n_components <- None) -> LinearDiscriminantAnalysis;
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> LinearDiscriminantAnalysis;
    $mtd: "transform"(&Mat[float64] X) -> Mat[float64];
    $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64];
}

$cls: "QuadraticDiscriminantAnalysis" {
    $field: $list[Mat[float64]] covariance_; $field: Mat[float64] means_;
    $mtd: "new"(float64 reg_param <- 0.0, bool store_covariance <- false) -> QuadraticDiscriminantAnalysis;
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> QuadraticDiscriminantAnalysis;
    $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64];
}

# 3. Gaussian Processes & Cross Decomposition ($std::ml::gaussian_process, cross_decomposition)
$trait: GpKernel {
    $fn:"eval_k"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, bool eval_gradient <- false) -> (Mat[float64] K, Option[Tensor[float64]] K_grad);
    $fn:"diag"(&Mat[float64] X) -> $arr[float64];
    $fn:"is_stationary"() -> bool;
}

# Kernel value types: each implements GpKernel (Section 3.5); hyperparameter bounds are log-scale for the optimiser
$struct: RBF              { float64 length_scale <- 1.0; (float64, float64) length_scale_bounds <- (1e-5, 1e5); }
$struct: Matern           { float64 length_scale <- 1.0; float64 nu <- 1.5; }
$struct: RationalQuadratic{ float64 length_scale <- 1.0; float64 alpha <- 1.0; }
$struct: ExpSineSquared   { float64 length_scale <- 1.0; float64 periodicity <- 1.0; }
$struct: DotProduct       { float64 sigma_0 <- 1.0; }
$struct: WhiteKernel      { float64 noise_level <- 1.0; }
$struct: ConstantKernel   { float64 constant_value <- 1.0; }

$cls: "GaussianProcessRegressor" {
    $field: Mat[float64] L_; $field: $arr[float64] alpha_; $field: float64 log_marginal_likelihood_value_;
    $mtd: "new"[K: GpKernel](K kernel, float64 alpha <- 1e-10, u32 n_restarts_optimizer <- 0u, bool normalize_y <- false) -> GaussianProcessRegressor;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> GaussianProcessRegressor;
    $mtd: "predict"(&Mat[float64] X, bool return_std <- false, bool return_cov <- false) -> ($arr[float64] mean, Option[$arr[float64]] std_out, Option[Mat[float64]] cov_out);
    $mtd: "sample_y"(&Mat[float64] X, usize n_samples <- 1u) -> Mat[float64];
}

$cls: "GaussianProcessClassifier" {
    $mtd: "new"[K: GpKernel](K kernel, u32 max_iter_predict <- 100u, str multi_class <- "one_vs_rest") -> GaussianProcessClassifier;
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> GaussianProcessClassifier;
    $mtd: "predict_proba"(&Mat[float64] X) -> Mat[float64];
}

$cls: "PLSRegression" { $field: Mat[float64] x_weights_; $field: Mat[float64] y_loadings_; $field: Mat[float64] coef_; $mtd: "new"(usize n_components <- 2u, bool scale <- true) -> PLSRegression; $mtd: "fit"(&Mat[float64] X, &Mat[float64] Y) -> PLSRegression; $mtd: "predict"(&Mat[float64] X) -> Mat[float64]; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
$cls: "PLSCanonical" { $mtd: "new"(usize n_components <- 2u, str algorithm <- "nipals") -> PLSCanonical; $mtd: "fit"(&Mat[float64] X, &Mat[float64] Y) -> PLSCanonical; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
$cls: "PLSSVD" { $mtd: "new"(usize n_components <- 2u) -> PLSSVD; $mtd: "fit"(&Mat[float64] X, &Mat[float64] Y) -> PLSSVD; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }
$cls: "CCA" { $mtd: "new"(usize n_components <- 2u, u32 max_iter <- 500u) -> CCA; $mtd: "fit"(&Mat[float64] X, &Mat[float64] Y) -> CCA; $mtd: "transform"(&Mat[float64] X) -> Mat[float64]; }

$struct: $state_sol_init          { str solver_kind; float64 tol; }
$struct: $state_sol_stepping      { u32 iter; float64 dual_gap; }
$struct: $state_sol_line_search   { float64 step_size; }
$struct: $state_sol_converged     { u32 n_iter; }
$struct: $state_sol_max_iter_warn { u32 max_iter; }

$stmac: ($name <- "IterativeSolverFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_sol_init, $struct:$state_sol_stepping, $struct:$state_sol_line_search, $struct:$state_sol_converged, $struct:$state_sol_max_iter_warn];
    $init: $struct:$state_sol_init;
    $transition: (from: $state_sol_init, to: $state_sol_stepping, on: trigger);
    $transition: (from: $state_sol_stepping, to: $state_sol_line_search, on: trigger);
    $transition: (from: $state_sol_line_search, to: $state_sol_stepping, on: trigger);
    $transition: (from: $state_sol_stepping, to: $state_sol_converged, on: trigger);
    $transition: (from: $state_sol_stepping, to: $state_sol_max_iter_warn, on: trigger);
}

$export: {
    SpatialNeighborLeaf, NeighborEdge, KernelEdge,
    LinearRegression, Ridge, RidgeCV, RidgeClassifier, RidgeClassifierCV, Lasso, LassoCV, ElasticNet, ElasticNetCV,
    Lars, LarsCV, LassoLars, LassoLarsCV, LassoLarsIC, OrthogonalMatchingPursuit, OrthogonalMatchingPursuitCV,
    MultiTaskLasso, MultiTaskLassoCV, MultiTaskElasticNet, MultiTaskElasticNetCV,
    LogisticRegression, LogisticRegressionCV, SGDClassifier, SGDRegressor, SGDOneClassSVM,
    Perceptron, PassiveAggressiveClassifier, PassiveAggressiveRegressor,
    BayesianRidge, ARDRegression, HuberRegressor, RANSACRegressor, TheilSenRegressor,
    QuantileRegressor, PoissonRegressor, GammaRegressor, TweedieRegressor, IsotonicRegression, ridge_regression,
    lasso_path, enet_path, lars_path, lars_path_gram, orthogonal_mp, orthogonal_mp_gram, isotonic_regression, check_increasing, l1_min_c, ridge_regression_path,
    LinearNeighborsError, KernelKind, KernelSpec,
    SVC, NuSVC, LinearSVC, SVR, NuSVR, LinearSVR, OneClassSVM, KernelRidge,
    RBFSampler, Nystroem, AdditiveChi2Sampler, SkewedChi2Sampler, PolynomialCountSketch,
    NearestNeighbors, KNeighborsClassifier, KNeighborsRegressor, RadiusNeighborsClassifier, RadiusNeighborsRegressor,
    KNeighborsTransformer, RadiusNeighborsTransformer, LocalOutlierFactor, NeighborhoodComponentsAnalysis, NearestCentroid, KernelDensity,
    GaussianNB, MultinomialNB, ComplementNB, BernoulliNB, CategoricalNB, LinearDiscriminantAnalysis, QuadraticDiscriminantAnalysis,
    GpKernel, Hyperparameter, KernelSum, KernelProduct, KernelExponentiation, CompoundKernel, PairwiseKernelAdapter,
    kernel_hyperparameters, log_marginal_likelihood, kneighbors_graph, radius_neighbors_graph, sort_graph_by_row_values,
    RBF, Matern, RationalQuadratic, ExpSineSquared, DotProduct, WhiteKernel, ConstantKernel,
    GaussianProcessRegressor, GaussianProcessClassifier, PLSRegression, PLSCanonical, PLSSVD, CCA,
    $IterativeSolverFSM, $state_sol_init, $state_sol_stepping, $state_sol_line_search, $state_sol_converged, $state_sol_max_iter_warn
};
```


## 16.1 Spatial indexes, metrics and the `algorithm` selector

`NearestNeighbors` and every estimator built on it (`KNeighbors*`, `RadiusNeighbors*`, `*Transformer`, `LocalOutlierFactor`, `KernelDensity`, `NeighborhoodComponentsAnalysis`) delegate to the index classes `KDTree` and `BallTree` of [`std-advanced-math-library.md`](../math/std-advanced-math-library.md) (`query`, `query_radius`, `kernel_density`) or to the chunked brute-force path of `PairwiseKernelOps`. `algorithm <- "auto"` resolves **once, at `fit`**, and the choice is stored in `effective_algorithm_`:

| Condition | Chosen | Why |
| :--- | :--- | :--- |
| `metric == "precomputed"` or sparse `X` or `metric` callable | `brute` | trees need coordinates and a metric with the triangle inequality |
| `n_neighbors >= n / 2` | `brute` | tree pruning stops paying off |
| `d <= 15` and metric in `KDTree`'s set | `kd_tree` | axis-aligned boxes prune well at low `d` |
| otherwise (`d > 15` or metric only in `BallTree`'s set) | `ball_tree` | hyperspheres degrade more slowly |

| Metric | `kd_tree` | `ball_tree` | `brute` | Note |
| :--- | :-: | :-: | :-: | :--- |
| `euclidean`, `l2`, `minkowski(p)` (`p >= 1`), `manhattan`, `l1`, `cityblock`, `chebyshev`, `infinity` | yes | yes | yes | `p < 1` is not a metric: `ERR_LINNB_INVALID_METRIC` |
| `seuclidean` (needs `V`), `mahalanobis` (needs `VI`) | no | yes | yes | |
| `hamming`, `canberra`, `braycurtis`, `jaccard`, `dice`, `rogerstanimoto`, `russellrao`, `sokalmichener`, `sokalsneath`, `matching` | no | yes | yes | boolean/count metrics; non-binary input is thresholded at `0` |
| `haversine` | no | yes | yes | `d == 2` (lat, lon radians); great-circle on the unit sphere |
| `cosine`, `correlation` | no | no | yes | not a metric (no triangle inequality); use L2-normalised input with `euclidean` for an index-accelerated equivalent |
| `precomputed` | no | no | yes | `X` is the `[n, n]` (fit) / `[m, n]` (query) distance matrix |
| callable `Fn[float64(&$arr[float64], &$arr[float64])]` | no | yes (slow path, GIL-free) | yes | must be a metric for the tree result to be exact |

Requesting an unsupported (metric, algorithm) pair returns `ERR_LINNB_INVALID_METRIC`. `leaf_size <- 30u` trades build time against query time and memory (`~ n / leaf_size` nodes); it never changes results.

Free functions mirroring `sklearn.neighbors`:

```vetra
$fn:"kneighbors_graph"(&Mat[float64] X, usize n_neighbors, str mode <- "connectivity", str metric <- "minkowski", u32 p <- 2u, bool include_self <- false) -> SparseMat[float64];
$fn:"radius_neighbors_graph"(&Mat[float64] X, float64 radius, str mode <- "connectivity", str metric <- "minkowski", u32 p <- 2u, bool include_self <- false) -> SparseMat[float64];
$fn:"sort_graph_by_row_values"(&mut SparseMat[float64] graph, bool warn_when_not_sorted <- true) -> void;   # canonicalises a precomputed neighbor graph (CSR rows ascending by value)
```

`mode <- "connectivity"` stores `1.0`, `"distance"` stores the metric value; both CSR with `n_neighbors` entries per row (`radius_neighbors_graph`: variable). `include_self <- false` excludes the query point itself when `X` is also the index (mirrors `kneighbors(None)`).

## 16.2 Neighbor-based estimators: semantics

- `kneighbors(X <- None)`: with `X <- None`, the training points query their own index and **exclude themselves** (one extra neighbour is fetched and the self-match dropped, using index identity not distance `0`, so duplicates stay). Returns `(dist, indices)` sorted ascending; ties broken by lower training index.
- `weights <- "uniform"` votes equally; `"distance"` uses `1/d` with exact-match handling (all weight to zero-distance points); a callable weight `Fn[Mat[float64](&Mat[float64])]` is accepted. `predict_proba` is the weighted class frequency among the `k` neighbours.
- `RadiusNeighborsClassifier(outlier_label)`: `None` -> a query with an empty neighbourhood returns `ERR_LINNB_EMPTY_NEIGHBORHOOD`; `Some(label)` assigns that label; `"most_frequent"` assigns the training mode. `RadiusNeighborsRegressor` returns `NaN` for empty neighbourhoods.
- `LocalOutlierFactor`: `reach_dist_k(a, b) = max(d_k(b), d(a, b))`, `lrd(a) = 1 / mean_{b in N_k(a)} reach_dist_k(a, b)`, `LOF(a) = mean_{b in N_k(a)} lrd(b) / lrd(a)`; `negative_outlier_factor_ = -LOF`. `contamination <- "auto"` uses `offset_ = -1.5`; a float in `(0, 0.5]` sets `offset_` to that percentile of the training scores. `novelty <- false` allows only `fit_predict`; `novelty <- true` allows `predict`/`score_samples`/`decision_function` on **new** data (and then `fit_predict` is rejected to avoid mixing the two semantics). Duplicate points (`lrd = ∞`) are handled with a `1e-10` floor on the reach-distance mean.
- `KernelDensity`: kernels `gaussian`, `tophat`, `epanechnikov`, `exponential`, `linear`, `cosine`, each normalised to integrate to 1 in `d` dimensions; `score_samples` returns **log** density; `atol`/`rtol` enable the dual-tree approximation (error bound `rtol` relative, `atol` absolute); `sample` is exact for `gaussian` and `tophat` only (`MlError::InvalidParameterError` otherwise).
- `NearestCentroid(shrink_threshold)`: nearest class mean under `metric`; with `shrink_threshold` applies Tibshirani's nearest shrunken centroid soft-thresholding of the standardised centroid deviations (feature selection by shrinking to zero).
- `NeighborhoodComponentsAnalysis`: maximises the expected leave-one-out soft-neighbour accuracy with L-BFGS over the linear map `A` (`init <- "auto"` -> PCA if `n_components <= min(n, d)`, LDA-based if the classes allow, else identity); `O(n² d)` per iteration for the softmax over all pairs, so it is chunked.

## 16.3 Naive Bayes: model summary

| Estimator | Likelihood | Fitted attributes | Update (`partial_fit`) |
| :--- | :--- | :--- | :--- |
| `GaussianNB` | `N(x_j; θ_cj, σ²_cj + ε)`, `ε = var_smoothing · max_j Var(X_j)` | `theta_`, `var_`, `class_count_`, `class_prior_`, `epsilon_` | Chan-Golub-LeVeque parallel mean/variance merge (exact) |
| `MultinomialNB` | `P(x|c) ∝ Π θ_cj^{x_j}`, `θ_cj = (N_cj + alpha) / (N_c + alpha d)` | `feature_log_prob_`, `class_log_prior_`, `feature_count_` | counts accumulate |
| `ComplementNB` | complement-class weights (`norm <- true` L2-normalises the weight vectors) | `feature_log_prob_`, `feature_all_` | counts accumulate |
| `BernoulliNB` | `P(x_j|c) = θ_cj x_j + (1-θ_cj)(1-x_j)` after `binarize` threshold | `feature_log_prob_` | counts accumulate |
| `CategoricalNB` | one categorical distribution per feature per class; `min_categories` fixes the category count | `category_count_`, `feature_log_prob_`, `n_categories_` | counts accumulate |

Prediction is done in log space (`log P(c) + Σ_j log P(x_j|c)`, `logsumexp` normalisation for `predict_proba`), so underflow cannot occur; `alpha <- 0` is clipped to `1e-10` (with a warning) to avoid `-∞`. `priors` (`Option[$arr[float64]]`) overrides learned priors and must sum to `1` (`MlError::InvalidParameterError`); `fit_prior <- false` uses uniform priors. `MultinomialNB`/`ComplementNB`/`CategoricalNB` reject negative entries with `ERR_LINNB_NEGATIVE_FEATURE`.

## 16.4 Discriminant analysis

- `LinearDiscriminantAnalysis` solvers: `svd` (default; no covariance matrix formed, supports `transform`, no shrinkage), `lsqr` (least squares; shrinkage allowed; no `transform`), `eigen` (generalised eigenproblem `S_b v = λ S_w v`; shrinkage and `transform`). `shrinkage <- Some(s)` blends `Σ̂ = (1-s) Σ_emp + s · μ I` with `μ = trace(Σ_emp)/d`; `"auto"` selects `s` by the Ledoit-Wolf closed form on standardised features. `n_components <= min(k - 1, d)`; `priors` default to empirical class frequencies. `explained_variance_ratio_` is defined for `svd` and `eigen`.
- `QuadraticDiscriminantAnalysis`: per-class covariance `Σ_c`, regularised `Σ_c(reg) = (1 - reg_param) Σ_c + reg_param · I`; scores `-½ (x-μ_c)ᵀ Σ_c⁻¹ (x-μ_c) - ½ log|Σ_c| + log π_c`; a rank-deficient class covariance with `reg_param <- 0` is detected through the SVD (rank < `d`) and surfaced as `MlError::ConvergenceWarning` ("variables are collinear"); the pseudo-inverse is used.
- Both are `ClassifierMixin`s with `predict`, `predict_proba`, `predict_log_proba`, `decision_function`.

## 16.5 Gaussian processes: kernels, hyperparameters, inference

```vetra
# Kernel composition (every kernel below implements GpKernel; hyperparameters are exposed in log space to the optimiser)
$struct: Hyperparameter { str name; str value_type; (float64, float64) bounds; usize n_elements <- 1usize; bool fixed <- false; }

$cls: "KernelSum"          implements GpKernel { $field: Any k1; $field: Any k2; $mtd: "new"[A: GpKernel, B: GpKernel](A k1, B k2) -> KernelSum; }
$cls: "KernelProduct"      implements GpKernel { $field: Any k1; $field: Any k2; $mtd: "new"[A: GpKernel, B: GpKernel](A k1, B k2) -> KernelProduct; }
$cls: "KernelExponentiation" implements GpKernel { $field: Any base; $field: float64 exponent; $mtd: "new"[A: GpKernel](A base, float64 exponent) -> KernelExponentiation; }
$cls: "CompoundKernel"     implements GpKernel { $mtd: "new"(&$list[Any] kernels) -> CompoundKernel; }       # stacks per-class kernels for GaussianProcessClassifier(one_vs_rest)
$cls: "PairwiseKernelAdapter" implements GpKernel { $mtd: "new"(float64 gamma <- 1.0, float64 gamma_lower <- 1e-5, float64 gamma_upper <- 1e5, str metric <- "linear") -> PairwiseKernelAdapter; }
$fn:"kernel_hyperparameters"(&Any kernel) -> $list[Hyperparameter];
$fn:"log_marginal_likelihood"(&GaussianProcessRegressor gp, Option[&$arr[float64]] theta <- None, bool eval_gradient <- false) -> $tuple[float64, Option[$arr[float64]]];
```

| Kernel | `k(x, z)` | Hyperparameters (bounds) | Stationary |
| :--- | :--- | :--- | :-: |
| `ConstantKernel` | `c` | `constant_value (1e-5, 1e5)` | yes |
| `WhiteKernel` | `σ² δ(x, z)` | `noise_level (1e-5, 1e5)` | yes |
| `RBF` | `exp(-d²/(2ℓ²))` (isotropic) or per-dimension `ℓ` array (ARD) | `length_scale (1e-5, 1e5)` | yes |
| `Matern` | `(2^{1-ν}/Γ(ν)) (√(2ν) d/ℓ)^ν K_ν(√(2ν) d/ℓ)`; closed forms for `ν = 0.5, 1.5, 2.5`; `ν = ∞` equals RBF | `length_scale`, `nu` (fixed) | yes |
| `RationalQuadratic` | `(1 + d²/(2αℓ²))^{-α}` | `length_scale`, `alpha` | yes |
| `ExpSineSquared` | `exp(-2 sin²(π d / p) / ℓ²)` | `length_scale`, `periodicity` | yes |
| `DotProduct` | `σ₀² + xᵀz` | `sigma_0` | no |

The `$struct` kernels of Section 16 are value types; they are *used* through a kernel handle: `GaussianProcessRegressor::new(kernel)` accepts any `K: GpKernel`. Composition is explicit (`KernelSum::new(a, b)`, `KernelProduct::new(a, b)`, `KernelExponentiation::new(a, p)`); operator sugar (`+`, `*`, `**`) on kernels is **not** defined here (operator overloading is outside this file's scope; see the operator convention in [`operations.md`](../../conventions/operations.md)).

**Inference** (`GaussianProcessRegressor`): `K = k(X, X) + alpha I`; `L = chol(K)`; `α = Lᵀ \ (L \ y)`; `μ(x*) = k(x*, X) α`; `σ²(x*) = k(x*,x*) - ‖L \ k(X, x*)‖²`; `log p(y|X,θ) = -½ yᵀα - Σ log L_ii - n/2 log 2π`. Hyperparameters are optimised by L-BFGS-B on the log-marginal-likelihood with analytic gradient `½ tr((ααᵀ - K⁻¹) ∂K/∂θ)`; `n_restarts_optimizer` restarts draw `log θ` uniformly in the bounds (first run starts at the initial value); `optimizer <- None` freezes `θ`. If Cholesky fails, jitter escalates `alpha · {1, 10, 100, 1000}`; after that `ERR_LINNB_NOT_POSITIVE_DEFINITE` is returned. `normalize_y <- true` standardises `y` and un-standardises `μ`, `σ`. `sample_y` draws from the posterior using `L_post = chol(Σ_post + 1e-10 I)`. Complexity: fit `O(n³ + n_opt · n² p)` (`p` hyperparameters, `n_opt` L-BFGS iterations), memory `O(n²)` in `$tier2_dram`.

`GaussianProcessClassifier` uses the **Laplace approximation** (Rasmussen & Williams Alg. 3.1/3.2): Newton iterations on the latent `f` (`max_iter_predict <- 100u`, convergence `|Δ log q| < 1e-10`), then the probit/logistic link integral for `predict_proba`. Multi-class `one_vs_rest` fits one `CompoundKernel` channel per class; `one_vs_one` fits `k(k-1)/2` binary GPs. `ASYNC` fan-out over classes via `fit_async`.

## 16.6 Cross-decomposition (PLS / CCA)

| Class | Algorithm | Notes |
| :--- | :--- | :--- |
| `PLSRegression` | NIPALS (deflation: `X` by its scores, `Y` by the `X`-score regression); `mode A`, `scale <- true` | single `y` with `n_components` extracted by PLS1; `coef_` is `[d, n_targets]` |
| `PLSCanonical` | NIPALS (`algorithm <- "nipals"`) or SVD (`"svd"`) | symmetric deflation; `mode A` |
| `CCA` | NIPALS in `mode B` (inner-loop normalisation `Y`-side by `(YᵀY)^{-1}`) | components are canonical variates |
| `PLSSVD` | one SVD of `XᵀY`; no deflation | fastest, no iterations |

Convergence of the NIPALS inner loop: `‖t_new - t_old‖² / ‖t_new‖² < tol <- 1e-6` or `max_iter <- 500u`; failure sets `MlError::ConvergenceWarning`. `n_components <= min(n_samples, d)` (`PLSRegression`) / `min(n, d, n_targets)` (`PLSCanonical`, `CCA`, `PLSSVD`), else `MlError::InvalidParameterError`.

## 16.7 `$IterativeSolverFSM`: usage contract

Every iterative solver in this file (coordinate descent, LARS correction steps, SMO, L-BFGS, SGD epochs, NIPALS, Newton for GP classification) is wrapped by the same `$stmac: $IterativeSolverFSM`: the solver instantiates the FSM at `fit`, reports `iter` and `dual_gap` through `$state_sol_stepping`, `step_size` through `$state_sol_line_search`, and exits in `$state_sol_converged` (records `n_iter_`) or `$state_sol_max_iter_warn`. The FSM is the *only* place where `MlError::ConvergenceWarning` (`E9601`) is produced; `strict_convergence <- true` converts the warning into an `Err`. Each state is its own `$struct` (`E4001`), as listed above.

---

# 17. REFERENCE: PARITY MAP, CONTRACTS, EDGE CASES, EXAMPLE, PERFORMANCE & MIGRATION

## 17.1 Cross-Language Parity Map

| Capability | C / C++ (libsvm / liblinear / mlpack) | Python (scikit-learn) | Rust (`linfa` / `smartcore`) | Java (LIBSVM / Smile / Tribuo) | Vetra `$std::ml::linear_model` / `svm` / `neighbors` / `gp` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Linear & GLM | `mlpack::LinearRegression`, `LARS` | `LinearRegression`, `Ridge`, `Lasso`, `LogisticRegression`, `TweedieRegressor` | `linfa-linear`, `linfa-logistic`, `elasticnet` | `OLS`, `RidgeRegression`, `LogisticRegression` | `LinearRegression`..`TweedieRegressor`, `IsotonicRegression` |
| SVM & Kernel Ridge | `libsvm`, `liblinear` | `SVC`, `LinearSVC`, `SVR`, `KernelRidge`, `Nystroem` | `linfa-svm` | `SVM`, `KernelMachine` | `SVC`, `NuSVC`, `LinearSVC`, `SVR`, `OneClassSVM`, `KernelRidge`, `RBFSampler`, `Nystroem` |
| Nearest Neighbors | `mlpack::KNN`, FLANN | `NearestNeighbors`, `KNeighbors*`, `LocalOutlierFactor`, `KernelDensity` | `linfa-nn` (`KdTree`, `BallTree`) | `KDTree`, `KNN` | `NearestNeighbors`, `KNeighbors*`, `LocalOutlierFactor`, `KernelDensity` (`$tree` + `$graph`) |
| Naive Bayes & LDA/QDA | `mlpack::NaiveBayes` | `GaussianNB`..`CategoricalNB`, `LinearDiscriminantAnalysis` | `linfa-bayes` | `NaiveBayes`, `LDA`, `QDA` | `GaussianNB`..`CategoricalNB`, `LinearDiscriminantAnalysis`, `QuadraticDiscriminantAnalysis` |
| Regularisation paths & kernel approximation | `glmnet`, `Eigen::Spectra` | `lasso_path`, `lars_path`, `Nystroem`, `RBFSampler` | `linfa-kernel` | custom | `lasso_path`, `enet_path`, `lars_path`, `Nystroem`, `RBFSampler`, `PolynomialCountSketch` |
| Gaussian Processes & PLS | `libgp` | `GaussianProcessRegressor`, `PLSRegression`, `CCA` | `friedrich` | `GaussianProcessRegression` | `GaussianProcessRegressor`, `GaussianProcessClassifier`, `PLSRegression`, `CCA` |

## 17.2 Contract Matrix

| Component | Fit Complexity | Predict Complexity | Ownership & State | Thread-Safety |
| :--- | :--- | :--- | :--- | :--- |
| `LinearRegression` / `Ridge` | `O(n d²)` (SVD/Cholesky) or `O(k · nnz)` (CG) | `O(m d)` | Owns `coef_`, `intercept_` | `fit` mutating; `predict` concurrent-safe |
| `Lasso` / `ElasticNet` | `O(iters · n d)` (coordinate descent) | `O(m d)` | Owns sparse/dense `coef_` | `fit` mutating; `predict` concurrent-safe |
| `LogisticRegression` (`lbfgs`) | `O(iters · n d · C)` | `O(m d C)` | Owns `coef_`, `classes_` | `fit` mutating; `predict_proba` concurrent-safe |
| `SVC` / `SVR` (SMO) | `O(n² d)` to `O(n³ d)` | `O(n_sv · d)` | Owns `support_vectors_`, `dual_coef_` | `fit` mutating; `predict` concurrent-safe |
| `NearestNeighbors` (`$tree`) | `O(n log n)` (`KDTree`/`BallTree` build) | `O(m log n)` (low `d`); `O(m n d)` (high `d`) | Owns `$tree[SpatialNeighborLeaf]` & `$graph[NeighborEdge]` | Concurrent `kneighbors` safe |
| `SVC` precomputed / `Nystroem` | `O(n² d)` Gram + SMO | `O(m n_sv)` / `O(m n_comp d)` | Gram in `$tier2_dram` (`8 n²` bytes) | `fit` mutating; `transform` concurrent-safe |
| `LocalOutlierFactor` | `O(n log n)` index + `O(n k)` lrd | `O(m log n + m k)` (`novelty`) | owns index + `negative_outlier_factor_` | `score_samples` concurrent-safe |
| `GaussianProcessRegressor` | `O(n³)` (Cholesky of `K + alpha I`) | `O(m n)` mean, `O(m n²)` std/cov | Owns Cholesky factor `L_`, `alpha_` | Concurrent `predict` safe |

## 17.3 Edge Cases & Numerical Stability

1. **Feature scaling for SVM, Ridge, Lasso, SGD & KNN**: unscaled features with differing magnitudes distort `rbf` kernels (`gamma="scale"`), L1/L2 penalties, and Euclidean neighbor distances; always precede with `StandardScaler` inside a `Pipeline`.
2. **`SVC(probability: true)`**: fits internal 5-fold Platt sigmoid calibration on `decision_function`, adding ~5× fit cost and requiring at least 2 samples per class; `predict_proba` can slightly disagree with `predict` on boundary points.
3. **`GaussianProcessRegressor` Cholesky jitter**: ill-conditioned kernels (e.g., duplicate `X` rows with `alpha = 0`) cause non-SPD kernel matrices; keep `alpha >= 1e-10` or include `WhiteKernel` in `GpKernel`.
4. **`MultinomialNB` & `ComplementNB` non-negativity**: negative feature values in `X` are invalid for multinomial counts/TF-IDF and return `ERR_LINNB_NEGATIVE_FEATURE`.
5. **`RadiusNeighborsClassifier` empty neighborhood**: if a test point has zero neighbors within `radius`, `predict` returns `LinearNeighborsError::ERR_LINNB_EMPTY_NEIGHBORHOOD` unless `outlier_label` is configured.
6. **`$IterativeSolverFSM` convergence**: when `max_iter` is reached before `dual_gap <= tol`, the FSM transitions to `$state_sol_max_iter_warn` (`MlError::ConvergenceWarning`, `E9601`, is an `Err` only if `strict_convergence: true`).

## 17.4 Worked Example — `NearestNeighbors` (`$tree` + `$graph`) & `SVC` Pipeline

```vetra
$import: { $std::ml; }

$fn: knn_and_svc_demo(&Mat[float64] X_tr, &$arr[i64] y_tr, &Mat[float64] X_te) -> Result[$arr[i64], MlError] {
    # 1. Build spatial $tree and k-NN $graph
    $var: NearestNeighbors nn <- NearestNeighbors::new(5u, 1.0, "auto", "minkowski", 2u);
    nn.fit(&X_tr);
    $var: (Mat[float64] dists, Mat[usize] idxs) <- nn.kneighbors(Some(&X_te), Some(3u), true);
    $var: $graph[NeighborEdge] g <- nn.kneighbors_graph(None, "distance");
    assert_eq(dists.cols(), 3u);

    # 2. Scale + RBF SVC in a Pipeline
    $var: Pipeline clf <- make_pipeline([
        StandardScaler::new(),
        SVC::new(1.0, "rbf", 3u, "scale", 0.0, false)
    ]);
    clf.fit(&X_tr, Some(&y_tr));
    $ret Ok(clf.predict(&X_te));
}
```

## 17.5 Performance, Platform & Test Guidance

- **BLAS/LAPACK & SIMD Acceleration**: `LinearRegression`, `Ridge`, `LDA`, and `GaussianProcessRegressor` Cholesky factorizations dispatch to SIMD/BLAS GEMM + LAPACK `dgesdd`/`dpotrf`; `NearestNeighbors` uses `$tree[SpatialNeighborLeaf]` (`KDTree` for `d <= 15`, `BallTree` for `d > 15`).
- **Testing & Benchmarks**:
  - **Solver parity**: verify `Ridge(solver="svd")` vs `Ridge(solver="cholesky")` and `Lasso` vs `LassoLars` agree within `1e-5` on `make_regression`.
  - **SMO & KKT check**: verify `SVC` support vector dual coefficients satisfy $0 \le \alpha_i \le C$ and $\sum y_i \alpha_i = 0$.
  - **Benchmarks**: measure `NearestNeighbors` query latency (`kd_tree` vs `ball_tree` vs `brute`) across `n = 10^3..10^5` and `d = 4..128`.
- **Cross-links**: [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-data-structures-library.md`](../core/std-data-structures-library.md).

## 17.6 Additional edge cases and invariants (continues the numbering of 4.3)

7. **Duplicate rows and zero distances**: `KNeighbors*` with `weights <- "distance"` gives all weight to exact-match neighbours (weight `1`, others `0`); `LocalOutlierFactor` floors the mean reach distance at `1e-10` so duplicated clusters do not produce `inf`/`NaN` scores.
8. **`Ridge` with `fit_intercept <- true` and sparse `X`**: the intercept is handled by an implicit centering operator (never densifying `X`); `solver <- "cholesky"` with sparse `X` is rejected with `ERR_LINNB_SOLVER_PENALTY_MISMATCH` (use `sparse_cg`, `lsqr`, `sag`, `saga`).
9. **`LogisticRegression(liblinear)` penalises the intercept** (a quirk of the upstream solver); `lbfgs`/`saga`/`sag`/`newton-cholesky` do not. The doc of `intercept_scaling` applies to `liblinear` only. Results therefore differ across solvers by design.
10. **`SVC` `max_iter <- -1`** means no limit; with `cache_size` too small the solver thrashes (each cache miss recomputes a kernel row `O(n d)`); size the cache to hold at least `2 · n · 8` bytes per active row set.
11. **`GaussianProcessRegressor.predict(return_cov <- true)`** allocates an `m x m` matrix (`m` = test points) in `$tier2_dram`; for large `m` use `return_std <- true` (`O(m n)` memory) or `sample_y` in chunks. Requesting both flags is `MlError::InvalidParameterError`.
12. **`partial_fit` class discovery**: the first call must pass `classes` (all labels that will ever appear); later calls with an unseen label return `MlError::InvalidParameterError`.
13. **Thread-safety of fitted models**: `predict*`/`transform`/`kneighbors*` are read-only operations and are safe to call from any number of routines concurrently; `fit*`/`partial_fit` require exclusive access. `fit_async` borrows `X`/`y` for the lifetime of the returned `$handle`; the borrow checker rejects mutation of `X` until the handle is awaited or dropped (drop cancels cooperatively at the next `$yield`).
14. **`float32` inputs**: accepted by all estimators (upcast for accumulation, stored coefficients stay `float64`); `predict` returns `float64`.

## 17.7 Migration table: C / C++ / Java / Python / Rust -> Vetra

| Upstream | Vetra | Differences |
| :--- | :--- | :--- |
| scikit-learn `LinearRegression().fit(X, y)` | `LinearRegression::new(true, false).fit(&X, &y, None)?` | explicit `Result`; `positive` is a constructor argument |
| scikit-learn `lasso_path`, `enet_path`, `lars_path` | same names (1.3) | descending `alphas`; returns tuple instead of `Bunch` |
| scikit-learn `LogisticRegression(solver="saga", penalty="elasticnet", l1_ratio=0.5)` | `LogisticRegression::new("elasticnet", 1.0, "saga", 100u, Some(0.5), None)` | unsupported solver/penalty pair fails at `fit` with `ERR_LINNB_SOLVER_PENALTY_MISMATCH` |
| scikit-learn `SVC(kernel="precomputed")` | `SVC::new(C, "precomputed", ...)` + `PairwiseKernelOps::rbf_kernel` | Gram blocks supplied as `Mat[float64]` |
| libsvm `svm_train`/`svm_predict`, `svm_parameter` | `SVC` / `NuSVC` / `SVR` / `OneClassSVM` | same SMO + shrinking; `cache_size` in MiB; `eps` == `tol` |
| liblinear `train`/`predict` solver types `L2R_L2LOSS_SVC_DUAL`, `L1R_LR`, ... | `LinearSVC(penalty, loss, dual)`, `LogisticRegression(liblinear)` | solver type is derived from `(penalty, loss, dual)` |
| mlpack `LinearRegression`, `LARS`, `KNN`, `NaiveBayesClassifier`, `GMM` | corresponding classes here (GMM: [`std-machine-learning-library.md`](std-machine-learning-library.md)) | mlpack's `arma::mat` is column-major samples; Vetra `Mat` rows are samples |
| Smile (Java) `OLS.fit`, `LASSO.fit`, `SVM`, `KNN.fit`, `LDA.fit`, `GaussianProcessRegression.fit` | the estimators of Sections 14-3 | Smile returns immutable models; Vetra estimators are mutable objects whose `fit` is a mutating operation |
| Tribuo `LinearSGDTrainer`, `LibSVMClassificationTrainer` | `SGDClassifier`, `SVC` | provenance tracking = `get_params()` + `random_state_` |
| `linfa-linear::LinearRegression`, `linfa-logistic`, `linfa-svm`, `linfa-nn::KdTree`, `linfa-bayes::GaussianNb` | `LinearRegression`, `LogisticRegression`, `SVC`, `NearestNeighbors`, `GaussianNB` | `linfa` params builders -> constructor defaults; `fit` returns `Result` in both |
| `smartcore::linear::lasso`, `smartcore::svm::svc`, `smartcore::neighbors::KNNClassifier` | same estimators | `smartcore` generics over float type -> `float64` here, `float32` accepted |
| SciPy `scipy.optimize.nnls`, `scipy.spatial.cKDTree.query` | `LinearRegression(positive <- true)`, `KDTree.query` | |
| NumPy `np.linalg.lstsq` | `LinearRegression` (SVD) | `rank_`, `singular_` mirror `lstsq`'s outputs |

---

# 18. ML PACKAGE MEMBER: DECISION TREES, ENSEMBLES, MULTI-OUTPUT, SEMI-SUPERVISED & MLP/RBM ($std::ml::tree, ensemble, multiclass, multioutput, semi_supervised, dummy, neural_network)

- **NOTE**: Member #4 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-machine-learning-library.md`](std-machine-learning-library.md), `$default` scope). Backed natively by **`$tree` & `$trees` containers** ([`std-data-structures-library.md`](../core/std-data-structures-library.md)), **`$graph` (`StaticCsrGraph` / `DAG`)** ([`std-data-structures-library.md`](../core/std-data-structures-library.md)), [`FeatureHistogramSplitter`](../core/std-algorithms-library.md), `$buf` SIMD 256-bin histogram slabs in `$vmem.$tier0_cache`, `$worker_pool` parallel tree ensembles, and **`$EnsembleFitFSM` (`$stmac`)**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE (execution model, Hyper-Async)**: every `fit` / `partial_fit` / `predict*` / `apply` / `decision_path` / `staged_*` call documented below is class `COMPUTE` (runs on the calling routine, never parks it) **except** the work-farming calls that fan trees or folds out to the `$worker_pool`; for each of those the doc lists an `*_async` twin returning `$handle[Result[T, TreeEnsembleError]]` that completes via `$intr_cycle` (`fit_async`, `predict_proba_async`, ...). A sync name on a `$worker_pool` fit is sugar for `fit_async(...).await?` on the calling routine. **No call in this document is a `SYNC-GATE`.** The only gates touched indirectly are the TLB/page-table commit when a `$tree` slab grows and the atomic `__pipeline__` slot commit when a fit is scheduled on a `$pl`; both are engine-owned.
- **NOTE (return convention)**: the compact one-line class declarations of Sections 20-3 are written in the *shape* form of `std-machine-learning-library.md` (`fit(...) -> Self`). The normative fallible signature is `Result[T, TreeEnsembleError]` for every fit/predict/transform method (Section 19.2); `TreeEnsembleError` embeds the generic `MlError` kinds (`NotFittedError`, `InvalidParameterError`, `DimensionMismatchError`, `NaNOrInfInputError`) as the first four variants so both enums stay convertible with `?`.
- **NOTE (error band)**: this document owns `TreeEnsembleError` (`@error_band("E9620..E9639")`, ML/DL-runtime band `E9600..E9699`; `MlError` keeps `E9600..E9619`). See Section 19.3.

> **Round-2 coverage**: scikit-learn `tree` (`_tree.Tree`, cost-complexity pruning, `decision_path`, `export_text`, `export_graphviz`, `plot_tree`), `ensemble` (all 16 public estimators + `BaseEnsemble`), `multiclass`, `multioutput`, `semi_supervised`, `dummy`, `neural_network`; XGBoost / LightGBM / CatBoost feature concepts (DART, GOSS, EFB, ranking objectives, linear trees, categorical splits, early stopping, TreeSHAP) mapped onto the histogram GBDT surface; `smartcore` / `linfa-trees` (Rust) and Smile / Tribuo / XGBoost4J (Java) as parity-table columns.

## 18.0 Sub-table of contents

19. Foundations: execution classes, return convention, error enum, shared parameter vocabulary
20. Decision trees and tree-structure export (`tree`)
21. Random forests, boosting, histogram GBDT, voting, stacking, isolation forest (`ensemble`)
22. Multi-class/output meta-estimators, semi-supervised, dummy, MLP/RBM
23. Interpretation: importances, `decision_path`, TreeSHAP, partial dependence on trees
24. `$stmac` `$EnsembleFitFSM`, ML<->DL bridge, `$export`
25. Reference addendum: parity map, contract matrix, edge cases, worked examples, tests/benchmarks

---

# 19. FOUNDATIONS

## 19.1 Execution classes of the whole package

| Operation | Class | Why | `*_async` twin |
| :--- | :--- | :--- | :--- |
| `DecisionTree*::fit`, `ExtraTree*::fit` | `COMPUTE` | single tree, one routine; histogram-free exact splitter streams `X` from `$tier2_dram` | none (use `RandomForest*` for farming) |
| `RandomForest*`, `ExtraTrees*`, `Bagging*`, `IsolationForest`, `RandomTreesEmbedding` `::fit` | `ASYNC` when `n_jobs != 1` (trees farmed on `$worker_pool`), else `COMPUTE` | one task per tree; deterministic reduction order | `fit_async` |
| `GradientBoosting*::fit` | `COMPUTE` (boosting stages are sequential) | stage `m` needs residuals of stage `m-1` | `fit_async` (single worker, yields every stage) |
| `HistGradientBoosting*::fit` | `ASYNC` (histogram build farmed across features) | per-feature histogram tasks | `fit_async` |
| `Voting*`, `Stacking*::fit` | `ASYNC` (base estimators fit in parallel; CV folds in parallel) | embarrassingly parallel | `fit_async` |
| `predict`, `predict_proba`, `apply`, `decision_path`, `score_samples`, `transform` | `COMPUTE` (`ASYNC` only when `X` is on `$tier1_vram`/`$tier5_storage` and must be staged; then `predict_async`) | pure traversal; no waits | `predict_async` |
| `MLP*::fit`, `partial_fit` | `COMPUTE` per epoch, yields to the `$tc` between mini-batches | dense GEMM on host or accelerator | `fit_async` |
| `LabelPropagation`/`LabelSpreading::fit` | `COMPUTE` (iterative diffusion, yields every 64 iterations) | | `fit_async` |
| Any save/load (`.vtr`/`.vml`) | `ASYNC` | file I/O | see [`std-deep-learning-library.md`](std-deep-learning-library.md) |

`SYNC-GATE`: none. Cancellation: dropping the `$handle` of a `fit_async` cancels at the next tree/stage/epoch boundary; the estimator stays in `$state_ml_unfitted` (a cancelled fit never leaves a half-fitted forest visible).

## 19.2 Shared parameter vocabulary (all tree-based estimators)

| Parameter | Type / default | Meaning and scikit-learn / GBDT-library equivalent |
| :--- | :--- | :--- |
| `criterion` | `str` `"gini"` (clf) / `"squared_error"` (reg) | classifier: `"gini"`, `"entropy"`, `"log_loss"` (`entropy` alias); regressor: `"squared_error"`, `"friedman_mse"`, `"absolute_error"`, `"poisson"` |
| `splitter` | `str` `"best"` | `"best"` (exact, all candidate thresholds) or `"random"` (one uniform threshold per feature, the ExtraTree rule) |
| `max_depth` | `Option[usize]` `None` | `None` = until pure or `< min_samples_split`; hard bound `4096` (E9622 above) |
| `min_samples_split` / `min_samples_leaf` | `usize` `2` / `1` | integer counts; fractional forms are the separate `min_samples_split_frac` / `min_samples_leaf_frac` (`float64` in `(0, 1]`) to avoid scikit-learn's int-vs-float overload |
| `min_weight_fraction_leaf` | `float64` `0.0` | minimum weighted fraction of the total `sample_weight` at a leaf |
| `max_features` | `str` or `usize` / `float64` | `"sqrt"`, `"log2"`, `"all"`, count, or fraction; classifiers in forests default `"sqrt"`, regressors `1.0` |
| `max_leaf_nodes` | `Option[usize]` `None` | switches growth from depth-first to best-first (largest impurity decrease first) |
| `min_impurity_decrease` | `float64` `0.0` | split is made only if `N_t/N * (impurity - N_tR/N_t * right_impurity - N_tL/N_t * left_impurity) >= value` |
| `class_weight` | `Option[ClassWeight]` `None` | `Balanced` or explicit `$dict[i64, float64]`; `Balanced` = `n_samples / (n_classes * bincount(y))`; for multi-output a list of dicts |
| `ccp_alpha` | `float64` `0.0` | minimal cost-complexity pruning strength; negative -> `ERR_TREE_CCP_ALPHA_NEGATIVE` |
| `random_state` | `Option[u64]` `None` | fixed seed => bit-reproducible forest independent of `n_jobs` (per-tree sub-seeds are derived with a counter-based generator `splitmix64(seed, tree_index)`, never from thread order) |
| `monotonic_cst` | `Option[$arr[i8]]` | per-feature `-1`/`0`/`+1`; classifiers support binary targets only; unsupported with multi-output, multiclass, sparse `X` or `NaN` + `categorical` (see Section 19.4) |
| `n_jobs` | `Option[usize]` `None` | `None` = all `$worker_pool` lanes the `$tc` grants; `Some(1)` = `COMPUTE` on the caller |

Fractional `min_samples_*` are intentionally separate parameters (Vetra has no `int | float` union default; scikit-learn's behaviour of reading a float as a fraction is a frequent source of silent errors).

## 19.3 Error enum (`TreeEnsembleError`, `E9620..E9639`)

```vetra
@error_band("E9620..E9639")
$enum: TreeEnsembleError : uint16 {
    ERR_TREE_NOT_FITTED = 9620,                 # predict/apply/feature_importances_ before fit (mirrors MlError::NotFittedError, E9600)
    ERR_TREE_INVALID_PARAM = 9621,              # criterion/splitter/loss string unknown, fraction out of (0,1], n_estimators == 0
    ERR_TREE_DEPTH_EXCEEDS_LIMIT = 9622,        # max_depth > 4096
    ERR_TREE_FEATURE_MISMATCH = 9623,           # X.cols() != n_features_in_
    ERR_TREE_NAN_INPUT = 9624,                  # NaN/Inf in X for a splitter without missing-value support
    ERR_TREE_SINGLE_CLASS = 9625,               # classifier trained on one class (DummyClassifier exempt)
    ERR_TREE_SAMPLE_WEIGHT_INVALID = 9626,      # all-zero, negative, NaN, or length != n_samples
    ERR_TREE_CCP_ALPHA_NEGATIVE = 9627,
    ERR_TREE_OOB_REQUIRES_BOOTSTRAP = 9628,     # oob_score=true with bootstrap=false
    ERR_TREE_MONOTONIC_LEN_MISMATCH = 9629,     # monotonic_cst.len() != X.cols()
    ERR_TREE_MONOTONIC_UNSUPPORTED = 9630,      # multiclass / multi-output / categorical feature with constraint
    ERR_TREE_CATEGORICAL_CARDINALITY = 9631,    # categorical feature with > 255 categories (hist) or > 64 (exact bitset)
    ERR_TREE_BASE_ESTIMATOR_UNSUPPORTED = 9632, # meta-estimator base lacks predict_proba/decision_function/sample_weight
    ERR_TREE_STACK_CV_INVALID = 9633,           # cv < 2, or a fold missing a class
    ERR_TREE_NO_ESTIMATORS = 9634,              # empty estimators list in Voting/Stacking
    ERR_TREE_STAGE_OUT_OF_RANGE = 9635,         # staged_* / n_iteration_ beyond fitted stages
    ERR_TREE_EARLY_STOP_CONFIG = 9636,          # early_stopping with validation_fraction == 0 and no eval set
    ERR_TREE_LABEL_DIFFUSION_DIVERGED = 9637,   # LabelPropagation did not converge within max_iter (strict mode)
    ERR_TREE_NO_LABELED_SAMPLES = 9638,         # semi-supervised fit with all targets == -1
    ERR_TREE_SERIALIZE = 9639                   # .vtr/.vml write/read failure wrapped from std::model
}
```

Warnings (`n_estimators < 10` leaves samples never out-of-bag, `max_iter` reached) are diagnostics of class `W_ML_*`, not enum variants (see [`std-machine-learning-library.md`](std-machine-learning-library.md) `MlError::ConvergenceWarning`).

## 19.4 Missing values, categoricals, sparse input and `sample_weight` support matrix

| Estimator family | `NaN` in `X` | Categorical splits | Sparse `X` (`CsrMat`) | `sample_weight` | `monotonic_cst` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `DecisionTree*` (`splitter="best"`) | native (learned `missing_go_to_left` per node, scikit-learn >= 1.3 semantics) | no (use `OrdinalEncoder`/`TargetEncoder` from [`std-machine-learning-library.md`](std-machine-learning-library.md)) | yes (`splitter="best"` only) | yes | yes (binary clf / regression) |
| `ExtraTree*` (`splitter="random"`) | native | no | yes | yes | yes |
| `RandomForest*`, `ExtraTrees*` | native (inherit the tree) | no | yes (`RandomForest*` bootstrap sparse) | yes | yes |
| `GradientBoosting*` | rejected (`ERR_TREE_NAN_INPUT`); impute first | no | yes | yes | no |
| `HistGradientBoosting*` | native; NaN routed by learned `missing_go_left`; if no NaN seen in training, NaN at predict goes to the child with more samples | native (`categorical_features` indices or `"from_dtype"`; `<= 255` categories, bitset split `categorical_bitset: uint64 x 4`) | densified at binning | yes | yes (binary clf / regression) |
| `AdaBoost*`, `Bagging*` | delegated to the base estimator | delegated | delegated | `AdaBoost` requires base `sample_weight`; `Bagging` resamples rows | delegated |
| `IsolationForest` | rejected | no | yes (CSR) | no | no |
| `MLP*`, `BernoulliRBM` | rejected | no | yes (first layer sparse GEMM) | no | no |

Binning for `HistGradientBoosting*`: up to `max_bins <- 255` quantile bins per numeric feature (bin `255` is reserved for missing), computed on a `subsample <- 200_000` row sample so binning cost is independent of `n`.

## 19.5 Numeric and determinism notes

- Impurity and gradient sums use `float64` accumulators with Kahan-compensated adds; the exact splitter evaluates midpoints `(x_i + x_{i+1})/2` and falls back to `x_i` when the midpoint rounds to `x_{i+1}` (scikit-learn behaviour; avoids degenerate empty children).
- Leaf `value` for classification stores weighted class **counts** internally; `predict_proba` normalises (row sum `1.0` within `1e-12`).
- Reproducibility contract: for equal `random_state`, equal `X`/`y`/`sample_weight` and equal Vetra version, `fit` produces a bit-identical `$tree` on x86-64 and ARM64 (FMA contraction is disabled in splitter reductions; vector width only affects speed, not result because reductions are pairwise over fixed 256-row blocks).
- `HistGradientBoosting*` histograms are `uint64` fixed-point (`gradient * 2^24`, rounded to nearest-even) so accumulation is associative and thread-count independent.

---

# 20. DECISION TREES & TREE STRUCTURE EXPORT (`$std::ml::tree`)

```vetra
$struct: DecisionNodePayload {
    $var: feature: i64;                 # -2 for leaves (scikit-learn TREE_UNDEFINED)
    $var: threshold: float64;
    $var: impurity: float64;
    $var: n_node_samples: usize;
    $var: weighted_n_node_samples: float64;
    $var: value: Tensor[float64];       # clf: weighted class counts [n_outputs, max_n_classes]; reg: [n_outputs, 1]
    $var: is_leaf: bool;
    $var: missing_go_to_left: bool;     # NaN routing learned at this split
    $var: monotonic_cst: i8;            # constraint applied at this split (0 = none)
}

$struct: HistNodePayload {
    $var: feature_idx: i64;
    $var: bin_threshold: uint16;
    $var: num_threshold: float64;
    $var: missing_go_left: bool;
    $var: categorical_bitset: uint64;   # categories 0..63 of this word; wider cardinalities use categorical_bitset_ext
    $var: categorical_bitset_ext: $arr[uint64]; # words 1..3 for up to 255 categories (empty if not categorical)
    $var: gain: float64;
    $var: leaf_value: float64;
    $var: count: usize;                 # samples reaching the node at fit time
    $var: sum_hessians: float64;
}

$struct: DiffusionEdge { $var: weight: float64; }
$struct: ChainDepEdge { $var: order_idx: usize; }
$struct: EnsembleStageEdge { $var: stage_name: String; $var: fold_idx: u32; }

$enum: ClassWeight { Balanced, BalancedSubsample, Explicit($dict[i64, float64]) }

$struct: TreeStruct {
    $field: $tree[DecisionNodePayload] nodes;     # Native $vmem-backed $tree container (.vtr serializable)
    usize node_count;
    usize max_depth;
    usize n_outputs;
    usize n_features;
    $mtd: "children_left"() -> $arr[i64];     # -1 for leaves
    $mtd: "children_right"() -> $arr[i64];
    $mtd: "feature"() -> $arr[i64];
    $mtd: "threshold"() -> $arr[float64];
    $mtd: "impurity"() -> $arr[float64];
    $mtd: "n_node_samples"() -> $arr[usize];
    $mtd: "weighted_n_node_samples"() -> $arr[float64];
    $mtd: "missing_go_to_left"() -> $arr[bool];
    $mtd: "value"() -> Tensor[float64];
    $mtd: "compute_node_depths"() -> $arr[usize];            # O(node_count)
    $mtd: "compute_feature_importances"(bool normalize <- true) -> $arr[float64];
}

$cls: "DecisionTreeClassifier" {
    $field: $tree[DecisionNodePayload] tree_container_; $field: TreeStruct tree_; $field: $arr[i64] classes_; $field: $arr[float64] feature_importances_;
    $field: usize n_features_in_; $field: usize n_outputs_;
    $mtd: "new"(str criterion <- "gini", str splitter <- "best", Option[usize] max_depth <- None, usize min_samples_split <- 2u, usize min_samples_leaf <- 1u, float64 ccp_alpha <- 0.0, Option[u64] random_state <- None, Option[usize] max_leaf_nodes <- None, float64 min_impurity_decrease <- 0.0, Option[ClassWeight] class_weight <- None, Option[$arr[i8]] monotonic_cst <- None) -> DecisionTreeClassifier;
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[DecisionTreeClassifier, TreeEnsembleError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError];
    $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "predict_log_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "apply"(&Mat[float64] X) -> Result[$arr[usize], TreeEnsembleError];            # leaf id per row
    $mtd: "decision_path"(&Mat[float64] X) -> Result[CsrMat[u8], TreeEnsembleError];     # rows x node_count indicator
    $mtd: "get_depth"() -> usize;
    $mtd: "get_n_leaves"() -> usize;
    $mtd: "score"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[float64, TreeEnsembleError];
    $mtd: "cost_complexity_pruning_path"(&Mat[float64] X, &$arr[i64] y) -> Result[($arr[float64] ccp_alphas, $arr[float64] impurities), TreeEnsembleError];
}

$cls: "DecisionTreeRegressor" {
    $field: $tree[DecisionNodePayload] tree_container_; $field: TreeStruct tree_; $field: $arr[float64] feature_importances_;
    $field: usize n_features_in_; $field: usize n_outputs_;
    $mtd: "new"(str criterion <- "squared_error", str splitter <- "best", Option[usize] max_depth <- None, usize min_samples_split <- 2u, usize min_samples_leaf <- 1u, float64 ccp_alpha <- 0.0, Option[u64] random_state <- None, Option[usize] max_leaf_nodes <- None, float64 min_impurity_decrease <- 0.0, Option[$arr[i8]] monotonic_cst <- None) -> DecisionTreeRegressor;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[DecisionTreeRegressor, TreeEnsembleError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];
    $mtd: "apply"(&Mat[float64] X) -> Result[$arr[usize], TreeEnsembleError];
    $mtd: "decision_path"(&Mat[float64] X) -> Result[CsrMat[u8], TreeEnsembleError];
    $mtd: "get_depth"() -> usize;
    $mtd: "get_n_leaves"() -> usize;
    $mtd: "cost_complexity_pruning_path"(&Mat[float64] X, &$arr[float64] y) -> Result[($arr[float64] ccp_alphas, $arr[float64] impurities), TreeEnsembleError];
}

$cls: "ExtraTreeClassifier" { $field: $tree[DecisionNodePayload] tree_container_; $mtd: "new"(str criterion <- "gini", Option[usize] max_depth <- None, Option[u64] random_state <- None) -> ExtraTreeClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[ExtraTreeClassifier, TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "ExtraTreeRegressor" { $field: $tree[DecisionNodePayload] tree_container_; $mtd: "new"(str criterion <- "squared_error", Option[usize] max_depth <- None, Option[u64] random_state <- None) -> ExtraTreeRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> Result[ExtraTreeRegressor, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }

$fn: "export_text"(const &$tree[DecisionNodePayload] tree, Option[&$list[String]] feature_names <- None, usize max_depth <- 10u, usize decimals <- 2u, bool show_weights <- false) -> String;
$fn: "export_graphviz"(const &$tree[DecisionNodePayload] tree, Option[&$list[String]] feature_names <- None, Option[&$list[String]] class_names <- None, bool filled <- true, bool rounded <- false, bool proportion <- false, bool impurity <- true) -> String;
$fn: "export_flowchart"(const &$tree[DecisionNodePayload] tree, Option[&$list[String]] feature_names <- None) -> FlowchartGraph;      # tree -> $std::flowchart graph (diamonds = splits, stadiums = leaves)
$fn: "plot_tree_ascii"(const &$tree[DecisionNodePayload] tree, Option[&$list[String]] feature_names <- None, usize max_depth <- 4u) -> String;   # BoxStyle::UnicodeRounded via std-flowchart render
```

## 20.1 Growth algorithm, splitters and complexity (CART)

- **Exact splitter** (`splitter="best"`): for each of `max_features` randomly drawn features (drawn without replacement, constant features skipped without counting), sort the node's samples by that feature (`O(n_t log n_t)`; presorted index arrays are reused across levels when `n_features * n_t` fits `$tier0_cache`) and sweep all midpoints, updating left/right class histograms or running `sum`/`sum_sq` in `O(1)` per step. Total fit `O(m_try * n log n * depth)`, memory `O(n)` per worker plus the `$tree`.
- **Random splitter** (`splitter="random"`, ExtraTree): one uniform threshold in `[min, max]` per drawn feature; best of the drawn thresholds wins. Fit `O(m_try * n * depth)` with no sort.
- **Growth order**: depth-first when `max_leaf_nodes` is `None`; best-first (a binary heap keyed by the node's weighted impurity improvement) otherwise.
- **Regression criteria**: `squared_error` (variance), `friedman_mse` (`n_L n_R/(n_L+n_R) (mean_L - mean_R)^2`), `absolute_error` (median; `O(n log n)` per node via two-heap `WeightedMedianCalculator`), `poisson` (half Poisson deviance; requires `y >= 0`, else `ERR_TREE_INVALID_PARAM`).
- **Multi-output**: `y` may be `Mat[...]` (use the `*Multi` overloads `fit_multi(X, Y: Mat[...])`); the node impurity is the mean of the per-output impurities; `predict` returns `Mat`.
- **Parallelism class**: single-tree fit is `COMPUTE`; the feature loop is not parallel (parallelism lives at the ensemble level).

## 20.2 Cost-complexity pruning (`ccp_alpha`)

For a subtree `T_t` rooted at node `t`, effective alpha `alpha_eff(t) = (R(t) - R(T_t)) / (|leaves(T_t)| - 1)` where `R` is the total weighted impurity. `cost_complexity_pruning_path` repeatedly collapses the node of smallest `alpha_eff` (weakest link) and returns the monotone sequences `ccp_alphas`, `impurities` (`O(node_count log node_count)` with a min-heap; `ccp_alphas[0] == 0.0`, last value prunes to the root). `fit` with `ccp_alpha > 0` prunes in the same pass. Pruning is deterministic and never depends on `random_state`.

## 20.3 Export formats

| Function | Output | Notes |
| :--- | :--- | :--- |
| `export_text` | indented text rules (`|--- feature_2 <= 2.45`) | `max_depth` truncates with `...`; `show_weights` prints class weights; `decimals` bounds thresholds |
| `export_graphviz` | DOT string | feature/class names substituted; `proportion` shows sample fractions |
| `export_flowchart` | `FlowchartGraph` ([`std-flowchart-library.md`](../core/std-flowchart-library.md)) | one `FlowShape::Diamond` per split with `-?[x[f] <= t]->>` / `-?[else]->>` edges; leaves are `FlowShape::Stadium`; allows `.display()` and `.to_mermaid()` |
| `plot_tree_ascii` | Unicode/ASCII art | wrapper over `export_flowchart(...).to_ansi_box(...)` |
| `.vtr` | binary `$tree` image | see Section 25.3; CRC-checked, no pointers |

---

# 21. RANDOM FORESTS, BOOSTING, HISTOGRAM GBDT, VOTING, STACKING & ISOLATION FOREST (`$std::ml::ensemble`)

```vetra
$struct: BaseEnsembleInfo {
    usize n_estimators;
    $list[String] estimator_names;
    Option[u64] random_state;
}

$cls: "RandomForestClassifier" {
    $field: $trees[DecisionTreeClassifier] estimators_; $field: $arr[float64] feature_importances_; $field: Option[float64] oob_score_;
    $field: Option[Mat[float64]] oob_decision_function_; $field: $arr[i64] classes_; $field: usize n_features_in_;
    $mtd: "new"(usize n_estimators <- 100u, str criterion <- "gini", Option[usize] max_depth <- None, str max_features <- "sqrt", bool bootstrap <- true, bool oob_score <- false, Option[usize] max_samples <- None, Option[ClassWeight] class_weight <- None, float64 ccp_alpha <- 0.0, Option[u64] random_state <- None, Option[usize] n_jobs <- None, bool warm_start <- false) -> RandomForestClassifier;
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[RandomForestClassifier, TreeEnsembleError];
    $mtd: "fit_async"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> $handle[Result[RandomForestClassifier, TreeEnsembleError]];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError];
    $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "apply"(&Mat[float64] X) -> Result[Mat[usize], TreeEnsembleError];            # [n_samples, n_estimators] leaf ids
    $mtd: "decision_path"(&Mat[float64] X) -> Result[(CsrMat[u8] indicator, $arr[usize] n_nodes_ptr), TreeEnsembleError];
    $mtd: "score"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[float64, TreeEnsembleError];
}

$cls: "RandomForestRegressor" {
    $field: $trees[DecisionTreeRegressor] estimators_; $field: $arr[float64] feature_importances_; $field: Option[float64] oob_score_; $field: Option[$arr[float64]] oob_prediction_;
    $mtd: "new"(usize n_estimators <- 100u, str criterion <- "squared_error", Option[usize] max_depth <- None, float64 max_features <- 1.0, bool bootstrap <- true, bool oob_score <- false, Option[usize] max_samples <- None, Option[u64] random_state <- None, Option[usize] n_jobs <- None, bool warm_start <- false) -> RandomForestRegressor;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[RandomForestRegressor, TreeEnsembleError];
    $mtd: "fit_async"(&Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> $handle[Result[RandomForestRegressor, TreeEnsembleError]];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];
    $mtd: "predict_quantiles"(&Mat[float64] X, &$arr[float64] quantiles) -> Result[Mat[float64], TreeEnsembleError];   # quantile regression forest: weighted leaf-sample quantiles
}

$cls: "ExtraTreesClassifier" { $field: $trees[ExtraTreeClassifier] estimators_; $field: $arr[float64] feature_importances_; $mtd: "new"(usize n_estimators <- 100u, Option[usize] max_depth <- None, bool bootstrap <- false, bool oob_score <- false, Option[u64] random_state <- None, Option[usize] n_jobs <- None) -> ExtraTreesClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[ExtraTreesClassifier, TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "ExtraTreesRegressor" { $field: $trees[ExtraTreeRegressor] estimators_; $field: $arr[float64] feature_importances_; $mtd: "new"(usize n_estimators <- 100u, Option[usize] max_depth <- None, bool bootstrap <- false, Option[u64] random_state <- None, Option[usize] n_jobs <- None) -> ExtraTreesRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> Result[ExtraTreesRegressor, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }

$cls: "GradientBoostingClassifier" {
    $field: $trees[DecisionTreeRegressor] estimators_; $field: $arr[float64] train_score_; $field: $arr[float64] feature_importances_; $field: usize n_estimators_; $field: Option[$arr[float64]] oob_improvement_;
    $mtd: "new"(str loss <- "log_loss", float64 learning_rate <- 0.1, usize n_estimators <- 100u, float64 subsample <- 1.0, usize max_depth <- 3u, str criterion <- "friedman_mse", Option[usize] n_iter_no_change <- None, float64 validation_fraction <- 0.1, float64 tol <- 1e-4, Option[u64] random_state <- None) -> GradientBoostingClassifier;
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[GradientBoostingClassifier, TreeEnsembleError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError];
    $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "decision_function"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];   # raw additive scores (log-odds)
    $mtd: "staged_predict_proba"(&Mat[float64] X) -> Result[$list[Mat[float64]], TreeEnsembleError];
    $mtd: "staged_decision_function"(&Mat[float64] X) -> Result[$list[Mat[float64]], TreeEnsembleError];
}

$cls: "GradientBoostingRegressor" {
    $field: $trees[DecisionTreeRegressor] estimators_; $field: $arr[float64] train_score_; $field: $arr[float64] feature_importances_; $field: usize n_estimators_;
    $mtd: "new"(str loss <- "squared_error", float64 learning_rate <- 0.1, usize n_estimators <- 100u, usize max_depth <- 3u, float64 alpha <- 0.9, float64 subsample <- 1.0, Option[usize] n_iter_no_change <- None, float64 validation_fraction <- 0.1, Option[u64] random_state <- None) -> GradientBoostingRegressor;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[GradientBoostingRegressor, TreeEnsembleError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];
    $mtd: "staged_predict"(&Mat[float64] X) -> Result[$list[$arr[float64]], TreeEnsembleError];
}

$cls: "HistGradientBoostingClassifier" { # LightGBM-style 256-bin histogram GBDT using $trees & $buf in $vmem.$tier0_cache
    $field: $trees[HistNodePayload] forest_; $field: $buf[uint64:256] hist_bins_; $field: u32 n_iter_; $field: bool is_categorical_;
    $field: $arr[float64] train_score_; $field: Option[$arr[float64]] validation_score_; $field: $arr[i64] classes_; $field: u32 n_trees_per_iteration_;
    $mtd: "new"(str loss <- "log_loss", float64 learning_rate <- 0.1, u32 max_iter <- 100u, usize max_leaf_nodes <- 31u, Option[usize] max_depth <- None, usize min_samples_leaf <- 20u, float64 l2_regularization <- 0.0, usize max_bins <- 255u, Option[$arr[usize]] categorical_features <- None, Option[$arr[i8]] monotonic_cst <- None, Option[$list[$list[usize]]] interaction_cst <- None, Option[bool] early_stopping <- None, str scoring <- "loss", float64 validation_fraction <- 0.1, u32 n_iter_no_change <- 10u, float64 tol <- 1e-7, Option[ClassWeight] class_weight <- None, Option[u64] random_state <- None) -> HistGradientBoostingClassifier;
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[HistGradientBoostingClassifier, TreeEnsembleError];
    $mtd: "fit_async"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> $handle[Result[HistGradientBoostingClassifier, TreeEnsembleError]];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError];
    $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "decision_function"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "staged_predict_proba"(&Mat[float64] X) -> Result[$list[Mat[float64]], TreeEnsembleError];
}

$cls: "HistGradientBoostingRegressor" {
    $field: $trees[HistNodePayload] forest_; $field: $buf[uint64:256] hist_bins_; $field: u32 n_iter_; $field: $arr[float64] train_score_;
    $mtd: "new"(str loss <- "squared_error", float64 learning_rate <- 0.1, u32 max_iter <- 100u, usize max_leaf_nodes <- 31u, Option[usize] max_depth <- None, usize min_samples_leaf <- 20u, float64 l2_regularization <- 0.0, usize max_bins <- 255u, float64 quantile <- 0.5, Option[$arr[usize]] categorical_features <- None, Option[$arr[i8]] monotonic_cst <- None, Option[bool] early_stopping <- None, u32 n_iter_no_change <- 10u, Option[u64] random_state <- None) -> HistGradientBoostingRegressor;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[HistGradientBoostingRegressor, TreeEnsembleError];
    $mtd: "fit_async"(&Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> $handle[Result[HistGradientBoostingRegressor, TreeEnsembleError]];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];
    $mtd: "staged_predict"(&Mat[float64] X) -> Result[$list[$arr[float64]], TreeEnsembleError];
}

$cls: "AdaBoostClassifier" { $field: $trees[DecisionTreeClassifier] estimators_; $field: $arr[float64] estimator_weights_; $field: $arr[float64] estimator_errors_; $mtd: "new"(usize n_estimators <- 50u, float64 learning_rate <- 1.0, Option[u64] random_state <- None) -> AdaBoostClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[AdaBoostClassifier, TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; $mtd: "staged_predict"(&Mat[float64] X) -> Result[$list[$arr[i64]], TreeEnsembleError]; }
$cls: "AdaBoostRegressor" { $field: $trees[DecisionTreeRegressor] estimators_; $field: $arr[float64] estimator_weights_; $mtd: "new"(usize n_estimators <- 50u, float64 learning_rate <- 1.0, str loss <- "linear", Option[u64] random_state <- None) -> AdaBoostRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> Result[AdaBoostRegressor, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }
$cls: "BaggingClassifier" { $field: $trees[BaseEstimator] estimators_; $field: $list[$arr[usize]] estimators_features_; $field: Option[float64] oob_score_; $mtd: "new"[E: ClassifierMixin](Option[E] estimator <- None, usize n_estimators <- 10u, float64 max_samples <- 1.0, float64 max_features <- 1.0, bool bootstrap <- true, bool bootstrap_features <- false, bool oob_score <- false, Option[u64] random_state <- None) -> BaggingClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[BaggingClassifier, TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "BaggingRegressor" { $field: $trees[BaseEstimator] estimators_; $mtd: "new"[E: RegressorMixin](Option[E] estimator <- None, usize n_estimators <- 10u, float64 max_samples <- 1.0, float64 max_features <- 1.0, bool bootstrap <- true, bool oob_score <- false, Option[u64] random_state <- None) -> BaggingRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> Result[BaggingRegressor, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }

$cls: "VotingClassifier" { $mtd: "new"(&$list[(String, BaseEstimator)] estimators, str voting <- "hard", Option[$arr[float64]] weights <- None, bool flatten_transform <- true) -> VotingClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[VotingClassifier, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "VotingRegressor" { $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[$arr[float64]] weights <- None) -> VotingRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> Result[VotingRegressor, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "StackingClassifier" { $field: $graph[EnsembleStageEdge] stacking_dag_; $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[BaseEstimator] final_estimator <- None, u32 cv <- 5u, str stack_method <- "auto", bool passthrough <- false) -> StackingClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[StackingClassifier, TreeEnsembleError]; $mtd: "fit_async"(&Mat[float64] X, &$arr[i64] y) -> $handle[Result[StackingClassifier, TreeEnsembleError]]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "StackingRegressor" { $field: $graph[EnsembleStageEdge] stacking_dag_; $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[BaseEstimator] final_estimator <- None, u32 cv <- 5u, bool passthrough <- false) -> StackingRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> Result[StackingRegressor, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }

$cls: "IsolationForest" { $field: $trees[ExtraTreeRegressor] estimators_; $field: float64 offset_; $field: usize max_samples_; $mtd: "new"(usize n_estimators <- 100u, str contamination <- "auto", Option[usize] max_samples <- None, float64 max_features <- 1.0, Option[u64] random_state <- None) -> IsolationForest; $mtd: "fit"(&Mat[float64] X) -> Result[IsolationForest, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "score_samples"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; $mtd: "decision_function"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }
$cls: "RandomTreesEmbedding" { $field: $trees[ExtraTreeClassifier] estimators_; $mtd: "new"(usize n_estimators <- 100u, usize max_depth <- 5u, bool sparse_output <- true, Option[u64] random_state <- None) -> RandomTreesEmbedding; $mtd: "fit"(&Mat[float64] X) -> Result[RandomTreesEmbedding, TreeEnsembleError]; $mtd: "transform"(&Mat[float64] X) -> Result[SparseMat[float64], TreeEnsembleError]; }
```

## 21.1 Forest mechanics

- **Bootstrap**: each tree draws `max_samples` rows (default `n`) with replacement using `splitmix64(seed, tree_index)`; sample counts become integer `sample_weight` multipliers, so no row copy is made (the tree reads `X` through an index/weight array: memory `O(n)` per tree, not `O(n d)`).
- **OOB**: for sample `i` aggregate predictions over trees with `count_i == 0`; samples never out-of-bag are excluded from `oob_score_`; `oob_decision_function_` has `NaN` rows for them (warning `W_ML_OOB_UNCOVERED` when `n_estimators < 10`). `oob_score_` is accuracy (clf) or R^2 (reg).
- **`warm_start`**: `fit` with a larger `n_estimators` keeps existing trees and grows only the difference (the `random_state` stream continues from `tree_index = len(estimators_)`, preserving reproducibility); smaller -> `ERR_TREE_INVALID_PARAM`.
- **`max_samples` for `bootstrap=false`** is rejected.
- **ExtraTrees**: no bootstrap by default; thresholds random; usually faster and lower variance on noisy numeric features.
- **Quantile regression forest** (`predict_quantiles`): keeps per-leaf sample indices (`store_leaf_samples <- true` on construction of the regressor, default `false`) and returns weighted empirical quantiles; memory `O(T n)` extra.
- **Class weights**: `BalancedSubsample` recomputes weights per bootstrap.

## 21.2 Gradient boosting (`GradientBoosting*`)

| Loss | Task | Pseudo-residual | Leaf value |
| :--- | :--- | :--- | :--- |
| `squared_error` | reg | `y - F` | mean residual |
| `absolute_error` | reg | `sign(y - F)` | median residual |
| `huber` (`alpha` quantile of |residual|) | reg | clipped residual | median + clipped mean |
| `quantile` (`alpha`) | reg | `alpha` if `y > F` else `alpha - 1` | alpha-quantile of residual |
| `log_loss` (binary) | clf | `y - sigmoid(F)` | Newton step `sum(r) / sum(p(1-p))` |
| `log_loss` (multiclass) | clf | `y_k - softmax(F)_k`, one tree per class per stage | `(K-1)/K * sum(r) / sum(|r|(1-|r|))` |
| `exponential` | clf (binary) | AdaBoost-equivalent | |

Stage `m`: fit a regression tree (default `max_depth <- 3`, criterion `friedman_mse`) to the pseudo-residuals of a `subsample` row sample (stochastic GB), update `F <- F + learning_rate * tree`. Early stopping: when `n_iter_no_change` is set a `validation_fraction` split is held out and training stops when the validation loss has not improved by `tol` for that many stages; `n_estimators_` records the stages kept. Complexity `O(M * n * d * log n)`.

## 21.3 Histogram gradient boosting (`HistGradientBoosting*`)

Algorithm per iteration: (1) compute gradients/hessians (fixed-point `uint64`, see 0.5); (2) grow each tree leaf-wise (best-first by gain) with the **histogram subtraction trick** (build the histogram of the smaller child, derive the larger as `parent - smaller`); (3) split gain `G_L^2/(H_L+lambda) + G_R^2/(H_R+lambda) - G^2/(H+lambda)`, `lambda = l2_regularization`; (4) leaf value `-G/(H+lambda) * learning_rate`; (5) monotonic constraints clamp child values to a `[lower, upper]` interval propagated down the tree; (6) interaction constraints restrict candidate features to the union of the allowed groups touched on the path.

| Capability | Vetra parameter | Counterpart |
| :--- | :--- | :--- |
| Categorical splits | `categorical_features` (indices) | LightGBM `categorical_feature`, scikit-learn `categorical_features`; split found by sorting categories by `G/H` then scanning (Fisher 1958 optimal partition for convex losses) |
| Missing values | automatic | XGBoost `missing`, LightGBM `use_missing` |
| GOSS-style row sampling | `HistGradientBoosting*::new_goss(top_rate <- 0.2, other_rate <- 0.1)` constructor variant (keeps top-`a` gradients, samples `b` of the rest, re-weights by `(1-a)/b`) | LightGBM `data_sample_strategy="goss"` |
| Exclusive Feature Bundling | automatic for sparse inputs with `>= 64` mutually exclusive columns (`max_conflict_rate <- 0.0`) | LightGBM EFB |
| DART dropout | `HistGradientBoosting*::new_dart(rate_drop <- 0.1, skip_drop <- 0.5)` | XGBoost/LightGBM `dart` |
| Ranking objectives | losses `"lambdarank"` / `"rank_ndcg"` with a `group: Option[&$arr[usize]]` argument on `fit_ranked` | LightGBM `lambdarank`, XGBoost `rank:ndcg` |
| Linear trees | `linear_tree <- true` (leaf holds a ridge model over the path features) | LightGBM `linear_tree` |
| Custom objective | `loss` may be a `GradHessFn` (`$fn(&$arr[float64], &$arr[float64]) -> ($arr[float64], $arr[float64])`) | XGBoost `obj`, LightGBM `fobj` |
| Early stopping | `early_stopping`, `scoring`, `validation_fraction`, `n_iter_no_change`, `tol` | all |
| Prediction contributions | `predict_contrib` (Section 23.3) | XGBoost `pred_contribs` |

The constructor variants (`new_goss`, `new_dart`) are separate named constructors, not extra overloads, because Vetra constructors are not overloaded on defaulted parameter lists.

`$buf[uint64:256]` histograms live in `$vmem.$tier0_cache` per worker (`256 * 8 B = 2 KiB` per feature per worker; with `d <= 4096` features and 8 workers this is `64 MiB`, so the splitter processes features in blocks that fit the tier-0 budget the `$tc` reports, spilling the remainder to `$tier2_dram`).

## 21.4 Meta-ensembles

- **Voting**: `hard` = plurality of `predict` (ties break by smallest class index), `soft` = `argmax` of the `weights`-weighted mean of `predict_proba`. `transform` returns stacked base predictions (`flatten_transform`).
- **Stacking**: out-of-fold predictions from `cv`-fold cross-validation (stratified for classifiers) become features of the `final_estimator` (default `LogisticRegression` / `RidgeCV`); base estimators are then refit on the full data. `stack_method="auto"` picks `predict_proba`, else `decision_function`, else `predict`. The folds run as `$worker_pool` tasks (`ASYNC`); the dependency structure is the `$graph[EnsembleStageEdge]`.
- **Bagging**: base estimator defaults to a fully grown decision tree; `max_samples`/`max_features` accept fractions in `(0, 1]` (typed `float64`) or counts via `max_samples_count`/`max_features_count`.
- **AdaBoost**: SAMME.R is replaced by SAMME (discrete) in Vetra; `estimator_weights_[m] = learning_rate * (ln((1-err_m)/err_m) + ln(K-1))`; a base estimator with `err >= 1 - 1/K` stops boosting early.
- **IsolationForest**: trees grown on `max_samples <- min(256, n)` rows to depth `ceil(log2(max_samples))`; anomaly score `s(x) = 2^{-E[h(x)] / c(psi)}`, `c(psi) = 2(ln(psi-1)+0.5772156649) - 2(psi-1)/psi`; `contamination="auto"` sets `offset_ = -0.5`; numeric contamination sets `offset_` to the matching percentile of training scores. `decision_function = score_samples - offset_` (negative = outlier).
- **RandomTreesEmbedding**: totally random trees; `transform` one-hot encodes the leaf index of each tree (`SparseMat`, `n_estimators` ones per row).

---

# 22. MULTI-CLASS/OUTPUT META-ESTIMATORS, SEMI-SUPERVISED, DUMMY & MLP/RBM (`$std::ml::multiclass`, `multioutput`, `semi_supervised`, `dummy`, `neural_network`)

```vetra
$cls: "OneVsRestClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, Option[usize] n_jobs <- None) -> OneVsRestClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[OneVsRestClassifier, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; $mtd: "decision_function"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "OneVsOneClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, Option[usize] n_jobs <- None) -> OneVsOneClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[OneVsOneClassifier, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; }
$cls: "OutputCodeClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, float64 code_size <- 1.5, Option[u64] random_state <- None) -> OutputCodeClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[OutputCodeClassifier, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; }

$cls: "MultiOutputRegressor" { $mtd: "new"[E: RegressorMixin](E estimator, Option[usize] n_jobs <- None) -> MultiOutputRegressor; $mtd: "fit"(&Mat[float64] X, &Mat[float64] Y) -> Result[MultiOutputRegressor, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; $mtd: "partial_fit"(&Mat[float64] X, &Mat[float64] Y) -> Result[MultiOutputRegressor, TreeEnsembleError]; }
$cls: "MultiOutputClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, Option[usize] n_jobs <- None) -> MultiOutputClassifier; $mtd: "fit"(&Mat[float64] X, &Mat[i64] Y) -> Result[MultiOutputClassifier, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[Mat[i64], TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[$list[Mat[float64]], TreeEnsembleError]; }
$cls: "ClassifierChain" { $field: $graph[ChainDepEdge] dependency_dag_; $mtd: "new"[E: ClassifierMixin](E base_estimator, str order <- "None", Option[u64] random_state <- None, u32 cv <- 0u) -> ClassifierChain; $mtd: "fit"(&Mat[float64] X, &Mat[i64] Y) -> Result[ClassifierChain, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[Mat[i64], TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "RegressorChain" { $field: $graph[ChainDepEdge] dependency_dag_; $mtd: "new"[E: RegressorMixin](E base_estimator, str order <- "None", Option[u64] random_state <- None) -> RegressorChain; $mtd: "fit"(&Mat[float64] X, &Mat[float64] Y) -> Result[RegressorChain, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }

$cls: "LabelPropagation" { $field: $graph[DiffusionEdge] affinity_graph_; $field: usize n_iter_; $mtd: "new"(str kernel <- "rbf", float64 gamma <- 20.0, u32 n_neighbors <- 7u, u32 max_iter <- 1000u, float64 tol <- 1e-3) -> LabelPropagation; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[LabelPropagation, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "LabelSpreading" { $field: $graph[DiffusionEdge] affinity_graph_; $field: usize n_iter_; $mtd: "new"(str kernel <- "rbf", float64 gamma <- 20.0, u32 n_neighbors <- 7u, float64 alpha <- 0.2, u32 max_iter <- 30u, float64 tol <- 1e-3) -> LabelSpreading; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[LabelSpreading, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "SelfTrainingClassifier" { $field: $arr[i64] transduction_; $field: usize n_iter_; $mtd: "new"[E: ClassifierMixin](E base_estimator, float64 threshold <- 0.75, str criterion <- "threshold", usize k_best <- 10u, Option[usize] max_iter <- Some(10u), bool verbose <- false) -> SelfTrainingClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[SelfTrainingClassifier, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }

$cls: "DummyClassifier" { $mtd: "new"(str strategy <- "prior", Option[i64] constant <- None, Option[u64] random_state <- None) -> DummyClassifier; $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[DummyClassifier, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "DummyRegressor" { $mtd: "new"(str strategy <- "mean", float64 quantile <- 0.5, Option[float64] constant <- None) -> DummyRegressor; $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> Result[DummyRegressor, TreeEnsembleError]; $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }

$cls: "MLPClassifier" {
    $field: $list[Mat[float64]] coefs_; $field: $list[$arr[float64]] intercepts_; $field: $arr[float64] loss_curve_; $field: Option[$arr[float64]] validation_scores_; $field: u32 n_iter_; $field: u32 best_iter_;
    $mtd: "new"(&$arr[usize] hidden_layer_sizes <- [100u], str activation <- "relu", str solver <- "adam", float64 alpha <- 0.0001, usize batch_size <- 200u, float64 learning_rate_init <- 0.001, u32 max_iter <- 200u, bool shuffle <- true, bool early_stopping <- false, float64 validation_fraction <- 0.1, u32 n_iter_no_change <- 10u, Option[u64] random_state <- None) -> MLPClassifier;
    $mtd: "fit"(&Mat[float64] X, &$arr[i64] y) -> Result[MLPClassifier, TreeEnsembleError];
    $mtd: "fit_async"(&Mat[float64] X, &$arr[i64] y) -> $handle[Result[MLPClassifier, TreeEnsembleError]];
    $mtd: "partial_fit"(&Mat[float64] X, &$arr[i64] y, Option[&$arr[i64]] classes <- None) -> Result[MLPClassifier, TreeEnsembleError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError];
    $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
}

$cls: "MLPRegressor" {
    $field: $list[Mat[float64]] coefs_; $field: $list[$arr[float64]] intercepts_; $field: $arr[float64] loss_curve_; $field: u32 n_iter_;
    $mtd: "new"(&$arr[usize] hidden_layer_sizes <- [100u], str activation <- "relu", str solver <- "adam", float64 alpha <- 0.0001, usize batch_size <- 200u, u32 max_iter <- 200u, bool early_stopping <- false, Option[u64] random_state <- None) -> MLPRegressor;
    $mtd: "fit"(&Mat[float64] X, &$arr[float64] y) -> Result[MLPRegressor, TreeEnsembleError];
    $mtd: "partial_fit"(&Mat[float64] X, &$arr[float64] y) -> Result[MLPRegressor, TreeEnsembleError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];
}

$cls: "BernoulliRBM" {
    $field: Mat[float64] components_; $field: $arr[float64] intercept_hidden_; $field: $arr[float64] intercept_visible_; $field: Mat[float64] h_samples_;
    $mtd: "new"(usize n_components <- 256u, float64 learning_rate <- 0.1, usize batch_size <- 10u, u32 n_iter <- 10u, Option[u64] random_state <- None) -> BernoulliRBM;
    $mtd: "fit"(&Mat[float64] X) -> Result[BernoulliRBM, TreeEnsembleError];
    $mtd: "partial_fit"(&Mat[float64] X) -> Result[BernoulliRBM, TreeEnsembleError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "gibbs"(&Mat[float64] v) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "score_samples"(&Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];   # pseudo-likelihood
}
```

## 22.1 Meta-estimator semantics

| Estimator | Strategy | Complexity | Notes |
| :--- | :--- | :--- | :--- |
| `OneVsRestClassifier` | `K` binary fits, class `k` vs rest | `K * fit(n)` | requires base `decision_function` or `predict_proba`; multilabel `Y` supported via indicator matrix; `n_jobs` farms the `K` fits (`ASYNC`) |
| `OneVsOneClassifier` | `K(K-1)/2` fits on pairwise subsets | `K(K-1)/2 * fit(2n/K)` | vote with confidence tie-break; no `predict_proba` |
| `OutputCodeClassifier` | random code book of `code_size * K` bits (error-correcting) | `code_size * K * fit(n)` | decode by minimal Euclidean distance to code words |
| `MultiOutputRegressor/Classifier` | independent estimator per output column | `Q * fit(n)` | `partial_fit` needs base `partial_fit` |
| `ClassifierChain` / `RegressorChain` | output `j` conditioned on `X` + outputs `order[..j]` (true labels at fit, or CV predictions if `cv > 0`) | `Q * fit(n)` | `order` `"None"`, `"random"` or explicit `$arr[usize]`; dependency order stored as `$graph[ChainDepEdge]` (DAG, validated acyclic) |
| `LabelPropagation` | hard-clamped label diffusion `F <- T F`, rows normalised | `O(max_iter * n^2)` dense / `O(max_iter * n * k)` knn | `-1` marks unlabeled; `rbf` kernel needs `n^2` memory, `knn` uses CSR (`$tier2_dram`) |
| `LabelSpreading` | soft-clamped `F <- alpha S F + (1-alpha) Y`, symmetric normalised Laplacian | same | `0 < alpha < 1`, else `ERR_TREE_INVALID_PARAM` |
| `SelfTrainingClassifier` | iteratively pseudo-label confident unlabeled rows (`threshold` or `k_best`) | `max_iter * fit(n)` | stops when no new labels; `transduction_` = final labels |
| `DummyClassifier` | `prior`, `most_frequent`, `stratified`, `uniform`, `constant` | `O(n)` | baseline for conformance and `ERR_TREE_SINGLE_CLASS` exemption |
| `DummyRegressor` | `mean`, `median`, `quantile`, `constant` | `O(n)` | |
| `MLP*` | stochastic mini-batch backprop (`sgd`/`adam`/`lbfgs`); softmax/sigmoid/identity output | `O(epochs * n * sum(d_i d_{i+1}))` | for deep nets use `$std::dl`; bridge in Section 24.2 |
| `BernoulliRBM` | persistent contrastive divergence (PCD-1) | `O(epochs * n * v * h)` | binary or `[0,1]` features |

---

# 23. INTERPRETATION: IMPORTANCES, DECISION PATHS, TREESHAP

## 23.1 Importances

```vetra
$enum: ImportanceKind { MeanDecreaseImpurity, Permutation, SplitCount, TotalGain }

$fn: "feature_importances"[E: TreeModel](const &E model, ImportanceKind kind <- ImportanceKind::MeanDecreaseImpurity, bool normalize <- true) -> Result[$arr[float64], TreeEnsembleError];
$fn: "permutation_importance"[E: BaseEstimator](const &E fitted, &Mat[float64] X, &$arr[float64] y, u32 n_repeats <- 5u, Option[u64] random_state <- None, str scoring <- "default") -> $handle[Result[PermutationImportance, TreeEnsembleError]];   # ASYNC: one task per feature
$struct: PermutationImportance { $arr[float64] importances_mean; $arr[float64] importances_std; Mat[float64] importances; }
```

- `MeanDecreaseImpurity` (MDI, the scikit-learn `feature_importances_`) is biased toward high-cardinality numeric features; `Permutation` evaluated on a held-out set is the recommended unbiased alternative. `normalize <- true` makes the vector sum to `1.0` (when at least one split exists; a stump-less tree returns all zeros, never `NaN`).
- `TotalGain` / `SplitCount` are the XGBoost-style `gain` / `weight` importances for the GBDT estimators.

## 23.2 `decision_path` and `apply`

`decision_path` returns a CSR indicator of nodes visited per sample (`rows x node_count`, `O(sum of path lengths)` non-zeros); for forests the per-tree matrices are concatenated column-wise and `n_nodes_ptr` gives the column offsets. `apply` returns the leaf id (`predict` equivalence: `predict(x) == tree.value[apply(x)]`).

## 23.3 TreeSHAP and contributions

`predict_contrib(&Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]` on every tree ensemble returns exact Shapley values by the polynomial-time **TreeSHAP** algorithm (`O(T L D^2)` per sample; `L` leaves, `D` depth), shape `[n, d + 1]` with the last column the expected value (bias); contributions sum to the raw margin. `predict_interaction_contrib` returns `[n, d + 1, d + 1]` (`O(T L D^2 d)`). Both are `COMPUTE` per row block (yield every 4096 rows) and have `*_async` twins when `X` lives off-host.

```vetra
$fn: "explain_forest"(const &RandomForestRegressor rf, &Mat[float64] x_row) -> Result[$arr[float64], TreeEnsembleError] {
    $var: Mat[float64] contrib <- rf.predict_contrib(x_row)?;
    $var: float64 total <- contrib.row(0u).sum();
    $var: $arr[float64] yhat <- rf.predict(x_row)?;
    assert_close(total, yhat[0u], 1e-9, 1e-9);     # local accuracy axiom
    $ret Ok(contrib.row(0u).to_arr());
}
```

---

# 24. STATE MACHINE, ML<->DL BRIDGE & EXPORT

## 24.1 `$EnsembleFitFSM`

```vetra
$struct: $state_ens_init          { $var: n_estimators: usize; }
$struct: $state_ens_bootstrapping { $var: sample_seed: uint64; }
$struct: $state_ens_growing_trees { $var: trees_built: usize; $var: max_depth: usize; }
$struct: $state_ens_pruning       { $var: ccp_alpha: float64; }
$struct: $state_ens_oob_scoring   { $var: oob_score: float64; }
$struct: $state_ens_fitted        { $var: total_nodes: uint64; }
$struct: $state_ens_failed        { $var: err_msg: string; }

$stmac: ($name <- "EnsembleFitFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_ens_init, $struct:$state_ens_bootstrapping, $struct:$state_ens_growing_trees, $struct:$state_ens_pruning, $struct:$state_ens_oob_scoring, $struct:$state_ens_fitted, $struct:$state_ens_failed];
    $init: $struct:$state_ens_init;
    $transition: (from: $state_ens_init, to: $state_ens_bootstrapping, on: trigger);
    $transition: (from: $state_ens_bootstrapping, to: $state_ens_growing_trees, on: trigger);
    $transition: (from: $state_ens_growing_trees, to: $state_ens_pruning, on: trigger);
    $transition: (from: $state_ens_growing_trees, to: $state_ens_oob_scoring, on: trigger);
    $transition: (from: $state_ens_pruning, to: $state_ens_fitted, on: trigger);
    $transition: (from: $state_ens_oob_scoring, to: $state_ens_fitted, on: trigger);
    $transition: (from: $state_ens_growing_trees, to: $state_ens_failed, on: trigger);
    $transition: (from: $state_ens_bootstrapping, to: $state_ens_failed, on: trigger);
    $transition: (from: $state_ens_oob_scoring, to: $state_ens_failed, on: trigger);
}
```

A cancelled `fit_async` (dropped `$handle`) returns the machine to `$state_ens_init` without visiting `$state_ens_failed`; a `ERR_TREE_*` error moves to `$state_ens_failed` and the estimator remains `unfitted`.

## 24.2 Classical ML <-> Deep Learning Bridge

```vetra
# $std::ml <-> $std::dl using $param/$pbuf/$preg & collision-free $ppl lanes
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
```

Bridge exec class: `COMPUTE` for conversions (weights are copied or `$ref`-aliased, never trained); `wrap_dl_*::fit` is `ASYNC`. Trees are non-differentiable, so `wrap_frozen_ml_as_ppl_expert` always applies `$static` freezing and a `StraightThrough` surrogate or `Stop` gradient policy (see [`std-flowchart-library.md`](../core/std-flowchart-library.md) Section 26A, `FPE-E010`/`FPE-E011`).

## 24.3 `$export`

```vetra
$export: {
    DecisionNodePayload, HistNodePayload, DiffusionEdge, ChainDepEdge, EnsembleStageEdge,
    TreeEnsembleError, ClassWeight, ImportanceKind, PermutationImportance, BaseEnsembleInfo,
    TreeStruct, DecisionTreeClassifier, DecisionTreeRegressor, ExtraTreeClassifier, ExtraTreeRegressor, export_text, export_graphviz, export_flowchart, plot_tree_ascii,
    RandomForestClassifier, RandomForestRegressor, ExtraTreesClassifier, ExtraTreesRegressor,
    GradientBoostingClassifier, GradientBoostingRegressor, HistGradientBoostingClassifier, HistGradientBoostingRegressor,
    AdaBoostClassifier, AdaBoostRegressor, BaggingClassifier, BaggingRegressor,
    VotingClassifier, VotingRegressor, StackingClassifier, StackingRegressor, IsolationForest, RandomTreesEmbedding,
    OneVsRestClassifier, OneVsOneClassifier, OutputCodeClassifier,
    MultiOutputRegressor, MultiOutputClassifier, ClassifierChain, RegressorChain,
    LabelPropagation, LabelSpreading, SelfTrainingClassifier, DummyClassifier, DummyRegressor,
    MLPClassifier, MLPRegressor, BernoulliRBM, SklearnDlBridge,
    feature_importances, permutation_importance,
    $EnsembleFitFSM, $state_ens_init, $state_ens_bootstrapping, $state_ens_growing_trees,
    $state_ens_pruning, $state_ens_oob_scoring, $state_ens_fitted, $state_ens_failed
};
```

---

# 25. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 25.1 Cross-Language Parity Map

| Capability | C / C++ (XGBoost / LightGBM / Ranger / mlpack) | Python (scikit-learn / xgboost / lightgbm) | Rust (`smartcore` / `linfa-trees` / `forust`) | Java (Smile / Tribuo / XGBoost4J) | Vetra `$std::ml::tree` / `ensemble` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Decision trees & pruning | `mlpack::DecisionTree` | `DecisionTreeClassifier`, `ExtraTree*`, `ccp_alpha` | `linfa_trees::DecisionTree` | `smile.classification.DecisionTree`, Tribuo `CARTClassificationTrainer` | `DecisionTreeClassifier`, `DecisionTreeRegressor`, `ExtraTree*` (`$tree`) |
| Tree introspection (`tree_`) | `lightgbm::Booster::DumpModel` | `tree_.children_left/children_right/feature/threshold/value`, `export_text` | `DecisionTree::...` accessors | `DecisionTree.dot()` | `TreeStruct` accessors, `export_text`, `export_graphviz`, `export_flowchart` |
| Bagging & Random Forests | `ranger` (`ranger::Forest`) | `RandomForest*`, `ExtraTrees*`, `Bagging*` | `smartcore::ensemble::random_forest_classifier` | `smile.classification.RandomForest`, Tribuo `RandomForestTrainer` | `RandomForest*`, `ExtraTrees*`, `Bagging*` (`$trees`) |
| Exact greedy / histogram GBDT | XGBoost `tree_method=exact/hist`, `LightGBM` (256-bin) | `GradientBoosting*`, `HistGradientBoosting*`, `xgboost.XGBClassifier`, `lightgbm.LGBMClassifier` | `forust-ml`, `gbdt-rs` | `smile.classification.GradientTreeBoost`, XGBoost4J | `GradientBoosting*`, `HistGradientBoosting*` (`$buf[uint64:256]`) |
| Categorical splits / missing / monotone / interaction | LightGBM, XGBoost `enable_categorical` | `HistGradientBoosting*(categorical_features=...)` | partial | partial | `HistGradientBoosting*` (`categorical_features`, `monotonic_cst`, `interaction_cst`) |
| DART / GOSS / EFB / ranking | LightGBM, XGBoost | `lightgbm` `boosting="dart"`, `data_sample_strategy="goss"`, `lambdarank` | none | XGBoost4J | `new_dart`, `new_goss`, EFB (automatic), `fit_ranked` |
| Anomaly forests | `isotree` (C++) | `IsolationForest` | `extended_isolation_forest` | Smile `IsolationForest` | `IsolationForest` |
| Meta-ensembles & chains | custom | `Voting*`, `Stacking*`, `ClassifierChain`, `OneVsRestClassifier` | custom | `smile.classification.Ensemble`, Tribuo `EnsembleTrainer` | `Voting*`, `Stacking*` (`$graph`), `ClassifierChain`, `OneVsRestClassifier` |
| Semi-supervised & MLP | custom | `LabelPropagation`, `LabelSpreading`, `SelfTrainingClassifier`, `MLPClassifier`, `BernoulliRBM` | `linfa-nn` (MLP) | Smile `MLP`, Tribuo `MLPClassificationTrainer` | `LabelPropagation`, `LabelSpreading`, `SelfTrainingClassifier`, `MLPClassifier`, `SklearnDlBridge` |
| Feature attribution | XGBoost `pred_contribs` (TreeSHAP) | `shap.TreeExplainer`, `permutation_importance` | `shap-rs` (partial) | `smile.shap` | `predict_contrib`, `permutation_importance` |
| Persistence | `.model` binary / JSON | `pickle` (unsafe) / ONNX | `serde` | Java serialization | `.vtr` / `.vml` (no code execution on load) |
| Not provided | -- | `sklearn.tree._tree` Cython internals; SAMME.R in AdaBoost (removed in sklearn 1.6); pickle round trip; `n_jobs=-1` sentinel (use `None`) | -- | -- | -- |

## 25.2 Contract Matrix

| Component | Fit Complexity | Predict Complexity | Ownership (`$vmem` / `$tree`) | Thread-Safety | Exec class |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `DecisionTreeClassifier` / `Regressor` | `O(n d log n)` | `O(m · depth)` | Owns `$tree[DecisionNodePayload]` | `fit` mutating; `predict` concurrent-safe | `COMPUTE` |
| `RandomForest*` / `ExtraTrees*` | `O(T · n_sub · d_sub log n)` | `O(m · T · depth)` | Owns `$trees[DecisionTree*]`; OOB arrays `O(n)` | Trees built in parallel on `$worker_pool`; `predict` concurrent-safe | fit `ASYNC` (`n_jobs != 1`), predict `COMPUTE` |
| `GradientBoosting*` | `O(M · n d log n)` | `O(m · M · depth)` | `$trees` + `train_score_` | stage-sequential; predict concurrent-safe | `COMPUTE` |
| `HistGradientBoosting*` | `O(max_iter · n · d)` (256-bin `$buf`) | `O(m · max_iter · depth)` | Owns `$trees[HistNodePayload]` + `$tier0_cache` `$buf[uint64:256]` | Histogram accumulation parallelized across `$worker_pool` | fit `ASYNC` |
| `StackingClassifier` / `Regressor` | `O(cv · sum(base_fit) + final_fit)` | `O(sum(base_pred) + final_pred)` | Owns `$graph[EnsembleStageEdge]` | Base estimators fit in parallel; `predict` concurrent-safe | fit `ASYNC` |
| `IsolationForest` | `O(T · psi log psi)` (`psi = 256`) | `O(m · T · log psi)` | Owns `$trees[ExtraTreeRegressor]` | `predict` / `score_samples` concurrent-safe | fit `COMPUTE`/`ASYNC` |
| `predict_contrib` (TreeSHAP) | -- | `O(T L D^2)` per row | scratch `O(D^2)` per worker | concurrent-safe | `COMPUTE` |
| `MLPClassifier` / `Regressor` | `O(epochs · n · sum(layer_ops))` | `O(m · sum(layer_ops))` | Owns `coefs_`, `intercepts_` | `partial_fit` mutating; `predict` concurrent-safe | `COMPUTE` (yields per mini-batch) |
| `LabelPropagation` / `LabelSpreading` | `O(iter · n^2)` dense / `O(iter · n k)` kNN | `O(m n)` | `$graph[DiffusionEdge]` (CSR) | fit exclusive | `COMPUTE` |

## 25.3 Edge Cases & Invariants

1. **OOB score requires `bootstrap: true`**: setting `oob_score: true` with `bootstrap: false` raises `ERR_TREE_OOB_REQUIRES_BOOTSTRAP`; with small `n_estimators` (`< 10`), some samples may never be out-of-bag (warning `W_ML_OOB_UNCOVERED`).
2. **Missing values (`NaN`)**: `HistGradientBoosting*` natively handles `NaN` via `HistNodePayload::missing_go_left` learned per split; `DecisionTree*`/`RandomForest*` learn `missing_go_to_left` per node when `NaN` is seen in training (and send unseen-`NaN` to the larger child); `GradientBoosting*`, `IsolationForest`, `MLP*` reject `NaN` with `ERR_TREE_NAN_INPUT`.
3. **Monotonic constraints (`monotonic_cst`)**: length must equal `X.cols()` (`ERR_TREE_MONOTONIC_LEN_MISMATCH`); constraints on multiclass, multi-output or categorical features are `ERR_TREE_MONOTONIC_UNSUPPORTED`.
4. **Tree serialization (`.vtr` / `.vml`)**: `$tree[DecisionNodePayload]` and `$trees[*]` serialize deterministically without Python `pickle` or unsafe pointers; header + node table are CRC-checked and the loader validates `children_left/right` indices and acyclicity before first use (`ERR_TREE_SERIALIZE`).
5. **Hybrid ML+DL Bridge (`SklearnDlBridge`)**: `wrap_frozen_ml_as_ppl_expert` freezes fitted GBDT/RF ensembles as `$static` `"ml::*"` experts so `$ppl` MoE graphs never backpropagate through non-differentiable tree splits.
6. **Constant target / constant features**: a node with all-equal `y` or no feature with two distinct values becomes a leaf; `feature_importances_` is all zeros (not `NaN`) for a stump-less tree.
7. **Ties in `predict`**: `argmax` of class counts breaks ties by smallest class label (deterministic), matching scikit-learn.
8. **Class imbalance**: `class_weight` and `sample_weight` multiply; `min_weight_fraction_leaf` and `min_impurity_decrease` use weighted counts.
9. **Feature-count mismatch** between fit and predict -> `ERR_TREE_FEATURE_MISMATCH` carrying expected/actual counts.
10. **Warm start with a different `X`** is undefined and rejected when the row count differs.
11. **Integer overflow of `n_node_samples`** is impossible: `usize`; trees with `> 2^31` nodes use the wide node-table variant (`u64` child indices) selected automatically at `fit`.
12. **Stacking leakage**: base-estimator predictions used to train the final estimator are always out-of-fold; a fold that misses a class raises `ERR_TREE_STACK_CV_INVALID`.

## 25.4 Worked Examples

### 25.4.1 `RandomForestClassifier` (OOB, async fit) + `HistGradientBoostingClassifier` + `export_text`

```vetra
$import: { $std::ml; }

$fn: train_tree_ensembles(&Mat[float64] X_tr, &$arr[i64] y_tr, &Mat[float64] X_te) -> Result[void, TreeEnsembleError] {
    # 1. Random Forest with OOB validation, farmed across the $worker_pool
    $var: RandomForestClassifier rf <- RandomForestClassifier::new(100u, "gini", Some(12u), "sqrt", true, true, None, None, 0.0, Some(7u64), None, false);
    rf.fit_async(&X_tr, &y_tr, None).await?;
    assert_true(rf.oob_score_.is_some());

    # 2. Histogram GBDT with L2 regularization, monotone constraint on feature 0 and early stopping
    $var: $arr[i8] mono <- [1I8, 0I8, 0I8, 0I8];
    $var: HistGradientBoostingClassifier hgb <- HistGradientBoostingClassifier::new("log_loss", 0.1, 500u, 31u, None, 20u, 1.0, 255u, None, Some(mono), None, Some(true), "loss", 0.1, 10u, 1e-7, None, Some(7u64));
    hgb.fit_async(&X_tr, &y_tr, None).await?;
    $var: Mat[float64] probs <- hgb.predict_proba(&X_te)?;
    assert_eq(probs.rows(), X_te.rows());

    # 3. Human-readable rule dump of the first forest member
    $var: String rules <- export_text(&rf.estimators_.get(0u).tree_container_, None, 3u, 2u, false);
    assert_true(rules.contains("<="));
    $ret Ok(());
}
```

### 25.4.2 Cost-complexity pruning path and pruned refit

```vetra
$fn: prune_by_validation(&Mat[float64] X_tr, &$arr[i64] y_tr, &Mat[float64] X_va, &$arr[i64] y_va) -> Result[DecisionTreeClassifier, TreeEnsembleError] {
    $var: DecisionTreeClassifier full <- DecisionTreeClassifier::new("gini", "best", None, 2u, 1u, 0.0, Some(1u64), None, 0.0, None, None);
    full.fit(&X_tr, &y_tr, None)?;
    $var: ($arr[float64] alphas, $arr[float64] imps) <- full.cost_complexity_pruning_path(&X_tr, &y_tr)?;
    $var: float64 best_score <- -1.0;
    $var: DecisionTreeClassifier best <- full;
    for ($var: usize i <- 0u; i < alphas.len(); i++) {
        $var: DecisionTreeClassifier t <- DecisionTreeClassifier::new("gini", "best", None, 2u, 1u, alphas[i], Some(1u64), None, 0.0, None, None);
        t.fit(&X_tr, &y_tr, None)?;
        $var: float64 s <- t.score(&X_va, &y_va, None)?;
        $if (s > best_score) { best_score <- s; best <- t; }
    }
    $ret Ok(best);
}
```

### 25.4.3 Stacking with out-of-fold predictions, and isolation-forest anomaly gate

```vetra
$fn: stack_and_flag(&Mat[float64] X, &$arr[float64] y, &Mat[float64] X_new) -> Result[($arr[float64], $arr[i64]), TreeEnsembleError] {
    $var: $list[(String, BaseEstimator)] base <- [
        ("rf",  RandomForestRegressor::new(200u, "squared_error", None, 1.0, true, false, None, Some(3u64), None, false)),
        ("hgb", HistGradientBoostingRegressor::new("squared_error", 0.1, 300u, 31u, None, 20u, 0.0, 255u, 0.5, None, None, Some(true), 10u, Some(3u64)))
    ];
    $var: StackingRegressor st <- StackingRegressor::new(&base, None, 5u, false);
    st.fit(&X, &y)?;
    $var: $arr[float64] yhat <- st.predict(&X_new)?;

    $var: IsolationForest iso <- IsolationForest::new(200u, "auto", None, 1.0, Some(3u64));
    iso.fit(&X)?;
    $var: $arr[i64] flags <- iso.predict(&X_new)?;      # -1 = outlier, +1 = inlier
    $ret Ok((yhat, flags));
}
```

### 25.4.4 Semi-supervised: `LabelSpreading` followed by a tree on pseudo-labels

```vetra
$fn: spread_then_tree(&Mat[float64] X, &$arr[i64] y_partial) -> Result[DecisionTreeClassifier, TreeEnsembleError] {
    # y_partial uses -1 for unlabeled rows
    $var: LabelSpreading ls <- LabelSpreading::new("knn", 20.0, 7u, 0.2, 30u, 1e-3);
    ls.fit(&X, &y_partial)?;
    $var: $arr[i64] y_full <- ls.predict(&X)?;
    $var: DecisionTreeClassifier t <- DecisionTreeClassifier::new("entropy", "best", Some(8u), 4u, 2u, 0.0, Some(5u64), None, 0.0, None, None);
    t.fit(&X, &y_full, None)?;
    $ret Ok(t);
}
```

## 25.5 Migration table

| From | Snippet | Vetra |
| :--- | :--- | :--- |
| scikit-learn | `RandomForestClassifier(n_estimators=300, n_jobs=-1, random_state=0).fit(X, y)` | `RandomForestClassifier::new(300u, ..., Some(0u64), None, false).fit_async(&X, &y, None).await?` (`n_jobs=None` = all lanes) |
| scikit-learn | `clf.feature_importances_` | `clf.feature_importances_` (MDI) / `permutation_importance(...)` |
| scikit-learn | `HistGradientBoostingClassifier(categorical_features="from_dtype")` | `HistGradientBoostingClassifier::new(..., categorical_features <- Some(idx), ...)` (indices; dtype inference lives in the DataFrame layer) |
| XGBoost | `xgb.train({"objective":"binary:logistic","max_depth":6,"eta":0.1}, dtrain, 500, early_stopping_rounds=20)` | `HistGradientBoostingClassifier::new("log_loss", 0.1, 500u, ..., max_depth <- Some(6u), n_iter_no_change <- 20u, ...)` |
| LightGBM | `lgb.train({"boosting":"dart"}, ds)` | `HistGradientBoostingClassifier::new_dart(0.1, 0.5, ...)` |
| XGBoost | `bst.predict(dm, pred_contribs=True)` | `model.predict_contrib(&X)?` |
| Rust smartcore | `RandomForestClassifier::fit(&x, &y, params)` | `RandomForestClassifier::new(...).fit(&X, &y, None)?` |
| Java Smile | `RandomForest.fit(Formula.lhs("y"), df)` | `RandomForestClassifier::new(...).fit(&X, &y, None)?` (matrix API; formula/DataFrame adapter in `$std::dataframe`) |

## 25.6 Performance, Platform & Test Guidance

- **L1/Cache-Resident Histograms**: `HistGradientBoosting*` pins 256-bin gradient/hessian histograms (`$buf[uint64:256]`) in `$vmem.$tier0_cache` and subtracts sibling histograms (`parent - left = right`) to halve bin-building work.
- **Platform**: x86-64 uses AVX2/AVX-512 gathers for histogram accumulation (scatter-add via per-lane private histograms merged at the end); ARM64 uses NEON `vld1q`/`vaddq` with per-lane histograms (SVE2 when present); accelerator (`$tier1_vram`) histogram builds run as one kernel per feature block; results are identical across targets (fixed-point accumulation, Section 19.5). GPU tree *inference* of forests uses a flattened breadth-first layout with `predict_async`.
- **Tests (`$test:`)**:

```vetra
$test: "rf_predict_proba_rows_sum_to_one" {
    $var: RandomForestClassifier rf <- RandomForestClassifier::new(25u, "gini", None, "sqrt", true, false, None, None, 0.0, Some(11u64), Some(1u), false);
    rf.fit(&X_iris, &y_iris, None)?;
    $var: Mat[float64] p <- rf.predict_proba(&X_iris)?;
    for ($var: usize r <- 0u; r < p.rows(); r++) { assert_close(p.row(r).sum(), 1.0, 1e-12, 1e-12); }
}

$test: "hgb_monotone_constraint_holds" {
    $var: $arr[i8] mono <- [1I8, 0I8];
    $var: HistGradientBoostingRegressor m <- HistGradientBoostingRegressor::new("squared_error", 0.1, 100u, 31u, None, 20u, 0.0, 255u, 0.5, None, Some(mono), None, 10u, Some(2u64));
    m.fit(&X_syn, &y_syn, None)?;
    $var: $arr[float64] grid <- m.predict(&sweep_feature0_grid)?;
    for ($var: usize i <- 1u; i < grid.len(); i++) { assert_true(grid[i] >= grid[i - 1u] - 1e-12); }
}

$test: "fit_is_deterministic_across_n_jobs" {
    $var: RandomForestClassifier a <- RandomForestClassifier::new(50u, "gini", None, "sqrt", true, false, None, None, 0.0, Some(9u64), Some(1u), false);
    $var: RandomForestClassifier b <- RandomForestClassifier::new(50u, "gini", None, "sqrt", true, false, None, None, 0.0, Some(9u64), Some(8u), false);
    a.fit(&X_iris, &y_iris, None)?;  b.fit(&X_iris, &y_iris, None)?;
    assert_eq(a.predict_proba(&X_iris)?, b.predict_proba(&X_iris)?);
}
```

- **Invariants**: `feature_importances_.sum() ≈ 1.0` (when the tree has splits), `predict_proba` rows sum to `1.0`, TreeSHAP local accuracy (`sum(contrib) == margin`), `monotonic_cst = [+1, ...]` yields non-decreasing predictions when feature 0 increases, `apply` -> `value` equals `predict`, pruning path `ccp_alphas` is non-decreasing.
- **Benchmarks (`$bench:`)**:

```vetra
$bench: "hgb_fit_1e6x50"(iterations: 1, warmup: 0, samples: 5) {
    black_box(HistGradientBoostingClassifier::new("log_loss", 0.1, 100u, 31u, None, 20u, 0.0, 255u, None, None, None, None, "loss", 0.1, 10u, 1e-7, None, Some(1u64)).fit(&X_1e6, &y_1e6, None));
}

$bench: "rf_predict_proba_1e5"(iterations: 20, warmup: 3) {
    black_box(rf_fitted.predict_proba(&X_1e5));
}
```

  Measure `HistGradientBoostingClassifier` vs `RandomForestClassifier` fit/predict throughput across `n = 10^4..10^6` rows; TreeSHAP rows/s; `$worker_pool` scaling (1, 2, 4, 8, 16 lanes).
- **Cross-links**: [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-machine-learning-library.md`](std-machine-learning-library.md) (CV, metrics), [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-deep-learning-library.md`](std-deep-learning-library.md), [`std-data-structures-library.md`](../core/std-data-structures-library.md), [`std-data-structures-library.md`](../core/std-data-structures-library.md), [`std-flowchart-library.md`](../core/std-flowchart-library.md).

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `TreeEnsembleError` -> `@error_band("E9620..E9639")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

> **PENDING CONVENTION (R2-E1-01)**: named constructor variants (`new_goss`, `new_dart`), `GradHessFn` custom objectives and `fit_ranked(group)` are proposed API shapes; scikit-learn has no equivalent (XGBoost/LightGBM use constructor strings). Logged in `gaps/E1.md`.

---

# 26. ML PACKAGE MEMBER: CLUSTERING, GAUSSIAN MIXTURES, COVARIANCE, DECOMPOSITION, MANIFOLD & RANDOM PROJECTION ($std::ml::cluster, mixture, covariance, decomposition, manifold, random_projection)

- **NOTE**: Member #5 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-machine-learning-library.md`](std-machine-learning-library.md), `$default` scope). Builds directly atop [`ClusterVQ`](../math/std-advanced-math-library.md), [`ClusterHierarchy`](../math/std-advanced-math-library.md), [`GaussianMixtureKernel`](../math/std-advanced-math-library.md), [`RandomizedSvdEngine`](../math/std-linalg-decompositions-solvers-library.md), [`NonNegativeMatrixSolvers`](../math/std-linalg-decompositions-solvers-library.md), and [`AffinityGraphBuilder`](../core/std-algorithms-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (error band)**: this document owns `ClusterManifoldError` (`@error_band("E9570..E9599")`). The ML runtime band `E9600..E9699` is fully allocated (`MlError` `E9600..E9619`, `TreeEnsembleError` `E9620..E9639`, `QuantError` `E9640..E9659`, `MlEvalError` `E9660..E9669`, `FlowchartLibError` `E9670..E9689`, `LinearNeighborsError` `E9690..E9699`); the nearest free slice in the adjacent accelerator-gate band was claimed instead (ratified in the registry, error document Section 35.12; was R2-E4-01). `MlError::NotFittedError` (`E9600`) remains the shared "estimator not fitted" error and is *wrapped* by `ERR_CLM_NOT_FITTED`.

---

## 26.0 Sub-table of contents

27. Foundations: execution classes, error enum, shared parameter vocabulary, numerics and determinism
28. Clustering, biclustering and Gaussian mixture models (`$std::ml::cluster`, `mixture`)
29. Covariance (2.1), decomposition (2.2), manifold learning and random projection (2.3)
30. State machine and `$export`
31. Reference addendum: parity map, contract matrix, edge cases, worked examples, migration table, tests and benchmarks

---

# 27. FOUNDATIONS

## 27.1 Execution classes of the whole package

Every estimator in this document is a CPU/accelerator compute kernel. No call in this package is a `SYNC-GATE`; no call blocks a `$routine`. The classes are:

| Operation | Class | Why | `*_async` twin |
| :--- | :--- | :--- | :--- |
| `fit`, `fit_predict`, `fit_transform` of every estimator when `n_jobs != 1` or `n * d >= 2^22` (`PARALLEL_FIT_THRESHOLD`) | `ASYNC` (returns `$handle[Result[Self, ClusterManifoldError]]` from `fit_async`; the blocking-looking `fit` is `fit_async(..).$await`) | work is chunked into `$worker_pool` tasks (row blocks for distance sweeps, restarts for `n_init`, subproblems for dictionary codes) | `fit_async`, `fit_predict_async`, `fit_transform_async` |
| the same calls below the threshold with `n_jobs == Some(1)` | `COMPUTE` (runs on the caller, yields to the `$tc` every `4096` rows / `64` iterations) | not worth a task fan-out | n/a |
| `predict`, `transform`, `inverse_transform`, `score_samples`, `predict_proba`, `mahalanobis`, `decision_function` | `COMPUTE` (`ASYNC` only when `X` resides on `$tier1_vram`/`$tier5_storage` and must be staged; then the `_async` twin is used) | pure matrix kernels | `predict_async`, `transform_async` |
| `partial_fit` of `MiniBatchKMeans`, `IncrementalPCA`, `MiniBatchSparsePCA`, `MiniBatchNMF`, `MiniBatchDictionaryLearning`, `Birch`, `LatentDirichletAllocation` | `COMPUTE` per mini-batch (always yields before returning) | streaming update of owned buffers | `partial_fit_async` |
| Model save/load (`.vml`) | `ASYNC` | file I/O, see [`std-deep-learning-library.md`](std-deep-learning-library.md) | n/a |

Cancellation: dropping the `$handle` of a `*_async` call cancels at the next iteration/restart/mini-batch boundary; the estimator stays in `$state_clu_init` and never exposes half-fitted attributes (a cancelled fit does not modify the trailing-underscore attributes).

## 27.2 Error enum (`ClusterManifoldError`, `E9570..E9599`)

> **Registry note (was R2-E4-01)**: `E9570..E9599` (`ClusterManifoldError`) is ratified as the unsupervised-learning slice in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 35.12; the ML runtime band `E9600..E9699` is full.

```vetra
@error_band("E9570..E9599")
$enum: ClusterManifoldError : uint16 {
    ERR_CLM_NOT_FITTED = 9570,              # predict/transform/inverse_transform before fit (wraps MlError::NotFittedError, E9600)
    ERR_CLM_INVALID_PARAM = 9571,           # unknown init/linkage/solver/kernel/affinity string; n_clusters == 0; eps <= 0
    ERR_CLM_FEATURE_MISMATCH = 9572,        # X.cols() != n_features_in_
    ERR_CLM_NAN_INPUT = 9573,               # NaN/Inf in X for an estimator without missing-value support
    ERR_CLM_TOO_FEW_SAMPLES = 9574,         # n_samples < n_clusters, n_components > min(n_samples, n_features) for full solvers
    ERR_CLM_NOT_CONVERGED = 9575,           # strict mode: max_iter reached without meeting tol (default mode raises W_ML_CONVERGENCE)
    ERR_CLM_SINGULAR_COVARIANCE = 9576,     # GaussianMixture component collapsed; Cholesky failed even after reg_covar
    ERR_CLM_NEGATIVE_INPUT = 9577,          # NMF/MiniBatchNMF/LDA with X containing negative entries
    ERR_CLM_AFFINITY_INVALID = 9578,        # precomputed affinity not square/symmetric/non-negative
    ERR_CLM_NO_CLUSTERS_FOUND = 9579,       # MeanShift / AffinityPropagation / OPTICS-xi produced zero clusters (all noise)
    ERR_CLM_JL_DIM_EXCEEDS_FEATURES = 9580, # random projection: target dimension >= n_features
    ERR_CLM_JL_EPS_RANGE = 9581,            # eps outside (0, 1)
    ERR_CLM_CONNECTIVITY_INVALID = 9582,    # AgglomerativeClustering connectivity not square / wrong size
    ERR_CLM_DISTANCE_THRESHOLD_CONFLICT = 9583, # n_clusters and distance_threshold both Some / both None
    ERR_CLM_PARTIAL_FIT_SHAPE = 9584,       # partial_fit batch has different n_features than the first batch
    ERR_CLM_PRECOMPUTED_SHAPE = 9585,       # metric/kernel == "precomputed" and X is not (n, n)
    ERR_CLM_SPARSE_UNSUPPORTED = 9586,      # sparse X passed to an estimator with dense-only support
    ERR_CLM_INVERSE_NOT_AVAILABLE = 9587,   # inverse_transform without fit_inverse_transform / compute_inverse_components
    ERR_CLM_SAMPLE_WEIGHT_INVALID = 9588,   # negative/NaN weights, all zero, or wrong length
    ERR_CLM_CANCELLED = 9589,               # *_async handle dropped / $deadline expired (also used by fit_async twins)
    ERR_CLM_MEMORY_BUDGET = 9590,           # n x n dense intermediate (spectral/affinity/MDS/Isomap) exceeds $vmem working budget
    ERR_CLM_SERIALIZE = 9591                # .vml write/read failure wrapped from std::model
}
```

Warnings (`max_iter` reached in default mode, `n_init` restarts disagreeing, dropped near-zero eigenvalues) are diagnostics of class `W_ML_*`, not enum variants (see `MlError::ConvergenceWarning`, [`std-machine-learning-library.md`](std-machine-learning-library.md)).

## 27.3 Shared parameter vocabulary

Vetra has no `int | float | str` union parameter, so scikit-learn's polymorphic arguments are split:

| scikit-learn argument | Vetra form |
| :--- | :--- |
| `n_init="auto"` | `str n_init <- "auto"` (`"auto"` = `1` for `k-means++` init, else `10`); numeric form `n_init_count: u32` overrides it |
| `n_components` float in `(0,1)` (PCA variance target) / `"mle"` | `Option[usize] n_components` plus `Option[float64] n_components_variance` plus `bool n_components_mle`; at most one is set (`ERR_CLM_INVALID_PARAM` otherwise) |
| `random_state: int | RandomState | None` | `Option[u64] random_state`; fixed seed => bit-reproducible independent of `n_jobs` (per-restart sub-seeds are `splitmix64(seed, restart_index)`, never derived from thread order) |
| `n_jobs: int | None` | `Option[usize] n_jobs`: `None` = all `$worker_pool` lanes the `$tc` grants, `Some(1)` = `COMPUTE` on the caller; `-1` is not accepted |
| `metric: str | callable` | `str metric` (`"euclidean"`, `"manhattan"`, `"cosine"`, `"chebyshev"`, `"minkowski"`, `"precomputed"`, ...) or `Option[Fn[float64(&$arr[float64], &$arr[float64])]] metric_fn`; metric names are those of `$std::algo::distance` ([`std-algorithms-library.md`](../core/std-algorithms-library.md)) |
| `connectivity: array | callable | None` | `Option[SparseMat[float64]] connectivity` (the `$graph` adjacency of a pre-built kNN graph) |
| `memory: str | Memory` | `Option[str] cache_dir` (hierarchy caching under a `$tier5_storage` directory) |
| `verbose: int` | `u8 verbose <- 0u` (`0` silent, `1` per-restart, `2` per-iteration via the `std-profiler` logging sink) |
| `copy: bool` | `bool copy <- true`; `false` allows in-place centering of the caller's `Mat` (the `Mat` must be `$mut`) |
| `sample_weight` | `Option[&$arr[float64]] sample_weight` on every `fit` that supports it (Section 27.4 matrix) |

Estimator-wide members inherited from `BaseEstimator` ([`std-machine-learning-library.md`](std-machine-learning-library.md) Section 29): `get_params`, `set_params`, `clone`, `n_features_in_`, `feature_names_in_`, `get_feature_names_out`, `set_output`, `__sklearn_tags__` equivalent `tags()`. They are not repeated per class; every class below lists only its own attributes and methods.

Allowed string values (anything else is `ERR_CLM_INVALID_PARAM`):

| Parameter | Values |
| :--- | :--- |
| `KMeans.init` | `"k-means++"`, `"random"`, or `Mat[float64]` via `init_centers` |
| `KMeans.algorithm` | `"lloyd"` (default), `"elkan"` (triangle-inequality bounds, dense only, `O(n k)` extra memory) |
| `Agglomerative.linkage` | `"ward"` (euclidean only), `"complete"`, `"average"`, `"single"` |
| `Spectral.affinity` | `"rbf"`, `"nearest_neighbors"`, `"precomputed"`, `"precomputed_nearest_neighbors"`, `"polynomial"`, `"sigmoid"`, `"laplacian"`, `"chi2"`, `"cosine"` |
| `Spectral.assign_labels` | `"kmeans"`, `"discretize"`, `"cluster_qr"` |
| `Spectral.eigen_solver` | `"arpack"`, `"lobpcg"`, `"amg"` |
| `GaussianMixture.covariance_type` | `"full"`, `"tied"`, `"diag"`, `"spherical"` |
| `GaussianMixture.init_params` | `"kmeans"`, `"k-means++"`, `"random"`, `"random_from_data"` |
| `PCA.svd_solver` | `"auto"`, `"full"`, `"covariance_eigh"`, `"arpack"`, `"randomized"` |
| `NMF.init` | `"random"`, `"nndsvd"`, `"nndsvda"`, `"nndsvdar"`, `"custom"` |
| `NMF.beta_loss` | `"frobenius"`, `"kullback-leibler"`, `"itakura-saito"` (the latter two require `solver = "mu"`) |
| `KernelPCA.kernel` | `"linear"`, `"poly"`, `"rbf"`, `"sigmoid"`, `"cosine"`, `"precomputed"` |
| `Dictionary*.transform_algorithm` | `"lasso_lars"`, `"lasso_cd"`, `"lars"`, `"omp"`, `"threshold"` |
| `LLE.method` | `"standard"`, `"hessian"`, `"modified"`, `"ltsa"` |
| `TSNE.init` | `"pca"`, `"random"` or `Mat[float64]` via `init_embedding` |

## 27.4 Capability matrix (missing values, sparse input, `sample_weight`, out-of-sample)

| Estimator | `NaN` in `X` | Sparse `X` (`SparseMat`) | `sample_weight` | Out-of-sample `predict`/`transform` | `partial_fit` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `KMeans` | rejected | yes (Lloyd; `elkan` dense only) | yes | `predict`, `transform` | no |
| `MiniBatchKMeans` | rejected | yes | yes | `predict`, `transform` | yes |
| `BisectingKMeans` | rejected | yes | yes | `predict`, `transform` | no |
| `AffinityPropagation`, `MeanShift` | rejected | `AffinityPropagation` yes | no | `predict` (nearest exemplar/center) | no |
| `SpectralClustering` | rejected | yes (affinity built sparse) | no | transductive (`fit_predict`) | no |
| `AgglomerativeClustering`, `FeatureAgglomeration` | rejected | no | no | transductive; `FeatureAgglomeration.transform` yes | no |
| `DBSCAN`, `OPTICS` | rejected | yes (precomputed/sparse radius graph) | `DBSCAN` yes | transductive | no |
| `HDBSCAN` | native (missing treated as infinite distance, `allow_nan`) | yes | no | `approximate_predict` | no |
| `Birch` | rejected | no | no | `predict`, `transform` | yes |
| `GaussianMixture`, `BayesianGaussianMixture` | rejected | no | no | `predict`, `predict_proba`, `score_samples` | no (`warm_start` instead) |
| Covariance estimators | rejected (`MinCovDet`, `EllipticEnvelope` too) | no | no | `mahalanobis`, `score`, `decision_function` | no |
| `PCA` | rejected | no (use `TruncatedSVD`); `arpack`/`randomized` accept sparse centered lazily via `LinearOperator` | no | `transform` | no |
| `IncrementalPCA` | rejected | no | no | `transform` | yes |
| `KernelPCA`, `SparsePCA`, `FactorAnalysis`, `FastICA`, `NMF` | rejected | `NMF` yes; others no | no | `transform` | `MiniBatchSparsePCA`/`MiniBatchNMF` yes |
| `TruncatedSVD` | rejected | yes (preferred) | no | `transform` | no |
| `LatentDirichletAllocation` | rejected | yes (document-term counts) | no | `transform` | yes |
| `TSNE`, `MDS`, `SpectralEmbedding`, `LocallyLinearEmbedding` | rejected | `SpectralEmbedding` yes | no | transductive (`LocallyLinearEmbedding.transform` yes) | no |
| `Isomap` | rejected | no | no | `transform` (via geodesic extension) | no |
| Random projections | rejected | `SparseRandomProjection` yes | no | `transform` | no |

## 27.5 Numerics and determinism

- Distance and covariance accumulation uses `float64` with pairwise (cascade) summation; the squared-distance expansion `||x||^2 - 2 x.c + ||c||^2` is clamped at `0.0` and recomputed exactly for points whose computed distance is `< 1e-10 * ||x||^2` (avoids negative inertia from cancellation).
- Eigen/SVD problems delegate to [`std-linalg-decompositions-solvers-library.md`](../math/std-linalg-decompositions-solvers-library.md); eigenvector signs are fixed by `svd_flip`: the entry of largest absolute value in each component is positive (`u_based_decision` is not exposed; the deterministic variant is always used), so `PCA.components_` is reproducible across x86-64/ARM64/GPU.
- Floating-point reductions that cross `$worker_pool` tasks are combined in a fixed tree order (task index), so results are bit-identical for any `n_jobs` given the same `random_state`; GPU (`$tier1_vram`) kernels are deterministic only with `deterministic: true` in `ComputeOptions` (atomics replaced by segmented reductions).
- `float32` input is computed in `float32` for GEMM-heavy steps (distance blocks, transforms) with `float64` accumulators; attributes (`cluster_centers_`, `components_`) keep the input dtype, `explained_variance_` etc. are always `float64`.

---

# 28. CLUSTERING, BICLUSTERING & GAUSSIAN MIXTURE MODELS (`$std::ml::cluster`, `mixture`)

Common clusterer surface (`ClusterMixin`): `fit_predict(&Mat[float64] X, ...) -> $arr[i64]` is defined on every clusterer (it is `fit(X).labels_` for transductive models; for inductive models it equals `fit(X).predict(X)`). Labels are `i64`; the noise label is `-1`. Every class below exposes `n_features_in_: usize` and `feature_names_in_: Option[$arr[str]]`.

```vetra
$cls: "KMeans" {
    $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_; $field: float64 inertia_; $field: u32 n_iter_;
    $field: usize n_features_in_; $field: Option[$arr[str]] feature_names_in_;
    $mtd: "new"(usize n_clusters <- 8u, str init <- "k-means++", str n_init <- "auto", u32 max_iter <- 300u, float64 tol <- 1e-4,
                u8 verbose <- 0u, Option[u64] random_state <- None, bool copy_x <- true, str algorithm <- "lloyd") -> KMeans;
    $mtd: "fit"(&Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[KMeans, ClusterManifoldError];
    $mtd: "fit_predict"(&Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "fit_transform"(&Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];     # (m, k) distances to centers
    $mtd: "score"(&Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[float64, ClusterManifoldError]; # -inertia on X
    $mtd: "get_feature_names_out"() -> $arr[str];                                           # "kmeans0".."kmeans{k-1}"
    $mtd: "fit_async"(&Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> $handle[Result[KMeans, ClusterManifoldError]];
}

$cls: "MiniBatchKMeans" {
    $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_; $field: float64 inertia_; $field: u32 n_iter_; $field: u64 n_steps_;
    $mtd: "new"(usize n_clusters <- 8u, str init <- "k-means++", u32 max_iter <- 100u, usize batch_size <- 1024u, u8 verbose <- 0u,
                bool compute_labels <- true, Option[u64] random_state <- None, float64 tol <- 0.0, u32 max_no_improvement <- 10u,
                Option[usize] init_size <- None, str n_init <- "auto", float64 reassignment_ratio <- 0.01) -> MiniBatchKMeans;
    $mtd: "fit"(&Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[MiniBatchKMeans, ClusterManifoldError];
    $mtd: "partial_fit"(&Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[MiniBatchKMeans, ClusterManifoldError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "score"(&Mat[float64] X) -> Result[float64, ClusterManifoldError];
}

$cls: "BisectingKMeans" {
    $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_; $field: float64 inertia_;
    $mtd: "new"(usize n_clusters <- 8u, str init <- "random", u32 n_init <- 1u, Option[u64] random_state <- None, u32 max_iter <- 300u,
                u8 verbose <- 0u, float64 tol <- 1e-4, bool copy_x <- true, str algorithm <- "lloyd",
                str bisecting_strategy <- "biggest_inertia") -> BisectingKMeans;          # "biggest_inertia" | "largest_cluster"
    $mtd: "fit"(&Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[BisectingKMeans, ClusterManifoldError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}

$struct: DendrogramNode { $var: left_child: i64; $var: right_child: i64; $var: distance: float64; $var: sample_count: usize; }
$struct: CfTreeNode { $var: n: usize; $var: linear_sum: $arr[float64]; $var: squared_sum: float64; }
$struct: CondensedTreeNode { $var: parent: usize; $var: child: usize; $var: lambda_val: float64; $var: child_size: usize; }
$struct: AffinityEdge { $var: weight: float64; }
$struct: ReachabilityEdge { $var: distance: float64; }
$struct: ManifoldEdge { $var: geodesic_weight: float64; }

$cls: "AffinityPropagation" {
    $field: $graph[AffinityEdge] affinity_graph_; $field: Mat[float64] cluster_centers_; $field: $arr[usize] cluster_centers_indices_;
    $field: $arr[i64] labels_; $field: Mat[float64] affinity_matrix_; $field: u32 n_iter_;
    $mtd: "new"(float64 damping <- 0.5, u32 max_iter <- 200u, u32 convergence_iter <- 15u, bool copy <- true,
                Option[float64] preference <- None, str affinity <- "euclidean", u8 verbose <- 0u, Option[u64] random_state <- None) -> AffinityPropagation;
    $mtd: "fit"(&Mat[float64] X) -> Result[AffinityPropagation, ClusterManifoldError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "fit_predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
}

$cls: "MeanShift" {
    $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_; $field: u32 n_iter_;
    $mtd: "new"(Option[float64] bandwidth <- None, Option[Mat[float64]] seeds <- None, bool bin_seeding <- false, u32 min_bin_freq <- 1u,
                bool cluster_all <- true, Option[usize] n_jobs <- None, u32 max_iter <- 300u) -> MeanShift;
    $mtd: "fit"(&Mat[float64] X) -> Result[MeanShift, ClusterManifoldError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
}

$cls: "SpectralClustering" {
    $field: $graph[AffinityEdge] affinity_graph_; $field: $arr[i64] labels_; $field: Mat[float64] affinity_matrix_;
    $mtd: "new"(usize n_clusters <- 8u, str eigen_solver <- "arpack", Option[usize] n_components <- None, Option[u64] random_state <- None,
                u32 n_init <- 10u, float64 gamma <- 1.0, str affinity <- "rbf", u32 n_neighbors <- 10u, float64 eigen_tol <- 0.0,
                str assign_labels <- "kmeans", u32 degree <- 3u, float64 coef0 <- 1.0, Option[usize] n_jobs <- None, u8 verbose <- 0u) -> SpectralClustering;
    $mtd: "fit"(&Mat[float64] X) -> Result[SpectralClustering, ClusterManifoldError];
    $mtd: "fit_predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
}

$cls: "SpectralBiclustering" {
    $field: $graph[AffinityEdge] bipartite_graph_; $field: $arr[i64] row_labels_; $field: $arr[i64] column_labels_;
    $field: Mat[bool] rows_; $field: Mat[bool] columns_;
    $mtd: "new"(usize n_clusters <- 3u, str method <- "bistochastic", usize n_components <- 6u, usize n_best <- 3u, str svd_method <- "randomized",
                Option[usize] n_svd_vecs <- None, bool mini_batch <- false, str init <- "k-means++", u32 n_init <- 10u, Option[u64] random_state <- None) -> SpectralBiclustering;
    $mtd: "fit"(&Mat[float64] X) -> Result[SpectralBiclustering, ClusterManifoldError];
    $mtd: "get_indices"(usize i) -> ($arr[usize] row_indices, $arr[usize] column_indices);
    $mtd: "get_shape"(usize i) -> (usize, usize);
    $mtd: "get_submatrix"(usize i, &Mat[float64] data) -> Mat[float64];
}

$cls: "SpectralCoclustering" {
    $field: $graph[AffinityEdge] bipartite_graph_; $field: $arr[i64] row_labels_; $field: $arr[i64] column_labels_;
    $field: Mat[bool] rows_; $field: Mat[bool] columns_;
    $mtd: "new"(usize n_clusters <- 3u, str svd_method <- "randomized", Option[usize] n_svd_vecs <- None, bool mini_batch <- false,
                str init <- "k-means++", u32 n_init <- 10u, Option[u64] random_state <- None) -> SpectralCoclustering;
    $mtd: "fit"(&Mat[float64] X) -> Result[SpectralCoclustering, ClusterManifoldError];
    $mtd: "get_indices"(usize i) -> ($arr[usize] row_indices, $arr[usize] column_indices);
    $mtd: "get_shape"(usize i) -> (usize, usize);
    $mtd: "get_submatrix"(usize i, &Mat[float64] data) -> Mat[float64];
}

$cls: "AgglomerativeClustering" {
    $field: $tree[DendrogramNode] dendrogram_tree_; $field: $arr[i64] labels_; $field: Mat[i64] children_; $field: usize n_clusters_;
    $field: usize n_leaves_; $field: usize n_connected_components_; $field: Option[$arr[float64]] distances_;
    $mtd: "new"(Option[usize] n_clusters <- Some(2u), str metric <- "euclidean", Option[str] cache_dir <- None, Option[SparseMat[float64]] connectivity <- None,
                str compute_full_tree <- "auto", str linkage <- "ward", Option[float64] distance_threshold <- None, bool compute_distances <- false) -> AgglomerativeClustering;
    $mtd: "fit"(&Mat[float64] X) -> Result[AgglomerativeClustering, ClusterManifoldError];
    $mtd: "fit_predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
}

$cls: "FeatureAgglomeration" {
    $field: $tree[DendrogramNode] dendrogram_tree_; $field: $arr[i64] labels_; $field: usize n_clusters_; $field: Mat[i64] children_;
    $mtd: "new"(Option[usize] n_clusters <- Some(2u), str metric <- "euclidean", Option[str] cache_dir <- None, Option[SparseMat[float64]] connectivity <- None,
                str compute_full_tree <- "auto", str linkage <- "ward", str pooling_func <- "mean", Option[float64] distance_threshold <- None,
                bool compute_distances <- false) -> FeatureAgglomeration;       # pooling_func: "mean" | "median" | "max" | "min"
    $mtd: "fit"(&Mat[float64] X) -> Result[FeatureAgglomeration, ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"(&Mat[float64] Xt) -> Result[Mat[float64], ClusterManifoldError];
}

$cls: "DBSCAN" {
    $field: $graph[ReachabilityEdge] neighbor_graph_; $field: $arr[i64] labels_; $field: $arr[usize] core_sample_indices_; $field: Mat[float64] components_;
    $mtd: "new"(float64 eps <- 0.5, usize min_samples <- 5u, str metric <- "euclidean", str algorithm <- "auto", usize leaf_size <- 30u,
                Option[float64] p <- None, Option[usize] n_jobs <- None) -> DBSCAN;    # algorithm: "auto" | "ball_tree" | "kd_tree" | "brute"
    $mtd: "fit"(&Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[DBSCAN, ClusterManifoldError];
    $mtd: "fit_predict"(&Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[$arr[i64], ClusterManifoldError];
}

$cls: "HDBSCAN" {
    $field: $tree[CondensedTreeNode] condensed_tree_; $field: $graph[ReachabilityEdge] mst_graph_; $field: $arr[i64] labels_;
    $field: $arr[float64] probabilities_; $field: $arr[float64] cluster_persistence_; $field: Option[Mat[float64]] centroids_; $field: Option[Mat[float64]] medoids_;
    $mtd: "new"(usize min_cluster_size <- 5u, Option[usize] min_samples <- None, float64 cluster_selection_epsilon <- 0.0, Option[usize] max_cluster_size <- None,
                str metric <- "euclidean", float64 alpha <- 1.0, str algorithm <- "auto", usize leaf_size <- 40u, str cluster_selection_method <- "eom",
                bool allow_single_cluster <- false, bool store_centers <- false, Option[usize] n_jobs <- None) -> HDBSCAN;     # method: "eom" | "leaf"
    $mtd: "fit"(&Mat[float64] X) -> Result[HDBSCAN, ClusterManifoldError];
    $mtd: "fit_predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "dbscan_clustering"(float64 cut_distance, usize min_cluster_size <- 5u) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "approximate_predict"(&Mat[float64] X_new) -> Result[($arr[i64], $arr[float64]), ClusterManifoldError]; # labels, strengths
}

$cls: "OPTICS" {
    $field: $graph[ReachabilityEdge] reachability_graph_; $field: $arr[i64] labels_; $field: $arr[float64] reachability_; $field: $arr[usize] ordering_;
    $field: $arr[float64] core_distances_; $field: $arr[(usize, usize)] cluster_hierarchy_;
    $mtd: "new"(usize min_samples <- 5u, float64 max_eps <- 1e308, str metric <- "minkowski", float64 p <- 2.0, str cluster_method <- "xi",
                Option[float64] eps <- None, float64 xi <- 0.05, bool predecessor_correction <- true, Option[float64] min_cluster_size <- None,
                str algorithm <- "auto", usize leaf_size <- 30u, Option[usize] n_jobs <- None) -> OPTICS;   # cluster_method: "xi" | "dbscan"
    $mtd: "fit"(&Mat[float64] X) -> Result[OPTICS, ClusterManifoldError];
}

$cls: "Birch" {
    $field: $tree[CfTreeNode] cf_tree_; $field: Mat[float64] subcluster_centers_; $field: $arr[i64] labels_; $field: $arr[i64] subcluster_labels_; $field: Mat[float64] root_;
    $mtd: "new"(float64 threshold <- 0.5, usize branching_factor <- 50u, Option[usize] n_clusters <- Some(3u), bool compute_labels <- true) -> Birch;
    $mtd: "fit"(&Mat[float64] X) -> Result[Birch, ClusterManifoldError];
    $mtd: "partial_fit"(&Mat[float64] X) -> Result[Birch, ClusterManifoldError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}

# scikit-learn module-level functions (sklearn.cluster.*); estimators above are thin wrappers over these
$cls: "ClusterFunctionalOps" {
    $mtd: "k_means"(&Mat[float64] X, usize n_clusters <- 8u, str init <- "k-means++", str n_init <- "auto", u32 max_iter <- 300u, float64 tol <- 1e-4,
                    Option[&$arr[float64]] sample_weight <- None, str algorithm <- "lloyd", Option[u64] random_state <- None)
                    -> Result[(Mat[float64] centroid, $arr[i64] label, float64 inertia, u32 best_n_iter), ClusterManifoldError];
    $mtd: "kmeans_plusplus"(&Mat[float64] X, usize n_clusters, Option[&$arr[float64]] sample_weight <- None, Option[u64] random_state <- None, Option[usize] n_local_trials <- None)
                    -> Result[(Mat[float64] centers, $arr[usize] indices), ClusterManifoldError];
    $mtd: "estimate_bandwidth"(&Mat[float64] X, float64 quantile <- 0.3, Option[usize] n_samples <- None, Option[u64] random_state <- None, Option[usize] n_jobs <- None) -> Result[float64, ClusterManifoldError];
    $mtd: "get_bin_seeds"(&Mat[float64] X, float64 bin_size, u32 min_bin_freq <- 1u) -> Mat[float64];
    $mtd: "mean_shift"(&Mat[float64] X, Option[float64] bandwidth <- None, Option[Mat[float64]] seeds <- None, bool bin_seeding <- false, u32 min_bin_freq <- 1u,
                    bool cluster_all <- true, u32 max_iter <- 300u) -> Result[(Mat[float64] cluster_centers, $arr[i64] labels), ClusterManifoldError];
    $mtd: "affinity_propagation"(&Mat[float64] S, Option[float64] preference <- None, u32 convergence_iter <- 15u, u32 max_iter <- 200u, float64 damping <- 0.5,
                    Option[u64] random_state <- None) -> Result[($arr[usize] centers, $arr[i64] labels, u32 n_iter), ClusterManifoldError];
    $mtd: "spectral_clustering"(&Mat[float64] affinity, usize n_clusters <- 8u, Option[usize] n_components <- None, str eigen_solver <- "arpack", Option[u64] random_state <- None,
                    u32 n_init <- 10u, float64 eigen_tol <- 0.0, str assign_labels <- "kmeans") -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "dbscan"(&Mat[float64] X, float64 eps <- 0.5, usize min_samples <- 5u, str metric <- "minkowski", Option[&$arr[float64]] sample_weight <- None)
                    -> Result[($arr[usize] core_samples, $arr[i64] labels), ClusterManifoldError];
    $mtd: "compute_optics_graph"(&Mat[float64] X, usize min_samples, float64 max_eps, str metric, float64 p, usize leaf_size)
                    -> Result[($arr[usize] ordering, $arr[float64] core_distances, $arr[float64] reachability, $arr[i64] predecessor), ClusterManifoldError];
    $mtd: "cluster_optics_dbscan"(&$arr[float64] reachability, &$arr[float64] core_distances, &$arr[usize] ordering, float64 eps) -> $arr[i64];
    $mtd: "cluster_optics_xi"(&$arr[float64] reachability, &$arr[i64] predecessor, &$arr[usize] ordering, usize min_samples, Option[float64] min_cluster_size <- None,
                    float64 xi <- 0.05, bool predecessor_correction <- true) -> ($arr[i64] labels, $arr[(usize, usize)] clusters);
    $mtd: "ward_tree"(&Mat[float64] X, Option[SparseMat[float64]] connectivity <- None, Option[usize] n_clusters <- None, bool return_distance <- false)
                    -> Result[(Mat[i64] children, usize n_connected_components, usize n_leaves, Option[$arr[usize]] parents, Option[$arr[float64]] distances), ClusterManifoldError];
    $mtd: "linkage_tree"(&Mat[float64] X, Option[SparseMat[float64]] connectivity <- None, Option[usize] n_clusters <- None, str linkage <- "complete",
                    str affinity <- "euclidean", bool return_distance <- false)
                    -> Result[(Mat[i64] children, usize n_connected_components, usize n_leaves, Option[$arr[usize]] parents, Option[$arr[float64]] distances), ClusterManifoldError];
}

$cls: "GaussianMixture" {
    $field: $arr[float64] weights_; $field: Mat[float64] means_; $field: Tensor[float64] covariances_; $field: Tensor[float64] precisions_; $field: Tensor[float64] precisions_cholesky_;
    $field: bool converged_; $field: u32 n_iter_; $field: float64 lower_bound_;
    $mtd: "new"(usize n_components <- 1u, str covariance_type <- "full", float64 tol <- 1e-3, float64 reg_covar <- 1e-6, u32 max_iter <- 100u, u32 n_init <- 1u,
                str init_params <- "kmeans", Option[$arr[float64]] weights_init <- None, Option[Mat[float64]] means_init <- None, Option[Tensor[float64]] precisions_init <- None,
                Option[u64] random_state <- None, bool warm_start <- false, u8 verbose <- 0u, u32 verbose_interval <- 10u) -> GaussianMixture;
    $mtd: "fit"(&Mat[float64] X) -> Result[GaussianMixture, ClusterManifoldError];
    $mtd: "fit_predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "score_samples"(&Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];   # per-sample log-likelihood
    $mtd: "score"(&Mat[float64] X) -> Result[float64, ClusterManifoldError];                 # mean log-likelihood
    $mtd: "bic"(&Mat[float64] X) -> Result[float64, ClusterManifoldError];
    $mtd: "aic"(&Mat[float64] X) -> Result[float64, ClusterManifoldError];
    $mtd: "n_parameters"() -> usize;
    $mtd: "sample"(usize n_samples <- 1u, Option[u64] random_state <- None) -> Result[(Mat[float64] X, $arr[i64] y), ClusterManifoldError];
}

$cls: "BayesianGaussianMixture" {
    $field: $arr[float64] weights_; $field: Mat[float64] means_; $field: Tensor[float64] covariances_; $field: Tensor[float64] precisions_;
    $field: ($arr[float64], $arr[float64]) weight_concentration_; $field: $arr[float64] mean_precision_; $field: $arr[float64] degrees_of_freedom_;
    $field: bool converged_; $field: u32 n_iter_; $field: float64 lower_bound_;
    $mtd: "new"(usize n_components <- 1u, str covariance_type <- "full", float64 tol <- 1e-3, float64 reg_covar <- 1e-6, u32 max_iter <- 100u, u32 n_init <- 1u,
                str init_params <- "kmeans", str weight_concentration_prior_type <- "dirichlet_process", Option[float64] weight_concentration_prior <- None,
                Option[float64] mean_precision_prior <- None, Option[$arr[float64]] mean_prior <- None, Option[float64] degrees_of_freedom_prior <- None,
                Option[Tensor[float64]] covariance_prior <- None, Option[u64] random_state <- None, bool warm_start <- false, u8 verbose <- 0u) -> BayesianGaussianMixture;
    $mtd: "fit"(&Mat[float64] X) -> Result[BayesianGaussianMixture, ClusterManifoldError];
    $mtd: "fit_predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "predict_proba"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "score_samples"(&Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];
    $mtd: "score"(&Mat[float64] X) -> Result[float64, ClusterManifoldError];
    $mtd: "sample"(usize n_samples <- 1u) -> Result[(Mat[float64] X, $arr[i64] y), ClusterManifoldError];
}
```

## 28.1 Algorithm notes and complexity

- **KMeans (Lloyd)**: `k-means++` seeding draws each next center with probability proportional to `D(x)^2`, evaluating `2 + floor(ln k)` local trials per center (`n_local_trials`); `n_init` restarts keep the lowest inertia. Complexity `O(n_init * iters * n * k * d)`; `algorithm="elkan"` keeps `k` lower bounds per point (`O(n k)` extra memory) and skips distance evaluations by the triangle inequality. Empty clusters are re-seeded with the point farthest from its center. Convergence: relative center shift `||C_t - C_{t-1}||_F^2 <= tol * mean(var(X, axis=0))` (the same tolerance scaling as scikit-learn) or labels unchanged.
- **MiniBatchKMeans**: per-center learning rate `1 / count_c` (streaming mean); a center whose count falls below `reassignment_ratio * max(count)` is reassigned to a random batch point; early stop after `max_no_improvement` consecutive batches whose smoothed inertia did not improve. `partial_fit` initializes from the first batch of at least `n_clusters` rows.
- **BisectingKMeans**: repeatedly splits one cluster with 2-means (`bisecting_strategy` picks the cluster with largest SSE or most points) until `n_clusters`; yields a hierarchy retrievable as `$tree[DendrogramNode]` order of splits.
- **AffinityPropagation**: message passing on the `n x n` responsibility/availability matrices with `damping in [0.5, 1)`; `preference=None` uses the median similarity. Memory `O(n^2)` (`ERR_CLM_MEMORY_BUDGET` above the `$vmem` working-set budget); `ERR_CLM_NO_CLUSTERS_FOUND` is raised in strict mode when it fails to converge (default mode: all labels `-1`, `W_ML_CONVERGENCE`).
- **MeanShift**: flat kernel with `bandwidth`; seeds are all points or the binned seeds (`bin_seeding`); modes closer than `bandwidth` are merged (sorted by intensity). `estimate_bandwidth` is the mean distance to the `quantile * n` nearest neighbour.
- **Agglomerative / ward_tree / linkage_tree**: Lance-Williams recurrence; Ward uses the nearest-neighbour-chain algorithm `O(n^2)` time, `O(n)` extra memory beyond the distance cache; `single` linkage uses Prim's MST (`O(n^2)`) and an optional connectivity-constrained heap-based variant `O(n log n * c)`. With `connectivity` set, disconnected components are joined at infinity distance and reported in `n_connected_components_`. `distance_threshold` requires `n_clusters = None` (`ERR_CLM_DISTANCE_THRESHOLD_CONFLICT` otherwise) and `compute_full_tree != "false"`.
- **DBSCAN / OPTICS / HDBSCAN**: neighbourhood queries use a ball/kd-tree (`algorithm="auto"` picks brute force for `d > 15` or metrics without a tree bound); a point with `>= min_samples` neighbours inside `eps` (weights summed when `sample_weight` is given) is a core point. OPTICS emits `ordering_`, `reachability_`, `core_distances_`, `predecessor_`; `cluster_method="xi"` extracts the steep-area hierarchy, `"dbscan"` cuts at `eps`. HDBSCAN builds the mutual-reachability MST (Prim, `O(n^2)` brute or dual-tree Boruvka `O(n log n)` for `d <= 60` with tree metrics), condenses it with `min_cluster_size`, and selects clusters by stability (`"eom"`) or leaves (`"leaf"`); `probabilities_` is the normalized lambda; `approximate_predict` links a new point to its nearest core point and reads the condensed tree.
- **Birch**: CF-tree of `(N, LS, SS)` triples; insertion path chosen by centroid distance; a leaf absorbing a point must keep radius `<= threshold`, else it splits (`branching_factor`). Final global clustering of subcluster centers with `AgglomerativeClustering(n_clusters)` when `n_clusters = Some(k)`. `partial_fit(None-like empty)` finalizes the global step; the tree is retained across `partial_fit` calls.
- **GaussianMixture (EM)**: E-step responsibilities by log-sum-exp over per-component log-densities computed through `precisions_cholesky_` (never an explicit inverse); M-step updates `weights_`, `means_`, and covariances per `covariance_type`; `reg_covar` is added to every covariance diagonal. Stop when the lower-bound change per sample is `< tol`. `bic = -2 * n * score + p * ln n`, `aic = -2 * n * score + 2p`, with `p` from `n_parameters()`: `full: k*d*(d+1)/2`, `tied: d*(d+1)/2`, `diag: k*d`, `spherical: k`, plus `k*d` means and `k-1` weights.
- **BayesianGaussianMixture**: variational inference; `weight_concentration_prior_type = "dirichlet_process"` (stick-breaking, `weight_concentration_` is a pair `(alpha_k, beta_k)`) or `"dirichlet_distribution"`; unused components get weights near `0`. The lower bound is the ELBO.
- **Spectral clustering / co-clustering**: the Laplacian is `D^{-1/2} A D^{-1/2}`; the `n_components` smallest eigenvectors (default `n_clusters`) are row-normalized, then labeled by k-means, `discretize` (Yu-Shi rotation) or `cluster_qr`. Co-clustering uses the SVD of `D_r^{-1/2} A D_c^{-1/2}`; biclustering with `method="bistochastic"` iteratively rescales to doubly-stochastic, `"scale"`/`"log"` as in Kluger et al. `get_submatrix(i, data)` returns the rows/columns of bicluster `i`.

---

# 29. COVARIANCE, DECOMPOSITION, MANIFOLD & RANDOM PROJECTION (`$std::ml::covariance`, `decomposition`, `manifold`, `random_projection`)

## 29.1 Covariance & robust outlier envelopes (`$std::ml::covariance`)

```vetra
$cls: "EmpiricalCovariance" {
    $field: Mat[float64] covariance_; $field: Mat[float64] precision_; $field: $arr[float64] location_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false) -> EmpiricalCovariance;
    $mtd: "fit"(&Mat[float64] X) -> Result[EmpiricalCovariance, ClusterManifoldError];
    $mtd: "mahalanobis"(&Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];     # squared distances
    $mtd: "score"(&Mat[float64] X_test) -> Result[float64, ClusterManifoldError];             # mean log-likelihood of X_test
    $mtd: "error_norm"(&Mat[float64] comp_cov, str norm <- "frobenius", bool scaling <- true, bool squared <- true) -> float64;
    $mtd: "get_precision"() -> Mat[float64];
}
$cls: "EllipticEnvelope" {
    $field: float64 offset_; $field: Mat[float64] covariance_; $field: Mat[float64] precision_; $field: $arr[float64] location_; $field: $arr[bool] support_; $field: $arr[float64] dist_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false, Option[float64] support_fraction <- None, float64 contamination <- 0.1, Option[u64] random_state <- None) -> EllipticEnvelope;
    $mtd: "fit"(&Mat[float64] X) -> Result[EllipticEnvelope, ClusterManifoldError];
    $mtd: "predict"(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];             # +1 inlier, -1 outlier
    $mtd: "decision_function"(&Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];
    $mtd: "score_samples"(&Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];
}
$cls: "GraphicalLasso" {
    $field: Mat[float64] covariance_; $field: Mat[float64] precision_; $field: $arr[float64] location_; $field: u32 n_iter_; $field: $arr[float64] costs_;
    $mtd: "new"(float64 alpha <- 0.01, str mode <- "cd", float64 covariance_tol <- 1e-4, float64 tol <- 1e-4, float64 enet_tol <- 1e-4, u32 max_iter <- 100u,
                u8 verbose <- 0u, bool assume_centered <- false, bool eps_to_alpha_shift <- false) -> GraphicalLasso;       # mode: "cd" | "lars"
    $mtd: "fit"(&Mat[float64] X) -> Result[GraphicalLasso, ClusterManifoldError];
}
$cls: "GraphicalLassoCV" {
    $field: float64 alpha_; $field: Mat[float64] precision_; $field: Mat[float64] covariance_; $field: $arr[float64] alphas_; $field: Mat[float64] cv_results_;
    $mtd: "new"(u32 alphas <- 4u, u32 n_refinements <- 4u, u32 cv <- 5u, float64 tol <- 1e-4, float64 enet_tol <- 1e-4, u32 max_iter <- 100u, str mode <- "cd",
                Option[usize] n_jobs <- None, u8 verbose <- 0u, bool eps_to_alpha_shift <- false, bool assume_centered <- false) -> GraphicalLassoCV;
    $mtd: "fit"(&Mat[float64] X) -> Result[GraphicalLassoCV, ClusterManifoldError];
}
$cls: "LedoitWolf" {
    $field: float64 shrinkage_; $field: Mat[float64] covariance_; $field: Mat[float64] precision_; $field: $arr[float64] location_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false, usize block_size <- 1000u) -> LedoitWolf;
    $mtd: "fit"(&Mat[float64] X) -> Result[LedoitWolf, ClusterManifoldError];
}
$cls: "MinCovDet" {
    $field: Mat[float64] covariance_; $field: $arr[bool] support_; $field: $arr[float64] location_; $field: $arr[float64] raw_location_; $field: Mat[float64] raw_covariance_; $field: $arr[float64] dist_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false, Option[float64] support_fraction <- None, Option[u64] random_state <- None) -> MinCovDet;
    $mtd: "fit"(&Mat[float64] X) -> Result[MinCovDet, ClusterManifoldError];
    $mtd: "correct_covariance"(&Mat[float64] data) -> Mat[float64];
    $mtd: "reweight_covariance"(&Mat[float64] data) -> (Mat[float64], $arr[float64], $arr[bool]);
}
$cls: "OAS" {
    $field: float64 shrinkage_; $field: Mat[float64] covariance_; $field: Mat[float64] precision_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false) -> OAS;
    $mtd: "fit"(&Mat[float64] X) -> Result[OAS, ClusterManifoldError];
}
$cls: "ShrunkCovariance" {
    $field: Mat[float64] covariance_; $field: Mat[float64] precision_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false, float64 shrinkage <- 0.1) -> ShrunkCovariance;
    $mtd: "fit"(&Mat[float64] X) -> Result[ShrunkCovariance, ClusterManifoldError];
}

# sklearn.covariance module-level functions
$fn: "empirical_covariance"(&Mat[float64] X, bool assume_centered <- false) -> Mat[float64];
$fn: "shrunk_covariance"(&Mat[float64] emp_cov, float64 shrinkage <- 0.1) -> Mat[float64];
$fn: "ledoit_wolf"(&Mat[float64] X, bool assume_centered <- false, usize block_size <- 1000u) -> (Mat[float64] covariance, float64 shrinkage);
$fn: "ledoit_wolf_shrinkage"(&Mat[float64] X, bool assume_centered <- false, usize block_size <- 1000u) -> float64;
$fn: "oas"(&Mat[float64] X, bool assume_centered <- false) -> (Mat[float64] covariance, float64 shrinkage);
$fn: "graphical_lasso"(&Mat[float64] emp_cov, float64 alpha, str mode <- "cd", float64 tol <- 1e-4, float64 enet_tol <- 1e-4, u32 max_iter <- 100u)
    -> Result[(Mat[float64] covariance, Mat[float64] precision, u32 n_iter), ClusterManifoldError];
$fn: "graphical_lasso_path"(&Mat[float64] X, &$arr[float64] alphas, str mode <- "cd")
    -> Result[($arr[Mat[float64]] covariances, $arr[Mat[float64]] precisions), ClusterManifoldError];
$fn: "log_likelihood"(&Mat[float64] emp_cov, &Mat[float64] precision) -> float64;
$fn: "fast_mcd"(&Mat[float64] X, Option[float64] support_fraction <- None, Option[u64] random_state <- None)
    -> Result[($arr[float64] location, Mat[float64] covariance, $arr[bool] support, $arr[float64] dist), ClusterManifoldError];
```

Notes: `LedoitWolf` shrinks toward `mu * I` with `mu = tr(S)/d` and the closed-form optimal `delta`, computed in `block_size` column blocks to bound the `O(d^2)` temporary; `OAS` uses the oracle-approximating coefficient (better for `n << d`). `GraphicalLasso` solves `argmax log det(Theta) - tr(S Theta) - alpha * ||Theta||_1` by block coordinate descent (`"cd"`) or LARS (`"lars"`, small `d`); `precision_` is exactly sparse (true zeros). `MinCovDet` is FastMCD (random `500`-subset starts, C-steps until the determinant stabilizes, then the consistency correction and reweighting at the `chi^2_{0.975}` cutoff); `support_fraction=None` means `(n + d + 1) / 2 / n`. `EllipticEnvelope.offset_` is the `contamination` quantile of the raw scores `-mahalanobis`.

## 29.2 Decomposition & matrix factorization (`$std::ml::decomposition`)

```vetra
$cls: "PCA" {
    $field: Mat[float64] components_; $field: $arr[float64] explained_variance_; $field: $arr[float64] explained_variance_ratio_; $field: $arr[float64] singular_values_;
    $field: $arr[float64] mean_; $field: usize n_components_; $field: float64 noise_variance_; $field: usize n_samples_;
    $mtd: "new"(Option[usize] n_components <- None, Option[float64] n_components_variance <- None, bool n_components_mle <- false, bool copy <- true, bool whiten <- false,
                str svd_solver <- "auto", float64 tol <- 0.0, Option[u32] iterated_power <- None, u32 n_oversamples <- 10u,
                str power_iteration_normalizer <- "auto", Option[u64] random_state <- None) -> PCA;
    $mtd: "fit"(&Mat[float64] X) -> Result[PCA, ClusterManifoldError];
    $mtd: "fit_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "get_covariance"() -> Mat[float64];
    $mtd: "get_precision"() -> Mat[float64];
    $mtd: "score_samples"(&Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];   # probabilistic PCA log-likelihood
    $mtd: "score"(&Mat[float64] X) -> Result[float64, ClusterManifoldError];
}
$cls: "IncrementalPCA" {
    $field: Mat[float64] components_; $field: $arr[float64] explained_variance_; $field: $arr[float64] explained_variance_ratio_; $field: $arr[float64] singular_values_;
    $field: $arr[float64] mean_; $field: $arr[float64] var_; $field: float64 noise_variance_; $field: usize n_samples_seen_;
    $mtd: "new"(Option[usize] n_components <- None, bool whiten <- false, bool copy <- true, Option[usize] batch_size <- None) -> IncrementalPCA;
    $mtd: "fit"(&Mat[float64] X) -> Result[IncrementalPCA, ClusterManifoldError];
    $mtd: "partial_fit"(&Mat[float64] X) -> Result[IncrementalPCA, ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "KernelPCA" {
    $field: Mat[float64] eigenvectors_; $field: $arr[float64] eigenvalues_; $field: Mat[float64] dual_coef_; $field: Mat[float64] X_transformed_fit_; $field: Mat[float64] X_fit_;
    $mtd: "new"(Option[usize] n_components <- None, str kernel <- "linear", Option[float64] gamma <- None, u32 degree <- 3u, float64 coef0 <- 1.0, float64 alpha <- 1.0,
                bool fit_inverse_transform <- false, str eigen_solver <- "auto", float64 tol <- 0.0, Option[u32] max_iter <- None, Option[u32] iterated_power <- None,
                bool remove_zero_eig <- false, Option[u64] random_state <- None, bool copy_x <- true, Option[usize] n_jobs <- None) -> KernelPCA;
    $mtd: "fit"(&Mat[float64] X) -> Result[KernelPCA, ClusterManifoldError];
    $mtd: "fit_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];   # needs fit_inverse_transform
}
$cls: "SparsePCA" {
    $field: Mat[float64] components_; $field: $arr[float64] error_; $field: $arr[float64] mean_; $field: u32 n_iter_;
    $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0, float64 ridge_alpha <- 0.01, u32 max_iter <- 1000u, float64 tol <- 1e-8, str method <- "lars",
                Option[usize] n_jobs <- None, Option[Mat[float64]] u_init <- None, Option[Mat[float64]] v_init <- None, u8 verbose <- 0u, Option[u64] random_state <- None) -> SparsePCA;
    $mtd: "fit"(&Mat[float64] X) -> Result[SparsePCA, ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "MiniBatchSparsePCA" {
    $field: Mat[float64] components_; $field: $arr[float64] mean_; $field: u32 n_iter_; $field: u64 n_steps_;
    $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0, float64 ridge_alpha <- 0.01, u32 max_iter <- 100u, usize batch_size <- 3u, str method <- "lars",
                Option[usize] n_jobs <- None, u8 verbose <- 0u, bool shuffle <- true, Option[u64] random_state <- None, float64 tol <- 1e-3, u32 max_no_improvement <- 10u) -> MiniBatchSparsePCA;
    $mtd: "fit"(&Mat[float64] X) -> Result[MiniBatchSparsePCA, ClusterManifoldError];
    $mtd: "partial_fit"(&Mat[float64] X) -> Result[MiniBatchSparsePCA, ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "TruncatedSVD" {
    $field: Mat[float64] components_; $field: $arr[float64] explained_variance_; $field: $arr[float64] explained_variance_ratio_; $field: $arr[float64] singular_values_;
    $mtd: "new"(usize n_components <- 2u, str algorithm <- "randomized", u32 n_iter <- 5u, u32 n_oversamples <- 10u, str power_iteration_normalizer <- "auto",
                Option[u64] random_state <- None, float64 tol <- 0.0) -> TruncatedSVD;
    $mtd: "fit"(&SparseMat[float64] X) -> Result[TruncatedSVD, ClusterManifoldError];
    $mtd: "fit_transform"(&SparseMat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"(&SparseMat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"(&Mat[float64] Xt) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "NMF" {
    $field: Mat[float64] components_; $field: float64 reconstruction_err_; $field: usize n_components_; $field: u32 n_iter_;
    $mtd: "new"(Option[usize] n_components <- None, str init <- "nndsvda", str solver <- "cd", str beta_loss <- "frobenius", float64 tol <- 1e-4, u32 max_iter <- 200u,
                Option[u64] random_state <- None, float64 alpha_w <- 0.0, float64 alpha_h <- 0.0, float64 l1_ratio <- 0.0, u8 verbose <- 0u, bool shuffle <- false) -> NMF;
    $mtd: "fit"(&Mat[float64] X) -> Result[NMF, ClusterManifoldError];
    $mtd: "fit_transform"(&Mat[float64] X, Option[Mat[float64]] w_init <- None, Option[Mat[float64]] h_init <- None) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"(&Mat[float64] W) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "MiniBatchNMF" {
    $field: Mat[float64] components_; $field: float64 reconstruction_err_; $field: u32 n_iter_; $field: u64 n_steps_;
    $mtd: "new"(Option[usize] n_components <- None, str init <- "nndsvda", usize batch_size <- 1024u, str beta_loss <- "frobenius", float64 tol <- 1e-4, u32 max_no_improvement <- 10u,
                u32 max_iter <- 200u, float64 alpha_w <- 0.0, float64 alpha_h <- 0.0, float64 l1_ratio <- 0.0, bool fresh_restarts <- false, float64 forget_factor <- 0.7,
                bool transform_max_iter_default <- true, Option[u64] random_state <- None, u8 verbose <- 0u) -> MiniBatchNMF;
    $mtd: "fit"(&Mat[float64] X) -> Result[MiniBatchNMF, ClusterManifoldError];
    $mtd: "partial_fit"(&Mat[float64] X) -> Result[MiniBatchNMF, ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"(&Mat[float64] W) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "FastICA" {
    $field: Mat[float64] components_; $field: Mat[float64] mixing_; $field: $arr[float64] mean_; $field: Mat[float64] whitening_; $field: u32 n_iter_;
    $mtd: "new"(Option[usize] n_components <- None, str algorithm <- "parallel", str whiten <- "unit-variance", str fun <- "logcosh", float64 fun_alpha <- 1.0,
                u32 max_iter <- 200u, float64 tol <- 1e-4, Option[Mat[float64]] w_init <- None, Option[u64] random_state <- None) -> FastICA;
                # whiten: "unit-variance" | "arbitrary-variance" | "none"; fun: "logcosh" | "exp" | "cube"
    $mtd: "fit"(&Mat[float64] X) -> Result[FastICA, ClusterManifoldError];
    $mtd: "fit_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X, bool copy <- true) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"(&Mat[float64] X, bool copy <- true) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "FactorAnalysis" {
    $field: Mat[float64] components_; $field: $arr[float64] noise_variance_; $field: $arr[float64] loglike_; $field: $arr[float64] mean_; $field: u32 n_iter_;
    $mtd: "new"(Option[usize] n_components <- None, float64 tol <- 1e-2, bool copy <- true, u32 max_iter <- 1000u, Option[$arr[float64]] noise_variance_init <- None,
                str svd_method <- "randomized", u32 iterated_power <- 3u, Option[str] rotation <- None, Option[u64] random_state <- None) -> FactorAnalysis;  # rotation: "varimax" | "quartimax"
    $mtd: "fit"(&Mat[float64] X) -> Result[FactorAnalysis, ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "get_covariance"() -> Mat[float64];
    $mtd: "get_precision"() -> Mat[float64];
    $mtd: "score_samples"(&Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];
    $mtd: "score"(&Mat[float64] X) -> Result[float64, ClusterManifoldError];
}
$cls: "DictionaryLearning" {
    $field: Mat[float64] components_; $field: $arr[float64] error_; $field: u32 n_iter_;
    $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0, u32 max_iter <- 1000u, float64 tol <- 1e-8, str fit_algorithm <- "lars",
                str transform_algorithm <- "omp", Option[usize] transform_n_nonzero_coefs <- None, Option[float64] transform_alpha <- None, Option[usize] n_jobs <- None,
                Option[Mat[float64]] code_init <- None, Option[Mat[float64]] dict_init <- None, u8 verbose <- 0u, Option[u64] random_state <- None,
                bool positive_code <- false, bool positive_dict <- false, u32 transform_max_iter <- 1000u) -> DictionaryLearning;
    $mtd: "fit"(&Mat[float64] X) -> Result[DictionaryLearning, ClusterManifoldError];
    $mtd: "fit_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "MiniBatchDictionaryLearning" {
    $field: Mat[float64] components_; $field: u32 n_iter_; $field: u64 n_steps_;
    $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0, u32 max_iter <- 1000u, usize batch_size <- 256u, str fit_algorithm <- "lars",
                Option[usize] n_jobs <- None, Option[Mat[float64]] dict_init <- None, u8 verbose <- 0u, bool shuffle <- true, Option[u64] random_state <- None,
                str transform_algorithm <- "omp", Option[usize] transform_n_nonzero_coefs <- None, Option[float64] transform_alpha <- None, bool positive_code <- false,
                bool positive_dict <- false, u32 transform_max_iter <- 1000u, float64 tol <- 1e-3, u32 max_no_improvement <- 10u) -> MiniBatchDictionaryLearning;
    $mtd: "fit"(&Mat[float64] X) -> Result[MiniBatchDictionaryLearning, ClusterManifoldError];
    $mtd: "partial_fit"(&Mat[float64] X) -> Result[MiniBatchDictionaryLearning, ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "SparseCoder" {
    $mtd: "new"(&Mat[float64] dictionary, str transform_algorithm <- "omp", Option[usize] transform_n_nonzero_coefs <- None, Option[float64] transform_alpha <- None,
                bool split_sign <- false, Option[usize] n_jobs <- None, bool positive_code <- false, u32 transform_max_iter <- 1000u) -> SparseCoder;
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "LatentDirichletAllocation" {
    $field: Mat[float64] components_; $field: Mat[float64] exp_dirichlet_component_; $field: float64 bound_; $field: u32 n_batch_iter_; $field: u32 n_iter_; $field: u32 n_features_in_;
    $mtd: "new"(usize n_components <- 10u, Option[float64] doc_topic_prior <- None, Option[float64] topic_word_prior <- None, str learning_method <- "batch",
                float64 learning_decay <- 0.7, float64 learning_offset <- 10.0, u32 max_iter <- 10u, usize batch_size <- 128u, u32 evaluate_every <- -1,
                u64 total_samples <- 1000000u, float64 perp_tol <- 1e-1, float64 mean_change_tol <- 1e-3, u32 max_doc_update_iter <- 100u,
                Option[usize] n_jobs <- None, u8 verbose <- 0u, Option[u64] random_state <- None) -> LatentDirichletAllocation;   # learning_method: "batch" | "online"
    $mtd: "fit"(&Mat[float64] X) -> Result[LatentDirichletAllocation, ClusterManifoldError];
    $mtd: "partial_fit"(&Mat[float64] X) -> Result[LatentDirichletAllocation, ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];     # (m, n_components) normalized doc-topic distributions
    $mtd: "score"(&Mat[float64] X) -> Result[float64, ClusterManifoldError];              # approximate log-likelihood (ELBO)
    $mtd: "perplexity"(&Mat[float64] X) -> Result[float64, ClusterManifoldError];
}

# sklearn.decomposition module-level functions
$fn: "non_negative_factorization"(&Mat[float64] X, Option[Mat[float64]] w <- None, Option[Mat[float64]] h <- None, Option[usize] n_components <- None, str init <- "nndsvda",
    bool update_h <- true, str solver <- "cd", str beta_loss <- "frobenius", float64 tol <- 1e-4, u32 max_iter <- 200u, float64 alpha_w <- 0.0, float64 alpha_h <- 0.0,
    float64 l1_ratio <- 0.0, Option[u64] random_state <- None, bool shuffle <- false) -> Result[(Mat[float64] w, Mat[float64] h, u32 n_iter), ClusterManifoldError];
$fn: "fastica"(&Mat[float64] X, Option[usize] n_components <- None, str algorithm <- "parallel", str whiten <- "unit-variance", str fun <- "logcosh",
    u32 max_iter <- 200u, float64 tol <- 1e-4, Option[u64] random_state <- None) -> Result[(Mat[float64] k, Mat[float64] w, Mat[float64] s), ClusterManifoldError];
$fn: "dict_learning"(&Mat[float64] X, usize n_components, float64 alpha, u32 max_iter <- 100u, float64 tol <- 1e-8, str method <- "lars", Option[u64] random_state <- None)
    -> Result[(Mat[float64] code, Mat[float64] dictionary, $arr[float64] errors, u32 n_iter), ClusterManifoldError];
$fn: "dict_learning_online"(&Mat[float64] X, usize n_components <- 2u, float64 alpha <- 1.0, u32 max_iter <- 100u, usize batch_size <- 256u, str method <- "lars",
    Option[u64] random_state <- None) -> Result[(Mat[float64] code, Mat[float64] dictionary), ClusterManifoldError];
$fn: "sparse_encode"(&Mat[float64] X, &Mat[float64] dictionary, str algorithm <- "lasso_lars", Option[usize] n_nonzero_coefs <- None, Option[float64] alpha <- None,
    bool positive <- false) -> Result[Mat[float64], ClusterManifoldError];
```

Notes: `PCA` with `svd_solver="auto"` picks `covariance_eigh` when `n >= 10 d` and `d <= 1000`, `full` for small matrices, `randomized` when `max(n,d) > 500` and `n_components < 0.8 * min(n,d)`; `n_components_mle` uses Minka's MLE (needs `n >= d`); `whiten` divides by `sqrt(explained_variance_)`. `score_samples` is the probabilistic-PCA log-likelihood using `get_precision`. `TruncatedSVD(algorithm="randomized")` is the Halko-Martinsson-Tropp range finder with `n_oversamples` extra columns and `n_iter` power iterations (`power_iteration_normalizer` `"auto"` = `"LU"` when `n_iter <= 2` else `"QR"`). `NMF(solver="cd")` supports only `frobenius`; `"mu"` supports all three divergences; `nndsvd` zero-pads so multiplicative updates stay at zero (use `nndsvda`/`nndsvdar` for `mu`). `FastICA` whitens with the symmetric eigen-decomposition, `algorithm="deflation"` extracts components sequentially, `"parallel"` all at once (symmetric decorrelation). `DictionaryLearning` alternates `sparse_encode` (OMP/LARS/Lasso/threshold) with a block-coordinate dictionary update and unit-norm atoms; `MiniBatchDictionaryLearning` follows Mairal's online algorithm with `max_no_improvement` early stopping.

## 29.3 Manifold learning & Johnson-Lindenstrauss random projection (`$std::ml::manifold`, `random_projection`)

```vetra
$cls: "TSNE" {
    $field: $graph[ManifoldEdge] attraction_graph_; $field: Mat[float64] embedding_; $field: float64 kl_divergence_; $field: u32 n_iter_; $field: float64 learning_rate_;
    $mtd: "new"(usize n_components <- 2u, float64 perplexity <- 30.0, float64 early_exaggeration <- 12.0, str learning_rate <- "auto", u32 max_iter <- 1000u,
                u32 n_iter_without_progress <- 300u, float64 min_grad_norm <- 1e-7, str metric <- "euclidean", str init <- "pca", u8 verbose <- 0u,
                Option[u64] random_state <- None, str method <- "barnes_hut", float64 angle <- 0.5, Option[usize] n_jobs <- None) -> TSNE;
    $mtd: "fit_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "fit"(&Mat[float64] X) -> Result[TSNE, ClusterManifoldError];
    $mtd: "fit_transform_async"(&Mat[float64] X) -> $handle[Result[Mat[float64], ClusterManifoldError]];
}
$cls: "Isomap" {
    $field: $graph[ManifoldEdge] geodesic_graph_; $field: Mat[float64] embedding_; $field: Mat[float64] dist_matrix_; $field: usize n_components_;
    $mtd: "new"(u32 n_neighbors <- 5u, Option[float64] radius <- None, usize n_components <- 2u, str eigen_solver <- "auto", float64 tol <- 0.0, Option[u32] max_iter <- None,
                str path_method <- "auto", str neighbors_algorithm <- "auto", str metric <- "minkowski", float64 p <- 2.0, Option[usize] n_jobs <- None) -> Isomap;
    $mtd: "fit"(&Mat[float64] X) -> Result[Isomap, ClusterManifoldError];
    $mtd: "fit_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "reconstruction_error"() -> float64;
}
$cls: "LocallyLinearEmbedding" {
    $field: $graph[ManifoldEdge] knn_graph_; $field: Mat[float64] embedding_; $field: float64 reconstruction_error_;
    $mtd: "new"(u32 n_neighbors <- 5u, usize n_components <- 2u, float64 reg <- 1e-3, str eigen_solver <- "auto", float64 tol <- 1e-6, u32 max_iter <- 100u,
                str method <- "standard", float64 hessian_tol <- 1e-4, float64 modified_tol <- 1e-12, str neighbors_algorithm <- "auto",
                Option[u64] random_state <- None, Option[usize] n_jobs <- None) -> LocallyLinearEmbedding;
    $mtd: "fit"(&Mat[float64] X) -> Result[LocallyLinearEmbedding, ClusterManifoldError];
    $mtd: "fit_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "MDS" {
    $field: Mat[float64] embedding_; $field: float64 stress_; $field: Mat[float64] dissimilarity_matrix_; $field: u32 n_iter_;
    $mtd: "new"(usize n_components <- 2u, bool metric <- true, u32 n_init <- 4u, u32 max_iter <- 300u, u8 verbose <- 0u, float64 eps <- 1e-3, Option[usize] n_jobs <- None,
                Option[u64] random_state <- None, str dissimilarity <- "euclidean", bool normalized_stress <- false) -> MDS;
    $mtd: "fit"(&Mat[float64] X, Option[&Mat[float64]] init <- None) -> Result[MDS, ClusterManifoldError];
    $mtd: "fit_transform"(&Mat[float64] X, Option[&Mat[float64]] init <- None) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "ClassicalMDS" {              # Torgerson scaling: eigen-decomposition of the double-centered squared distance matrix
    $field: Mat[float64] embedding_; $field: $arr[float64] eigenvalues_;
    $mtd: "new"(usize n_components <- 2u, str metric <- "euclidean") -> ClassicalMDS;
    $mtd: "fit_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "SpectralEmbedding" {
    $field: $graph[ManifoldEdge] affinity_graph_; $field: Mat[float64] embedding_; $field: Mat[float64] affinity_matrix_;
    $mtd: "new"(usize n_components <- 2u, str affinity <- "nearest_neighbors", Option[float64] gamma <- None, Option[u64] random_state <- None,
                Option[str] eigen_solver <- None, float64 eigen_tol <- 0.0, Option[u32] n_neighbors <- None, Option[usize] n_jobs <- None) -> SpectralEmbedding;
    $mtd: "fit"(&Mat[float64] X) -> Result[SpectralEmbedding, ClusterManifoldError];
    $mtd: "fit_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$fn: "trustworthiness"(&Mat[float64] X, &Mat[float64] X_embedded, u32 n_neighbors <- 5u, str metric <- "euclidean") -> Result[float64, ClusterManifoldError];
$fn: "smacof"(&Mat[float64] dissimilarities, bool metric <- true, usize n_components <- 2u, Option[Mat[float64]] init <- None, u32 n_init <- 8u, u32 max_iter <- 300u,
    float64 eps <- 1e-3, Option[u64] random_state <- None, bool normalized_stress <- false) -> Result[(Mat[float64] pos, float64 stress, u32 n_iter), ClusterManifoldError];
$fn: "locally_linear_embedding"(&Mat[float64] X, u32 n_neighbors, usize n_components, float64 reg <- 1e-3, str method <- "standard")
    -> Result[(Mat[float64] y, float64 squared_error), ClusterManifoldError];
$fn: "spectral_embedding"(&Mat[float64] adjacency, usize n_components <- 8u, str eigen_solver <- "arpack", Option[u64] random_state <- None, bool norm_laplacian <- true, bool drop_first <- true)
    -> Result[Mat[float64], ClusterManifoldError];

$cls: "GaussianRandomProjection" {
    $field: Mat[float64] components_; $field: usize n_components_; $field: Option[Mat[float64]] inverse_components_;
    $mtd: "new"(str n_components <- "auto", float64 eps <- 0.1, bool compute_inverse_components <- false, Option[u64] random_state <- None) -> GaussianRandomProjection;
    $mtd: "fit"(&Mat[float64] X) -> Result[GaussianRandomProjection, ClusterManifoldError];
    $mtd: "fit_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"(&Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "SparseRandomProjection" {
    $field: SparseMat[float64] components_; $field: usize n_components_; $field: float64 density_; $field: Option[Mat[float64]] inverse_components_;
    $mtd: "new"(str n_components <- "auto", Option[float64] density <- None, float64 eps <- 0.1, bool dense_output <- false, bool compute_inverse_components <- false,
                Option[u64] random_state <- None) -> SparseRandomProjection;     # density None => 1/sqrt(n_features) (Li, Hastie, Church)
    $mtd: "fit"(&Mat[float64] X) -> Result[SparseRandomProjection, ClusterManifoldError];
    $mtd: "transform"(&Mat[float64] X) -> Result[SparseMat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"(&SparseMat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$fn: "johnson_lindenstrauss_min_dim"(usize n_samples, float64 eps <- 0.1) -> Result[usize, ClusterManifoldError];     # 4 ln(n) / (eps^2/2 - eps^3/3)
```

Notes: `TSNE` uses the Barnes-Hut quadtree/octree approximation (`angle` is the opening criterion `theta`, `method="exact"` is `O(n^2)` and the only method valid for `n_components > 3`), P matrix from a binary search on per-point bandwidths matching `perplexity` (neighbours: `3 * perplexity` nearest), early exaggeration for the first `250` iterations, momentum `0.5 -> 0.8`, `learning_rate="auto"` = `max(n / early_exaggeration / 4, 50)`. `perplexity` must be `< n_samples` (`ERR_CLM_INVALID_PARAM`). `Isomap` builds the kNN (or radius) graph (`$graph[ManifoldEdge]`), all-pairs shortest paths via Dijkstra from every node (`"D"`, `O(n^2 log n)` for sparse graphs) or Floyd-Warshall (`"FW"`, `O(n^3)`), then `KernelPCA` on `-0.5 * J D^2 J`; a disconnected graph is joined by the smallest inter-component edge with a `W_ML_ISOMAP_DISCONNECTED` diagnostic. `LocallyLinearEmbedding` solves per-point reconstruction weights with Tikhonov `reg`, then the bottom `n_components + 1` eigenvectors of `(I - W)^T (I - W)` (dropping the constant one); `"hessian"` requires `n_neighbors > n_components * (n_components + 3) / 2`, `"ltsa"` aligns local tangent spaces. `MDS` runs SMACOF stress majorization with `n_init` random starts keeping the lowest stress; `normalized_stress` is only valid for non-metric MDS (`metric=false`).

---

# 30. STATE MACHINE & `$export`

```vetra
$struct: $state_clu_init        { str algo_kind; }
$struct: $state_clu_graph_build { u64 nodes; u64 edges; }
$struct: $state_clu_iterating   { u32 iter; float64 inertia_or_elbo; }
$struct: $state_clu_converged   { usize n_clusters; }
$struct: $state_clu_failed      { str err_msg; ClusterManifoldError err_code; }

$stmac: ($name <- "ClusterManifoldFSM"; $model <- "finite-state-machines") {
    $states: [$struct:$state_clu_init, $struct:$state_clu_graph_build, $struct:$state_clu_iterating, $struct:$state_clu_converged, $struct:$state_clu_failed];
    $init: $struct:$state_clu_init;

    $transition: (from: $state_clu_init,        to: $state_clu_graph_build, on: clock,   if: needs_graph === true);
    $transition: (from: $state_clu_init,        to: $state_clu_iterating,   on: clock,   if: needs_graph === false);
    $transition: (from: $state_clu_graph_build, to: $state_clu_iterating,   on: clock,   if: graph_ready === true);
    $transition: (from: $state_clu_graph_build, to: $state_clu_failed,      on: clock,   if: graph_oom === true);
    $transition: (from: $state_clu_iterating,   to: $state_clu_converged,   on: clock,   if: converged === true);
    $transition: (from: $state_clu_iterating,   to: $state_clu_failed,      on: clock,   if: diverged === true);
    $transition: (from: $state_clu_failed,      to: $state_clu_init,        on: reset,   if: true);
    $transition: (from: $state_clu_converged,   to: $state_clu_init,        on: reset,   if: true);
}

$export: {
    ClusterManifoldError,
    DendrogramNode, CfTreeNode, CondensedTreeNode, AffinityEdge, ReachabilityEdge, ManifoldEdge,
    KMeans, MiniBatchKMeans, BisectingKMeans, AffinityPropagation, MeanShift,
    SpectralClustering, SpectralBiclustering, SpectralCoclustering, AgglomerativeClustering, FeatureAgglomeration,
    DBSCAN, HDBSCAN, OPTICS, Birch, ClusterFunctionalOps, GaussianMixture, BayesianGaussianMixture,
    EmpiricalCovariance, EllipticEnvelope, GraphicalLasso, GraphicalLassoCV, LedoitWolf, MinCovDet, OAS, ShrunkCovariance,
    empirical_covariance, shrunk_covariance, ledoit_wolf, ledoit_wolf_shrinkage, oas, graphical_lasso, graphical_lasso_path, log_likelihood, fast_mcd,
    PCA, IncrementalPCA, KernelPCA, SparsePCA, MiniBatchSparsePCA, TruncatedSVD,
    NMF, MiniBatchNMF, FastICA, FactorAnalysis, DictionaryLearning, MiniBatchDictionaryLearning, SparseCoder, LatentDirichletAllocation,
    non_negative_factorization, fastica, dict_learning, dict_learning_online, sparse_encode,
    TSNE, Isomap, LocallyLinearEmbedding, MDS, ClassicalMDS, SpectralEmbedding, trustworthiness, smacof, locally_linear_embedding, spectral_embedding,
    GaussianRandomProjection, SparseRandomProjection, johnson_lindenstrauss_min_dim,
    ClusterManifoldFSM, $state_clu_init, $state_clu_graph_build, $state_clu_iterating, $state_clu_converged, $state_clu_failed
};
```

Each `fit` drives the machine: `start` enters `$state_clu_init`; estimators that need an `n x n` graph (spectral, Isomap, LLE, OPTICS, HDBSCAN, AffinityPropagation) pass through `$state_clu_graph_build`; the iterating state carries the current inertia / ELBO / KL value and is what `fit_async` telemetry reports.

---

# 31. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 31.1 Cross-Language Parity Map

| Capability | C / C++ (mlpack / Armadillo) | Python (scikit-learn) | Rust (`linfa-clustering` / `linfa-reduction`) | Java (Smile / ELKI / Tribuo) | Vetra `$std::ml::cluster` / `decomposition` / `manifold` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Centroid & density clustering | `mlpack::KMeans`, `DBSCAN` | `KMeans`, `MiniBatchKMeans`, `BisectingKMeans`, `DBSCAN`, `HDBSCAN`, `OPTICS`, `Birch` | `KMeans`, `Dbscan`, `Optics` | `KMeans`, `DBSCAN`, `HDBSCAN` | `KMeans`, `MiniBatchKMeans`, `BisectingKMeans`, `DBSCAN`, `HDBSCAN`, `OPTICS`, `Birch` |
| Hierarchical & spectral | `mlpack::MeanShift` | `AgglomerativeClustering`, `FeatureAgglomeration`, `SpectralClustering`, `SpectralBiclustering` | custom | `HierarchicalClustering` | `AgglomerativeClustering` (`$tree`), `SpectralClustering` (`$graph`) |
| Mixture models | `mlpack::GMM`, `arma::gmm_full` | `GaussianMixture`, `BayesianGaussianMixture` | `GaussianMixtureModel` | `ExponentialFamilyMixture` | `GaussianMixture`, `BayesianGaussianMixture` |
| Covariance & precision | `arma::cov` | `EmpiricalCovariance`, `LedoitWolf`, `OAS`, `MinCovDet`, `GraphicalLasso(CV)`, `EllipticEnvelope` | custom | `Covariance` | the eight covariance classes + `ledoit_wolf`, `oas`, `graphical_lasso`, `fast_mcd` |
| Decomposition | `mlpack::PCA`, `NMF`, `arma::svds` | `PCA`, `IncrementalPCA`, `KernelPCA`, `TruncatedSVD`, `NMF`, `FastICA`, `FactorAnalysis`, `DictionaryLearning`, `LatentDirichletAllocation` | `Pca`, `Svd`, `Ica` | `PCA`, `ICA`, `NMF` | the same names, `$param`-free `Mat`-based estimators |
| Manifold & random proj | custom | `TSNE`, `Isomap`, `LocallyLinearEmbedding`, `MDS`, `SpectralEmbedding`, `Gaussian/SparseRandomProjection` | `TSne`, `Diffusion` | `TSNE`, `Isomap`, `MDS`, `LLE` | `TSNE`, `Isomap`, `LocallyLinearEmbedding`, `MDS`, `ClassicalMDS`, `SpectralEmbedding`, `*RandomProjection` |
| Not provided | n/a | `OPTICS` `cluster_method` callable metrics beyond `$std::algo::distance`; `sklearn.cluster.kmeans_plusplus` with sparse input | n/a | n/a | UMAP/PaCMAP/LargeVis (third-party packages, not in `$std::ml`); `sklearn.cluster` cluster-quality metrics live in [`std-machine-learning-library.md`](std-machine-learning-library.md) |

## 31.2 Contract Matrix

| Component | Fit Complexity | Transform / Predict Complexity | Ownership (`$tree` / `$graph`) | Thread-Safety | Execution class |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `KMeans` / `MiniBatchKMeans` | `O(n_init * iters * n k d)` | `O(m k d)` | Owns `cluster_centers_`, `labels_` | `partial_fit` mutating; `predict` concurrent-safe | fit `ASYNC`/`COMPUTE`; predict `COMPUTE` |
| `DBSCAN` / `HDBSCAN` | `O(n log n)` (spatial index) / `O(n^2)` brute | `fit_predict` only (transductive); `HDBSCAN.approximate_predict` `O(m log n)` | Owns `$graph[ReachabilityEdge]` / `$tree[CondensedTreeNode]` | `fit_predict` mutating | `ASYNC` (neighbour sweeps farmed) |
| `AgglomerativeClustering` | `O(n^2 log n)` (or `O(n^2)` Ward/NN-chain) | `fit_predict` only | Owns `$tree[DendrogramNode]` | `fit_predict` mutating | `COMPUTE` (yields) |
| `SpectralClustering` | `O(n^2)` affinity + eigsh `O(n k^2 * iters)` | `fit_predict` only | Owns `$graph[AffinityEdge]` | `fit_predict` mutating | `ASYNC` (affinity blocks) |
| `GaussianMixture` (EM) | `O(iters * n k d^2)` (full cov) | `O(m k d^2)` | Owns `weights_`, `means_`, `covariances_` | `predict_proba` / `bic` concurrent-safe | fit `ASYNC` over `n_init` |
| `PCA` / `TruncatedSVD` | `O(min(n d^2, d n^2))` or `O(n d k)` (randomized) | `O(m d k)` | Owns `components_`, `singular_values_` | `transform` / `inverse_transform` concurrent-safe | fit `ASYNC` for large GEMMs |
| `NMF` | `O(iters * n d k)` | `O(iters_t * m d k)` | Owns `components_` | `transform` concurrent-safe | fit `ASYNC` |
| `TSNE` (`barnes_hut`) | `O(max_iter * n log n)` | `fit_transform` only (no out-of-sample `transform`) | Owns `$graph[ManifoldEdge]` `attraction_graph_` | `fit_transform` mutating | `ASYNC` |
| `Isomap` / `LLE` / `SpectralEmbedding` | `O(n^2 log n)` / `O(n k^3 + n^2)` / `O(n^2)` | `O(m n)` per out-of-sample point | Own `$graph[ManifoldEdge]` | `transform` concurrent-safe | `ASYNC` |

## 31.3 Edge Cases & Numerical Stability

1. **Out-of-sample `transform` vs transductive `fit_predict`**: `DBSCAN`, `OPTICS`, `AgglomerativeClustering`, `SpectralClustering`, `TSNE`, `MDS`, and `SpectralEmbedding` are transductive and do not expose `transform` / `predict` on unseen points (`HDBSCAN` offers `approximate_predict`); use `Isomap`, `PCA`, `KMeans`, or `GaussianMixture` when out-of-sample projection is needed.
2. **`DBSCAN` / `HDBSCAN` noise label `-1`**: points not belonging to any dense cluster receive label `-1`; downstream metrics or indexing must handle `-1` explicitly (e.g. `bincount` needs `labels + 1`).
3. **`GaussianMixture` singular covariance**: when a component collapses onto a single point or collinear subspace, `reg_covar >= 1e-6` keeps Cholesky positive-definite; if it still fails, `ERR_CLM_SINGULAR_COVARIANCE` is raised with the offending component index.
4. **`NMF` non-negativity**: `NMF` and `MiniBatchNMF` strictly require `X >= 0`; negative values raise `ERR_CLM_NEGATIVE_INPUT`.
5. **`TruncatedSVD` vs `PCA`**: `TruncatedSVD` accepts `SparseMat[float64]` directly without centering (preserving sparsity), whereas `PCA` centers dense `Mat[float64]`.
6. **`johnson_lindenstrauss_min_dim`**: when `n_components: "auto"`, if `eps` is small relative to `ln(n_samples)`, the required dimension may exceed `X.cols()` and `ERR_CLM_JL_DIM_EXCEEDS_FEATURES` is raised (projection would not reduce dimension).
7. **k-means empty clusters and duplicate points**: with fewer distinct points than `n_clusters`, `ERR_CLM_TOO_FEW_SAMPLES` is raised only if `n_samples < n_clusters`; if `n_distinct < n_clusters`, a `W_ML_CONVERGENCE` diagnostic is emitted and surplus centers coincide.
8. **`ward` linkage with a non-euclidean `metric`**: rejected with `ERR_CLM_INVALID_PARAM`; `precomputed` metric needs a square, symmetric, zero-diagonal `Mat` (`ERR_CLM_PRECOMPUTED_SHAPE`).
9. **Random sign flips**: eigenvector sign is canonicalized (Section 27.5), so `transform` outputs are comparable across runs; ICA components additionally have arbitrary order/scale and are *not* canonicalized (documented in `FastICA`).
10. **Perplexity vs sample count (`TSNE`)**: `perplexity >= n_samples` is an error; `perplexity < 5` triggers a `W_ML_TSNE_PERPLEXITY` warning; `n_components` must be `<= 3` for `barnes_hut`.
11. **Mixed dtype**: `Mat[float32]` input is accepted by overloads; attributes keep `float32`, variances/likelihoods are `float64`.

## 31.4 Worked Example 1 - `PCA` + `KMeans` + `HDBSCAN` + `TSNE` & `trustworthiness`

```vetra
$import: { $std::ml; }

$fn: cluster_and_embed(&Mat[float64] X) -> Result[(Mat[float64], float64), ClusterManifoldError] {
    # 1. Dimensionality reduction via PCA (whiten=false)
    $var: PCA pca <- PCA::new(Some(10u), None, false, true, false, "auto", 0.0, None, 10u, "auto", Some(7u));
    $var: Mat[float64] X_10 <- pca.fit(&X)?.transform(&X)?;

    # 2. Density clustering with HDBSCAN ($tree condensed tree + $graph MST)
    $var: HDBSCAN hdb <- HDBSCAN::new(15u, None, 0.0, None, "euclidean", 1.0, "auto", 40u, "eom", false, false, None);
    $var: $arr[i64] labels <- hdb.fit_predict(&X_10)?;
    assert_eq(labels.len(), X.rows());

    # 3. 2D Barnes-Hut t-SNE embedding + neighborhood trustworthiness
    $var: TSNE tsne <- TSNE::new(2u, 30.0, 12.0, "auto", 500u, 300u, 1e-7, "euclidean", "pca", 0u, Some(7u), "barnes_hut", 0.5, None);
    $var: Mat[float64] emb <- tsne.fit_transform(&X_10)?;
    $var: float64 tw <- trustworthiness(&X_10, &emb, 5u, "euclidean")?;
    $ret Ok((emb, tw));
}
```

## 31.5 Worked Example 2 - Model selection for `GaussianMixture` (BIC), async restarts, then outlier envelope

> **PENDING CONVENTION (R2-E4-02)**: the `$async { ... }` block-expression form below is not defined in conventions (only `$async $fn`); proposed form shown.

```vetra
$import: { $std::ml; }

$fn: best_gmm(&Mat[float64] X, usize k_max) -> $handle[Result[GaussianMixture, ClusterManifoldError]] {
    $async {
        $var: GaussianMixture best <- GaussianMixture::new(1u, "full", 1e-3, 1e-6, 200u, 5u, "k-means++", None, None, None, Some(11u), false, 0u, 10u);
        $var: float64 best_bic <- 1e300;
        $for: k $in 1u..=k_max {
            $var: GaussianMixture g <- GaussianMixture::new(k, "full", 1e-3, 1e-6, 200u, 5u, "k-means++", None, None, None, Some(11u), false, 0u, 10u);
            $var: GaussianMixture fitted <- g.fit_async(&X).$await?;      # n_init=5 restarts run on the $worker_pool
            $var: float64 b <- fitted.bic(&X)?;
            $if: b < best_bic { best_bic <- b; best <- fitted; }
        }
        $ret Ok(best);
    }
}

$fn: flag_outliers(&Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError] {
    $var: MinCovDet mcd <- MinCovDet::new(true, false, None, Some(3u));
    mcd.fit(&X)?;
    $var: EllipticEnvelope env <- EllipticEnvelope::new(true, false, None, 0.05, Some(3u));
    $ret env.fit(&X)?.predict(&X);       # +1 inliers / -1 outliers
}
```

## 31.6 Worked Example 3 - Topic model on a sparse document-term matrix, then LSA-style `TruncatedSVD`

```vetra
$import: { $std::ml; }

$fn: topics_and_lsa(&SparseMat[float64] dtm) -> Result[(Mat[float64], Mat[float64]), ClusterManifoldError] {
    # LDA wants counts (non-negative); online variational Bayes with mini-batches
    $var: LatentDirichletAllocation lda <- LatentDirichletAllocation::new(20u, None, None, "online", 0.7, 10.0, 15u, 512u, 5u,
                                                                       1000000u, 0.1, 1e-3, 100u, None, 0u, Some(5u));
    $var: Mat[float64] doc_topics <- lda.fit(&dtm.to_dense())?.transform(&dtm.to_dense())?;
    $var: float64 perp <- lda.perplexity(&dtm.to_dense())?;
    assert_true(perp > 1.0);

    # TruncatedSVD keeps sparsity and never centers (LSA)
    $var: TruncatedSVD svd <- TruncatedSVD::new(100u, "randomized", 5u, 10u, "auto", Some(5u), 0.0);
    $var: Mat[float64] lsa <- svd.fit_transform(&dtm)?;
    $ret Ok((doc_topics, lsa));
}
```

## 31.7 Migration table (scikit-learn -> Vetra)

| scikit-learn | Vetra | Difference |
| :--- | :--- | :--- |
| `KMeans(n_clusters=8, n_init="auto").fit(X)` | `KMeans::new(8u, "k-means++", "auto", ..).fit(&X)?` | `Result` instead of exceptions; `fit` returns the estimator by value (chain with `?`) |
| `pca = PCA(0.95, svd_solver="full")` | `PCA::new(None, Some(0.95), false, ..)` with `svd_solver <- "full"` | variance-target is a separate parameter, not an overloaded `n_components` |
| `GaussianMixture(n_components=3).fit_predict(X)` | `GaussianMixture::new(3u, ..).fit_predict(&X)?` | same |
| `TSNE(init="pca", learning_rate="auto")` | `TSNE::new(.., "auto", .., "pca", ..)` | `random_state: Option[u64]`, never a global seed |
| `NMF(init="nndsvda", solver="mu", beta_loss="kullback-leibler")` | `NMF::new(.., "nndsvda", "mu", "kullback-leibler", ..)` | invalid combos give `ERR_CLM_INVALID_PARAM` at `new`/`fit` |
| `joblib` `n_jobs=-1` | `n_jobs <- None` | `None` = all granted `$worker_pool` lanes |
| `set_output(transform="pandas")` | `set_output(OutputFormat::PandasDataFrame)` | see `std-machine-learning-library.md` |
| `warnings.warn(ConvergenceWarning)` | `W_ML_CONVERGENCE` diagnostic | strict mode converts to `ERR_CLM_NOT_CONVERGED` |
| `sklearn.cluster.hdbscan` standalone `hdbscan` package | `HDBSCAN` | tree/graph attributes are `$tree`/`$graph` containers, not NumPy structured arrays |
| mlpack `KMeans<>::Cluster(data, k, assignments)` | `KMeans::fit_predict` | owns centers; no output parameters |
| Smile `PCA.fit(data)` | `PCA::fit` | `Mat[float64]` row-major |

## 31.8 Performance, Platform & Test Guidance

- **Spatial & Spectral Acceleration**: `HDBSCAN` and `OPTICS` build `$graph[ReachabilityEdge]` MSTs and `$tree[CondensedTreeNode]` hierarchies over `$vmem`; `PCA` and `TruncatedSVD` use randomized SVD for `n_components << min(n, d)`. Dense `n x n` intermediates (spectral/MDS/Isomap/AffinityPropagation) are tiled in `$tier2_dram` blocks of `2^14` rows and spilled to `$tier5_storage` via `$vmem` demotion when the working set exceeds the budget; above the hard budget `ERR_CLM_MEMORY_BUDGET` is returned instead of thrashing. Distance blocks and GEMMs run on x86-64 (AVX2/AVX-512, AMX BF16 only for `float32` low-precision mode) and ARM64 (NEON/SVE2) kernels, and on GPU/TPU through the `$tier1_vram` staging path.
- **Testing**:

```vetra
$test: "kmeans_recovers_blobs" {
    $var: (Mat[float64], $arr[i64]) data <- SklearnDatasets::make_blobs(600u, 3u, 2u, 0.5, Some(1u));
    $var: $arr[i64] labels <- KMeans::new(3u, "k-means++", "auto", 300u, 1e-4, 0u, Some(1u), true, "lloyd").fit_predict(&data.0)?;
    assert_true(adjusted_rand_score(&data.1, &labels) > 0.9);
}

$test: "pca_components_orthonormal" {
    $var: PCA p <- PCA::new(Some(5u), None, false, true, false, "full", 0.0, None, 10u, "auto", Some(2u));
    p.fit(&x20)?;
    $var: Mat[float64] g <- p.components_.matmul(&p.components_.transpose());
    assert_true(g.frobenius_dist(&Mat::identity(5u)) < 1e-10);
}

$bench: "tsne_barnes_hut_vs_isomap" { $sizes: [1000u, 4000u, 10000u]; $metric: "wall_ms"; }
```

  - **Cluster recovery**: `KMeans` and `GaussianMixture` reach `adjusted_rand_score > 0.9` on `make_blobs`; `HDBSCAN` and `DBSCAN` separate `make_moons`; `SpectralClustering(affinity="nearest_neighbors")` separates `make_circles`.
  - **Orthogonality & reconstruction**: `PCA::components_` rows orthonormal (`C @ C^T ~ I`); `NMF` reconstruction error decreases monotonically for `solver="mu"`; `IncrementalPCA` over batches matches `PCA` to `1e-8` on the full data; `TruncatedSVD` singular values match a dense SVD to `1e-6` with `n_iter=7`.
  - **Determinism**: same `random_state` and different `n_jobs` give bit-identical `labels_`/`components_` (Section 27.5).
  - **Fault injection**: NaN row => `ERR_CLM_NAN_INPUT`; negative entry in NMF input => `ERR_CLM_NEGATIVE_INPUT`; dropped `$handle` mid-fit => estimator remains unfitted (`ERR_CLM_NOT_FITTED` on `predict`).
  - **Benchmarks**: measure `TSNE(method="barnes_hut")` vs `Isomap` runtime on `n = 10^3..10^4` samples; `KMeans` `lloyd` vs `elkan` for `k in {8, 64, 512}`; `PCA` `full` vs `randomized`; report peak `$vmem` per tier.
- **Cross-links**: [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-machine-learning-library.md`](std-machine-learning-library.md) (kNN graphs), [`std-algorithms-library.md`](../core/std-algorithms-library.md), [`std-data-structures-library.md`](../core/std-data-structures-library.md), [`std-linalg-decompositions-solvers-library.md`](../math/std-linalg-decompositions-solvers-library.md).

> **Convention (`ERR-RANGE`)**: `ClusterManifoldError` carries `@error_band("E9570..E9599")`; variants are `ERR_CLM_*` numbered sequentially from the band start (`E9570`). Shared "not fitted" semantics are mirrored by `MlError::NotFittedError` (`E9600`). Band grammar and registry: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

---

# 32. ML PACKAGE MEMBER: PIPELINES, COLUMN TRANSFORMER, CROSS-VALIDATION, METRICS, CALIBRATION, INSPECTION & DATASETS ($std::ml::pipeline, compose, model_selection, metrics, calibration, inspection, frozen, datasets)

- **NOTE**: Member #6 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-machine-learning-library.md`](std-machine-learning-library.md), `$default` scope). Coordinates leak-free estimator pipelines via [`SklearnDataFrameBridge`](../db/std-dataframe-library.md), all 15 CV splitters & parallel hyperparameter searches via `$pl`, complete metrics backed by [`ClusteringEvalMetrics`](../math/std-advanced-math-library.md) & [`PairwiseKernelOps`](../math/std-advanced-math-library.md), calibration, model inspection, and datasets.
- **NOTE (execution & errors)**: metrics/splitters/generators are `COMPUTE`; every `fit`/search/CV/permutation and every `fetch_*` is `ASYNC` (`fit_async` twin returning `$handle[Result[...]]`); no `SYNC-GATE`. New errors: `MlEvalError` (`@error_band("E9660..E9669")`, Section 36.4); estimator/parameter faults stay `MlError`. Contents: 1-3 original API; 4 execution/errors/conventions; 5 pipelines complete; 6 model selection complete; 7 metrics catalog; 8 calibration/inspection; 9 datasets; 10 addendum.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 33. PIPELINES, COMPOSITE TRANSFORMERS & FROZEN ESTIMATORS (`$std::ml::pipeline`, `compose`, `frozen`)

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

# 34. MODEL SELECTION, ALL 15 CV SPLITTERS & HYPERPARAMETER SEARCH (`$std::ml::model_selection`)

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

# 35. METRICS, CALIBRATION, INSPECTION & DATASETS (`$std::ml::metrics`, `calibration`, `inspection`, `datasets`)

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

# 36. EXECUTION MODEL, ERRORS (`MlEvalError`, `E9660..E9669`) & CONVENTIONS COMMON TO ALL SECTIONS

## 36.1 Execution classes

| API group | Class | Rationale |
| :--- | :--- | :--- |
| Metrics, scorers, pairwise ops, `train_test_split`, splitters' `split`, `ParameterGrid`/`ParameterSampler` iteration, `calibration_curve` | `COMPUTE` (in-lane, no scheduling point); inputs `>= 2^20` rows chunk across `$worker_pool` and are exposed through `*_async` twins | pure functions over borrowed buffers |
| `Pipeline::fit`, `ColumnTransformer::fit`, every `*SearchCV::fit`, `cross_val_*`, `learning_curve`, `validation_curve`, `permutation_importance`, `permutation_test_score` | `ASYNC`: the printed signature is the `$await`-ed twin; `fit_async(...) -> $handle[Result[Self, MlError]]` completes through `$intr_cycle`, yields to the `$tc` between `(candidate, fold)` tasks and is cancellable | long-running, fan-out on `$pl` `$p1` lanes |
| `SklearnDatasets::fetch_*`, `load_files`, `load_svmlight_file`, `fetch_openml` | `ASYNC` (network/file completions via `$intr`) | I/O |
| `SklearnDatasets::load_*`, `make_*` | `COMPUTE` (bundled data are read-only `$tier2_dram` mappings; generators are deterministic given `random_state`) | |

No function in this document is a `SYNC-GATE`.

## 36.2 `random_state` and determinism

`random_state: Option[u64]` seeds a **Philox4x32-10 counter stream** (`$std::random`), one independent substream per `(task_id)`; `None` draws a seed from the entropy source and **records it** in the returned object (`random_state_used_`) so any run is replayable. Results are therefore independent of the number of workers (task `k` always uses substream `k`). Streams are **not** bit-compatible with NumPy's `RandomState`/`Generator` (documented difference; cross-library golden tests compare statistics, not bytes). Splitter output order is deterministic for a fixed `random_state` and input length.

## 36.3 `sample_weight`, `zero_division`, `labels` conventions (metrics)

- Every metric taking `y_true` and `y_pred`/`y_score` also takes `Option[&$arr[f64]] sample_weight <- None` (length must equal `y_true.len()`, entries `>= 0`, not all zero), and averaged classification metrics take `str average` in `{"binary", "micro", "macro", "weighted", "samples", "none"}`, `Option[&$arr[i64]] labels <- None`, `Option[i64] pos_label <- Some(1)` and `ZeroDivision zero_division <- ZeroDivision::Warn`.
- `$enum: ZeroDivision : u8 { Zero = 0, One = 1, Nan = 2, Warn = 3 }` (`Warn` = value `0.0` and a `UndefinedMetricWarning` in the result's diagnostics list, as scikit-learn).
- Length mismatch -> `ERR_MLEVAL_INCONSISTENT_LENGTH`; empty input -> `ERR_MLEVAL_EMPTY_INPUT`; NaN/inf in `y_pred` -> `MlError::NaNOrInfInputError` (`E9600` family of `std-machine-learning-library.md`).

## 36.4 `MlEvalError`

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

> **Registry note (was R2-E3-03)**: the ML/DL runtime block `E9600..E9699` is full; the ensemble/unsupervised/preprocessing ML members use the overflow slices `E9510..E9599` (`DispError`, `PreprocError`, `ClusterManifoldError`) registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 40.12.

---

# 37. PIPELINES & COMPOSITE TRANSFORMERS: COMPLETE CONTRACT (`$std::ml::pipeline`, `compose`)

## 37.1 Additional `Pipeline` surface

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
| `set_output(OutputFormat fmt)` | always | `DefaultArray`/`PandasDataFrame`/`PolarsOrArrow` propagated to every transformer (`OutputFormat` from `std-machine-learning-library.md`) |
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

## 37.2 `ColumnTransformer` completion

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

## 37.3 Worked example: mixed-type pipeline with column selectors, caching and set_output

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

# 38. MODEL SELECTION: COMPLETE CONTRACT (`$std::ml::model_selection`)

## 38.1 `check_cv`, scorers and multi-metric evaluation

```vetra
$fn:"check_cv"(CvSpec cv, Option[&$arr[i64]] y <- None, bool classifier <- false) -> Result[Box[BaseCrossValidator], MlEvalError];

$enum: CvSpec { Folds(u32), Splitter(Box[BaseCrossValidator]), Indices($list[($arr[usize], $arr[usize])]) }   # None => Folds(5)
```

`check_cv` rule (scikit-learn): `Folds(k)` with `classifier = true` and `y` binary/multiclass gives `StratifiedKFold(k)`, otherwise `KFold(k)`; an iterable of index pairs is wrapped as `PredefinedSplit`-like; `n_splits < 2` -> `ERR_MLEVAL_INVALID_SPLIT`.

Searches and `cross_validate` accept `scoring` as one of: a registry **name** (Section 39.7), a `$list[str]` of names, a `$dict[str, Scorer]` (multi-metric), or a callable `Fn[float64(&BaseEstimator, &Mat[float64], &$arr[float64])]`.

## 38.2 Search options and result schema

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

Constructors taking the option structs (the short `new(...)` forms of Section 34 remain and use `SearchOptions{}` defaults):

```vetra
$mtd:"new_with"[E: BaseEstimator, CV: BaseCrossValidator](E estimator, $dict[String, $list[Any]] param_grid, CV cv, SearchOptions opts) -> GridSearchCV;                 # GridSearchCV
$mtd:"new_with"[E: BaseEstimator, CV: BaseCrossValidator](E estimator, $dict[String, SearchSpace] param_distributions, usize n_iter, CV cv, SearchOptions opts) -> RandomizedSearchCV;  # RandomizedSearchCV
$mtd:"new_with"[E: BaseEstimator](E estimator, $dict[String, $list[Any]] param_grid, HalvingOptions h, CvSpec cv, SearchOptions opts) -> HalvingGridSearchCV;
$mtd:"best_params_"() -> &$dict[String, Any];   $mtd:"best_score_"() -> float64;   $mtd:"best_index_"() -> usize;
$mtd:"cv_results_"() -> CvResults;              $mtd:"best_estimator_"() -> &BaseEstimator;
```

`HalvingGridSearchCV`/`HalvingRandomSearchCV` take `HalvingOptions`; rung `i` evaluates the surviving `ceil(n_candidates / factor^i)` candidates with `min_resources * factor^i` resources, bracket data is recorded in `$tree[CandidateBracketNode]`; every rung's candidate fits run in parallel on `$pl`.

## 38.3 Extended search/CV methods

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

## 38.4 Splitter contracts (all 15 + 2 helpers)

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

## 38.5 Worked example: group-aware, time-aware evaluation with multi-metric search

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

# 39. METRICS: COMPLETE CATALOG (`$std::ml::metrics`)

All functions live on `MlMetrics` (static, pure `COMPUTE`) with the conventions of Section 36.3. The table adds every public scikit-learn metric not already in Section 35; items already present are not repeated.

## 39.1 Classification and ranking additions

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

## 39.2 Regression additions

`root_mean_squared_log_error`, `mean_gamma_deviance`, `d2_absolute_error_score`, `d2_pinball_score(alpha)`, `d2_tweedie_score(power)`; every regression metric takes `multioutput in {"raw_values","uniform_average","variance_weighted"} | weights` and `sample_weight`. Domain rules: `mean_squared_log_error`/`root_*` require `y >= -1` (else `ERR_MLEVAL_UNDEFINED_METRIC`), Poisson deviance requires `y_pred > 0` and `y_true >= 0`, gamma deviance `y > 0`, Tweedie power in `{0}` normal, `(0,1)` invalid, `1` Poisson, `(1,2)` compound, `2` gamma, `>2` inverse-Gaussian-like. `r2_score` with constant `y_true`: `1.0` if prediction exact else `0.0` (scikit-learn `force_finite = true`), `Nan` when `force_finite = false`. `mean_absolute_percentage_error` uses `max(|y|, eps)` in the denominator, `eps = f64::EPSILON`.

## 39.3 Clustering metrics (external and internal)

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

## 39.4 Pairwise distances, kernels and scorers' helpers

| Group | Functions |
| :--- | :--- |
| distances | `euclidean_distances(squared, X_norm_squared)`, `nan_euclidean_distances(missing_values)`, `manhattan_distances`, `cosine_distances`, `haversine_distances`, `paired_distances`, `paired_euclidean_distances`, `paired_manhattan_distances`, `paired_cosine_distances`, `pairwise_distances_argmin`, `pairwise_distances_argmin_min`, `pairwise_distances_chunked(reduce_func, working_memory)`, `distance_metrics() -> $list[str]` |
| kernels | `linear_kernel`, `polynomial_kernel(degree, gamma, coef0)`, `sigmoid_kernel`, `rbf_kernel(gamma <- 1/n_features)`, `laplacian_kernel`, `cosine_similarity`, `additive_chi2_kernel`, `chi2_kernel(gamma)`, `kernel_metrics() -> $list[str]` |

Numerics: `euclidean_distances` uses the `|x|^2 - 2 x.y + |y|^2` expansion in `float64` accumulation (`float32` inputs upcast per chunk) with `max(0, .)` clamp and an exact `0` diagonal when `Y` is `None`; the chunked form bounds peak memory to `working_memory_mib` (`SklearnGlobalConfig`, default 1024 MiB).

## 39.5 Metric-curve displays and plotting contract

`*Display::from_estimator`, `from_predictions` (`from_predictions(&y_true, &y_pred, ...)` added to every display of Section 35) return a **data object** (curve arrays, labels, AUC) and render through `plot(&mut Canvas)` using [`$std::graphics::raster`](../graphics-flow/std-graphics-library.md) or export JSON for [`$std::devtools::gui`](../devtools/base/std-devtools-gui-library.md); no display calls a plotting library implicitly. `ConfusionMatrixDisplay` exposes `values_format`, `normalize`, `include_values`, `xticks_rotation` as plain fields.

## 39.6 Averaging semantics (reference)

| `average` | Definition (per-metric scalar `m_c` for class `c`, support `s_c`) |
| :--- | :--- |
| `binary` | `m_{pos_label}` only (requires exactly two label values unless `labels` set) |
| `micro` | metric of pooled TP/FP/FN over classes |
| `macro` | `mean_c m_c` (unweighted) |
| `weighted` | `sum_c s_c m_c / sum_c s_c` |
| `samples` | mean over samples of the per-sample metric (multilabel only) |
| `none` | the vector `[m_c]` in `labels` order |

## 39.7 Scorer registry (`get_scorer`, `get_scorer_names`, `check_scoring`)

`get_scorer_names() -> $list[str]` returns, sorted: `accuracy`, `adjusted_mutual_info_score`, `adjusted_rand_score`, `average_precision`, `balanced_accuracy`, `completeness_score`, `d2_absolute_error_score`, `explained_variance`, `f1`, `f1_macro`, `f1_micro`, `f1_samples`, `f1_weighted`, `fowlkes_mallows_score`, `homogeneity_score`, `jaccard`(+`_macro/_micro/_samples/_weighted`), `matthews_corrcoef`, `max_error`, `mutual_info_score`, `neg_brier_score`, `neg_log_loss`, `neg_mean_absolute_error`, `neg_mean_absolute_percentage_error`, `neg_mean_gamma_deviance`, `neg_mean_poisson_deviance`, `neg_mean_squared_error`, `neg_mean_squared_log_error`, `neg_median_absolute_error`, `neg_negative_likelihood_ratio`, `neg_root_mean_squared_error`, `neg_root_mean_squared_log_error`, `normalized_mutual_info_score`, `positive_likelihood_ratio`, `precision`(+suffixes), `r2`, `rand_score`, `recall`(+suffixes), `roc_auc`, `roc_auc_ovo`, `roc_auc_ovo_weighted`, `roc_auc_ovr`, `roc_auc_ovr_weighted`, `top_k_accuracy`, `v_measure_score`. Loss-type scorers are **negated** (`neg_*`) so that "greater is better" holds uniformly. Unknown names -> `ERR_MLEVAL_UNKNOWN_SCORER` with a nearest-name suggestion (edit distance <= 2).

`Scorer` is `$struct: Scorer { Fn[float64(&$arr[float64], &$arr[float64])] func; bool greater_is_better; str response_method; $dict[str, Any] kwargs; }`; `response_method in {"predict", "predict_proba", "decision_function", "predict_log_proba"}` selects which estimator output is passed (list form tries each in order).

---

# 40. CALIBRATION, INSPECTION & THRESHOLDING COMPLETION

- `CalibratedClassifierCV::new_with(estimator, method in {"sigmoid","isotonic","temperature"}, cv, ensemble: bool <- true, n_jobs)`: `sigmoid` = Platt scaling fitted by Newton on `(a, b)` with the Platt target smoothing `(N+ + 1)/(N+ + 2)`; `isotonic` = PAV (`O(n)` after sort, monotone non-decreasing, clipped to `[0,1]` outside the training range); `temperature` = one scalar `T > 0` minimizing NLL by bracketed Brent search on `log T`. `ensemble = true` averages per-fold calibrated probabilities, `false` fits one calibrator on cross-validated predictions and refits the base estimator on all data. A `FrozenEstimator` base requires `cv <- "prefit"`-equivalent (`FrozenEstimator` wrapper, no refit).
- `calibration_curve(.., strategy in {"uniform","quantile"}, pos_label)`; empty bins are dropped (output length `<= n_bins`).
- `permutation_importance(estimator, X, y, scoring, n_repeats, n_jobs, random_state, sample_weight, max_samples <- 1.0)` returns `PermutationImportance { Mat[float64] importances; $arr[float64] importances_mean; $arr[float64] importances_std; }`; each feature column is permuted with substream `(feature, repeat)` so results do not depend on worker count.
- `partial_dependence(estimator, X, features, kind in {"average","individual","both"}, grid_resolution, percentiles <- (0.05, 0.95), method in {"auto","recursion","brute"}, categorical_features, response_method)` returns `PartialDependence { $list[$arr[float64]] grid_values; Tensor average; Option[Tensor] individual; }`; `recursion` is used for tree ensembles (exact, no data re-prediction) and `brute` otherwise; two-way PDP produces a 2-D grid. ICE curves are `kind = "individual"`.
- `DecisionBoundaryDisplay::from_estimator(.., response_method, plot_method)` evaluates a mesh through `predict`/`predict_proba`/`decision_function`.
- `TunedThresholdClassifierCV::new_with(estimator, scoring, response_method in {"auto","predict_proba","decision_function"}, thresholds: ThresholdGrid, cv <- Folds(5), refit: bool <- true, store_cv_results, random_state)` where `ThresholdGrid { Count(usize) | Values($arr[float64]) }`; `FixedThresholdClassifier` stores `pos_label`, `threshold`, `response_method`. Both expose `predict`, `predict_proba`, `decision_function`, `best_threshold_()`, `best_score_()`.

---

# 41. DATASETS COMPLETION (`$std::ml::datasets`)

| Function | Signature (abbreviated) | Notes |
| :--- | :--- | :--- |
| `load_*(return_X_y, as_frame)` | every `load_*` and `fetch_*` returns `Bunch` (`data`, `target`, `feature_names`, `target_names`, `DESCR`, `frame` when `as_frame`) or the `(X, y)` pair when `return_X_y <- true` | `Bunch` is an immutable `$dict[str, Any]` view |
| `load_files(container_path, categories, shuffle, encoding, random_state)` | directory-per-class text corpus | files read as UTF-8 (`encoding` configurable), `decode_error` policy `strict`/`ignore`/`replace` |
| `load_sample_image(name)`, `load_sample_images()` | the two bundled JPEG samples (`china.jpg`, `flower.jpg`) as `Tensor[u8; H, W, 3]` | decode via [`std-file-media-formats-library.md`](../file/std-file-media-formats-library.md) |
| `load_svmlight_files(&$list[str] files, n_features)` | multiple files with a shared feature space | |
| `make_gaussian_quantiles(mean, cov, n_samples, n_features, n_classes)` | classes = concentric Gaussian quantile shells | |
| `make_hastie_10_2(n_samples)` | binary, 10 features, `y = 1 if sum(x^2) > 9.34` | |
| `make_sparse_uncorrelated(n_samples, n_features)` | `y = x0 + 2 x1 - 2 x2 - 1.5 x3` | |
| `make_classification` extended | `n_redundant`, `n_repeated`, `n_clusters_per_class`, `weights`, `flip_y`, `class_sep`, `hypercube`, `shift`, `scale`, `shuffle` | deterministic under `random_state` (Section 36.2) |
| `make_regression` extended | `n_targets`, `bias`, `effective_rank`, `tail_strength`, `shuffle`, `coef: bool` | returns coefficients when `coef` |
| `make_blobs` extended | `centers: usize | Mat`, `cluster_std: float | $arr`, `center_box`, `shuffle` | |
| `make_multilabel_classification` extended | `n_labels`, `length`, `allow_unlabeled`, `sparse`, `return_indicator` | |

**Fetch/caching contract** (all `fetch_*`): data home resolves `get_data_home()` (`$std::fs` cache directory, override by `data_home` argument); each download is checked against a **pinned SHA-256** in the dataset registry; a mismatch, missing cache with `offline <- true`, or an unknown OpenML id fails with `ERR_MLEVAL_DATASET_UNAVAILABLE`; partial downloads are written to `<name>.part` and renamed atomically; the transport is `$std::http` with TLS verification (no plaintext fallback). `fetch_openml(name_or_id, version, as_frame, parser in {"auto","pandas","liac-arff"}, cache, n_retries, delay)` parses ARFF with the closed-grammar parser of [`std-file-text-markdown-library.md`](../file/std-file-text-markdown-library.md) and never evaluates content.

---

# 42. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 42.1 Cross-Language Parity Map

| Capability | C / C++ (mlpack / Shark) | Python (scikit-learn) | Rust (`linfa` / `smartcore`) | Java (Weka / Tribuo) | Vetra `$std::ml::pipeline` / `model_selection` / `metrics` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Composite pipelines | custom | `Pipeline`, `ColumnTransformer`, `FeatureUnion` | `linfa::Pipeline` | `Pipeline` (Spark/Tribuo) | `Pipeline`, `ColumnTransformer`, `FeatureUnion`, `FrozenEstimator` |
| CV splitters & search | `KFold` | `KFold`, `StratifiedKFold`, `GridSearchCV`, `HalvingGridSearchCV` | `KFold` | `CrossValidation` | All 15 `BaseCrossValidator` splitters, `GridSearchCV`, `Halving*SearchCV` |
| Classification & regression metrics | `Accuracy`, `MSE` | `sklearn.metrics.*` | `ConfusionMatrix` | `Evaluation` | `MlMetrics` (classification, ranking, regression, deviance) |
| Calibration & inspection | Platt scaling | `CalibratedClassifierCV`, `permutation_importance` | custom | `Calibrator` | `CalibratedClassifierCV`, `InspectionOps` |
| Synthetic & benchmark datasets | `data::Load` | `sklearn.datasets.*` | `linfa-datasets` | `DatasetFactory` | `SklearnDatasets` (`load_*`, `fetch_*`, `make_*`) |

## 42.2 Contract Matrix

| Component | Complexity | Ownership & State | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `Pipeline::fit` / `predict` | Sum of step complexities | Owns `step_dag_` (`$graph[PipelineStepNode]`) | `fit` mutates the estimator; `predict`/`transform` concurrent-safe | `MlError` (`E9600` if unfitted) |
| `ColumnTransformer::transform` | `O(sum(transformer_cost))` | Routes column slices via `route_dag_` | Concurrent-safe after `fit` | `MlError::DimensionMismatchError` (missing column) |
| `GridSearchCV::fit` | `O(\|grid\| · n_splits · fit_cost)` | Clones unfitted estimator per `(candidate, fold)` via `$pl` | Parallel across folds/candidates on `$tc`; mutating at root | `MlEvalError::ERR_MLEVAL_ALL_FITS_FAILED`, `ERR_MLEVAL_INVALID_PARAM_GRID` |
| `HalvingGridSearchCV::fit` | `O(log_factor(N) · fit_cost)` | Tracks brackets in `$tree[CandidateBracketNode]` | Parallel within each resource rung | `MlEvalError` |
| `MlMetrics::roc_auc_score` | `O(n log n)` | Pure; allocates sorted score buffer | Thread-safe | `MlEvalError::ERR_MLEVAL_UNDEFINED_METRIC` (single-class `y_true`) |
| `InspectionOps::permutation_importance` | `O(n_repeats · d · predict_cost)` | Pure over `&estimator` | Parallel across features/repeats | `MlError` |

## 42.3 Edge Cases & Leakage Invariants

1. **Leak-free preprocessing in CV**: always wrap `StandardScaler` / `SimpleImputer` / `TargetEncoder` inside `Pipeline` before passing to `cross_val_score` or `GridSearchCV`; fitting a scaler on full `X` before splitting leaks test statistics.
2. **`TimeSeriesSplit` ordering**: never set `shuffle: true` with temporal data; `gap > 0` skips `gap` samples between train end and test start to prevent autocorrelation leakage.
3. **`StratifiedKFold` minimum class count**: `n_splits` cannot exceed the smallest class count in `y`; otherwise construction/split fails with `ERR_MLEVAL_INVALID_SPLIT`.
4. **`roc_auc_score` on single-class fold**: if a CV fold contains only one class in `y_true`, `roc_auc_score` is undefined and fails with `ERR_MLEVAL_UNDEFINED_METRIC`; use `StratifiedKFold` for imbalanced binary targets.
5. **`FrozenEstimator` & `FreezePipelineForPpl`**: wrapping a fitted `Pipeline` in `FreezePipelineForPpl::freeze` coerces it to `$static` with `"ml::"` lane prefix so `$ppl` hybrid DL+ML models never accidentally mutate or differentiate through classical steps.

## 42.4 Worked Example — Leak-Free `Pipeline` + `StratifiedKFold` + `GridSearchCV` + `MlMetrics`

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

## 42.5 Performance, Platform & Test Guidance

- **Parallel CV Dispatch**: `GridSearchCV`, `RandomizedSearchCV`, and `cross_validate` dispatch independent `(fold, candidate)` fits across `$tc` `$p1` worker lanes using `clone_unfitted()`.
- **Testing & Benchmarks**:
  - **Stratification & group disjointness**: assert train/test index intersections are empty for all 15 splitters, and group IDs never cross folds in `GroupKFold`/`StratifiedGroupKFold`.
  - **Metric edge cases**: test `precision_score`/`f1_score` with zero positive predictions, `log_loss` with extreme probabilities `[0.0, 1.0]` clipping, and `roc_auc_score` vs `average_precision_score`.
  - **Benchmarks**: measure `GridSearchCV` speedup from 1 to $N$ `$tc` workers and `ColumnTransformer` throughput on mixed numeric+categorical `DataFrame`s.
## 42.6 Parity extensions, tests and "Not provided"

| Capability | Python (scikit-learn / torchmetrics / HF `evaluate`) | Java (Weka/Tribuo/Smile) | Rust (linfa/smartcore) | Vetra |
| :--- | :--- | :--- | :--- | :--- |
| Multi-metric search with refit policy | `GridSearchCV(scoring={..}, refit=)` | `Evaluator` | n/a | `SearchOptions.refit`, `CvResults` (Section 38.2) |
| Clustering/ranking/pairwise metrics | `sklearn.metrics.cluster`, `ndcg_score` | `ClusteringEvaluator` | partial | Section 39.1-7.4 |
| Distribution-based search | `scipy.stats` distributions | n/a | n/a | `SearchSpace` |
| Metadata routing | `set_fit_request` | n/a | n/a | PENDING R2-E3-04 (`step__param` dict) |
| Scorer registry | `get_scorer_names` | n/a | n/a | Section 39.7 |

**Not provided**: scikit-learn `sklearn.utils.*` helpers (owned by `std-machine-learning-library.md`), `joblib` memory/parallel backends (replaced by `$pl` + `memory` option), pickle-based persistence of searches (use `save_vml`, [`std-deep-learning-library.md`](std-deep-learning-library.md)), torchmetrics object-detection mAP/IoU, BLEU/ROUGE/FID/PSNR/SSIM (domain metrics live in [`std-deep-learning-library.md`](std-deep-learning-library.md)), `matplotlib` figure objects (Section 39.5), `load_boston` (removed upstream for ethics; N-A), `fetch_mldata` (defunct), `fetch_california_housing` network mirror aside.

```vetra
$test: "metrics_roc_auc_single_class_is_typed_error" {
    $match: MlMetrics::roc_auc_score(&[1I64, 1I64, 1I64], &Mat[float64]::from_col([0.2, 0.5, 0.9]), "raise") {
        Err(e) => assert_eq(e, MlEvalError::ERR_MLEVAL_UNDEFINED_METRIC),
        Ok(_)  => $fail("single-class roc_auc must fail"),
    }
}

$test: "metrics_f1_zero_division_policy" {
    # no positive predictions: precision undefined -> zero_division decides
    assert_eq(MlMetrics::precision_score_with(&[1I64, 0I64], &[0I64, 0I64], "binary", ZeroDivision::One), 1.0);
    assert_eq(MlMetrics::precision_score_with(&[1I64, 0I64], &[0I64, 0I64], "binary", ZeroDivision::Zero), 0.0);
}

$test: "splitters_time_series_no_leakage" {
    $var: TimeSeriesSplit cv <- TimeSeriesSplit::new(4u, None, 2u);
    $for (tr, te) in cv.split(&x100, None, None)? { assert_true(tr.max() + 2usize < te.min()); }
}

$bench: "grid_search_cv_12_candidates_5_folds"(iterations: 5, warmup: 1) {
    black_box(GridSearchCV::new_with(pipe.clone(), grid.clone(), StratifiedKFold::new(5u, true, Some(1u64)), SearchOptions{}).fit(&x_tr, &y_tr, None));
}
```

- **Cross-links**: [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-machine-learning-library.md`](std-machine-learning-library.md), [`std-machine-learning-library.md`](std-machine-learning-library.md).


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
