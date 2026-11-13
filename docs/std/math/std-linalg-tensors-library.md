# LINALG PACKAGE MEMBER: ARBITRARY-RANK TENSORS, OPERATIONS, INVERSES & DECOMPOSITIONS ($std::linalg::tensors)

- **NOTE**: Member #4 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::tensors`, `$std::linalg::tensors::networks`, `$std::linalg::ndarray_ops` (full NumPy array manipulation, stride tricks, `nditer`, sorting/searching/counting, set routines, statistics & histograms), `$std::linalg::ndimage` (complete `scipy.ndimage` N-D filtering, Fourier filters, morphology, distance transforms, interpolation & measurements), and `$std::linalg::torch_tensor_ops` (exhaustive PyTorch `TorchTensorOps` joining/splitting/scatter/gather/pointwise/special/reductions/cumulative/histograms + `NestedTensor`/`MaskedTensor`/`NamedTensor`/`TensorQuantOps`) mapped to AVX-512/AMX and GPU Tensor/WMMA cores (`$tier1_vram`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. TENSOR CREATION, INDEXING, SLICING, BROADCASTING & ARITHMETIC (`$std::linalg::tensors`)

- Supports both compile-time rank-typed **`Tensor[T, RANK]`** and runtime dynamic-rank **`DynTensor[T]`** across real, complex, integer, and boolean dtypes.
- **Indexing, Slicing & Unfolding**: Arbitrary axis indexing (`T[i, j, k, l]`), strided range slices (`0..10:2`), **Ellipsis `...`** axis expansion, `unsqueeze` / `squeeze`, `permute` / `moveaxis`, `reshape` (zero-copy when contiguous), **NumPy-exact Right-Aligned Broadcasting**, Mode-$n$ **Matricization / Unfolding** $X_{(n)} \in \mathbb{R}^{I_n \times \prod_{m\ne n} I_m}$, and **$n$-Mode Matrix Product** $X \times_n U$.
- **Complete Tensor Arithmetic & Algebraic Operations**:
  - **Elementwise**: `add` ($+$), `sub` ($-$), `mul` (Hadamard $\odot$), `div` (`/` real division, `floordiv`, `safe_div`), `pow`, `fma`, `neg`, reductions (`sum`, `prod`, `mean`, `max`, `argmin`, `frobenius_norm`) over arbitrary `axes`.
  - **Contractions & Multiplication**: Batched **`matmul`** (`@`), general **`tensordot(A, B, axes_a, axes_b)`**, and **Einstein Summation `einsum`** with optimal tree-width **Contraction Path Optimizer**!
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
    $arr[i64] strides;
    $arr[T] data;
    SparseFormat format <- SparseFormat::Dense;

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
    RiemannCurvatureTensor, TensorAlgebraError, $state_tensor_unallocated, $state_tensor_einsum_path_planned,
    $state_tensor_mode_unfolding, $state_tensor_tt_als_sweeping, $state_tensor_fft_tproduct_domain, $state_tensor_contraction_complete,
    $state_tensor_shape_broadcast_fault, TensorContractionStateMachine, execute_einsum_contraction_pipeline
};
```

## 1. Full NumPy N-D Manipulation, Iteration, Stride Tricks, Sorting, Sets & Statistics (`$std::linalg::ndarray_ops`)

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
    $mtd: "as_strided"[T](&Tensor[T, 0u] x, &$arr[usize] shape, &$arr[i64] strides, bool writeable <- true) -> Tensor[T, 0u];
    $mtd: "sliding_window_view"[T](&Tensor[T, 0u] x, &$arr[usize] window_shape, Option[&$arr[i32]] axis <- None) -> Tensor[T, 0u];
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

# 3. EINSUM CONTRACTION PATH OPTIMIZER, TENSOR NETWORKS (`MPO`/`PEPS`) & RIEMANN CURVATURE (`$std::linalg::tensors::networks`)

## 1. Optimal `einsum` Tree-Width Contraction Planner & Differential Geometry Curvature Tensors
- **Optimal `einsum` Contraction Planner (`EinsumContractionPlan`)**: Parses arbitrary Einstein index strings (e.g., `"ij,jk,kl->il"` or `"abcd,cdef,efgh->abgh"`), constructs the hypergraph contraction tree using greedy FLOP minimization and dynamic programming tree-width search, and lowers each binary contraction to cache-blocked `GETT` (General Tensor Transpose + GEMM)!
- **Matrix Product Operators (`MPO`) & Tensor Networks (`TensorNetworkMpo`)**: DMRG (Density Matrix Renormalization Group) two-site sweeping, TT-rounding (`tt_round`), and TT-cross black-box function approximation.
- **Differential Geometry & General Relativity Tensors (`RiemannCurvatureTensor`)**: From a metric tensor field $g_{\mu\nu}(x)$, computes Christoffel symbols of the second kind $\Gamma^\lambda_{\mu\nu}$, Rank-4 **Riemann curvature tensor** $R^\rho{}_{\sigma\mu\nu}$, Rank-2 **Ricci tensor** $R_{\mu\nu}$, **Ricci scalar** $R$, **Einstein tensor** $G_{\mu\nu} = R_{\mu\nu} - \frac{1}{2} R g_{\mu\nu}$, and conformal **Weyl tensor** $C_{\rho\sigma\mu\nu}$.

```vetra
@error_band("E12320..E12339")
$enum: TensorAlgebraError { BroadcastShapeIncompatible, EinsumSubscriptSyntaxError, NonSquareMatricizedInverse,AlsConvergenceStagnation }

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
    $mtd: "compute_riemann_curvature"(Fn[Mat[float64](&$arr[float64])] metric_g_fn, &$arr[float64] coords_x) -> RiemannCurvatureTensor;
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

