# LINALG PACKAGE MEMBER: DECOMPOSITIONS, ELIMINATION, EIGENVALUES, SVD & TRANSFORMS ($std::linalg::decompositions, systems)

- **NOTE**: Member #3 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::decompositions`, `$std::linalg::systems`, `$std::linalg::decompositions::krylov`, `$std::linalg::interpolative` (`scipy.linalg.interpolative`), `$std::linalg::sparse_linalg` (complete `scipy.sparse.linalg` & `numpy.linalg` / `scipy.linalg` parity), and `$std::linalg::torch_linalg` (complete batched PyTorch `torch.linalg` decompositions, triangular/general solvers, norms & pseudo-inverses).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. ELIMINATION TYPES & LINEAR SYSTEM SOLVERS (`$std::linalg::systems`)

| Elimination / Solver Method | Algorithm & Pivot Mode | Complexity | Output & Guarantee |
| :--- | :--- | :---: | :--- |
| **Gaussian Elimination (`gaussian_elimination`)** | `NoPivot`, `PartialRowPivot`, `CompleteFullPivot`, `RookPivot` | $O(\frac{2}{3}n^3)$ | Upper Echelon `REF` $U$, multipliers $L$, permutation $P$, exact solve $Ax=b$ |
| **Gauss–Jordan Elimination (`gauss_jordan_rref`)**| Full downward + upward normalized row elimination (`RREF`) | $O(n^3)$ | **Reduced Row Echelon Form**, pivot column indices, exact **Four Fundamental Subspaces** basis ($\text{Col}, \text{Row}, \text{Null}(A), \text{Null}(A^T)$), simultaneous $[A \| I] \to [I \| A^{-1}]$! |
| **Thomas Algorithm (`thomas_tdma`)** | Tridiagonal sweep | **$O(N)$** | Exact linear-time solver for finite-difference/spline tridiagonal systems |
| **Dense Triangular / Cholesky / Least-Squares** | `solve_triangular`, `solve_spd_cholesky`, `lstsq_svd_or_qr` | $O(n^2)$ / $O(\frac{1}{3}n^3)$ | Min-norm solution $\min\|Ax-b\|_2$ for over- & under-determined systems! |
| **Sparse Iterative Solvers (`solve_iterative`)** | `Jacobi`, `GaussSeidel`, `SOR`, **`CG`**, **`PCG`** (`IC`/`ILU`), **`GMRES(m)`**, **`BiCGSTAB`**, **`MINRES`**, **`LSQR` / `LSMR`** | $O(\text{nnz} \cdot k)$ | Matrix-free $Ax$ operator support for $10^7+$ DOF FEM/PDE linear systems |

```vetra
$enum: IterSolverMethod { Jacobi, GaussSeidel, SorRelax, ConjugateGradient, PrecondCG, GmresRestart, BiCGSTAB, MinRes, LsqrLeastSquares }

$struct: RrefResult {
    Mat[float64] rref_matrix;
    $arr[u64] pivot_cols;
    $arr[u64] free_cols;
    u64 rank;
    Mat[float64] nullspace_basis;           # Columns span Null(A)
    Mat[float64] left_nullspace_basis;      # Columns span Null(A^T)
    Mat[float64] col_space_basis;
}

@error_band("E12260..E12279")
$enum: LinAlgErrorKind { LinAlgError, LinAlgWarning, MatrixRankWarning, ArpackNoConvergence, ArpackError }
$struct: SlogdetResult { float64 sign; float64 logabsdet; }
$struct: LuFactorResult { Mat[float64] lu; $arr[i32] piv; }
$struct: CosSinResult { (Mat[float64], Mat[float64]) u; Mat[float64] theta; (Mat[float64], Mat[float64]) vdh; }
$struct: SuperLU {
    u64 nnz; (u64, u64) shape; Mat[float64] L; Mat[float64] U; $arr[i32] perm_r; $arr[i32] perm_c;
    $mtd: "solve"($self_ref, &Vec[float64] rhs, str trans <- "N") -> Vec[float64];
}

$cls: "LinearSystemSolvers" {
    $mtd: "gaussian_elimination"(&Mat[float64] A, &Vec[float64] b, PivotStrategy pivot <- PivotStrategy::PartialRowPivot) -> (Vec[float64] x, Mat[float64] U_echelon, $arr[u64] perm);
    $mtd: "gauss_jordan_rref"(&Mat[float64] A) -> RrefResult;
    $mtd: "gauss_jordan_invert"(&Mat[float64] A) -> Result[Mat[float64], $string];
    $mtd: "thomas_tdma"(&Vec[float64] lower, &Vec[float64] diag, &Vec[float64] upper, &Vec[float64] rhs) -> Vec[float64];
    $mtd: "solve"(&Mat[float64] A, &Mat[float64] B, bool assume_a <- false, bool check_finite <- true) -> Mat[float64]; # Auto-selects Cholesky/LU/QR/SVD
    $mtd: "solve_banded"((u32, u32) l_and_u, &Mat[float64] ab, &Mat[float64] b) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "solveh_banded"(&Mat[float64] ab, &Mat[float64] b, bool lower <- false) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "solve_circulant"(&Vec[float64] c, &Mat[float64] b, float64 singular <- 1e-12) -> Mat[float64];
    $mtd: "solve_triangular"(&Mat[float64] a, &Mat[float64] b, str trans <- "N", bool lower <- false, bool unit_diagonal <- false) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "solve_toeplitz"(&Vec[float64] c_or_cr, &Mat[float64] b) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "lstsq"(&Mat[float64] A, &Mat[float64] B, float64 rcond <- -1.0, float64 ridge_lambda <- 0.0, str lapack_driver <- "gelsd") -> (Mat[float64] X, Vec[float64] residuals, u64 rank, Vec[float64] singular_vals);
    $mtd: "inv"(&Mat[float64] A, bool check_finite <- true) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "det"(&Mat[float64] A) -> float64;
    $mtd: "slogdet"(&Mat[float64] A) -> SlogdetResult;
    $mtd: "solve_iterative"(Fn[Vec[float64](&Vec[float64])] matvec_A, &Vec[float64] b, IterSolverMethod method <- IterSolverMethod::GmresRestart, SolverTolerance tol <- default) -> SolverReport[Vec[float64]];
}
```

