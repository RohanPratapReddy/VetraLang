# ML PACKAGE MEMBER: CLUSTERING, GAUSSIAN MIXTURES, COVARIANCE, DECOMPOSITION, MANIFOLD & RANDOM PROJECTION ($std::ml::cluster, mixture, covariance, decomposition, manifold, random_projection)

- **NOTE**: Member #5 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-ml-library.md`](std-ml-library.md), `$default` scope). Builds directly atop [`ClusterVQ`](../math/std-advmath-combinatorics-prob-library.md), [`ClusterHierarchy`](../math/std-advmath-combinatorics-prob-library.md), [`GaussianMixtureKernel`](../math/std-advmath-combinatorics-prob-library.md), [`RandomizedSvdEngine`](../math/std-linalg-decompositions-solvers-library.md), [`NonNegativeMatrixSolvers`](../math/std-linalg-decompositions-solvers-library.md), and [`AffinityGraphBuilder`](../core/std-algo-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. CLUSTERING, BICLUSTERING & GAUSSIAN MIXTURE MODELS (`$std::ml::cluster`, `mixture`)

```vetra
$cls: "KMeans" {
    $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_; $field: float64 inertia_; $field: u32 n_iter_;
    $mtd: "new"(usize n_clusters <- 8u, str init <- "k-means++", str n_init <- "auto", u32 max_iter <- 300u, float64 tol <- 1e-4) -> KMeans;
    $mtd: "fit"($self_mut, &Mat[float64] X, Option[&$arr[float64]] sample_weight <- None) -> KMeans;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "MiniBatchKMeans" {
    $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_;
    $mtd: "new"(usize n_clusters <- 8u, usize batch_size <- 1024u, u32 max_iter <- 100u) -> MiniBatchKMeans;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> MiniBatchKMeans;
    $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> MiniBatchKMeans;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
}

$cls: "BisectingKMeans" {
    $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_;
    $mtd: "new"(usize n_clusters <- 8u, str bisecting_strategy <- "biggest_inertia") -> BisectingKMeans;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> BisectingKMeans;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
}

$struct: DendrogramNode { $var: left_child: i64; $var: right_child: i64; $var: distance: float64; $var: sample_count: usize; }
$struct: CfTreeNode { $var: n: usize; $var: linear_sum: $arr[float64]; $var: squared_sum: float64; }
$struct: CondensedTreeNode { $var: parent: usize; $var: child: usize; $var: lambda_val: float64; $var: child_size: usize; }
$struct: AffinityEdge { $var: weight: float64; }
$struct: ReachabilityEdge { $var: distance: float64; }
$struct: ManifoldEdge { $var: geodesic_weight: float64; }

$cls: "AffinityPropagation" { $field: $graph[AffinityEdge] affinity_graph_; $field: Mat[float64] cluster_centers_; $field: $arr[usize] cluster_centers_indices_; $field: $arr[i64] labels_; $mtd: "new"(float64 damping <- 0.5, u32 max_iter <- 200u, str affinity <- "euclidean") -> AffinityPropagation; $mtd: "fit"($self_mut, &Mat[float64] X) -> AffinityPropagation; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "MeanShift" { $field: Mat[float64] cluster_centers_; $field: $arr[i64] labels_; $mtd: "new"(Option[float64] bandwidth <- None, bool bin_seeding <- false, bool cluster_all <- true) -> MeanShift; $mtd: "fit"($self_mut, &Mat[float64] X) -> MeanShift; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }
$cls: "SpectralClustering" { $field: $graph[AffinityEdge] affinity_graph_; $field: $arr[i64] labels_; $field: Mat[float64] affinity_matrix_; $mtd: "new"(usize n_clusters <- 8u, str affinity <- "rbf", float64 gamma <- 1.0, str assign_labels <- "kmeans") -> SpectralClustering; $mtd: "fit_predict"($self_mut, &Mat[float64] X) -> $arr[i64]; }
$cls: "SpectralBiclustering" { $field: $graph[AffinityEdge] bipartite_graph_; $field: $arr[i64] row_labels_; $field: $arr[i64] column_labels_; $mtd: "new"(usize n_clusters <- 3u, str method <- "bistochastic") -> SpectralBiclustering; $mtd: "fit"($self_mut, &Mat[float64] X) -> SpectralBiclustering; }
$cls: "SpectralCoclustering" { $field: $graph[AffinityEdge] bipartite_graph_; $field: $arr[i64] row_labels_; $field: $arr[i64] column_labels_; $mtd: "new"(usize n_clusters <- 3u, str svd_method <- "randomized") -> SpectralCoclustering; $mtd: "fit"($self_mut, &Mat[float64] X) -> SpectralCoclustering; }
$cls: "AgglomerativeClustering" { $field: $tree[DendrogramNode] dendrogram_tree_; $field: $arr[i64] labels_; $field: Mat[i64] children_; $field: usize n_clusters_; $mtd: "new"(Option[usize] n_clusters <- Some(2u), str metric <- "euclidean", str linkage <- "ward", Option[float64] distance_threshold <- None) -> AgglomerativeClustering; $mtd: "fit_predict"($self_mut, &Mat[float64] X) -> $arr[i64]; }
$cls: "FeatureAgglomeration" { $field: $tree[DendrogramNode] dendrogram_tree_; $field: $arr[i64] labels_; $mtd: "new"(Option[usize] n_clusters <- Some(2u), str linkage <- "ward") -> FeatureAgglomeration; $mtd: "fit"($self_mut, &Mat[float64] X) -> FeatureAgglomeration; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "DBSCAN" { $field: $graph[ReachabilityEdge] neighbor_graph_; $field: $arr[i64] labels_; $field: $arr[usize] core_sample_indices_; $mtd: "new"(float64 eps <- 0.5, usize min_samples <- 5u, str metric <- "euclidean") -> DBSCAN; $mtd: "fit_predict"($self_mut, &Mat[float64] X) -> $arr[i64]; }
$cls: "HDBSCAN" { $field: $tree[CondensedTreeNode] condensed_tree_; $field: $graph[ReachabilityEdge] mst_graph_; $field: $arr[i64] labels_; $field: $arr[float64] probabilities_; $mtd: "new"(usize min_cluster_size <- 5u, Option[usize] min_samples <- None, str cluster_selection_method <- "eom") -> HDBSCAN; $mtd: "fit_predict"($self_mut, &Mat[float64] X) -> $arr[i64]; }
$cls: "OPTICS" { $field: $graph[ReachabilityEdge] reachability_graph_; $field: $arr[i64] labels_; $field: $arr[float64] reachability_; $field: $arr[usize] ordering_; $mtd: "new"(usize min_samples <- 5u, float64 max_eps <- 1e9, float64 xi <- 0.05) -> OPTICS; $mtd: "fit"($self_mut, &Mat[float64] X) -> OPTICS; }
$cls: "Birch" { $field: $tree[CfTreeNode] cf_tree_; $field: Mat[float64] subcluster_centers_; $field: $arr[i64] labels_; $mtd: "new"(float64 threshold <- 0.5, usize branching_factor <- 50u, Option[usize] n_clusters <- Some(3u)) -> Birch; $mtd: "fit"($self_mut, &Mat[float64] X) -> Birch; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; }

$cls: "ClusterFunctionalOps" {
    $mtd: "k_means"(&Mat[float64] X, usize n_clusters <- 8u, str init <- "k-means++") -> (Mat[float64] centroid, $arr[i64] label, float64 inertia);
    $mtd: "kmeans_plusplus"(&Mat[float64] X, usize n_clusters, Option[u64] random_state <- None) -> (Mat[float64] centers, $arr[usize] indices);
    $mtd: "estimate_bandwidth"(&Mat[float64] X, float64 quantile <- 0.3, Option[usize] n_samples <- None) -> float64;
    $mtd: "mean_shift"(&Mat[float64] X, Option[float64] bandwidth <- None) -> (Mat[float64] cluster_centers, $arr[i64] labels);
    $mtd: "affinity_propagation"(&Mat[float64] S, float64 damping <- 0.5) -> ($arr[usize] centers, $arr[i64] labels);
    $mtd: "spectral_clustering"(&Mat[float64] affinity, usize n_clusters <- 8u) -> $arr[i64];
    $mtd: "dbscan"(&Mat[float64] X, float64 eps <- 0.5, usize min_samples <- 5u) -> ($arr[usize] core_samples, $arr[i64] labels);
    $mtd: "cluster_optics_dbscan"(&$arr[float64] reachability, &$arr[usize] core_distances, &$arr[usize] ordering, float64 eps) -> $arr[i64];
    $mtd: "ward_tree"(&Mat[float64] X) -> (Mat[i64] children, usize n_connected_components, usize n_leaves);
}

$cls: "GaussianMixture" {
    $field: $arr[float64] weights_; $field: Mat[float64] means_; $field: Tensor[float64] covariances_; $field: bool converged_;
    $mtd: "new"(usize n_components <- 1u, str covariance_type <- "full", float64 tol <- 1e-3, float64 reg_covar <- 1e-6, u32 max_iter <- 100u) -> GaussianMixture;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> GaussianMixture;
    $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "score_samples"($self_ref, &Mat[float64] X) -> $arr[float64];
    $mtd: "bic"($self_ref, &Mat[float64] X) -> float64;
    $mtd: "aic"($self_ref, &Mat[float64] X) -> float64;
    $mtd: "sample"($self_ref, usize n_samples <- 1u) -> (Mat[float64] X, $arr[i64] y);
}

$cls: "BayesianGaussianMixture" {
    $field: $arr[float64] weights_; $field: Mat[float64] means_; $field: $arr[float64] weight_concentration_;
    $mtd: "new"(usize n_components <- 1u, str covariance_type <- "full", str weight_concentration_prior_type <- "dirichlet_process", u32 max_iter <- 100u) -> BayesianGaussianMixture;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> BayesianGaussianMixture;
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Mat[float64];
}
```

