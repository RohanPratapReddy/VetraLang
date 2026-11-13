# ML PACKAGE MEMBER: LINEAR MODELS, SVM, KERNELS, NEIGHBORS, NB, LDA & GAUSSIAN PROCESSES ($std::ml::linear_model, svm, neighbors, nb, discriminant, gp, cross_decomp)

- **NOTE**: Member #3 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-ml-library.md`](std-ml-library.md), `$default` scope). Powered natively by [`CoordinateDescentMl`](../math/std-advmath-roots-optimize-library.md), [`StochasticGradientSolver`](../math/std-advmath-roots-optimize-library.md), [`LiblinearDualCd`](../math/std-advmath-roots-optimize-library.md), [`SmoQuadraticSolver`](../math/std-advmath-roots-optimize-library.md), [`LinearPathSolvers`](../math/std-linalg-decompositions-solvers-library.md), [`BallTree`](../math/std-advmath-geometry-fields-library.md), and [`PairwiseKernelOps`](../math/std-advmath-geometry-fields-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. COMPLETE LINEAR MODELS, GLMs & ISOTONIC REGRESSION (`$std::ml::linear_model`, `isotonic`)

```vetra
# 1. Ordinary Least Squares, Ridge, Lasso, ElasticNet, LARS & OMP
$cls: "LinearRegression" {
    $field: Mat[float64] coef_; $field: $arr[float64] intercept_; $field: u32 rank_; $field: $arr[float64] singular_;
    $mtd: "new"(bool fit_intercept <- true, bool positive <- false) -> LinearRegression;
    $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] y, Option[&$arr[float64]] sample_weight <- None) -> LinearRegression;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "Ridge" { $field: Mat[float64] coef_; $field: $arr[float64] intercept_; $mtd: "new"(float64 alpha <- 1.0, str solver <- "auto", float64 tol <- 1e-4) -> Ridge; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] y) -> Ridge; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "RidgeCV" { $field: Mat[float64] coef_; $field: float64 alpha_; $mtd: "new"(&$arr[float64] alphas <- [0.1, 1.0, 10.0], Option[u32] cv <- None) -> RidgeCV; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] y) -> RidgeCV; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "RidgeClassifier" { $field: Mat[float64] coef_; $field: $arr[i64] classes_; $mtd: "new"(float64 alpha <- 1.0, Option[str] class_weight <- None) -> RidgeClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> RidgeClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; $mtd: "decision_function"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "RidgeClassifierCV" { $field: float64 alpha_; $mtd: "new"(&$arr[float64] alphas <- [0.1, 1.0, 10.0], Option[u32] cv <- None) -> RidgeClassifierCV; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> RidgeClassifierCV; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }

$cls: "Lasso" { $field: $arr[float64] coef_; $field: float64 intercept_; $mtd: "new"(float64 alpha <- 1.0, u32 max_iter <- 1000u, float64 tol <- 1e-4, bool positive <- false) -> Lasso; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> Lasso; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "LassoCV" { $field: float64 alpha_; $field: $arr[float64] alphas_; $mtd: "new"(u32 n_alphas <- 100u, u32 cv <- 5u) -> LassoCV; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> LassoCV; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "ElasticNet" { $field: $arr[float64] coef_; $mtd: "new"(float64 alpha <- 1.0, float64 l1_ratio <- 0.5, u32 max_iter <- 1000u) -> ElasticNet; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> ElasticNet; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "ElasticNetCV" { $field: float64 alpha_; $field: float64 l1_ratio_; $mtd: "new"(&$arr[float64] l1_ratio <- [0.5], u32 cv <- 5u) -> ElasticNetCV; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> ElasticNetCV; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$cls: "Lars" { $mtd: "new"(u32 n_nonzero_coefs <- 500u) -> Lars; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> Lars; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "LarsCV" { $mtd: "new"(u32 cv <- 5u) -> LarsCV; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> LarsCV; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "LassoLars" { $mtd: "new"(float64 alpha <- 1.0, u32 max_iter <- 500u) -> LassoLars; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> LassoLars; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "LassoLarsCV" { $mtd: "new"(u32 cv <- 5u) -> LassoLarsCV; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> LassoLarsCV; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "LassoLarsIC" { $field: float64 alpha_; $mtd: "new"(str criterion <- "aic") -> LassoLarsIC; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> LassoLarsIC; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "OrthogonalMatchingPursuit" { $mtd: "new"(Option[usize] n_nonzero_coefs <- None, Option[float64] tol <- None) -> OrthogonalMatchingPursuit; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> OrthogonalMatchingPursuit; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "OrthogonalMatchingPursuitCV" { $mtd: "new"(u32 cv <- 5u) -> OrthogonalMatchingPursuitCV; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> OrthogonalMatchingPursuitCV; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "MultiTaskLasso" { $field: Mat[float64] coef_; $mtd: "new"(float64 alpha <- 1.0) -> MultiTaskLasso; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> MultiTaskLasso; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "MultiTaskLassoCV" { $mtd: "new"(u32 cv <- 5u) -> MultiTaskLassoCV; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> MultiTaskLassoCV; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "MultiTaskElasticNet" { $field: Mat[float64] coef_; $mtd: "new"(float64 alpha <- 1.0, float64 l1_ratio <- 0.5) -> MultiTaskElasticNet; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> MultiTaskElasticNet; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "MultiTaskElasticNetCV" { $mtd: "new"(u32 cv <- 5u) -> MultiTaskElasticNetCV; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> MultiTaskElasticNetCV; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; }

# 2. Logistic, SGD, Online, Bayesian, Robust, Quantile, GLM & Isotonic Models
$cls: "LogisticRegression" {
    $field: Mat[float64] coef_; $field: $arr[float64] intercept_; $field: $arr[i64] classes_; $field: $arr[u32] n_iter_;
    $mtd: "new"(str penalty <- "l2", float64 C <- 1.0, str solver <- "lbfgs", u32 max_iter <- 100u, Option[float64] l1_ratio <- None, Option[str] class_weight <- None) -> LogisticRegression;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> LogisticRegression;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "predict_log_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "decision_function"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "LogisticRegressionCV" { $field: $arr[float64] C_; $mtd: "new"(u32 Cs <- 10u, u32 cv <- 5u, str solver <- "lbfgs") -> LogisticRegressionCV; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> LogisticRegressionCV; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "SGDClassifier" { $mtd: "new"(str loss <- "hinge", str penalty <- "l2", float64 alpha <- 0.0001, u32 max_iter <- 1000u) -> SGDClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> SGDClassifier; $mtd: "partial_fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[i64]] classes <- None) -> SGDClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "SGDRegressor" { $mtd: "new"(str loss <- "squared_error", str penalty <- "l2", float64 alpha <- 0.0001, u32 max_iter <- 1000u) -> SGDRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> SGDRegressor; $mtd: "partial_fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> SGDRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "SGDOneClassSVM" { $mtd: "new"(float64 nu <- 0.5, u32 max_iter <- 1000u) -> SGDOneClassSVM; $mtd: "fit"($self_mut, &Mat[float64] X) -> SGDOneClassSVM; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "Perceptron" { $mtd: "new"(Option[str] penalty <- None, float64 alpha <- 0.0001, u32 max_iter <- 1000u) -> Perceptron; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Perceptron; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "PassiveAggressiveClassifier" { $mtd: "new"(float64 C <- 1.0, str loss <- "hinge") -> PassiveAggressiveClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> PassiveAggressiveClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "PassiveAggressiveRegressor" { $mtd: "new"(float64 C <- 1.0, str loss <- "epsilon_insensitive") -> PassiveAggressiveRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> PassiveAggressiveRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$cls: "BayesianRidge" { $field: $arr[float64] coef_; $field: Mat[float64] sigma_; $mtd: "new"(u32 max_iter <- 300u, bool compute_score <- false) -> BayesianRidge; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> BayesianRidge; $mtd: "predict"($self_ref, &Mat[float64] X, bool return_std <- false) -> ($arr[float64] y_mean, Option[$arr[float64]] y_std); }
$cls: "ARDRegression" { $field: $arr[float64] lambda_; $field: float64 alpha_; $mtd: "new"(u32 max_iter <- 300u, float64 threshold_lambda <- 1e4) -> ARDRegression; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> ARDRegression; $mtd: "predict"($self_ref, &Mat[float64] X, bool return_std <- false) -> ($arr[float64] y_mean, Option[$arr[float64]] y_std); }

$cls: "HuberRegressor" { $field: $arr[bool] outliers_; $mtd: "new"(float64 epsilon <- 1.35, float64 alpha <- 0.0001) -> HuberRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> HuberRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "RANSACRegressor" { $field: $arr[bool] inlier_mask_; $mtd: "new"[E: BaseEstimator](Option[E] estimator <- None, Option[float64] residual_threshold <- None, u32 max_trials <- 100u) -> RANSACRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> RANSACRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "TheilSenRegressor" { $mtd: "new"(u32 max_subpopulation <- 10000u) -> TheilSenRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> TheilSenRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "QuantileRegressor" { $mtd: "new"(float64 quantile <- 0.5, float64 alpha <- 1.0, str solver <- "highs") -> QuantileRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> QuantileRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "PoissonRegressor" { $mtd: "new"(float64 alpha <- 1.0, str solver <- "lbfgs") -> PoissonRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> PoissonRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "GammaRegressor" { $mtd: "new"(float64 alpha <- 1.0, str solver <- "lbfgs") -> GammaRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> GammaRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "TweedieRegressor" { $mtd: "new"(float64 power <- 0.0, float64 alpha <- 1.0, str link <- "auto") -> TweedieRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> TweedieRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$cls: "IsotonicRegression" { # Pool Adjacent Violators Algorithm (PAVA) via SciPyOptimizeSuite::isotonic_regression
    $field: $arr[float64] X_thresholds_; $field: $arr[float64] y_thresholds_;
    $mtd: "new"(Option[float64] y_min <- None, Option[float64] y_max <- None, str increasing <- "true", str out_of_bounds <- "nan") -> IsotonicRegression;
    $mtd: "fit"($self_mut, &$arr[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> IsotonicRegression;
    $mtd: "predict"($self_ref, &$arr[float64] T) -> $arr[float64];
}

$fn: "ridge_regression"(&Mat[float64] X, &$arr[float64] y, float64 alpha <- 1.0, str solver <- "auto") -> $arr[float64];
```

