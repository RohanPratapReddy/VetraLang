# ML PACKAGE MEMBER: CLUSTERING, GAUSSIAN MIXTURES, COVARIANCE, DECOMPOSITION, MANIFOLD & RANDOM PROJECTION ($std::ml::cluster, mixture, covariance, decomposition, manifold, random_projection)

- **NOTE**: Member #5 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-ml-library.md`](std-ml-library.md), `$default` scope). Builds directly atop [`ClusterVQ`](../math/std-advmath-combinatorics-prob-library.md), [`ClusterHierarchy`](../math/std-advmath-combinatorics-prob-library.md), [`GaussianMixtureKernel`](../math/std-advmath-combinatorics-prob-library.md), [`RandomizedSvdEngine`](../math/std-linalg-decompositions-solvers-library.md), [`NonNegativeMatrixSolvers`](../math/std-linalg-decompositions-solvers-library.md), and [`AffinityGraphBuilder`](../core/std-algo-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (error band)**: this document owns `ClusterManifoldError` (`@error_band("E9570..E9599")`). The ML runtime band `E9600..E9699` is fully allocated (`MlError` `E9600..E9619`, `TreeEnsembleError` `E9620..E9639`, `QuantError` `E9640..E9659`, `MlEvalError` `E9660..E9669`, `FlowchartLibError` `E9670..E9689`, `LinearNeighborsError` `E9690..E9699`); the nearest free slice in the adjacent accelerator-gate band was claimed instead (`PENDING CONVENTION R2-E4-01`, Section 0.2). `MlError::NotFittedError` (`E9600`) remains the shared "estimator not fitted" error and is *wrapped* by `ERR_CLM_NOT_FITTED`.

---

## TABLE OF CONTENTS

0. Foundations: execution classes, error enum, shared parameter vocabulary, numerics and determinism
1. Clustering, biclustering and Gaussian mixture models (`$std::ml::cluster`, `mixture`)
2. Covariance (2.1), decomposition (2.2), manifold learning and random projection (2.3)
3. State machine and `$export`
4. Reference addendum: parity map, contract matrix, edge cases, worked examples, migration table, tests and benchmarks

---

# 0. FOUNDATIONS

## 0.1 Execution classes of the whole package

Every estimator in this document is a CPU/accelerator compute kernel. No call in this package is a `SYNC-GATE`; no call blocks a `$routine`. The classes are:

| Operation | Class | Why | `*_async` twin |
| :--- | :--- | :--- | :--- |
| `fit`, `fit_predict`, `fit_transform` of every estimator when `n_jobs != 1` or `n * d >= 2^22` (`PARALLEL_FIT_THRESHOLD`) | `ASYNC` (returns `$handle[Result[Self, ClusterManifoldError]]` from `fit_async`; the blocking-looking `fit` is `fit_async(..).$await`) | work is chunked into `$worker_pool` tasks (row blocks for distance sweeps, restarts for `n_init`, subproblems for dictionary codes) | `fit_async`, `fit_predict_async`, `fit_transform_async` |
| the same calls below the threshold with `n_jobs == Some(1)` | `COMPUTE` (runs on the caller, yields to the `$tc` every `4096` rows / `64` iterations) | not worth a task fan-out | n/a |
| `predict`, `transform`, `inverse_transform`, `score_samples`, `predict_proba`, `mahalanobis`, `decision_function` | `COMPUTE` (`ASYNC` only when `X` resides on `$tier1_vram`/`$tier5_storage` and must be staged; then the `_async` twin is used) | pure matrix kernels | `predict_async`, `transform_async` |
| `partial_fit` of `MiniBatchKMeans`, `IncrementalPCA`, `MiniBatchSparsePCA`, `MiniBatchNMF`, `MiniBatchDictionaryLearning`, `Birch`, `LatentDirichletAllocation` | `COMPUTE` per mini-batch (always yields before returning) | streaming update of owned buffers | `partial_fit_async` |
| Model save/load (`.vml`) | `ASYNC` | file I/O, see [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md) | n/a |

Cancellation: dropping the `$handle` of a `*_async` call cancels at the next iteration/restart/mini-batch boundary; the estimator stays in `$state_clu_init` and never exposes half-fitted attributes (a cancelled fit does not modify the trailing-underscore attributes).

## 0.2 Error enum (`ClusterManifoldError`, `E9570..E9599`)

> **PENDING CONVENTION (R2-E4-01)**: the ML runtime band `E9600..E9699` has no free slice left (see the NOTE above), so the registry post-pass must either widen the ML band or ratify `E9570..E9599` as the unsupervised-learning slice. Until then the numbers below are provisional but unique (claim recorded in the round-2 band-claims file).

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

Warnings (`max_iter` reached in default mode, `n_init` restarts disagreeing, dropped near-zero eigenvalues) are diagnostics of class `W_ML_*`, not enum variants (see `MlError::ConvergenceWarning`, [`std-ml-library.md`](std-ml-library.md)).

## 0.3 Shared parameter vocabulary

Vetra has no `int | float | str` union parameter, so scikit-learn's polymorphic arguments are split:

| scikit-learn argument | Vetra form |
| :--- | :--- |
| `n_init="auto"` | `str n_init <- "auto"` (`"auto"` = `1` for `k-means++` init, else `10`); numeric form `n_init_count: u32` overrides it |
| `n_components` float in `(0,1)` (PCA variance target) / `"mle"` | `Option[usize] n_components` plus `Option[float64] n_components_variance` plus `bool n_components_mle`; at most one is set (`ERR_CLM_INVALID_PARAM` otherwise) |
| `random_state: int | RandomState | None` | `Option[u64] random_state`; fixed seed => bit-reproducible independent of `n_jobs` (per-restart sub-seeds are `splitmix64(seed, restart_index)`, never derived from thread order) |
| `n_jobs: int | None` | `Option[usize] n_jobs`: `None` = all `$worker_pool` lanes the `$tc` grants, `Some(1)` = `COMPUTE` on the caller; `-1` is not accepted |
| `metric: str | callable` | `str metric` (`"euclidean"`, `"manhattan"`, `"cosine"`, `"chebyshev"`, `"minkowski"`, `"precomputed"`, ...) or `Option[Fn[float64(&$arr[float64], &$arr[float64])]] metric_fn`; metric names are those of `$std::algo::distance` ([`std-algo-library.md`](../core/std-algo-library.md)) |
| `connectivity: array | callable | None` | `Option[SparseMat[float64]] connectivity` (the `$graph` adjacency of a pre-built kNN graph) |
| `memory: str | Memory` | `Option[str] cache_dir` (hierarchy caching under a `$tier5_storage` directory) |
| `verbose: int` | `u8 verbose <- 0u` (`0` silent, `1` per-restart, `2` per-iteration via the `std-profiler` logging sink) |
| `copy: bool` | `bool copy <- true`; `false` allows in-place centering of the caller's `Mat` (the `Mat` must be `$mut`) |
| `sample_weight` | `Option[&$arr[float64]] sample_weight` on every `fit` that supports it (Section 0.4 matrix) |

