# LINALG PACKAGE MEMBER: ARBITRARY-RANK TENSORS, OPERATIONS, INVERSES & DECOMPOSITIONS ($std::linalg::tensors)

- **NOTE**: Member #4 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::tensors`, `$std::linalg::tensors::networks`, `$std::linalg::ndarray_ops` (full NumPy array manipulation, stride tricks, `nditer`, sorting/searching/counting, set routines, statistics & histograms), `$std::linalg::ndimage` (complete `scipy.ndimage` N-D filtering, Fourier filters, morphology, distance transforms, interpolation & measurements), and `$std::linalg::torch_tensor_ops` (exhaustive PyTorch `TorchTensorOps` joining/splitting/scatter/gather/pointwise/special/reductions/cumulative/histograms + `NestedTensor`/`MaskedTensor`/`NamedTensor`/`TensorQuantOps`) mapped to AVX-512/AMX and GPU Tensor/WMMA cores (`$tier1_vram`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (round 2)**: every error is the typed `$enum` [`TensorAlgebraError`](#15-error-model-tensoralgebraerror-band-e12320e12339) (`@error_band("E12320..E12339")`, variants `ERR_TENSOR_ALGEBRA_*`); the bare variant names of the earlier draft are retired. Method receivers keep the dominant `$self_ref` / `$mut self` / `&$self` forms of this file (owner has not chosen the final receiver notation; gap `R2-D4-01`). Execution classes (`COMPUTE` / `ASYNC` / `SYNC-GATE`) are stated in section 7.

## Table of contents

1. Tensor creation, indexing, slicing, broadcasting & arithmetic
2. Tensor inverses, metric contractions & decompositions (2.1: NumPy N-D manipulation, `ndimage`, PyTorch tensor ops)
3. `einsum` planner, tensor networks & Riemann curvature (3.1)
4. Contraction & decomposition pipeline (`$stmac`)
5. End-to-end worked example
6. Sparse CSF, MPO, edge cases & tests (6.1, 6.2)
7. Execution model, memory & numeric contracts
8. Layout, strides, views, broadcasting & mode-`n` unfolding
9. `einsum`: grammar, planner, cost model & path optimisers
10. Tensor decompositions in depth
11. Differential geometry: conventions, formulas & exact-derivative API
12. NumPy `ndarray` triage beyond section 2.1
13. `scipy.ndimage` semantics & added signatures
14. PyTorch tensor-op triage
15. Error model (`TensorAlgebraError`)
16. Migration table
17. Golden tests & benchmarks
18. Cross-references

---

# 1. TENSOR CREATION, INDEXING, SLICING, BROADCASTING & ARITHMETIC (`$std::linalg::tensors`)

- Supports both compile-time rank-typed **`Tensor[T, RANK]`** and runtime dynamic-rank **`DynTensor[T]`** across real, complex, integer, and boolean dtypes.
- **Indexing, Slicing & Unfolding**: Arbitrary axis indexing (`T[i, j, k, l]`), strided range slices (`0..10:2`), **Ellipsis `...`** axis expansion, `unsqueeze` / `squeeze`, `permute` / `moveaxis`, `reshape` (zero-copy when contiguous), **NumPy-exact Right-Aligned Broadcasting**, Mode-$n$ **Matricization / Unfolding** $X_{(n)} \in \mathbb{R}^{I_n \times \prod_{m\ne n} I_m}$, and **$n$-Mode Matrix Product** $X \times_n U$.
- **Complete Tensor Arithmetic & Algebraic Operations**:
  - **Elementwise**: `add` ($+$), `sub` ($-$), `mul` (Hadamard $\odot$), `div` (`/` real division, `floordiv`, `safe_div`), `pow`, `fma`, `neg`, reductions (`sum`, `prod`, `mean`, `max`, `argmin`, `frobenius_norm`) over arbitrary `axes`.
  - **Contractions & Multiplication**: Batched **`matmul`** (`@`), general **`tensordot(A, B, axes_a, axes_b)`**, and **Einstein Summation `einsum`** with a cost-model **Contraction Path Optimizer** (optimal dynamic programming up to 8 operands, branch-and-bound/greedy beyond; see section 9)!
  - **Tensor / Structured Products**: **`outer_product` / `tensor_product`** ($(\mathcal{A}\otimes \mathcal{B})_{i_1\dots i_p j_1\dots j_q} = \mathcal{A}_{i_1\dots i_p}\mathcal{B}_{j_1\dots j_q}$), **Kronecker**, **Khatri–Rao**, **Face-Splitting**, **Wedge / Exterior Alternating Product ($\mathcal{A} \wedge \mathcal{B}$)**, and **Hodge Dual ($\star$)**.

---

# 2. TENSOR INVERSES, DIVISION, METRIC CONTRACTIONS & DECOMPOSITIONS

| Tensor Operation / Decomposition | Mathematical Definition | Capabilities & Hardware Path |
| :--- | :--- | :--- |
| **Generalized Operator `tensor_inv` & `tensor_solve`** | Given $\mathcal{A}$ of shape $(d_1,\dots,d_K, d_1',\dots,d_M')$ with $\prod d_i = \prod d_j'$, finds $\mathcal{B} = \mathcal{A}^{-1}$ such that `tensordot(A, B, ind) == I` | Exact matricized LU/Cholesky/QR solve along contracted mode bipartition |
| **Einstein Moore–Penrose `tensor_pinv`** | Minimal-norm pseudoinverse $\mathcal{A}^+$ under Einstein contraction $\ast_N$ ($A \ast_N A^+ \ast_N A = A$) | SVD-based singular-value thresholding on mode-bipartitioned unfolding |
| **Kilmer–Martin 3rd-Order `t-Product` Algebra** | Block-circulant / slice-wise FFT multiplication $\mathcal{A} *_{\text{t}} \mathcal{B}$ on $I_1 \times I_2 \times I_3$ tensors (`t_mul`, `t_inv`, `t_pinv`, `t_svd`) | Embarrassingly parallel complex slice GEMM/SVD in Fourier domain (`$pl`) |
| **Covariant/Contravariant Metric Calculus** | Index raising/lowering ($T^i{}_j = g^{ik}T_{kj}$), trace contraction, **Levi–Civita** $\varepsilon$, **Cayley Hyperdeterminant** | Differential geometry, continuum elasticity & general relativity |
| **`cp_parafac`** (CANDECOMP / PARAFAC) | $\mathcal{X} \approx \sum_{r=1}^R \lambda_r\, \mathbf{a}_r^{(1)} \otimes \cdots \otimes \mathbf{a}_r^{(N)}$ | Alternating Least Squares (`ALS`) + line search |
| **`tucker_hosvd`** (Higher-Order SVD / HOOI) | $\mathcal{X} \approx \mathcal{G} \times_1 U^{(1)} \times_2 U^{(2)} \cdots \times_N U^{(N)}$ | Orthogonal factor matrices $U^{(n)}$ + compressed core $\mathcal{G}$ |
| **`tensor_train_svd`** (`TT` / `MPS`) | $\mathcal{X}(i_1,\dots,i_d) = G_1[i_1] G_2[i_2] \cdots G_d[i_d]$ | Beats the curse of dimensionality: $O(d \cdot n \cdot r^2)$ storage! |

```vetra
$struct: Tensor[T <- float64, R <- 0u] {
    $arr[u64] shape;
    $arr[i64] strides;                 # element strides (may be negative or 0), see section 8
    u64 offset <- 0u;
    $arr[T] data;
    SparseFormat format <- SparseFormat::Dense;

    # Accessors added in round 2 (layout/ownership details in section 8)
    $mtd: "from_flat"(&$arr[u64] shape, &$arr[T] row_major_values) -> Result[Tensor[T, R], TensorAlgebraError];
    $mtd: "get"($self_ref, &$arr[i64] index) -> Result[T, TensorAlgebraError];
    $mtd: "set"($mut self, &$arr[i64] index, T value) -> Result[void, TensorAlgebraError];
    $mtd: "layout"($self_ref) -> TensorLayout;
    $mtd: "to_dyn"($self_ref) -> Tensor[T, 0u];                    # rank-typed -> dynamic rank, metadata only
    $mtd: "cast"[U]($self_ref) -> Tensor[U, R];                    # explicit element-type conversion (the only way dtypes mix)

    # Creation, Reshaping & Slicing
    $mtd: "zeros"(&$arr[u64] shape) -> Tensor[T, R];
    $mtd: "ones"(&$arr[u64] shape) -> Tensor[T, R];
    $mtd: "full"(&$arr[u64] shape, T val) -> Tensor[T, R];
    $mtd: "eye_order2"(u64 n) -> Tensor[T, 2u];
    $mtd: "slice"($self_ref, &$arr[$range[i64]] axis_ranges) -> Tensor[T, R];
    $mtd: "permute"($self_ref, &$arr[u32] axis_order) -> Tensor[T, R];
    $mtd: "reshape"($self_ref, &$arr[u64] new_shape) -> Tensor[T, 0u];
    $mtd: "unfold_mode_n"($self_ref, u32 mode_n) -> Mat[T]; # X_(n) matricization
    $mtd: "mode_n_product"($self_ref, u32 mode_n, &Mat[T] U) -> Tensor[T, 0u];

    # Elementwise Add / Sub / Mul / Div / Pow & Reductions
    $fn:"add"($self_ref, &Tensor[T, R] rhs) -> Tensor[T, R];     # Broadcast-aware
    $fn:"sub"($self_ref, &Tensor[T, R] rhs) -> Tensor[T, R];
    $fn:"mul"($self_ref, &Tensor[T, R] rhs) -> Tensor[T, R];     # Hadamard elementwise
    $fn:"div"($self_ref, &Tensor[T, R] rhs) -> Tensor[T, R];     # Broadcast elementwise division
    $fn:"sum"($self_ref, &$arr[u32] axes <- []) -> Tensor[T, 0u];
    $fn:"frobenius_norm"($self_ref) -> float64;
}

$struct: CpParafacResult  { $arr[float64] weights_lambda; $arr[Mat[float64]] factors_U; float64 fit_error; }
$struct: TuckerResult     { Tensor[float64, 0u] core_G; $arr[Mat[float64]] factor_matrices_U; }
$struct: TensorTrainResult{ $arr[Tensor[float64, 3u]] tt_cores; $arr[u32] tt_ranks; float64 rel_error; }

$cls: "TensorAlgebra" {
    $mtd: "tensordot"[T](&Tensor[T, 0u] A, &Tensor[T, 0u] B, &$arr[u32] axes_a, &$arr[u32] axes_b) -> Tensor[T, 0u];
    $mtd: "einsum"[T]($string subscript_expr, &$arr[Tensor[T, 0u]] operands, bool optimize_path <- true) -> Tensor[T, 0u];
    $mtd: "outer_product"[T](&Tensor[T, 0u] A, &Tensor[T, 0u] B) -> Tensor[T, 0u]; # Tensor Product A (x) B
    $mtd: "wedge_product"[T](&Tensor[T, 0u] A, &Tensor[T, 0u] B) -> Tensor[T, 0u]; # Antisymmetric exterior product
    $mtd: "hodge_dual"(&Tensor[float64, 0u] form_k, u32 dim_n) -> Tensor[float64, 0u];
    $mtd: "tensor_inv"(&Tensor[float64, 0u] A, u32 contracted_ind <- 2u) -> Tensor[float64, 0u];
    $mtd: "tensor_solve"(&Tensor[float64, 0u] A, &Tensor[float64, 0u] b, &$arr[u32] axes <- []) -> Tensor[float64, 0u];
    $mtd: "tensor_pinv"(&Tensor[float64, 0u] A, u32 left_modes, float64 rcond <- 1e-12) -> Tensor[float64, 0u];
    $mtd: "t_product"(&Tensor[float64, 3u] A, &Tensor[float64, 3u] B) -> Tensor[float64, 3u];
    $mtd: "t_inv"(&Tensor[float64, 3u] A) -> Tensor[float64, 3u];
    $mtd: "raise_index_metric"(&Tensor[float64, 0u] T, &Mat[float64] inv_metric_g, u32 slot) -> Tensor[float64, 0u];
    $mtd: "cp_parafac"(&Tensor[float64, 0u] X, u32 rank_R, u32 max_iters <- 200u) -> CpParafacResult;
    $mtd: "tucker_hosvd"(&Tensor[float64, 0u] X, &$arr[u32] ranks) -> TuckerResult;
    $mtd: "tensor_train_svd"(&Tensor[float64, 0u] X, float64 rel_eps <- 1e-8) -> TensorTrainResult;
}

$export: {
    Tensor, CpParafacResult, TuckerResult, TensorTrainResult,
    TensorAlgebra, Broadcast, NdIter, TensorArrayOps, NdImageOps,
    TorchTensorOps, QuantScheme, NestedTensor, MaskedTensor, NamedTensor, TensorQuantOps,
    EinsumContractionPlan, BlockSparseCsfTensor, TensorNetworkMpo,
    RiemannCurvatureTensor, RiemannCurvatureTensorFull, CurvatureExact, TensorLayout, TensorUnfolding, EinsumTools,
    EinsumStrategy, EinsumPlanReport, TensorDecompositionsExt, TensorRingResult, Parafac2Result, TSvdResult,
    TensorUfuncOps, UfuncReduceKind, TensorGridOps, NdImageOpsExt, TorchTensorOpsExt, TensorAlgebraError, $state_tensor_unallocated, $state_tensor_einsum_path_planned,
    $state_tensor_mode_unfolding, $state_tensor_tt_als_sweeping, $state_tensor_fft_tproduct_domain, $state_tensor_contraction_complete,
    $state_tensor_shape_broadcast_fault, TensorContractionStateMachine, execute_einsum_contraction_pipeline
};
```

## 2.1 Full NumPy N-D Manipulation, Iteration, Stride Tricks, Sorting, Sets & Statistics (`$std::linalg::ndarray_ops`)