---

# 2. SVM, KERNEL RIDGE & KERNEL APPROXIMATIONS (`$std::ml::svm`, `kernel_ridge`, `kernel_approximation`)

```vetra
$cls: "SVC" { # Platt SMO solver via $std::advmath::SmoQuadraticSolver
    $field: Mat[float64] support_vectors_; $field: $arr[usize] support_; $field: Mat[float64] dual_coef_; $field: $arr[float64] intercept_;
    $mtd: "new"(float64 C <- 1.0, str kernel <- "rbf", u32 degree <- 3u, str gamma <- "scale", float64 coef0 <- 0.0, bool probability <- false) -> SVC;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> SVC;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "decision_function"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "NuSVC" { $mtd: "new"(float64 nu <- 0.5, str kernel <- "rbf", bool probability <- false) -> NuSVC; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> NuSVC; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "LinearSVC" { $field: Mat[float64] coef_; $mtd: "new"(str penalty <- "l2", str loss <- "squared_hinge", float64 C <- 1.0, str dual <- "auto") -> LinearSVC; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> LinearSVC; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "SVR" { $mtd: "new"(str kernel <- "rbf", float64 C <- 1.0, float64 epsilon <- 0.1, str gamma <- "scale") -> SVR; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> SVR; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "NuSVR" { $mtd: "new"(float64 nu <- 0.5, float64 C <- 1.0, str kernel <- "rbf") -> NuSVR; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> NuSVR; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "LinearSVR" { $field: $arr[float64] coef_; $mtd: "new"(float64 epsilon <- 0.0, float64 C <- 1.0) -> LinearSVR; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> LinearSVR; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "OneClassSVM" { $mtd: "new"(str kernel <- "rbf", float64 nu <- 0.5, str gamma <- "scale") -> OneClassSVM; $mtd: "fit"($self_mut, &Mat[float64] X) -> OneClassSVM; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; $mtd: "score_samples"($self_ref, &Mat[float64] X) -> $arr[float64]; }

$cls: "KernelRidge" { $field: Mat[float64] dual_coef_; $mtd: "new"(float64 alpha <- 1.0, str kernel <- "linear", Option[float64] gamma <- None) -> KernelRidge; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] y) -> KernelRidge; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "RBFSampler" { $mtd: "new"(float64 gamma <- 1.0, usize n_components <- 100u, Option[u64] random_state <- None) -> RBFSampler; $mtd: "fit"($self_mut, &Mat[float64] X) -> RBFSampler; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "Nystroem" { $field: Mat[float64] normalization_; $mtd: "new"(str kernel <- "rbf", Option[float64] gamma <- None, usize n_components <- 100u) -> Nystroem; $mtd: "fit"($self_mut, &Mat[float64] X) -> Nystroem; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "AdditiveChi2Sampler" { $mtd: "new"(u32 sample_steps <- 2u, Option[float64] sample_interval <- None) -> AdditiveChi2Sampler; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "SkewedChi2Sampler" { $mtd: "new"(float64 skewedness <- 1.0, usize n_components <- 100u) -> SkewedChi2Sampler; $mtd: "fit"($self_mut, &Mat[float64] X) -> SkewedChi2Sampler; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "PolynomialCountSketch" { $mtd: "new"(float64 gamma <- 1.0, u32 degree <- 2u, usize n_components <- 100u) -> PolynomialCountSketch; $mtd: "fit"($self_mut, &Mat[float64] X) -> PolynomialCountSketch; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
```

