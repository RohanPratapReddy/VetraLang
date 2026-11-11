# LINALG PACKAGE MEMBER: DECOMPOSITIONS, ELIMINATION, EIGENVALUES, SVD & TRANSFORMS ($std::linalg::decompositions, systems)

- **NOTE**: Member #3 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::decompositions` and `$std::linalg::systems`.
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

$cls: "LinearSystemSolvers" {
    $mtd: "gaussian_elimination"(&Mat[float64] A, &Vec[float64] b, PivotStrategy pivot <- PivotStrategy::PartialRowPivot) -> (Vec[float64] x, Mat[float64] U_echelon, $arr[u64] perm);
    $mtd: "gauss_jordan_rref"(&Mat[float64] A) -> RrefResult;
    $mtd: "gauss_jordan_invert"(&Mat[float64] A) -> Result[Mat[float64], $string];
    $mtd: "thomas_tdma"(&Vec[float64] lower, &Vec[float64] diag, &Vec[float64] upper, &Vec[float64] rhs) -> Vec[float64];
    $mtd: "solve"(&Mat[float64] A, &Mat[float64] B) -> Mat[float64]; # Auto-selects Cholesky/LU/QR/SVD
    $mtd: "lstsq"(&Mat[float64] A, &Mat[float64] B, float64 rcond <- -1.0, float64 ridge_lambda <- 0.0) -> (Mat[float64] X, Vec[float64] residuals, u64 rank, Vec[float64] singular_vals);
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
    $mtd: "lu"(&Mat[float64] A) -> LuResult;
    $mtd: "cholesky"(&Mat[float64] A_spd, bool lower <- true) -> Mat[float64];
    $mtd: "ldlt_bunch_kaufman"(&Mat[float64] A_sym) -> (Mat[float64] L, Mat[float64] D_block, $arr[u64] perm);
    $mtd: "qr"(&Mat[float64] A, bool reduced <- true, bool col_pivoted <- false) -> QrResult;
    $mtd: "hessenberg"(&Mat[float64] A) -> (Mat[float64] Q, Mat[float64] H);
    $mtd: "schur"(&Mat[float64] A, bool real_schur <- true) -> SchurResult;
    $mtd: "qz_generalized"(&Mat[float64] A, &Mat[float64] B) -> (Mat[float64] AA, Mat[float64] BB, Mat[float64] Q, Mat[float64] Z);
    $mtd: "eig"(&Mat[float64] A, bool compute_left <- false) -> EigenResult;
    $mtd: "eigh"(&Mat[float64] A_sym) -> (Vec[float64] real_vals, Mat[float64] orth_vecs);
    $mtd: "eig_generalized"(&Mat[float64] A, &Mat[float64] B) -> EigenResult;
    $mtd: "eigs_sparse"(&SparseMat[float64] A, u32 k_modes, $string which <- "LM") -> EigenResult;
    $mtd: "jordan_canonical_form"(&Mat[float64] A) -> (Mat[cmplx-float64] P, Mat[cmplx-float64] J_blocks);
    $mtd: "svd"(&Mat[float64] A, bool full_matrices <- true) -> SvdResult;
    $mtd: "rsvd"(&Mat[float64] A, u32 target_rank_k, u32 oversamples <- 10u, u32 power_iters <- 2u) -> SvdResult;
    $mtd: "gsvd"(&Mat[float64] A, &Mat[float64] B) -> (Mat[float64] U, Mat[float64] V, Mat[float64] Q, Vec[float64] alpha, Vec[float64] beta);
    $mtd: "low_rank_eckart_young"(&Mat[float64] A, u32 rank_k) -> Mat[float64];
    $mtd: "pinv_moore_penrose"(&Mat[float64] A, float64 rcond <- 1e-12) -> Mat[float64];
    $mtd: "polar_decompose"(&Mat[float64] A) -> (Mat[float64] U_orth, Mat[float64] P_spd);
}

$cls: "MatrixTransformEngine" {
    $mtd: "jacobian_matrix"(Fn[$arr[float64](&$arr[float64])] f_vec, &$arr[float64] x) -> Mat[float64];
    $mtd: "hessian_matrix"(Fn[float64(&$arr[float64])] f_scalar, &$arr[float64] x) -> Mat[float64];
    $mtd: "change_of_basis"(&Mat[float64] A, &Mat[float64] basis_P) -> Mat[float64]; # P^-1 * A * P
    $mtd: "from_axis_angle_rodrigues"(Arr[float64:3] axis, float64 angle_rad, Arr[float64:3] translation <- [0.0, 0.0, 0.0]) -> TransformSE3;
    $mtd: "compose_transforms"(&$arr[TransformSE3] chain) -> TransformSE3;
    $mtd: "invert_rigid_se3"(&TransformSE3 T) -> TransformSE3;
}

$export: {
    IterSolverMethod, RrefResult, LinearSystemSolvers,
    LuResult, QrResult, SchurResult, EigenResult, SvdResult, TransformSE3,
    Decompositions, MatrixTransformEngine
};
```