---

# 2. COVARIANCE, DECOMPOSITION, MANIFOLD & RANDOM PROJECTION (`$std::ml::covariance`, `decomposition`, `manifold`, `random_projection`)

```vetra
# 1. Covariance & Robust Outlier Envelopes ($std::ml::covariance)
$cls: "EmpiricalCovariance" { $field: Mat[float64] covariance_; $field: Mat[float64] precision_; $mtd: "new"(bool store_precision <- true) -> EmpiricalCovariance; $mtd: "fit"($self_mut, &Mat[float64] X) -> EmpiricalCovariance; $mtd: "mahalanobis"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "EllipticEnvelope" { $field: float64 offset_; $mtd: "new"(float64 contamination <- 0.1) -> EllipticEnvelope; $mtd: "fit"($self_mut, &Mat[float64] X) -> EllipticEnvelope; $mtd: "predict"($self_ref, &Mat[float64] X) -> $arr[i64]; $mtd: "decision_function"($self_ref, &Mat[float64] X) -> $arr[float64]; }
$cls: "GraphicalLasso" { $field: Mat[float64] covariance_; $field: Mat[float64] precision_; $mtd: "new"(float64 alpha <- 0.01, u32 max_iter <- 100u) -> GraphicalLasso; $mtd: "fit"($self_mut, &Mat[float64] X) -> GraphicalLasso; }
$cls: "GraphicalLassoCV" { $field: float64 alpha_; $field: Mat[float64] precision_; $mtd: "new"(u32 alphas <- 4u, u32 cv <- 5u) -> GraphicalLassoCV; $mtd: "fit"($self_mut, &Mat[float64] X) -> GraphicalLassoCV; }
$cls: "LedoitWolf" { $field: float64 shrinkage_; $field: Mat[float64] covariance_; $mtd: "new"(bool store_precision <- true) -> LedoitWolf; $mtd: "fit"($self_mut, &Mat[float64] X) -> LedoitWolf; }
$cls: "MinCovDet" { $field: Mat[float64] covariance_; $field: $arr[bool] support_; $mtd: "new"(Option[float64] support_fraction <- None) -> MinCovDet; $mtd: "fit"($self_mut, &Mat[float64] X) -> MinCovDet; }
$cls: "OAS" { $field: float64 shrinkage_; $field: Mat[float64] covariance_; $mtd: "new"(bool store_precision <- true) -> OAS; $mtd: "fit"($self_mut, &Mat[float64] X) -> OAS; }
$cls: "ShrunkCovariance" { $field: Mat[float64] covariance_; $mtd: "new"(float64 shrinkage <- 0.1) -> ShrunkCovariance; $mtd: "fit"($self_mut, &Mat[float64] X) -> ShrunkCovariance; }

# 2. Decomposition & Matrix Factorization ($std::ml::decomposition)
$cls: "PCA" {
    $field: Mat[float64] components_; $field: $arr[float64] explained_variance_; $field: $arr[float64] explained_variance_ratio_; $field: $arr[float64] singular_values_; $field: $arr[float64] mean_;
    $mtd: "new"(Option[usize] n_components <- None, bool whiten <- false, str svd_solver <- "auto") -> PCA;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> PCA;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "IncrementalPCA" { $field: Mat[float64] components_; $mtd: "new"(Option[usize] n_components <- None, usize batch_size <- 256u) -> IncrementalPCA; $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> IncrementalPCA; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "KernelPCA" { $field: Mat[float64] eigenvectors_; $field: $arr[float64] eigenvalues_; $mtd: "new"(Option[usize] n_components <- None, str kernel <- "linear", Option[float64] gamma <- None, bool fit_inverse_transform <- false) -> KernelPCA; $mtd: "fit"($self_mut, &Mat[float64] X) -> KernelPCA; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "SparsePCA" { $field: Mat[float64] components_; $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0) -> SparsePCA; $mtd: "fit"($self_mut, &Mat[float64] X) -> SparsePCA; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "MiniBatchSparsePCA" { $field: Mat[float64] components_; $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0, usize batch_size <- 3u) -> MiniBatchSparsePCA; $mtd: "fit"($self_mut, &Mat[float64] X) -> MiniBatchSparsePCA; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "TruncatedSVD" { $field: Mat[float64] components_; $field: $arr[float64] explained_variance_ratio_; $mtd: "new"(usize n_components <- 2u, str algorithm <- "randomized", u32 n_iter <- 5u) -> TruncatedSVD; $mtd: "fit"($self_mut, &SparseMat[float64] X) -> TruncatedSVD; $mtd: "transform"($self_ref, &SparseMat[float64] X) -> Mat[float64]; }
$cls: "NMF" { $field: Mat[float64] components_; $field: float64 reconstruction_err_; $mtd: "new"(Option[usize] n_components <- None, str solver <- "cd", str beta_loss <- "frobenius", u32 max_iter <- 200u) -> NMF; $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Mat[float64]; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; $mtd: "inverse_transform"($self_ref, &Mat[float64] W) -> Mat[float64]; }
$cls: "MiniBatchNMF" { $field: Mat[float64] components_; $mtd: "new"(Option[usize] n_components <- None, usize batch_size <- 1024u) -> MiniBatchNMF; $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> MiniBatchNMF; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "FastICA" { $field: Mat[float64] components_; $field: Mat[float64] mixing_; $mtd: "new"(Option[usize] n_components <- None, str algorithm <- "parallel", str fun <- "logcosh") -> FastICA; $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Mat[float64]; }
$cls: "FactorAnalysis" { $field: Mat[float64] components_; $field: $arr[float64] noise_variance_; $mtd: "new"(Option[usize] n_components <- None, Option[str] rotation <- None) -> FactorAnalysis; $mtd: "fit"($self_mut, &Mat[float64] X) -> FactorAnalysis; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "DictionaryLearning" { $field: Mat[float64] components_; $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0, str transform_algorithm <- "omp") -> DictionaryLearning; $mtd: "fit"($self_mut, &Mat[float64] X) -> DictionaryLearning; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "MiniBatchDictionaryLearning" { $field: Mat[float64] components_; $mtd: "new"(Option[usize] n_components <- None, float64 alpha <- 1.0, usize batch_size <- 256u) -> MiniBatchDictionaryLearning; $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> MiniBatchDictionaryLearning; }
$cls: "SparseCoder" { $mtd: "new"(&Mat[float64] dictionary, str transform_algorithm <- "omp") -> SparseCoder; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "LatentDirichletAllocation" { $field: Mat[float64] components_; $mtd: "new"(usize n_components <- 10u, str learning_method <- "batch", u32 max_iter <- 10u) -> LatentDirichletAllocation; $mtd: "fit"($self_mut, &Mat[float64] X) -> LatentDirichletAllocation; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; $mtd: "perplexity"($self_ref, &Mat[float64] X) -> float64; }

# 3. Manifold Learning & Johnson-Lindenstrauss Random Projections ($std::ml::manifold, random_projection)
$cls: "TSNE" { $field: $graph[ManifoldEdge] attraction_graph_; $field: Mat[float64] embedding_; $field: float64 kl_divergence_; $mtd: "new"(usize n_components <- 2u, float64 perplexity <- 30.0, str method <- "barnes_hut", u32 max_iter <- 1000u) -> TSNE; $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Mat[float64]; }
$cls: "Isomap" { $field: $graph[ManifoldEdge] geodesic_graph_; $field: Mat[float64] embedding_; $mtd: "new"(u32 n_neighbors <- 5u, usize n_components <- 2u) -> Isomap; $mtd: "fit"($self_mut, &Mat[float64] X) -> Isomap; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "LocallyLinearEmbedding" { $field: $graph[ManifoldEdge] knn_graph_; $field: Mat[float64] embedding_; $mtd: "new"(u32 n_neighbors <- 5u, usize n_components <- 2u, str method <- "standard") -> LocallyLinearEmbedding; $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Mat[float64]; }
$cls: "MDS" { $field: Mat[float64] embedding_; $field: float64 stress_; $mtd: "new"(usize n_components <- 2u, bool metric <- true) -> MDS; $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Mat[float64]; }
$cls: "SpectralEmbedding" { $field: $graph[ManifoldEdge] affinity_graph_; $field: Mat[float64] embedding_; $mtd: "new"(usize n_components <- 2u, str affinity <- "nearest_neighbors") -> SpectralEmbedding; $mtd: "fit_transform"($self_mut, &Mat[float64] X) -> Mat[float64]; }
$fn: "trustworthiness"(&Mat[float64] X, &Mat[float64] X_embedded, u32 n_neighbors <- 5u) -> float64;
$fn: "smacof"(&Mat[float64] dissimilarities, usize n_components <- 2u) -> (Mat[float64] pos, float64 stress, u32 n_iter);

$cls: "GaussianRandomProjection" { $field: Mat[float64] components_; $mtd: "new"(str n_components <- "auto", float64 eps <- 0.1) -> GaussianRandomProjection; $mtd: "fit"($self_mut, &Mat[float64] X) -> GaussianRandomProjection; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "SparseRandomProjection" { $field: SparseMat[float64] components_; $mtd: "new"(str n_components <- "auto", float64 eps <- 0.1) -> SparseRandomProjection; $mtd: "fit"($self_mut, &Mat[float64] X) -> SparseRandomProjection; $mtd: "transform"($self_ref, &Mat[float64] X) -> SparseMat[float64]; }
$fn: "johnson_lindenstrauss_min_dim"(usize n_samples, float64 eps <- 0.1) -> usize;

$struct: $state_clu_init        { $var: algo_kind: string; }
$struct: $state_clu_graph_build { $var: nodes: uint64; $var: edges: uint64; }
$struct: $state_clu_iterating   { $var: iter: u32; $var: inertia_or_elbo: float64; }
$struct: $state_clu_converged   { $var: n_clusters: usize; }
$struct: $state_clu_failed      { $var: err_msg: string; }

$stmac: $ClusterManifoldFSM {
    $states: [ $state_clu_init, $state_clu_graph_build, $state_clu_iterating, $state_clu_converged, $state_clu_failed ];
    $initial: $state_clu_init;
    $transitions: [
        $state_clu_init -> $state_clu_graph_build,
        $state_clu_graph_build -> $state_clu_iterating,
        $state_clu_iterating -> $state_clu_converged,
        $state_clu_iterating -> $state_clu_failed
    ];
}

$export: {
    DendrogramNode, CfTreeNode, CondensedTreeNode, AffinityEdge, ReachabilityEdge, ManifoldEdge,
    KMeans, MiniBatchKMeans, BisectingKMeans, AffinityPropagation, MeanShift,
    SpectralClustering, SpectralBiclustering, SpectralCoclustering, AgglomerativeClustering, FeatureAgglomeration,
    DBSCAN, HDBSCAN, OPTICS, Birch, ClusterFunctionalOps, GaussianMixture, BayesianGaussianMixture,
    EmpiricalCovariance, EllipticEnvelope, GraphicalLasso, GraphicalLassoCV, LedoitWolf, MinCovDet, OAS, ShrunkCovariance,
    PCA, IncrementalPCA, KernelPCA, SparsePCA, MiniBatchSparsePCA, TruncatedSVD,
    NMF, MiniBatchNMF, FastICA, FactorAnalysis, DictionaryLearning, MiniBatchDictionaryLearning, SparseCoder, LatentDirichletAllocation,
    TSNE, Isomap, LocallyLinearEmbedding, MDS, SpectralEmbedding, trustworthiness, smacof,
    GaussianRandomProjection, SparseRandomProjection, johnson_lindenstrauss_min_dim,
    $ClusterManifoldFSM, $state_clu_init, $state_clu_graph_build, $state_clu_iterating, $state_clu_converged, $state_clu_failed
};
```