---

# 3. NEIGHBORS, NAIVE BAYES, LDA/QDA, GAUSSIAN PROCESSES & CROSS-DECOMPOSITION

```vetra
# 1. Nearest Neighbors ($std::ml::neighbors — backed by $tree[SpatialNeighborLeaf] KDTree/BallTree & $graph[NeighborEdge] StaticCsrGraph)
$struct: SpatialNeighborLeaf { $var: point_indices: $arr[usize]; $var: centroid: $arr[float64]; $var: radius: float64; }
$struct: NeighborEdge { $var: distance: float64; }
$struct: KernelEdge { $var: similarity: float64; }

$cls: "NearestNeighbors" {
    $field: $tree[SpatialNeighborLeaf] spatial_tree_; $field: $graph[NeighborEdge] knn_graph_;
    $mtd: "new"(u32 n_neighbors <- 5u, float64 radius <- 1.0, str algorithm <- "auto", str metric <- "minkowski", u32 p <- 2u) -> NearestNeighbors;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> NearestNeighbors;
    $mtd: "kneighbors"($self_ref, Option[&Mat[float64]] X <- None, Option[u32] n_neighbors <- None, bool return_distance <- true) -> (Mat[float64] dist, Mat[usize] indices);
    $mtd: "radius_neighbors"($self_ref, Option[&Mat[float64]] X <- None, Option[float64] radius <- None) -> ($arr[$arr[float64]] dist, $arr[$arr[usize]] indices);
    $mtd: "kneighbors_graph"($self_ref, Option[&Mat[float64]] X <- None, str mode <- "connectivity") -> $graph[NeighborEdge];
}

$cls: "KNeighborsClassifier" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $mtd: "new"(u32 n_neighbors <- 5u, str weights <- "uniform", str metric <- "minkowski") -> KNeighborsClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> KNeighborsClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "KNeighborsRegressor" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $mtd: "new"(u32 n_neighbors <- 5u, str weights <- "uniform", str metric <- "minkowski") -> KNeighborsRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> KNeighborsRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "RadiusNeighborsClassifier" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $mtd: "new"(float64 radius <- 1.0, str weights <- "uniform") -> RadiusNeighborsClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> RadiusNeighborsClassifier; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "RadiusNeighborsRegressor" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $mtd: "new"(float64 radius <- 1.0, str weights <- "uniform") -> RadiusNeighborsRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> RadiusNeighborsRegressor; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "KNeighborsTransformer" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $field: $graph[NeighborEdge] knn_graph_; $mtd: "new"(str mode <- "distance", u32 n_neighbors <- 5u) -> KNeighborsTransformer; $mtd: "fit"($self_mut, &Mat[float64] X) -> KNeighborsTransformer; $mtd: "transform"($self_ref, &Mat[float64] X) -> SparseMat[float64]; }
$cls: "RadiusNeighborsTransformer" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $field: $graph[NeighborEdge] knn_graph_; $mtd: "new"(str mode <- "distance", float64 radius <- 1.0) -> RadiusNeighborsTransformer; $mtd: "fit"($self_mut, &Mat[float64] X) -> RadiusNeighborsTransformer; $mtd: "transform"($self_ref, &Mat[float64] X) -> SparseMat[float64]; }
$cls: "LocalOutlierFactor" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $field: $arr[float64] negative_outlier_factor_; $mtd: "new"(u32 n_neighbors <- 20u, str contamination <- "auto", bool novelty <- false) -> LocalOutlierFactor; $mtd: "fit_predict"($self_mut, &Mat[float64] X) -> $arr[i64]; $mtd: "score_samples"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "NeighborhoodComponentsAnalysis" { $field: Mat[float64] components_; $mtd: "new"(Option[usize] n_components <- None, str init <- "auto", u32 max_iter <- 50u) -> NeighborhoodComponentsAnalysis; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> NeighborhoodComponentsAnalysis; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "NearestCentroid" { $field: Mat[float64] centroids_; $mtd: "new"(str metric <- "euclidean", Option[float64] shrink_threshold <- None) -> NearestCentroid; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> NearestCentroid; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "KernelDensity" { $field: $tree[SpatialNeighborLeaf] spatial_tree_; $mtd: "new"(float64 bandwidth <- 1.0, str algorithm <- "auto", str kernel <- "gaussian", str metric <- "euclidean") -> KernelDensity; $mtd: "fit"($self_mut, &Mat[float64] X) -> KernelDensity; $mtd: "score_samples"($self_ref, &Mat[float64] X) -> $arr[float64]; $mtd: "sample"($self_ref, usize n_samples <- 1u) -> Mat[float64]; }

# 2. Naive Bayes & Discriminant Analysis ($std::ml::naive_bayes, discriminant_analysis)
$cls: "GaussianNB" { $field: Mat[float64] theta_; $field: Mat[float64] var_; $field: $arr[float64] class_prior_; $mtd: "new"(float64 var_smoothing <- 1e-9) -> GaussianNB; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> GaussianNB; $mtd: "partial_fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[i64]] classes <- None) -> GaussianNB; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "MultinomialNB" { $field: Mat[float64] feature_log_prob_; $mtd: "new"(float64 alpha <- 1.0, bool fit_prior <- true) -> MultinomialNB; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> MultinomialNB; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "ComplementNB" { $mtd: "new"(float64 alpha <- 1.0, bool norm <- false) -> ComplementNB; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> ComplementNB; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "BernoulliNB" { $mtd: "new"(float64 alpha <- 1.0, Option[float64] binarize <- Some(0.0)) -> BernoulliNB; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> BernoulliNB; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "CategoricalNB" { $mtd: "new"(float64 alpha <- 1.0) -> CategoricalNB; $mtd: "fit"($self_mut, &Mat[i64] X, &$arr[i64] y) -> CategoricalNB; $mtd: "predict_proba"($self_ref, &Mat[i64] X) -> Mat[float64]; }

$cls: "LinearDiscriminantAnalysis" {
    $field: Mat[float64] coef_; $field: Mat[float64] scalings_; $field: $arr[float64] explained_variance_ratio_;
    $mtd: "new"(str solver <- "svd", Option[float64] shrinkage <- None, Option[usize] n_components <- None) -> LinearDiscriminantAnalysis;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> LinearDiscriminantAnalysis;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "QuadraticDiscriminantAnalysis" {
    $field: $list[Mat[float64]] covariance_; $field: Mat[float64] means_;
    $mtd: "new"(float64 reg_param <- 0.0, bool store_covariance <- false) -> QuadraticDiscriminantAnalysis;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> QuadraticDiscriminantAnalysis;
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
}

# 3. Gaussian Processes & Cross Decomposition ($std::ml::gaussian_process, cross_decomposition)
$trait: GpKernel {
    $fn:"eval_k"(&self, &Mat[float64] X, Option[&Mat[float64]] Y <- None, bool eval_gradient <- false) -> (Mat[float64] K, Option[Tensor[float64]] K_grad);
    $fn:"diag"(&self, &Mat[float64] X) -> $arr[float64];
    $fn:"is_stationary"(&self) -> bool;
}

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
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> GaussianProcessRegressor;
    $mtd: "predict"($self_ref, &Mat[float64] X, bool return_std <- false, bool return_cov <- false) -> ($arr[float64] mean, Option[$arr[float64]] std_out, Option[Mat[float64]] cov_out);
    $mtd: "sample_y"($self_ref, &Mat[float64] X, usize n_samples <- 1u) -> Mat[float64];
}

$cls: "GaussianProcessClassifier" {
    $mtd: "new"[K: GpKernel](K kernel, u32 max_iter_predict <- 100u, str multi_class <- "one_vs_rest") -> GaussianProcessClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> GaussianProcessClassifier;
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "PLSRegression" { $field: Mat[float64] x_weights_; $field: Mat[float64] y_loadings_; $field: Mat[float64] coef_; $mtd: "new"(usize n_components <- 2u, bool scale <- true) -> PLSRegression; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> PLSRegression; $mtd: "predict"($self_ref, &Mat[float64] X) -> Mat[float64]; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "PLSCanonical" { $mtd: "new"(usize n_components <- 2u, str algorithm <- "nipals") -> PLSCanonical; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> PLSCanonical; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "PLSSVD" { $mtd: "new"(usize n_components <- 2u) -> PLSSVD; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> PLSSVD; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "CCA" { $mtd: "new"(usize n_components <- 2u, u32 max_iter <- 500u) -> CCA; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> CCA; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }

$struct: $state_sol_init          { $var: solver_kind: string; $var: tol: float64; }
$struct: $state_sol_stepping      { $var: iter: u32; $var: dual_gap: float64; }
$struct: $state_sol_line_search   { $var: step_size: float64; }
$struct: $state_sol_converged     { $var: n_iter: u32; }
$struct: $state_sol_max_iter_warn { $var: max_iter: u32; }

$stmac: $IterativeSolverFSM {
    $states: [ $state_sol_init, $state_sol_stepping, $state_sol_line_search, $state_sol_converged, $state_sol_max_iter_warn ];
    $initial: $state_sol_init;
    $transitions: [
        $state_sol_init -> $state_sol_stepping,
        $state_sol_stepping -> $state_sol_line_search,
        $state_sol_line_search -> $state_sol_stepping,
        $state_sol_stepping -> $state_sol_converged,
        $state_sol_stepping -> $state_sol_max_iter_warn
    ];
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
    SVC, NuSVC, LinearSVC, SVR, NuSVR, LinearSVR, OneClassSVM, KernelRidge,
    RBFSampler, Nystroem, AdditiveChi2Sampler, SkewedChi2Sampler, PolynomialCountSketch,
    NearestNeighbors, KNeighborsClassifier, KNeighborsRegressor, RadiusNeighborsClassifier, RadiusNeighborsRegressor,
    KNeighborsTransformer, RadiusNeighborsTransformer, LocalOutlierFactor, NeighborhoodComponentsAnalysis, NearestCentroid, KernelDensity,
    GaussianNB, MultinomialNB, ComplementNB, BernoulliNB, CategoricalNB, LinearDiscriminantAnalysis, QuadraticDiscriminantAnalysis,
    GpKernel, RBF, Matern, RationalQuadratic, ExpSineSquared, DotProduct, WhiteKernel, ConstantKernel,
    GaussianProcessRegressor, GaussianProcessClassifier, PLSRegression, PLSCanonical, PLSSVD, CCA,
    $IterativeSolverFSM, $state_sol_init, $state_sol_stepping, $state_sol_line_search, $state_sol_converged, $state_sol_max_iter_warn
};
```