```vetra
$cls: "Broadcast" {
    $attr: shape: $arr[usize]; $attr: ndim: usize; $attr: size: usize; $attr: numiter: usize;
    $mtd: "new"(const &$arr[Tensor[Any, 0u]] arrays) -> Result[Broadcast, TensorAlgebraError];
}

$cls: "NdIter" {
    $attr: multi_index: Option[$arr[usize]]; $attr: itersize: usize; $attr: finished: bool;
    $mtd: "new"(const &$arr[Tensor[Any, 0u]] op, &$arr[str] flags <- ["buffered"], str order <- "K") -> NdIter;
    $mtd: "iternext"($mut self) -> bool;
}

$cls: "TensorArrayOps" {
    # Shape, Axes, Stacking, Splitting & Tiling (Full NumPy Parity)
    $mtd: "ravel"[T](&Tensor[T, 0u] a, str order <- "C") -> Tensor[T, 1u];
    $mtd: "moveaxis"[T](&Tensor[T, 0u] a, &$arr[i32] source, &$arr[i32] destination) -> Tensor[T, 0u];
    $mtd: "rollaxis"[T](&Tensor[T, 0u] a, i32 axis, i32 start <- 0) -> Tensor[T, 0u];
    $mtd: "swapaxes"[T](&Tensor[T, 0u] a, i32 axis1, i32 axis2) -> Tensor[T, 0u];
    $mtd: "squeeze"[T](&Tensor[T, 0u] a, Option[&$arr[i32]] axis <- None) -> Tensor[T, 0u];
    $mtd: "expand_dims"[T](&Tensor[T, 0u] a, &$arr[i32] axis) -> Tensor[T, 0u];
    $mtd: "atleast_1d"[T](&Tensor[T, 0u] a) -> Tensor[T, 0u];
    $mtd: "atleast_2d"[T](&Tensor[T, 0u] a) -> Tensor[T, 0u];
    $mtd: "atleast_3d"[T](&Tensor[T, 0u] a) -> Tensor[T, 0u];
    $mtd: "broadcast_to"[T](&Tensor[T, 0u] array, &$arr[usize] shape) -> Result[Tensor[T, 0u], TensorAlgebraError];
    $mtd: "broadcast_arrays"(const &$arr[Tensor[Any, 0u]] args) -> Result[$arr[Tensor[Any, 0u]], TensorAlgebraError];
    $mtd: "broadcast_shapes"(const &$arr[$arr[usize]] shapes) -> Result[$arr[usize], TensorAlgebraError];
    $mtd: "as_strided"[T](&Tensor[T, 0u] x, &$arr[usize] shape, &$arr[i64] strides, bool writeable <- true) -> Result[Tensor[T, 0u], TensorAlgebraError];   # bounds-checked view
    $mtd: "sliding_window_view"[T](&Tensor[T, 0u] x, &$arr[usize] window_shape, Option[&$arr[i32]] axis <- None) -> Result[Tensor[T, 0u], TensorAlgebraError];   # read-only view
    $mtd: "concatenate"[T](&$arr[Tensor[T, 0u]] arrays, Option[i32] axis <- Some(0)) -> Tensor[T, 0u];
    $mtd: "stack"[T](&$arr[Tensor[T, 0u]] arrays, i32 axis <- 0) -> Tensor[T, 0u];
    $mtd: "block"[T](&$arr[Any] nested_arrays) -> Tensor[T, 0u];
    $mtd: "vstack"[T](&$arr[Tensor[T, 0u]] tup) -> Tensor[T, 0u];
    $mtd: "hstack"[T](&$arr[Tensor[T, 0u]] tup) -> Tensor[T, 0u];
    $mtd: "dstack"[T](&$arr[Tensor[T, 0u]] tup) -> Tensor[T, 0u];
    $mtd: "column_stack"[T](&$arr[Tensor[T, 0u]] tup) -> Tensor[T, 2u];
    $mtd: "split"[T](&Tensor[T, 0u] ary, u64 sections, i32 axis <- 0) -> $arr[Tensor[T, 0u]];
    $mtd: "array_split"[T](&Tensor[T, 0u] ary, u64 sections, i32 axis <- 0) -> $arr[Tensor[T, 0u]];
    $mtd: "hsplit"[T](&Tensor[T, 0u] ary, u64 sections) -> $arr[Tensor[T, 0u]];
    $mtd: "vsplit"[T](&Tensor[T, 0u] ary, u64 sections) -> $arr[Tensor[T, 0u]];
    $mtd: "dsplit"[T](&Tensor[T, 0u] ary, u64 sections) -> $arr[Tensor[T, 0u]];
    $mtd: "unstack"[T](&Tensor[T, 0u] x, i32 axis <- 0) -> $arr[Tensor[T, 0u]];
    $mtd: "tile"[T](&Tensor[T, 0u] A, &$arr[usize] reps) -> Tensor[T, 0u];
    $mtd: "repeat"[T](&Tensor[T, 0u] a, &$arr[usize] repeats, Option[i32] axis <- None) -> Tensor[T, 0u];
    $mtd: "delete"[T](&Tensor[T, 0u] arr, &$arr[i64] obj, Option[i32] axis <- None) -> Tensor[T, 0u];
    $mtd: "insert"[T](&Tensor[T, 0u] arr, i64 obj, &Tensor[T, 0u] values, Option[i32] axis <- None) -> Tensor[T, 0u];
    $mtd: "append"[T](&Tensor[T, 0u] arr, &Tensor[T, 0u] values, Option[i32] axis <- None) -> Tensor[T, 0u];
    $mtd: "resize"[T](&Tensor[T, 0u] a, &$arr[usize] new_shape) -> Tensor[T, 0u];
    $mtd: "trim_zeros"[T](&Tensor[T, 1u] filt, str trim <- "fb") -> Tensor[T, 1u];
    $mtd: "flip"[T](&Tensor[T, 0u] m, Option[&$arr[i32]] axis <- None) -> Tensor[T, 0u];
    $mtd: "fliplr"[T](&Tensor[T, 0u] m) -> Tensor[T, 0u];
    $mtd: "flipud"[T](&Tensor[T, 0u] m) -> Tensor[T, 0u];
    $mtd: "roll"[T](&Tensor[T, 0u] a, &$arr[i64] shift, Option[&$arr[i32]] axis <- None) -> Tensor[T, 0u];
    $mtd: "rot90"[T](&Tensor[T, 0u] m, i32 k <- 1, (i32, i32) axes <- (0, 1)) -> Tensor[T, 0u];
    $mtd: "pad"[T](&Tensor[T, 0u] array, &$arr[(usize, usize)] pad_width, str mode <- "constant") -> Tensor[T, 0u];

    # Indexing, Search, Sort, Unique Sets & Statistics
    $mtd: "where"[T](&Tensor[bool, 0u] condition, &Tensor[T, 0u] x, &Tensor[T, 0u] y) -> Tensor[T, 0u];
    $mtd: "select"[T](&$arr[Tensor[bool, 0u]] condlist, &$arr[Tensor[T, 0u]] choicelist, T default_val) -> Tensor[T, 0u];
    $mtd: "nonzero"[T](&Tensor[T, 0u] a) -> $arr[Tensor[i64, 1u]];
    $mtd: "argwhere"[T](&Tensor[T, 0u] a) -> Tensor[i64, 2u];
    $mtd: "flatnonzero"[T](&Tensor[T, 0u] a) -> Tensor[i64, 1u];
    $mtd: "ravel_multi_index"(&$arr[Tensor[i64, 1u]] multi_index, &$arr[usize] dims, str mode <- "raise") -> Tensor[i64, 1u];
    $mtd: "unravel_index"(&Tensor[i64, 1u] indices, &$arr[usize] shape) -> $arr[Tensor[i64, 1u]];
    $mtd: "take_along_axis"[T](&Tensor[T, 0u] arr, &Tensor[i64, 0u] indices, Option[i32] axis) -> Tensor[T, 0u];
    $mtd: "put_along_axis"[T](&mut Tensor[T, 0u] arr, &Tensor[i64, 0u] indices, &Tensor[T, 0u] values, i32 axis) -> void;
    $mtd: "sort"[T](&Tensor[T, 0u] a, i32 axis <- -1, str kind <- "quicksort") -> Tensor[T, 0u];
    $mtd: "argsort"[T](&Tensor[T, 0u] a, i32 axis <- -1, str kind <- "quicksort") -> Tensor[i64, 0u];
    $mtd: "lexsort"(&$arr[Tensor[Any, 1u]] keys) -> Tensor[i64, 1u];
    $mtd: "partition"[T](&Tensor[T, 0u] a, usize kth, i32 axis <- -1) -> Tensor[T, 0u];
    $mtd: "searchsorted"[T](&Tensor[T, 1u] a, &Tensor[T, 0u] v, str side <- "left") -> Tensor[i64, 0u];
    $mtd: "unique"[T](&Tensor[T, 0u] ar, bool return_index <- false, bool return_inverse <- false, bool return_counts <- false, Option[i32] axis <- None) -> Tensor[T, 0u];
    $mtd: "isin"[T](&Tensor[T, 0u] element, &Tensor[T, 0u] test_elements, bool invert <- false) -> Tensor[bool, 0u];
    $mtd: "intersect1d"[T](&Tensor[T, 1u] ar1, &Tensor[T, 1u] ar2) -> Tensor[T, 1u];
    $mtd: "setdiff1d"[T](&Tensor[T, 1u] ar1, &Tensor[T, 1u] ar2) -> Tensor[T, 1u];
    $mtd: "setxor1d"[T](&Tensor[T, 1u] ar1, &Tensor[T, 1u] ar2) -> Tensor[T, 1u];
    $mtd: "union1d"[T](&Tensor[T, 1u] ar1, &Tensor[T, 1u] ar2) -> Tensor[T, 1u];
    $mtd: "percentile"(&Tensor[float64, 0u] a, &Tensor[float64, 1u] q, Option[i32] axis <- None, str method <- "linear") -> Tensor[float64, 0u];
    $mtd: "quantile"(&Tensor[float64, 0u] a, &Tensor[float64, 1u] q, Option[i32] axis <- None, str method <- "linear") -> Tensor[float64, 0u];
    $mtd: "nanmedian"(&Tensor[float64, 0u] a, Option[i32] axis <- None) -> Tensor[float64, 0u];
    $mtd: "nanmean"(&Tensor[float64, 0u] a, Option[i32] axis <- None) -> Tensor[float64, 0u];
    $mtd: "nanstd"(&Tensor[float64, 0u] a, Option[i32] axis <- None, usize ddof <- 0u) -> Tensor[float64, 0u];
    $mtd: "nanvar"(&Tensor[float64, 0u] a, Option[i32] axis <- None, usize ddof <- 0u) -> Tensor[float64, 0u];
    $mtd: "cov"(&Tensor[float64, 0u] m, Option[&Tensor[float64, 0u]] y <- None, bool rowvar <- true, usize ddof <- 1u) -> Mat[float64];
    $mtd: "corrcoef"(&Tensor[float64, 0u] x, Option[&Tensor[float64, 0u]] y <- None, bool rowvar <- true) -> Mat[float64];
    $mtd: "histogram"(&Tensor[float64, 0u] a, u64 bins <- 10u, Option[(float64, float64)] range <- None, bool density <- false) -> (Tensor[float64, 1u] hist, Tensor[float64, 1u] bin_edges);
    $mtd: "histogram2d"(&Tensor[float64, 1u] x, &Tensor[float64, 1u] y, u64 bins <- 10u) -> (Mat[float64] H, Tensor[float64, 1u] xedges, Tensor[float64, 1u] yedges);
    $mtd: "histogramdd"(&Mat[float64] sample, &$arr[u64] bins) -> (Tensor[float64, 0u] H, $arr[Tensor[float64, 1u]] edges);
    $mtd: "bincount"(&Tensor[i64, 1u] x, Option[&Tensor[float64, 1u]] weights <- None, u64 minlength <- 0u) -> Tensor[float64, 1u];
    $mtd: "digitize"(&Tensor[float64, 0u] x, &Tensor[float64, 1u] bins, bool right <- false) -> Tensor[i64, 0u];
}

# Complete scipy.ndimage ($std::linalg::ndimage) — Multidimensional Filtering, Morphology & Interpolation
$cls: "NdImageOps" {
    # Filters & Fourier Filters: convolve, correlate, convolve1d, correlate1d, gaussian_filter,
    # gaussian_filter1d, gaussian_gradient_magnitude, gaussian_laplace, laplace, sobel, prewitt,
    # generic_filter, maximum_filter, minimum_filter, median_filter, percentile_filter, rank_filter,
    # uniform_filter, fourier_ellipsoid, fourier_gaussian, fourier_shift, fourier_uniform
    $mtd: "convolve"(&Tensor[float64, 0u] input, &Tensor[float64, 0u] weights, str mode <- "reflect", float64 cval <- 0.0) -> Tensor[float64, 0u];
    $mtd: "gaussian_filter"(&Tensor[float64, 0u] input, &$arr[float64] sigma, u32 order <- 0u, str mode <- "reflect") -> Tensor[float64, 0u];
    $mtd: "median_filter"(&Tensor[float64, 0u] input, Option[&$arr[usize]] size <- None, str mode <- "reflect") -> Tensor[float64, 0u];
    $mtd: "sobel"(&Tensor[float64, 0u] input, i32 axis <- -1, str mode <- "reflect") -> Tensor[float64, 0u];
    $mtd: "laplace"(&Tensor[float64, 0u] input, str mode <- "reflect") -> Tensor[float64, 0u];
    $mtd: "fourier_gaussian"(&Tensor[float64, 0u] input, &$arr[float64] sigma) -> Tensor[float64, 0u];
    # Interpolation: affine_transform, geometric_transform, map_coordinates, rotate, shift, zoom, spline_filter
    $mtd: "affine_transform"(&Tensor[float64, 0u] input, &Mat[float64] matrix, &$arr[float64] offset <- [], u32 order <- 3u) -> Tensor[float64, 0u];
    $mtd: "map_coordinates"(&Tensor[float64, 0u] input, &Tensor[float64, 0u] coordinates, u32 order <- 3u, str mode <- "constant") -> Tensor[float64, 0u];
    $mtd: "rotate"(&Tensor[float64, 0u] input, float64 angle, (i32, i32) axes <- (1, 0), bool reshape <- true, u32 order <- 3u) -> Tensor[float64, 0u];
    $mtd: "shift"(&Tensor[float64, 0u] input, &$arr[float64] shift, u32 order <- 3u) -> Tensor[float64, 0u];
    $mtd: "zoom"(&Tensor[float64, 0u] input, &$arr[float64] zoom, u32 order <- 3u) -> Tensor[float64, 0u];
    # Binary & Grey Morphology + Distance Transforms: binary_dilation/erosion/opening/closing/hit_or_miss/fill_holes/propagation,
    # grey_dilation/erosion/opening/closing, morphological_gradient/laplace, white_tophat/black_tophat,
    # distance_transform_edt, distance_transform_cdt, distance_transform_bf, generate_binary_structure, iterate_structure
    $mtd: "binary_dilation"(&Tensor[bool, 0u] input, Option[&Tensor[bool, 0u]] structure <- None, u32 iterations <- 1u) -> Tensor[bool, 0u];
    $mtd: "binary_erosion"(&Tensor[bool, 0u] input, Option[&Tensor[bool, 0u]] structure <- None, u32 iterations <- 1u) -> Tensor[bool, 0u];
    $mtd: "binary_fill_holes"(&Tensor[bool, 0u] input) -> Tensor[bool, 0u];
    $mtd: "grey_opening"(&Tensor[float64, 0u] input, &$arr[usize] size) -> Tensor[float64, 0u];
    $mtd: "distance_transform_edt"(&Tensor[bool, 0u] input, Option[&$arr[float64]] sampling <- None) -> Tensor[float64, 0u];
    # Measurements: label, find_objects, center_of_mass, extrema, histogram, labeled_comprehension,
    # mean, median, minimum_position, maximum_position, standard_deviation, sum_labels, variance, watershed_ift, value_indices
    $mtd: "label"(&Tensor[bool, 0u] input, Option[&Tensor[bool, 0u]] structure <- None) -> (Tensor[i32, 0u] labeled_array, u64 num_features);
    $mtd: "center_of_mass"(&Tensor[float64, 0u] input, Option[&Tensor[i32]] labels <- None) -> $arr[$arr[float64]];
    $mtd: "watershed_ift"(&Tensor[uint8, 0u] input, &Tensor[i32, 0u] markers) -> Tensor[i32, 0u];
}

# ==============================================================================
# PYTORCH TENSOR OPERATIONS, SPECIALIZED TENSORS & QUANTIZATION OPS ($std::linalg::torch_tensor_ops)
# ==============================================================================

$cls: "TorchTensorOps" {
    # Joining, Splitting & Shape Transforms (`torch.*` pure tensor structural functions)
    $mtd: "cat"(&$arr[TorchTensor[float64]] tensors, i64 dim <- 0) -> TorchTensor[float64];
    $mtd: "concat"(&$arr[TorchTensor[float64]] tensors, i64 dim <- 0) -> TorchTensor[float64];
    $mtd: "concatenate"(&$arr[TorchTensor[float64]] tensors, i64 dim <- 0) -> TorchTensor[float64];
    $mtd: "stack"(&$arr[TorchTensor[float64]] tensors, i64 dim <- 0) -> TorchTensor[float64];
    $mtd: "hstack"(&$arr[TorchTensor[float64]] tensors) -> TorchTensor[float64];
    $mtd: "vstack"(&$arr[TorchTensor[float64]] tensors) -> TorchTensor[float64];
    $mtd: "dstack"(&$arr[TorchTensor[float64]] tensors) -> TorchTensor[float64];
    $mtd: "column_stack"(&$arr[TorchTensor[float64]] tensors) -> TorchTensor[float64];
    $mtd: "row_stack"(&$arr[TorchTensor[float64]] tensors) -> TorchTensor[float64];
    $mtd: "split"(&TorchTensor[float64] tensor, $arr[i64] split_size_or_sections, i64 dim <- 0) -> $arr[TorchTensor[float64]];
    $mtd: "vsplit"(&TorchTensor[float64] input, $arr[i64] indices_or_sections) -> $arr[TorchTensor[float64]];
    $mtd: "hsplit"(&TorchTensor[float64] input, $arr[i64] indices_or_sections) -> $arr[TorchTensor[float64]];
    $mtd: "dsplit"(&TorchTensor[float64] input, $arr[i64] indices_or_sections) -> $arr[TorchTensor[float64]];
    $mtd: "tensor_split"(&TorchTensor[float64] input, $arr[i64] indices_or_sections, i64 dim <- 0) -> $arr[TorchTensor[float64]];
    $mtd: "chunk"(&TorchTensor[float64] input, i64 chunks, i64 dim <- 0) -> $arr[TorchTensor[float64]];
    $mtd: "unbind"(&TorchTensor[float64] input, i64 dim <- 0) -> $arr[TorchTensor[float64]];
    $mtd: "atleast_1d"(&$arr[TorchTensor[float64]] tensors) -> $arr[TorchTensor[float64]];
    $mtd: "atleast_2d"(&$arr[TorchTensor[float64]] tensors) -> $arr[TorchTensor[float64]];
    $mtd: "atleast_3d"(&$arr[TorchTensor[float64]] tensors) -> $arr[TorchTensor[float64]];
    $mtd: "broadcast_tensors"(&$arr[TorchTensor[float64]] tensors) -> $arr[TorchTensor[float64]];
    $mtd: "broadcast_shapes"(&$arr[$arr[i64]] shapes) -> $arr[i64];

    # Indexing, Scatter & Gather Operations
    $mtd: "index_select"(&TorchTensor[float64] input, i64 dim, &TorchTensor[i64] index) -> TorchTensor[float64];
    $mtd: "masked_select"(&TorchTensor[float64] input, &TorchTensor[bool] mask) -> TorchTensor[float64];
    $mtd: "take"(&TorchTensor[float64] input, &TorchTensor[i64] index) -> TorchTensor[float64];
    $mtd: "take_along_dim"(&TorchTensor[float64] input, &TorchTensor[i64] indices, Option[i64] dim <- None) -> TorchTensor[float64];
    $mtd: "gather"(&TorchTensor[float64] input, i64 dim, &TorchTensor[i64] index, bool sparse_grad <- false) -> TorchTensor[float64];
    $mtd: "scatter"(&TorchTensor[float64] input, i64 dim, &TorchTensor[i64] index, &TorchTensor[float64] src) -> TorchTensor[float64];
    $mtd: "scatter_add"(&TorchTensor[float64] input, i64 dim, &TorchTensor[i64] index, &TorchTensor[float64] src) -> TorchTensor[float64];
    $mtd: "scatter_reduce"(&TorchTensor[float64] input, i64 dim, &TorchTensor[i64] index, &TorchTensor[float64] src, str reduce, bool include_self <- true) -> TorchTensor[float64];
    $mtd: "index_add"(&TorchTensor[float64] input, i64 dim, &TorchTensor[i64] index, &TorchTensor[float64] source, float64 alpha <- 1.0) -> TorchTensor[float64];
    $mtd: "index_copy"(&TorchTensor[float64] input, i64 dim, &TorchTensor[i64] index, &TorchTensor[float64] source) -> TorchTensor[float64];
    $mtd: "index_fill"(&TorchTensor[float64] input, i64 dim, &TorchTensor[i64] index, float64 value) -> TorchTensor[float64];
    $mtd: "index_put"(&TorchTensor[float64] input, &$arr[TorchTensor[i64]] indices, &TorchTensor[float64] values, bool accumulate <- false) -> TorchTensor[float64];
    $mtd: "index_reduce"(&TorchTensor[float64] input, i64 dim, &TorchTensor[i64] index, &TorchTensor[float64] source, str reduce, bool include_self <- true) -> TorchTensor[float64];
    $mtd: "masked_fill"(&TorchTensor[float64] input, &TorchTensor[bool] mask, float64 value) -> TorchTensor[float64];
    $mtd: "masked_scatter"(&TorchTensor[float64] input, &TorchTensor[bool] mask, &TorchTensor[float64] source) -> TorchTensor[float64];
    $mtd: "select_scatter"(&TorchTensor[float64] input, &TorchTensor[float64] src, i64 dim, i64 index) -> TorchTensor[float64];
    $mtd: "slice_scatter"(&TorchTensor[float64] input, &TorchTensor[float64] src, i64 dim <- 0, Option[i64] start <- None, Option[i64] end <- None, i64 step <- 1) -> TorchTensor[float64];
    $mtd: "diagonal_scatter"(&TorchTensor[float64] input, &TorchTensor[float64] src, i64 offset <- 0, i64 dim1 <- 0, i64 dim2 <- 1) -> TorchTensor[float64];
    $mtd: "argwhere"(&TorchTensor[float64] input) -> TorchTensor[i64];
    $mtd: "nonzero"(&TorchTensor[float64] input, bool as_tuple <- false) -> TorchTensor[i64];

    # Pointwise Math, Special Functions & Floating-Point/Bitwise Kernel Ops
    $mtd: "clamp"(&TorchTensor[float64] input, Option[float64] min <- None, Option[float64] max <- None) -> TorchTensor[float64];
    $mtd: "lerp"(&TorchTensor[float64] input, &TorchTensor[float64] end, float64 weight) -> TorchTensor[float64];
    $mtd: "addcmul"(&TorchTensor[float64] input, &TorchTensor[float64] tensor1, &TorchTensor[float64] tensor2, float64 value <- 1.0) -> TorchTensor[float64];
    $mtd: "addcdiv"(&TorchTensor[float64] input, &TorchTensor[float64] tensor1, &TorchTensor[float64] tensor2, float64 value <- 1.0) -> TorchTensor[float64];
    $mtd: "xlogy"(&TorchTensor[float64] input, &TorchTensor[float64] other) -> TorchTensor[float64];
    $mtd: "i0"(&TorchTensor[float64] input) -> TorchTensor[float64];
    $mtd: "erf"(&TorchTensor[float64] input) -> TorchTensor[float64];
    $mtd: "erfc"(&TorchTensor[float64] input) -> TorchTensor[float64];
    $mtd: "erfinv"(&TorchTensor[float64] input) -> TorchTensor[float64];
    $mtd: "digamma"(&TorchTensor[float64] input) -> TorchTensor[float64];
    $mtd: "lgamma"(&TorchTensor[float64] input) -> TorchTensor[float64];
    $mtd: "mvlgamma"(&TorchTensor[float64] input, i64 p) -> TorchTensor[float64];
    $mtd: "polygamma"(&TorchTensor[float64] input, i64 n) -> TorchTensor[float64];
    $mtd: "igamma"(&TorchTensor[float64] input, &TorchTensor[float64] other) -> TorchTensor[float64];
    $mtd: "igammac"(&TorchTensor[float64] input, &TorchTensor[float64] other) -> TorchTensor[float64];
    $mtd: "logaddexp"(&TorchTensor[float64] input, &TorchTensor[float64] other) -> TorchTensor[float64];
    $mtd: "logaddexp2"(&TorchTensor[float64] input, &TorchTensor[float64] other) -> TorchTensor[float64];
    $mtd: "nextafter"(&TorchTensor[float64] input, &TorchTensor[float64] other) -> TorchTensor[float64];
    $mtd: "copysign"(&TorchTensor[float64] input, &TorchTensor[float64] other) -> TorchTensor[float64];
    $mtd: "frexp"(&TorchTensor[float64] input) -> (TorchTensor[float64], TorchTensor[i32]);
    $mtd: "ldexp"(&TorchTensor[float64] input, &TorchTensor[i32] other) -> TorchTensor[float64];
    $mtd: "nan_to_num"(&TorchTensor[float64] input, Option[float64] nan <- None, Option[float64] posinf <- None, Option[float64] neginf <- None) -> TorchTensor[float64];

    # Reductions, Comparisons, Cumulative, Histograms & Correlations
    $mtd: "amax"(&TorchTensor[float64] input, &$arr[i64] dim, bool keepdim <- false) -> TorchTensor[float64];
    $mtd: "amin"(&TorchTensor[float64] input, &$arr[i64] dim, bool keepdim <- false) -> TorchTensor[float64];
    $mtd: "aminmax"(&TorchTensor[float64] input, Option[i64] dim <- None, bool keepdim <- false) -> (TorchTensor[float64], TorchTensor[float64]);
    $mtd: "logsumexp"(&TorchTensor[float64] input, &$arr[i64] dim, bool keepdim <- false) -> TorchTensor[float64];
    $mtd: "nansum"(&TorchTensor[float64] input, Option[$arr[i64]] dim <- None, bool keepdim <- false) -> TorchTensor[float64];
    $mtd: "nanmean"(&TorchTensor[float64] input, Option[$arr[i64]] dim <- None, bool keepdim <- false) -> TorchTensor[float64];
    $mtd: "nanmedian"(&TorchTensor[float64] input, Option[i64] dim <- None, bool keepdim <- false) -> (TorchTensor[float64], TorchTensor[i64]);
    $mtd: "mode"(&TorchTensor[float64] input, i64 dim <- -1, bool keepdim <- false) -> (TorchTensor[float64], TorchTensor[i64]);
    $mtd: "quantile"(&TorchTensor[float64] input, &TorchTensor[float64] q, Option[i64] dim <- None, bool keepdim <- false, str interpolation <- "linear") -> TorchTensor[float64];
    $mtd: "nanquantile"(&TorchTensor[float64] input, &TorchTensor[float64] q, Option[i64] dim <- None, bool keepdim <- false, str interpolation <- "linear") -> TorchTensor[float64];
    $mtd: "topk"(&TorchTensor[float64] input, i64 k, i64 dim <- -1, bool largest <- true, bool sorted <- true) -> (TorchTensor[float64], TorchTensor[i64]);
    $mtd: "kthvalue"(&TorchTensor[float64] input, i64 k, i64 dim <- -1, bool keepdim <- false) -> (TorchTensor[float64], TorchTensor[i64]);
    $mtd: "msort"(&TorchTensor[float64] input) -> TorchTensor[float64];
    $mtd: "unique_consecutive"(&TorchTensor[float64] input, bool return_inverse <- false, bool return_counts <- false, Option[i64] dim <- None) -> (TorchTensor[float64], TorchTensor[i64], TorchTensor[i64]);
    $mtd: "bucketize"(&TorchTensor[float64] input, &TorchTensor[float64] boundaries, bool out_int32 <- false, bool right <- false) -> TorchTensor[i64];
    $mtd: "searchsorted"(&TorchTensor[float64] sorted_sequence, &TorchTensor[float64] values, bool out_int32 <- false, bool right <- false, str side <- "left") -> TorchTensor[i64];
    $mtd: "cumsum"(&TorchTensor[float64] input, i64 dim, Option[TensorDType] dtype <- None) -> TorchTensor[float64];
    $mtd: "cumprod"(&TorchTensor[float64] input, i64 dim, Option[TensorDType] dtype <- None) -> TorchTensor[float64];
    $mtd: "cummax"(&TorchTensor[float64] input, i64 dim) -> (TorchTensor[float64], TorchTensor[i64]);
    $mtd: "cummin"(&TorchTensor[float64] input, i64 dim) -> (TorchTensor[float64], TorchTensor[i64]);
    $mtd: "bincount"(&TorchTensor[i64] input, Option[&TorchTensor[float64]] weights <- None, usize minlength <- 0u) -> TorchTensor[float64];
    $mtd: "histc"(&TorchTensor[float64] input, usize bins <- 100u, float64 min <- 0.0, float64 max <- 0.0) -> TorchTensor[float64];
    $mtd: "histogram"(&TorchTensor[float64] input, usize bins <- 100u, Option[(float64, float64)] range <- None, Option[&TorchTensor[float64]] weight <- None, bool density <- false) -> (TorchTensor[float64], TorchTensor[float64]);
    $mtd: "histogramdd"(&TorchTensor[float64] input, &$arr[usize] bins, Option[$arr[float64]] range <- None, Option[&TorchTensor[float64]] weight <- None, bool density <- false) -> (TorchTensor[float64], $arr[TorchTensor[float64]]);
    $mtd: "corrcoef"(&TorchTensor[float64] input) -> TorchTensor[float64];
    $mtd: "cov"(&TorchTensor[float64] input, i64 correction <- 1, Option[&TorchTensor[float64]] fweights <- None, Option[&TorchTensor[float64]] aweights <- None) -> TorchTensor[float64];
}

$enum: QuantScheme { PerTensorAffine, PerChannelAffine, PerTensorSymmetric, PerChannelSymmetric }

$cls: "NestedTensor" {
    # Jagged / ragged dimension tensor (`torch.nested`)
    $mtd: "nested_tensor"(&$arr[TorchTensor[float64]] tensor_list, Option[TensorDType] dtype <- None, Option[TensorDevice] device <- None, bool requires_grad <- false) -> NestedTensor;
    $mtd: "as_nested_tensor"(&$arr[TorchTensor[float64]] tensor_list, Option[TensorDType] dtype <- None) -> NestedTensor;
    $mtd: "to_padded_tensor"(&$self, float64 padding, Option[$arr[i64]] output_size <- None) -> TorchTensor[float64];
    $mtd: "unbind"(&$self, i64 dim <- 0) -> $arr[TorchTensor[float64]];
    $mtd: "offsets"(&$self) -> TorchTensor[i64];
    $mtd: "lengths"(&$self) -> TorchTensor[i64];
}

$cls: "MaskedTensor" {
    # Explicitly masked numeric tensor (`torch.masked`)
    $mtd: "masked_tensor"(&TorchTensor[float64] data, &TorchTensor[bool] mask, bool requires_grad <- false) -> MaskedTensor;
    $mtd: "get_data"(&$self) -> TorchTensor[float64];
    $mtd: "get_mask"(&$self) -> TorchTensor[bool];
    $mtd: "to_tensor"(&$self, float64 value) -> TorchTensor[float64];
    $mtd: "sum"(&$self, Option[$arr[i64]] dim <- None, bool keepdim <- false) -> MaskedTensor;
    $mtd: "mean"(&$self, Option[$arr[i64]] dim <- None, bool keepdim <- false) -> MaskedTensor;
    $mtd: "prod"(&$self, Option[$arr[i64]] dim <- None, bool keepdim <- false) -> MaskedTensor;
    $mtd: "std"(&$self, Option[$arr[i64]] dim <- None, bool unbiased <- true, bool keepdim <- false) -> MaskedTensor;
    $mtd: "var"(&$self, Option[$arr[i64]] dim <- None, bool unbiased <- true, bool keepdim <- false) -> MaskedTensor;
    $mtd: "amax"(&$self, Option[$arr[i64]] dim <- None, bool keepdim <- false) -> MaskedTensor;
    $mtd: "amin"(&$self, Option[$arr[i64]] dim <- None, bool keepdim <- false) -> MaskedTensor;
}

$cls: "NamedTensor" {
    # Dimension-labeled tensor view (`names=("batch", "row", "col")`)
    $mtd: "refine_names"(&TorchTensor[float64] input, &$arr[Option[str]] names) -> NamedTensor;
    $mtd: "rename"(&$self, &$arr[Option[str]] names) -> NamedTensor;
    $mtd: "align_to"(&$self, &$arr[str] order) -> NamedTensor;
    $mtd: "align_as"(&$self, &NamedTensor other) -> NamedTensor;
    $mtd: "flatten_dims"(&$self, &$arr[str] dims, str out_dim) -> NamedTensor;
    $mtd: "unflatten_dim"(&$self, str dim, &$arr[(str, usize)] namedshape) -> NamedTensor;
    $mtd: "names"(&$self) -> $arr[Option[str]];
}

$cls: "TensorQuantOps" {
    # Pure tensor affine/symmetric quantization primitives (non-NN)
    $mtd: "quantize_per_tensor"(&TorchTensor[float64] input, float64 scale, i64 zero_point, TensorDType dtype <- TensorDType.QInt8) -> TorchTensor[i8];
    $mtd: "quantize_per_channel"(&TorchTensor[float64] input, &TorchTensor[float64] scales, &TorchTensor[i64] zero_points, i64 axis, TensorDType dtype <- TensorDType.QInt8) -> TorchTensor[i8];
    $mtd: "dequantize"(&TorchTensor[i8] qtensor) -> TorchTensor[float64];
    $mtd: "int_repr"(&TorchTensor[i8] qtensor) -> TorchTensor[i8];
    $mtd: "q_scale"(&TorchTensor[i8] qtensor) -> float64;
    $mtd: "q_zero_point"(&TorchTensor[i8] qtensor) -> i64;
    $mtd: "q_per_channel_scales"(&TorchTensor[i8] qtensor) -> TorchTensor[float64];
    $mtd: "q_per_channel_zero_points"(&TorchTensor[i8] qtensor) -> TorchTensor[i64];
}
```