---

# 2. MATRIX DECOMPOSITIONS, EIGENVALUES, SVD, MOORE–PENROSE `PINV` & TRANSFORMS (`$std::linalg::decompositions`)

## 1. Orthogonal, Triangular, Spectral & Generalized Decompositions
- **Triangular & Banded**: **`LU`** ($PA = LU$ or $PAQ = LU$), **`Cholesky`** ($A = L L^T$ for SPD), **Modified Pivoted `$LDL^T$`** (Bunch–Kaufman for symmetric indefinite matrices), **`QR` / `LQ` / `RQ` / `QL`** (Householder, Givens, & **Rank-Revealing Column-Pivoted `QR`** $AP = QR$), **Hessenberg** ($Q^T A Q = H$).
- **Schur & Eigenvalue Decompositions**: **Schur & Real-Schur** ($A = Z T Z^T$), **Generalized Schur (`QZ`: $A = Q S Z^H, B = Q T Z^H$)**, **`eig`** (right & left eigenvectors $Av=\lambda v, w^H A = \lambda w^H$), **`eigh`** (real symmetric / complex Hermitian Divide-and-Conquer), **Generalized Eigenproblem $A v = \lambda B v$**, Sparse Large-Scale **`eigs` (Implicitly Restarted Arnoldi / Lanczos)**, and **Jordan Canonical Form (`jordan_canonical_form`)** reporting algebraic vs. geometric multiplicities!
- **Singular Value & Pseudoinverse**: **`SVD`** (Full & Thin $A = U \Sigma V^H$ via Golub–Kahan bidiagonal QR & Jacobi high-accuracy), **Randomized SVD (`rsvd`)** (Halko–Martinsson–Tropp sketch for massive low-rank matrices), **Generalized SVD (`GSVD`)**, **Eckart–Young optimal rank-$k$ truncation**, and **Moore–Penrose Pseudoinverse (`pinv_moore_penrose`)**:
  $$A^+ = V \Sigma^+ U^H \quad\text{satisfying all 4 Penrose axioms } (A A^+ A = A,\ A^+ A A^+ = A^+,\ (AA^+)^H = AA^+,\ (A^+A)^H = A^+A)$$
- **Jacobians, Hessians, Polar & Geometric Transformations**: Exact analytical / dual-number / finite-diff **`jacobian_matrix`**, **`hessian_matrix`**, **Polar Decomposition** ($A = U P$ orthogonal $\times$ SPD), Change-of-Basis ($P^{-1} A P$), and **$SO(2)/SO(3)/SE(2)/SE(3)$ Rigid/Projective Transformation Matrices** (`from_axis_angle_rodrigues`, `from_quaternion`, `from_euler`, `to_homogeneous_4x4`, `compose_transforms`, Lie algebra `so3_hat`/`log_SE3`).