---

# 4. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 4.1 Cross-Language Parity Map

| Capability | C / C++ (libsvm / liblinear / mlpack) | Python (scikit-learn) | Rust (`linfa` / `smartcore`) | Java (LIBSVM / Smile / Tribuo) | Vetra `$std::ml::linear_model` / `svm` / `neighbors` / `gp` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Linear & GLM | `mlpack::LinearRegression`, `LARS` | `LinearRegression`, `Ridge`, `Lasso`, `LogisticRegression`, `TweedieRegressor` | `linfa-linear`, `linfa-logistic`, `elasticnet` | `OLS`, `RidgeRegression`, `LogisticRegression` | `LinearRegression`..`TweedieRegressor`, `IsotonicRegression` |
| SVM & Kernel Ridge | `libsvm`, `liblinear` | `SVC`, `LinearSVC`, `SVR`, `KernelRidge`, `Nystroem` | `linfa-svm` | `SVM`, `KernelMachine` | `SVC`, `NuSVC`, `LinearSVC`, `SVR`, `OneClassSVM`, `KernelRidge`, `RBFSampler`, `Nystroem` |
| Nearest Neighbors | `mlpack::KNN`, FLANN | `NearestNeighbors`, `KNeighbors*`, `LocalOutlierFactor`, `KernelDensity` | `linfa-nn` (`KdTree`, `BallTree`) | `KDTree`, `KNN` | `NearestNeighbors`, `KNeighbors*`, `LocalOutlierFactor`, `KernelDensity` (`$tree` + `$graph`) |
| Naive Bayes & LDA/QDA | `mlpack::NaiveBayes` | `GaussianNB`..`CategoricalNB`, `LinearDiscriminantAnalysis` | `linfa-bayes` | `NaiveBayes`, `LDA`, `QDA` | `GaussianNB`..`CategoricalNB`, `LinearDiscriminantAnalysis`, `QuadraticDiscriminantAnalysis` |
| Gaussian Processes & PLS | `libgp` | `GaussianProcessRegressor`, `PLSRegression`, `CCA` | `friedrich` | `GaussianProcessRegression` | `GaussianProcessRegressor`, `GaussianProcessClassifier`, `PLSRegression`, `CCA` |

