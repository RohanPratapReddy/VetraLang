# STANDARD MACHINE LEARNING PACKAGE SPECIFICATION ($std::ml / $std::sklearn / pkg: std-ml)

- **NOTE**: This specification defines the **`std-ml` (`$std::ml`, aliased as `$std::sklearn`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.ml" get .` or `at $env:$path::$default <- "std.sklearn" get .`).
- **NOTE**: **`std-ml`** is structured as a modular **6-file Standard Library Package Collection** providing complete **Python `scikit-learn` (`sklearn`)** class and functional parity across **Base Estimator Traits & Utils**, **Preprocessing, Imputation, Feature Extraction & Selection**, **Linear Models, GLMs, Isotonic, SVM, Kernel Approximation, Neighbors, Naive Bayes, Discriminant Analysis, Gaussian Processes & Cross-Decomposition**, **Decision Trees, Random Forests, Gradient/Histogram Boosting, Stacking/Voting Ensembles, Multi-Class/Multi-Output, Semi-Supervised, Dummy & MLP/RBM Models**, **Clustering, Biclustering, Gaussian Mixtures, Covariance Estimators, Decomposition/Matrix Factorization, Manifold Learning & Random Projections**, and **Pipelines, `ColumnTransformer`, Cross-Validation Splitters/Search, Metrics, Calibration, Model Inspection & Synthetic/Built-In Datasets**—powered natively by [`$std::linalg`](../math/std-matrix-tensor-library.md), [`$std::advmath`](../math/std-advanced-math-library.md), [`$std::dataframe`](../db/std-dataframe-library.md), [`$std::algo`](../core/std-algo-library.md), [`$std::routines`](../core/std-routines-library.md), and [`$std::flowchart`](../core/std-flowchart-library.md). For Vetra-native model serialization (`.vml`, `.vts`, `.vtm`, `.vpl`, `.vckpt`), see [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md).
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
|  [std-ml-library.md]                     Umbrella $pkg: "std-ml", BaseEstimator/Mixins, $stmac FSM, $pl  |
|   ├── std-ml-preprocessing-features-library.md  ::preprocessing, ::impute, ::feature_extraction, ::sel   |
|   ├── std-ml-linear-svm-neighbors-library.md    ::linear_model, ::svm, ::neighbors, ::nb, ::lda, ::gp    |
|   ├── std-ml-trees-ensembles-library.md         ::tree, ::ensemble, ::multiclass, ::semi_sup, ::neural   |
|   ├── std-ml-unsupervised-manifold-library.md   ::cluster, ::mixture, ::covariance, ::decomp, ::manifold |
|   └── std-ml-eval-pipelines-datasets-library.md ::pipeline, ::compose, ::model_selection, ::metrics, ::ds|
+----------------------------------------------------------------------------------------------------------+
```

## 1.1 Package File Collection Layout (`std-ml`)

|   #   | Member Spec File                                                                         | `sklearn` Sub-Namespaces Exported                                                                                                                                         | Primary Domain Coverage                                                                                                                                                                                                                                                                                             |
| :---: | :--------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **1** | [`std-ml-library.md`](std-ml-library.md)                                                 | Package Umbrella (`$std::ml` / `$std::sklearn`), `base`, `utils`, `config`, `exceptions`                                                                                  | `$pkg: "std-ml"`, `BaseEstimator` & all 11 Mixin traits, `clone`, `check_is_fitted`, validation utils, `$stmac`, `$pl` CV runner                                                                                                                                                                                    |
| **2** | [`std-ml-preprocessing-features-library.md`](std-ml-preprocessing-features-library.md)   | `preprocessing`, `impute`, `feature_extraction`, `feature_selection`                                                                                                      | Scalers, encoders, splines, `SimpleImputer`/`IterativeImputer`/`KNNImputer`, `TfidfVectorizer`/`CountVectorizer`, `RFE`/`SelectFromModel`                                                                                                                                                                           |
| **3** | [`std-ml-linear-svm-neighbors-library.md`](std-ml-linear-svm-neighbors-library.md)       | `linear_model`, `isotonic`, `svm`, `kernel_ridge`, `kernel_approximation`, `neighbors`, `naive_bayes`, `discriminant_analysis`, `gaussian_process`, `cross_decomposition` | OLS/Ridge/Lasso/ElasticNet/Lars/OMP/Logistic/SGD/GLM/Huber/RANSAC/Quantile, `SVC`/`SVR`/`OneClassSVM`/`RBFSampler`/`Nystroem`, `KNeighbors*`/`LOF`/`NCA`/`KDE`, LDA/QDA/NB, `GaussianProcess*`, `PLSRegression`/`CCA`                                                                                               |
| **4** | [`std-ml-trees-ensembles-library.md`](std-ml-trees-ensembles-library.md)                 | `tree`, `ensemble`, `multiclass`, `multioutput`, `semi_supervised`, `dummy`, `neural_network`                                                                             | `DecisionTree*`, `RandomForest*`, `ExtraTrees*`, `GradientBoosting*`, `HistGradientBoosting*`, `AdaBoost*`, `Bagging*`, `Voting*`, `Stacking*`, `IsolationForest`, `OneVsRest*`, `LabelPropagation`, `MLPClassifier`/`MLPRegressor`/`BernoulliRBM`                                                                  |
| **5** | [`std-ml-unsupervised-manifold-library.md`](std-ml-unsupervised-manifold-library.md)     | `cluster`, `mixture`, `covariance`, `decomposition`, `manifold`, `random_projection`                                                                                      | `KMeans`/`MiniBatchKMeans`/`BisectingKMeans`/`DBSCAN`/`HDBSCAN`/`OPTICS`/`MeanShift`/`SpectralClustering`/`Agglomerative*`/`Birch`, `GaussianMixture`/`BayesianGaussianMixture`, `GraphicalLasso`/`LedoitWolf`/`MinCovDet`, `PCA`/`TruncatedSVD`/`NMF`/`FastICA`/`LDA`, `TSNE`/`Isomap`/`LLE`/`MDS`, JL Projections |
| **6** | [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md) | `pipeline`, `compose`, `model_selection`, `metrics`, `calibration`, `inspection`, `frozen`, `datasets`                                                                    | `Pipeline`/`FeatureUnion`/`ColumnTransformer`, all 15 CV splitters, `GridSearchCV`/`HalvingGridSearchCV`, all metrics & displays, `CalibratedClassifierCV`, `permutation_importance`/`partial_dependence`, `FrozenEstimator`, all synthetic & built-in datasets                                                     |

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
| `E9540..E9569` | `PreprocError` | [`std-ml-preprocessing-features-library.md`](std-ml-preprocessing-features-library.md) |
| `E9570..E9599` | `ClusterManifoldError` | [`std-ml-unsupervised-manifold-library.md`](std-ml-unsupervised-manifold-library.md) |
| `E9600..E9619` | `MlError` | this file |
| `E9620..E9639` | `TreeEnsembleError` | [`std-ml-trees-ensembles-library.md`](std-ml-trees-ensembles-library.md) |
| `E9640..E9659` | `QuantError` | [`std-quantization-compression-library.md`](std-quantization-compression-library.md) |
| `E9660..E9669` | `MlEvalError` | [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md) |
| `E9690..E9699` | `LinearNeighborsError` | [`std-ml-linear-svm-neighbors-library.md`](std-ml-linear-svm-neighbors-library.md) |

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
- **Cross-links**: [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md), [`std-ml-preprocessing-features-library.md`](std-ml-preprocessing-features-library.md), [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md).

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
| `tensorflow-probability` | distributions and bayesian layers | distributions of `std-dl-data-amp-distributions-library.md` |
| `category_encoders` | encodings of categorical features | encoders of the preprocessing features module (one hot, ordinal, target) |
| `feature-engine` | transformers for feature creation and imputation | imputers and transformers of the preprocessing module |
| `tsfresh` | extracts features from time series | statistics plus the time_series module aggregates |
| `neuralforecast` | neural time series forecasting | dl training with time_series input shaping |
| `darts` | forecasting library with many models | ml models over time_series input shaping |
| `pmdarima` | automatic ARIMA | time series models of the numerics and science docs; model selection loops stubs |