---

# 3. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 3.1 Cross-Language Parity Map

| Capability | C / C++ (mlpack / Armadillo) | Python (scikit-learn) | Rust (`linfa-clustering` / `linfa-reduction`) | Java (Smile / ELKI) | Vetra `$std::ml::cluster` / `decomposition` / `manifold` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Centroid & density clustering | `mlpack::KMeans`, `DBSCAN` | `KMeans`, `DBSCAN`, `HDBSCAN`, `OPTICS`, `Birch` | `KMeans`, `Dbscan` | `KMeans`, `DBSCAN` | `KMeans`, `BisectingKMeans`, `DBSCAN`, `HDBSCAN`, `OPTICS`, `Birch` |
| Hierarchical & spectral | `mlpack::MeanShift` | `AgglomerativeClustering`, `SpectralClustering` | custom | `HierarchicalClustering` | `AgglomerativeClustering` (`$tree`), `SpectralClustering` (`$graph`) |
| Mixture models | `mlpack::GMM` | `GaussianMixture`, `BayesianGaussianMixture` | `GaussianMixtureModel` | `ExponentialFamilyMixture` | `GaussianMixture`, `BayesianGaussianMixture` |
| Covariance & precision | custom | `LedoitWolf`, `MinCovDet`, `GraphicalLasso` | custom | custom | `EmpiricalCovariance`..`ShrunkCovariance`, `GraphicalLasso` |
| Decomposition | `mlpack::PCA`, `NMF` | `PCA`, `TruncatedSVD`, `NMF`, `FastICA`, `LDA` | `Pca`, `Svd` | `PCA`, `ICA` | `PCA`, `IncrementalPCA`, `KernelPCA`, `TruncatedSVD`, `NMF`, `FastICA` |
| Manifold & random proj | custom | `TSNE`, `Isomap`, `MDS`, `GaussianRandomProjection` | `TSne` | `TSNE`, `Isomap`, `MDS` | `TSNE`, `Isomap`, `LocallyLinearEmbedding`, `MDS`, `SpectralEmbedding` |

