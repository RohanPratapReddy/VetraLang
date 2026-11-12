# ML PACKAGE MEMBER: PREPROCESSING, IMPUTATION, FEATURE EXTRACTION & SELECTION ($std::ml::preprocessing, impute, feature_extraction, feature_selection)

- **NOTE**: Member #2 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-ml-library.md`](std-ml-library.md), `$default` scope). Provides full parity with `sklearn.preprocessing`, `sklearn.impute`, `sklearn.feature_extraction` (`dict`/`text`/`image`), and `sklearn.feature_selection`, accelerated by `$std::simd` vectorization, [`$std::dataframe`](../db/std-dataframe-library.md), and [`FeatureStatScorer`](../math/std-advmath-combinatorics-prob-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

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

$stmac: $FeatureFitTransformFSM {
    $states: [ $state_feat_unfitted, $state_feat_scanning, $state_feat_fitted, $state_feat_transforming ];
    $initial: $state_feat_unfitted;
    $transitions: [
        $state_feat_unfitted -> $state_feat_scanning,
        $state_feat_scanning -> $state_feat_fitted,
        $state_feat_fitted -> $state_feat_transforming,
        $state_feat_transforming -> $state_feat_fitted
    ];
}

$export: {
    StandardScaler, MinMaxScaler, MaxAbsScaler, RobustScaler, Normalizer, KernelCenterer,
    QuantileTransformer, PowerTransformer, KBinsDiscretizer, Binarizer, PolynomialFeatures, SplineTransformer, FunctionTransformer,
    OneHotEncoder, OrdinalEncoder, LabelEncoder, LabelBinarizer, MultiLabelBinarizer, TargetEncoder, PreprocessingOps,
    SimpleImputer, IterativeImputer, KNNImputer, MissingIndicator,
    DictVectorizer, FeatureHasher, CountVectorizer, TfidfTransformer, TfidfVectorizer, HashingVectorizer, PatchExtractor, ImageFeatureOps,
    SelectorMixin, VarianceThreshold, SelectKBest, SelectPercentile, SelectFpr, SelectFdr, SelectFwe, GenericUnivariateSelect,
    RFE, RFECV, SelectFromModel, SequentialFeatureSelector, chi2,
    $FeatureFitTransformFSM, $state_feat_unfitted, $state_feat_scanning, $state_feat_fitted, $state_feat_transforming
};
```