```vetra
$struct: LuResult      { Mat[float64] L; Mat[float64] U; $arr[u64] p; float64 sign_det; }
$struct: QrResult      { Mat[float64] Q; Mat[float64] R; $arr[u64] col_perm; u64 rank; }
$struct: SchurResult   { Mat[float64] Z_orth; Mat[float64] T_quasi_upper; $arr[cmplx-float64] eigenvalues; }
$struct: EigenResult   { $arr[cmplx-float64] values; Mat[cmplx-float64] right_vectors; $opt[Mat[cmplx-float64]] left_vectors; }
$struct: SvdResult     { Mat[float64] U; Vec[float64] S_sigma; Mat[float64] Vt; }
$struct: TransformSE3  { Mat[float64] mat_4x4; Mat[float64] rot_3x3; Arr[float64:3] trans_xyz; }

$cls: "Decompositions" {
    $mtd: "lu"(&Mat[float64] A, bool permute_l <- false) -> LuResult;
    $mtd: "lu_factor"(&Mat[float64] A) -> LuFactorResult;
    $mtd: "lu_solve"(&LuFactorResult lu_piv, &Mat[float64] b, uint8 trans <- 0u) -> Mat[float64];
    $mtd: "cholesky"(&Mat[float64] A_spd, bool lower <- true) -> Mat[float64];
    $mtd: "cholesky_banded"(&Mat[float64] ab, bool lower <- false) -> Mat[float64];
    $mtd: "cho_factor"(&Mat[float64] A_spd, bool lower <- false) -> (Mat[float64] c, bool lower);
    $mtd: "cho_solve"(&Mat[float64] c, bool lower, &Mat[float64] b) -> Mat[float64];
    $mtd: "cho_solve_banded"(&Mat[float64] cb, bool lower, &Mat[float64] b) -> Mat[float64];
    $mtd: "ldlt_bunch_kaufman"(&Mat[float64] A_sym, bool lower <- true, bool hermitian <- true) -> (Mat[float64] L, Mat[float64] D_block, $arr[u64] perm);
    $mtd: "qr"(&Mat[float64] A, bool reduced <- true, bool col_pivoted <- false) -> QrResult;
    $mtd: "qr_multiply"(&Mat[float64] A, &Mat[float64] c, str mode <- "right") -> (Mat[float64] Q_c, Mat[float64] R);
    $mtd: "rq"(&Mat[float64] A, str mode <- "full") -> (Mat[float64] R, Mat[float64] Q);
    $mtd: "lq"(&Mat[float64] A) -> (Mat[float64] L, Mat[float64] Q);
    $mtd: "ql"(&Mat[float64] A) -> (Mat[float64] Q, Mat[float64] L);
    $mtd: "hessenberg"(&Mat[float64] A, bool calc_q <- true) -> (Mat[float64] Q, Mat[float64] H);
    $mtd: "schur"(&Mat[float64] A, bool real_schur <- true) -> SchurResult;
    $mtd: "rsf2csf"(&Mat[float64] T, &Mat[float64] Z) -> (Mat[cmplx-float64] T_c, Mat[cmplx-float64] Z_c);
    $mtd: "cdf2rdf"(&$arr[cmplx-float64] w, &Mat[cmplx-float64] v) -> (Mat[float64] wr, Mat[float64] vr);
    $mtd: "qz_generalized"(&Mat[float64] A, &Mat[float64] B, str output <- "real") -> (Mat[float64] AA, Mat[float64] BB, Mat[float64] Q, Mat[float64] Z);
    $mtd: "ordqz"(&Mat[float64] A, &Mat[float64] B, str sort <- "lhp") -> (Mat[float64] AA, Mat[float64] BB, Vec[cmplx-float64] alpha, Vec[cmplx-float64] beta, Mat[float64] Q, Mat[float64] Z);
    $mtd: "eig"(&Mat[float64] A, bool compute_left <- false) -> EigenResult;
    $mtd: "eigvals"(&Mat[float64] A) -> $arr[cmplx-float64];
    $mtd: "eigh"(&Mat[float64] A_sym) -> (Vec[float64] real_vals, Mat[float64] orth_vecs);
    $mtd: "eigvalsh"(&Mat[float64] A_sym) -> Vec[float64];
    $mtd: "eig_banded"(&Mat[float64] a_band, bool lower <- false, bool eigvals_only <- false) -> (Vec[float64] w, Option[Mat[float64]] v);
    $mtd: "eigh_tridiagonal"(&Vec[float64] d, &Vec[float64] e, bool eigvals_only <- false) -> (Vec[float64] w, Option[Mat[float64]] v);
    $mtd: "eig_generalized"(&Mat[float64] A, &Mat[float64] B) -> EigenResult;
    $mtd: "eigs_sparse"(&SparseMat[float64] A, u32 k_modes, $string which <- "LM") -> EigenResult;
    $mtd: "jordan_canonical_form"(&Mat[float64] A) -> (Mat[cmplx-float64] P, Mat[cmplx-float64] J_blocks);
    $mtd: "svd"(&Mat[float64] A, bool full_matrices <- true) -> SvdResult;
    $mtd: "svdvals"(&Mat[float64] A) -> Vec[float64];
    $mtd: "diagsvd"(&Vec[float64] s, u64 M, u64 N) -> Mat[float64];
    $mtd: "orth"(&Mat[float64] A, Option[float64] rcond <- None) -> Mat[float64];
    $mtd: "null_space"(&Mat[float64] A, Option[float64] rcond <- None) -> Mat[float64];
    $mtd: "rsvd"(&Mat[float64] A, u32 target_rank_k, u32 oversamples <- 10u, u32 power_iters <- 2u) -> SvdResult;
    $mtd: "gsvd"(&Mat[float64] A, &Mat[float64] B) -> (Mat[float64] U, Mat[float64] V, Mat[float64] Q, Vec[float64] alpha, Vec[float64] beta);
    $mtd: "low_rank_eckart_young"(&Mat[float64] A, u32 rank_k) -> Mat[float64];
    $mtd: "pinv_moore_penrose"(&Mat[float64] A, float64 rcond <- 1e-12) -> Mat[float64];
    $mtd: "pinvh"(&Mat[float64] A_herm, Option[float64] rcond <- None) -> Mat[float64];
    $mtd: "polar_decompose"(&Mat[float64] A, str side <- "right") -> (Mat[float64] U_orth, Mat[float64] P_spd);
    $mtd: "cossin"(&Mat[float64] X, Option[u64] p <- None, Option[u64] q <- None, bool separate <- false) -> CosSinResult;
    $mtd: "orthogonal_procrustes"(&Mat[float64] A, &Mat[float64] B) -> (Mat[float64] R, float64 scale);
    $mtd: "subspace_angles"(&Mat[float64] A, &Mat[float64] B) -> Vec[float64];
    $mtd: "clarkson_woodruff_transform"(&Mat[float64] input_matrix, u64 sketch_size) -> Mat[float64];
}

# $std::linalg::interpolative — Complete scipy.linalg.interpolative (Randomized ID/SVD) Parity
$cls: "InterpolativeDecomp" {
    $mtd: "interp_decomp"(&Mat[float64] A, float64 eps_or_k) -> (u64 k, $arr[u64] idx, Mat[float64] proj);
    $mtd: "reconstruct_matrix_from_id"(&Mat[float64] B, &$arr[u64] idx, &Mat[float64] proj) -> Mat[float64];
    $mtd: "reconstruct_interp_matrix"(&$arr[u64] idx, &Mat[float64] proj) -> Mat[float64];
    $mtd: "reconstruct_skel_matrix"(&Mat[float64] A, u64 k, &$arr[u64] idx) -> Mat[float64];
    $mtd: "id_to_svd"(&Mat[float64] B, &$arr[u64] idx, &Mat[float64] proj) -> SvdResult;
    $mtd: "estimate_rank"(&Mat[float64] A, float64 eps <- 1e-6) -> u64;
    $mtd: "estimate_spectral_norm"(&Mat[float64] A, u32 its <- 20u) -> float64;
    $mtd: "estimate_spectral_norm_diff"(&Mat[float64] A, &Mat[float64] B, u32 its <- 20u) -> float64;
}

# $std::linalg::sparse_linalg — Complete scipy.sparse.linalg Parity
$cls: "LinearOperator" {
    $field: (u64, u64) shape; $field: NdDType dtype;
    $mtd: "aslinearoperator"(const &Any A) -> LinearOperator;
    $mtd: "matvec"($self_ref, &Vec[float64] x) -> Vec[float64];
    $mtd: "rmatvec"($self_ref, &Vec[float64] x) -> Vec[float64];
    $mtd: "matmat"($self_ref, &Mat[float64] X) -> Mat[float64];
    $mtd: "adjoint"($self_ref) -> LinearOperator;
}

$cls: "SparseLinalgSolvers" {
    $mtd: "spsolve"(&SparseMat[float64] A, &Mat[float64] b, str permc_spec <- "COLAMD") -> Mat[float64];
    $mtd: "spsolve_triangular"(&SparseMat[float64] A, &Vec[float64] b, bool lower <- true) -> Vec[float64];
    $mtd: "factorized"(&SparseMat[float64] A) -> Fn[Vec[float64](&Vec[float64])];
    $mtd: "splu"(&SparseMat[float64] A, str permc_spec <- "COLAMD") -> Result[SuperLU, LinAlgErrorKind];
    $mtd: "spilu"(&SparseMat[float64] A, float64 drop_tol <- 1e-4, float64 fill_factor <- 10.0) -> Result[SuperLU, LinAlgErrorKind];
    $mtd: "inv"(&SparseMat[float64] A) -> SparseMat[float64];
    $mtd: "expm"(&SparseMat[float64] A) -> SparseMat[float64];
    $mtd: "expm_multiply"(&SparseMat[float64] A, &Mat[float64] B) -> Mat[float64];
    $mtd: "matrix_power"(&SparseMat[float64] A, u64 power) -> SparseMat[float64];
    $mtd: "norm"(&SparseMat[float64] x, str ord <- "fro") -> float64;
    $mtd: "onenormest"(&LinearOperator A, u32 t <- 2u, u32 itmax <- 5u) -> float64;
    # Full Krylov Suite (cg, cgs, bicg, bicgstab, gmres, lgmres, minres, qmr, gcrotmk, tfqmr, lsqr, lsmr)
    $mtd: "cg"(&LinearOperator A, &Vec[float64] b, Option[&Vec[float64]] x0 <- None, float64 rtol <- 1e-5, Option[&LinearOperator] M <- None) -> (Vec[float64] x, i32 info);
    $mtd: "bicg"(&LinearOperator A, &Vec[float64] b, float64 rtol <- 1e-5) -> (Vec[float64] x, i32 info);
    $mtd: "bicgstab"(&LinearOperator A, &Vec[float64] b, float64 rtol <- 1e-5) -> (Vec[float64] x, i32 info);
    $mtd: "cgs"(&LinearOperator A, &Vec[float64] b, float64 rtol <- 1e-5) -> (Vec[float64] x, i32 info);
    $mtd: "gmres"(&LinearOperator A, &Vec[float64] b, u32 restart <- 20u, float64 rtol <- 1e-5) -> (Vec[float64] x, i32 info);
    $mtd: "lgmres"(&LinearOperator A, &Vec[float64] b, float64 rtol <- 1e-5) -> (Vec[float64] x, i32 info);
    $mtd: "minres"(&LinearOperator A, &Vec[float64] b, float64 rtol <- 1e-5) -> (Vec[float64] x, i32 info);
    $mtd: "qmr"(&LinearOperator A, &Vec[float64] b, float64 rtol <- 1e-5) -> (Vec[float64] x, i32 info);
    $mtd: "gcrotmk"(&LinearOperator A, &Vec[float64] b, float64 rtol <- 1e-5) -> (Vec[float64] x, i32 info);
    $mtd: "tfqmr"(&LinearOperator A, &Vec[float64] b, float64 rtol <- 1e-5) -> (Vec[float64] x, i32 info);
    $mtd: "lsqr"(&LinearOperator A, &Vec[float64] b, float64 damp <- 0.0, float64 atol <- 1e-6, float64 btol <- 1e-6) -> (Vec[float64] x, i32 istop, u32 itn);
    $mtd: "lsmr"(&LinearOperator A, &Vec[float64] b, float64 damp <- 0.0) -> (Vec[float64] x, i32 istop, u32 itn);
    # Sparse Eigenvalues & SVD (ARPACK / LOBPCG)
    $mtd: "eigs"(&LinearOperator A, u32 k <- 6u, str which <- "LM", Option[&LinearOperator] M <- None) -> EigenResult;
    $mtd: "eigsh"(&LinearOperator A, u32 k <- 6u, str which <- "LM", Option[&LinearOperator] M <- None) -> (Vec[float64] vals, Mat[float64] vecs);
    $mtd: "svds"(&LinearOperator A, u32 k <- 6u, str which <- "LM", str solver <- "arpack") -> SvdResult;
    $mtd: "lobpcg"(&LinearOperator A, &Mat[float64] X, Option[&LinearOperator] B <- None, Option[&LinearOperator] M <- None, bool largest <- true) -> (Vec[float64] lambda, Mat[float64] v);
}

$cls: "MatrixTransformEngine" {
    $mtd: "jacobian_matrix"(Fn[$arr[float64](&$arr[float64])] f_vec, &$arr[float64] x) -> Mat[float64];
    $mtd: "hessian_matrix"(Fn[float64(&$arr[float64])] f_scalar, &$arr[float64] x) -> Mat[float64];
    $mtd: "change_of_basis"(&Mat[float64] A, &Mat[float64] basis_P) -> Mat[float64]; # P^-1 * A * P
    $mtd: "from_axis_angle_rodrigues"(Arr[float64:3] axis, float64 angle_rad, Arr[float64:3] translation <- [0.0, 0.0, 0.0]) -> TransformSE3;
    $mtd: "compose_transforms"(&$arr[TransformSE3] chain) -> TransformSE3;
    $mtd: "invert_rigid_se3"(&TransformSE3 T) -> TransformSE3;
}

# ==============================================================================
# PYTORCH BATCHED LINEAR ALGEBRA (`torch.linalg` + BLAS/LAPACK TENSOR PARITY)
# ==============================================================================

$struct: LinAlgExResult {
    TorchTensor[float64] result;
    TorchTensor[i32] info; # 0 on success per batch slice; != 0 on LAPACK failure
}

$struct: CholeskyExResult {
    TorchTensor[float64] L;
    TorchTensor[i32] info;
}

$struct: LuFactorExResult {
    TorchTensor[float64] LU;
    TorchTensor[i32] pivots;
    TorchTensor[i32] info;
}

$struct: LdlFactorResult {
    TorchTensor[float64] LD;
    TorchTensor[i32] pivots;
    TorchTensor[i32] info;
}

$cls: "TorchLinAlg" {
    # Matrix Properties, Norms & Vector Products (batched `(..., M, N)` tensors)
    $mtd: "norm"(&TorchTensor[float64] A, Option[float64] ord <- None, Option[$arr[i64]] dim <- None, bool keepdim <- false, Option[TensorDType] dtype <- None) -> TorchTensor[float64];
    $mtd: "vector_norm"(&TorchTensor[float64] x, float64 ord <- 2.0, Option[$arr[i64]] dim <- None, bool keepdim <- false, Option[TensorDType] dtype <- None) -> TorchTensor[float64];
    $mtd: "matrix_norm"(&TorchTensor[float64] A, str ord <- "fro", $arr[i64] dim <- [-2, -1], bool keepdim <- false, Option[TensorDType] dtype <- None) -> TorchTensor[float64];
    $mtd: "cond"(&TorchTensor[float64] A, str p <- "2") -> TorchTensor[float64];
    $mtd: "det"(&TorchTensor[float64] A) -> TorchTensor[float64];
    $mtd: "slogdet"(&TorchTensor[float64] A) -> (TorchTensor[float64], TorchTensor[float64]); # (sign, logabsdet)
    $mtd: "matrix_rank"(&TorchTensor[float64] A, Option[float64] atol <- None, Option[float64] rtol <- None, bool hermitian <- false) -> TorchTensor[i64];
    $mtd: "matrix_power"(&TorchTensor[float64] A, i64 n) -> TorchTensor[float64];
    $mtd: "matrix_exp"(&TorchTensor[float64] A) -> TorchTensor[float64];
    $mtd: "multi_dot"(&$arr[TorchTensor[float64]] tensors) -> TorchTensor[float64];
    $mtd: "vander"(&TorchTensor[float64] x, Option[i64] N <- None) -> TorchTensor[float64];
    $mtd: "diagonal"(&TorchTensor[float64] A, i64 offset <- 0, i64 dim1 <- -2, i64 dim2 <- -1) -> TorchTensor[float64];
    $mtd: "cross"(&TorchTensor[float64] input, &TorchTensor[float64] other, i64 dim <- -1) -> TorchTensor[float64];
    $mtd: "vecdot"(&TorchTensor[float64] x, &TorchTensor[float64] y, i64 dim <- -1) -> TorchTensor[float64];
    $mtd: "matmul"(&TorchTensor[float64] input, &TorchTensor[float64] other) -> TorchTensor[float64];

    # Batched Decompositions (`torch.linalg.*` & legacy `torch.geqrf` / `ormqr`)
    $mtd: "cholesky"(&TorchTensor[float64] A, bool upper <- false) -> TorchTensor[float64];
    $mtd: "cholesky_ex"(&TorchTensor[float64] A, bool upper <- false, bool check_errors <- false) -> CholeskyExResult;
    $mtd: "cholesky_solve"(&TorchTensor[float64] B, &TorchTensor[float64] L, bool upper <- false) -> TorchTensor[float64];
    $mtd: "cholesky_inverse"(&TorchTensor[float64] L, bool upper <- false) -> TorchTensor[float64];
    $mtd: "qr"(&TorchTensor[float64] A, str mode <- "reduced") -> (TorchTensor[float64], TorchTensor[float64]);
    $mtd: "geqrf"(&TorchTensor[float64] input) -> (TorchTensor[float64], TorchTensor[float64]); # (a, tau)
    $mtd: "ormqr"(&TorchTensor[float64] input, &TorchTensor[float64] tau, &TorchTensor[float64] other, bool left <- true, bool transpose <- false) -> TorchTensor[float64];
    $mtd: "householder_product"(&TorchTensor[float64] input, &TorchTensor[float64] tau) -> TorchTensor[float64];
    $mtd: "lu"(&TorchTensor[float64] A, bool pivot <- true) -> (TorchTensor[float64], TorchTensor[float64], TorchTensor[float64]); # (P, L, U)
    $mtd: "lu_factor"(&TorchTensor[float64] A, bool pivot <- true) -> (TorchTensor[float64], TorchTensor[i32]); # (LU, pivots)
    $mtd: "lu_factor_ex"(&TorchTensor[float64] A, bool pivot <- true, bool check_errors <- false) -> LuFactorExResult;
    $mtd: "lu_solve"(&TorchTensor[float64] LU, &TorchTensor[i32] pivots, &TorchTensor[float64] B, bool left <- true, bool adjoint <- false) -> TorchTensor[float64];
    $mtd: "ldl_factor"(&TorchTensor[float64] A, bool hermitian <- false) -> (TorchTensor[float64], TorchTensor[i32]);
    $mtd: "ldl_factor_ex"(&TorchTensor[float64] A, bool hermitian <- false, bool check_errors <- false) -> LdlFactorResult;
    $mtd: "ldl_solve"(&TorchTensor[float64] LD, &TorchTensor[i32] pivots, &TorchTensor[float64] B, bool hermitian <- false) -> TorchTensor[float64];
    $mtd: "eig"(&TorchTensor[float64] A) -> (TorchTensor[complex128], TorchTensor[complex128]); # (eigenvalues, eigenvectors)
    $mtd: "eigvals"(&TorchTensor[float64] A) -> TorchTensor[complex128];
    $mtd: "eigh"(&TorchTensor[float64] A, str UPLO <- "L") -> (TorchTensor[float64], TorchTensor[float64]);
    $mtd: "eigvalsh"(&TorchTensor[float64] A, str UPLO <- "L") -> TorchTensor[float64];
    $mtd: "svd"(&TorchTensor[float64] A, bool full_matrices <- true, Option[str] driver <- None) -> (TorchTensor[float64], TorchTensor[float64], TorchTensor[float64]); # (U, S, Vh)
    $mtd: "svdvals"(&TorchTensor[float64] A, Option[str] driver <- None) -> TorchTensor[float64];

    # Batched Solvers & Generalized Inverses
    $mtd: "solve"(&TorchTensor[float64] A, &TorchTensor[float64] B, bool left <- true) -> TorchTensor[float64];
    $mtd: "solve_ex"(&TorchTensor[float64] A, &TorchTensor[float64] B, bool left <- true, bool check_errors <- false) -> LinAlgExResult;
    $mtd: "solve_triangular"(&TorchTensor[float64] A, &TorchTensor[float64] B, bool upper, bool left <- true, bool unitriangular <- false) -> TorchTensor[float64];
    $mtd: "triangular_solve"(&TorchTensor[float64] b, &TorchTensor[float64] A, bool upper <- true, bool transpose <- false, bool unitriangular <- false) -> (TorchTensor[float64], TorchTensor[float64]);
    $mtd: "lstsq"(&TorchTensor[float64] A, &TorchTensor[float64] B, Option[float64] rcond <- None, Option[str] driver <- None) -> (TorchTensor[float64], TorchTensor[float64], TorchTensor[i64], TorchTensor[float64]);
    $mtd: "tensorsolve"(&TorchTensor[float64] A, &TorchTensor[float64] B, Option[$arr[i64]] dims <- None) -> TorchTensor[float64];
    $mtd: "inv"(&TorchTensor[float64] A) -> TorchTensor[float64];
    $mtd: "inv_ex"(&TorchTensor[float64] A, bool check_errors <- false) -> LinAlgExResult;
    $mtd: "pinv"(&TorchTensor[float64] A, Option[float64] atol <- None, Option[float64] rtol <- None, bool hermitian <- false) -> TorchTensor[float64];
    $mtd: "tensorinv"(&TorchTensor[float64] A, i64 ind <- 2) -> TorchTensor[float64];
}

# ==============================================================================
# RANDOMIZED SVD, NMF & REGULARIZATION PATH SOLVERS (BACKING $std::ml / $std::sklearn)
# ==============================================================================

$cls: "RandomizedSvdEngine" {
    # Halko-Martinsson-Tropp randomized SVD & sparse truncated SVD
    $mtd: "randomized_svd"(&Mat[float64] M, usize n_components, usize n_oversamples <- 10u, u32 n_iter <- 5u, str power_iter_normalizer <- "auto", Option[u64] random_state <- None) -> (Mat[float64] U, $arr[float64] Sigma, Mat[float64] Vt);
    $mtd: "truncated_svd_sparse"(&SparseMat[float64] M, usize n_components, u32 n_iter <- 5u) -> (Mat[float64] U, $arr[float64] Sigma, Mat[float64] Vt);
}

$cls: "NonNegativeMatrixSolvers" {
    $mtd: "nmf_multiplicative_update"(&Mat[float64] X, &Mat[float64] W_init, &Mat[float64] H_init, str beta_loss <- "frobenius", u32 max_iter <- 200u, float64 tol <- 1e-4) -> (Mat[float64] W, Mat[float64] H, float64 err, u32 n_iter);
    $mtd: "nmf_coordinate_descent"(&Mat[float64] X, &Mat[float64] W_init, &Mat[float64] H_init, float64 alpha_W <- 0.0, float64 l1_ratio <- 0.0, u32 max_iter <- 200u) -> (Mat[float64] W, Mat[float64] H, u32 n_iter);
    $mtd: "nndsvd_init"(&Mat[float64] X, usize n_components, bool zero_variant_a <- false) -> (Mat[float64] W, Mat[float64] H);
}

$cls: "LinearPathSolvers" {
    $mtd: "lars_path"(&Mat[float64] X, &$arr[float64] y, str method <- "lar", Option[u32] max_iter <- None, bool positive <- false) -> ($arr[float64] alphas, $arr[usize] active, Mat[float64] coefs);
    $mtd: "lasso_path"(&Mat[float64] X, &$arr[float64] y, &$arr[float64] alphas, float64 eps <- 1e-3, u32 max_iter <- 1000u, bool positive <- false) -> ($arr[float64] alphas_out, Mat[float64] coefs, $arr[float64] dual_gaps);
    $mtd: "enet_path"(&Mat[float64] X, &$arr[float64] y, float64 l1_ratio <- 0.5, &$arr[float64] alphas <- [], u32 max_iter <- 1000u) -> ($arr[float64] alphas_out, Mat[float64] coefs, $arr[float64] dual_gaps);
    $mtd: "orthogonal_mp"(&Mat[float64] X, &$arr[float64] y, Option[usize] n_nonzero_coefs <- None, Option[float64] tol <- None) -> $arr[float64];
}

$export: {
    IterSolverMethod, RrefResult, LinearSystemSolvers, LuResult, LuFactorResult, SlogdetResult, CosSinResult,
    QrResult, SchurResult, EigenResult, SvdResult, LinAlgErrorKind, SuperLU,
    TransformSE3, Decompositions, MatrixTransformEngine, InterpolativeDecomp, LinearOperator, SparseLinalgSolvers,
    LinAlgExResult, CholeskyExResult, LuFactorExResult, LdlFactorResult, TorchLinAlg,
    RandomizedSvdEngine, NonNegativeMatrixSolvers, LinearPathSolvers,
    PreconditionerType, PreconditionerSpec, SylvesterLyapunovSolver, RandomizedSketchEngine, DecompositionError,
    $state_decomp_matrix_unfactored, $state_decomp_pivoting_panel, $state_decomp_householder_reduction, $state_decomp_francis_qr_bulge,
    $state_decomp_iterative_krylov, $state_decomp_backsubst_solved, $state_decomp_rank_deficient_fault, MatrixDecompositionStateMachine,
    solve_preconditioned_krylov_pipeline
};
```

