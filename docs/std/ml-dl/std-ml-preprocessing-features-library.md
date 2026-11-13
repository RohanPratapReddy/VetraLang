# ML PACKAGE MEMBER: PREPROCESSING, IMPUTATION, FEATURE EXTRACTION & SELECTION ($std::ml::preprocessing, impute, feature_extraction, feature_selection)

- **NOTE**: Member #2 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-ml-library.md`](std-ml-library.md), `$default` scope). Provides full parity with `sklearn.preprocessing`, `sklearn.impute`, `sklearn.feature_extraction` (`dict`/`text`/`image`), and `sklearn.feature_selection`, accelerated by `$std::simd` vectorization, [`$std::dataframe`](../db/std-dataframe-library.md), and [`FeatureStatScorer`](../math/std-advmath-combinatorics-prob-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution model, Hyper-Async)**: `fit`, `partial_fit`, `transform`, `inverse_transform` and the functional helpers are class `COMPUTE` (run on the calling routine, never park it; long loops `$yield` to the `$tc` every 64k rows). `ASYNC` calls (each with an `*_async` twin returning `$handle[Result[T, PreprocError]]` completing via `$intr_cycle`): `RFE`/`RFECV`/`SequentialFeatureSelector` `fit` (candidate fits fan out on the `$worker_pool`), `IterativeImputer::fit` with `n_jobs != Some(1)`, `mutual_info_*` with `n_jobs != Some(1)`, `*Vectorizer::fit_transform` over an `$iter` of documents that is backed by `$tier5_storage`, and every save/load. **No call in this document is a `SYNC-GATE`.**
- **NOTE (error band)**: this document owns `PreprocError` (`@error_band("E9540..E9569")`, claimed in `band-claims.txt`; the ML band `E9600..E9699` is fully allocated, see [`std-ml-library.md`](std-ml-library.md) Section 2.7). Generic problems (`NotFittedError`, `DimensionMismatchError`, `NaNOrInfInputError`, `InvalidParameterError`) keep using `MlError`; `PreprocError` repeats the four as its first variants so both convert with `?`. See Section 4.1.
- **NOTE (signatures)**: the one-line class declarations of Sections 1-3 use the *shape* form `fit(...) -> Self`; the normative fallible form is `Result[Self, PreprocError]` (per `R2-E2-01` in the sibling linear/SVM member). `$self_mut` / `$self_ref` receivers are kept as written (gap `R2-A5-02`); closure literals are anonymous `$fn` (gap `R2-A3-12`).

---

# 1. SCALERS, NON-LINEAR TRANSFORMS, ENCODERS & DISCRETIZERS (`$std::ml::preprocessing`)