Estimator-wide members inherited from `BaseEstimator` ([`std-ml-library.md`](std-ml-library.md) Section 2): `get_params`, `set_params`, `clone`, `n_features_in_`, `feature_names_in_`, `get_feature_names_out`, `set_output`, `__sklearn_tags__` equivalent `tags()`. They are not repeated per class; every class below lists only its own attributes and methods.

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

## 0.4 Capability matrix (missing values, sparse input, `sample_weight`, out-of-sample)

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

## 0.5 Numerics and determinism

- Distance and covariance accumulation uses `float64` with pairwise (cascade) summation; the squared-distance expansion `||x||^2 - 2 x.c + ||c||^2` is clamped at `0.0` and recomputed exactly for points whose computed distance is `< 1e-10 * ||x||^2` (avoids negative inertia from cancellation).
- Eigen/SVD problems delegate to [`std-linalg-decompositions-solvers-library.md`](../math/std-linalg-decompositions-solvers-library.md); eigenvector signs are fixed by `svd_flip`: the entry of largest absolute value in each component is positive (`u_based_decision` is not exposed; the deterministic variant is always used), so `PCA.components_` is reproducible across x86-64/ARM64/GPU.
- Floating-point reductions that cross `$worker_pool` tasks are combined in a fixed tree order (task index), so results are bit-identical for any `n_jobs` given the same `random_state`; GPU (`$tier1_vram`) kernels are deterministic only with `deterministic: true` in `ComputeOptions` (atomics replaced by segmented reductions).
- `float32` input is computed in `float32` for GEMM-heavy steps (distance blocks, transforms) with `float64` accumulators; attributes (`cluster_centers_`, `components_`) keep the input dtype, `explained_variance_` etc. are always `float64`.

---

# 1. CLUSTERING, BICLUSTERING & GAUSSIAN MIXTURE MODELS (`$std::ml::cluster`, `mixture`)

Common clusterer surface (`ClusterMixin`): `fit_predict(&Mat[float64] X, ...) -> $arr[i64]` is defined on every clusterer (it is `fit(X).labels_` for transductive models; for inductive models it equals `fit(X).predict(X)`). Labels are `i64`; the noise label is `-1`. Every class below exposes `n_features_in_: usize` and `feature_names_in_: Option[$arr[str]]`.

