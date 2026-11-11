# STANDARD MATRIX, LINEAR ALGEBRA, TENSOR & POLYNOMIAL PACKAGE ($std::linalg / pkg: std-linalg)

- **NOTE**: This specification defines the **`std-linalg` (`$std::linalg`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.linalg" get .`, and aliased automatically inside [`$std::advmath`](std-advanced-math-library.md) as `$std::advmath::linalg`, `$std::advmath::tensors`, and `$std::advmath::poly`).
- **NOTE**: **`std-linalg`** is structured as a modular **5-file Standard Library Package Collection** covering **Vector Operations (dot, cross, generic metric inner product, outer product, Gram–Schmidt)**, **Matrix Creation, Indexing, Slicing & Arithmetic (`add`/`sub`/`mul`/`inv`/`div`/`pinv`/`expm`)**, **Elimination Types (`Gaussian`, `Gauss–Jordan RREF`, `Thomas TDMA`) & Sparse Solvers (`CG`/`GMRES`/`BiCGSTAB`)**, **Decompositions, Eigenvalues & SVD (`LU`, `Cholesky`, `LDL^T`, `QR`, `Schur`, `QZ`, `eig`, `JCF`, `SVD`, `GSVD`, Moore–Penrose Pseudoinverse, Jacobians, Affine/Projective Transformations & Compositions)**, **Arbitrary-Rank Tensors (`add`/`sub`/`mul`/`inv`/`div`, `einsum`, `tensordot`, `t-Product`, Wedge/Kronecker/Khatri–Rao, Metric Contractions, `CP/PARAFAC`, `Tucker/HOSVD`, `Tensor Train`)**, and **Univariate/Multivariate Polynomials (Orthogonal Bases, FFT `mul`, `divmod`, `xgcd`, Sylvester `resultant`, `partial_fractions`, `Groebner` Bases & Characteristic/Minimal Polynomials)**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+----------------------------------------------------------------------------------------------------------+
|  std-linalg Package ($default Scope -> AVX-512/SVE2, AMX/SME Matrix Units, cuBLAS/rocBLAS, $vmem, $pl)   |
|                                                                                                          |
|  [std-matrix-tensor-library.md]               Umbrella $pkg: "std-linalg", $stmac FSM, $export, Examples |
|   ├── std-linalg-vectors-matrices-library.md        ::vectors, ::matrices (Slice/Index/Arith/Kron/Expm)  |
|   ├── std-linalg-decompositions-solvers-library.md  ::decompositions, ::systems (Gauss-Jordan/SVD/Eig)   |
|   ├── std-linalg-tensors-library.md                 ::tensors (Rank-N Arith/Inv/Einsum/t-Prod/CP/HOSVD)  |
|   └── std-linalg-polynomials-library.md             ::poly (Ortho Bases/FFT Mul/Divmod/XGCD/Groebner)    |
+----------------------------------------------------------------------------------------------------------+
```

## 1. Package File Collection Layout (`std-linalg`)
| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-matrix-tensor-library.md`](std-matrix-tensor-library.md) | Package Umbrella (`$std::linalg`) | `$pkg` manifest, `StorageLayout`, `SparseFormat`, `PivotStrategy`, `MatrixCondReport`, `$stmac: linalg_tensor_pipeline_fsm`, unified `$export`, 4 end-to-end worked examples |
| **2** | [`std-linalg-vectors-matrices-library.md`](std-linalg-vectors-matrices-library.md) | `vectors`, `matrices` | Vector norms, `dot_product`, `cross_product` (3D/7D/2D wedge), triple products, `inner_product_metric`, `outer_product`, Gram–Schmidt/Householder/Givens; Matrix creations (`toeplitz`, `vandermonde`, `hilbert`, `CSR`/`CSC`/`COO`), indexing/slicing/masks/`ViewMut`, `add`/`sub`/`mul`/`inv`/`div`/`pinv`, Kronecker/Khatri–Rao, `expm`/`logm`/`sqrtm`, Sylvester/Lyapunov |
| **3** | [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) | `decompositions`, `systems` | Gaussian (`NoPivot`/`Partial`/`Complete`/`Rook`), **Gauss–Jordan `RREF`**, `REF`, Four Subspaces, `thomas_tdma`, sparse iterative (`CG`/`PCG`/`GMRES`/`BiCGSTAB`/`MINRES`/`LSQR`); `lu`, `cholesky`, `ldlt_bunch_kaufman`, `qr`/`lq`/`rq`, `hessenberg`, `schur`, `qz_generalized`, `eig`/`eigh`/`eigs`/`JCF`, `svd`/`rsvd`/`gsvd`, **Moore–Penrose `pinv`**, `jacobian_matrix`/`hessian_matrix`, Polar & $SO(3)/SE(3)$ transformations/compositions |
| **4** | [`std-linalg-tensors-library.md`](std-linalg-tensors-library.md) | `tensors` | Arbitrary-rank `Tensor[T, R]` & `DynTensor[T]` (Dense/Sparse `COO`/`CSF`), slicing/broadcasting/mode-$n$ unfolding, elementwise `add`/`sub`/`mul`/`div`/`pow`, `matmul`/`tensordot`/`einsum` optimal contraction path, outer/Kronecker/Khatri–Rao/Face-Splitting/`wedge_product`/Hodge $\star$, **`tensor_inv` / `tensor_solve` / `tensor_pinv` / Kilmer–Martin `t_product`**, metric index contractions, Cayley hyperdeterminant, **`cp_parafac`**, **`tucker_hosvd`**, **`tensor_train_svd`**, $Z$/$H$-eigenvalues |
| **5** | [`std-linalg-polynomials-library.md`](std-linalg-polynomials-library.md) | `poly` | Univariate `Poly[T]` & Multivariate `MultiPoly[T]` (Power, Chebyshev $T_n$, Legendre $P_n$, Hermite $H_n$, Laguerre $L_n$, Bernstein, Newton bases), `add`/`sub`/`mul` (Karatsuba/FFT/`NTT`)/`divmod`/`pow`/compose/`polyval_matrix`, `deriv`/`integ`, **`gcd`/`lcm`/`xgcd`**, Sylvester **`resultant`/`discriminant`**, Yun square-free, **`partial_fractions`**, `PolyRational`, `polyfit`, roots bridge, **`groebner_basis`**, **`characteristic_poly`/`minimal_poly`** |