```vetra
# 1. Centering, Scaling & Normalization
$cls: "StandardScaler" { # z = (x - u) / s
    $field: Option[$arr[float64]] mean_; $field: Option[$arr[float64]] scale_; $field: Option[$arr[float64]] var_; $field: usize n_samples_seen_;
    $mtd: "new"(bool with_mean <- true, bool with_std <- true) -> StandardScaler;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> StandardScaler;
    $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> StandardScaler;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "MinMaxScaler" {
    $field: $arr[float64] data_min_; $field: $arr[float64] data_max_; $field: $arr[float64] scale_; $field: $arr[float64] min_;
    $mtd: "new"((float64, float64) feature_range <- (0.0, 1.0), bool clip <- false) -> MinMaxScaler;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> MinMaxScaler;
    $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> MinMaxScaler;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "MaxAbsScaler" {
    $field: $arr[float64] max_abs_; $field: $arr[float64] scale_;
    $mtd: "new"() -> MaxAbsScaler;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> MaxAbsScaler;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "RobustScaler" {
    $field: $arr[float64] center_; $field: $arr[float64] scale_;
    $mtd: "new"(bool with_centering <- true, bool with_scaling <- true, (float64, float64) quantile_range <- (25.0, 75.0)) -> RobustScaler;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> RobustScaler;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "Normalizer" { # Row-wise l1, l2 or max norm scaling
    $mtd: "new"(str norm <- "l2") -> Normalizer;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Normalizer;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "KernelCenterer" {
    $field: $arr[float64] K_fit_rows_; $field: float64 K_fit_all_;
    $mtd: "new"() -> KernelCenterer;
    $mtd: "fit"($self_mut, &Mat[float64] K) -> KernelCenterer;
    $mtd: "transform"($self_ref, &Mat[float64] K) -> Mat[float64];
}

# 2. Non-Linear, Quantile, Power, Discretization, Polynomial & Spline Generators
$cls: "QuantileTransformer" {
    $field: $arr[float64] quantiles_; $field: $arr[float64] references_;
    $mtd: "new"(usize n_quantiles <- 1000u, str output_distribution <- "uniform", Option[u64] random_state <- None) -> QuantileTransformer;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> QuantileTransformer;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "PowerTransformer" { # Yeo-Johnson (supports negative values) & Box-Cox (positive only) MLE
    $field: $arr[float64] lambdas_;
    $mtd: "new"(str method <- "yeo-johnson", bool standardize <- true) -> PowerTransformer;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> PowerTransformer;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "KBinsDiscretizer" {
    $field: $tree[float64] bin_edge_tree_;        # BTree / OrderStatisticTree bin boundary lookup
    $field: $arr[$arr[float64]] bin_edges_;
    $mtd: "new"(usize n_bins <- 5u, str encode <- "onehot", str strategy <- "quantile") -> KBinsDiscretizer;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> KBinsDiscretizer;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] Xt) -> Mat[float64];
}

$cls: "Binarizer" {
    $mtd: "new"(float64 threshold <- 0.0) -> Binarizer;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Binarizer;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "PolynomialFeatures" {
    $field: Mat[usize] powers_;
    $mtd: "new"(u32 degree <- 2u, bool interaction_only <- false, bool include_bias <- true) -> PolynomialFeatures;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> PolynomialFeatures;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "get_feature_names_out"($self_ref, Option[&$list[String]] input_features <- None) -> $list[String];
}

$cls: "SplineTransformer" {
    $field: $list[$arr[float64]] bsplines_knots_;
    $mtd: "new"(usize n_knots <- 5u, u32 degree <- 3u, str knots <- "uniform", str extrapolation <- "constant", bool include_bias <- true) -> SplineTransformer;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> SplineTransformer;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "FunctionTransformer" {
    $field: Fn[Mat[float64](&Mat[float64])] func;
    $field: Option[Fn[Mat[float64](&Mat[float64])]] inverse_func;
    $mtd: "new"(Fn[Mat[float64](&Mat[float64])] func, Option[Fn[Mat[float64](&Mat[float64])]] inverse_func <- None) -> FunctionTransformer;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

# 3. Categorical & Target Encoders
$cls: "OneHotEncoder" {
    $field: $list[$arr[String]] categories_;
    $mtd: "new"(str handle_unknown <- "error", bool sparse_output <- true, Option[str] drop <- None) -> OneHotEncoder;
    $mtd: "fit"($self_mut, &Mat[String] X) -> OneHotEncoder;
    $mtd: "transform"($self_ref, &Mat[String] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Mat[String];
}

$cls: "OrdinalEncoder" {
    $field: $list[$arr[String]] categories_;
    $mtd: "new"(str handle_unknown <- "error", Option[float64] unknown_value <- None, float64 encoded_missing_value <- -1.0) -> OrdinalEncoder;
    $mtd: "fit"($self_mut, &Mat[String] X) -> OrdinalEncoder;
    $mtd: "transform"($self_ref, &Mat[String] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Mat[String];
}

$cls: "LabelEncoder" {
    $field: $arr[String] classes_;
    $mtd: "new"() -> LabelEncoder;
    $mtd: "fit"($self_mut, &$arr[String] y) -> LabelEncoder;
    $mtd: "transform"($self_ref, &$arr[String] y) -> $arr[i64];
    $mtd: "inverse_transform"($self_ref, &$arr[i64] y) -> $arr[String];
}

$cls: "LabelBinarizer" {
    $field: $arr[i64] classes_;
    $mtd: "new"(i64 neg_label <- 0, i64 pos_label <- 1, bool sparse_output <- false) -> LabelBinarizer;
    $mtd: "fit"($self_mut, &$arr[i64] y) -> LabelBinarizer;
    $mtd: "transform"($self_ref, &$arr[i64] y) -> Mat[i64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] Y, Option[float64] threshold <- None) -> $arr[i64];
}

$cls: "MultiLabelBinarizer" {
    $field: $arr[String] classes_;
    $mtd: "new"(bool sparse_output <- false) -> MultiLabelBinarizer;
    $mtd: "fit"($self_mut, &$list[$arr[String]] y) -> MultiLabelBinarizer;
    $mtd: "transform"($self_ref, &$list[$arr[String]] y) -> Mat[i64];
    $mtd: "inverse_transform"($self_ref, &Mat[i64] yt) -> $list[$arr[String]];
}

$cls: "TargetEncoder" { # Cross-fitted empirical-Bayes smoothed target mean encoding
    $field: $list[$arr[float64]] encodings_;
    $mtd: "new"(u32 cv <- 5u, str smooth <- "auto", str target_type <- "auto", Option[u64] random_state <- None) -> TargetEncoder;
    $mtd: "fit"($self_mut, &Mat[String] X, &$arr[float64] y) -> TargetEncoder;
    $mtd: "fit_transform"($self_mut, &Mat[String] X, &$arr[float64] y) -> Mat[float64];
    $mtd: "transform"($self_ref, &Mat[String] X) -> Mat[float64];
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

# 2. MISSING VALUE IMPUTATION (`$std::ml::impute`)

```vetra
$cls: "SimpleImputer" {
    $field: $arr[float64] statistics_;
    $mtd: "new"(str strategy <- "mean", Option[float64] fill_value <- None, bool add_indicator <- false) -> SimpleImputer;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> SimpleImputer;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "inverse_transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "IterativeImputer" { # Multivariate Imputation by Chained Equations (MICE)
    $field: u32 n_iter_; $field: Mat[float64] initial_imputer_stats_;
    $mtd: "new"(u32 max_iter <- 10u, float64 tol <- 1e-3, u32 n_nearest_features <- 0u, str initial_strategy <- "mean", str imputation_order <- "ascending") -> IterativeImputer;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> IterativeImputer;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "KNNImputer" {
    $mtd: "new"(u32 n_neighbors <- 5u, str weights <- "uniform", str metric <- "nan_euclidean") -> KNNImputer;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> KNNImputer;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "MissingIndicator" {
    $field: $arr[usize] features_;
    $mtd: "new"(str features <- "missing-only") -> MissingIndicator;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> MissingIndicator;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[bool];
}
```

---

# 3. FEATURE EXTRACTION (`$std::ml::feature_extraction`) & FEATURE SELECTION (`$std::ml::feature_selection`)

```vetra
# 1. Feature Extraction: Dicts, Feature Hashing, Text (BoW / TF-IDF) & Image Patches/Graphs
$cls: "DictVectorizer" {
    $field: $dict[String, usize] vocabulary_;
    $mtd: "new"(bool sparse <- true, bool sort <- true) -> DictVectorizer;
    $mtd: "fit"($self_mut, &$list[$dict[String, float64]] X) -> DictVectorizer;
    $mtd: "transform"($self_ref, &$list[$dict[String, float64]] X) -> SparseMat[float64];
    $mtd: "inverse_transform"($self_ref, &SparseMat[float64] X) -> $list[$dict[String, float64]];
}

$cls: "FeatureHasher" { # MurmurHash3 feature hashing trick
    $mtd: "new"(usize n_features <- 1048576u, bool alternate_sign <- true) -> FeatureHasher;
    $mtd: "transform"($self_ref, &$list[$dict[String, float64]] raw_X) -> SparseMat[float64];
}

$cls: "CountVectorizer" {
    $field: $tree[u32] vocab_trie_;                # PrefixTrie / CompressedRadixTree token & n-gram index
    $field: $dict[String, usize] vocabulary_;
    $mtd: "new"(bool lowercase <- true, str analyzer <- "word", (u32, u32) ngram_range <- (1u, 1u), Option[usize] max_features <- None, float64 min_df <- 1.0, float64 max_df <- 1.0) -> CountVectorizer;
    $mtd: "fit"($self_mut, &$list[String] raw_documents) -> CountVectorizer;
    $mtd: "transform"($self_ref, &$list[String] raw_documents) -> SparseMat[float64];
}

$cls: "TfidfTransformer" {
    $field: $arr[float64] idf_;
    $mtd: "new"(Option[str] norm <- Some("l2"), bool use_idf <- true, bool smooth_idf <- true, bool sublinear_tf <- false) -> TfidfTransformer;
    $mtd: "fit"($self_mut, &SparseMat[float64] X) -> TfidfTransformer;
    $mtd: "transform"($self_ref, &SparseMat[float64] X) -> SparseMat[float64];
}

$cls: "TfidfVectorizer" {
    $field: $tree[u32] vocab_trie_; $field: $dict[String, usize] vocabulary_; $field: $arr[float64] idf_;
    $mtd: "new"(bool lowercase <- true, (u32, u32) ngram_range <- (1u, 1u), Option[usize] max_features <- None, bool sublinear_tf <- false) -> TfidfVectorizer;
    $mtd: "fit"($self_mut, &$list[String] raw_documents) -> TfidfVectorizer;
    $mtd: "fit_transform"($self_mut, &$list[String] raw_documents) -> SparseMat[float64];
    $mtd: "transform"($self_ref, &$list[String] raw_documents) -> SparseMat[float64];
}

$cls: "HashingVectorizer" {
    $mtd: "new"(usize n_features <- 1048576u, (u32, u32) ngram_range <- (1u, 1u), str norm <- "l2", bool alternate_sign <- true) -> HashingVectorizer;
    $mtd: "transform"($self_ref, &$list[String] raw_documents) -> SparseMat[float64];
}

$cls: "PatchExtractor" {
    $mtd: "new"(Option[(usize, usize)] patch_size <- None, Option[usize] max_patches <- None, Option[u64] random_state <- None) -> PatchExtractor;
    $mtd: "transform"($self_ref, &Tensor[float64] images) -> Tensor[float64];
}

$cls: "ImageFeatureOps" {
    $mtd: "extract_patches_2d"(&Mat[float64] image, (usize, usize) patch_size, Option[usize] max_patches <- None) -> Tensor[float64];
    $mtd: "reconstruct_from_patches_2d"(&Tensor[float64] patches, (usize, usize) image_size) -> Mat[float64];
    $mtd: "img_to_graph"(&Tensor[float64] img, Option[&Tensor[bool]] mask <- None) -> SparseMat[float64];
    $mtd: "grid_to_graph"(usize n_x, usize n_y, usize n_z <- 1u) -> SparseMat[float64];
}

# 2. Feature Selection (Univariate Filters, Recursive Elimination, Model-Based & Sequential)
$trait: SelectorMixin: TransformerMixin {
    $fn:"get_support"(&self, bool indices <- false) -> $arr[usize];
    $fn:"inverse_transform"(&self, &Mat[float64] X) -> Mat[float64];
}

$cls: "VarianceThreshold" {
    $field: $arr[float64] variances_;
    $mtd: "new"(float64 threshold <- 0.0) -> VarianceThreshold;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> VarianceThreshold;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "SelectKBest" {
    $field: $arr[float64] scores_; $field: $arr[float64] pvalues_;
    $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, usize k <- 10u) -> SelectKBest;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> SelectKBest;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "SelectPercentile" {
    $field: $arr[float64] scores_; $field: $arr[float64] pvalues_;
    $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, float64 percentile <- 10.0) -> SelectPercentile;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> SelectPercentile;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "SelectFpr" { $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, float64 alpha <- 0.05) -> SelectFpr; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> SelectFpr; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "SelectFdr" { $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, float64 alpha <- 0.05) -> SelectFdr; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> SelectFdr; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "SelectFwe" { $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, float64 alpha <- 0.05) -> SelectFwe; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> SelectFwe; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }
$cls: "GenericUnivariateSelect" { $mtd: "new"(Fn[($arr[float64], $arr[float64])(&Mat[float64], &$arr[float64])] score_func, str mode <- "percentile", float64 param <- 1e-5) -> GenericUnivariateSelect; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> GenericUnivariateSelect; $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64]; }

$cls: "RFE" { # Recursive Feature Elimination
    $field: usize n_features_; $field: $arr[bool] support_; $field: $arr[usize] ranking_;
    $mtd: "new"[E: BaseEstimator](E estimator, Option[usize] n_features_to_select <- None, float64 step <- 1.0) -> RFE;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> RFE;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "RFECV" {
    $field: usize n_features_; $field: $arr[bool] support_; $field: $arr[usize] ranking_; $field: $dict[String, Any] cv_results_;
    $mtd: "new"[E: BaseEstimator](E estimator, u32 cv <- 5u, Option[str] scoring <- None, usize min_features_to_select <- 1u) -> RFECV;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> RFECV;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "SelectFromModel" {
    $mtd: "new"[E: BaseEstimator](E estimator, Option[str] threshold <- None, bool prefit <- false, Option[usize] max_features <- None) -> SelectFromModel;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> SelectFromModel;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
}

$cls: "SequentialFeatureSelector" {
    $field: $arr[bool] support_;
    $mtd: "new"[E: BaseEstimator](E estimator, Option[usize] n_features_to_select <- None, str direction <- "forward", u32 cv <- 5u) -> SequentialFeatureSelector;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> SequentialFeatureSelector;
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Mat[float64];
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

# 4. ERRORS, EXECUTION CLASSES, PARAMETER REFERENCE & EXTENDED API

## 4.1 Error enum (`PreprocError`, `E9540..E9569`)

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

## 4.2 Execution class table

| API | Class | Notes | Twin |
| :--- | :--- | :--- | :--- |
| scalers, normalizers, encoders, discretizers, `PolynomialFeatures`, `SplineTransformer`, `FunctionTransformer` `fit`/`transform` | `COMPUTE` | single pass (`fit` of `QuantileTransformer`/`RobustScaler`/`KBins("quantile")` is `O(n log n d)` sort per column); `$yield` every 64k rows | `fit_async` |
| `partial_fit` | `COMPUTE` | `&mut self`, per batch | none |
| `SimpleImputer`, `KNNImputer`, `MissingIndicator` | `COMPUTE` | `KNNImputer::transform` is `O(m n d)`; chunked by `working_memory_mib` | `transform_async` |
| `IterativeImputer::fit` | `COMPUTE` (`ASYNC` with `n_jobs != Some(1)`: per-feature regressors fit in parallel inside one round, rounds stay sequential) | | `fit_async` |
| `CountVectorizer`/`TfidfVectorizer`/`HashingVectorizer` over an in-memory `$list[String]` | `COMPUTE` | tokenise + trie insert | `fit_transform_async` |
| same, over a storage-backed `$iter[String]` | `ASYNC` | documents are staged from `$tier5_storage` in 4 MiB blocks | `fit_transform_async` (primary) |
| `chi2`, `f_classif`, `f_regression`, `f_oneway`, `r_regression` | `COMPUTE` | column-parallel only on `$worker_pool` when `n_jobs != Some(1)` | `*_async` |
| `mutual_info_classif`/`regression` | `COMPUTE` (`ASYNC` when `n_jobs != Some(1)`) | per-feature kNN estimator | `*_async` |
| `RFE`, `RFECV`, `SequentialFeatureSelector`, `SelectFromModel::fit` | `ASYNC` (`COMPUTE` when `n_jobs == Some(1)` and `cv == 1`) | candidate/fold fan-out | `fit_async` |
| `inverse_transform`, `get_feature_names_out`, `get_support` | `COMPUTE` | pure | none |
| save/load | `ASYNC` | see [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md) | primary |

`SYNC-GATE`: none. Dropping a `$handle` cancels at the next row block, feature, round or fold; the transformer stays in `$state_feat_unfitted`.

## 4.3 Parameter reference (options absent from the one-line declarations above)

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

## 4.4 Additional functions and scorers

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

`FeatureScorers::chi2` replaces the single free function `chi2` of Section 3 (the free name remains as an alias). Scorers are `COMPUTE`; each result vector is deterministic and independent of `n_jobs` (column order fixed).

Other `CountVectorizer`/`TfidfVectorizer` surface: `get_feature_names_out`, `inverse_transform` (sparse row -> terms), `fit_transform` (single pass over the corpus), `stop_words_` (terms pruned by `min_df`/`max_df`/`max_features`, kept for inspection; may be cleared to save memory with `clear_stop_words_()`), `analyzer` in `"word"`, `"char"`, `"char_wb"`, `smooth_idf`: `idf = ln((1 + n) / (1 + df)) + 1`, `norm` applied after `sublinear_tf: tf -> 1 + ln(tf)`.

## 4.5 Worked example: leak-free encoding, imputation and selection with early cancellation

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

> **PENDING CONVENTION (R2-A3-12)**: `Fn[...]` option fields and closures follow the dominant sibling-doc form; closure literal syntax is not defined in conventions. `Mat::from_strs` / `Mat::from_rows`, `argsort_desc`, `hstack`, `select_columns`, `assert_close` are helper names tracked by `R2-D1-05`.

## 4.6 Numerics and determinism

- Means/variances use Chan's pairwise update in `float64` (never the naive `E[x^2] - E[x]^2`); `partial_fit` of any split of the data equals one `fit` within `1e-12` relative.
- Quantile estimation (`QuantileTransformer`, `KBins("quantile")`, `RobustScaler`) uses the linear-interpolation estimator (type 7); `subsample` selection uses `splitmix64(random_state, column_index)` so results do not depend on thread order.
- `PowerTransformer` lambdas are found by Brent's method on the profile log-likelihood over `[-5, 5]` (bracketed; `tol = 1e-12`); `standardize` applies after the transform; Yeo-Johnson uses the piecewise form with `log1p`/`expm1` to stay stable near `lambda = 0, 2`.
- `FeatureHasher`/`HashingVectorizer` use 32-bit MurmurHash3 (`SklearnArrayOps::murmurhash3_32`); with `alternate_sign: true` the sign comes from the top bit of the same hash, so collisions cancel in expectation.
- Sparse inputs (`CsrMat`) are preserved by `MaxAbsScaler`, `StandardScaler(with_mean: false)`, `Normalizer`, `Binarizer`, `SimpleImputer` (`missing_values != 0`), `PolynomialFeatures`, `OneHotEncoder`; others return `ERR_PRE_SPARSE_UNSUPPORTED` rather than silently densifying (an explicit `to_dense()` is required).

## 4.7 Migration table (scikit-learn -> Vetra)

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

# 5. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 5.1 Cross-Language Parity Map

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

## 5.2 Contract Matrix

| Component | Fit Complexity | Transform Complexity | Ownership & State | Thread-Safety |
| :--- | :--- | :--- | :--- | :--- |
| `StandardScaler` / `MinMaxScaler` | `O(n d)` (Welford / SIMD) | `O(m d)` | Owns `mean_`, `scale_`, `var_` | `partial_fit` `&mut self`; `transform` concurrent-safe |
| `QuantileTransformer` | `O(n log n · d)` | `O(m d log n_quantiles)` | Owns `quantiles_`, `references_` | `transform` concurrent-safe |
| `OneHotEncoder` | `O(n d)` | `O(m d)` (sparse or dense) | Owns `categories_` | `transform` concurrent-safe |
| `TargetEncoder` | `O(cv · n d)` (out-of-fold) | `O(m d)` | Owns smoothed `encodings_` | `fit_transform` uses internal CV; `transform` concurrent-safe |
| `IterativeImputer` (MICE) | `O(max_iter · d · reg_fit)` | `O(max_iter · d · reg_pred)` | Owns per-feature regressors & `initial_imputer_stats_` | `transform` concurrent-safe |
| `TfidfVectorizer` (`$tree`) | `O(total_tokens)` | `O(query_tokens)` | Owns `$tree[u32]` `vocab_trie_`, `vocabulary_`, `idf_` | `transform` concurrent-safe |
| `RFE` / `RFECV` | `O((d / step) · est_fit)` | `O(m · k)` | Owns `support_`, `ranking_` | `transform` concurrent-safe |

## 5.3 Edge Cases & Invariants

1. **Zero-variance columns in `StandardScaler` / `MinMaxScaler`**: when a feature has `std == 0` or `data_max == data_min`, `scale_` is set to `1.0` so `transform` produces `0.0` rather than `NaN` from `0 / 0`.
2. **Unknown categories in `OneHotEncoder` / `OrdinalEncoder`**: `handle_unknown: "error"` fails at `transform` on unseen categories; set `handle_unknown: "ignore"` (all-zero row for one-hot) or `"use_encoded_value"` (`unknown_value`) for production inference.
3. **`PowerTransformer(method: "box-cox")`**: strictly requires `X > 0`; negative or zero entries raise `ERR_PRE_BOXCOX_NONPOSITIVE`—use `"yeo-johnson"` when zero or negative values are possible.
4. **`TargetEncoder` leakage**: always use `fit_transform(X_train, y_train)` (which performs internal `cv`-fold out-of-fold encoding) rather than `fit(X_train, y_train)` followed by `transform(X_train)`.
5. **`CountVectorizer` / `TfidfVectorizer` `min_df` / `max_df` pruning**: if `min_df > max_df` (`ERR_PRE_DF_RANGE`) or all tokens are pruned (`ERR_PRE_EMPTY_VOCABULARY`), `fit` fails.
6. **`chi2` non-negativity**: `chi2(X, y)` requires non-negative features (`X >= 0`); negative entries return `PreprocError::ERR_PRE_NEGATIVE_INPUT`.
7. **`handle_unknown: "infrequent_if_exist"`**: unseen categories map to the infrequent bucket if one exists, else behave as `"ignore"`.
8. **`drop: "if_binary"`** drops the first category only for 2-category columns; `inverse_transform` of an all-zero row for a dropped column returns the dropped category.
9. **Constant columns** in `SelectKBest`/`f_classif` yield `NaN` F-statistics; `SelectKBest` ranks `NaN` last (never selected before a finite score).

## 5.4 Worked Example — Imputation + Scaling + `SelectKBest` & `TfidfVectorizer`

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

## 5.5 Performance, Platform & Test Guidance

- **SIMD & Radix-Trie Acceleration**: `StandardScaler`, `MinMaxScaler`, and `Normalizer` execute in streaming `$std::simd` AVX-512/NEON loops; `CountVectorizer` and `TfidfVectorizer` index n-grams in cache-friendly `$tree[u32]` radix tries.
- **Testing & Benchmarks**:
  - **Invertibility tests**: verify `scaler.inverse_transform(scaler.transform(X))` recovers `X` within `1e-12` (`f64`) for all invertible scalers and encoders.
  - **Streaming `partial_fit`**: verify `StandardScaler::partial_fit` over mini-batches matches batch `fit` within `1e-12`.
  - **Benchmarks**: measure `TfidfVectorizer` throughput (`MB/s` of raw UTF-8 documents) and `KNNImputer` vs `IterativeImputer` wall time on 20% missingness matrices.
- **Cross-links**: [`std-ml-library.md`](std-ml-library.md), [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md), [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md).