```vetra
$cls: "KMeans" {
    $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_; $field: float64 inertia_; $field: u32 n_iter_;
    $field: usize n_features_in_; $field: Option[$arr[str]] feature_names_in_;
    $mtd: "new"(usize n_clusters <- 8u, str init <- "k-means++", str n_init <- "auto", u32 max_iter <- 300u, float64 tol <- 1e-4,
                u8 verbose <- 0u, Option[u64] random_state <- None, bool copy_x <- true, str algorithm <- "lloyd") -> KMeans;
    $mtd: "fit"($self_mut, &Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[KMeans, ClusterManifoldError];
    $mtd: "fit_predict"($self_mut, &Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];     # (m, k) distances to centers
    $mtd: "score"($self_ref, &Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[float64, ClusterManifoldError]; # -inertia on X
    $mtd: "get_feature_names_out"($self_ref) -> $arr[str];                                           # "kmeans0".."kmeans{k-1}"
    $mtd: "fit_async"($self_mut, &Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> $handle[Result[KMeans, ClusterManifoldError]];
}

$cls: "MiniBatchKMeans" {
    $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_; $field: float64 inertia_; $field: u32 n_iter_; $field: u64 n_steps_;
    $mtd: "new"(usize n_clusters <- 8u, str init <- "k-means++", u32 max_iter <- 100u, usize batch_size <- 1024u, u8 verbose <- 0u,
                bool compute_labels <- true, Option[u64] random_state <- None, float64 tol <- 0.0, u32 max_no_improvement <- 10u,
                Option[usize] init_size <- None, str n_init <- "auto", float64 reassignment_ratio <- 0.01) -> MiniBatchKMeans;
    $mtd: "fit"($self_mut, &Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[MiniBatchKMeans, ClusterManifoldError];
    $mtd: "partial_fit"($self_mut, &Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[MiniBatchKMeans, ClusterManifoldError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "score"($self_ref, &Mat[float64] X) -> Result[float64, ClusterManifoldError];
}

$cls: "BisectingKMeans" {
    $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_; $field: float64 inertia_;
    $mtd: "new"(usize n_clusters <- 8u, str init <- "random", u32 n_init <- 1u, Option[u64] random_state <- None, u32 max_iter <- 300u,
                u8 verbose <- 0u, float64 tol <- 1e-4, bool copy_x <- true, str algorithm <- "lloyd",
                str bisecting_strategy <- "biggest_inertia") -> BisectingKMeans;          # "biggest_inertia" | "largest_cluster"
    $mtd: "fit"($self_mut, &Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[BisectingKMeans, ClusterManifoldError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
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
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[AffinityPropagation, ClusterManifoldError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "fit_predict"($self_mut, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
}

$cls: "MeanShift" {
    $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_; $field: u32 n_iter_;
    $mtd: "new"(Option[float64] bandwidth <- None, Option[Mat[float64]] seeds <- None, bool bin_seeding <- false, u32 min_bin_freq <- 1u,
                bool cluster_all <- true, Option[usize] n_jobs <- None, u32 max_iter <- 300u) -> MeanShift;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[MeanShift, ClusterManifoldError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
}

$cls: "SpectralClustering" {
    $field: $graph[AffinityEdge] affinity_graph_; $field: $arr[i64] labels_; $field: Mat[float64] affinity_matrix_;
    $mtd: "new"(usize n_clusters <- 8u, str eigen_solver <- "arpack", Option[usize] n_components <- None, Option[u64] random_state <- None,
                u32 n_init <- 10u, float64 gamma <- 1.0, str affinity <- "rbf", u32 n_neighbors <- 10u, float64 eigen_tol <- 0.0,
                str assign_labels <- "kmeans", u32 degree <- 3u, float64 coef0 <- 1.0, Option[usize] n_jobs <- None, u8 verbose <- 0u) -> SpectralClustering;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[SpectralClustering, ClusterManifoldError];
    $mtd: "fit_predict"($self_mut, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
}

$cls: "SpectralBiclustering" {
    $field: $graph[AffinityEdge] bipartite_graph_; $field: $arr[i64] row_labels_; $field: $arr[i64] column_labels_;
    $field: Mat[bool] rows_; $field: Mat[bool] columns_;
    $mtd: "new"(usize n_clusters <- 3u, str method <- "bistochastic", usize n_components <- 6u, usize n_best <- 3u, str svd_method <- "randomized",
                Option[usize] n_svd_vecs <- None, bool mini_batch <- false, str init <- "k-means++", u32 n_init <- 10u, Option[u64] random_state <- None) -> SpectralBiclustering;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[SpectralBiclustering, ClusterManifoldError];
    $mtd: "get_indices"($self_ref, usize i) -> ($arr[usize] row_indices, $arr[usize] column_indices);
    $mtd: "get_shape"($self_ref, usize i) -> (usize, usize);
    $mtd: "get_submatrix"($self_ref, usize i, &Mat[float64] data) -> Mat[float64];
}

$cls: "SpectralCoclustering" {
    $field: $graph[AffinityEdge] bipartite_graph_; $field: $arr[i64] row_labels_; $field: $arr[i64] column_labels_;
    $field: Mat[bool] rows_; $field: Mat[bool] columns_;
    $mtd: "new"(usize n_clusters <- 3u, str svd_method <- "randomized", Option[usize] n_svd_vecs <- None, bool mini_batch <- false,
                str init <- "k-means++", u32 n_init <- 10u, Option[u64] random_state <- None) -> SpectralCoclustering;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[SpectralCoclustering, ClusterManifoldError];
    $mtd: "get_indices"($self_ref, usize i) -> ($arr[usize] row_indices, $arr[usize] column_indices);
    $mtd: "get_shape"($self_ref, usize i) -> (usize, usize);
    $mtd: "get_submatrix"($self_ref, usize i, &Mat[float64] data) -> Mat[float64];
}

$cls: "AgglomerativeClustering" {
    $field: $tree[DendrogramNode] dendrogram_tree_; $field: $arr[i64] labels_; $field: Mat[i64] children_; $field: usize n_clusters_;
    $field: usize n_leaves_; $field: usize n_connected_components_; $field: Option[$arr[float64]] distances_;
    $mtd: "new"(Option[usize] n_clusters <- Some(2u), str metric <- "euclidean", Option[str] cache_dir <- None, Option[SparseMat[float64]] connectivity <- None,
                str compute_full_tree <- "auto", str linkage <- "ward", Option[float64] distance_threshold <- None, bool compute_distances <- false) -> AgglomerativeClustering;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[AgglomerativeClustering, ClusterManifoldError];
    $mtd: "fit_predict"($self_mut, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
}

$cls: "FeatureAgglomeration" {
    $field: $tree[DendrogramNode] dendrogram_tree_; $field: $arr[i64] labels_; $field: usize n_clusters_; $field: Mat[i64] children_;
    $mtd: "new"(Option[usize] n_clusters <- Some(2u), str metric <- "euclidean", Option[str] cache_dir <- None, Option[SparseMat[float64]] connectivity <- None,
                str compute_full_tree <- "auto", str linkage <- "ward", str pooling_func <- "mean", Option[float64] distance_threshold <- None,
                bool compute_distances <- false) -> FeatureAgglomeration;       # pooling_func: "mean" | "median" | "max" | "min"
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[FeatureAgglomeration, ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] Xt) -> Result[Mat[float64], ClusterManifoldError];
}

$cls: "DBSCAN" {
    $field: $graph[ReachabilityEdge] neighbor_graph_; $field: $arr[i64] labels_; $field: $arr[usize] core_sample_indices_; $field: Mat[float64] components_;
    $mtd: "new"(float64 eps <- 0.5, usize min_samples <- 5u, str metric <- "euclidean", str algorithm <- "auto", usize leaf_size <- 30u,
                Option[float64] p <- None, Option[usize] n_jobs <- None) -> DBSCAN;    # algorithm: "auto" | "ball_tree" | "kd_tree" | "brute"
    $mtd: "fit"($self_mut, &Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[DBSCAN, ClusterManifoldError];
    $mtd: "fit_predict"($self_mut, &Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> Result[$arr[i64], ClusterManifoldError];
}

$cls: "HDBSCAN" {
    $field: $tree[CondensedTreeNode] condensed_tree_; $field: $graph[ReachabilityEdge] mst_graph_; $field: $arr[i64] labels_;
    $field: $arr[float64] probabilities_; $field: $arr[float64] cluster_persistence_; $field: Option[Mat[float64]] centroids_; $field: Option[Mat[float64]] medoids_;
    $mtd: "new"(usize min_cluster_size <- 5u, Option[usize] min_samples <- None, float64 cluster_selection_epsilon <- 0.0, Option[usize] max_cluster_size <- None,
                str metric <- "euclidean", float64 alpha <- 1.0, str algorithm <- "auto", usize leaf_size <- 40u, str cluster_selection_method <- "eom",
                bool allow_single_cluster <- false, bool store_centers <- false, Option[usize] n_jobs <- None) -> HDBSCAN;     # method: "eom" | "leaf"
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[HDBSCAN, ClusterManifoldError];
    $mtd: "fit_predict"($self_mut, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "dbscan_clustering"($self_ref, float64 cut_distance, usize min_cluster_size <- 5u) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "approximate_predict"($self_ref, &Mat[float64] X_new) -> Result[($arr[i64], $arr[float64]), ClusterManifoldError]; # labels, strengths
}

$cls: "OPTICS" {
    $field: $graph[ReachabilityEdge] reachability_graph_; $field: $arr[i64] labels_; $field: $arr[float64] reachability_; $field: $arr[usize] ordering_;
    $field: $arr[float64] core_distances_; $field: $arr[(usize, usize)] cluster_hierarchy_;
    $mtd: "new"(usize min_samples <- 5u, float64 max_eps <- 1e308, str metric <- "minkowski", float64 p <- 2.0, str cluster_method <- "xi",
                Option[float64] eps <- None, float64 xi <- 0.05, bool predecessor_correction <- true, Option[float64] min_cluster_size <- None,
                str algorithm <- "auto", usize leaf_size <- 30u, Option[usize] n_jobs <- None) -> OPTICS;   # cluster_method: "xi" | "dbscan"
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[OPTICS, ClusterManifoldError];
}

$cls: "Birch" {
    $field: $tree[CfTreeNode] cf_tree_; $field: Mat[float64] subcluster_centers_; $field: $arr[i64] labels_; $field: $arr[i64] subcluster_labels_; $field: Mat[float64] root_;
    $mtd: "new"(float64 threshold <- 0.5, usize branching_factor <- 50u, Option[usize] n_clusters <- Some(3u), bool compute_labels <- true) -> Birch;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[Birch, ClusterManifoldError];
    $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> Result[Birch, ClusterManifoldError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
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
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[GaussianMixture, ClusterManifoldError];
    $mtd: "fit_predict"($self_mut, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "score_samples"($self_ref, &Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];   # per-sample log-likelihood
    $mtd: "score"($self_ref, &Mat[float64] X) -> Result[float64, ClusterManifoldError];                 # mean log-likelihood
    $mtd: "bic"($self_ref, &Mat[float64] X) -> Result[float64, ClusterManifoldError];
    $mtd: "aic"($self_ref, &Mat[float64] X) -> Result[float64, ClusterManifoldError];
    $mtd: "n_parameters"($self_ref) -> usize;
    $mtd: "sample"($self_ref, usize n_samples <- 1u, Option[u64] random_state <- None) -> Result[(Mat[float64] X, $arr[i64] y), ClusterManifoldError];
}

$cls: "BayesianGaussianMixture" {
    $field: $arr[float64] weights_; $field: Mat[float64] means_; $field: Tensor[float64] covariances_; $field: Tensor[float64] precisions_;
    $field: ($arr[float64], $arr[float64]) weight_concentration_; $field: $arr[float64] mean_precision_; $field: $arr[float64] degrees_of_freedom_;
    $field: bool converged_; $field: u32 n_iter_; $field: float64 lower_bound_;
    $mtd: "new"(usize n_components <- 1u, str covariance_type <- "full", float64 tol <- 1e-3, float64 reg_covar <- 1e-6, u32 max_iter <- 100u, u32 n_init <- 1u,
                str init_params <- "kmeans", str weight_concentration_prior_type <- "dirichlet_process", Option[float64] weight_concentration_prior <- None,
                Option[float64] mean_precision_prior <- None, Option[$arr[float64]] mean_prior <- None, Option[float64] degrees_of_freedom_prior <- None,
                Option[Tensor[float64]] covariance_prior <- None, Option[u64] random_state <- None, bool warm_start <- false, u8 verbose <- 0u) -> BayesianGaussianMixture;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[BayesianGaussianMixture, ClusterManifoldError];
    $mtd: "fit_predict"($self_mut, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "score_samples"($self_ref, &Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];
    $mtd: "score"($self_ref, &Mat[float64] X) -> Result[float64, ClusterManifoldError];
    $mtd: "sample"($self_ref, usize n_samples <- 1u) -> Result[(Mat[float64] X, $arr[i64] y), ClusterManifoldError];
}
```