$stmac: TensorContractionStateMachine {
    $states: {
        $state_tensor_unallocated,
        $state_tensor_einsum_path_planned,
        $state_tensor_mode_unfolding,
        $state_tensor_tt_als_sweeping,
        $state_tensor_fft_tproduct_domain,
        $state_tensor_contraction_complete,
        $state_tensor_shape_broadcast_fault
    };
    $initial: $state_tensor_unallocated;
    $terminal: { $state_tensor_contraction_complete, $state_tensor_shape_broadcast_fault };

    $trans: $state_tensor_unallocated -> $state_tensor_shape_broadcast_fault : "axis_dimensions_mismatch";
    $trans: $state_tensor_unallocated -> $state_tensor_einsum_path_planned : "optimize_hypergraph_contraction_tree";
    $trans: $state_tensor_einsum_path_planned -> $state_tensor_mode_unfolding : "permute_and_unfold_to_gett_panels";
    $trans: $state_tensor_mode_unfolding -> $state_tensor_contraction_complete : "execute_batched_gemm_and_fold";
    $trans: $state_tensor_unallocated -> $state_tensor_tt_als_sweeping : "initialize_hosvd_or_tt_svd_cores";
    $trans: $state_tensor_tt_als_sweeping -> $state_tensor_contraction_complete : "als_reconstruction_error_converged";
    $trans: $state_tensor_unallocated -> $state_tensor_fft_tproduct_domain : "fft_along_mode_3_tubes";
    $trans: $state_tensor_fft_tproduct_domain -> $state_tensor_contraction_complete : "frontal_slice_gemm_and_ifft";
}

$@Hod: "vmem_tier"($tier1_vram)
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

## 1. Missing Structs (`BlockSparseCsfTensor`, `TensorNetworkMpo`)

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

## 2. Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / Error | Notes |
| :--- | :--- | :--- |
| `Broadcast::new` / binary op incompatible shapes | `Err(TensorAlgebraError::BroadcastShapeIncompatible)` | Right-aligned dimension check (`d_a == d_b || d_a == 1 || d_b == 1`) |
| `einsum` invalid subscript or mismatched contracted dim | `Err(TensorAlgebraError::EinsumSubscriptSyntaxError)` | Checked during `plan_einsum_path` before allocation |
| `tensor_inv(A, ind)` where `prod(shape[..ind]) != prod(shape[ind..])` | `Err(TensorAlgebraError::NonSquareMatricizedInverse)` | Requires square matricization |
| `tensor_train_svd` storage & time | `O(d * n * r^2)` storage, `O(d * n * r^3)` SVD sweeps | Avoids exponential `O(n^d)` blowup |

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

