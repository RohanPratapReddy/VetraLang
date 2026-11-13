# ML PACKAGE MEMBER: DECISION TREES, ENSEMBLES, MULTI-OUTPUT, SEMI-SUPERVISED & MLP/RBM ($std::ml::tree, ensemble, multiclass, multioutput, semi_supervised, dummy, neural_network)

- **NOTE**: Member #4 of the **`std-ml`** (`$std::ml` / `$std::sklearn`) Standard Library Package ([`std-ml-library.md`](std-ml-library.md), `$default` scope). Backed natively by **`$tree` & `$trees` containers** ([`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md)), **`$graph` (`StaticCsrGraph` / `DAG`)** ([`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md)), [`FeatureHistogramSplitter`](../core/std-algo-library.md), `$buf` SIMD 256-bin histogram slabs in `$vmem.$tier0_cache`, `$worker_pool` parallel tree ensembles, and **`$EnsembleFitFSM` (`$stmac`)**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE (execution model, Hyper-Async)**: every `fit` / `partial_fit` / `predict*` / `apply` / `decision_path` / `staged_*` call documented below is class `COMPUTE` (runs on the calling routine, never parks it) **except** the work-farming calls that fan trees or folds out to the `$worker_pool`; for each of those the doc lists an `*_async` twin returning `$handle[Result[T, TreeEnsembleError]]` that completes via `$intr_cycle` (`fit_async`, `predict_proba_async`, ...). A sync name on a `$worker_pool` fit is sugar for `fit_async(...).await?` on the calling routine. **No call in this document is a `SYNC-GATE`.** The only gates touched indirectly are the TLB/page-table commit when a `$tree` slab grows and the atomic `__pipeline__` slot commit when a fit is scheduled on a `$pl`; both are engine-owned.
- **NOTE (return convention)**: the compact one-line class declarations of Sections 1-3 are written in the *shape* form of `std-ml-library.md` (`fit(...) -> Self`). The normative fallible signature is `Result[T, TreeEnsembleError]` for every fit/predict/transform method (Section 0.2); `TreeEnsembleError` embeds the generic `MlError` kinds (`NotFittedError`, `InvalidParameterError`, `DimensionMismatchError`, `NaNOrInfInputError`) as the first four variants so both enums stay convertible with `?`.
- **NOTE (error band)**: this document owns `TreeEnsembleError` (`@error_band("E9620..E9639")`, ML/DL-runtime band `E9600..E9699`; `MlError` keeps `E9600..E9619`). See Section 0.3.

> **Round-2 coverage**: scikit-learn `tree` (`_tree.Tree`, cost-complexity pruning, `decision_path`, `export_text`, `export_graphviz`, `plot_tree`), `ensemble` (all 16 public estimators + `BaseEnsemble`), `multiclass`, `multioutput`, `semi_supervised`, `dummy`, `neural_network`; XGBoost / LightGBM / CatBoost feature concepts (DART, GOSS, EFB, ranking objectives, linear trees, categorical splits, early stopping, TreeSHAP) mapped onto the histogram GBDT surface; `smartcore` / `linfa-trees` (Rust) and Smile / Tribuo / XGBoost4J (Java) as parity-table columns.

## TABLE OF CONTENTS

0. Foundations: execution classes, return convention, error enum, shared parameter vocabulary
1. Decision trees and tree-structure export (`tree`)
2. Random forests, boosting, histogram GBDT, voting, stacking, isolation forest (`ensemble`)
3. Multi-class/output meta-estimators, semi-supervised, dummy, MLP/RBM
4. Interpretation: importances, `decision_path`, TreeSHAP, partial dependence on trees
5. `$stmac` `$EnsembleFitFSM`, ML<->DL bridge, `$export`
6. Reference addendum: parity map, contract matrix, edge cases, worked examples, tests/benchmarks

---

# 0. FOUNDATIONS

## 0.1 Execution classes of the whole package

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
| Any save/load (`.vtr`/`.vml`) | `ASYNC` | file I/O | see [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md) |

`SYNC-GATE`: none. Cancellation: dropping the `$handle` of a `fit_async` cancels at the next tree/stage/epoch boundary; the estimator stays in `$state_ml_unfitted` (a cancelled fit never leaves a half-fitted forest visible).

## 0.2 Shared parameter vocabulary (all tree-based estimators)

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
| `monotonic_cst` | `Option[$arr[i8]]` | per-feature `-1`/`0`/`+1`; classifiers support binary targets only; unsupported with multi-output, multiclass, sparse `X` or `NaN` + `categorical` (see Section 0.4) |
| `n_jobs` | `Option[usize]` `None` | `None` = all `$worker_pool` lanes the `$tc` grants; `Some(1)` = `COMPUTE` on the caller |