## 2. Declarative `$pkg` Manifest & Prelude Registration
```vetra
$pkg: {
    $name: "std-linalg",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language & Scientific Computing Group"],
    $license: "Apache-2.0",

    $workspace: {
        $members: [
            "std-linalg-vectors-matrices-library.md",
            "std-linalg-decompositions-solvers-library.md",
            "std-linalg-tensors-library.md",
            "std-linalg-polynomials-library.md"
        ]
    },

    $dependencies: {
        "std-math":       "$default",
        "std-numerics":   "$default",
        "std-simd":       "$default",
        "std-transforms": "$default",
        "std-advmath":    "$default",
        "std-science":    "$default"
    },

    $features: {
        "default":   ["vectors", "matrices", "decompositions", "systems", "tensors", "poly"],
        "gpu_accel": ["$tier1_vram", "tensor_cores_amx_wmma", "sparse_cusparse_hipsparse"]
    }
}

# Importing whole package or any member sub-library:
at $env:$path::$default <- "std.linalg" get .
at $env:$path::$default <- "std.linalg.vectors" get { "Vec", "dot_product", "cross_product", "inner_product_metric", "outer_product" }
at $env:$path::$default <- "std.linalg.matrices" get { "Mat", "MatViewMut", "toeplitz", "vandermonde", "expm" }
at $env:$path::$default <- "std.linalg.decompositions" get { "SvdResult", "EigenResult", "gauss_jordan_rref", "svd", "pinv_moore_penrose" }
at $env:$path::$default <- "std.linalg.tensors" get { "Tensor", "einsum", "tensordot", "tensor_inv", "tucker_hosvd" }
at $env:$path::$default <- "std.linalg.poly" get { "Poly", "MultiPoly", "PolyBasis", "xgcd", "groebner_basis" }
```

---

# 2. SHARED STORAGE LAYOUTS, PIVOTING & CONDITION DIAGNOSTICS

```vetra
$enum: StorageLayout { RowMajorC, ColMajorFortran, StridedArbitrary }
$enum: SparseFormat  { Dense, CSR, CSC, COO, BSRBlock, DiagonalBand, SymmetricPacked }
$enum: PivotStrategy { NoPivot, PartialRowPivot, CompleteFullPivot, RookPivot }
$enum: NormKind      { L1MaxColSum, L2Spectral, InfMaxRowSum, Frobenius, NuclearTraceNorm }

$struct: MatrixCondReport {
    u64 rows;
    u64 cols;
    u64 rank;
    u64 nullity;
    float64 determinant;
    float64 trace_val;
    float64 condition_number_2;
    bool is_symmetric_or_hermitian;
    bool is_positive_definite;
    bool is_singular;
}
```

