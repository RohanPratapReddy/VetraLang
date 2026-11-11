# LINALG PACKAGE MEMBER: VECTORS & MATRICES — CREATION, SLICING & ALGEBRA ($std::linalg::vectors, matrices)

- **NOTE**: Member #2 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::vectors` and `$std::linalg::matrices`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. VECTOR SPACES, PRODUCTS & ORTHONORMALIZATION (`$std::linalg::vectors`)

- Covers dense, strided, and sparse real/complex vectors (`Vec[T]`, `SparseVec[T]`), with full Euclidean, weighted metric ($G$-inner product), exterior wedge, 3D/7D cross, outer dyadic product, projection, and orthogonalization algorithms:

| Vector Operation | Mathematical Definition | Capabilities & Notes |
| :--- | :--- | :--- |
| **Dot Product (`dot_product`)** | $\mathbf{u}\cdot\mathbf{v} = \sum_i u_i v_i$ (or $\sum_i \overline{u_i} v_i$ conjugate `cdot`) | AVX-512 / SVE2 compensated FMA reduction |
| **Generic Inner Product (`inner_product_metric`)**| $\langle \mathbf{u}, \mathbf{v} \rangle_G = \mathbf{u}^H G \mathbf{v}$ | Supports Riemannian metric tensor $G \succ 0$, diagonal weights, or Sobolev $H^1$ inner products |
| **Cross Product (`cross_product`)** | 3D ($\mathbb{R}^3$), 7D octonionic ($\mathbb{R}^7$), & 2D scalar determinant ($u_x v_y - u_y v_x$) | Zero-branch SIMD 3-element shuffle + triple scalar/vector product |
| **Outer / Dyadic Product (`outer_product`)** | $(\mathbf{u}\otimes\mathbf{v})_{ij} = u_i v_j$ (conjugate Hermitian $u_i \overline{v_j}$) | Materializes rank-1 $m\times n$ matrix or lazy rank-1 operator |
| **Norms & Angles (`norm`, `angle_between`)** | $\|\mathbf{u}\|_1$, $\|\mathbf{u}\|_2$, $\|\mathbf{u}\|_\infty$, $\|\mathbf{u}\|_p$, $\|\mathbf{u}\|_G$ | Overflow-safe scaled hypot reduction |
| **Orthogonalization (`gram_schmidt`)** | Classical GS, **Modified GS (MGS)**, **MGS with Reorthogonalization**, **Householder QR** | Returns orthonormal basis $Q$ spanning $\text{span}\{\mathbf{v}_1,\dots,\mathbf{v}_k\}$ |

```vetra
$cls: "Vec[T]" {
    $mtd: "from"(&$arr[T] data) -> Vec[T];
    $mtd: "zeros"(u64 len) -> Vec[T];
    $mtd: "ones"(u64 len) -> Vec[T];
    $mtd: "linspace"(float64 start, float64 stop, u64 count) -> Vec[float64];
    $mtd: "basis_e"(u64 len, u64 unit_idx) -> Vec[T];
    $mtd: "norm"($self_ref, float64 p <- 2.0) -> float64;
    $mtd: "normalize"($self_ref) -> Vec[T];
    $mtd: "slice"($self_ref, $range[i64] r, i64 step <- 1) -> VecView[T];
}

$fn:"dot_product"[T](&Vec[T] u, &Vec[T] v) -> T;
$fn:"hermitian_dot"[T](&Vec[T] u, &Vec[T] v) -> T; # Conj(u)^T * v
$fn:"inner_product_metric"[T](&Vec[T] u, &Vec[T] v, &Mat[T] metric_G) -> T;
$fn:"cross_product"[T](&Vec[T] u, &Vec[T] v) -> Vec[T];
$fn:"scalar_triple_product"[T](&Vec[T] a, &Vec[T] b, &Vec[T] c) -> T;
$fn:"vector_triple_product"[T](&Vec[T] a, &Vec[T] b, &Vec[T] c) -> Vec[T];
$fn:"outer_product"[T](&Vec[T] u, &Vec[T] v) -> Mat[T];
$fn:"project_onto"[T](&Vec[T] v, &Vec[T] onto_u) -> Vec[T];
$fn:"modified_gram_schmidt"[T](&$arr[Vec[T]] cols, bool reorthogonalize <- true) -> Mat[T];
$fn:"householder_reflector"[T](&Vec[T] x) -> (Vec[T] v_house, T beta);
$fn:"givens_rotation"(float64 a, float64 b) -> (float64 cos_c, float64 sin_s, float64 r);
```

---

# 2. MATRIX CREATIONS, INDEXING, SLICING & FULL ARITHMETIC (`$std::linalg::matrices`)