## 4.2 Contract Matrix

| Component | Fit Complexity | Predict Complexity | Ownership & State | Thread-Safety |
| :--- | :--- | :--- | :--- | :--- |
| `LinearRegression` / `Ridge` | `O(n d²)` (SVD/Cholesky) or `O(k · nnz)` (CG) | `O(m d)` | Owns `coef_`, `intercept_` | `fit` `&mut self`; `predict` concurrent-safe |
| `Lasso` / `ElasticNet` | `O(iters · n d)` (coordinate descent) | `O(m d)` | Owns sparse/dense `coef_` | `fit` `&mut self`; `predict` concurrent-safe |
| `LogisticRegression` (`lbfgs`) | `O(iters · n d · C)` | `O(m d C)` | Owns `coef_`, `classes_` | `fit` `&mut self`; `predict_proba` concurrent-safe |
| `SVC` / `SVR` (SMO) | `O(n² d)` to `O(n³ d)` | `O(n_sv · d)` | Owns `support_vectors_`, `dual_coef_` | `fit` `&mut self`; `predict` concurrent-safe |
| `NearestNeighbors` (`$tree`) | `O(n log n)` (`KDTree`/`BallTree` build) | `O(m log n)` (low `d`); `O(m n d)` (high `d`) | Owns `$tree[SpatialNeighborLeaf]` & `$graph[NeighborEdge]` | Concurrent `kneighbors` safe |
| `GaussianProcessRegressor` | `O(n³)` (Cholesky of `K + alpha I`) | `O(m n)` mean, `O(m n²)` std/cov | Owns Cholesky factor `L_`, `alpha_` | Concurrent `predict` safe |