## 3.2 Contract Matrix

| Component | Fit Complexity | Transform / Predict Complexity | Ownership (`$tree` / `$graph`) | Thread-Safety |
| :--- | :--- | :--- | :--- | :--- |
| `KMeans` / `MiniBatchKMeans` | `O(n_init · iters · n k d)` | `O(m k d)` | Owns `cluster_centers_`, `labels_` | `partial_fit` `&mut self`; `predict` concurrent-safe |
| `DBSCAN` / `HDBSCAN` | `O(n log n)` (spatial index) / `O(n²)` | `fit_predict` only (transductive) | Owns `$graph[ReachabilityEdge]` / `$tree[CondensedTreeNode]` | `fit_predict` `&mut self` |
| `AgglomerativeClustering` | `O(n² log n)` (or `O(n²)` Ward) | `fit_predict` only | Owns `$tree[DendrogramNode]` | `fit_predict` `&mut self` |
| `GaussianMixture` (EM) | `O(iters · n k d²)` (full cov) | `O(m k d²)` | Owns `weights_`, `means_`, `covariances_` | `predict_proba` / `bic` concurrent-safe |
| `PCA` / `TruncatedSVD` | `O(min(n d², d n²))` or `O(n d k)` (randomized) | `O(m d k)` | Owns `components_`, `singular_values_` | `transform` / `inverse_transform` concurrent-safe |
| `TSNE` (`barnes_hut`) | `O(max_iter · n log n)` | `fit_transform` only (no out-of-sample `transform`) | Owns `$graph[ManifoldEdge]` `attraction_graph_` | `fit_transform` `&mut self` |