---

# 3. EINSUM CONTRACTION PLANNER, TENSOR NETWORKS (`MPO`/`PEPS`) & RIEMANN CURVATURE (`$std::linalg::tensors::networks`)

## 3.1 `einsum` Contraction Planner, Tensor Networks Contraction Planner & Differential Geometry Curvature Tensors
- **`einsum` Contraction Planner (`EinsumContractionPlan`)**: Parses Einstein index strings (e.g., `"ij,jk,kl->il"` or `"abcd,cdef,efgh->abgh"`), builds the pairwise contraction tree (exhaustive dynamic programming, provably optimal for the FLOP cost model, up to 8 operands; branch-and-bound or greedy beyond, because optimal ordering is NP-hard), and lowers each binary contraction to cache-blocked `GETT` (direct GEneral Tensor-Tensor contraction, no explicit transposes) or `TTGT` (transpose-transpose-GEMM-transpose); see section 9.
- **Matrix Product Operators (`MPO`) & Tensor Networks (`TensorNetworkMpo`)**: DMRG (Density Matrix Renormalization Group) two-site sweeping, TT-rounding (`tt_round`), and TT-cross black-box function approximation.
- **Differential Geometry & General Relativity Tensors (`RiemannCurvatureTensor`)**: From a metric tensor field $g_{\mu\nu}(x)$, computes Christoffel symbols of the second kind $\Gamma^\lambda_{\mu\nu}$, Rank-4 **Riemann curvature tensor** $R^\rho{}_{\sigma\mu\nu}$, Rank-2 **Ricci tensor** $R_{\mu\nu}$, **Ricci scalar** $R$, **Einstein tensor** $G_{\mu\nu} = R_{\mu\nu} - \frac{1}{2} R g_{\mu\nu}$, and conformal **Weyl tensor** $C_{\rho\sigma\mu\nu}$.