---

# 3. PACKAGE SOLVER STATE MACHINE (`$stmac`) & UNIFIED `$export`

- **CRITICAL INVARIANT**: Every individual state inside `$stmac` MUST strictly be declared as an individual `$struct: $state_*`.

```vetra
$struct: $state_la_alloc_view      { u64 rows_or_rank; u64 total_elems; StorageLayout layout; SparseFormat fmt; }
$struct: $state_la_elim_factor     { PivotStrategy pivot; u64 pivot_count; float64 growth_factor; bool singular; }
$struct: $state_la_svd_eigen       { u32 krylov_or_sweep; float64 offdiag_norm; float64 sigma_min; float64 sigma_max; }
$struct: $state_la_tensor_contract { u32 contracted_axes; u64 optimal_flops; bool using_vram_wmma; }
$struct: $state_la_poly_algebra    { u32 deg_p; u32 deg_q; bool using_fft_ntt_mul; }
$struct: $state_la_iter_refine     { u32 refine_steps; float64 backward_err; float64 residual_norm; }
$struct: $state_la_ready_output    { float64 cond_est; bool precision_certified; }
$struct: $state_la_singular_fault  { u32 err_code; bool switched_to_pinv; $string diag; }

$stmac: ($name <- "linalg_tensor_pipeline_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_la_alloc_view, $struct:$state_la_elim_factor,
        $struct:$state_la_svd_eigen, $struct:$state_la_tensor_contract,
        $struct:$state_la_poly_algebra, $struct:$state_la_iter_refine,
        $struct:$state_la_ready_output, $struct:$state_la_singular_fault
    ];
    $init: $struct:$state_la_alloc_view;
    $transition: (from: $state_la_alloc_view,      to: $state_la_elim_factor,     on: clock,   if: $state_la_alloc_view.total_elems > 0u);
    $transition: (from: $state_la_alloc_view,      to: $state_la_tensor_contract, on: trigger);
    $transition: (from: $state_la_alloc_view,      to: $state_la_poly_algebra,    on: trigger);
    $transition: (from: $state_la_elim_factor,     to: $state_la_svd_eigen,       on: clock,   if: $state_la_elim_factor.singular === true);
    $transition: (from: $state_la_elim_factor,     to: $state_la_iter_refine,     on: clock,   if: $state_la_elim_factor.singular === false);
    $transition: (from: $state_la_svd_eigen,       to: $state_la_ready_output,    on: clock,   if: $state_la_svd_eigen.offdiag_norm <= 1e-12);
    $transition: (from: $state_la_tensor_contract, to: $state_la_ready_output,    on: clock);
    $transition: (from: $state_la_poly_algebra,    to: $state_la_ready_output,    on: clock);
    $transition: (from: $state_la_iter_refine,     to: $state_la_ready_output,    on: clock,   if: $state_la_iter_refine.residual_norm <= 1e-12);
    $transition: (from: *,                         to: $state_la_singular_fault,  on: fault);
    $transition: (from: $state_la_singular_fault,  to: $state_la_svd_eigen,       on: reset);
}

$export: {
    StorageLayout, SparseFormat, PivotStrategy, NormKind,
    MatrixCondReport, linalg_tensor_pipeline_fsm, $std::linalg::vectors, $std::linalg::matrices,
    $std::linalg::decompositions, $std::linalg::systems, $std::linalg::tensors, $std::linalg::poly,
    LinalgHardwareBackend, MixedPrecisionGemmConfig, BatchedLinalgDispatcher, LinalgPackageError,
    $state_linalg_pkg_idle, $state_linalg_pkg_backend_probed, $state_linalg_pkg_workspace_pinned, $state_linalg_pkg_batched_executing,
    $state_linalg_pkg_iterative_refining, $state_linalg_pkg_verified_complete, $state_linalg_pkg_nan_or_oom_fault, LinalgPackageCoordinatorStateMachine,
    dispatch_mixed_precision_gemm
};
```

---

# 4. END-TO-END WORKED EXAMPLES