Fractional `min_samples_*` are intentionally separate parameters (Vetra has no `int | float` union default; scikit-learn's behaviour of reading a float as a fraction is a frequent source of silent errors).

## 0.3 Error enum (`TreeEnsembleError`, `E9620..E9639`)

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

Warnings (`n_estimators < 10` leaves samples never out-of-bag, `max_iter` reached) are diagnostics of class `W_ML_*`, not enum variants (see [`std-ml-library.md`](std-ml-library.md) `MlError::ConvergenceWarning`).

## 0.4 Missing values, categoricals, sparse input and `sample_weight` support matrix

| Estimator family | `NaN` in `X` | Categorical splits | Sparse `X` (`CsrMat`) | `sample_weight` | `monotonic_cst` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `DecisionTree*` (`splitter="best"`) | native (learned `missing_go_to_left` per node, scikit-learn >= 1.3 semantics) | no (use `OrdinalEncoder`/`TargetEncoder` from [`std-ml-preprocessing-features-library.md`](std-ml-preprocessing-features-library.md)) | yes (`splitter="best"` only) | yes | yes (binary clf / regression) |
| `ExtraTree*` (`splitter="random"`) | native | no | yes | yes | yes |
| `RandomForest*`, `ExtraTrees*` | native (inherit the tree) | no | yes (`RandomForest*` bootstrap sparse) | yes | yes |
| `GradientBoosting*` | rejected (`ERR_TREE_NAN_INPUT`); impute first | no | yes | yes | no |
| `HistGradientBoosting*` | native; NaN routed by learned `missing_go_left`; if no NaN seen in training, NaN at predict goes to the child with more samples | native (`categorical_features` indices or `"from_dtype"`; `<= 255` categories, bitset split `categorical_bitset: uint64 x 4`) | densified at binning | yes | yes (binary clf / regression) |
| `AdaBoost*`, `Bagging*` | delegated to the base estimator | delegated | delegated | `AdaBoost` requires base `sample_weight`; `Bagging` resamples rows | delegated |
| `IsolationForest` | rejected | no | yes (CSR) | no | no |
| `MLP*`, `BernoulliRBM` | rejected | no | yes (first layer sparse GEMM) | no | no |

Binning for `HistGradientBoosting*`: up to `max_bins <- 255` quantile bins per numeric feature (bin `255` is reserved for missing), computed on a `subsample <- 200_000` row sample so binning cost is independent of `n`.

## 0.5 Numeric and determinism notes

- Impurity and gradient sums use `float64` accumulators with Kahan-compensated adds; the exact splitter evaluates midpoints `(x_i + x_{i+1})/2` and falls back to `x_i` when the midpoint rounds to `x_{i+1}` (scikit-learn behaviour; avoids degenerate empty children).
- Leaf `value` for classification stores weighted class **counts** internally; `predict_proba` normalises (row sum `1.0` within `1e-12`).
- Reproducibility contract: for equal `random_state`, equal `X`/`y`/`sample_weight` and equal Vetra version, `fit` produces a bit-identical `$tree` on x86-64 and ARM64 (FMA contraction is disabled in splitter reductions; vector width only affects speed, not result because reductions are pairwise over fixed 256-row blocks).
- `HistGradientBoosting*` histograms are `uint64` fixed-point (`gradient * 2^24`, rounded to nearest-even) so accumulation is associative and thread-count independent.

---

# 1. DECISION TREES & TREE STRUCTURE EXPORT (`$std::ml::tree`)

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
    $mtd: "children_left"($self_ref) -> $arr[i64];     # -1 for leaves
    $mtd: "children_right"($self_ref) -> $arr[i64];
    $mtd: "feature"($self_ref) -> $arr[i64];
    $mtd: "threshold"($self_ref) -> $arr[float64];
    $mtd: "impurity"($self_ref) -> $arr[float64];
    $mtd: "n_node_samples"($self_ref) -> $arr[usize];
    $mtd: "weighted_n_node_samples"($self_ref) -> $arr[float64];
    $mtd: "missing_go_to_left"($self_ref) -> $arr[bool];
    $mtd: "value"($self_ref) -> Tensor[float64];
    $mtd: "compute_node_depths"($self_ref) -> $arr[usize];            # O(node_count)
    $mtd: "compute_feature_importances"($self_ref, bool normalize <- true) -> $arr[float64];
}

