# ML PACKAGE MEMBER: LINEAR MODELS, SVM, KERNELS, NEIGHBORS, NB, LDA & GAUSSIAN PROCESSES ($std::ml::linear_model, svm, neighbors, nb, discriminant, gp, cross_decomp)

- **NOTE**: Member #3 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-ml-library.md`](std-ml-library.md), `$default` scope). Powered natively by [`CoordinateDescentMl`](../math/std-advmath-roots-optimize-library.md), [`StochasticGradientSolver`](../math/std-advmath-roots-optimize-library.md), [`LiblinearDualCd`](../math/std-advmath-roots-optimize-library.md), [`SmoQuadraticSolver`](../math/std-advmath-roots-optimize-library.md), [`LinearPathSolvers`](../math/std-linalg-decompositions-solvers-library.md), [`BallTree`](../math/std-advmath-geometry-fields-library.md), and [`PairwiseKernelOps`](../math/std-advmath-geometry-fields-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

- **NOTE (round 2)**: every class below follows the estimator protocol of [`std-ml-library.md`](std-ml-library.md) (`BaseEstimator`, `ClassifierMixin`, `RegressorMixin`, `TransformerMixin`, `check_is_fitted`). The receiver notation (`$self_ref` / `$self_mut`) is the dominant form of this file; the owner has not chosen the final notation (`R2-A5-02`). Printed return types are the scikit-learn-style shorthand: the *effective* return type of every `fit`/`partial_fit`/`predict*`/`transform`/`score*` is `Result[R, MlError]` (or `Result[R, LinearNeighborsError]` where Section 0.4 says so), consumed with `?` (see the `PENDING CONVENTION` below).

> **PENDING CONVENTION (R2-E2-01)**: a method printed as `-> R` that can fail is implicitly lifted to `Result[R, E]` with `E` taken from the error table of the owning section. C/C++ return error codes or throw (`libsvm` returns `NULL` + message, `mlpack` throws `std::invalid_argument`), Java throws unchecked `IllegalArgumentException`, Python raises `ValueError`/`NotFittedError`, Rust `linfa` returns `Result<_, Error>`. Proposed Vetra form: always write `-> Result[R, E]`; this document keeps the shorthand so that signatures stay comparable with the upstream API lists in the ledger.

## Table of contents

0. Estimator protocol, execution classes, determinism, errors (`LinearNeighborsError`)
1. Linear models, GLMs & isotonic regression (1.1 catalogue, 1.2 objectives & solvers, 1.3 path functions, 1.4 parameter reference, 1.5 worked example)
2. SVM, kernel ridge & kernel approximations (2.1 SMO/liblinear internals, 2.2 kernels, 2.3 probability & decision shapes, 2.4 approximators, 2.5 worked example)
3. Neighbors, naive Bayes, LDA/QDA, Gaussian processes & cross-decomposition (3.1 spatial indexes & metrics, 3.2 neighbor estimators, 3.3 NB, 3.4 discriminant analysis, 3.5 GP kernels & inference, 3.6 PLS/CCA, 3.7 solver FSM)
4. Reference: parity map, contract matrix, edge cases, worked example, performance/testing, migration table

---

# 0. ESTIMATOR PROTOCOL, EXECUTION CLASSES, DETERMINISM & ERRORS

## 0.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | every `fit`, `partial_fit`, `predict`, `predict_proba`, `predict_log_proba`, `decision_function`, `transform`, `score`, `score_samples`, `kneighbors`, `radius_neighbors`, `sample`, `sample_y`, path functions of 1.3 | runs on the calling `$routine`, never parks it, takes no lock, touches no `SYNC-GATE`. Long solvers are cooperative: they insert a `$yield` every `2^14` inner-loop iterations (coordinate-descent sweep, SMO working-set selection, tree-query batch) so `$tc` preemption stays under its `preempt_quantum_us`. |
| **ASYNC** | `fit_async`, `predict_async`, `predict_proba_async`, `kneighbors_async` (all return `$handle[Result[R, E]]`), `n_jobs > 1` cross-validation inside `*CV` estimators, one-vs-rest/one-vs-one fan-out in `SVC`/`LogisticRegression(multi_class="ovr")` | work is split into `$tc` work-stealing tasks; completion is delivered via `$intr_cycle`; `$await (h)` parks only the awaiting routine. Each task owns a private scratch arena, so there is no shared mutable state between tasks. |
| **SYNC-GATE** | none | no estimator in this file owns a top-half ISR, page-table commit, capability trap, zeroization or durability fence. Allocation of large scratch (kernel cache, Gram matrix) goes through the `$vmem` allocator, whose TLB commit is the allocator's gate, not this library's. |

## 0.2 Fitted-state attributes, `$vmem` ownership and tiers