---

# 3. PRECONDITIONERS (`ILU`, `AMG`), SYLVESTER / LYAPUNOV MATRIX EQUATIONS & RANDOMIZED SKETCHING (`$std::linalg::decompositions::krylov`)

## 1. Incomplete Factorization / Algebraic Multigrid Preconditioners & Matrix Equations
- **Preconditioners for Sparse Krylov Solvers (`PreconditionerSpec`)**: Jacobi Diagonal, Symmetric Gauss–Seidel (`SGS`), **Incomplete Cholesky `IC(0)` / `ICT(drop_tol)`**, **Incomplete LU `ILU(0)` / `ILUT(p, \tau)`**, and **Smoothed Aggregation Algebraic Multigrid (`AMG`)** V-cycle and W-cycle hierarchy!
- **Sylvester, Continuous/Discrete Lyapunov & CARE/DARE Matrix Equations (`SylvesterLyapunovSolver`)**:
  - **Sylvester Equation**: $A X + X B = C$ solved via Bartels–Stewart Real-Schur reduction in $O(m^3 + n^3)$.
  - **Continuous Lyapunov**: $A X + X A^T + Q = 0$ and **Discrete Stein/Lyapunov**: $A X A^T - X + Q = 0$.
  - **Generalized Sylvester**: $A X B^T + C X D^T = E$ via Generalized Schur (`QZ`).