## 1. Example 1 — Vector Metric Inner/Cross/Outer, Matrix Slicing, Gauss–Jordan `RREF` & Moore–Penrose `pinv`
```vetra
at $env:$path::$default <- "std.linalg" get .

# 1. Generic metric inner product <u, v>_G = u^T G v, 3D cross, and outer product u (x) v
$var: Vec[float64] u <- Vec::from([1.0, 2.0, -1.0]);
$var: Vec[float64] v <- Vec::from([0.5, -1.0, 3.0]);
$var: float64 g_ip <- vectors.inner_product_metric(&u, &v, &metric_G_3x3);
$var: Vec[float64] w_cross <- vectors.cross_product(&u, &v);
$var: Mat[float64] uv_outer <- vectors.outer_product(&u, &v);

# 2. Matrix slicing, elementwise/matmul ops, Gauss-Jordan RREF null-space & Moore-Penrose pseudoinverse
$var: Mat[float64] sub <- A.slice(0..2, 1..4);
$var: RrefResult rref <- decompositions.gauss_jordan_rref(&A);
$var: Mat[float64] A_plus <- decompositions.pinv_moore_penrose(&A, rcond <- 1e-12);
$var: SvdResult svd_A <- decompositions.svd(&A, full_matrices <- false);
```

## 2. Example 2 — Generalized Eigenvalues, Jacobians & $SE(3)$ Rigid Transformation Composition
```vetra
at $env:$path::$default <- "std.linalg.decompositions" get .

$var: EigenResult modal <- eig_generalized(&stiffness_K, &mass_M);
$var: Mat[float64] J_kin <- jacobian_matrix(forward_kinematics_fn, &joint_angles_q);
$var: TransformSE3 T_ee <- compose_transforms([T_base_shoulder, T_shoulder_elbow, T_elbow_wrist]);
```

## 3. Example 3 — Rank-4 Tensor Operations (`add`/`mul`/`div`/`inv`/`einsum`, Wedge & `HOSVD` / `TT-SVD`)
```vetra
at $env:$path::$default <- "std.linalg.tensors" get .

$var: Tensor[float64, 4] T_sum <- (T_a + T_b) / (T_scale + 1e-8);
$var: Tensor[float64, 4] T_inv <- tensor_inv(&K_4th_order, contracted_ind <- 2u);
$var: Tensor[float64, 2] C_ein <- einsum("bij,bjk->bik", [&batched_A, &batched_B]);
$var: TuckerResult hosvd <- tucker_hosvd(&video_vol_4d, ranks <- [16u, 32u, 32u, 8u]);
$var: TensorTrainResult tt <- tensor_train_svd(&high_dim_T, rel_eps <- 1e-6);
```

## 4. Example 4 — Chebyshev Polynomial `mul`/`divmod`/`xgcd`, Sylvester `resultant` & Matrix Minimal Poly
```vetra
at $env:$path::$default <- "std.linalg.poly" get .

$var: Poly[float64] P <- Poly::from_coeffs([1.0, -3.0, 2.0, -5.0], PolyBasis::PowerMonomial);
$var: Poly[float64] Q <- Poly::from_coeffs([1.0, 0.0, -1.0], PolyBasis::PowerMonomial);
$var: (Poly[float64] quo, Poly[float64] rem) <-- P.divmod(&Q);
$var: (Poly[float64] g, Poly[float64] u, Poly[float64] v) <-- xgcd(&P, &Q);
$var: Poly[float64] char_p <- characteristic_poly(&A_4x4);
$var: Mat[float64] zero_verify <- char_p.polyval_matrix(&A_4x4); # Cayley-Hamilton: p(A) == 0!
```

---

# 5. HARDWARE ACCELERATION BACKENDS, MIXED-PRECISION ITERATIVE REFINEMENT & BATCHED DISPATCH (`$std::linalg::dispatch`)

## 1. Unified CPU SIMD (`AVX-512`/`AMX`/`SVE2`) & GPU Tensor Core (`WMMA`/`MMA`) Dispatch
- **Mixed-Precision Iterative Refinement (`MixedPrecisionGemmConfig`)**: Factorizes $PA = LU$ or $A = LL^T$ in ultra-fast `fp16` / `bf16` / `tf32` on Tensor Cores ($8\times$ throughput) and performs residual calculation $r = b - Ax$ (`fp64`) + defect correction $A d = r$ to recover full IEEE-754 `float64` ($10^{-16}$) accuracy!
- **Strided Batched Linear Algebra (`BatchedLinalgDispatcher`)**: Executes $10^4+$ independent small/medium `GEMM`, `LU`, `Cholesky`, `QR`, or `SVD` problems simultaneously in a single zero-launch-overhead GPU/SIME kernel (`gemm_strided_batched`, `solve_batched`, `svd_batched`).