- Attributes ending in `_` (`coef_`, `intercept_`, `support_vectors_`, `n_iter_`, ...) exist only after a successful `fit`; reading them before that is `MlError::NotFittedError` (`check_is_fitted`). `n_features_in_: usize` and `feature_names_in_: Option[$arr[str]]` are set by every `fit`; a `predict` whose column count differs returns `MlError::DimensionMismatchError`.
- `&Mat[float64]` arguments are **borrowed, never copied**, unless the algorithm needs a different layout: LIBLINEAR-style dual coordinate descent and `SVC` with a sparse kernel request a row-major copy in `$tier2_dram` (documented per estimator in the contract matrix of Section 4.2). Fitted parameter matrices are owned by the estimator in `$tier2_dram`; the SMO kernel cache (`cache_size`, default 200 MiB) lives in `$tier2_dram` and is spilled to `$tier3_cxl`/`$tier5_storage` only when the caller sets `cache_tier`.
- `fit` on a borrowed `X` holds a shared borrow for the duration of the call; `predict*` take `$self_ref`, so any number of routines may predict concurrently on one fitted model. `fit`/`partial_fit` take `$self_mut` (exclusive).
- NaN/Inf: unless an estimator's tags set `allow_nan`, `fit`/`predict` reject non-finite input with `MlError::NaNOrInfInputError` (one pass, vectorised, `O(n d)`; skipped under `assume_finite` in `config_context`).

## 0.3 Determinism and numerics

- Every stochastic estimator takes `Option[u64] random_state`. `None` draws a seed from `$std::random` once at construction and stores it in `random_state_` so the run is reproducible after the fact; `Some(s)` is bit-exact reproducible on a fixed `$tc` worker count. Cross-validation estimators derive per-fold seeds as `splitmix64(random_state + fold)`.
- Reductions (`X^T X`, gradients, decision functions) use pairwise summation with `float64` accumulators; `float32` inputs are upcast for accumulation only. Results are bit-identical across `n_jobs` because folds/classes are reduced in index order, not completion order.
- Solvers are deterministic given `random_state`; coordinate-descent feature order is `cyclic` by default and `random` draws from a xoshiro256++ stream seeded by `random_state`.

## 0.4 Errors (`LinearNeighborsError`, band `E9690..E9699`)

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


## 1.1 Catalogue: objective, solver and capabilities per estimator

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

## 1.2 Objectives, solvers and stopping criteria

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

## 1.3 Path functions, one-shot solvers and helpers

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

## 1.4 Parameter reference and validation rules (key estimators)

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

## 1.5 Worked example: regularisation path, CV model selection and a robust fit

```vetra
$import: { $std::ml; }

# Pick alpha by 5-fold CV, then compare the sparse model against Huber on data with outliers.
$fn:"select_and_compare"(&Mat[float64] X, &$arr[float64] y) -> Result[$tuple[float64, usize, float64], MlError] {
    $var: StandardScaler sc <- StandardScaler::new();
    $var: Mat[float64] Xs <- sc.fit_transform(X)?;

    # (1) path + CV: LassoCV internally runs lasso_path once per fold on a shared alpha grid
    $var: LassoCV cv <- LassoCV::new(100u, 5u);
    cv.fit(&Xs, y)?;
    $var: usize nnz <- cv.coef_.iter().filter(|c| c != 0.0).count();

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
    assert(gaps.iter().all(|g| g <= 1e-4));                  # every point converged
}

$bench: "lasso_cd_n10k_d200"(iterations: 10, warmup: 2) {
    $var: (Mat[float64] X, $arr[float64] y) <- make_regression(10000u, 200u, 20u, 0.1, Some(0x5EEDu64));
    black_box(Lasso::new(0.1, 1000u, 1e-4, false).fit(&X, &y));
}
```

`make_regression` returns `(X, y)` as documented in [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md); `count_nonzero` is the `$std::ml::utils` helper.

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


## 2.1 Solver internals: SMO (libsvm family) and dual coordinate descent (liblinear family)

| Estimator | Algorithm | Stopping | Memory |
| :--- | :--- | :--- | :--- |
| `SVC`, `NuSVC`, `SVR`, `NuSVR`, `OneClassSVM` | SMO with second-order working-set selection (WSS2, Fan-Chen-Lin 2005), shrinking, LRU kernel-row cache | `max_j (-y_j ∇f_j) - min_i (-y_i ∇f_i) < tol` with `tol <- 1e-3`; `max_iter <- -1` (unbounded) | `n_sv · d` for the model + `cache_size` MiB of kernel rows (`<- 200.0`) |
| `LinearSVC` | dual coordinate descent (Hsieh et al. 2008) for `L2` penalty; primal trust-region Newton for `squared_hinge` with `dual <- false`; coordinate descent for `L1` penalty | projected-gradient gap `< tol <- 1e-4`, `max_iter <- 1000u` | `O(nnz)` + `n` duals |
| `LinearSVR` | same dual CD on the `epsilon_insensitive` / `squared_epsilon_insensitive` loss | as `LinearSVC` | as `LinearSVC` |
| `SGDOneClassSVM` | online SGD on the OC-SVM primal (see 1.2) | epoch loss change `< tol` | `O(d)` |