```vetra
$enum: PreconditionerType { NoneIdentity, JacobiDiagonal, SymmetricSgs, IncompleteCholesky, IlutThreshold, AlgebraicMultigridV }
@error_band("E12240..E12259")
$enum: DecompositionError { ZeroPivotEncountered, QrFrancisNoConvergence, NotSymmetricPositiveDefinite, SylvesterCommonEigenvalueSingular }

$struct: PreconditionerSpec {
    PreconditionerType kind <- PreconditionerType::IlutThreshold;
    float64 drop_tolerance <- 1e-4;
    u32 fill_factor_p <- 15u;
    float64 sor_omega <- 1.25;
}

$cls: "SylvesterLyapunovSolver" {
    $mtd: "solve_sylvester"(&Mat[float64] A, &Mat[float64] B, &Mat[float64] C) -> Result[Mat[float64], DecompositionError];
    $mtd: "solve_lyapunov_continuous"(&Mat[float64] A, &Mat[float64] Q) -> Result[Mat[float64], DecompositionError];
    $mtd: "solve_lyapunov_discrete"(&Mat[float64] A, &Mat[float64] Q, str method <- "direct") -> Result[Mat[float64], DecompositionError];
    $mtd: "solve_continuous_are"(&Mat[float64] a, &Mat[float64] b, &Mat[float64] q, &Mat[float64] r, Option[&Mat[float64]] e <- None, Option[&Mat[float64]] s <- None) -> Result[Mat[float64], DecompositionError]; # CARE
    $mtd: "solve_discrete_are"(&Mat[float64] a, &Mat[float64] b, &Mat[float64] q, &Mat[float64] r, Option[&Mat[float64]] e <- None, Option[&Mat[float64]] s <- None) -> Result[Mat[float64], DecompositionError];   # DARE
    $mtd: "cholesky_rank1_update"(&Mat[float64] L_lower, &Vec[float64] v_update, bool downdate <- false) -> Result[Mat[float64], DecompositionError];
    $mtd: "qr_update"(&Mat[float64] Q, &Mat[float64] R, &Vec[float64] u, &Vec[float64] v) -> (Mat[float64] Q_new, Mat[float64] R_new);
    $mtd: "qr_insert"(&Mat[float64] Q, &Mat[float64] R, &Mat[float64] u, u64 k, str which <- "row") -> (Mat[float64] Q_new, Mat[float64] R_new);
    $mtd: "qr_delete"(&Mat[float64] Q, &Mat[float64] R, u64 k, u64 p <- 1u, str which <- "row") -> (Mat[float64] Q_new, Mat[float64] R_new);
    $mtd: "qr_insert_delete_col"(&Mat[float64] Q, &Mat[float64] R, u64 col_idx, &$opt[Vec[float64]] new_col) -> (Mat[float64] Q_new, Mat[float64] R_new);
}
```