```vetra
@error_band("E12320..E12339")
$enum: TensorAlgebraError : uint16 {
    ERR_TENSOR_ALGEBRA_BROADCAST_SHAPE_INCOMPATIBLE = 12320,
    ERR_TENSOR_ALGEBRA_EINSUM_SUBSCRIPT_SYNTAX = 12321,
    ERR_TENSOR_ALGEBRA_NON_SQUARE_MATRICIZED_INVERSE = 12322,
    ERR_TENSOR_ALGEBRA_ALS_CONVERGENCE_STAGNATION = 12323,
    ERR_TENSOR_ALGEBRA_RANK_MISMATCH = 12324,
    ERR_TENSOR_ALGEBRA_AXIS_OUT_OF_RANGE = 12325,
    ERR_TENSOR_ALGEBRA_INDEX_OUT_OF_BOUNDS = 12326,
    ERR_TENSOR_ALGEBRA_DTYPE_MISMATCH = 12327,
    ERR_TENSOR_ALGEBRA_CONTRACTION_DIM_MISMATCH = 12328,
    ERR_TENSOR_ALGEBRA_SINGULAR_MATRICIZATION = 12329,
    ERR_TENSOR_ALGEBRA_RESHAPE_SIZE_MISMATCH = 12330,
    ERR_TENSOR_ALGEBRA_STRIDE_OUT_OF_BUFFER = 12331,
    ERR_TENSOR_ALGEBRA_INVALID_PARAMETER = 12332,
    ERR_TENSOR_ALGEBRA_RANK_TOO_LARGE = 12333,
    ERR_TENSOR_ALGEBRA_NOT_METRIC = 12334,
    ERR_TENSOR_ALGEBRA_EMPTY_INPUT = 12335
}

$struct: EinsumContractionStep {
    u32 left_operand_idx;
    u32 right_operand_idx;
    $string step_subscript;
    u64 estimated_flops;
    u64 intermediate_elements;
}

$struct: EinsumContractionPlan {
    $string canonical_expr;
    $arr[EinsumContractionStep] contraction_tree;
    u64 total_optimized_flops;
    float64 speedup_vs_naive;
}

$struct: RiemannCurvatureTensor {
    Tensor[float64, 3u] christoffel_gamma;  # \Gamma^\lambda_{\mu\nu}
    Tensor[float64, 4u] riemann_R;          # R^\rho_{\sigma\mu\nu}
    Mat[float64] ricci_tensor;              # R_{\mu\nu}
    float64 ricci_scalar;                   # R = g^{\mu\nu} R_{\mu\nu}
    Mat[float64] einstein_tensor_G;         # G_{\mu\nu}
}

$cls: "TensorNetworkAndGeometryEngine" {
    $mtd: "plan_einsum_path"($string subscript_expr, &$arr[$arr[u64]] operand_shapes) -> Result[EinsumContractionPlan, TensorAlgebraError];
    $mtd: "tt_round"(&TensorTrainResult tt_in, float64 rel_eps, u32 max_rank_r <- 64u) -> TensorTrainResult;
    $mtd: "tt_dot_inner"(&TensorTrainResult tt_a, &TensorTrainResult tt_b) -> float64;
    $mtd: "compute_riemann_curvature"(Fn[Mat[float64](&$arr[float64])] metric_g_fn, &$arr[float64] coords_x) -> Result[RiemannCurvatureTensor, TensorAlgebraError];   # finite-difference derivatives; exact variant in section 11
}
```

---

# 4. TENSOR CONTRACTION & DECOMPOSITION PIPELINE (`$stmac`)

```vetra
$struct: $state_tensor_unallocated {
    u64 tensor_op_id;
}

$struct: $state_tensor_einsum_path_planned {
    EinsumContractionPlan plan;
}

$struct: $state_tensor_mode_unfolding {
    u32 active_mode_n;
    u64 unfolded_rows;
    u64 unfolded_cols;
}

$struct: $state_tensor_tt_als_sweeping {
    u32 sweep_iteration;
    float64 relative_fit_residual;
}

$struct: $state_tensor_fft_tproduct_domain {
    u64 tube_dim_i3;
    bool in_fourier_domain;
}

$struct: $state_tensor_contraction_complete {
    $arr[u64] output_shape;
    float64 frobenius_norm;
}

$struct: $state_tensor_shape_broadcast_fault {
    TensorAlgebraError error_code;
    $arr[u64] shape_lhs;
    $arr[u64] shape_rhs;
}

$stmac: ($name <- "TensorContractionStateMachine"; $model <- finite-state-machines) {
    $states: [$struct:$state_tensor_unallocated, $struct:$state_tensor_einsum_path_planned, $struct:$state_tensor_mode_unfolding, $struct:$state_tensor_tt_als_sweeping, $struct:$state_tensor_fft_tproduct_domain, $struct:$state_tensor_contraction_complete, $struct:$state_tensor_shape_broadcast_fault];
    $init: $struct:$state_tensor_unallocated;
    # terminal states (no outgoing transition): $state_tensor_contraction_complete, $state_tensor_shape_broadcast_fault

    $transition: (from: $state_tensor_unallocated, to: $state_tensor_shape_broadcast_fault, on: trigger);   # "axis_dimensions_mismatch"
    $transition: (from: $state_tensor_unallocated, to: $state_tensor_einsum_path_planned, on: trigger);   # "optimize_hypergraph_contraction_tree"
    $transition: (from: $state_tensor_einsum_path_planned, to: $state_tensor_mode_unfolding, on: trigger);   # "permute_and_unfold_to_gett_panels"
    $transition: (from: $state_tensor_mode_unfolding, to: $state_tensor_contraction_complete, on: trigger);   # "execute_batched_gemm_and_fold"
    $transition: (from: $state_tensor_unallocated, to: $state_tensor_tt_als_sweeping, on: trigger);   # "initialize_hosvd_or_tt_svd_cores"
    $transition: (from: $state_tensor_tt_als_sweeping, to: $state_tensor_contraction_complete, on: trigger);   # "als_reconstruction_error_converged"
    $transition: (from: $state_tensor_unallocated, to: $state_tensor_fft_tproduct_domain, on: trigger);   # "fft_along_mode_3_tubes"
    $transition: (from: $state_tensor_fft_tproduct_domain, to: $state_tensor_contraction_complete, on: trigger);   # "frontal_slice_gemm_and_ifft"
}

# vmem tier placement: $tier1_vram (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "execute_einsum_contraction_pipeline"($string expr, &$arr[Tensor[float64, 0u]] tensors) -> Result[Tensor[float64, 0u], TensorAlgebraError] {
    $pl: (serial, SIME) {
        $stage: "plan_contraction_tree" {
            # Build optimal pairwise contraction schedule
        }
        $stage: "execute_gett_tensor_cores" {
            # Permute free/contracted indices into contiguous GEMM panels
        }
    }
    $ret Ok(TensorAlgebra::einsum(expr, tensors, true));
}
```

---

# 5. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    Tensor, TensorAlgebra, TensorNetworkAndGeometryEngine, TuckerResult, TensorTrainResult
} $from "$std::linalg::tensors";

$fn: "entry_tensor_algebra_demo"() -> i32 {
    Tensor[float64, 3u] X <- Tensor::ones([16u, 16u, 16u]);
    # 1. Higher-Order SVD (Tucker decomposition) to core shape (4, 4, 4)
    TuckerResult tucker <- TensorAlgebra::tucker_hosvd(&X, [4u, 4u, 4u]);

    # 2. Tensor-Train SVD compression with 1e-10 relative accuracy
    TensorTrainResult tt <- TensorAlgebra::tensor_train_svd(&X, 1e-10);
    $ret 0;
}
```

---

# 6. COMPLETE API REFERENCE ADDENDUM — CSF SPARSE, MPO, EDGE CASES & BENCHMARKS

## 6.1 Missing Structs (`BlockSparseCsfTensor`, `TensorNetworkMpo`)

```vetra
$struct: BlockSparseCsfTensor[T <- float64] { # Compressed Sparse Fiber (CSF) N-D sparse tensor
    $arr[u64] shape;
    $arr[$arr[u64]] fptr;          # fiber pointer arrays per mode
    $arr[$arr[u64]] fids;          # fiber index arrays per mode
    $arr[T] vals;
    $mtd: "to_dense"($self_ref) -> Tensor[T, 0u];
}

$cls: "TensorNetworkMpo" {         # Matrix Product Operator / DMRG sweep engine
    $attr: sites_w: $arr[Tensor[float64, 4u]];
    $mtd: "apply_to_mps"($self_ref, &TensorTrainResult mps, float64 rel_eps <- 1e-10) -> TensorTrainResult;
    $mtd: "dmrg_two_site_ground_state"($self_ref, u32 max_bond_dim <- 64u, u32 sweeps <- 10u) -> (float64 energy, TensorTrainResult mps);
}
```

## 6.2 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / Error | Notes |
| :--- | :--- | :--- |
| `Broadcast::new` / binary op incompatible shapes | `Err(TensorAlgebraError::ERR_TENSOR_ALGEBRA_BROADCAST_SHAPE_INCOMPATIBLE)` (E12320) | Right-aligned dimension check (`d_a == d_b || d_a == 1 || d_b == 1`) |
| `einsum` invalid subscript / mismatched contracted dim | `Err(ERR_TENSOR_ALGEBRA_EINSUM_SUBSCRIPT_SYNTAX)` (E12321) / `Err(ERR_TENSOR_ALGEBRA_CONTRACTION_DIM_MISMATCH)` (E12328) | Checked during `plan_einsum_path` before allocation |
| `tensor_inv(A, ind)` where `prod(shape[..ind]) != prod(shape[ind..])` | `Err(TensorAlgebraError::ERR_TENSOR_ALGEBRA_NON_SQUARE_MATRICIZED_INVERSE)` (E12322) | Requires square matricization |
| `tensor_train_svd` storage & time | `O(d * n * r^2)` storage, `O(d * n * r^3)` SVD sweeps (after the first, `numel`-sized SVD) | Avoids exponential `O(n^d)` blowup |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `TensorAlgebraError` -> `@error_band("E12320..E12339")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `Tensor` and `TorchTensor` own their `$vmem` buffers (`$tier1_vram` for GPU, `$tier2_dram` for host); `slice` / `permute` / `reshape` return zero-copy strided views when contiguous. Read-only tensor contractions are `$sync`-safe.

```vetra
$test: "linalg_tensors_einsum_and_tt_smoke" {
    $var: Tensor[float64, 2u] A <- Tensor::eye_order2(3u);
    $var: Tensor[float64, 2u] B <- Tensor::ones([3u, 3u]);
    $var: Tensor[float64, 0u] C <- TensorAlgebra::einsum("ij,jk->ik", &[A, B], true);
    assert_true(abs(C.frobenius_norm() - 3.0) < 1e-12);
}
```

---

# 7. EXECUTION MODEL, MEMORY & NUMERIC CONTRACTS