## 4.3 Edge Cases & Numerical Stability

1. **Feature scaling for SVM, Ridge, Lasso, SGD & KNN**: unscaled features with differing magnitudes distort `rbf` kernels (`gamma="scale"`), L1/L2 penalties, and Euclidean neighbor distances; always precede with `StandardScaler` inside a `Pipeline`.
2. **`SVC(probability: true)`**: fits internal 5-fold Platt sigmoid calibration on `decision_function`, adding ~5× fit cost and requiring at least 2 samples per class; `predict_proba` can slightly disagree with `predict` on boundary points.
3. **`GaussianProcessRegressor` Cholesky jitter**: ill-conditioned kernels (e.g., duplicate `X` rows with `alpha = 0`) cause non-SPD kernel matrices; keep `alpha >= 1e-10` or include `WhiteKernel` in `GpKernel`.
4. **`MultinomialNB` & `ComplementNB` non-negativity**: negative feature values in `X` are invalid for multinomial counts/TF-IDF and raise `MlError`.
5. **`RadiusNeighborsClassifier` empty neighborhood**: if a test point has zero neighbors within `radius`, `predict` raises `MlError` unless an outlier label fallback is configured.
6. **`$IterativeSolverFSM` convergence**: when `max_iter` is reached before `dual_gap <= tol`, the FSM transitions to `$state_sol_max_iter_warn` (`E6005` only if `strict_convergence: true`).