Dual problem solved by `SVC` (binary): `min_α ½ αᵀQα - eᵀα` s.t. `0 <= α_i <= C_i`, `yᵀα = 0`, `Q_ij = y_i y_j K(x_i, x_j)`; `C_i = C · class_weight[y_i] · sample_weight_i`. Prediction `f(x) = Σ_i α_i y_i K(x_i, x) + b`; `support_`, `dual_coef_` (= `α_i y_i`), `intercept_` (`b`), `n_support_` (per class) and `support_vectors_` are stored. Multi-class is **one-vs-one**: `k(k-1)/2` binary SVMs, voting with ties broken by lower class index; `dual_coef_` has shape `[k-1, n_sv]` as in libsvm. `decision_function_shape <- "ovr"` (default) post-processes the OvO scores into `[n, k]` by the monotonic transformation of the vote counts plus the normalised aggregated confidences; `"ovo"` returns the raw `[n, k(k-1)/2]` scores. `break_ties <- true` resolves `predict` ties with the `ovr` scores (argmax) at an extra `O(n k)` cost.

`NuSVC` replaces `C` by `nu in (0, 1]`: an upper bound on the fraction of margin errors and lower bound on the fraction of support vectors. It is feasible only if `nu · n / 2 <= min(n_class_a, n_class_b)` for every class pair; otherwise `fit` returns `ERR_LINNB_INFEASIBLE_NU`. `OneClassSVM` requires `nu in (0, 1]`; `predict` returns `+1` inliers / `-1` outliers, `score_samples` is `f(x) + ρ` (the offset-shifted decision value), `decision_function` is `f(x)`.

SMO convergence caveat: a non-PSD kernel (`sigmoid` with arbitrary `gamma`/`coef0`, or a user-supplied indefinite precomputed matrix) can leave a duality gap with no violating pair; the solver then terminates with `ERR_LINNB_SMO_NO_PROGRESS` (`strict_convergence`) or the `$state_sol_max_iter_warn` terminal state otherwise.

## 2.2 Kernels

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

`gamma <- "scale"` evaluates `1 / (d · X.var())` (global variance over all entries, computed once in `fit` and stored in `gamma_`); `"auto"` evaluates `1 / d`. `gamma_` is the resolved value and is what `predict` uses. Laplacian, chi-squared, cosine and additive-chi2 kernels are available as functions (`PairwiseKernelOps::laplacian_kernel`, `chi2_kernel`, `cosine_similarity`, ...) in [`std-advmath-geometry-fields-library.md`](../math/std-advmath-geometry-fields-library.md) (`PairwiseKernelOps`) and plug into `SVC` through `precomputed` or `callable`. Sparse inputs use a sparse dot product inside the kernel row computation; dense and sparse `X` give identical `float64` results up to summation order.

## 2.3 Probability, class weights and decision shapes

- **Platt scaling** (`probability <- true`): after the main fit, a 5-fold internal CV yields out-of-fold decision values `f_i`; a sigmoid `P(y=1|f) = 1/(1 + exp(A f + B))` is fitted by regularised maximum likelihood with Lin-Lin-Weng's Newton method (targets `t_i = (N_+ + 1)/(N_+ + 2)` / `1/(N_- + 2)` to avoid `0/1`). Multi-class probabilities couple the pairwise estimates with Wu-Lin-Weng's second method. Cost: `~5x` the fit time and one extra `O(n_sv)` per predicted pair; `predict_proba` and `predict` can disagree on boundary points because the sigmoid is monotone but pairwise coupling is not argmax-consistent.
- `class_weight` accepts `None`, `"balanced"` (`n / (k · count_c)`), or `$dict[i64, float64]`; it scales `C` per class. `sample_weight` scales `C` per sample (weights `0` remove the sample from the dual).
- `LinearSVC` multi-class is one-vs-rest (`k` binary problems, `crammer_singer` available as `multi_class <- "crammer_singer"` for the joint formulation); it has no `predict_proba` (wrap in `CalibratedClassifierCV`, see [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md)).

## 2.4 Kernel approximation: map once, then use a linear model

| Class | Feature map | `n_components` default | Notes |
| :--- | :--- | :-: | :--- |
| `RBFSampler` | Random Fourier features `√(2/D) cos(Wx + b)`, `W ~ N(0, 2γ I)`, `b ~ U(0, 2π)` | 100 | approximation error `O(1/√D)`; deterministic given `random_state` |
| `Nystroem` | `K_nm K_mm^{-1/2}` with `m` landmark rows chosen uniformly (or by `random_state`) | 100 | any kernel in 2.2; `normalization_` caches `K_mm^{-1/2}` via SVD with `1e-12` floor |
| `AdditiveChi2Sampler` | closed-form `2k-1` features per input per `sample_steps` | `d · (2·steps - 1)` | non-negative input only (else `ERR_LINNB_NEGATIVE_FEATURE`) |
| `SkewedChi2Sampler` | random features for the skewed chi-squared kernel | 100 | `skewedness > -min(X)` |
| `PolynomialCountSketch` | TensorSketch of the degree-`p` polynomial kernel via FFT of Count Sketches | 100 | `O(nnz + D log D)` per sample, approximates `(γ xᵀz + coef0)^degree` |