---

# 4. HOUSEHOLDER / FRANCIS-QR DECOMPOSITION PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_decomp_matrix_unfactored {
    u64 rows_m;
    u64 cols_n;
}

$struct: $state_decomp_pivoting_panel {
    u64 panel_col_k;
    float64 pivot_growth_factor;
}

$struct: $state_decomp_householder_reduction {
    u64 reflector_index;
    float64 subdiagonal_norm;
}

$struct: $state_decomp_francis_qr_bulge {
    u32 sweep_iter;
    u64 deflated_eigenvalues;
}

$struct: $state_decomp_iterative_krylov {
    u32 krylov_subspace_dim;
    float64 rel_residual_norm;
}

$struct: $state_decomp_backsubst_solved {
    float64 backward_error_norm;
    float64 condition_estimate;
}

$struct: $state_decomp_rank_deficient_fault {
    DecompositionError error_code;
    u64 failed_index;
}

$stmac: MatrixDecompositionStateMachine {
    $states: {
        $state_decomp_matrix_unfactored,
        $state_decomp_pivoting_panel,
        $state_decomp_householder_reduction,
        $state_decomp_francis_qr_bulge,
        $state_decomp_iterative_krylov,
        $state_decomp_backsubst_solved,
        $state_decomp_rank_deficient_fault
    };
    $initial: $state_decomp_matrix_unfactored;
    $terminal: { $state_decomp_backsubst_solved, $state_decomp_rank_deficient_fault };

    $trans: $state_decomp_matrix_unfactored -> $state_decomp_pivoting_panel : "begin_blocked_lu_or_rrqr";
    $trans: $state_decomp_pivoting_panel -> $state_decomp_rank_deficient_fault : "zero_pivot_or_non_spd";
    $trans: $state_decomp_pivoting_panel -> $state_decomp_backsubst_solved : "triangular_solve_and_iterative_refinement";
    $trans: $state_decomp_matrix_unfactored -> $state_decomp_householder_reduction : "reduce_to_hessenberg_or_bidiagonal";
    $trans: $state_decomp_householder_reduction -> $state_decomp_francis_qr_bulge : "chase_implicit_double_shift_bulge";
    $trans: $state_decomp_francis_qr_bulge -> $state_decomp_backsubst_solved : "schur_or_svd_deflation_complete";
    $trans: $state_decomp_matrix_unfactored -> $state_decomp_iterative_krylov : "launch_preconditioned_gmres_or_pcg";
    $trans: $state_decomp_iterative_krylov -> $state_decomp_backsubst_solved : "krylov_residual_converged";
}