## 1. Special Matrix Constructors & Sparse Formats
- **Structured Creations**: `zeros`, `ones`, `full`, `eye` / identity $I_n$, `diag` / `diag_offset(k)`, `tridiag`, `block_diag`, `from_rows`/`from_cols`, `vandermonde` ($V_{ij} = x_i^{N-1-j}$ or ascending), `toeplitz(col, row)`, `hankel(col, row)`, `circulant`, `hilbert` ($1/(i+j-1)$), `pascal`, `hadamard` (Sylvester $2^k$), `companion(poly_coeffs)`, `orthogonal_random` (Haar measure QR).
- **Zero-Copy Indexing & Slicing**: Row/col single index `A[i, j]`, negative wrap `A[-1, :]`, strided range slicing `A.slice(r0..r1:sr, c0..c1:sc)`, boolean mask filtering `A.mask_rows(&bool_vec)`, fancy index arrays, non-owning mutable submatrix views `MatViewMut[T]`, `transpose` ($A^T$), conjugate `adjoint` ($A^H$), `reshape`, `triu`/`tril`, `hstack`/`vstack`/`tile`.

## 2. Elementwise, Matrix & Exponential Matrix Operations
- **Elementwise Arithmetic**: `add` ($A+B$), `sub` ($A-B$), `hadamard_mul` ($A \odot B$), `elem_div` ($A \oslash B$, guarded `safe_div`), scalar broadcast (`+`, `-`, `*`, `/`), `elem_pow`.
- **Linear Matrix Operations**: **`matmul`** (`A @ B` BLAS GEMM), **`matpow(A, k)`** (binary exponentiation in $O(\log|k|)$, negative $k$ uses $A^{-1}$), **`inv(A)`** (exact $A^{-1}$ via LU/Cholesky), **`left_div(A, B)`** ($A \backslash B = A^{-1}B$ solved without explicitly inverting!), **`right_div(B, A)`** ($B / A = BA^{-1}$), `det`, `slogdet`, `trace`, `rank`, `nullity`, `cond_report`, **`kron` ($A \otimes B$ Kronecker Product)**, **`kronecker_sum` ($A \oplus B$)**, **`khatri_rao`** (column-wise Kronecker).
- **Matrix Functions**: **`expm`** ($e^A$ Padé `[13/13]` Scaling & Squaring), **`logm`** ($\log A$ inverse Scaling & Squaring / Schur-Parlett), **`sqrtm`** ($A^{1/2}$ Denman–Beavers / Schur), **`signm`** ($\text{sign}(A)$), and Continuous **Sylvester (`A X + X B = Q`)** & **Lyapunov** solvers.