All approximators are `TransformerMixin`s: `fit` (COMPUTE) stores the random projection or landmarks; `transform` is pure and thread-safe. `Nystroem.fit` returns `ERR_LINNB_KERNEL_PARAMETER` for `gamma <= 0` or `degree < 1`, and `MlError::InvalidParameterError` for `n_components > n_samples` (`n_components` is clipped with a warning in `lenient` mode only).

## 2.5 Worked example: precomputed-kernel SVC with calibration and a feasibility check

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

# 3. NEIGHBORS, NAIVE BAYES, LDA/QDA, GAUSSIAN PROCESSES & CROSS-DECOMPOSITION

```vetra
# 1. Nearest Neighbors ($std::ml::neighbors — backed by $tree[SpatialNeighborLeaf] KDTree/BallTree & $graph[NeighborEdge] StaticCsrGraph)
$struct: SpatialNeighborLeaf { $arr[usize] point_indices; $arr[float64] centroid; float64 radius; }
$struct: NeighborEdge { float64 distance; }
$struct: KernelEdge { float64 similarity; }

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


## 3.1 Spatial indexes, metrics and the `algorithm` selector

`NearestNeighbors` and every estimator built on it (`KNeighbors*`, `RadiusNeighbors*`, `*Transformer`, `LocalOutlierFactor`, `KernelDensity`, `NeighborhoodComponentsAnalysis`) delegate to the index classes `KDTree` and `BallTree` of [`std-advmath-geometry-fields-library.md`](../math/std-advmath-geometry-fields-library.md) (`query`, `query_radius`, `kernel_density`) or to the chunked brute-force path of `PairwiseKernelOps`. `algorithm <- "auto"` resolves **once, at `fit`**, and the choice is stored in `effective_algorithm_`:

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

## 3.2 Neighbor-based estimators: semantics

- `kneighbors(X <- None)`: with `X <- None`, the training points query their own index and **exclude themselves** (one extra neighbour is fetched and the self-match dropped, using index identity not distance `0`, so duplicates stay). Returns `(dist, indices)` sorted ascending; ties broken by lower training index.
- `weights <- "uniform"` votes equally; `"distance"` uses `1/d` with exact-match handling (all weight to zero-distance points); a callable weight `Fn[Mat[float64](&Mat[float64])]` is accepted. `predict_proba` is the weighted class frequency among the `k` neighbours.
- `RadiusNeighborsClassifier(outlier_label)`: `None` -> a query with an empty neighbourhood returns `ERR_LINNB_EMPTY_NEIGHBORHOOD`; `Some(label)` assigns that label; `"most_frequent"` assigns the training mode. `RadiusNeighborsRegressor` returns `NaN` for empty neighbourhoods.
- `LocalOutlierFactor`: `reach_dist_k(a, b) = max(d_k(b), d(a, b))`, `lrd(a) = 1 / mean_{b in N_k(a)} reach_dist_k(a, b)`, `LOF(a) = mean_{b in N_k(a)} lrd(b) / lrd(a)`; `negative_outlier_factor_ = -LOF`. `contamination <- "auto"` uses `offset_ = -1.5`; a float in `(0, 0.5]` sets `offset_` to that percentile of the training scores. `novelty <- false` allows only `fit_predict`; `novelty <- true` allows `predict`/`score_samples`/`decision_function` on **new** data (and then `fit_predict` is rejected to avoid mixing the two semantics). Duplicate points (`lrd = ∞`) are handled with a `1e-10` floor on the reach-distance mean.
- `KernelDensity`: kernels `gaussian`, `tophat`, `epanechnikov`, `exponential`, `linear`, `cosine`, each normalised to integrate to 1 in `d` dimensions; `score_samples` returns **log** density; `atol`/`rtol` enable the dual-tree approximation (error bound `rtol` relative, `atol` absolute); `sample` is exact for `gaussian` and `tophat` only (`MlError::InvalidParameterError` otherwise).
- `NearestCentroid(shrink_threshold)`: nearest class mean under `metric`; with `shrink_threshold` applies Tibshirani's nearest shrunken centroid soft-thresholding of the standardised centroid deviations (feature selection by shrinking to zero).
- `NeighborhoodComponentsAnalysis`: maximises the expected leave-one-out soft-neighbour accuracy with L-BFGS over the linear map `A` (`init <- "auto"` -> PCA if `n_components <= min(n, d)`, LDA-based if the classes allow, else identity); `O(n² d)` per iteration for the softmax over all pairs, so it is chunked.

## 3.3 Naive Bayes: model summary

| Estimator | Likelihood | Fitted attributes | Update (`partial_fit`) |
| :--- | :--- | :--- | :--- |
| `GaussianNB` | `N(x_j; θ_cj, σ²_cj + ε)`, `ε = var_smoothing · max_j Var(X_j)` | `theta_`, `var_`, `class_count_`, `class_prior_`, `epsilon_` | Chan-Golub-LeVeque parallel mean/variance merge (exact) |
| `MultinomialNB` | `P(x|c) ∝ Π θ_cj^{x_j}`, `θ_cj = (N_cj + alpha) / (N_c + alpha d)` | `feature_log_prob_`, `class_log_prior_`, `feature_count_` | counts accumulate |
| `ComplementNB` | complement-class weights (`norm <- true` L2-normalises the weight vectors) | `feature_log_prob_`, `feature_all_` | counts accumulate |
| `BernoulliNB` | `P(x_j|c) = θ_cj x_j + (1-θ_cj)(1-x_j)` after `binarize` threshold | `feature_log_prob_` | counts accumulate |
| `CategoricalNB` | one categorical distribution per feature per class; `min_categories` fixes the category count | `category_count_`, `feature_log_prob_`, `n_categories_` | counts accumulate |

Prediction is done in log space (`log P(c) + Σ_j log P(x_j|c)`, `logsumexp` normalisation for `predict_proba`), so underflow cannot occur; `alpha <- 0` is clipped to `1e-10` (with a warning) to avoid `-∞`. `priors` (`Option[$arr[float64]]`) overrides learned priors and must sum to `1` (`MlError::InvalidParameterError`); `fit_prior <- false` uses uniform priors. `MultinomialNB`/`ComplementNB`/`CategoricalNB` reject negative entries with `ERR_LINNB_NEGATIVE_FEATURE`.

## 3.4 Discriminant analysis

- `LinearDiscriminantAnalysis` solvers: `svd` (default; no covariance matrix formed, supports `transform`, no shrinkage), `lsqr` (least squares; shrinkage allowed; no `transform`), `eigen` (generalised eigenproblem `S_b v = λ S_w v`; shrinkage and `transform`). `shrinkage <- Some(s)` blends `Σ̂ = (1-s) Σ_emp + s · μ I` with `μ = trace(Σ_emp)/d`; `"auto"` selects `s` by the Ledoit-Wolf closed form on standardised features. `n_components <= min(k - 1, d)`; `priors` default to empirical class frequencies. `explained_variance_ratio_` is defined for `svd` and `eigen`.
- `QuadraticDiscriminantAnalysis`: per-class covariance `Σ_c`, regularised `Σ_c(reg) = (1 - reg_param) Σ_c + reg_param · I`; scores `-½ (x-μ_c)ᵀ Σ_c⁻¹ (x-μ_c) - ½ log|Σ_c| + log π_c`; a rank-deficient class covariance with `reg_param <- 0` is detected through the SVD (rank < `d`) and surfaced as `MlError::ConvergenceWarning` ("variables are collinear"); the pseudo-inverse is used.
- Both are `ClassifierMixin`s with `predict`, `predict_proba`, `predict_log_proba`, `decision_function`.

## 3.5 Gaussian processes: kernels, hyperparameters, inference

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

The `$struct` kernels of Section 3 are value types; they are *used* through a kernel handle: `GaussianProcessRegressor::new(kernel)` accepts any `K: GpKernel`. Composition is explicit (`KernelSum::new(a, b)`, `KernelProduct::new(a, b)`, `KernelExponentiation::new(a, p)`); operator sugar (`+`, `*`, `**`) on kernels is **not** defined here (operator overloading is outside this file's scope; see the operator convention in [`operations.md`](../../conventions/operations.md)).

**Inference** (`GaussianProcessRegressor`): `K = k(X, X) + alpha I`; `L = chol(K)`; `α = Lᵀ \ (L \ y)`; `μ(x*) = k(x*, X) α`; `σ²(x*) = k(x*,x*) - ‖L \ k(X, x*)‖²`; `log p(y|X,θ) = -½ yᵀα - Σ log L_ii - n/2 log 2π`. Hyperparameters are optimised by L-BFGS-B on the log-marginal-likelihood with analytic gradient `½ tr((ααᵀ - K⁻¹) ∂K/∂θ)`; `n_restarts_optimizer` restarts draw `log θ` uniformly in the bounds (first run starts at the initial value); `optimizer <- None` freezes `θ`. If Cholesky fails, jitter escalates `alpha · {1, 10, 100, 1000}`; after that `ERR_LINNB_NOT_POSITIVE_DEFINITE` is returned. `normalize_y <- true` standardises `y` and un-standardises `μ`, `σ`. `sample_y` draws from the posterior using `L_post = chol(Σ_post + 1e-10 I)`. Complexity: fit `O(n³ + n_opt · n² p)` (`p` hyperparameters, `n_opt` L-BFGS iterations), memory `O(n²)` in `$tier2_dram`.

`GaussianProcessClassifier` uses the **Laplace approximation** (Rasmussen & Williams Alg. 3.1/3.2): Newton iterations on the latent `f` (`max_iter_predict <- 100u`, convergence `|Δ log q| < 1e-10`), then the probit/logistic link integral for `predict_proba`. Multi-class `one_vs_rest` fits one `CompoundKernel` channel per class; `one_vs_one` fits `k(k-1)/2` binary GPs. `ASYNC` fan-out over classes via `fit_async`.

## 3.6 Cross-decomposition (PLS / CCA)

| Class | Algorithm | Notes |
| :--- | :--- | :--- |
| `PLSRegression` | NIPALS (deflation: `X` by its scores, `Y` by the `X`-score regression); `mode A`, `scale <- true` | single `y` with `n_components` extracted by PLS1; `coef_` is `[d, n_targets]` |
| `PLSCanonical` | NIPALS (`algorithm <- "nipals"`) or SVD (`"svd"`) | symmetric deflation; `mode A` |
| `CCA` | NIPALS in `mode B` (inner-loop normalisation `Y`-side by `(YᵀY)^{-1}`) | components are canonical variates |
| `PLSSVD` | one SVD of `XᵀY`; no deflation | fastest, no iterations |

Convergence of the NIPALS inner loop: `‖t_new - t_old‖² / ‖t_new‖² < tol <- 1e-6` or `max_iter <- 500u`; failure sets `MlError::ConvergenceWarning`. `n_components <= min(n_samples, d)` (`PLSRegression`) / `min(n, d, n_targets)` (`PLSCanonical`, `CCA`, `PLSSVD`), else `MlError::InvalidParameterError`.

## 3.7 `$IterativeSolverFSM`: usage contract

Every iterative solver in this file (coordinate descent, LARS correction steps, SMO, L-BFGS, SGD epochs, NIPALS, Newton for GP classification) is wrapped by the same `$stmac: $IterativeSolverFSM`: the solver instantiates the FSM at `fit`, reports `iter` and `dual_gap` through `$state_sol_stepping`, `step_size` through `$state_sol_line_search`, and exits in `$state_sol_converged` (records `n_iter_`) or `$state_sol_max_iter_warn`. The FSM is the *only* place where `MlError::ConvergenceWarning` (`E9601`) is produced; `strict_convergence <- true` converts the warning into an `Err`. Each state is its own `$struct` (`E4001`), as listed above.

---

# 4. REFERENCE: PARITY MAP, CONTRACTS, EDGE CASES, EXAMPLE, PERFORMANCE & MIGRATION

## 4.1 Cross-Language Parity Map

| Capability | C / C++ (libsvm / liblinear / mlpack) | Python (scikit-learn) | Rust (`linfa` / `smartcore`) | Java (LIBSVM / Smile / Tribuo) | Vetra `$std::ml::linear_model` / `svm` / `neighbors` / `gp` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Linear & GLM | `mlpack::LinearRegression`, `LARS` | `LinearRegression`, `Ridge`, `Lasso`, `LogisticRegression`, `TweedieRegressor` | `linfa-linear`, `linfa-logistic`, `elasticnet` | `OLS`, `RidgeRegression`, `LogisticRegression` | `LinearRegression`..`TweedieRegressor`, `IsotonicRegression` |
| SVM & Kernel Ridge | `libsvm`, `liblinear` | `SVC`, `LinearSVC`, `SVR`, `KernelRidge`, `Nystroem` | `linfa-svm` | `SVM`, `KernelMachine` | `SVC`, `NuSVC`, `LinearSVC`, `SVR`, `OneClassSVM`, `KernelRidge`, `RBFSampler`, `Nystroem` |
| Nearest Neighbors | `mlpack::KNN`, FLANN | `NearestNeighbors`, `KNeighbors*`, `LocalOutlierFactor`, `KernelDensity` | `linfa-nn` (`KdTree`, `BallTree`) | `KDTree`, `KNN` | `NearestNeighbors`, `KNeighbors*`, `LocalOutlierFactor`, `KernelDensity` (`$tree` + `$graph`) |
| Naive Bayes & LDA/QDA | `mlpack::NaiveBayes` | `GaussianNB`..`CategoricalNB`, `LinearDiscriminantAnalysis` | `linfa-bayes` | `NaiveBayes`, `LDA`, `QDA` | `GaussianNB`..`CategoricalNB`, `LinearDiscriminantAnalysis`, `QuadraticDiscriminantAnalysis` |
| Regularisation paths & kernel approximation | `glmnet`, `Eigen::Spectra` | `lasso_path`, `lars_path`, `Nystroem`, `RBFSampler` | `linfa-kernel` | custom | `lasso_path`, `enet_path`, `lars_path`, `Nystroem`, `RBFSampler`, `PolynomialCountSketch` |
| Gaussian Processes & PLS | `libgp` | `GaussianProcessRegressor`, `PLSRegression`, `CCA` | `friedrich` | `GaussianProcessRegression` | `GaussianProcessRegressor`, `GaussianProcessClassifier`, `PLSRegression`, `CCA` |

## 4.2 Contract Matrix

| Component | Fit Complexity | Predict Complexity | Ownership & State | Thread-Safety |
| :--- | :--- | :--- | :--- | :--- |
| `LinearRegression` / `Ridge` | `O(n d²)` (SVD/Cholesky) or `O(k · nnz)` (CG) | `O(m d)` | Owns `coef_`, `intercept_` | `fit` `&mut self`; `predict` concurrent-safe |
| `Lasso` / `ElasticNet` | `O(iters · n d)` (coordinate descent) | `O(m d)` | Owns sparse/dense `coef_` | `fit` `&mut self`; `predict` concurrent-safe |
| `LogisticRegression` (`lbfgs`) | `O(iters · n d · C)` | `O(m d C)` | Owns `coef_`, `classes_` | `fit` `&mut self`; `predict_proba` concurrent-safe |
| `SVC` / `SVR` (SMO) | `O(n² d)` to `O(n³ d)` | `O(n_sv · d)` | Owns `support_vectors_`, `dual_coef_` | `fit` `&mut self`; `predict` concurrent-safe |
| `NearestNeighbors` (`$tree`) | `O(n log n)` (`KDTree`/`BallTree` build) | `O(m log n)` (low `d`); `O(m n d)` (high `d`) | Owns `$tree[SpatialNeighborLeaf]` & `$graph[NeighborEdge]` | Concurrent `kneighbors` safe |
| `SVC` precomputed / `Nystroem` | `O(n² d)` Gram + SMO | `O(m n_sv)` / `O(m n_comp d)` | Gram in `$tier2_dram` (`8 n²` bytes) | `fit` `&mut self`; `transform` concurrent-safe |
| `LocalOutlierFactor` | `O(n log n)` index + `O(n k)` lrd | `O(m log n + m k)` (`novelty`) | owns index + `negative_outlier_factor_` | `score_samples` concurrent-safe |
| `GaussianProcessRegressor` | `O(n³)` (Cholesky of `K + alpha I`) | `O(m n)` mean, `O(m n²)` std/cov | Owns Cholesky factor `L_`, `alpha_` | Concurrent `predict` safe |

## 4.3 Edge Cases & Numerical Stability

1. **Feature scaling for SVM, Ridge, Lasso, SGD & KNN**: unscaled features with differing magnitudes distort `rbf` kernels (`gamma="scale"`), L1/L2 penalties, and Euclidean neighbor distances; always precede with `StandardScaler` inside a `Pipeline`.
2. **`SVC(probability: true)`**: fits internal 5-fold Platt sigmoid calibration on `decision_function`, adding ~5× fit cost and requiring at least 2 samples per class; `predict_proba` can slightly disagree with `predict` on boundary points.
3. **`GaussianProcessRegressor` Cholesky jitter**: ill-conditioned kernels (e.g., duplicate `X` rows with `alpha = 0`) cause non-SPD kernel matrices; keep `alpha >= 1e-10` or include `WhiteKernel` in `GpKernel`.
4. **`MultinomialNB` & `ComplementNB` non-negativity**: negative feature values in `X` are invalid for multinomial counts/TF-IDF and return `ERR_LINNB_NEGATIVE_FEATURE`.
5. **`RadiusNeighborsClassifier` empty neighborhood**: if a test point has zero neighbors within `radius`, `predict` returns `LinearNeighborsError::ERR_LINNB_EMPTY_NEIGHBORHOOD` unless `outlier_label` is configured.
6. **`$IterativeSolverFSM` convergence**: when `max_iter` is reached before `dual_gap <= tol`, the FSM transitions to `$state_sol_max_iter_warn` (`MlError::ConvergenceWarning`, `E9601`, is an `Err` only if `strict_convergence: true`).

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

## 4.6 Additional edge cases and invariants (continues the numbering of 4.3)

7. **Duplicate rows and zero distances**: `KNeighbors*` with `weights <- "distance"` gives all weight to exact-match neighbours (weight `1`, others `0`); `LocalOutlierFactor` floors the mean reach distance at `1e-10` so duplicated clusters do not produce `inf`/`NaN` scores.
8. **`Ridge` with `fit_intercept <- true` and sparse `X`**: the intercept is handled by an implicit centering operator (never densifying `X`); `solver <- "cholesky"` with sparse `X` is rejected with `ERR_LINNB_SOLVER_PENALTY_MISMATCH` (use `sparse_cg`, `lsqr`, `sag`, `saga`).
9. **`LogisticRegression(liblinear)` penalises the intercept** (a quirk of the upstream solver); `lbfgs`/`saga`/`sag`/`newton-cholesky` do not. The doc of `intercept_scaling` applies to `liblinear` only. Results therefore differ across solvers by design.
10. **`SVC` `max_iter <- -1`** means no limit; with `cache_size` too small the solver thrashes (each cache miss recomputes a kernel row `O(n d)`); size the cache to hold at least `2 · n · 8` bytes per active row set.
11. **`GaussianProcessRegressor.predict(return_cov <- true)`** allocates an `m x m` matrix (`m` = test points) in `$tier2_dram`; for large `m` use `return_std <- true` (`O(m n)` memory) or `sample_y` in chunks. Requesting both flags is `MlError::InvalidParameterError`.
12. **`partial_fit` class discovery**: the first call must pass `classes` (all labels that will ever appear); later calls with an unseen label return `MlError::InvalidParameterError`.
13. **Thread-safety of fitted models**: `predict*`/`transform`/`kneighbors*` take `$self_ref` and are safe to call from any number of routines concurrently; `fit*`/`partial_fit` require exclusive access. `fit_async` borrows `X`/`y` for the lifetime of the returned `$handle`; the borrow checker rejects mutation of `X` until the handle is awaited or dropped (drop cancels cooperatively at the next `$yield`).
14. **`float32` inputs**: accepted by all estimators (upcast for accumulation, stored coefficients stay `float64`); `predict` returns `float64`.

## 4.7 Migration table: C / C++ / Java / Python / Rust -> Vetra

| Upstream | Vetra | Differences |
| :--- | :--- | :--- |
| scikit-learn `LinearRegression().fit(X, y)` | `LinearRegression::new(true, false).fit(&X, &y, None)?` | explicit `Result`; `positive` is a constructor argument |
| scikit-learn `lasso_path`, `enet_path`, `lars_path` | same names (1.3) | descending `alphas`; returns tuple instead of `Bunch` |
| scikit-learn `LogisticRegression(solver="saga", penalty="elasticnet", l1_ratio=0.5)` | `LogisticRegression::new("elasticnet", 1.0, "saga", 100u, Some(0.5), None)` | unsupported solver/penalty pair fails at `fit` with `ERR_LINNB_SOLVER_PENALTY_MISMATCH` |
| scikit-learn `SVC(kernel="precomputed")` | `SVC::new(C, "precomputed", ...)` + `PairwiseKernelOps::rbf_kernel` | Gram blocks supplied as `Mat[float64]` |
| libsvm `svm_train`/`svm_predict`, `svm_parameter` | `SVC` / `NuSVC` / `SVR` / `OneClassSVM` | same SMO + shrinking; `cache_size` in MiB; `eps` == `tol` |
| liblinear `train`/`predict` solver types `L2R_L2LOSS_SVC_DUAL`, `L1R_LR`, ... | `LinearSVC(penalty, loss, dual)`, `LogisticRegression(liblinear)` | solver type is derived from `(penalty, loss, dual)` |
| mlpack `LinearRegression`, `LARS`, `KNN`, `NaiveBayesClassifier`, `GMM` | corresponding classes here (GMM: [`std-ml-unsupervised-manifold-library.md`](std-ml-unsupervised-manifold-library.md)) | mlpack's `arma::mat` is column-major samples; Vetra `Mat` rows are samples |
| Smile (Java) `OLS.fit`, `LASSO.fit`, `SVM`, `KNN.fit`, `LDA.fit`, `GaussianProcessRegression.fit` | the estimators of Sections 1-3 | Smile returns immutable models; Vetra estimators are mutable `fit(&mut self)` objects |
| Tribuo `LinearSGDTrainer`, `LibSVMClassificationTrainer` | `SGDClassifier`, `SVC` | provenance tracking = `get_params()` + `random_state_` |
| `linfa-linear::LinearRegression`, `linfa-logistic`, `linfa-svm`, `linfa-nn::KdTree`, `linfa-bayes::GaussianNb` | `LinearRegression`, `LogisticRegression`, `SVC`, `NearestNeighbors`, `GaussianNB` | `linfa` params builders -> constructor defaults; `fit` returns `Result` in both |
| `smartcore::linear::lasso`, `smartcore::svm::svc`, `smartcore::neighbors::KNNClassifier` | same estimators | `smartcore` generics over float type -> `float64` here, `float32` accepted |
| SciPy `scipy.optimize.nnls`, `scipy.spatial.cKDTree.query` | `LinearRegression(positive <- true)`, `KDTree.query` | |
| NumPy `np.linalg.lstsq` | `LinearRegression` (SVD) | `rank_`, `singular_` mirror `lstsq`'s outputs |