| API group | Execution class | Behaviour |
| :--- | :--- | :--- |
| Shape/view operations (`reshape`, `permute`, `slice`, `squeeze`, `expand_dims`, `broadcast_to`, `moveaxis`, `swapaxes`, `flip`, `diagonal`, `sliding_window_view`, `as_strided`) | COMPUTE, `O(rank)` metadata only | Allocate nothing when a view is possible (section 8.2); never parks. |
| Elementwise, reductions, `matmul`, `tensordot`, `einsum`, `outer_product`, `kron` on host tensors | COMPUTE up to `2^22` output elements, cooperative `$yield` every `2^14` element-steps; `*_async` forms above that | The `_async` form returns `$handle[Result[Tensor[T, 0u], TensorAlgebraError]]` and completes through `$intr_cycle`; `await` parks only the awaiting routine. |
| Device tensors (`$tier1_vram`) | ASYNC always | Kernel launch returns a `$handle`; the only synchronisation is the device completion `$intr`. Host read-back of a `$tier1_vram` tensor is itself an ASYNC copy (`to_host_async`). |
| Decompositions (`cp_parafac`, `tucker_hosvd`, `tensor_train_svd`, `tt_round`, `t_svd`, DMRG sweeps) | ASYNC for `numel >= 2^20`, else COMPUTE | Each ALS/HOOI/DMRG sweep ends at a `$yield` point and checks cancellation; a cancelled `$handle` returns the best iterate with `converged == false`, never a torn tensor. |
| Memory commit of a fresh `$vmem` buffer | SYNC-GATE (allocator's TLB/page-table commit, not this library's) | This library owns no top-half ISR, durability fence or capability trap. |

**Memory and tiers.** `Tensor[T, R]` owns one contiguous `$buf[T]` (64-byte aligned) in `$tier2_dram` by default; tensors whose total size is `<= 32 KiB` live in `$tier0_cache`; device tensors live in `$tier1_vram`. Out-of-core tensors (`numel * sizeof(T) > 4 GiB` with `$tier5_storage` backing) are only accepted by `BlockSparseCsfTensor`, `einsum_async` (streamed panels) and the element-wise ops; `$tier3_cxl`/`$tier4_zram` are never chosen implicitly. A tier is pinned with `@Hod: "vmem_tier"(...)`.