$@Hod: "vmem_tier"($tier2_ram)
$fn: "solve_preconditioned_krylov_pipeline"(&Mat[float64] A, &Vec[float64] b) -> Result[Vec[float64], DecompositionError] {
    $pl: (serial, SIME) {
        $stage: "build_ilut_preconditioner" {
            # Threshold incomplete LU factorization M = L_tilde * U_tilde
        }
        $stage: "arnoldi_krylov_projection" {
            # Modified Gram-Schmidt Arnoldi orthogonalization + Givens plane rotations
        }
    }
    Mat[float64] B_mat <- Mat::from_vec_col(b);
    Mat[float64] X_sol <- LinearSystemSolvers::solve(A, &B_mat);
    $ret Ok(X_sol.col(0u));
}
```

---

# 5. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    LinearSystemSolvers, Decompositions, SylvesterLyapunovSolver, RrefResult, SvdResult
} $from "$std::linalg::decompositions";

$fn: "entry_decompositions_demo"() -> i32 {
    Mat[float64] A <- Mat::from_rows([[4.0, 1.0, -1.0], [1.0, 3.0, 0.0], [-1.0, 0.0, 2.0]]);
    # 1. Exact Gauss-Jordan RREF & Four Fundamental Subspaces
    RrefResult rref <- LinearSystemSolvers::gauss_jordan_rref(&A);

    # 2. Full SVD & Moore-Penrose Pseudoinverse
    SvdResult svd <- Decompositions::svd(&A, true);
    Mat[float64] A_pinv <- Decompositions::pinv_moore_penrose(&A, 1e-12);
    $ret 0;
}
```

