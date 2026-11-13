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

---

# 4. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 4.1 Cross-Language Parity Map

| Capability | C / C++ (mlpack / Dlib) | Python (scikit-learn) | Rust (`linfa-preprocessing` / `tfidf`) | Java (Smile / Weka) | Vetra `$std::ml::preprocessing` / `impute` / `feature_*` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Scalers & normalizers | `mlpack::StandardScaler` | `StandardScaler`, `MinMaxScaler`, `RobustScaler`, `Normalizer` | `linfa_preprocessing::linear_scaling` | `Standardizer`, `Scaler` | `StandardScaler`, `MinMaxScaler`, `MaxAbsScaler`, `RobustScaler`, `Normalizer` |
| Non-linear & splines | custom | `QuantileTransformer`, `PowerTransformer`, `SplineTransformer` | custom | `BoxCox` | `QuantileTransformer`, `PowerTransformer`, `KBinsDiscretizer`, `SplineTransformer` |
| Categorical & target enc | custom | `OneHotEncoder`, `OrdinalEncoder`, `TargetEncoder` | `OneHotEncoder` | `OneHotEncoder` | `OneHotEncoder`, `OrdinalEncoder`, `LabelEncoder`, `TargetEncoder` |
| Imputation | custom | `SimpleImputer`, `IterativeImputer`, `KNNImputer` | custom | `MissingValueImputation` | `SimpleImputer`, `IterativeImputer`, `KNNImputer`, `MissingIndicator` |
| Text & feature hashing | custom | `CountVectorizer`, `TfidfVectorizer`, `HashingVectorizer` | `CountVectorizer`, `TfIdf` | `BagOfWords`, `TFIDF` | `CountVectorizer`, `TfidfVectorizer`, `HashingVectorizer` (`$tree` trie) |
| Feature selection | custom | `VarianceThreshold`, `SelectKBest`, `RFE`, `SelectFromModel` | custom | `InformationGain` | `VarianceThreshold`, `SelectKBest`, `RFE`, `RFECV`, `SequentialFeatureSelector` |

## 4.2 Contract Matrix

| Component | Fit Complexity | Transform Complexity | Ownership & State | Thread-Safety |
| :--- | :--- | :--- | :--- | :--- |
| `StandardScaler` / `MinMaxScaler` | `O(n d)` (Welford / SIMD) | `O(m d)` | Owns `mean_`, `scale_`, `var_` | `partial_fit` `&mut self`; `transform` concurrent-safe |
| `QuantileTransformer` | `O(n log n · d)` | `O(m d log n_quantiles)` | Owns `quantiles_`, `references_` | `transform` concurrent-safe |
| `OneHotEncoder` | `O(n d)` | `O(m d)` (sparse or dense) | Owns `categories_` | `transform` concurrent-safe |
| `TargetEncoder` | `O(cv · n d)` (out-of-fold) | `O(m d)` | Owns smoothed `encodings_` | `fit_transform` uses internal CV; `transform` concurrent-safe |
| `IterativeImputer` (MICE) | `O(max_iter · d · reg_fit)` | `O(max_iter · d · reg_pred)` | Owns per-feature regressors & `initial_imputer_stats_` | `transform` concurrent-safe |
| `TfidfVectorizer` (`$tree`) | `O(total_tokens)` | `O(query_tokens)` | Owns `$tree[u32]` `vocab_trie_`, `vocabulary_`, `idf_` | `transform` concurrent-safe |
| `RFE` / `RFECV` | `O((d / step) · est_fit)` | `O(m · k)` | Owns `support_`, `ranking_` | `transform` concurrent-safe |

## 4.3 Edge Cases & Invariants

1. **Zero-variance columns in `StandardScaler` / `MinMaxScaler`**: when a feature has `std == 0` or `data_max == data_min`, `scale_` is set to `1.0` so `transform` produces `0.0` rather than `NaN` from `0 / 0`.
2. **Unknown categories in `OneHotEncoder` / `OrdinalEncoder`**: `handle_unknown: "error"` fails at `transform` on unseen categories; set `handle_unknown: "ignore"` (all-zero row for one-hot) or `"use_encoded_value"` (`unknown_value`) for production inference.
3. **`PowerTransformer(method: "box-cox")`**: strictly requires `X > 0`; negative or zero entries raise `MlError`—use `"yeo-johnson"` when zero or negative values are possible.
4. **`TargetEncoder` leakage**: always use `fit_transform(X_train, y_train)` (which performs internal `cv`-fold out-of-fold encoding) rather than `fit(X_train, y_train)` followed by `transform(X_train)`.
5. **`CountVectorizer` / `TfidfVectorizer` `min_df` / `max_df` pruning**: if `min_df > max_df` or all tokens are pruned, `fit` raises `MlError` (empty vocabulary).
6. **`chi2` non-negativity**: `chi2(X, y)` requires non-negative features (`X >= 0`); negative entries raise `MlError`.

## 4.4 Worked Example — Imputation + Scaling + `SelectKBest` & `TfidfVectorizer`

```vetra
$import: { $std::ml; }

$fn: preprocess_tabular_and_text(
    &Mat[float64] X_num,
    &$arr[f64] y_num,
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

## 4.5 Performance, Platform & Test Guidance

- **SIMD & Radix-Trie Acceleration**: `StandardScaler`, `MinMaxScaler`, and `Normalizer` execute in streaming `$std::simd` AVX-512/NEON loops; `CountVectorizer` and `TfidfVectorizer` index n-grams in cache-friendly `$tree[u32]` radix tries.
- **Testing & Benchmarks**:
  - **Invertibility tests**: verify `scaler.inverse_transform(scaler.transform(X))` recovers `X` within `1e-12` (`f64`) for all invertible scalers and encoders.
  - **Streaming `partial_fit`**: verify `StandardScaler::partial_fit` over mini-batches matches batch `fit` within `1e-12`.
  - **Benchmarks**: measure `TfidfVectorizer` throughput (`MB/s` of raw UTF-8 documents) and `KNNImputer` vs `IterativeImputer` wall time on 20% missingness matrices.
- **Cross-links**: [`std-ml-library.md`](std-ml-library.md), [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md), [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md).