```vetra
$enum: LinalgHardwareBackend { AutoDetectOptimal, CpuAvx512Fma, CpuAmxTile, ArmSve2sme, GpuTensorCoreWmma, DistributedScaLapack }
$enum: LinalgPackageError    { WorkspaceAllocationFailed, NaNOrInfDetectedInOperand, MixedPrecisionRefinementDiverged }

$struct: MixedPrecisionGemmConfig {
    LinalgHardwareBackend backend <- LinalgHardwareBackend::AutoDetectOptimal;
    bool use_fp16_tensor_core_accum_fp32 <- false;
    bool enable_fp64_iterative_refinement <- true;
    u32 max_refinement_steps <- 3u;
}

$cls: "BatchedLinalgDispatcher" {
    $mtd: "gemm_strided_batched"(&Tensor[float64, 3u] A_batch, &Tensor[float64, 3u] B_batch, &MixedPrecisionGemmConfig cfg <- default) -> Result[Tensor[float64, 3u], LinalgPackageError];
    $mtd: "lu_solve_batched"(&Tensor[float64, 3u] A_batch, &Tensor[float64, 3u] B_rhs_batch) -> Result[Tensor[float64, 3u], LinalgPackageError];
    $mtd: "solve_mixed_precision_refined"(&Mat[float64] A, &Vec[float64] b, u32 max_refine_iters <- 4u) -> Result[Vec[float64], LinalgPackageError];
}
```

---

# 6. UNIFIED `std-linalg` COORDINATOR PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_linalg_pkg_idle {
    u64 session_id;
}

$struct: $state_linalg_pkg_backend_probed {
    LinalgHardwareBackend active_backend;
    u64 l3_cache_bytes;
}

$struct: $state_linalg_pkg_workspace_pinned {
    u64 scratchpad_bytes;
    bool vram_resident;
}

$struct: $state_linalg_pkg_batched_executing {
    u32 batch_count;
    u64 total_flops;
}

$struct: $state_linalg_pkg_iterative_refining {
    u32 refinement_step;
    float64 backward_residual_norm;
}

$struct: $state_linalg_pkg_verified_complete {
    float64 final_residual_norm;
    float64 execution_time_ms;
}

$struct: $state_linalg_pkg_nan_or_oom_fault {
    LinalgPackageError error_code;
}

$stmac: LinalgPackageCoordinatorStateMachine {
    $states: {
        $state_linalg_pkg_idle,
        $state_linalg_pkg_backend_probed,
        $state_linalg_pkg_workspace_pinned,
        $state_linalg_pkg_batched_executing,
        $state_linalg_pkg_iterative_refining,
        $state_linalg_pkg_verified_complete,
        $state_linalg_pkg_nan_or_oom_fault
    };
    $initial: $state_linalg_pkg_idle;
    $terminal: { $state_linalg_pkg_verified_complete, $state_linalg_pkg_nan_or_oom_fault };

    $trans: $state_linalg_pkg_idle -> $state_linalg_pkg_backend_probed : "probe_simd_amx_and_gpu_wmma";
    $trans: $state_linalg_pkg_backend_probed -> $state_linalg_pkg_nan_or_oom_fault : "operand_contains_nan_or_workspace_oom";
    $trans: $state_linalg_pkg_backend_probed -> $state_linalg_pkg_workspace_pinned : "pin_scratchpad_in_vmem_tier";
    $trans: $state_linalg_pkg_workspace_pinned -> $state_linalg_pkg_batched_executing : "launch_tiled_kernel_or_batched_solve";
    $trans: $state_linalg_pkg_batched_executing -> $state_linalg_pkg_iterative_refining : "compute_fp64_residual_defect";
    $trans: $state_linalg_pkg_iterative_refining -> $state_linalg_pkg_verified_complete : "backward_error_at_machine_epsilon";
}

$@Hod: "vmem_tier"($tier1_vram)
$fn: "dispatch_mixed_precision_gemm"(&Mat[float64] A, &Mat[float64] B) -> Result[Mat[float64], LinalgPackageError] {
    $ret Ok(A.matmul(B));
}
```