## 1.1 Algorithm notes and complexity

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

# 2. COVARIANCE, DECOMPOSITION, MANIFOLD & RANDOM PROJECTION (`$std::ml::covariance`, `decomposition`, `manifold`, `random_projection`)

## 2.1 Covariance & robust outlier envelopes (`$std::ml::covariance`)

```vetra
$cls: "EmpiricalCovariance" {
    $field: Mat[float64] covariance_; $field: Mat[float64] precision_; $field: $arr[float64] location_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false) -> EmpiricalCovariance;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[EmpiricalCovariance, ClusterManifoldError];
    $mtd: "mahalanobis"($self_ref, &Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];     # squared distances
    $mtd: "score"($self_ref, &Mat[float64] X_test) -> Result[float64, ClusterManifoldError];             # mean log-likelihood of X_test
    $mtd: "error_norm"($self_ref, &Mat[float64] comp_cov, str norm <- "frobenius", bool scaling <- true, bool squared <- true) -> float64;
    $mtd: "get_precision"($self_ref) -> Mat[float64];
}
$cls: "EllipticEnvelope" {
    $field: float64 offset_; $field: Mat[float64] covariance_; $field: Mat[float64] precision_; $field: $arr[float64] location_; $field: $arr[bool] support_; $field: $arr[float64] dist_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false, Option[float64] support_fraction <- None, float64 contamination <- 0.1, Option[u64] random_state <- None) -> EllipticEnvelope;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[EllipticEnvelope, ClusterManifoldError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], ClusterManifoldError];             # +1 inlier, -1 outlier
    $mtd: "decision_function"($self_ref, &Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];
    $mtd: "score_samples"($self_ref, &Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];
}
$cls: "GraphicalLasso" {
    $field: Mat[float64] covariance_; $field: Mat[float64] precision_; $field: $arr[float64] location_; $field: u32 n_iter_; $field: $arr[float64] costs_;
    $mtd: "new"(float64 alpha <- 0.01, str mode <- "cd", float64 covariance_tol <- 1e-4, float64 tol <- 1e-4, float64 enet_tol <- 1e-4, u32 max_iter <- 100u,
                u8 verbose <- 0u, bool assume_centered <- false, bool eps_to_alpha_shift <- false) -> GraphicalLasso;       # mode: "cd" | "lars"
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[GraphicalLasso, ClusterManifoldError];
}
$cls: "GraphicalLassoCV" {
    $field: float64 alpha_; $field: Mat[float64] precision_; $field: Mat[float64] covariance_; $field: $arr[float64] alphas_; $field: Mat[float64] cv_results_;
    $mtd: "new"(u32 alphas <- 4u, u32 n_refinements <- 4u, u32 cv <- 5u, float64 tol <- 1e-4, float64 enet_tol <- 1e-4, u32 max_iter <- 100u, str mode <- "cd",
                Option[usize] n_jobs <- None, u8 verbose <- 0u, bool eps_to_alpha_shift <- false, bool assume_centered <- false) -> GraphicalLassoCV;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[GraphicalLassoCV, ClusterManifoldError];
}
$cls: "LedoitWolf" {
    $field: float64 shrinkage_; $field: Mat[float64] covariance_; $field: Mat[float64] precision_; $field: $arr[float64] location_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false, usize block_size <- 1000u) -> LedoitWolf;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[LedoitWolf, ClusterManifoldError];
}
$cls: "MinCovDet" {
    $field: Mat[float64] covariance_; $field: $arr[bool] support_; $field: $arr[float64] location_; $field: $arr[float64] raw_location_; $field: Mat[float64] raw_covariance_; $field: $arr[float64] dist_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false, Option[float64] support_fraction <- None, Option[u64] random_state <- None) -> MinCovDet;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[MinCovDet, ClusterManifoldError];
    $mtd: "correct_covariance"($self_ref, &Mat[float64] data) -> Mat[float64];
    $mtd: "reweight_covariance"($self_mut, &Mat[float64] data) -> (Mat[float64], $arr[float64], $arr[bool]);
}
$cls: "OAS" {
    $field: float64 shrinkage_; $field: Mat[float64] covariance_; $field: Mat[float64] precision_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false) -> OAS;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[OAS, ClusterManifoldError];
}
$cls: "ShrunkCovariance" {
    $field: Mat[float64] covariance_; $field: Mat[float64] precision_;
    $mtd: "new"(bool store_precision <- true, bool assume_centered <- false, float64 shrinkage <- 0.1) -> ShrunkCovariance;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[ShrunkCovariance, ClusterManifoldError];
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

## 2.2 Decomposition & matrix factorization (`$std::ml::decomposition`)

```vetra
$cls: "PCA" {
    $field: Mat[float64] components_; $field: $arr[float64] explained_variance_; $field: $arr[float64] explained_variance_ratio_; $field: $arr[float64] singular_values_;
    $field: $arr[float64] mean_; $field: usize n_components_; $field: float64 noise_variance_; $field: usize n_samples_;
    $mtd: "new"(Option[usize] n_components <- None, Option[float64] n_components_variance <- None, bool n_components_mle <- false, bool copy <- true, bool whiten <- false,
                str svd_solver <- "auto", float64 tol <- 0.0, Option[u32] iterated_power <- None, u32 n_oversamples <- 10u,
                str power_iteration_normalizer <- "auto", Option[u64] random_state <- None) -> PCA;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[PCA, ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "get_covariance"($self_ref) -> Mat[float64];
    $mtd: "get_precision"($self_ref) -> Mat[float64];
    $mtd: "score_samples"($self_ref, &Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];   # probabilistic PCA log-likelihood
    $mtd: "score"($self_ref, &Mat[float64] X) -> Result[float64, ClusterManifoldError];
}
$cls: "IncrementalPCA" {
    $field: Mat[float64] components_; $field: $arr[float64] explained_variance_; $field: $arr[float64] explained_variance_ratio_; $field: $arr[float64] singular_values_;
    $field: $arr[float64] mean_; $field: $arr[float64] var_; $field: float64 noise_variance_; $field: usize n_samples_seen_;
    $mtd: "new"(Option[usize] n_components <- None, bool whiten <- false, bool copy <- true, Option[usize] batch_size <- None) -> IncrementalPCA;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[IncrementalPCA, ClusterManifoldError];
    $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> Result[IncrementalPCA, ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "KernelPCA" {
    $field: Mat[float64] eigenvectors_; $field: $arr[float64] eigenvalues_; $field: Mat[float64] dual_coef_; $field: Mat[float64] X_transformed_fit_; $field: Mat[float64] X_fit_;
    $mtd: "new"(Option[usize] n_components <- None, str kernel <- "linear", Option[float64] gamma <- None, u32 degree <- 3u, float64 coef0 <- 1.0, float64 alpha <- 1.0,
                bool fit_inverse_transform <- false, str eigen_solver <- "auto", float64 tol <- 0.0, Option[u32] max_iter <- None, Option[u32] iterated_power <- None,
                bool remove_zero_eig <- false, Option[u64] random_state <- None, bool copy_x <- true, Option[usize] n_jobs <- None) -> KernelPCA;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[KernelPCA, ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];   # needs fit_inverse_transform
}
$cls: "SparsePCA" {
    $field: Mat[float64] components_; $field: $arr[float64] error_; $field: $arr[float64] mean_; $field: u32 n_iter_;
    $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0, float64 ridge_alpha <- 0.01, u32 max_iter <- 1000u, float64 tol <- 1e-8, str method <- "lars",
                Option[usize] n_jobs <- None, Option[Mat[float64]] u_init <- None, Option[Mat[float64]] v_init <- None, u8 verbose <- 0u, Option[u64] random_state <- None) -> SparsePCA;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[SparsePCA, ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "MiniBatchSparsePCA" {
    $field: Mat[float64] components_; $field: $arr[float64] mean_; $field: u32 n_iter_; $field: u64 n_steps_;
    $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0, float64 ridge_alpha <- 0.01, u32 max_iter <- 100u, usize batch_size <- 3u, str method <- "lars",
                Option[usize] n_jobs <- None, u8 verbose <- 0u, bool shuffle <- true, Option[u64] random_state <- None, float64 tol <- 1e-3, u32 max_no_improvement <- 10u) -> MiniBatchSparsePCA;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[MiniBatchSparsePCA, ClusterManifoldError];
    $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> Result[MiniBatchSparsePCA, ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "TruncatedSVD" {
    $field: Mat[float64] components_; $field: $arr[float64] explained_variance_; $field: $arr[float64] explained_variance_ratio_; $field: $arr[float64] singular_values_;
    $mtd: "new"(usize n_components <- 2u, str algorithm <- "randomized", u32 n_iter <- 5u, u32 n_oversamples <- 10u, str power_iteration_normalizer <- "auto",
                Option[u64] random_state <- None, float64 tol <- 0.0) -> TruncatedSVD;
    $mtd: "fit"($self_mut, &SparseMat[float64] X) -> Result[TruncatedSVD, ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &SparseMat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &SparseMat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] Xt) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "NMF" {
    $field: Mat[float64] components_; $field: float64 reconstruction_err_; $field: usize n_components_; $field: u32 n_iter_;
    $mtd: "new"(Option[usize] n_components <- None, str init <- "nndsvda", str solver <- "cd", str beta_loss <- "frobenius", float64 tol <- 1e-4, u32 max_iter <- 200u,
                Option[u64] random_state <- None, float64 alpha_w <- 0.0, float64 alpha_h <- 0.0, float64 l1_ratio <- 0.0, u8 verbose <- 0u, bool shuffle <- false) -> NMF;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[NMF, ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &Mat[float64] X, Option[Mat[float64]] w_init <- None, Option[Mat[float64]] h_init <- None) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] W) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "MiniBatchNMF" {
    $field: Mat[float64] components_; $field: float64 reconstruction_err_; $field: u32 n_iter_; $field: u64 n_steps_;
    $mtd: "new"(Option[usize] n_components <- None, str init <- "nndsvda", usize batch_size <- 1024u, str beta_loss <- "frobenius", float64 tol <- 1e-4, u32 max_no_improvement <- 10u,
                u32 max_iter <- 200u, float64 alpha_w <- 0.0, float64 alpha_h <- 0.0, float64 l1_ratio <- 0.0, bool fresh_restarts <- false, float64 forget_factor <- 0.7,
                bool transform_max_iter_default <- true, Option[u64] random_state <- None, u8 verbose <- 0u) -> MiniBatchNMF;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[MiniBatchNMF, ClusterManifoldError];
    $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> Result[MiniBatchNMF, ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] W) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "FastICA" {
    $field: Mat[float64] components_; $field: Mat[float64] mixing_; $field: $arr[float64] mean_; $field: Mat[float64] whitening_; $field: u32 n_iter_;
    $mtd: "new"(Option[usize] n_components <- None, str algorithm <- "parallel", str whiten <- "unit-variance", str fun <- "logcosh", float64 fun_alpha <- 1.0,
                u32 max_iter <- 200u, float64 tol <- 1e-4, Option[Mat[float64]] w_init <- None, Option[u64] random_state <- None) -> FastICA;
                # whiten: "unit-variance" | "arbitrary-variance" | "none"; fun: "logcosh" | "exp" | "cube"
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[FastICA, ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X, bool copy <- true) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X, bool copy <- true) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "FactorAnalysis" {
    $field: Mat[float64] components_; $field: $arr[float64] noise_variance_; $field: $arr[float64] loglike_; $field: $arr[float64] mean_; $field: u32 n_iter_;
    $mtd: "new"(Option[usize] n_components <- None, float64 tol <- 1e-2, bool copy <- true, u32 max_iter <- 1000u, Option[$arr[float64]] noise_variance_init <- None,
                str svd_method <- "randomized", u32 iterated_power <- 3u, Option[str] rotation <- None, Option[u64] random_state <- None) -> FactorAnalysis;  # rotation: "varimax" | "quartimax"
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[FactorAnalysis, ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "get_covariance"($self_ref) -> Mat[float64];
    $mtd: "get_precision"($self_ref) -> Mat[float64];
    $mtd: "score_samples"($self_ref, &Mat[float64] X) -> Result[$arr[float64], ClusterManifoldError];
    $mtd: "score"($self_ref, &Mat[float64] X) -> Result[float64, ClusterManifoldError];
}
$cls: "DictionaryLearning" {
    $field: Mat[float64] components_; $field: $arr[float64] error_; $field: u32 n_iter_;
    $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0, u32 max_iter <- 1000u, float64 tol <- 1e-8, str fit_algorithm <- "lars",
                str transform_algorithm <- "omp", Option[usize] transform_n_nonzero_coefs <- None, Option[float64] transform_alpha <- None, Option[usize] n_jobs <- None,
                Option[Mat[float64]] code_init <- None, Option[Mat[float64]] dict_init <- None, u8 verbose <- 0u, Option[u64] random_state <- None,
                bool positive_code <- false, bool positive_dict <- false, u32 transform_max_iter <- 1000u) -> DictionaryLearning;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[DictionaryLearning, ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "MiniBatchDictionaryLearning" {
    $field: Mat[float64] components_; $field: u32 n_iter_; $field: u64 n_steps_;
    $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0, u32 max_iter <- 1000u, usize batch_size <- 256u, str fit_algorithm <- "lars",
                Option[usize] n_jobs <- None, Option[Mat[float64]] dict_init <- None, u8 verbose <- 0u, bool shuffle <- true, Option[u64] random_state <- None,
                str transform_algorithm <- "omp", Option[usize] transform_n_nonzero_coefs <- None, Option[float64] transform_alpha <- None, bool positive_code <- false,
                bool positive_dict <- false, u32 transform_max_iter <- 1000u, float64 tol <- 1e-3, u32 max_no_improvement <- 10u) -> MiniBatchDictionaryLearning;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[MiniBatchDictionaryLearning, ClusterManifoldError];
    $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> Result[MiniBatchDictionaryLearning, ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "SparseCoder" {
    $mtd: "new"(&Mat[float64] dictionary, str transform_algorithm <- "omp", Option[usize] transform_n_nonzero_coefs <- None, Option[float64] transform_alpha <- None,
                bool split_sign <- false, Option[usize] n_jobs <- None, bool positive_code <- false, u32 transform_max_iter <- 1000u) -> SparseCoder;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "LatentDirichletAllocation" {
    $field: Mat[float64] components_; $field: Mat[float64] exp_dirichlet_component_; $field: float64 bound_; $field: u32 n_batch_iter_; $field: u32 n_iter_; $field: u32 n_features_in_;
    $mtd: "new"(usize n_components <- 10u, Option[float64] doc_topic_prior <- None, Option[float64] topic_word_prior <- None, str learning_method <- "batch",
                float64 learning_decay <- 0.7, float64 learning_offset <- 10.0, u32 max_iter <- 10u, usize batch_size <- 128u, u32 evaluate_every <- -1,
                u64 total_samples <- 1000000u, float64 perp_tol <- 1e-1, float64 mean_change_tol <- 1e-3, u32 max_doc_update_iter <- 100u,
                Option[usize] n_jobs <- None, u8 verbose <- 0u, Option[u64] random_state <- None) -> LatentDirichletAllocation;   # learning_method: "batch" | "online"
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[LatentDirichletAllocation, ClusterManifoldError];
    $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> Result[LatentDirichletAllocation, ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];     # (m, n_components) normalized doc-topic distributions
    $mtd: "score"($self_ref, &Mat[float64] X) -> Result[float64, ClusterManifoldError];              # approximate log-likelihood (ELBO)
    $mtd: "perplexity"($self_ref, &Mat[float64] X) -> Result[float64, ClusterManifoldError];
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

## 2.3 Manifold learning & Johnson-Lindenstrauss random projection (`$std::ml::manifold`, `random_projection`)

```vetra
$cls: "TSNE" {
    $field: $graph[ManifoldEdge] attraction_graph_; $field: Mat[float64] embedding_; $field: float64 kl_divergence_; $field: u32 n_iter_; $field: float64 learning_rate_;
    $mtd: "new"(usize n_components <- 2u, float64 perplexity <- 30.0, float64 early_exaggeration <- 12.0, str learning_rate <- "auto", u32 max_iter <- 1000u,
                u32 n_iter_without_progress <- 300u, float64 min_grad_norm <- 1e-7, str metric <- "euclidean", str init <- "pca", u8 verbose <- 0u,
                Option[u64] random_state <- None, str method <- "barnes_hut", float64 angle <- 0.5, Option[usize] n_jobs <- None) -> TSNE;
    $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[TSNE, ClusterManifoldError];
    $mtd: "fit_transform_async"($self_mut, &Mat[float64] X) -> $handle[Result[Mat[float64], ClusterManifoldError]];
}
$cls: "Isomap" {
    $field: $graph[ManifoldEdge] geodesic_graph_; $field: Mat[float64] embedding_; $field: Mat[float64] dist_matrix_; $field: usize n_components_;
    $mtd: "new"(u32 n_neighbors <- 5u, Option[float64] radius <- None, usize n_components <- 2u, str eigen_solver <- "auto", float64 tol <- 0.0, Option[u32] max_iter <- None,
                str path_method <- "auto", str neighbors_algorithm <- "auto", str metric <- "minkowski", float64 p <- 2.0, Option[usize] n_jobs <- None) -> Isomap;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[Isomap, ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "reconstruction_error"($self_ref) -> float64;
}
$cls: "LocallyLinearEmbedding" {
    $field: $graph[ManifoldEdge] knn_graph_; $field: Mat[float64] embedding_; $field: float64 reconstruction_error_;
    $mtd: "new"(u32 n_neighbors <- 5u, usize n_components <- 2u, float64 reg <- 1e-3, str eigen_solver <- "auto", float64 tol <- 1e-6, u32 max_iter <- 100u,
                str method <- "standard", float64 hessian_tol <- 1e-4, float64 modified_tol <- 1e-12, str neighbors_algorithm <- "auto",
                Option[u64] random_state <- None, Option[usize] n_jobs <- None) -> LocallyLinearEmbedding;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[LocallyLinearEmbedding, ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "MDS" {
    $field: Mat[float64] embedding_; $field: float64 stress_; $field: Mat[float64] dissimilarity_matrix_; $field: u32 n_iter_;
    $mtd: "new"(usize n_components <- 2u, bool metric <- true, u32 n_init <- 4u, u32 max_iter <- 300u, u8 verbose <- 0u, float64 eps <- 1e-3, Option[usize] n_jobs <- None,
                Option[u64] random_state <- None, str dissimilarity <- "euclidean", bool normalized_stress <- false) -> MDS;
    $mtd: "fit"($self_mut, &Mat[float64] X, Option[&Mat[float64]] init <- None) -> Result[MDS, ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &Mat[float64] X, Option[&Mat[float64]] init <- None) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "ClassicalMDS" {              # Torgerson scaling: eigen-decomposition of the double-centered squared distance matrix
    $field: Mat[float64] embedding_; $field: $arr[float64] eigenvalues_;
    $mtd: "new"(usize n_components <- 2u, str metric <- "euclidean") -> ClassicalMDS;
    $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "SpectralEmbedding" {
    $field: $graph[ManifoldEdge] affinity_graph_; $field: Mat[float64] embedding_; $field: Mat[float64] affinity_matrix_;
    $mtd: "new"(usize n_components <- 2u, str affinity <- "nearest_neighbors", Option[float64] gamma <- None, Option[u64] random_state <- None,
                Option[str] eigen_solver <- None, float64 eigen_tol <- 0.0, Option[u32] n_neighbors <- None, Option[usize] n_jobs <- None) -> SpectralEmbedding;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[SpectralEmbedding, ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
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
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[GaussianRandomProjection, ClusterManifoldError];
    $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$cls: "SparseRandomProjection" {
    $field: SparseMat[float64] components_; $field: usize n_components_; $field: float64 density_; $field: Option[Mat[float64]] inverse_components_;
    $mtd: "new"(str n_components <- "auto", Option[float64] density <- None, float64 eps <- 0.1, bool dense_output <- false, bool compute_inverse_components <- false,
                Option[u64] random_state <- None) -> SparseRandomProjection;     # density None => 1/sqrt(n_features) (Li, Hastie, Church)
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[SparseRandomProjection, ClusterManifoldError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[SparseMat[float64], ClusterManifoldError];
    $mtd: "inverse_transform"($self_ref, &SparseMat[float64] X) -> Result[Mat[float64], ClusterManifoldError];
}
$fn: "johnson_lindenstrauss_min_dim"(usize n_samples, float64 eps <- 0.1) -> Result[usize, ClusterManifoldError];     # 4 ln(n) / (eps^2/2 - eps^3/3)
```

Notes: `TSNE` uses the Barnes-Hut quadtree/octree approximation (`angle` is the opening criterion `theta`, `method="exact"` is `O(n^2)` and the only method valid for `n_components > 3`), P matrix from a binary search on per-point bandwidths matching `perplexity` (neighbours: `3 * perplexity` nearest), early exaggeration for the first `250` iterations, momentum `0.5 -> 0.8`, `learning_rate="auto"` = `max(n / early_exaggeration / 4, 50)`. `perplexity` must be `< n_samples` (`ERR_CLM_INVALID_PARAM`). `Isomap` builds the kNN (or radius) graph (`$graph[ManifoldEdge]`), all-pairs shortest paths via Dijkstra from every node (`"D"`, `O(n^2 log n)` for sparse graphs) or Floyd-Warshall (`"FW"`, `O(n^3)`), then `KernelPCA` on `-0.5 * J D^2 J`; a disconnected graph is joined by the smallest inter-component edge with a `W_ML_ISOMAP_DISCONNECTED` diagnostic. `LocallyLinearEmbedding` solves per-point reconstruction weights with Tikhonov `reg`, then the bottom `n_components + 1` eigenvectors of `(I - W)^T (I - W)` (dropping the constant one); `"hessian"` requires `n_neighbors > n_components * (n_components + 3) / 2`, `"ltsa"` aligns local tangent spaces. `MDS` runs SMACOF stress majorization with `n_init` random starts keeping the lowest stress; `normalized_stress` is only valid for non-metric MDS (`metric=false`).

---

# 3. STATE MACHINE & `$export`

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

# 4. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 4.1 Cross-Language Parity Map

| Capability | C / C++ (mlpack / Armadillo) | Python (scikit-learn) | Rust (`linfa-clustering` / `linfa-reduction`) | Java (Smile / ELKI / Tribuo) | Vetra `$std::ml::cluster` / `decomposition` / `manifold` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Centroid & density clustering | `mlpack::KMeans`, `DBSCAN` | `KMeans`, `MiniBatchKMeans`, `BisectingKMeans`, `DBSCAN`, `HDBSCAN`, `OPTICS`, `Birch` | `KMeans`, `Dbscan`, `Optics` | `KMeans`, `DBSCAN`, `HDBSCAN` | `KMeans`, `MiniBatchKMeans`, `BisectingKMeans`, `DBSCAN`, `HDBSCAN`, `OPTICS`, `Birch` |
| Hierarchical & spectral | `mlpack::MeanShift` | `AgglomerativeClustering`, `FeatureAgglomeration`, `SpectralClustering`, `SpectralBiclustering` | custom | `HierarchicalClustering` | `AgglomerativeClustering` (`$tree`), `SpectralClustering` (`$graph`) |
| Mixture models | `mlpack::GMM`, `arma::gmm_full` | `GaussianMixture`, `BayesianGaussianMixture` | `GaussianMixtureModel` | `ExponentialFamilyMixture` | `GaussianMixture`, `BayesianGaussianMixture` |
| Covariance & precision | `arma::cov` | `EmpiricalCovariance`, `LedoitWolf`, `OAS`, `MinCovDet`, `GraphicalLasso(CV)`, `EllipticEnvelope` | custom | `Covariance` | the eight covariance classes + `ledoit_wolf`, `oas`, `graphical_lasso`, `fast_mcd` |
| Decomposition | `mlpack::PCA`, `NMF`, `arma::svds` | `PCA`, `IncrementalPCA`, `KernelPCA`, `TruncatedSVD`, `NMF`, `FastICA`, `FactorAnalysis`, `DictionaryLearning`, `LatentDirichletAllocation` | `Pca`, `Svd`, `Ica` | `PCA`, `ICA`, `NMF` | the same names, `$param`-free `Mat`-based estimators |
| Manifold & random proj | custom | `TSNE`, `Isomap`, `LocallyLinearEmbedding`, `MDS`, `SpectralEmbedding`, `Gaussian/SparseRandomProjection` | `TSne`, `Diffusion` | `TSNE`, `Isomap`, `MDS`, `LLE` | `TSNE`, `Isomap`, `LocallyLinearEmbedding`, `MDS`, `ClassicalMDS`, `SpectralEmbedding`, `*RandomProjection` |
| Not provided | n/a | `OPTICS` `cluster_method` callable metrics beyond `$std::algo::distance`; `sklearn.cluster.kmeans_plusplus` with sparse input | n/a | n/a | UMAP/PaCMAP/LargeVis (third-party packages, not in `$std::ml`); `sklearn.cluster` cluster-quality metrics live in [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md) |

## 4.2 Contract Matrix

| Component | Fit Complexity | Transform / Predict Complexity | Ownership (`$tree` / `$graph`) | Thread-Safety | Execution class |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `KMeans` / `MiniBatchKMeans` | `O(n_init * iters * n k d)` | `O(m k d)` | Owns `cluster_centers_`, `labels_` | `partial_fit` `$self_mut`; `predict` concurrent-safe | fit `ASYNC`/`COMPUTE`; predict `COMPUTE` |
| `DBSCAN` / `HDBSCAN` | `O(n log n)` (spatial index) / `O(n^2)` brute | `fit_predict` only (transductive); `HDBSCAN.approximate_predict` `O(m log n)` | Owns `$graph[ReachabilityEdge]` / `$tree[CondensedTreeNode]` | `fit_predict` `$self_mut` | `ASYNC` (neighbour sweeps farmed) |
| `AgglomerativeClustering` | `O(n^2 log n)` (or `O(n^2)` Ward/NN-chain) | `fit_predict` only | Owns `$tree[DendrogramNode]` | `fit_predict` `$self_mut` | `COMPUTE` (yields) |
| `SpectralClustering` | `O(n^2)` affinity + eigsh `O(n k^2 * iters)` | `fit_predict` only | Owns `$graph[AffinityEdge]` | `fit_predict` `$self_mut` | `ASYNC` (affinity blocks) |
| `GaussianMixture` (EM) | `O(iters * n k d^2)` (full cov) | `O(m k d^2)` | Owns `weights_`, `means_`, `covariances_` | `predict_proba` / `bic` concurrent-safe | fit `ASYNC` over `n_init` |
| `PCA` / `TruncatedSVD` | `O(min(n d^2, d n^2))` or `O(n d k)` (randomized) | `O(m d k)` | Owns `components_`, `singular_values_` | `transform` / `inverse_transform` concurrent-safe | fit `ASYNC` for large GEMMs |
| `NMF` | `O(iters * n d k)` | `O(iters_t * m d k)` | Owns `components_` | `transform` concurrent-safe | fit `ASYNC` |
| `TSNE` (`barnes_hut`) | `O(max_iter * n log n)` | `fit_transform` only (no out-of-sample `transform`) | Owns `$graph[ManifoldEdge]` `attraction_graph_` | `fit_transform` `$self_mut` | `ASYNC` |
| `Isomap` / `LLE` / `SpectralEmbedding` | `O(n^2 log n)` / `O(n k^3 + n^2)` / `O(n^2)` | `O(m n)` per out-of-sample point | Own `$graph[ManifoldEdge]` | `transform` concurrent-safe | `ASYNC` |

## 4.3 Edge Cases & Numerical Stability

1. **Out-of-sample `transform` vs transductive `fit_predict`**: `DBSCAN`, `OPTICS`, `AgglomerativeClustering`, `SpectralClustering`, `TSNE`, `MDS`, and `SpectralEmbedding` are transductive and do not expose `transform` / `predict` on unseen points (`HDBSCAN` offers `approximate_predict`); use `Isomap`, `PCA`, `KMeans`, or `GaussianMixture` when out-of-sample projection is needed.
2. **`DBSCAN` / `HDBSCAN` noise label `-1`**: points not belonging to any dense cluster receive label `-1`; downstream metrics or indexing must handle `-1` explicitly (e.g. `bincount` needs `labels + 1`).
3. **`GaussianMixture` singular covariance**: when a component collapses onto a single point or collinear subspace, `reg_covar >= 1e-6` keeps Cholesky positive-definite; if it still fails, `ERR_CLM_SINGULAR_COVARIANCE` is raised with the offending component index.
4. **`NMF` non-negativity**: `NMF` and `MiniBatchNMF` strictly require `X >= 0`; negative values raise `ERR_CLM_NEGATIVE_INPUT`.
5. **`TruncatedSVD` vs `PCA`**: `TruncatedSVD` accepts `SparseMat[float64]` directly without centering (preserving sparsity), whereas `PCA` centers dense `Mat[float64]`.
6. **`johnson_lindenstrauss_min_dim`**: when `n_components: "auto"`, if `eps` is small relative to `ln(n_samples)`, the required dimension may exceed `X.cols()` and `ERR_CLM_JL_DIM_EXCEEDS_FEATURES` is raised (projection would not reduce dimension).
7. **k-means empty clusters and duplicate points**: with fewer distinct points than `n_clusters`, `ERR_CLM_TOO_FEW_SAMPLES` is raised only if `n_samples < n_clusters`; if `n_distinct < n_clusters`, a `W_ML_CONVERGENCE` diagnostic is emitted and surplus centers coincide.
8. **`ward` linkage with a non-euclidean `metric`**: rejected with `ERR_CLM_INVALID_PARAM`; `precomputed` metric needs a square, symmetric, zero-diagonal `Mat` (`ERR_CLM_PRECOMPUTED_SHAPE`).
9. **Random sign flips**: eigenvector sign is canonicalized (Section 0.5), so `transform` outputs are comparable across runs; ICA components additionally have arbitrary order/scale and are *not* canonicalized (documented in `FastICA`).
10. **Perplexity vs sample count (`TSNE`)**: `perplexity >= n_samples` is an error; `perplexity < 5` triggers a `W_ML_TSNE_PERPLEXITY` warning; `n_components` must be `<= 3` for `barnes_hut`.
11. **Mixed dtype**: `Mat[float32]` input is accepted by overloads; attributes keep `float32`, variances/likelihoods are `float64`.

## 4.4 Worked Example 1 - `PCA` + `KMeans` + `HDBSCAN` + `TSNE` & `trustworthiness`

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

## 4.5 Worked Example 2 - Model selection for `GaussianMixture` (BIC), async restarts, then outlier envelope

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

## 4.6 Worked Example 3 - Topic model on a sparse document-term matrix, then LSA-style `TruncatedSVD`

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

## 4.7 Migration table (scikit-learn -> Vetra)

| scikit-learn | Vetra | Difference |
| :--- | :--- | :--- |
| `KMeans(n_clusters=8, n_init="auto").fit(X)` | `KMeans::new(8u, "k-means++", "auto", ..).fit(&X)?` | `Result` instead of exceptions; `fit` returns the estimator by value (chain with `?`) |
| `pca = PCA(0.95, svd_solver="full")` | `PCA::new(None, Some(0.95), false, ..)` with `svd_solver <- "full"` | variance-target is a separate parameter, not an overloaded `n_components` |
| `GaussianMixture(n_components=3).fit_predict(X)` | `GaussianMixture::new(3u, ..).fit_predict(&X)?` | same |
| `TSNE(init="pca", learning_rate="auto")` | `TSNE::new(.., "auto", .., "pca", ..)` | `random_state: Option[u64]`, never a global seed |
| `NMF(init="nndsvda", solver="mu", beta_loss="kullback-leibler")` | `NMF::new(.., "nndsvda", "mu", "kullback-leibler", ..)` | invalid combos give `ERR_CLM_INVALID_PARAM` at `new`/`fit` |
| `joblib` `n_jobs=-1` | `n_jobs <- None` | `None` = all granted `$worker_pool` lanes |
| `set_output(transform="pandas")` | `set_output(OutputFormat::PandasDataFrame)` | see `std-ml-library.md` |
| `warnings.warn(ConvergenceWarning)` | `W_ML_CONVERGENCE` diagnostic | strict mode converts to `ERR_CLM_NOT_CONVERGED` |
| `sklearn.cluster.hdbscan` standalone `hdbscan` package | `HDBSCAN` | tree/graph attributes are `$tree`/`$graph` containers, not NumPy structured arrays |
| mlpack `KMeans<>::Cluster(data, k, assignments)` | `KMeans::fit_predict` | owns centers; no output parameters |
| Smile `PCA.fit(data)` | `PCA::fit` | `Mat[float64]` row-major |

## 4.8 Performance, Platform & Test Guidance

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
  - **Determinism**: same `random_state` and different `n_jobs` give bit-identical `labels_`/`components_` (Section 0.5).
  - **Fault injection**: NaN row => `ERR_CLM_NAN_INPUT`; negative entry in NMF input => `ERR_CLM_NEGATIVE_INPUT`; dropped `$handle` mid-fit => estimator remains unfitted (`ERR_CLM_NOT_FITTED` on `predict`).
  - **Benchmarks**: measure `TSNE(method="barnes_hut")` vs `Isomap` runtime on `n = 10^3..10^4` samples; `KMeans` `lloyd` vs `elkan` for `k in {8, 64, 512}`; `PCA` `full` vs `randomized`; report peak `$vmem` per tier.
- **Cross-links**: [`std-ml-library.md`](std-ml-library.md), [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md), [`std-ml-linear-svm-neighbors-library.md`](std-ml-linear-svm-neighbors-library.md) (kNN graphs), [`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md), [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md), [`std-linalg-decompositions-solvers-library.md`](../math/std-linalg-decompositions-solvers-library.md).

> **Convention (`ERR-RANGE`)**: `ClusterManifoldError` carries `@error_band("E9570..E9599")`; variants are `ERR_CLM_*` numbered sequentially from the band start (`E9570`). Shared "not fitted" semantics are mirrored by `MlError::NotFittedError` (`E9600`). Band grammar and registry: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.