**Numeric contracts.**
- Reductions use a fixed pairwise (cascade) summation tree whose shape depends only on the shape of the tensor, so `sum`/`mean`/`frobenius_norm` are bit-identical across x86-64 (AVX2/AVX-512) and ARM64 (NEON/SVE2) and independent of the worker count; `error <= O(log n) * eps * sum|x_i|` instead of the `O(n) * eps` of naive accumulation.
- `matmul`/`tensordot`/`einsum` accumulate in the element type except `float16`/`bfloat16`/`float8-*`, which accumulate in `float32`; `TensorCoreAccum::F32` is selected on GPU WMMA/AMX paths. An optional `accumulate_in: float64` argument is available on `tensordot`/`einsum`.
- Integer tensors wrap per the `$overflow_checks` profile (trap in `$debug`, wrap in `$release`); `div`/`floordiv` by integer zero traps exactly like scalar integer division.
- Float division by zero follows IEEE-754 (`+-inf`/`nan`); `safe_div` returns a caller-supplied fill value instead.
- Different element types never mix implicitly: `Tensor[float32] + Tensor[float64]` is `ERR_TENSOR_ALGEBRA_DTYPE_MISMATCH` (consistent with the conventions' ban on implicit narrowing, `E1042`); use `cast`. A scalar literal adopts the tensor's element type ("weak" scalar, NumPy 2 / NEP 50 behaviour).

---

# 8. LAYOUT, STRIDES, VIEWS, BROADCASTING & MODE-n UNFOLDING

## 8.1 Layout model

`Tensor` metadata is `(shape, strides, offset, data)` with **element** (not byte) strides. Element `(i_0, ..., i_{r-1})` is `data[offset + sum_k i_k * strides[k]]`. Row-major (C) default strides are `strides[k] = prod_{m>k} shape[m]`; column-major (F) is `prod_{m<k} shape[m]`. Negative strides are legal (`flip` views). `is_contiguous_c()`/`is_contiguous_f()` hold when the strides equal the C/F strides after removing size-1 axes. A zero-size axis makes the tensor empty (`numel == 0`) and every reduction over it returns the identity (`sum = 0`, `prod = 1`, `max` -> `ERR_TENSOR_ALGEBRA_EMPTY_INPUT`).

`Tensor` (section 2) carries the `offset` field and the accessors `layout()`, `get`, `set`, `to_dyn` (rank-typed to dynamic-rank, metadata copy only), `cast`, `from_flat`; `layout()` returns this metadata record:

```vetra
$struct: TensorLayout {
    $arr[u64] shape;
    $arr[i64] strides;                    # element strides, may be negative or 0 (broadcast)
    u64 offset <- 0u;
    $mtd:"is_contiguous_c"($self_ref) -> bool;
    $mtd:"is_contiguous_f"($self_ref) -> bool;
    $mtd:"numel"($self_ref) -> u64;
    $mtd:"max_reachable_index"($self_ref) -> i64;      # used by as_strided bounds check
}
```

## 8.2 View versus copy (normative)

| Operation | Result | Notes |
| :--- | :--- | :--- |
| `slice` (basic indexing, ranges, `...`, integer index) | view | integer index drops the axis; step may be negative |
| `permute`, `moveaxis`, `swapaxes`, `rollaxis`, transpose | view | metadata only |
| `reshape` | view when the strides admit it (all merged axes mutually contiguous), else copy | `ERR_TENSOR_ALGEBRA_RESHAPE_SIZE_MISMATCH` if `numel` differs; one axis may be `-1` (inferred) |
| `ravel` | view when contiguous, else copy; `flatten` always copy | |
| `squeeze`, `expand_dims`, `atleast_*` | view | |
| `broadcast_to` / implicit broadcasting | read-only view with stride `0` | writing through a stride-0 axis of extent `> 1` is rejected at compile time when static, `ERR_TENSOR_ALGEBRA_INVALID_PARAMETER` at run time |
| `flip`, `fliplr`, `flipud` | view (negative stride) | |
| `diagonal` | view (stride = sum of the two strides) | read-only unless `writeable` is requested and the parent is writable |
| `sliding_window_view` | read-only view | `window_shape` must fit (`ERR_TENSOR_ALGEBRA_INVALID_PARAMETER`) |
| `as_strided` | view | bounds-checked: `max_reachable_index() < data.len()` else `ERR_TENSOR_ALGEBRA_STRIDE_OUT_OF_BUFFER`; `writeable <- true` is refused (`writeable` forced `false`) when two index tuples can alias |
| Advanced indexing (`take`, `take_along_axis`, boolean `mask`, `where` gather), `concatenate`, `stack`, `repeat`, `tile`, `pad`, `sort`, `partition`, `unique`, `roll` | copy | `put_along_axis` and `[mask] <- v` write into the parent |

Aliasing is governed by the `$borrow_checker`: any number of read views coexist; a writable view excludes every other live view of overlapping elements for its lifetime. View lifetimes are tied to the parent (`'a`), so a view can never outlive its buffer.

## 8.3 Broadcasting

Shapes are right-aligned; each axis pair must satisfy `d_a == d_b || d_a == 1 || d_b == 1`, and the output axis is `max(d_a, d_b)` (a `0` extent paired with `1` gives `0`; `0` paired with `n >= 2` is an error). Any failure returns `ERR_TENSOR_ALGEBRA_BROADCAST_SHAPE_INCOMPATIBLE` with both shapes in the `$state_tensor_shape_broadcast_fault` payload. Rank mismatch is padded on the left with `1`. `broadcast_shapes` is `O(rank * n_operands)` and allocates only the result shape.

## 8.4 Mode-`n` unfolding, folding and products (exact conventions)

With `0`-based indices and `J_k = prod_{m < k, m != n} I_m`, the mode-`n` unfolding `X_(n)` (`I_n x prod_{m != n} I_m`) places element `(i_0, ..., i_{N-1})` at row `i_n` and column `sum_{k != n} i_k J_k` (Kolda–Bader convention, first remaining mode varies fastest). `fold(X_(n), n, shape)` is the exact inverse. Identities enforced by the tests:

| Identity | Statement |
| :--- | :--- |
| `n`-mode product | `(X x_n U)_(n) = U X_(n)`, `U in R^{J x I_n}`, result shape replaces `I_n` by `J` |
| Commuting modes | `X x_m A x_n B = X x_n B x_m A` for `m != n` |
| Same mode | `X x_n A x_n B = X x_n (B A)` |
| Kruskal tensor | `X = [[lambda; A^(1), ..., A^(N)]]` gives `X_(n) = A^(n) diag(lambda) (A^(N) (.) ... (.) A^(n+1) (.) A^(n-1) (.) ... (.) A^(1))^T` (`(.)` = Khatri–Rao) |
| Kronecker/Khatri–Rao | `(A (x) B)(C (x) D) = AC (x) BD`; `(A (.) B)^T (A (.) B) = (A^T A) * (B^T B)` (`*` = Hadamard) |
| Frobenius norm | `||X||_F = ||X_(n)||_F` for every `n` |

```vetra
$cls: "TensorUnfolding" {
    $static $method: "unfold"[T](&Tensor[T, 0u] X, u32 mode_n) -> Result[Mat[T], TensorAlgebraError];
    $static $method: "fold"[T](&Mat[T] M, u32 mode_n, &$arr[u64] shape) -> Result[Tensor[T, 0u], TensorAlgebraError];
    $static $method: "mode_dot"[T](&Tensor[T, 0u] X, &Mat[T] U, u32 mode_n, bool transpose <- false) -> Result[Tensor[T, 0u], TensorAlgebraError];
    $static $method: "multi_mode_dot"[T](&Tensor[T, 0u] X, &$arr[Mat[T]] factors, Option[&$arr[u32]] modes <- None, bool transpose <- false) -> Result[Tensor[T, 0u], TensorAlgebraError];
    $static $method: "khatri_rao"[T](&$arr[Mat[T]] matrices, bool skip_matrix_none <- true) -> Result[Mat[T], TensorAlgebraError];      # column-wise Kronecker of many factors
    $static $method: "face_splitting"[T](&Mat[T] A, &Mat[T] B) -> Result[Mat[T], TensorAlgebraError];                                      # row-wise Kronecker
    $static $method: "tensor_to_vec"[T](&Tensor[T, 0u] X) -> Vec[T];
}
```

---

# 9. `einsum`: GRAMMAR, PLANNER, COST MODEL & PATH OPTIMISERS

## 9.1 Subscript grammar

```text
einsum   := operand_list [ "->" output ]
operand_list := operand { "," operand }
operand  := { letter | "..." }          # letters a-zA-Z, at most one "..." per operand
output   := { letter | "..." }
```

- **Explicit mode** (`"ij,jk->ik"`): every output letter must occur in some operand and appear at most once; letters occurring only in operands are summed.
- **Implicit mode** (no `->`): the output consists of the letters that occur exactly once over all operands, in alphabetical order (`"ij,jk"` is `"ik"`; `"ji"` is the transpose `"ij"`'s opposite, `ij`->`ij` is written `"ij"`).
- A letter repeated inside one operand selects a diagonal (`"ii->i"`) or, with the letter omitted from the output, a trace (`"ii->"`).
- `...` broadcasts the unnamed leading axes (`"...ij,...jk->...ik"` is batched matmul); the broadcast axes follow section 8.3.
- Mismatched sizes for one letter (other than `1`-broadcast), an output letter absent from the inputs, a duplicated output letter, more than one `...` per operand, or an operand whose rank is smaller than its letter count return `ERR_TENSOR_ALGEBRA_EINSUM_SUBSCRIPT_SYNTAX` (syntax) or `ERR_TENSOR_ALGEBRA_CONTRACTION_DIM_MISMATCH` (sizes), always at plan time before any allocation.

## 9.2 Cost model and path search

The cost of one pairwise contraction of operands with index sets `I_a`, `I_b` producing `I_c` is `flops = 2 * prod_{i in I_a ∪ I_b} size(i)` (one multiply and one add per term) and the intermediate holds `prod_{i in I_c} size(i)` elements. `EinsumContractionPlan::total_optimized_flops` is the sum of step flops and `speedup_vs_naive = naive_flops / total_optimized_flops`, with `naive_flops = 2 * prod_{all letters} size(i)` (the single fused loop nest that an un-optimised `einsum` executes). The search strategy is chosen by operand count `n`:

| `n` | Strategy | Guarantee |
| :--- | :--- | :--- |
| `<= 2` | direct | exact |
| `3 .. 8` | exhaustive dynamic programming over operand subsets (`O(3^n)`) | **optimal** pairwise tree for the cost model |
| `9 .. 24` | branch-and-bound seeded by the greedy path, node limit `2^20`, then greedy | optimal when the limit is not hit, otherwise `greedy` quality (reported in `plan.strategy`) |
| `> 24` | greedy (lowest `size(out) - size(a) - size(b)`), random-greedy with 32 restarts | heuristic; **optimal contraction ordering is NP-hard** in general, the "optimal tree-width" wording of earlier drafts is retracted |

Each binary step is lowered to `TTGT` (transpose, transpose, GEMM, transpose back) when an operand needs a permutation, or to `GETT` (direct GEneral Tensor-Tensor contraction with packed micro-panels, no explicit transposes) when the free/contracted index groups are strided. `GETT` is the default on CPU and GPU WMMA paths; `TTGT` is used when a vendor GEMM (cuBLAS/oneMKL) is required.

Classic check (the matrix-chain problem): `A` is `10 x 100`, `B` is `100 x 5`, `C` is `5 x 50`. `(A B) C` costs `10*100*5 + 10*5*50 = 7 500` multiply-adds (`15 000` flops); `A (B C)` costs `100*5*50 + 10*100*50 = 75 000` multiply-adds (`150 000` flops). The planner for `"ij,jk,kl->il"` selects `(A B) C` (`15 000` flops) and reports `speedup_vs_naive = 500 000 / 15 000 = 33.33` against the fused loop nest (`2 * 10 * 100 * 5 * 50 = 500 000`); `A (B C)` would give only `3.33`.

```vetra
$enum: EinsumStrategy { Direct, OptimalDp, BranchBound, Greedy, RandomGreedy }

$struct: EinsumPlanReport {
    EinsumContractionPlan plan;
    EinsumStrategy strategy;
    u64 largest_intermediate_elements;
    bool path_is_provably_optimal;
}

$cls: "EinsumTools" {
    $static $method: "einsum_path"(&$string subscripts, &$arr[$arr[u64]] operand_shapes, EinsumStrategy strategy <- EinsumStrategy::Greedy, u64 memory_limit_elements <- 0u64) -> Result[EinsumPlanReport, TensorAlgebraError];
    $static $method: "contract_with_plan"[T](&EinsumContractionPlan plan, &$arr[Tensor[T, 0u]] operands, float64 alpha <- 1.0) -> Result[Tensor[T, 0u], TensorAlgebraError];
    $static $method: "einsum_async"[T](&$string subscripts, &$arr[Tensor[T, 0u]] operands) -> $handle[Result[Tensor[T, 0u], TensorAlgebraError]];
}
```

`memory_limit_elements` rejects paths whose largest intermediate exceeds the limit (`0` = unlimited). Planning is deterministic: ties are broken by operand order, and `RandomGreedy` draws from the explicit `Rng` state seeded with `0x5EED_C0DE_5EED_C0DE` under `vetra test`.

```vetra
# Batched attention-style contraction with a verified plan
$fn:"attention_scores"(&Tensor[float32, 4u] q, &Tensor[float32, 4u] k) -> Result[Tensor[float32, 0u], TensorAlgebraError] {
    # q: [batch, head, query, dim]; k: [batch, head, key, dim] -> [batch, head, query, key]
    $var: EinsumPlanReport rep <- EinsumTools::einsum_path("bhqd,bhkd->bhqk", &[q.shape, k.shape], EinsumStrategy::OptimalDp, 0u64)?;
    assert_true(rep.path_is_provably_optimal);
    $ret EinsumTools::contract_with_plan(&rep.plan, &[q.to_dyn(), k.to_dyn()], 1.0);     # to_dyn(): rank-typed -> dynamic rank, no data copy
}
```

---

# 10. TENSOR DECOMPOSITIONS IN DEPTH

## 10.1 Algorithms, bounds and complexity

| Decomposition | Algorithm and update | Error / uniqueness facts | Cost per sweep |
| :--- | :--- | :--- | :--- |
| **CP / PARAFAC** (`cp_parafac`) | ALS: `A^(n) <- X_(n) (A^(N) (.) ... (.) A^(1) without n) ((*_{k != n} A^(k)T A^(k)))^+`, then column normalisation into `lambda` | Kruskal: unique up to scaling/permutation if `k_{A1} + ... + k_{AN} >= 2R + (N - 1)` (`k` = Kruskal rank); best rank-`R` approximation need not exist (degenerate, `ERR_TENSOR_ALGEBRA_ALS_CONVERGENCE_STAGNATION` after `max_iters` or when the fit changes by `< 1e-9` over 5 sweeps with factor norms growing) | `O(R * numel)` |
| **Tucker / HOSVD** (`tucker_hosvd`) | `U^(n)` = leading `R_n` left singular vectors of `X_(n)`, `G = X x_1 U^(1)T ... x_N U^(N)T` | `||X - X_hat||_F^2 <= sum_n sum_{r > R_n} (sigma_r^{(n)})^2`; quasi-optimal within a factor `sqrt(N)` of the best Tucker approximation; HOOI refines by alternating the same SVD on `X x_{k != n} U^(k)T` | `O(sum_n I_n * numel)` (full SVD) or `O(R_n numel)` (randomised) |
| **Tensor Train / MPS** (`tensor_train_svd`) | sequential SVD of `reshape(C, r_{k-1} I_k, -1)` with per-step truncation `delta = eps ||X||_F / sqrt(d - 1)` | `||X - X_hat||_F <= eps ||X||_F`; TT-ranks are bounded by the ranks of the unfoldings `X_{(1..k)}`; storage `<= d n r^2` | `O(d n r^3)` with `numel`-sized first SVD |
| **TT-rounding** (`tt_round`) | right-to-left QR orthogonalisation, then left-to-right truncated SVD | same bound; ranks never increase | `O(d n r^3)` |
| **t-product / t-SVD** (`t_product`, `t_inv`, `t_svd`) | `fft` along mode 3, slice-wise GEMM/SVD on `ceil(n3/2) + 1` slices (conjugate symmetry of real input), `ifft` | `A = U * S * V^T`, `t`-rank = number of non-zero tubes of `S`; exact for real tensors | `O(n1 n2 n3 log n3 + n3 n1 n2 min(n1, n2))` |
| **Non-negative CP / Tucker** | HALS / multiplicative updates with projection | convergence to a stationary point only | as CP / Tucker |
| **PARAFAC2** | ALS with per-slice orthogonal `Q_k` (Procrustes) and a shared `H`, `A`, `C` | for irregular slice sizes | `O(R sum_k I_k J)` |
| **Tensor ring** | ALS over cyclic cores `G_k in R^{r_{k-1} x n_k x r_k}`, `r_0 = r_d` | rank-invariant under cyclic shift | `O(d n r^4)` |

Storage example: a `4^10` tensor (`1 048 576` entries) with TT-ranks `5` needs at most `10 * 4 * 25 = 1 000` entries (`0.1 %`), whereas the dense form needs `8 MiB`.

```vetra
$struct: TensorRingResult { $arr[Tensor[float64, 3u]] ring_cores; $arr[u32] ring_ranks; float64 rel_error; }
$struct: Parafac2Result   { $arr[Mat[float64]] slice_projections_Q; Mat[float64] H; Mat[float64] A_mode; Mat[float64] C_mode; float64 fit_error; }
$struct: TSvdResult       { Tensor[float64, 3u] U; Tensor[float64, 3u] S; Tensor[float64, 3u] V; }

$cls: "TensorDecompositionsExt" {
    $static $method: "hooi"(&Tensor[float64, 0u] X, &$arr[u32] ranks, u32 max_iters <- 50u, float64 tol <- 1e-10) -> Result[TuckerResult, TensorAlgebraError];
    $static $method: "partial_tucker"(&Tensor[float64, 0u] X, &$arr[u32] modes, &$arr[u32] ranks) -> Result[TuckerResult, TensorAlgebraError];
    $static $method: "non_negative_parafac"(&Tensor[float64, 0u] X, u32 rank_R, u32 max_iters <- 500u) -> Result[CpParafacResult, TensorAlgebraError];
    $static $method: "non_negative_tucker"(&Tensor[float64, 0u] X, &$arr[u32] ranks, u32 max_iters <- 500u) -> Result[TuckerResult, TensorAlgebraError];
    $static $method: "symmetric_cp"(&Tensor[float64, 0u] X, u32 rank_R) -> Result[CpParafacResult, TensorAlgebraError];
    $static $method: "parafac2"(&$arr[Mat[float64]] slices, u32 rank_R, u32 max_iters <- 200u) -> Result[Parafac2Result, TensorAlgebraError];
    $static $method: "tensor_ring_als"(&Tensor[float64, 0u] X, &$arr[u32] ranks, u32 max_iters <- 100u) -> Result[TensorRingResult, TensorAlgebraError];
    $static $method: "t_svd"(&Tensor[float64, 3u] A) -> Result[TSvdResult, TensorAlgebraError];
    $static $method: "cp_reconstruct"(&CpParafacResult cp, &$arr[u64] shape) -> Tensor[float64, 0u];
    $static $method: "tucker_reconstruct"(&TuckerResult t) -> Tensor[float64, 0u];
    $static $method: "tt_reconstruct"(&TensorTrainResult tt) -> Tensor[float64, 0u];
    $static $method: "cayley_hyperdeterminant"(&Tensor[float64, 3u] T) -> Result[float64, TensorAlgebraError];      # shape must be 2 x 2 x 2
}
```

`cayley_hyperdeterminant` evaluates `a000^2 a111^2 + a001^2 a110^2 + a010^2 a101^2 + a100^2 a011^2 - 2 (a000 a001 a110 a111 + a000 a010 a101 a111 + a000 a100 a011 a111 + a001 a010 a101 a110 + a001 a100 a011 a110 + a010 a100 a011 a101) + 4 (a000 a011 a101 a110 + a001 a010 a100 a111)`; the GHZ tensor (`a000 = a111 = 1`, all other entries `0`) has hyperdeterminant `1`.

```vetra
# HOSVD of a tensor with exact multilinear rank (2,2,2) reconstructs to rounding error
$fn:"hosvd_exact_rank"() -> Result[float64, TensorAlgebraError] {
    # core with multilinear rank (2,2,2): unfoldings of G have rank 2 in every mode (row-major flat order i, j, k)
    $var: Tensor[float64, 3u] G <- Tensor::from_flat([2u, 2u, 2u], &[1.0, 0.0, 0.0, 2.0, 3.0, 1.0, 0.0, 1.0]);
    $var: Mat[float64] U1 <- Mat::from_rows(&[[1.0, 0.0], [0.0, 1.0], [1.0, 1.0], [2.0, -1.0], [0.5, 0.5]]);
    $var: Mat[float64] U2 <- Mat::from_rows(&[[1.0, 2.0], [0.0, 1.0], [1.0, -1.0], [3.0, 0.0]]);
    $var: Mat[float64] U3 <- Mat::from_rows(&[[1.0, 0.0], [0.5, 1.0], [0.0, 2.0]]);
    $var: Tensor[float64, 0u] X <- TensorUnfolding::multi_mode_dot(&G, &[U1, U2, U3], None, false)?;     # shape 5 x 4 x 3
    $var: TuckerResult t <- TensorAlgebra::tucker_hosvd(&X, [2u, 2u, 2u]);
    $var: Tensor[float64, 0u] Xhat <- TensorDecompositionsExt::tucker_reconstruct(&t);
    $ret X.sub(&Xhat).frobenius_norm() / X.frobenius_norm();       # < 1e-13
}
```

---

# 11. DIFFERENTIAL GEOMETRY: CONVENTIONS, FORMULAS & EXACT-DERIVATIVE API

> **PENDING CONVENTION (R2-D4-04)**: `Mat[TaylorJet]` assumes `Mat[T]` is generic over a ring trait (add/mul/neg/div); the conventions do not name that trait.

`compute_riemann_curvature` uses the MTW sign convention. With metric `g_{mu nu}(x)` in `n` dimensions:

| Object | Formula |
| :--- | :--- |
| Christoffel (2nd kind) | `Gamma^lambda_{mu nu} = (1/2) g^{lambda sigma} (d_mu g_{sigma nu} + d_nu g_{sigma mu} - d_sigma g_{mu nu})` |
| Riemann | `R^rho_{sigma mu nu} = d_mu Gamma^rho_{nu sigma} - d_nu Gamma^rho_{mu sigma} + Gamma^rho_{mu lambda} Gamma^lambda_{nu sigma} - Gamma^rho_{nu lambda} Gamma^lambda_{mu sigma}` |
| Ricci | `R_{sigma nu} = R^rho_{sigma rho nu}` |
| Ricci scalar | `R = g^{sigma nu} R_{sigma nu}` |
| Einstein | `G_{mu nu} = R_{mu nu} - (1/2) R g_{mu nu}`; identically `0` for `n = 2` |
| Weyl (`n >= 3`) | `C_{rho sigma mu nu} = R_{rho sigma mu nu} - (2/(n-2)) (g_{rho[mu} R_{nu]sigma} - g_{sigma[mu} R_{nu]rho}) + (2/((n-1)(n-2))) R g_{rho[mu} g_{nu]sigma}`; identically `0` for `n <= 3` |
| Kretschmann | `K = R_{rho sigma mu nu} R^{rho sigma mu nu}` |

The metric callback of section 3 (`Fn[Mat[float64](&$arr[float64])]`) is differentiated by a fourth-order central stencil with `h = 6.0554544523933395e-06 * max(1, |x_i|)` (`eps^{1/3}`), giving about `1e-8` relative accuracy; the **exact** variant `compute_riemann_curvature_ad` takes a metric written against `TaylorJet` and obtains `d_k g` and `d_k d_l g` exactly (first/second directional jet passes; mixed second derivatives by polarisation `d_k d_l = ((d_k + d_l)^2 - d_k^2 - d_l^2)/2`), at `n (n + 1)/2 + n` jet passes. `g` must be symmetric and invertible at the evaluation point (`ERR_TENSOR_ALGEBRA_NOT_METRIC` otherwise).

```vetra
$struct: RiemannCurvatureTensorFull {
    Tensor[float64, 3u] christoffel_gamma;
    Tensor[float64, 4u] riemann_R;
    Mat[float64] ricci_tensor;
    float64 ricci_scalar;
    Mat[float64] einstein_tensor_G;
    Option[Tensor[float64, 4u]] weyl_C;               # None when n <= 3
    float64 kretschmann_scalar;
}

$cls: "CurvatureExact" {
    $static $method: "compute_riemann_curvature_ad"(Fn[Mat[TaylorJet](&$arr[TaylorJet])] metric_g_jet_fn, &$arr[float64] coords_x) -> Result[RiemannCurvatureTensorFull, TensorAlgebraError];
    $static $method: "raise_all"(&Tensor[float64, 0u] T, &Mat[float64] inv_metric_g) -> Result[Tensor[float64, 0u], TensorAlgebraError];
    $static $method: "lower_all"(&Tensor[float64, 0u] T, &Mat[float64] metric_g) -> Result[Tensor[float64, 0u], TensorAlgebraError];
    $static $method: "levi_civita"(u32 dim_n) -> Tensor[i8, 0u];                    # rank-n, values -1/0/1, n! non-zero entries
}
```

Reference geometry used by the tests: the unit 2-sphere `g = diag(1, sin^2 theta)` has `Gamma^theta_{phi phi} = -sin theta cos theta`, `Gamma^phi_{theta phi} = cot theta`, `R_{theta phi theta phi} = sin^2 theta`, Ricci tensor `R_{mu nu} = g_{mu nu}`, **Ricci scalar `R = 2`** and `G_{mu nu} = 0`.

---

# 12. NUMPY `ndarray` TRIAGE (BEYOND SECTION 2.1)

The families below were checked against the NumPy 2.x public API; names already in `TensorArrayOps` (section 2.1) are marked COVERED in the ledger. New first-class entries:

```vetra
$enum: UfuncReduceKind { Add, Multiply, Maximum, Minimum, LogicalAnd, LogicalOr, BitwiseAnd, BitwiseOr, BitwiseXor }

$cls: "TensorUfuncOps" {
    # ufunc methods: add.reduce, add.accumulate, add.reduceat, add.outer, add.at
    $static $method: "reduce"[T](UfuncReduceKind op, &Tensor[T, 0u] a, Option[&$arr[i32]] axis <- None, bool keepdims <- false, Option[T] initial <- None) -> Result[Tensor[T, 0u], TensorAlgebraError];
    $static $method: "accumulate"[T](UfuncReduceKind op, &Tensor[T, 0u] a, i32 axis <- 0) -> Result[Tensor[T, 0u], TensorAlgebraError];
    $static $method: "reduceat"[T](UfuncReduceKind op, &Tensor[T, 0u] a, &Tensor[i64, 1u] indices, i32 axis <- 0) -> Result[Tensor[T, 0u], TensorAlgebraError];
    $static $method: "outer"[T](UfuncReduceKind op, &Tensor[T, 0u] a, &Tensor[T, 0u] b) -> Tensor[T, 0u];
    $static $method: "at"[T](UfuncReduceKind op, $mut Tensor[T, 0u] a, &Tensor[i64, 0u] indices, &Tensor[T, 0u] b) -> Result[void, TensorAlgebraError];     # unbuffered, duplicate indices accumulate
}

$cls: "TensorGridOps" {
    $static $method: "meshgrid"[T](&$arr[Tensor[T, 1u]] xi, str indexing <- "xy", bool sparse <- false) -> $arr[Tensor[T, 0u]];
    $static $method: "ix_"(&$arr[Tensor[i64, 1u]] args) -> $arr[Tensor[i64, 0u]];                    # open mesh for fancy indexing
    $static $method: "mgrid_ogrid"(&$arr[$range[float64]] slices, bool open_mesh <- false) -> $arr[Tensor[float64, 0u]];
    $static $method: "diff"[T](&Tensor[T, 0u] a, u32 n <- 1u, i32 axis <- -1, Option[&Tensor[T, 0u]] prepend <- None, Option[&Tensor[T, 0u]] append <- None) -> Tensor[T, 0u];
    $static $method: "ediff1d"[T](&Tensor[T, 0u] a) -> Tensor[T, 1u];
    $static $method: "gradient"(&Tensor[float64, 0u] f, &$arr[float64] spacing, u32 edge_order <- 1u) -> $arr[Tensor[float64, 0u]];
    $static $method: "cumsum_cumprod"[T](&Tensor[T, 0u] a, i32 axis, bool product <- false) -> Tensor[T, 0u];
    $static $method: "trapezoid"(&Tensor[float64, 0u] y, Option[&Tensor[float64, 1u]] x <- None, float64 dx <- 1.0, i32 axis <- -1) -> Tensor[float64, 0u];
    $static $method: "interp"(&Tensor[float64, 1u] x, &Tensor[float64, 1u] xp, &Tensor[float64, 1u] fp, Option[float64] left <- None, Option[float64] right <- None) -> Result[Tensor[float64, 1u], TensorAlgebraError];   # xp strictly increasing
    $static $method: "apply_along_axis"[T, U](Fn[Tensor[U, 0u](&Tensor[T, 1u])] f, i32 axis, &Tensor[T, 0u] a) -> Tensor[U, 0u];
    $static $method: "apply_over_axes"[T](Fn[Tensor[T, 0u](&Tensor[T, 0u], i32)] f, &Tensor[T, 0u] a, &$arr[i32] axes) -> Tensor[T, 0u];
    $static $method: "take"[T](&Tensor[T, 0u] a, &Tensor[i64, 0u] indices, Option[i32] axis <- None, str mode <- "raise") -> Result[Tensor[T, 0u], TensorAlgebraError];     # modes: raise / wrap / clip
    $static $method: "put"[T]($mut Tensor[T, 0u] a, &Tensor[i64, 0u] ind, &Tensor[T, 0u] v, str mode <- "raise") -> Result[void, TensorAlgebraError];
    $static $method: "compress"[T](&Tensor[bool, 1u] condition, &Tensor[T, 0u] a, Option[i32] axis <- None) -> Tensor[T, 0u];
    $static $method: "extract"[T](&Tensor[bool, 0u] condition, &Tensor[T, 0u] arr) -> Tensor[T, 1u];
    $static $method: "place_putmask"[T]($mut Tensor[T, 0u] arr, &Tensor[bool, 0u] mask, &Tensor[T, 1u] vals) -> void;
    $static $method: "choose"[T](&Tensor[i64, 0u] a, &$arr[Tensor[T, 0u]] choices, str mode <- "raise") -> Result[Tensor[T, 0u], TensorAlgebraError];
    $static $method: "diagonal"[T](&Tensor[T, 0u] a, i64 offset <- 0, i32 axis1 <- 0, i32 axis2 <- 1) -> Tensor[T, 0u];       # view
    $static $method: "trace"[T](&Tensor[T, 0u] a, i64 offset <- 0, i32 axis1 <- 0, i32 axis2 <- 1) -> Tensor[T, 0u];
    $static $method: "tril_triu"[T](&Tensor[T, 0u] a, i64 k <- 0, bool upper <- false) -> Tensor[T, 0u];
    $static $method: "count_nonzero"[T](&Tensor[T, 0u] a, Option[&$arr[i32]] axis <- None) -> Tensor[u64, 0u];
    $static $method: "isclose_allclose"(&Tensor[float64, 0u] a, &Tensor[float64, 0u] b, float64 rtol <- 1e-5, float64 atol <- 1e-8, bool equal_nan <- false) -> Tensor[bool, 0u];   # |a-b| <= atol + rtol*|b|
    $static $method: "packbits_unpackbits"(&Tensor[u8, 0u] a, bool unpack <- false, i32 axis <- -1, str bitorder <- "big") -> Tensor[u8, 0u];
    $static $method: "nan_to_num"(&Tensor[float64, 0u] x, float64 nan <- 0.0, Option[float64] posinf <- None, Option[float64] neginf <- None) -> Tensor[float64, 0u];
    $static $method: "ptp_average_median"(&Tensor[float64, 0u] a, Option[i32] axis <- None, Option[&Tensor[float64, 0u]] weights <- None) -> Tensor[float64, 0u];
}
```

`isclose` is asymmetric by definition (`|a - b| <= atol + rtol * |b|`); `meshgrid` uses Cartesian (`"xy"`) indexing by default, matrix (`"ij"`) indexing on request. Mapping notes for names that are *not* provided: `np.matrix` (deprecated 2-D subclass), `np.msort` (removed in NumPy 2.0, use `sort(axis=0)`), `np.in1d` (superseded by `isin`), `np.row_stack` (alias of `vstack`), `np.trapz` (renamed `trapezoid`), `np.core`/`np.lib` private modules, string/char arrays `np.char` (belongs to the string library, [`std-strings-and-format-library.md`](../core/std-strings-and-format-library.md)), `np.polynomial` (see [`std-linalg-polynomials-library.md`](std-linalg-polynomials-library.md)), `np.fft` (see [`std-transforms-library.md`](std-transforms-library.md)), `np.random` (see [`std-numerics-library.md`](std-numerics-library.md)), `np.linalg` (see [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md)), `np.ma` masked arrays (provided as `MaskedTensor`), `np.lib.recfunctions`/structured dtypes (a `$struct` of columns, see `std-file-pandas`-class libraries).

---

# 13. `scipy.ndimage` SEMANTICS & ADDED SIGNATURES

## 13.1 Boundary modes and numerical rules

| `mode` | Extension of `(a b c d)` beyond the edge | Notes |
| :--- | :--- | :--- |
| `reflect` (default) | `d c b a | a b c d | d c b a` | half-sample symmetric |
| `mirror` | `d c b | a b c d | c b a` | whole-sample symmetric |
| `nearest` | `a a a a | a b c d | d d d d` | |
| `constant` | `k k k k | a b c d | k k k k` with `cval` | |
| `wrap` | `a b c d | a b c d | a b c d` | periodic |
| `grid-constant` / `grid-wrap` | like `constant` / `wrap` but also applied inside the interpolation kernel support | used by `zoom`, `shift`, `rotate`, `map_coordinates` |

Rules: `gaussian_filter` truncates the kernel at `truncate <- 4.0` standard deviations (radius `int(truncate * sigma + 0.5)`); spline interpolation `order` is `0..=5` (anything else is `ERR_TENSOR_ALGEBRA_INVALID_PARAMETER`); `order` `> 1` first runs a recursive prefilter (`spline_filter`) along each axis; `distance_transform_edt` is the exact Euclidean transform computed in `O(N)` by the Felzenszwalb–Huttenlocher separable lower-envelope algorithm; `label` uses a two-pass union–find with default structure `generate_binary_structure(rank, 1)` (face connectivity); `median_filter` uses a sliding order-statistic tree (`O(log w)` per element); separable filters run one axis at a time (`O(N w)` instead of `O(N w^d)`). Filters on `$tier1_vram` tensors are ASYNC.

## 13.2 Added `NdImageOps` signatures

```vetra
$cls: "NdImageOpsExt" {
    # Linear filters
    $static $method: "convolve1d"(&Tensor[float64, 0u] input, &Tensor[float64, 1u] weights, i32 axis <- -1, str mode <- "reflect", float64 cval <- 0.0, i64 origin <- 0) -> Tensor[float64, 0u];
    $static $method: "correlate"(&Tensor[float64, 0u] input, &Tensor[float64, 0u] weights, str mode <- "reflect", float64 cval <- 0.0) -> Tensor[float64, 0u];
    $static $method: "correlate1d"(&Tensor[float64, 0u] input, &Tensor[float64, 1u] weights, i32 axis <- -1, str mode <- "reflect") -> Tensor[float64, 0u];
    $static $method: "uniform_filter"(&Tensor[float64, 0u] input, &$arr[usize] size, str mode <- "reflect") -> Tensor[float64, 0u];                 # O(N) running sum
    $static $method: "gaussian_filter1d"(&Tensor[float64, 0u] input, float64 sigma, i32 axis <- -1, u32 order <- 0u, float64 truncate <- 4.0) -> Tensor[float64, 0u];
    $static $method: "gaussian_gradient_magnitude"(&Tensor[float64, 0u] input, &$arr[float64] sigma) -> Tensor[float64, 0u];
    $static $method: "gaussian_laplace"(&Tensor[float64, 0u] input, &$arr[float64] sigma) -> Tensor[float64, 0u];
    $static $method: "prewitt"(&Tensor[float64, 0u] input, i32 axis <- -1) -> Tensor[float64, 0u];
    $static $method: "generic_filter"(&Tensor[float64, 0u] input, Fn[float64(&Tensor[float64, 1u])] function, &$arr[usize] size) -> Tensor[float64, 0u];
    # Rank filters
    $static $method: "maximum_filter"(&Tensor[float64, 0u] input, &$arr[usize] size, str mode <- "reflect") -> Tensor[float64, 0u];       # van Herk/Gil-Werman O(N)
    $static $method: "minimum_filter"(&Tensor[float64, 0u] input, &$arr[usize] size, str mode <- "reflect") -> Tensor[float64, 0u];
    $static $method: "rank_filter"(&Tensor[float64, 0u] input, i64 rank, &$arr[usize] size) -> Tensor[float64, 0u];
    $static $method: "percentile_filter"(&Tensor[float64, 0u] input, float64 percentile, &$arr[usize] size) -> Tensor[float64, 0u];
    # Fourier-domain filters
    $static $method: "fourier_uniform"(&Tensor[cmplx-float64, 0u] input, &$arr[float64] size) -> Tensor[cmplx-float64, 0u];
    $static $method: "fourier_ellipsoid"(&Tensor[cmplx-float64, 0u] input, &$arr[float64] size) -> Tensor[cmplx-float64, 0u];
    $static $method: "fourier_shift"(&Tensor[cmplx-float64, 0u] input, &$arr[float64] shift) -> Tensor[cmplx-float64, 0u];
    # Interpolation
    $static $method: "spline_filter"(&Tensor[float64, 0u] input, u32 order <- 3u) -> Tensor[float64, 0u];
    $static $method: "geometric_transform"(&Tensor[float64, 0u] input, Fn[$arr[float64](&$arr[usize])] mapping, u32 order <- 3u, str mode <- "constant") -> Tensor[float64, 0u];
    # Morphology and distance transforms
    $static $method: "binary_opening"(&Tensor[bool, 0u] input, Option[&Tensor[bool, 0u]] structure <- None, u32 iterations <- 1u) -> Tensor[bool, 0u];
    $static $method: "binary_closing"(&Tensor[bool, 0u] input, Option[&Tensor[bool, 0u]] structure <- None, u32 iterations <- 1u) -> Tensor[bool, 0u];
    $static $method: "binary_hit_or_miss"(&Tensor[bool, 0u] input, &Tensor[bool, 0u] structure1, Option[&Tensor[bool, 0u]] structure2 <- None) -> Tensor[bool, 0u];
    $static $method: "binary_propagation"(&Tensor[bool, 0u] input, Option[&Tensor[bool, 0u]] mask <- None) -> Tensor[bool, 0u];
    $static $method: "grey_dilation"(&Tensor[float64, 0u] input, &$arr[usize] size) -> Tensor[float64, 0u];
    $static $method: "grey_erosion"(&Tensor[float64, 0u] input, &$arr[usize] size) -> Tensor[float64, 0u];
    $static $method: "grey_closing"(&Tensor[float64, 0u] input, &$arr[usize] size) -> Tensor[float64, 0u];
    $static $method: "morphological_gradient"(&Tensor[float64, 0u] input, &$arr[usize] size) -> Tensor[float64, 0u];
    $static $method: "morphological_laplace"(&Tensor[float64, 0u] input, &$arr[usize] size) -> Tensor[float64, 0u];
    $static $method: "white_tophat"(&Tensor[float64, 0u] input, &$arr[usize] size) -> Tensor[float64, 0u];
    $static $method: "black_tophat"(&Tensor[float64, 0u] input, &$arr[usize] size) -> Tensor[float64, 0u];
    $static $method: "distance_transform_cdt"(&Tensor[bool, 0u] input, str metric <- "chessboard") -> Tensor[i32, 0u];
    $static $method: "distance_transform_bf"(&Tensor[bool, 0u] input, str metric <- "euclidean") -> Tensor[float64, 0u];
    $static $method: "generate_binary_structure"(u32 rank, u32 connectivity) -> Result[Tensor[bool, 0u], TensorAlgebraError];     # 1 <= connectivity <= rank
    $static $method: "iterate_structure"(&Tensor[bool, 0u] structure, u32 iterations) -> Tensor[bool, 0u];
    # Measurements
    $static $method: "find_objects"(&Tensor[i32, 0u] labeled, Option[u64] max_label <- None) -> $arr[$arr[$range[i64]]];
    $static $method: "labeled_comprehension"(&Tensor[float64, 0u] input, &Tensor[i32, 0u] labels, &$arr[i32] index, Fn[float64(&Tensor[float64, 1u])] func) -> Tensor[float64, 1u];
    $static $method: "sum_labels_mean_variance"(&Tensor[float64, 0u] input, &Tensor[i32, 0u] labels, &$arr[i32] index) -> (Tensor[float64, 1u] sum, Tensor[float64, 1u] mean, Tensor[float64, 1u] variance);
    $static $method: "minimum_maximum_position"(&Tensor[float64, 0u] input, &Tensor[i32, 0u] labels, &$arr[i32] index) -> ($arr[$arr[u64]] min_pos, $arr[$arr[u64]] max_pos);
    $static $method: "extrema"(&Tensor[float64, 0u] input, &Tensor[i32, 0u] labels, &$arr[i32] index) -> (Tensor[float64, 1u] mins, Tensor[float64, 1u] maxs);
    $static $method: "histogram_labels"(&Tensor[float64, 0u] input, float64 min, float64 max, u32 bins, &Tensor[i32, 0u] labels, &$arr[i32] index) -> $arr[Tensor[i64, 1u]];
    $static $method: "value_indices"(&Tensor[i64, 0u] arr, Option[i64] ignore_value <- None) -> $dict[i64, $arr[Tensor[i64, 1u]]];
    $static $method: "standard_deviation"(&Tensor[float64, 0u] input, Option[&Tensor[i32, 0u]] labels <- None, Option[&$arr[i32]] index <- None) -> Tensor[float64, 0u];
}
```

---

# 14. PYTORCH TENSOR-OP TRIAGE (BEYOND `TorchTensorOps`)

`TorchTensor[T]` is the autograd-capable counterpart of `Tensor`: every op of `TorchTensorOps` records a node on the WUBE tape when an operand has `requires_grad` (see [`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md) and [`tensor-engine.md`](../../engines/tensor-engine.md)); in-place variants (`add_`, `masked_fill_`, ...) are the explicit `$mut` forms and bump the tensor version counter (a backward pass over a stale version fails with `ERR_TENSOR_ALGEBRA_INVALID_PARAMETER`). Autograd-specific APIs (`backward`, `grad`, `no_grad`, hooks) are specified in the engine docs and in `$std::dl`, not duplicated here. Added structural/pointwise entries:

```vetra
$cls: "TorchTensorOpsExt" {
    $static $method: "flip"(&TorchTensor[float64] input, &$arr[i64] dims) -> TorchTensor[float64];
    $static $method: "roll"(&TorchTensor[float64] input, &$arr[i64] shifts, Option[&$arr[i64]] dims <- None) -> TorchTensor[float64];
    $static $method: "rot90"(&TorchTensor[float64] input, i64 k <- 1, (i64, i64) dims <- (0, 1)) -> TorchTensor[float64];
    $static $method: "tile"(&TorchTensor[float64] input, &$arr[i64] dims) -> TorchTensor[float64];
    $static $method: "repeat_interleave"(&TorchTensor[float64] input, &TorchTensor[i64] repeats, Option[i64] dim <- None) -> TorchTensor[float64];
    $static $method: "narrow"(&TorchTensor[float64] input, i64 dim, i64 start, i64 length) -> TorchTensor[float64];            # view
    $static $method: "movedim"(&TorchTensor[float64] input, &$arr[i64] source, &$arr[i64] destination) -> TorchTensor[float64];  # view
    $static $method: "swapaxes"(&TorchTensor[float64] input, i64 axis0, i64 axis1) -> TorchTensor[float64];                      # view
    $static $method: "unflatten"(&TorchTensor[float64] input, i64 dim, &$arr[i64] sizes) -> TorchTensor[float64];                # view
    $static $method: "meshgrid"(&$arr[TorchTensor[float64]] tensors, str indexing <- "ij") -> $arr[TorchTensor[float64]];       # torch default is "ij"
    $static $method: "cartesian_prod"(&$arr[TorchTensor[float64]] tensors) -> TorchTensor[float64];
    $static $method: "combinations"(&TorchTensor[float64] input, i64 r <- 2, bool with_replacement <- false) -> TorchTensor[float64];
    $static $method: "tril_triu"(&TorchTensor[float64] input, i64 diagonal <- 0, bool upper <- false) -> TorchTensor[float64];
    $static $method: "trace_diagonal"(&TorchTensor[float64] input, i64 offset <- 0, i64 dim1 <- 0, i64 dim2 <- 1) -> TorchTensor[float64];
    $static $method: "diff"(&TorchTensor[float64] input, i64 n <- 1, i64 dim <- -1) -> TorchTensor[float64];
    $static $method: "gradient"(&TorchTensor[float64] input, &$arr[float64] spacing, Option[&$arr[i64]] dim <- None, i64 edge_order <- 1) -> $arr[TorchTensor[float64]];
    $static $method: "cumulative_trapezoid"(&TorchTensor[float64] y, Option[&TorchTensor[float64]] x <- None, i64 dim <- -1) -> TorchTensor[float64];
    $static $method: "view_as_real"(&TorchTensor[cmplx-float64] input) -> TorchTensor[float64];                                   # view, trailing axis 2
    $static $method: "view_as_complex"(&TorchTensor[float64] input) -> Result[TorchTensor[cmplx-float64], TensorAlgebraError];    # last axis must be 2
    $static $method: "where_cond"(&TorchTensor[bool] condition, &TorchTensor[float64] input, &TorchTensor[float64] other) -> TorchTensor[float64];
    $static $method: "isin"(&TorchTensor[float64] elements, &TorchTensor[float64] test_elements, bool invert <- false) -> TorchTensor[bool];
    $static $method: "unique"(&TorchTensor[float64] input, bool sorted <- true, bool return_inverse <- false, bool return_counts <- false, Option[i64] dim <- None) -> (TorchTensor[float64] values, Option[TorchTensor[i64]] inverse, Option[TorchTensor[i64]] counts);
    $static $method: "std_var_mean"(&TorchTensor[float64] input, Option[&$arr[i64]] dim <- None, i64 correction <- 1, bool keepdim <- false, bool want_std <- true) -> (TorchTensor[float64] spread, TorchTensor[float64] mean);
    $static $method: "norm_family"(&TorchTensor[float64] input, float64 p <- 2.0, Option[&$arr[i64]] dim <- None, bool keepdim <- false) -> TorchTensor[float64];
    $static $method: "dist_cdist_pdist"(&TorchTensor[float64] x1, &TorchTensor[float64] x2, float64 p <- 2.0) -> TorchTensor[float64];
    $static $method: "dtype_promote"(TensorDType a, TensorDType b) -> Result[TensorDType, TensorAlgebraError];                    # Vetra rule: only widening within a kind
}
```

The `dtype_promote` rule is deliberately stricter than PyTorch's lattice: promotion exists only *within* a kind (`bool < u8 < u16 < u32 < u64`; `i8 < i16 < i32 < i64`; `float16/bfloat16 < float32 < float64`; `cmplx-float32 < cmplx-float64`), and between a signed and an unsigned integer of the same width the next wider signed type; cross-kind promotion (`i64` with `float32`, `float64` with `cmplx-*`) returns `ERR_TENSOR_ALGEBRA_DTYPE_MISMATCH` unless the caller passes the explicit `cast`.

---

# 15. ERROR MODEL (`TensorAlgebraError`, band `E12320..E12339`)

| Code | Variant | Raised by | Notes |
| :--- | :--- | :--- | :--- |
| `E12320` | `ERR_TENSOR_ALGEBRA_BROADCAST_SHAPE_INCOMPATIBLE` | broadcasting, `Broadcast::new`, `broadcast_to`, binary ops | formerly `BroadcastShapeIncompatible` |
| `E12321` | `ERR_TENSOR_ALGEBRA_EINSUM_SUBSCRIPT_SYNTAX` | `einsum`, `plan_einsum_path` | formerly `EinsumSubscriptSyntaxError` |
| `E12322` | `ERR_TENSOR_ALGEBRA_NON_SQUARE_MATRICIZED_INVERSE` | `tensor_inv`, `tensor_solve` | formerly `NonSquareMatricizedInverse` |
| `E12323` | `ERR_TENSOR_ALGEBRA_ALS_CONVERGENCE_STAGNATION` | CP/Tucker/TT/ring ALS | formerly `AlsConvergenceStagnation` |
| `E12324` | `ERR_TENSOR_ALGEBRA_RANK_MISMATCH` | typed `Tensor[T, R]` ops given a different rank | |
| `E12325` | `ERR_TENSOR_ALGEBRA_AXIS_OUT_OF_RANGE` | any `axis` outside `-rank..rank-1` | |
| `E12326` | `ERR_TENSOR_ALGEBRA_INDEX_OUT_OF_BOUNDS` | `take`/`put`/`gather` with `mode "raise"` | |
| `E12327` | `ERR_TENSOR_ALGEBRA_DTYPE_MISMATCH` | mixed element types, cross-kind promotion | |
| `E12328` | `ERR_TENSOR_ALGEBRA_CONTRACTION_DIM_MISMATCH` | `tensordot`, `einsum` size conflict | |
| `E12329` | `ERR_TENSOR_ALGEBRA_SINGULAR_MATRICIZATION` | `tensor_inv`/`tensor_pinv`/`t_inv` on a rank-deficient matricization | |
| `E12330` | `ERR_TENSOR_ALGEBRA_RESHAPE_SIZE_MISMATCH` | `reshape`, `unflatten`, `fold` | |
| `E12331` | `ERR_TENSOR_ALGEBRA_STRIDE_OUT_OF_BUFFER` | `as_strided`, `sliding_window_view` | |
| `E12332` | `ERR_TENSOR_ALGEBRA_INVALID_PARAMETER` | parameter validation, write to stride-0 axis, stale version | |
| `E12333` | `ERR_TENSOR_ALGEBRA_RANK_TOO_LARGE` | decomposition rank larger than the matricization allows | |
| `E12334` | `ERR_TENSOR_ALGEBRA_NOT_METRIC` | non-symmetric or singular metric | |
| `E12335` | `ERR_TENSOR_ALGEBRA_EMPTY_INPUT` | `max`/`argmax`/`percentile` of an empty tensor | |
| `E12336`-`E12339` | free | | reserved headroom |

The container-level algebra errors of `ContainerAlgebraError` (`E9110..E9199`, conventions) concern `$vec`/`$mat`/`$tensor` primitives; this library's `TensorAlgebraError` is the *library* layer and wraps them: a container error crossing a `Result[_, TensorAlgebraError]` boundary maps to the variant of the same meaning (e.g. shape mismatch to `E12328`).

---

# 16. MIGRATION TABLE (C / C++ / Java / Python / Rust -> Vetra)

| Upstream | Vetra |
| :--- | :--- |
| NumPy `np.einsum`, `np.einsum_path`, `np.tensordot`, `np.kron`, `np.linalg.tensorinv/tensorsolve` | `TensorAlgebra::einsum`, `EinsumTools::einsum_path`, `tensordot`, `kron` (matrices), `tensor_inv`, `tensor_solve` |
| `opt_einsum.contract`, `contract_path` | `EinsumTools::contract_with_plan`, `einsum_path` (`EinsumStrategy`) |
| TensorLy `unfold`, `fold`, `mode_dot`, `multi_mode_dot`, `khatri_rao`, `parafac`, `non_negative_parafac`, `tucker`, `partial_tucker`, `tensor_train`, `tensor_ring`, `parafac2`, `symmetric_parafac` | `TensorUnfolding::*`, `cp_parafac`, `TensorDecompositionsExt::*`, `tucker_hosvd`, `tensor_train_svd` |
| PyTorch `torch.einsum`, `torch.tensordot`, `torch.flip/roll/rot90/tile/narrow/movedim` | `TorchMatrixOps::einsum`/`tensordot`, `TorchTensorOpsExt::*` |
| TensorFlow `tf.einsum`, `tf.linalg.*` / JAX `jnp.einsum`, `jnp.linalg.*` | same names under `TorchTensorOps`/`TensorAlgebra` (graph tracing is the tensor engine's job) |
| Eigen `Eigen::Tensor::contract`, `chip`, `reshape`, `shuffle`, `slice`, `broadcast`, `pad`, `stride`, `convolve` | `tensordot`, `slice`, `reshape`, `permute`, `slice`, `broadcast_to`, `pad`, strided `slice`, `NdImageOps::convolve` |
| xtensor `xt::view`, `xt::strided_view`, `xt::broadcast`, `xt::einsum` | `slice`/`as_strided`, `broadcast_to`, `einsum` |
| Rust `ndarray` `ArrayBase`, `s![]`, `Zip`, `axis_iter`, `stack!`, `ndarray-linalg` | `Tensor`, `slice`, element-wise ops, `unstack`, `stack`, `std::linalg` |
| Java ND4J `INDArray`, `Nd4j.einsum`, DJL `NDArray` | `Tensor`, `einsum`, `Tensor` |
| `scipy.ndimage.*` | `NdImageOps`, `NdImageOpsExt` (section 13) |
| `scipy.sparse` N-D (`COO` arrays) / `sparse` package | `BlockSparseCsfTensor`, `SparseMat` |
| `tntorch`, `ttpy`, `ITensor`, `quimb` | `TensorTrainResult`, `TensorNetworkMpo`, `TensorNetworkAndGeometryEngine` |
| `sympy.diffgeom`, `sympy.tensor`, Cadabra | `RiemannCurvatureTensor`, `CurvatureExact`, `levi_civita` |

---

# 17. GOLDEN TESTS & BENCHMARKS

```vetra
$test: "tensor_einsum_plan_matrix_chain_costs" {
    $var: EinsumPlanReport rep <- EinsumTools::einsum_path("ij,jk,kl->il", &[[10u64, 100u64], [100u64, 5u64], [5u64, 50u64]], EinsumStrategy::OptimalDp, 0u64).unwrap();
    assert_eq(rep.plan.total_optimized_flops, 15000u64);
    assert_true(rep.path_is_provably_optimal);
    assert_true(abs(rep.plan.speedup_vs_naive - 500000.0 / 15000.0) < 1e-9);
    assert_eq(EinsumTools::einsum_path("ij,jk->ikk", &[[3u64, 3u64], [3u64, 3u64]], EinsumStrategy::Greedy, 0u64).is_err(), true);   # duplicated output letter
}

$test: "tensor_mode_n_identities" {
    $var: Tensor[float64, 3u] X <- Tensor::ones([3u, 4u, 5u]);
    $var: Mat[float64] X1 <- TensorUnfolding::unfold(&X, 1u).unwrap();
    assert_eq(X1.rows, 4u64);
    assert_eq(X1.cols, 15u64);
    assert_true(abs(MatrixSpecialOps::matrix_norm(&X1, "fro") - X.frobenius_norm()) < 1e-12);
    $var: Tensor[float64, 0u] back <- TensorUnfolding::fold(&X1, 1u, &[3u64, 4u64, 5u64]).unwrap();
    assert_true(back.sub(&X).frobenius_norm() < 1e-15);
}

$test: "tensor_broadcast_and_view_rules" {
    assert_eq(TensorArrayOps::broadcast_shapes(&[[5u64, 1u64], [1u64, 4u64]]).unwrap(), [5u64, 4u64]);
    assert_eq(TensorArrayOps::broadcast_shapes(&[[3u64], [4u64]]).is_err(), true);
    $var: Tensor[float64, 2u] a <- Tensor::ones([4u, 6u]);
    $var: Tensor[float64, 2u] at <- a.permute(&[1u, 0u]);
    assert_eq(at.shape, [6u64, 4u64]);                # view: shares a.data, strides swapped
    assert_eq(TensorArrayOps::as_strided(&a, &[3u64, 3u64], &[100i64, 1i64], false).is_err(), true);     # reaches element 202 of a 24-element buffer
}

$fn:"sphere_metric_jet"(&$arr[TaylorJet] x) -> Mat[TaylorJet] {          # unit 2-sphere, coordinates (theta, phi)
    $var: auto sc <- x[0].sin_cos();
    $ret Mat::diag(&Vec::from([TaylorJet::constant(1.0, 2u), sc.sin.mul(&sc.sin)]), 0);
}

$test: "tensor_decompositions_and_curvature" {
    assert_true(hosvd_exact_rank().unwrap() < 1e-13);
    $var: Tensor[float64, 3u] ghz <- Tensor::zeros([2u, 2u, 2u]);
    ghz.set([0u, 0u, 0u], 1.0);
    ghz.set([1u, 1u, 1u], 1.0);
    assert_true(abs(TensorDecompositionsExt::cayley_hyperdeterminant(&ghz).unwrap() - 1.0) < 1e-15);
    $var: RiemannCurvatureTensorFull c <- CurvatureExact::compute_riemann_curvature_ad(|$arr[TaylorJet] x| sphere_metric_jet(&x), &[pi_v / 3.0, 0.7]).unwrap();
    assert_true(abs(c.ricci_scalar - 2.0) < 1e-12);
    assert_true(c.einstein_tensor_G.frobenius_norm() < 1e-12);
    assert_true(c.weyl_C.is_none());
}

$bench: "einsum_bhqd_bhkd_attention_scores"(iterations: 20, warmup: 3) {
    $var: Tensor[float32, 4u] q <- Tensor::ones([8u, 16u, 512u, 64u]);
    $var: Tensor[float32, 4u] k <- Tensor::ones([8u, 16u, 512u, 64u]);
    black_box(attention_scores(&q, &k));
}

$bench: "tt_svd_4pow10_rank5"(iterations: 5, warmup: 1) {
    $var: Tensor[float64, 0u] X <- Tensor::ones([4u, 4u, 4u, 4u, 4u, 4u, 4u, 4u, 4u, 4u]);
    black_box(TensorAlgebra::tensor_train_svd(&X, 1e-10));
}
```

---

# 18. CROSS-REFERENCES

- Package parent and siblings: [`std-matrix-tensor-library.md`](std-matrix-tensor-library.md) (`std-linalg` index, `ErrMode`), [`std-linalg-vectors-matrices-library.md`](std-linalg-vectors-matrices-library.md) (`Mat`, `Vec`, sparse), [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) (SVD/QR/LU used by every decomposition above), [`std-linalg-polynomials-library.md`](std-linalg-polynomials-library.md), [`std-transforms-library.md`](std-transforms-library.md) (FFT for the t-product and Fourier filters), [`std-advmath-series-approx-library.md`](std-advmath-series-approx-library.md) (`TaylorJet` for exact curvature).
- Conventions: [`containers-vector,matrix,tensor-and-polynomials.md`](../../conventions/containers-vector,matrix,tensor-and-polynomials.md) (`$tensor`, `$einsum`), [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8, [`state-machines.md`](../../conventions/state-machines.md).
- Engines and ML: [`tensor-engine.md`](../../engines/tensor-engine.md), [`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md), [`std-dl-library.md`](../ml-dl/std-dl-library.md), [`std-dataloader-and-tensordata-library.md`](../ml-dl/std-dataloader-and-tensordata-library.md).