## 3.3 Edge Cases & Numerical Stability

1. **Out-of-sample `transform` vs transductive `fit_predict`**: `DBSCAN`, `HDBSCAN`, `OPTICS`, `AgglomerativeClustering`, `SpectralClustering`, `TSNE`, and `MDS` are transductive and do not expose `transform` / `predict` on unseen points; use `Isomap`, `PCA`, `KMeans`, or `GaussianMixture` when out-of-sample projection is needed.
2. **`DBSCAN` / `HDBSCAN` noise label `-1`**: points not belonging to any dense cluster receive label `-1` (`labels_[i] == -1`); downstream metrics or indexing must handle `-1` explicitly.
3. **`GaussianMixture` singular covariance**: when a component collapses onto a single point or collinear subspace, add `reg_covar >= 1e-6` to covariance diagonals to keep Cholesky positive-definite.
4. **`NMF` non-negativity**: `NMF` and `MiniBatchNMF` strictly require `X >= 0`; negative values raise `MlError`.
5. **`TruncatedSVD` vs `PCA`**: `TruncatedSVD` accepts `SparseMat[float64]` directly without centering (preserving sparsity), whereas `PCA` centers dense `Mat[float64]`.
6. **`johnson_lindenstrauss_min_dim`**: when `n_components: "auto"`, if `eps` is small relative to `log(n_samples)`, the required dimension may exceed `X.cols()`, raising `MlError`.

