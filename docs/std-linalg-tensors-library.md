# LINALG PACKAGE MEMBER: ARBITRARY-RANK TENSORS, OPERATIONS, INVERSES & DECOMPOSITIONS ($std::linalg::tensors)

- **NOTE**: Member #4 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::tensors` with dense, strided, and sparse (`COO`/`CSF` HiCOO) arbitrary-rank tensors mapped to AVX-512/AMX and GPU Tensor/WMMA cores (`$tier1_vram`).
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
    TensorAlgebra, EinsumContractionPlan, BlockSparseCsfTensor, TensorNetworkMpo,
    RiemannCurvatureTensor, TensorAlgebraError, $state_tensor_unallocated, $state_tensor_einsum_path_planned,
    $state_tensor_mode_unfolding, $state_tensor_tt_als_sweeping, $state_tensor_fft_tproduct_domain, $state_tensor_contraction_complete,
    $state_tensor_shape_broadcast_fault, TensorContractionStateMachine, execute_einsum_contraction_pipeline
};
```

---

# 3. EINSUM CONTRACTION PATH OPTIMIZER, TENSOR NETWORKS (`MPO`/`PEPS`) & RIEMANN CURVATURE (`$std::linalg::tensors::networks`)

## 1. Optimal `einsum` Tree-Width Contraction Planner & Differential Geometry Curvature Tensors
- **Optimal `einsum` Contraction Planner (`EinsumContractionPlan`)**: Parses arbitrary Einstein index strings (e.g., `"ij,jk,kl->il"` or `"abcd,cdef,efgh->abgh"`), constructs the hypergraph contraction tree using greedy FLOP minimization and dynamic programming tree-width search, and lowers each binary contraction to cache-blocked `GETT` (General Tensor Transpose + GEMM)!
- **Matrix Product Operators (`MPO`) & Tensor Networks (`TensorNetworkMpo`)**: DMRG (Density Matrix Renormalization Group) two-site sweeping, TT-rounding (`tt_round`), and TT-cross black-box function approximation.
- **Differential Geometry & General Relativity Tensors (`RiemannCurvatureTensor`)**: From a metric tensor field $g_{\mu\nu}(x)$, computes Christoffel symbols of the second kind $\Gamma^\lambda_{\mu\nu}$, Rank-4 **Riemann curvature tensor** $R^\rho{}_{\sigma\mu\nu}$, Rank-2 **Ricci tensor** $R_{\mu\nu}$, **Ricci scalar** $R$, **Einstein tensor** $G_{\mu\nu} = R_{\mu\nu} - \frac{1}{2} R g_{\mu\nu}$, and conformal **Weyl tensor** $C_{\rho\sigma\mu\nu}$.

```vetra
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