```vetra
$cls: "Mat[T]" {
    # Creations
    $mtd: "zeros"(u64 r, u64 c) -> Mat[T];
    $mtd: "ones"(u64 r, u64 c) -> Mat[T];
    $mtd: "eye"(u64 n, u64 m <- 0u) -> Mat[T];
    $mtd: "full"(u64 r, u64 c, T val) -> Mat[T];
    $mtd: "diag"(&Vec[T] d, i64 k_offset <- 0) -> Mat[T];
    $mtd: "tridiag"(&Vec[T] sub, &Vec[T] main_d, &Vec[T] sup) -> Mat[T];
    $mtd: "block_diag"(&$arr[Mat[T]] blocks) -> Mat[T];
    $mtd: "vandermonde"(&Vec[T] x, u64 deg_N, bool increasing <- false) -> Mat[T];
    $mtd: "toeplitz"(&Vec[T] first_col, &Vec[T] first_row) -> Mat[T];
    $mtd: "hankel"(&Vec[T] first_col, &Vec[T] last_row) -> Mat[T];
    $mtd: "circulant"(&Vec[T] first_col) -> Mat[T];
    $mtd: "hilbert"(u64 n) -> Mat[float64];
    $mtd: "hadamard"(u64 order_pow2) -> Mat[float64];
    $mtd: "companion"(&$arr[T] monic_desc_coeffs) -> Mat[T];

    # Indexing, Slicing & Structural Views
    $fn:"at"($self_ref, i64 r, i64 c) -> T;
    $fn:"slice"($self_ref, $range[i64] rows, $range[i64] cols, i64 row_step <- 1, i64 col_step <- 1) -> MatView[T];
    $fn:"slice_mut"($mut self, $range[i64] rows, $range[i64] cols) -> MatViewMut[T];
    $fn:"mask_rows"($self_ref, &$arr[bool] mask) -> Mat[T];
    $fn:"transpose"($self_ref) -> Mat[T];
    $fn:"adjoint_hermitian"($self_ref) -> Mat[T];
    $fn:"triu"($self_ref, i64 k <- 0) -> Mat[T];
    $fn:"tril"($self_ref, i64 k <- 0) -> Mat[T];

    # Core Matrix Arithmetic & Properties
    $fn:"add"($self_ref, &Mat[T] rhs) -> Mat[T];
    $fn:"sub"($self_ref, &Mat[T] rhs) -> Mat[T];
    $fn:"hadamard_mul"($self_ref, &Mat[T] rhs) -> Mat[T];
    $fn:"elem_div"($self_ref, &Mat[T] rhs) -> Mat[T];
    $fn:"matmul"($self_ref, &Mat[T] rhs) -> Mat[T];
    $fn:"matpow"($self_ref, i64 power_k) -> Mat[T];
    $fn:"inv"($self_ref) -> Result[Mat[T], $string];
    $fn:"left_div"($self_ref, &Mat[T] rhs_b) -> Mat[T];   # Solves self * X = rhs_b
    $fn:"right_div"($self_ref, &Mat[T] denom_A) -> Mat[T];# Solves X * denom_A = self
    $fn:"det"($self_ref) -> T;
    $fn:"trace"($self_ref) -> T;
    $fn:"rank"($self_ref, float64 tol <- -1.0) -> u64;
    $fn:"cond_report"($self_ref) -> MatrixCondReport;
}

$cls: "MatrixSpecialOps" {
    $mtd: "kron"[T](&Mat[T] A, &Mat[T] B) -> Mat[T];
    $mtd: "kronecker_sum"[T](&Mat[T] A, &Mat[T] B) -> Mat[T];
    $mtd: "khatri_rao"[T](&Mat[T] A, &Mat[T] B) -> Mat[T];
    $mtd: "expm"(&Mat[float64] A) -> Mat[float64];
    $mtd: "logm"(&Mat[float64] A) -> Mat[cmplx-float64];
    $mtd: "sqrtm"(&Mat[float64] A) -> Mat[cmplx-float64];
    $mtd: "solve_sylvester"(&Mat[float64] A, &Mat[float64] B, &Mat[float64] Q) -> Mat[float64]; # AX + XB = Q
}

$cls: "SparseMat[T]" {
    $field: SparseFormat fmt;
    $field: u64 rows; $field: u64 cols;
    $mtd: "from_coo"(u64 rows, u64 cols, &$arr[u64] r_idx, &$arr[u64] c_idx, &$arr[T] vals, SparseFormat target <- SparseFormat::CSR) -> SparseMat[T];
    $mtd: "spmv"($self_ref, &Vec[T] x) -> Vec[T];
    $mtd: "spmm"($self_ref, &Mat[T] B) -> Mat[T];
    $mtd: "to_dense"($self_ref) -> Mat[T];
}

$export: {
    Vec, dot_product, hermitian_dot, inner_product_metric,
    cross_product, scalar_triple_product, vector_triple_product, outer_product,
    project_onto, modified_gram_schmidt, householder_reflector, givens_rotation,
    Mat, MatrixSpecialOps, SparseMat, BlockMatrix2x2,
    BandMatrix, ToeplitzCirculantMat, MatrixPencil, MatrixConditionReport,
    LinalgMatrixError, $state_mat_alloc_uninitialized, $state_mat_layout_tiled, $state_mat_blas3_gemm_panel,
    $state_mat_strassen_recursive, $state_mat_sparse_spmm_accum, $state_mat_operation_complete, $state_mat_singular_or_dim_fault,
    MatrixKernelStateMachine, execute_tiled_gemm_pipeline
};
```

---

# 5. STRUCTURED MATRICES (TOEPLITZ, CIRCULANT, HANKEL, VANDERMONDE, BANDED) & MATRIX CONDITIONING (`$std::linalg::structured`)

## 1. Special Structured Matrices & $O(N \log N)$ Fast Multiplication
- **Toeplitz, Circulant, Hankel, Vandermonde, Hilbert & Cauchy Matrices**: Specialized $O(N)$ storage representations (`ToeplitzCirculantMat`, `BandMatrix`) with **$O(N \log N)$ FFT circulant embedding matrix-vector multiplication** and **$O(N^2)$ Levinson–Durbin / Trench Toeplitz linear solvers**!
- **Matrix Conditioning, Numerical Rank & Subspace Angles**: 1-norm Hager–Higham condition estimator (`cond_1_est` without full $O(n^3)$ inversion), exact Skeel condition number, principal angles between subspaces $\theta_k(\mathcal{U}, \mathcal{V}) = \arccos(\sigma_k(Q_U^T Q_V))$, and Gershgorin circle eigenvalue bounds.