---

# 6. COMPLETE API REFERENCE ADDENDUM — SKETCHING, PIVOT STRATEGY, EDGE CASES & BENCHMARKS

## 1. Missing Enum & Class (`PivotStrategy`, `RandomizedSketchEngine`)

```vetra
$enum: PivotStrategy { NoPivot, PartialRowPivot, CompleteFullPivot, RookPivot }

$cls: "RandomizedSketchEngine" {
    $mtd: "gaussian_sketch"(&Mat[float64] A, u64 sketch_dim, Option[u64] seed <- None) -> Mat[float64];
    $mtd: "srht_sketch"(&Mat[float64] A, u64 sketch_dim, Option[u64] seed <- None) -> Mat[float64]; # Subsampled Randomized Hadamard Transform O(mn log m)
    $mtd: "count_sketch"(&Mat[float64] A, u64 sketch_dim, Option[u64] seed <- None) -> Mat[float64];
}
```

## 2. Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / Error | Notes |
| :--- | :--- | :--- |
| `cholesky(A)` on indefinite / non-SPD matrix | `DecompositionError::NotSymmetricPositiveDefinite` | Use `ldlt_bunch_kaufman` for symmetric indefinite matrices |
| `solve_sylvester(A, B, C)` with common eigenvalue `lambda_i(A) + lambda_j(B) == 0` | `Err(DecompositionError::SylvesterCommonEigenvalueSingular)` | Detected in Bartels–Stewart triangular back-substitution |
| `cholesky_rank1_update(..., downdate: true)` breaks SPD | `Err(DecompositionError::NotSymmetricPositiveDefinite)` | Hyperbolic Householder / Linpack `dchdd` guard |
| `TorchLinAlg::cholesky_ex` / `lu_factor_ex` (`check_errors: false`) | Returns `info[b] > 0` for singular batch slice `b` | Zero host-device sync overhead on GPU (`$tier1_vram`) |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `LinAlgErrorKind` -> `@error_band("E12260..E12279")`; `DecompositionError` -> `@error_band("E12240..E12259")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `Decompositions`, `LinearSystemSolvers`, `SparseLinalgSolvers`, and `TorchLinAlg` are stateless & `$sync`-safe; outputs (`LuResult`, `SvdResult`, `SuperLU`) own their `$vmem` buffers.

```vetra
$test: "linalg_decompositions_cholesky_svd_smoke" {
    $var: Mat[float64] A <- Mat::from_rows([[4.0, 2.0], [2.0, 3.0]]);
    $var: Mat[float64] L <- Decompositions::cholesky(&A, true);
    $var: Mat[float64] recon <- L.matmul(&L.transpose());
    assert_true((recon.sub(&A)).cond_report().norm_frobenius < 1e-12);

    $var: Vec[float64] x <- LinearSystemSolvers::thomas_tdma(
        &Vec::from([-1.0, -1.0]), &Vec::from([2.0, 2.0, 2.0]), &Vec::from([-1.0, -1.0]), &Vec::from([1.0, 0.0, 1.0])
    );
    assert_true(abs(x[0] - 1.0) < 1e-12 && abs(x[1] - 1.0) < 1e-12 && abs(x[2] - 1.0) < 1e-12);
}
```