## 3.4 Worked Example — `PCA` + `KMeans` + `HDBSCAN` + `TSNE` & `trustworthiness`

```vetra
$import: { $std::ml; }

$fn: cluster_and_embed(&Mat[float64] X) -> Result[(Mat[float64], float64), MlError] {
    # 1. Dimensionality reduction via PCA (whiten=false)
    $var: PCA pca <- PCA::new(Some(10u), false, "auto");
    $var: Mat[float64] X_10 <- pca.fit(&X).transform(&X);

    # 2. Density clustering with HDBSCAN ($tree condensed tree + $graph MST)
    $var: HDBSCAN hdb <- HDBSCAN::new(15u, None, "eom");
    $var: $arr[i64] labels <- hdb.fit_predict(&X_10);
    assert_eq(labels.len(), X.rows());

    # 3. 2D Barnes-Hut t-SNE embedding + neighborhood trustworthiness
    $var: TSNE tsne <- TSNE::new(2u, 30.0, "barnes_hut", 500u);
    $var: Mat[float64] emb <- tsne.fit_transform(&X_10);
    $var: float64 tw <- trustworthiness(&X_10, &emb, 5u);
    $ret Ok((emb, tw));
}
```

## 3.5 Performance, Platform & Test Guidance

- **Spatial & Spectral Acceleration**: `HDBSCAN` and `OPTICS` build `$graph[ReachabilityEdge]` MSTs and `$tree[CondensedTreeNode]` hierarchies over `$vmem`; `PCA` and `TruncatedSVD` use randomized SVD for `n_components << min(n, d)`.
- **Testing & Benchmarks**:
  - **Cluster recovery**: verify `KMeans` and `GaussianMixture` achieve `adjusted_rand_score > 0.9` on `SklearnDatasets::make_blobs`, and `HDBSCAN` separates `make_moons`.
  - **Orthogonality & reconstruction**: verify `PCA::components_` rows are orthonormal (`C @ C^T ≈ I`) and `NMF` reconstruction error decreases monotonically.
  - **Benchmarks**: measure `TSNE(method="barnes_hut")` vs `Isomap` runtime on `n = 10^3..10^4` samples.
- **Cross-links**: [`std-ml-library.md`](std-ml-library.md), [`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md), [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md).