```vetra
$enum: LinalgMatrixError { DimensionMismatchFault, SingularMatrixFault, NonPositiveDefiniteFault, IllConditionedWarning }

$struct: BandMatrix[T <- float64] {
    u64 n_dim;
    u32 lower_bandwidth_kl;
    u32 upper_bandwidth_ku;
    Mat[T] compact_bands;                   # (kl + ku + 1) x n LAPACK-compatible band storage
}

$struct: ToeplitzCirculantMat[T <- float64] {
    $arr[T] first_col;
    $arr[T] first_row;
    bool is_circulant <- false;

    $mtd: "matvec_fft"($self_ref, &Vec[T] x) -> Vec[T];
    $mtd: "solve_levinson_durbin"($self_ref, &Vec[T] rhs) -> Result[Vec[T], LinalgMatrixError];
}

$struct: MatrixConditionReport {
    float64 norm_1;
    float64 norm_inf;
    float64 norm_frobenius;
    float64 norm_spectral_2;
    float64 cond_2;
    float64 rcond_reciprocal;
    bool is_diagonally_dominant;
    bool is_symmetric_positive_definite;
}

$cls: "StructuredMatrixEngine" {
    $mtd: "vandermonde"(&Vec[float64] nodes_x, u64 degree_cols) -> Mat[float64];
    $mtd: "hilbert_matrix"(u64 n) -> Mat[float64];
    $mtd: "companion_matrix"(&$arr[float64] monic_poly_coeffs) -> Mat[float64];
    $mtd: "gershgorin_disks"(&Mat[float64] A) -> $arr[(cmplx-float64 center, float64 radius)];
    $mtd: "subspace_principal_angles"(&Mat[float64] U_basis, &Mat[float64] V_basis) -> Vec[float64];
    $mtd: "analyze_conditioning"(&Mat[float64] A) -> MatrixConditionReport;
}
```

---

# 6. TILED BLAS-3 / AMX MATRIX KERNEL PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_mat_alloc_uninitialized {
    u64 op_id;
}

$struct: $state_mat_layout_tiled {
    u64 rows_m;
    u64 cols_n;
    u64 inner_k;
    u32 tile_mc;
    u32 tile_nc;
    u32 tile_kc;
}

$struct: $state_mat_blas3_gemm_panel {
    u64 panel_idx;
    float64 achieved_gflops;
}

$struct: $state_mat_strassen_recursive {
    u32 recursion_depth;
    u64 subproblem_dim;
}

$struct: $state_mat_sparse_spmm_accum {
    u64 processed_nnz;
    SparseFormat format;
}

$struct: $state_mat_operation_complete {
    u64 rows_m;
    u64 cols_n;
    float64 frobenius_norm_out;
}

$struct: $state_mat_singular_or_dim_fault {
    LinalgMatrixError error_code;
    u64 lhs_cols;
    u64 rhs_rows;
}

$stmac: MatrixKernelStateMachine {
    $states: {
        $state_mat_alloc_uninitialized,
        $state_mat_layout_tiled,
        $state_mat_blas3_gemm_panel,
        $state_mat_strassen_recursive,
        $state_mat_sparse_spmm_accum,
        $state_mat_operation_complete,
        $state_mat_singular_or_dim_fault
    };
    $initial: $state_mat_alloc_uninitialized;
    $terminal: { $state_mat_operation_complete, $state_mat_singular_or_dim_fault };

    $trans: $state_mat_alloc_uninitialized -> $state_mat_singular_or_dim_fault : "inner_dimensions_incompatible";
    $trans: $state_mat_alloc_uninitialized -> $state_mat_layout_tiled : "pack_morton_z_cache_panels";
    $trans: $state_mat_layout_tiled -> $state_mat_blas3_gemm_panel : "dispatch_avx512_amx_microkernel";
    $trans: $state_mat_layout_tiled -> $state_mat_strassen_recursive : "dispatch_strassen_winograd_7mul";
    $trans: $state_mat_layout_tiled -> $state_mat_sparse_spmm_accum : "dispatch_csr_gustavson_row_accum";
    $trans: $state_mat_blas3_gemm_panel -> $state_mat_operation_complete : "unpack_c_tile_and_finalize";
    $trans: $state_mat_strassen_recursive -> $state_mat_operation_complete : "recombine_quadrant_blocks";
    $trans: $state_mat_sparse_spmm_accum -> $state_mat_operation_complete : "compress_output_csr";
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "execute_tiled_gemm_pipeline"(&Mat[float64] A, &Mat[float64] B) -> Result[Mat[float64], LinalgMatrixError] {
    $if (A.cols != B.rows) {
        $ret Err(LinalgMatrixError::DimensionMismatchFault);
    }
    $pl: (serial, SIME) {
        $stage: "pack_a_b_micro_panels" {
            # Pack MCxKC panel of A into L2 and KCxNC panel of B into L3
        }
        $stage: "fma_register_tile_6x16" {
            # Outer-product AVX-512 / AMX register accumulation
        }
    }
    $ret Ok(A.matmul(B));
}
```