## 4.4 Worked Example — `NearestNeighbors` (`$tree` + `$graph`) & `SVC` Pipeline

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

## 4.5 Performance, Platform & Test Guidance

- **BLAS/LAPACK & SIMD Acceleration**: `LinearRegression`, `Ridge`, `LDA`, and `GaussianProcessRegressor` Cholesky factorizations dispatch to SIMD/BLAS GEMM + LAPACK `dgesdd`/`dpotrf`; `NearestNeighbors` uses `$tree[SpatialNeighborLeaf]` (`KDTree` for `d <= 15`, `BallTree` for `d > 15`).
- **Testing & Benchmarks**:
  - **Solver parity**: verify `Ridge(solver="svd")` vs `Ridge(solver="cholesky")` and `Lasso` vs `LassoLars` agree within `1e-5` on `make_regression`.
  - **SMO & KKT check**: verify `SVC` support vector dual coefficients satisfy $0 \le \alpha_i \le C$ and $\sum y_i \alpha_i = 0$.
  - **Benchmarks**: measure `NearestNeighbors` query latency (`kd_tree` vs `ball_tree` vs `brute`) across `n = 10^3..10^5` and `d = 4..128`.
- **Cross-links**: [`std-ml-library.md`](std-ml-library.md), [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md), [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md).