$cls: "DecisionTreeClassifier" {
    $field: $tree[DecisionNodePayload] tree_container_; $field: TreeStruct tree_; $field: $arr[i64] classes_; $field: $arr[float64] feature_importances_;
    $field: usize n_features_in_; $field: usize n_outputs_;
    $mtd: "new"(str criterion <- "gini", str splitter <- "best", Option[usize] max_depth <- None, usize min_samples_split <- 2u, usize min_samples_leaf <- 1u, float64 ccp_alpha <- 0.0, Option[u64] random_state <- None, Option[usize] max_leaf_nodes <- None, float64 min_impurity_decrease <- 0.0, Option[ClassWeight] class_weight <- None, Option[$arr[i8]] monotonic_cst <- None) -> DecisionTreeClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[DecisionTreeClassifier, TreeEnsembleError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "predict_log_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "apply"($self_ref, &Mat[float64] X) -> Result[$arr[usize], TreeEnsembleError];            # leaf id per row
    $mtd: "decision_path"($self_ref, &Mat[float64] X) -> Result[CsrMat[u8], TreeEnsembleError];     # rows x node_count indicator
    $mtd: "get_depth"($self_ref) -> usize;
    $mtd: "get_n_leaves"($self_ref) -> usize;
    $mtd: "score"($self_ref, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[float64, TreeEnsembleError];
    $mtd: "cost_complexity_pruning_path"($self_ref, &Mat[float64] X, &$arr[i64] y) -> Result[($arr[float64] ccp_alphas, $arr[float64] impurities), TreeEnsembleError];
}

$cls: "DecisionTreeRegressor" {
    $field: $tree[DecisionNodePayload] tree_container_; $field: TreeStruct tree_; $field: $arr[float64] feature_importances_;
    $field: usize n_features_in_; $field: usize n_outputs_;
    $mtd: "new"(str criterion <- "squared_error", str splitter <- "best", Option[usize] max_depth <- None, usize min_samples_split <- 2u, usize min_samples_leaf <- 1u, float64 ccp_alpha <- 0.0, Option[u64] random_state <- None, Option[usize] max_leaf_nodes <- None, float64 min_impurity_decrease <- 0.0, Option[$arr[i8]] monotonic_cst <- None) -> DecisionTreeRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[DecisionTreeRegressor, TreeEnsembleError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];
    $mtd: "apply"($self_ref, &Mat[float64] X) -> Result[$arr[usize], TreeEnsembleError];
    $mtd: "decision_path"($self_ref, &Mat[float64] X) -> Result[CsrMat[u8], TreeEnsembleError];
    $mtd: "get_depth"($self_ref) -> usize;
    $mtd: "get_n_leaves"($self_ref) -> usize;
    $mtd: "cost_complexity_pruning_path"($self_ref, &Mat[float64] X, &$arr[float64] y) -> Result[($arr[float64] ccp_alphas, $arr[float64] impurities), TreeEnsembleError];
}

$cls: "ExtraTreeClassifier" { $field: $tree[DecisionNodePayload] tree_container_; $mtd: "new"(str criterion <- "gini", Option[usize] max_depth <- None, Option[u64] random_state <- None) -> ExtraTreeClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[ExtraTreeClassifier, TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "ExtraTreeRegressor" { $field: $tree[DecisionNodePayload] tree_container_; $mtd: "new"(str criterion <- "squared_error", Option[usize] max_depth <- None, Option[u64] random_state <- None) -> ExtraTreeRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> Result[ExtraTreeRegressor, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }

$fn: "export_text"(const &$tree[DecisionNodePayload] tree, Option[&$list[String]] feature_names <- None, usize max_depth <- 10u, usize decimals <- 2u, bool show_weights <- false) -> String;
$fn: "export_graphviz"(const &$tree[DecisionNodePayload] tree, Option[&$list[String]] feature_names <- None, Option[&$list[String]] class_names <- None, bool filled <- true, bool rounded <- false, bool proportion <- false, bool impurity <- true) -> String;
$fn: "export_flowchart"(const &$tree[DecisionNodePayload] tree, Option[&$list[String]] feature_names <- None) -> FlowchartGraph;      # tree -> $std::flowchart graph (diamonds = splits, stadiums = leaves)
$fn: "plot_tree_ascii"(const &$tree[DecisionNodePayload] tree, Option[&$list[String]] feature_names <- None, usize max_depth <- 4u) -> String;   # BoxStyle::UnicodeRounded via std-flowchart render
```

## 1.1 Growth algorithm, splitters and complexity (CART)

- **Exact splitter** (`splitter="best"`): for each of `max_features` randomly drawn features (drawn without replacement, constant features skipped without counting), sort the node's samples by that feature (`O(n_t log n_t)`; presorted index arrays are reused across levels when `n_features * n_t` fits `$tier0_cache`) and sweep all midpoints, updating left/right class histograms or running `sum`/`sum_sq` in `O(1)` per step. Total fit `O(m_try * n log n * depth)`, memory `O(n)` per worker plus the `$tree`.
- **Random splitter** (`splitter="random"`, ExtraTree): one uniform threshold in `[min, max]` per drawn feature; best of the drawn thresholds wins. Fit `O(m_try * n * depth)` with no sort.
- **Growth order**: depth-first when `max_leaf_nodes` is `None`; best-first (a binary heap keyed by the node's weighted impurity improvement) otherwise.
- **Regression criteria**: `squared_error` (variance), `friedman_mse` (`n_L n_R/(n_L+n_R) (mean_L - mean_R)^2`), `absolute_error` (median; `O(n log n)` per node via two-heap `WeightedMedianCalculator`), `poisson` (half Poisson deviance; requires `y >= 0`, else `ERR_TREE_INVALID_PARAM`).
- **Multi-output**: `y` may be `Mat[...]` (use the `*Multi` overloads `fit_multi(X, Y: Mat[...])`); the node impurity is the mean of the per-output impurities; `predict` returns `Mat`.
- **Parallelism class**: single-tree fit is `COMPUTE`; the feature loop is not parallel (parallelism lives at the ensemble level).

## 1.2 Cost-complexity pruning (`ccp_alpha`)

For a subtree `T_t` rooted at node `t`, effective alpha `alpha_eff(t) = (R(t) - R(T_t)) / (|leaves(T_t)| - 1)` where `R` is the total weighted impurity. `cost_complexity_pruning_path` repeatedly collapses the node of smallest `alpha_eff` (weakest link) and returns the monotone sequences `ccp_alphas`, `impurities` (`O(node_count log node_count)` with a min-heap; `ccp_alphas[0] == 0.0`, last value prunes to the root). `fit` with `ccp_alpha > 0` prunes in the same pass. Pruning is deterministic and never depends on `random_state`.

## 1.3 Export formats

| Function | Output | Notes |
| :--- | :--- | :--- |
| `export_text` | indented text rules (`|--- feature_2 <= 2.45`) | `max_depth` truncates with `...`; `show_weights` prints class weights; `decimals` bounds thresholds |
| `export_graphviz` | DOT string | feature/class names substituted; `proportion` shows sample fractions |
| `export_flowchart` | `FlowchartGraph` ([`std-flowchart-library.md`](../graphics-flow/std-flowchart-library.md)) | one `FlowShape::Diamond` per split with `-?[x[f] <= t]->>` / `-?[else]->>` edges; leaves are `FlowShape::Stadium`; allows `.display()` and `.to_mermaid()` |
| `plot_tree_ascii` | Unicode/ASCII art | wrapper over `export_flowchart(...).to_ansi_box(...)` |
| `.vtr` | binary `$tree` image | see Section 6.3; CRC-checked, no pointers |

---

# 2. RANDOM FORESTS, BOOSTING, HISTOGRAM GBDT, VOTING, STACKING & ISOLATION FOREST (`$std::ml::ensemble`)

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
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[RandomForestClassifier, TreeEnsembleError];
    $mtd: "fit_async"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> $handle[Result[RandomForestClassifier, TreeEnsembleError]];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "apply"($self_ref, &Mat[float64] X) -> Result[Mat[usize], TreeEnsembleError];            # [n_samples, n_estimators] leaf ids
    $mtd: "decision_path"($self_ref, &Mat[float64] X) -> Result[(CsrMat[u8] indicator, $arr[usize] n_nodes_ptr), TreeEnsembleError];
    $mtd: "score"($self_ref, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[float64, TreeEnsembleError];
}

$cls: "RandomForestRegressor" {
    $field: $trees[DecisionTreeRegressor] estimators_; $field: $arr[float64] feature_importances_; $field: Option[float64] oob_score_; $field: Option[$arr[float64]] oob_prediction_;
    $mtd: "new"(usize n_estimators <- 100u, str criterion <- "squared_error", Option[usize] max_depth <- None, float64 max_features <- 1.0, bool bootstrap <- true, bool oob_score <- false, Option[usize] max_samples <- None, Option[u64] random_state <- None, Option[usize] n_jobs <- None, bool warm_start <- false) -> RandomForestRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[RandomForestRegressor, TreeEnsembleError];
    $mtd: "fit_async"($self_mut, &Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> $handle[Result[RandomForestRegressor, TreeEnsembleError]];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];
    $mtd: "predict_quantiles"($self_ref, &Mat[float64] X, &$arr[float64] quantiles) -> Result[Mat[float64], TreeEnsembleError];   # quantile regression forest: weighted leaf-sample quantiles
}

$cls: "ExtraTreesClassifier" { $field: $trees[ExtraTreeClassifier] estimators_; $field: $arr[float64] feature_importances_; $mtd: "new"(usize n_estimators <- 100u, Option[usize] max_depth <- None, bool bootstrap <- false, bool oob_score <- false, Option[u64] random_state <- None, Option[usize] n_jobs <- None) -> ExtraTreesClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[ExtraTreesClassifier, TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "ExtraTreesRegressor" { $field: $trees[ExtraTreeRegressor] estimators_; $field: $arr[float64] feature_importances_; $mtd: "new"(usize n_estimators <- 100u, Option[usize] max_depth <- None, bool bootstrap <- false, Option[u64] random_state <- None, Option[usize] n_jobs <- None) -> ExtraTreesRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> Result[ExtraTreesRegressor, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }

$cls: "GradientBoostingClassifier" {
    $field: $trees[DecisionTreeRegressor] estimators_; $field: $arr[float64] train_score_; $field: $arr[float64] feature_importances_; $field: usize n_estimators_; $field: Option[$arr[float64]] oob_improvement_;
    $mtd: "new"(str loss <- "log_loss", float64 learning_rate <- 0.1, usize n_estimators <- 100u, float64 subsample <- 1.0, usize max_depth <- 3u, str criterion <- "friedman_mse", Option[usize] n_iter_no_change <- None, float64 validation_fraction <- 0.1, float64 tol <- 1e-4, Option[u64] random_state <- None) -> GradientBoostingClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[GradientBoostingClassifier, TreeEnsembleError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "decision_function"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];   # raw additive scores (log-odds)
    $mtd: "staged_predict_proba"($self_ref, &Mat[float64] X) -> Result[$list[Mat[float64]], TreeEnsembleError];
    $mtd: "staged_decision_function"($self_ref, &Mat[float64] X) -> Result[$list[Mat[float64]], TreeEnsembleError];
}

$cls: "GradientBoostingRegressor" {
    $field: $trees[DecisionTreeRegressor] estimators_; $field: $arr[float64] train_score_; $field: $arr[float64] feature_importances_; $field: usize n_estimators_;
    $mtd: "new"(str loss <- "squared_error", float64 learning_rate <- 0.1, usize n_estimators <- 100u, usize max_depth <- 3u, float64 alpha <- 0.9, float64 subsample <- 1.0, Option[usize] n_iter_no_change <- None, float64 validation_fraction <- 0.1, Option[u64] random_state <- None) -> GradientBoostingRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[GradientBoostingRegressor, TreeEnsembleError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];
    $mtd: "staged_predict"($self_ref, &Mat[float64] X) -> Result[$list[$arr[float64]], TreeEnsembleError];
}

$cls: "HistGradientBoostingClassifier" { # LightGBM-style 256-bin histogram GBDT using $trees & $buf in $vmem.$tier0_cache
    $field: $trees[HistNodePayload] forest_; $field: $buf[uint64:256] hist_bins_; $field: u32 n_iter_; $field: bool is_categorical_;
    $field: $arr[float64] train_score_; $field: Option[$arr[float64]] validation_score_; $field: $arr[i64] classes_; $field: u32 n_trees_per_iteration_;
    $mtd: "new"(str loss <- "log_loss", float64 learning_rate <- 0.1, u32 max_iter <- 100u, usize max_leaf_nodes <- 31u, Option[usize] max_depth <- None, usize min_samples_leaf <- 20u, float64 l2_regularization <- 0.0, usize max_bins <- 255u, Option[$arr[usize]] categorical_features <- None, Option[$arr[i8]] monotonic_cst <- None, Option[$list[$list[usize]]] interaction_cst <- None, Option[bool] early_stopping <- None, str scoring <- "loss", float64 validation_fraction <- 0.1, u32 n_iter_no_change <- 10u, float64 tol <- 1e-7, Option[ClassWeight] class_weight <- None, Option[u64] random_state <- None) -> HistGradientBoostingClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[HistGradientBoostingClassifier, TreeEnsembleError];
    $mtd: "fit_async"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[float64]] sample_weight <- None) -> $handle[Result[HistGradientBoostingClassifier, TreeEnsembleError]];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "decision_function"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "staged_predict_proba"($self_ref, &Mat[float64] X) -> Result[$list[Mat[float64]], TreeEnsembleError];
}

$cls: "HistGradientBoostingRegressor" {
    $field: $trees[HistNodePayload] forest_; $field: $buf[uint64:256] hist_bins_; $field: u32 n_iter_; $field: $arr[float64] train_score_;
    $mtd: "new"(str loss <- "squared_error", float64 learning_rate <- 0.1, u32 max_iter <- 100u, usize max_leaf_nodes <- 31u, Option[usize] max_depth <- None, usize min_samples_leaf <- 20u, float64 l2_regularization <- 0.0, usize max_bins <- 255u, float64 quantile <- 0.5, Option[$arr[usize]] categorical_features <- None, Option[$arr[i8]] monotonic_cst <- None, Option[bool] early_stopping <- None, u32 n_iter_no_change <- 10u, Option[u64] random_state <- None) -> HistGradientBoostingRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> Result[HistGradientBoostingRegressor, TreeEnsembleError];
    $mtd: "fit_async"($self_mut, &Mat[float64] X, &$arr[float64] y, Option[&$arr[float64]] sample_weight <- None) -> $handle[Result[HistGradientBoostingRegressor, TreeEnsembleError]];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];
    $mtd: "staged_predict"($self_ref, &Mat[float64] X) -> Result[$list[$arr[float64]], TreeEnsembleError];
}

$cls: "AdaBoostClassifier" { $field: $trees[DecisionTreeClassifier] estimators_; $field: $arr[float64] estimator_weights_; $field: $arr[float64] estimator_errors_; $mtd: "new"(usize n_estimators <- 50u, float64 learning_rate <- 1.0, Option[u64] random_state <- None) -> AdaBoostClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[AdaBoostClassifier, TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; $mtd: "staged_predict"($self_ref, &Mat[float64] X) -> Result[$list[$arr[i64]], TreeEnsembleError]; }
$cls: "AdaBoostRegressor" { $field: $trees[DecisionTreeRegressor] estimators_; $field: $arr[float64] estimator_weights_; $mtd: "new"(usize n_estimators <- 50u, float64 learning_rate <- 1.0, str loss <- "linear", Option[u64] random_state <- None) -> AdaBoostRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> Result[AdaBoostRegressor, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }
$cls: "BaggingClassifier" { $field: $trees[BaseEstimator] estimators_; $field: $list[$arr[usize]] estimators_features_; $field: Option[float64] oob_score_; $mtd: "new"[E: ClassifierMixin](Option[E] estimator <- None, usize n_estimators <- 10u, float64 max_samples <- 1.0, float64 max_features <- 1.0, bool bootstrap <- true, bool bootstrap_features <- false, bool oob_score <- false, Option[u64] random_state <- None) -> BaggingClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[BaggingClassifier, TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "BaggingRegressor" { $field: $trees[BaseEstimator] estimators_; $mtd: "new"[E: RegressorMixin](Option[E] estimator <- None, usize n_estimators <- 10u, float64 max_samples <- 1.0, float64 max_features <- 1.0, bool bootstrap <- true, bool oob_score <- false, Option[u64] random_state <- None) -> BaggingRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> Result[BaggingRegressor, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }

$cls: "VotingClassifier" { $mtd: "new"(&$list[(String, BaseEstimator)] estimators, str voting <- "hard", Option[$arr[float64]] weights <- None, bool flatten_transform <- true) -> VotingClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[VotingClassifier, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "VotingRegressor" { $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[$arr[float64]] weights <- None) -> VotingRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> Result[VotingRegressor, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "StackingClassifier" { $field: $graph[EnsembleStageEdge] stacking_dag_; $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[BaseEstimator] final_estimator <- None, u32 cv <- 5u, str stack_method <- "auto", bool passthrough <- false) -> StackingClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[StackingClassifier, TreeEnsembleError]; $mtd: "fit_async"($self_mut, &Mat[float64] X, &$arr[i64] y) -> $handle[Result[StackingClassifier, TreeEnsembleError]]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "StackingRegressor" { $field: $graph[EnsembleStageEdge] stacking_dag_; $mtd: "new"(&$list[(String, BaseEstimator)] estimators, Option[BaseEstimator] final_estimator <- None, u32 cv <- 5u, bool passthrough <- false) -> StackingRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> Result[StackingRegressor, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }

$cls: "IsolationForest" { $field: $trees[ExtraTreeRegressor] estimators_; $field: float64 offset_; $field: usize max_samples_; $mtd: "new"(usize n_estimators <- 100u, str contamination <- "auto", Option[usize] max_samples <- None, float64 max_features <- 1.0, Option[u64] random_state <- None) -> IsolationForest; $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[IsolationForest, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "score_samples"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; $mtd: "decision_function"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }
$cls: "RandomTreesEmbedding" { $field: $trees[ExtraTreeClassifier] estimators_; $mtd: "new"(usize n_estimators <- 100u, usize max_depth <- 5u, bool sparse_output <- true, Option[u64] random_state <- None) -> RandomTreesEmbedding; $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[RandomTreesEmbedding, TreeEnsembleError]; $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[SparseMat[float64], TreeEnsembleError]; }
```

## 2.1 Forest mechanics

- **Bootstrap**: each tree draws `max_samples` rows (default `n`) with replacement using `splitmix64(seed, tree_index)`; sample counts become integer `sample_weight` multipliers, so no row copy is made (the tree reads `X` through an index/weight array: memory `O(n)` per tree, not `O(n d)`).
- **OOB**: for sample `i` aggregate predictions over trees with `count_i == 0`; samples never out-of-bag are excluded from `oob_score_`; `oob_decision_function_` has `NaN` rows for them (warning `W_ML_OOB_UNCOVERED` when `n_estimators < 10`). `oob_score_` is accuracy (clf) or R^2 (reg).
- **`warm_start`**: `fit` with a larger `n_estimators` keeps existing trees and grows only the difference (the `random_state` stream continues from `tree_index = len(estimators_)`, preserving reproducibility); smaller -> `ERR_TREE_INVALID_PARAM`.
- **`max_samples` for `bootstrap=false`** is rejected.
- **ExtraTrees**: no bootstrap by default; thresholds random; usually faster and lower variance on noisy numeric features.
- **Quantile regression forest** (`predict_quantiles`): keeps per-leaf sample indices (`store_leaf_samples <- true` on construction of the regressor, default `false`) and returns weighted empirical quantiles; memory `O(T n)` extra.
- **Class weights**: `BalancedSubsample` recomputes weights per bootstrap.

## 2.2 Gradient boosting (`GradientBoosting*`)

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

## 2.3 Histogram gradient boosting (`HistGradientBoosting*`)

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
| Prediction contributions | `predict_contrib` (Section 4.3) | XGBoost `pred_contribs` |

The constructor variants (`new_goss`, `new_dart`) are separate named constructors, not extra overloads, because Vetra constructors are not overloaded on defaulted parameter lists.

`$buf[uint64:256]` histograms live in `$vmem.$tier0_cache` per worker (`256 * 8 B = 2 KiB` per feature per worker; with `d <= 4096` features and 8 workers this is `64 MiB`, so the splitter processes features in blocks that fit the tier-0 budget the `$tc` reports, spilling the remainder to `$tier2_dram`).

## 2.4 Meta-ensembles

- **Voting**: `hard` = plurality of `predict` (ties break by smallest class index), `soft` = `argmax` of the `weights`-weighted mean of `predict_proba`. `transform` returns stacked base predictions (`flatten_transform`).
- **Stacking**: out-of-fold predictions from `cv`-fold cross-validation (stratified for classifiers) become features of the `final_estimator` (default `LogisticRegression` / `RidgeCV`); base estimators are then refit on the full data. `stack_method="auto"` picks `predict_proba`, else `decision_function`, else `predict`. The folds run as `$worker_pool` tasks (`ASYNC`); the dependency structure is the `$graph[EnsembleStageEdge]`.
- **Bagging**: base estimator defaults to a fully grown decision tree; `max_samples`/`max_features` accept fractions in `(0, 1]` (typed `float64`) or counts via `max_samples_count`/`max_features_count`.
- **AdaBoost**: SAMME.R is replaced by SAMME (discrete) in Vetra; `estimator_weights_[m] = learning_rate * (ln((1-err_m)/err_m) + ln(K-1))`; a base estimator with `err >= 1 - 1/K` stops boosting early.
- **IsolationForest**: trees grown on `max_samples <- min(256, n)` rows to depth `ceil(log2(max_samples))`; anomaly score `s(x) = 2^{-E[h(x)] / c(psi)}`, `c(psi) = 2(ln(psi-1)+0.5772156649) - 2(psi-1)/psi`; `contamination="auto"` sets `offset_ = -0.5`; numeric contamination sets `offset_` to the matching percentile of training scores. `decision_function = score_samples - offset_` (negative = outlier).
- **RandomTreesEmbedding**: totally random trees; `transform` one-hot encodes the leaf index of each tree (`SparseMat`, `n_estimators` ones per row).

---

# 3. MULTI-CLASS/OUTPUT META-ESTIMATORS, SEMI-SUPERVISED, DUMMY & MLP/RBM (`$std::ml::multiclass`, `multioutput`, `semi_supervised`, `dummy`, `neural_network`)

```vetra
$cls: "OneVsRestClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, Option[usize] n_jobs <- None) -> OneVsRestClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[OneVsRestClassifier, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; $mtd: "decision_function"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "OneVsOneClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, Option[usize] n_jobs <- None) -> OneVsOneClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[OneVsOneClassifier, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; }
$cls: "OutputCodeClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, float64 code_size <- 1.5, Option[u64] random_state <- None) -> OutputCodeClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[OutputCodeClassifier, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; }

$cls: "MultiOutputRegressor" { $mtd: "new"[E: RegressorMixin](E estimator, Option[usize] n_jobs <- None) -> MultiOutputRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> Result[MultiOutputRegressor, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; $mtd: "partial_fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> Result[MultiOutputRegressor, TreeEnsembleError]; }
$cls: "MultiOutputClassifier" { $mtd: "new"[E: ClassifierMixin](E estimator, Option[usize] n_jobs <- None) -> MultiOutputClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[i64] Y) -> Result[MultiOutputClassifier, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[Mat[i64], TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[$list[Mat[float64]], TreeEnsembleError]; }
$cls: "ClassifierChain" { $field: $graph[ChainDepEdge] dependency_dag_; $mtd: "new"[E: ClassifierMixin](E base_estimator, str order <- "None", Option[u64] random_state <- None, u32 cv <- 0u) -> ClassifierChain; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[i64] Y) -> Result[ClassifierChain, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[Mat[i64], TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "RegressorChain" { $field: $graph[ChainDepEdge] dependency_dag_; $mtd: "new"[E: RegressorMixin](E base_estimator, str order <- "None", Option[u64] random_state <- None) -> RegressorChain; $mtd: "fit"($self_mut, &Mat[float64] X, &Mat[float64] Y) -> Result[RegressorChain, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }

$cls: "LabelPropagation" { $field: $graph[DiffusionEdge] affinity_graph_; $field: usize n_iter_; $mtd: "new"(str kernel <- "rbf", float64 gamma <- 20.0, u32 n_neighbors <- 7u, u32 max_iter <- 1000u, float64 tol <- 1e-3) -> LabelPropagation; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[LabelPropagation, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "LabelSpreading" { $field: $graph[DiffusionEdge] affinity_graph_; $field: usize n_iter_; $mtd: "new"(str kernel <- "rbf", float64 gamma <- 20.0, u32 n_neighbors <- 7u, float64 alpha <- 0.2, u32 max_iter <- 30u, float64 tol <- 1e-3) -> LabelSpreading; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[LabelSpreading, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "SelfTrainingClassifier" { $field: $arr[i64] transduction_; $field: usize n_iter_; $mtd: "new"[E: ClassifierMixin](E base_estimator, float64 threshold <- 0.75, str criterion <- "threshold", usize k_best <- 10u, Option[usize] max_iter <- Some(10u), bool verbose <- false) -> SelfTrainingClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[SelfTrainingClassifier, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }

$cls: "DummyClassifier" { $mtd: "new"(str strategy <- "prior", Option[i64] constant <- None, Option[u64] random_state <- None) -> DummyClassifier; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[DummyClassifier, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError]; $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError]; }
$cls: "DummyRegressor" { $mtd: "new"(str strategy <- "mean", float64 quantile <- 0.5, Option[float64] constant <- None) -> DummyRegressor; $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> Result[DummyRegressor, TreeEnsembleError]; $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError]; }

$cls: "MLPClassifier" {
    $field: $list[Mat[float64]] coefs_; $field: $list[$arr[float64]] intercepts_; $field: $arr[float64] loss_curve_; $field: Option[$arr[float64]] validation_scores_; $field: u32 n_iter_; $field: u32 best_iter_;
    $mtd: "new"(&$arr[usize] hidden_layer_sizes <- [100u], str activation <- "relu", str solver <- "adam", float64 alpha <- 0.0001, usize batch_size <- 200u, float64 learning_rate_init <- 0.001, u32 max_iter <- 200u, bool shuffle <- true, bool early_stopping <- false, float64 validation_fraction <- 0.1, u32 n_iter_no_change <- 10u, Option[u64] random_state <- None) -> MLPClassifier;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[i64] y) -> Result[MLPClassifier, TreeEnsembleError];
    $mtd: "fit_async"($self_mut, &Mat[float64] X, &$arr[i64] y) -> $handle[Result[MLPClassifier, TreeEnsembleError]];
    $mtd: "partial_fit"($self_mut, &Mat[float64] X, &$arr[i64] y, Option[&$arr[i64]] classes <- None) -> Result[MLPClassifier, TreeEnsembleError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[i64], TreeEnsembleError];
    $mtd: "predict_proba"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
}

$cls: "MLPRegressor" {
    $field: $list[Mat[float64]] coefs_; $field: $list[$arr[float64]] intercepts_; $field: $arr[float64] loss_curve_; $field: u32 n_iter_;
    $mtd: "new"(&$arr[usize] hidden_layer_sizes <- [100u], str activation <- "relu", str solver <- "adam", float64 alpha <- 0.0001, usize batch_size <- 200u, u32 max_iter <- 200u, bool early_stopping <- false, Option[u64] random_state <- None) -> MLPRegressor;
    $mtd: "fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> Result[MLPRegressor, TreeEnsembleError];
    $mtd: "partial_fit"($self_mut, &Mat[float64] X, &$arr[float64] y) -> Result[MLPRegressor, TreeEnsembleError];
    $mtd: "predict"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];
}

$cls: "BernoulliRBM" {
    $field: Mat[float64] components_; $field: $arr[float64] intercept_hidden_; $field: $arr[float64] intercept_visible_; $field: Mat[float64] h_samples_;
    $mtd: "new"(usize n_components <- 256u, float64 learning_rate <- 0.1, usize batch_size <- 10u, u32 n_iter <- 10u, Option[u64] random_state <- None) -> BernoulliRBM;
    $mtd: "fit"($self_mut, &Mat[float64] X) -> Result[BernoulliRBM, TreeEnsembleError];
    $mtd: "partial_fit"($self_mut, &Mat[float64] X) -> Result[BernoulliRBM, TreeEnsembleError];
    $mtd: "transform"($self_ref, &Mat[float64] X) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "gibbs"($self_mut, &Mat[float64] v) -> Result[Mat[float64], TreeEnsembleError];
    $mtd: "score_samples"($self_ref, &Mat[float64] X) -> Result[$arr[float64], TreeEnsembleError];   # pseudo-likelihood
}
```

## 3.1 Meta-estimator semantics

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
| `MLP*` | stochastic mini-batch backprop (`sgd`/`adam`/`lbfgs`); softmax/sigmoid/identity output | `O(epochs * n * sum(d_i d_{i+1}))` | for deep nets use `$std::dl`; bridge in Section 5.2 |
| `BernoulliRBM` | persistent contrastive divergence (PCD-1) | `O(epochs * n * v * h)` | binary or `[0,1]` features |

---

# 4. INTERPRETATION: IMPORTANCES, DECISION PATHS, TREESHAP

## 4.1 Importances

```vetra
$enum: ImportanceKind { MeanDecreaseImpurity, Permutation, SplitCount, TotalGain }

$fn: "feature_importances"[E: TreeModel](const &E model, ImportanceKind kind <- ImportanceKind::MeanDecreaseImpurity, bool normalize <- true) -> Result[$arr[float64], TreeEnsembleError];
$fn: "permutation_importance"[E: BaseEstimator](const &E fitted, &Mat[float64] X, &$arr[float64] y, u32 n_repeats <- 5u, Option[u64] random_state <- None, str scoring <- "default") -> $handle[Result[PermutationImportance, TreeEnsembleError]];   # ASYNC: one task per feature
$struct: PermutationImportance { $arr[float64] importances_mean; $arr[float64] importances_std; Mat[float64] importances; }
```

- `MeanDecreaseImpurity` (MDI, the scikit-learn `feature_importances_`) is biased toward high-cardinality numeric features; `Permutation` evaluated on a held-out set is the recommended unbiased alternative. `normalize <- true` makes the vector sum to `1.0` (when at least one split exists; a stump-less tree returns all zeros, never `NaN`).
- `TotalGain` / `SplitCount` are the XGBoost-style `gain` / `weight` importances for the GBDT estimators.

## 4.2 `decision_path` and `apply`

`decision_path` returns a CSR indicator of nodes visited per sample (`rows x node_count`, `O(sum of path lengths)` non-zeros); for forests the per-tree matrices are concatenated column-wise and `n_nodes_ptr` gives the column offsets. `apply` returns the leaf id (`predict` equivalence: `predict(x) == tree.value[apply(x)]`).

## 4.3 TreeSHAP and contributions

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

# 5. STATE MACHINE, ML<->DL BRIDGE & EXPORT

## 5.1 `$EnsembleFitFSM`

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

## 5.2 Classical ML <-> Deep Learning Bridge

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

Bridge exec class: `COMPUTE` for conversions (weights are copied or `$ref`-aliased, never trained); `wrap_dl_*::fit` is `ASYNC`. Trees are non-differentiable, so `wrap_frozen_ml_as_ppl_expert` always applies `$static` freezing and a `StraightThrough` surrogate or `Stop` gradient policy (see [`std-flowchart-library.md`](../graphics-flow/std-flowchart-library.md) Section 7A, `FPE-E010`/`FPE-E011`).

## 5.3 `$export`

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

# 6. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 6.1 Cross-Language Parity Map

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

## 6.2 Contract Matrix

| Component | Fit Complexity | Predict Complexity | Ownership (`$vmem` / `$tree`) | Thread-Safety | Exec class |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `DecisionTreeClassifier` / `Regressor` | `O(n d log n)` | `O(m · depth)` | Owns `$tree[DecisionNodePayload]` | `fit` `&mut self`; `predict` concurrent-safe | `COMPUTE` |
| `RandomForest*` / `ExtraTrees*` | `O(T · n_sub · d_sub log n)` | `O(m · T · depth)` | Owns `$trees[DecisionTree*]`; OOB arrays `O(n)` | Trees built in parallel on `$worker_pool`; `predict` concurrent-safe | fit `ASYNC` (`n_jobs != 1`), predict `COMPUTE` |
| `GradientBoosting*` | `O(M · n d log n)` | `O(m · M · depth)` | `$trees` + `train_score_` | stage-sequential; predict concurrent-safe | `COMPUTE` |
| `HistGradientBoosting*` | `O(max_iter · n · d)` (256-bin `$buf`) | `O(m · max_iter · depth)` | Owns `$trees[HistNodePayload]` + `$tier0_cache` `$buf[uint64:256]` | Histogram accumulation parallelized across `$worker_pool` | fit `ASYNC` |
| `StackingClassifier` / `Regressor` | `O(cv · sum(base_fit) + final_fit)` | `O(sum(base_pred) + final_pred)` | Owns `$graph[EnsembleStageEdge]` | Base estimators fit in parallel; `predict` concurrent-safe | fit `ASYNC` |
| `IsolationForest` | `O(T · psi log psi)` (`psi = 256`) | `O(m · T · log psi)` | Owns `$trees[ExtraTreeRegressor]` | `predict` / `score_samples` concurrent-safe | fit `COMPUTE`/`ASYNC` |
| `predict_contrib` (TreeSHAP) | -- | `O(T L D^2)` per row | scratch `O(D^2)` per worker | concurrent-safe | `COMPUTE` |
| `MLPClassifier` / `Regressor` | `O(epochs · n · sum(layer_ops))` | `O(m · sum(layer_ops))` | Owns `coefs_`, `intercepts_` | `partial_fit` `&mut self`; `predict` concurrent-safe | `COMPUTE` (yields per mini-batch) |
| `LabelPropagation` / `LabelSpreading` | `O(iter · n^2)` dense / `O(iter · n k)` kNN | `O(m n)` | `$graph[DiffusionEdge]` (CSR) | fit exclusive | `COMPUTE` |

## 6.3 Edge Cases & Invariants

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

## 6.4 Worked Examples

### 6.4.1 `RandomForestClassifier` (OOB, async fit) + `HistGradientBoostingClassifier` + `export_text`

```vetra
$import: { $std::ml; }

$fn: train_tree_ensembles(&Mat[float64] X_tr, &$arr[i64] y_tr, &Mat[float64] X_te) -> Result[void, TreeEnsembleError] {
    # 1. Random Forest with OOB validation, farmed across the $worker_pool
    $var: RandomForestClassifier rf <- RandomForestClassifier::new(100u, "gini", Some(12u), "sqrt", true, true, None, None, 0.0, Some(7u64), None, false);
    rf.fit_async(&X_tr, &y_tr, None).await?;
    assert_true(rf.oob_score_.is_some());

    # 2. Histogram GBDT with L2 regularization, monotone constraint on feature 0 and early stopping
    $var: $arr[i8] mono <- [1i8, 0i8, 0i8, 0i8];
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

### 6.4.2 Cost-complexity pruning path and pruned refit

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

### 6.4.3 Stacking with out-of-fold predictions, and isolation-forest anomaly gate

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

### 6.4.4 Semi-supervised: `LabelSpreading` followed by a tree on pseudo-labels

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

## 6.5 Migration table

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

## 6.6 Performance, Platform & Test Guidance

- **L1/Cache-Resident Histograms**: `HistGradientBoosting*` pins 256-bin gradient/hessian histograms (`$buf[uint64:256]`) in `$vmem.$tier0_cache` and subtracts sibling histograms (`parent - left = right`) to halve bin-building work.
- **Platform**: x86-64 uses AVX2/AVX-512 gathers for histogram accumulation (scatter-add via per-lane private histograms merged at the end); ARM64 uses NEON `vld1q`/`vaddq` with per-lane histograms (SVE2 when present); accelerator (`$tier1_vram`) histogram builds run as one kernel per feature block; results are identical across targets (fixed-point accumulation, Section 0.5). GPU tree *inference* of forests uses a flattened breadth-first layout with `predict_async`.
- **Tests (`$test:`)**:

```vetra
$test: "rf_predict_proba_rows_sum_to_one" {
    $var: RandomForestClassifier rf <- RandomForestClassifier::new(25u, "gini", None, "sqrt", true, false, None, None, 0.0, Some(11u64), Some(1u), false);
    rf.fit(&X_iris, &y_iris, None)?;
    $var: Mat[float64] p <- rf.predict_proba(&X_iris)?;
    for ($var: usize r <- 0u; r < p.rows(); r++) { assert_close(p.row(r).sum(), 1.0, 1e-12, 1e-12); }
}

$test: "hgb_monotone_constraint_holds" {
    $var: $arr[i8] mono <- [1i8, 0i8];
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
- **Cross-links**: [`std-ml-library.md`](std-ml-library.md), [`std-ml-eval-pipelines-datasets-library.md`](std-ml-eval-pipelines-datasets-library.md) (CV, metrics), [`std-ml-preprocessing-features-library.md`](std-ml-preprocessing-features-library.md), [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md), [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md), [`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md), [`std-flowchart-library.md`](../graphics-flow/std-flowchart-library.md).

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `TreeEnsembleError` -> `@error_band("E9620..E9639")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

> **PENDING CONVENTION (R2-E1-01)**: named constructor variants (`new_goss`, `new_dart`), `GradHessFn` custom objectives and `fit_ranked(group)` are proposed API shapes; scikit-learn has no equivalent (XGBoost/LightGBM use constructor strings). Logged in `gaps/E1.md`.
