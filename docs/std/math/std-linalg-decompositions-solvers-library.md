# LINALG PACKAGE MEMBER: DECOMPOSITIONS, ELIMINATION, EIGENVALUES, SVD & TRANSFORMS ($std::linalg::decompositions, systems)

- **NOTE**: Member #3 of the **`std-linalg`** Standard Library Package ([`std-matrix-tensor-library.md`](std-matrix-tensor-library.md), `$default` scope). Defines `$std::linalg::decompositions`, `$std::linalg::systems`, `$std::linalg::decompositions::krylov`, `$std::linalg::interpolative` (`scipy.linalg.interpolative`), `$std::linalg::sparse_linalg` (complete `scipy.sparse.linalg` & `numpy.linalg` / `scipy.linalg` parity), and `$std::linalg::torch_linalg` (complete batched PyTorch `torch.linalg` decompositions, triangular/general solvers, norms & pseudo-inverses).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution classes)**: every factorization, solve and spectral routine is **pure compute on caller-owned buffers**: class `COMPUTE` (neither `ASYNC` nor `SYNC-GATE`) when called as written. Every method `m` of `Decompositions`, `LinearSystemSolvers`, `SparseLinalgSolvers`, `SylvesterLyapunovSolver` and `TorchLinAlg` has a derived twin `m_async(.., &CancelToken cancel) -> $handle[Result[R, E]]` that runs the same kernel on the `$worker_pool`/GPU stream and completes through `$intr_cycle` (checked cooperatively once per panel / Krylov iteration); the runtime routes a synchronous call whose estimated flop count exceeds `SolverTolerance`-independent `blocking_flop_budget` (default `2^27` flops, about 5 ms) to `Err(ERR_LINALG_WOULD_BLOCK)` instead of blocking a routine. There is **no** `SYNC-GATE` in this document; the only gate touched indirectly is the page-table commit when a result buffer is first mapped (owned by `$vmem`).
- **NOTE (shared types)**: `Mat[T]`, `Vec[T]`, `SparseMat[T]`, `PivotStrategy`, `StorageLayout`, `SparseFormat` are defined in the package umbrella [`std-matrix-tensor-library.md`](std-matrix-tensor-library.md) and the sibling [`std-linalg-vectors-matrices-library.md`](std-linalg-vectors-matrices-library.md); `SolverReport`/`SolverTolerance`/`CancelToken` in [`std-advanced-math-library.md`](std-advanced-math-library.md). They are used, never redefined, here.

## Contents
| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Elimination types and linear-system solvers (1.1 table, 1.2 solver selection, conditioning, refinement) | 5 | End-to-end worked example |
| 2 | Decompositions, eigenvalues, SVD, `pinv` (2.1 API, 2.2 LAPACK driver map, 2.3 complexity and algorithms, 2.4 matrix functions & conditioning tools, 2.5 sparse/Krylov options) | 6 | Addendum: sketching, edge cases, tests, benchmarks |
| 3 | Preconditioners, Sylvester/Lyapunov/Riccati equations | 7 | Error model and execution classes |
| 4 | Householder/Francis-QR pipeline, `$stmac` | 8 | Migration table, gaps |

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
$enum: LinAlgErrorKind : u16 {
    ERR_LINALG_GENERIC               = 12260,   # legacy LinAlgError: any LAPACK info != 0 without a more specific code
    ERR_LINALG_WARNING_PROMOTED      = 12261,   # legacy LinAlgWarning: ill-conditioned (rcond < eps) result under FailurePolicy::Strict
    ERR_LINALG_MATRIX_RANK           = 12262,   # legacy MatrixRankWarning: singular sparse system (spsolve / splu)
    ERR_ARPACK_NO_CONVERGENCE        = 12263,   # legacy ArpackNoConvergence: eigs/eigsh/svds hit maxiter; partial pairs are in the error payload
    ERR_ARPACK_ERROR                 = 12264,   # legacy ArpackError: invalid ARPACK parameter (ncv <= k, k >= n, bad which/mode)
    ERR_LINALG_SINGULAR_MATRIX       = 12265,   # exact zero pivot / rcond == 0
    ERR_LINALG_NOT_SQUARE            = 12266,
    ERR_LINALG_DIMENSION_MISMATCH    = 12267,   # incompatible shapes in solve/lstsq/matvec
    ERR_LINALG_NON_FINITE_INPUT      = 12268,   # NaN/inf with check_finite = true
    ERR_LINALG_INVALID_ARGUMENT      = 12269,   # bad `trans`/`which`/`lapack_driver`/band widths
    ERR_LINALG_KRYLOV_BREAKDOWN      = 12270,   # CG/BiCG/QMR breakdown (division by ~0), GMRES lucky breakdown reported as success instead
    ERR_LINALG_NOT_CONVERGED         = 12271,   # iterative solver exhausted maxiter (info > 0 in SciPy)
    ERR_LINALG_OPERATOR_NOT_SYMMETRIC = 12272,  # CG/MINRES/eigsh operator failed the symmetry probe x^T A y == y^T A x
    ERR_LINALG_STRUCTURALLY_SINGULAR = 12273,   # zero structural diagonal / empty row or column in a sparse matrix
    ERR_LINALG_BATCH_INFO_NONZERO    = 12274,   # TorchLinAlg non-_ex call with info[b] != 0 for some batch slice b
    ERR_LINALG_UNSUPPORTED_DTYPE     = 12275,   # dtype not supported by the chosen driver (e.g. cmplx in a real-only routine)
    ERR_LINALG_WOULD_BLOCK           = 12276,   # synchronous call above blocking_flop_budget; use the _async twin
    ERR_LINALG_CANCELLED             = 12277    # CancelToken fired in an _async twin
}

# Non-error diagnostics returned with results (SciPy LinAlgWarning / MatrixRankWarning as data)
$struct: LinAlgDiagnostics {
    float64 rcond_estimate;                # 1 / (||A||_1 ||A^-1||_1) via the Hager-Higham estimator
    bool ill_conditioned;                  # rcond < eps
    bool rank_deficient;
    bool refinement_applied;
    u32  refinement_steps;
    float64 backward_error;                # ||r|| / (||A|| ||x|| + ||b||)
}
$struct: SlogdetResult { float64 sign; float64 logabsdet; }
$struct: LuFactorResult { Mat[float64] lu; $arr[i32] piv; }
$struct: CosSinResult { (Mat[float64], Mat[float64]) u; Mat[float64] theta; (Mat[float64], Mat[float64]) vdh; }
$struct: SuperLU {
    u64 nnz; (u64, u64) shape; Mat[float64] L; Mat[float64] U; $arr[i32] perm_r; $arr[i32] perm_c;
    $mtd: "solve"(&Vec[float64] rhs, str trans <- "N") -> Vec[float64];
}

$cls: "LinearSystemSolvers" {
    $mtd: "gaussian_elimination"(&Mat[float64] A, &Vec[float64] b, PivotStrategy pivot <- PivotStrategy::PartialRowPivot) -> Result[(Vec[float64] x, Mat[float64] U_echelon, $arr[u64] perm), LinAlgErrorKind];
    $mtd: "gauss_jordan_rref"(&Mat[float64] A) -> RrefResult;
    $mtd: "gauss_jordan_invert"(&Mat[float64] A) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "thomas_tdma"(&Vec[float64] lower, &Vec[float64] diag, &Vec[float64] upper, &Vec[float64] rhs) -> Result[Vec[float64], LinAlgErrorKind];
    $mtd: "solve"(&Mat[float64] A, &Mat[float64] B, AssumeA assume_a <- AssumeA::Gen, bool check_finite <- true) -> Result[Mat[float64], LinAlgErrorKind]; # AssumeA::Auto probes structure (Section 1.2)
    $mtd: "solve_banded"((u32, u32) l_and_u, &Mat[float64] ab, &Mat[float64] b) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "solveh_banded"(&Mat[float64] ab, &Mat[float64] b, bool lower <- false) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "solve_circulant"(&Vec[float64] c, &Mat[float64] b, float64 singular <- 1e-12) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "solve_triangular"(&Mat[float64] a, &Mat[float64] b, str trans <- "N", bool lower <- false, bool unit_diagonal <- false) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "solve_toeplitz"(&Vec[float64] c_or_cr, &Mat[float64] b) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "lstsq"(&Mat[float64] A, &Mat[float64] B, float64 rcond <- -1.0, float64 ridge_lambda <- 0.0, str lapack_driver <- "gelsd") -> Result[(Mat[float64] X, Vec[float64] residuals, u64 rank, Vec[float64] singular_vals), LinAlgErrorKind];
    $mtd: "inv"(&Mat[float64] A, bool check_finite <- true) -> Result[Mat[float64], LinAlgErrorKind];
    $mtd: "det"(&Mat[float64] A) -> float64;
    $mtd: "slogdet"(&Mat[float64] A) -> SlogdetResult;
    $mtd: "solve_iterative"(Fn[Vec[float64](&Vec[float64])] matvec_A, &Vec[float64] b, IterSolverMethod method <- IterSolverMethod::GmresRestart, SolverTolerance tol <- default) -> SolverReport[Vec[float64]];
}
```

## 1.2 Solver Selection, Conditioning, Error Bounds and Iterative Refinement

`solve(A, B, assume_a)` follows `scipy.linalg.solve`: the structure hint selects the LAPACK-style driver; `AssumeA::Auto` runs an `O(n^2)` structure probe (triangular, banded, symmetric/Hermitian, positive-diagonal attempt at Cholesky) and falls back to general LU.

| `AssumeA` | Driver / factorization | Flops (`n x n`, one RHS) | Fails with |
| :--- | :--- | :---: | :--- |
| `Gen` | LU with partial pivoting (`getrf`+`getrs`), then `gecon` rcond | `2/3 n^3 + 2 n^2` | `ERR_LINALG_SINGULAR_MATRIX` |
| `Sym` / `Her` | Bunch-Kaufman `LDL^T` / `LDL^H` (`sytrf`/`hetrf`) | `1/3 n^3` | singular |
| `Pos` | Cholesky (`potrf`+`potrs`) | `1/3 n^3` | `ERR_DECOMP_NOT_SPD` |
| `Tri` (upper/lower) | back/forward substitution (`trtrs`) | `n^2` | zero diagonal |
| `Diag` | elementwise divide | `n` | zero entry |
| `Banded(l, u)` | banded LU (`gbtrf`) / banded Cholesky (`pbtrf`) | `2 n l u` approx. | singular |
| `Tridiag` | Thomas (`gtsv`; `ptsv` when SPD) | `8 n` / `7 n` | zero pivot (Thomas has no pivoting: diagonally dominant or SPD only) |
| `Auto` | structure probe then one of the above | | |

**Error theory the implementations must honour.**
- Backward stability: LU with partial pivoting computes `x^` with `(A + dA) x^ = b`, `||dA||_inf <= c n^3 rho u ||A||_inf`, where `u = 2^-53 = 1.11e-16` and `rho` is the growth factor. `rho <= 2^(n-1)` worst case (Wilkinson's matrix attains it) but is `O(n^(2/3))` on average; `PartialRowPivot` therefore reports `pivot_growth_factor` in `$state_decomp_pivoting_panel`, and `CompleteFullPivot`/`RookPivot` are the remedy when `rho > 1e8`.
- Forward error: `||x^ - x|| / ||x|| <~ kappa(A) * u`, `kappa(A) = ||A|| ||A^-1||` (2-norm: `sigma_max/sigma_min`). `rcond_estimate = 1/kappa_1` comes from Hager's 1-norm estimator as refined by Higham (`<= 5` solves with `A`, `A^T`; within a factor 3 of the truth in practice). A result with `rcond < eps = 2.22e-16` is *numerically singular*: it is returned with `LinAlgDiagnostics.ill_conditioned = true` (and `ERR_LINALG_WARNING_PROMOTED` under `FailurePolicy::Strict`).
- Test oracle: the 3x3 Hilbert matrix has `kappa_2 = 524.0568`, the 10x10 `kappa_2 = 1.6025e13`; `solve` on `H_10` therefore loses about 13 of 16 digits.
- **Iterative refinement** (`refine = true`): residual `r = b - A x` is computed in extended precision (`float128` accumulation of the dot products or compensated `TwoProduct`), the correction `A d = r` reuses the factorization, `x <- x + d`; converges while `kappa(A) u < 1` and gives a componentwise backward error `~u` (Skeel). Stops when `||d|| / ||x|| < u` or after 5 steps.
- **Equilibration** (`equilibrate = true`): row/column scalings `R`, `C` with entries powers of 2 (exact) so that `max |R A C| ~ 1` (`geequ`/`laqge`); applied transparently, never changes the result bits except through reduced rounding.
- Least squares rank decision: numerical rank `r = #{ sigma_i > rcond * sigma_1 }`; the default `rcond = -1.0` means `max(m, n) * eps` (NumPy `matrix_rank` default `tol = sigma_1 * max(m, n) * eps`), whereas `pinv_moore_penrose` keeps the explicit default `1e-12` of this document (`numpy.linalg.pinv` uses `1e-15`; both are accepted, the difference is the reason the parameter is explicit).
- `lstsq` driver choice (`lapack_driver`): `gelsd` (SVD, divide & conquer; default; minimum norm solution, rank-revealing), `gelss` (SVD, QR iteration; slower, more robust), `gelsy` (complete orthogonal factorization; fastest rank-revealing), `gels` (QR/LQ, assumes full rank).

```vetra
$enum: AssumeA { Gen, Sym, Her, Pos, Tri, Diag, Banded, Tridiag, Auto }

$struct: SolveOptions {
    AssumeA assume_a    <- AssumeA::Auto;
    bool    refine      <- false;
    bool    equilibrate <- false;
    bool    check_finite <- true;
    FailurePolicy policy <- FailurePolicy::ReturnReport;   # Strict promotes ill-conditioning to ERR_LINALG_WARNING_PROMOTED
}

$cls: "ConditioningTools" {
    # All COMPUTE. cond(A, p): p in { "1", "2", "inf", "fro", "nuc" } (numpy.linalg.cond); "2" costs one SVD
    $mtd: "cond"(&Mat[float64] A, $string p <- "2") -> Result[float64, LinAlgErrorKind];
    # Hager-Higham 1-norm condition estimate, O(n^2) after a factorization (LAPACK gecon / pocon / trcon)
    $mtd: "rcond_1norm"(&LuFactorResult lu, float64 anorm_1) -> float64;
    # numpy.linalg.matrix_rank: tol = sigma_1 * max(M, N) * eps by default
    $mtd: "matrix_rank"(&Mat[float64] A, Option[float64] tol <- None) -> Result[u64, DecompositionError];
    # numpy.linalg.norm(A, ord) for matrices: "fro", "nuc", 1, 2, inf, -1, -2, -inf
    $mtd: "matrix_norm"(&Mat[float64] A, $string ord <- "fro") -> Result[float64, LinAlgErrorKind];
    $mtd: "equilibrate"(&Mat[float64] A) -> (Vec[float64] row_scale, Vec[float64] col_scale, float64 rowcnd, float64 colcnd);
    # gebal: permute to isolate eigenvalues and scale to equalize row/col norms before eig
    $mtd: "balance"(&Mat[float64] A, bool permute <- true, bool scale <- true) -> (Mat[float64] B, Vec[float64] scaling, $arr[u64] perm);
    $mtd: "solve_with"(&Mat[float64] A, &Mat[float64] B, &SolveOptions opts) -> Result[(Mat[float64] X, LinAlgDiagnostics diag), LinAlgErrorKind];
    $mtd: "issymmetric"(&Mat[float64] A, float64 tol <- 0.0) -> bool;
    $mtd: "ishermitian"(&Mat[cmplx-float64] A, float64 tol <- 0.0) -> bool;
    $mtd: "bandwidth"(&Mat[float64] A) -> (u64 lower, u64 upper);
}
```

---

# 2. MATRIX DECOMPOSITIONS, EIGENVALUES, SVD, MOORE–PENROSE `PINV` & TRANSFORMS (`$std::linalg::decompositions`)

## 2.1 Orthogonal, Triangular, Spectral & Generalized Decompositions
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
    $mtd: "cholesky"(&Mat[float64] A_spd, bool lower <- true) -> Result[Mat[float64], DecompositionError];
    $mtd: "cholesky_banded"(&Mat[float64] ab, bool lower <- false) -> Result[Mat[float64], DecompositionError];
    $mtd: "cho_factor"(&Mat[float64] A_spd, bool lower <- false) -> Result[(Mat[float64] c, bool lower), DecompositionError];
    $mtd: "cho_solve"(&Mat[float64] c, bool lower, &Mat[float64] b) -> Result[Mat[float64], DecompositionError];
    $mtd: "cho_solve_banded"(&Mat[float64] cb, bool lower, &Mat[float64] b) -> Result[Mat[float64], DecompositionError];
    $mtd: "ldlt_bunch_kaufman"(&Mat[float64] A_sym, bool lower <- true, bool hermitian <- true) -> Result[(Mat[float64] L, Mat[float64] D_block, $arr[u64] perm), DecompositionError];
    $mtd: "qr"(&Mat[float64] A, bool reduced <- true, bool col_pivoted <- false) -> QrResult;
    $mtd: "qr_multiply"(&Mat[float64] A, &Mat[float64] c, str mode <- "right") -> (Mat[float64] Q_c, Mat[float64] R);
    $mtd: "rq"(&Mat[float64] A, str mode <- "full") -> (Mat[float64] R, Mat[float64] Q);
    $mtd: "lq"(&Mat[float64] A) -> (Mat[float64] L, Mat[float64] Q);
    $mtd: "ql"(&Mat[float64] A) -> (Mat[float64] Q, Mat[float64] L);
    $mtd: "hessenberg"(&Mat[float64] A, bool calc_q <- true) -> (Mat[float64] Q, Mat[float64] H);
    $mtd: "schur"(&Mat[float64] A, bool real_schur <- true) -> Result[SchurResult, DecompositionError];
    $mtd: "rsf2csf"(&Mat[float64] T, &Mat[float64] Z) -> (Mat[cmplx-float64] T_c, Mat[cmplx-float64] Z_c);
    $mtd: "cdf2rdf"(&$arr[cmplx-float64] w, &Mat[cmplx-float64] v) -> (Mat[float64] wr, Mat[float64] vr);
    $mtd: "qz_generalized"(&Mat[float64] A, &Mat[float64] B, str output <- "real") -> (Mat[float64] AA, Mat[float64] BB, Mat[float64] Q, Mat[float64] Z);
    $mtd: "ordqz"(&Mat[float64] A, &Mat[float64] B, str sort <- "lhp") -> (Mat[float64] AA, Mat[float64] BB, Vec[cmplx-float64] alpha, Vec[cmplx-float64] beta, Mat[float64] Q, Mat[float64] Z);
    $mtd: "eig"(&Mat[float64] A, bool compute_left <- false) -> Result[EigenResult, DecompositionError];
    $mtd: "eigvals"(&Mat[float64] A) -> Result[$arr[cmplx-float64], DecompositionError];
    $mtd: "eigh"(&Mat[float64] A_sym) -> Result[(Vec[float64] real_vals, Mat[float64] orth_vecs), DecompositionError];
    $mtd: "eigvalsh"(&Mat[float64] A_sym) -> Result[Vec[float64], DecompositionError];
    $mtd: "eig_banded"(&Mat[float64] a_band, bool lower <- false, bool eigvals_only <- false) -> (Vec[float64] w, Option[Mat[float64]] v);
    $mtd: "eigh_tridiagonal"(&Vec[float64] d, &Vec[float64] e, bool eigvals_only <- false) -> (Vec[float64] w, Option[Mat[float64]] v);
    $mtd: "eig_generalized"(&Mat[float64] A, &Mat[float64] B) -> Result[EigenResult, DecompositionError];
    $mtd: "eigs_sparse"(&SparseMat[float64] A, u32 k_modes, $string which <- "LM") -> EigenResult;
    $mtd: "jordan_canonical_form"(&Mat[float64] A) -> Result[(Mat[cmplx-float64] P, Mat[cmplx-float64] J_blocks), DecompositionError];
    $mtd: "svd"(&Mat[float64] A, bool full_matrices <- true) -> Result[SvdResult, DecompositionError];
    $mtd: "svdvals"(&Mat[float64] A) -> Result[Vec[float64], DecompositionError];
    $mtd: "diagsvd"(&Vec[float64] s, u64 M, u64 N) -> Mat[float64];
    $mtd: "orth"(&Mat[float64] A, Option[float64] rcond <- None) -> Mat[float64];
    $mtd: "null_space"(&Mat[float64] A, Option[float64] rcond <- None) -> Mat[float64];
    $mtd: "rsvd"(&Mat[float64] A, u32 target_rank_k, u32 oversamples <- 10u, u32 power_iters <- 2u) -> Result[SvdResult, DecompositionError];
    $mtd: "gsvd"(&Mat[float64] A, &Mat[float64] B) -> Result[(Mat[float64] U, Mat[float64] V, Mat[float64] Q, Vec[float64] alpha, Vec[float64] beta), DecompositionError];
    $mtd: "low_rank_eckart_young"(&Mat[float64] A, u32 rank_k) -> Mat[float64];
    $mtd: "pinv_moore_penrose"(&Mat[float64] A, float64 rcond <- 1e-12) -> Result[Mat[float64], DecompositionError];
    $mtd: "pinvh"(&Mat[float64] A_herm, Option[float64] rcond <- None) -> Mat[float64];
    $mtd: "polar_decompose"(&Mat[float64] A, str side <- "right") -> Result[(Mat[float64] U_orth, Mat[float64] P_spd), DecompositionError];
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
    (u64, u64) shape; NdDType dtype;
    $mtd: "aslinearoperator"(const &Any A) -> LinearOperator;
    $mtd: "matvec"(&Vec[float64] x) -> Vec[float64];
    $mtd: "rmatvec"(&Vec[float64] x) -> Vec[float64];
    $mtd: "matmat"(&Mat[float64] X) -> Mat[float64];
    $mtd: "adjoint"() -> LinearOperator;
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

## 2.2 LAPACK / NumPy / SciPy Driver Map

The table is the contract between the dense API and the reference LAPACK drivers; an implementation may use any algorithm that meets the same backward-stability and accuracy class. Routines marked `(*)` additionally have a batched `TorchLinAlg` form.

| Vetra method | LAPACK driver(s) | NumPy / SciPy | Algorithm and accuracy class |
| :--- | :--- | :--- | :--- |
| `lu`, `lu_factor`, `lu_solve` (*) | `getrf`, `getrs`, `gecon` | `scipy.linalg.lu`, `lu_factor`, `lu_solve` | blocked right-looking LU, partial pivoting, backward stable (growth factor) |
| `cholesky`, `cho_factor`, `cho_solve`, `cholesky_banded` (*) | `potrf`, `potrs`, `pbtrf` | `scipy.linalg.cholesky`, `cho_factor`, `cho_solve`, `cholesky_banded`, `numpy.linalg.cholesky` | backward stable for SPD; fails iff a leading minor is non-positive (detected at pivot `k`, reported in the error payload) |
| `ldlt_bunch_kaufman` (*) | `sytrf`, `hetrf` | `scipy.linalg.ldl` | Bunch-Kaufman with `1x1`/`2x2` pivot blocks, `alpha = (1 + sqrt(17))/8` |
| `qr` (`col_pivoted`) (*) | `geqrf`+`orgqr`, `geqp3` | `scipy.linalg.qr`, `numpy.linalg.qr` | Householder; unconditionally backward stable; `geqp3` is the Businger-Golub rank-revealing variant (not guaranteed for Kahan matrices) |
| `qr_multiply`, `rq`, `lq`, `ql` | `ormqr`/`unmqr`, `gerqf`, `gelqf`, `geqlf` | `scipy.linalg.qr_multiply`, `rq` | implicit `Q` application without forming `Q` |
| `hessenberg` | `gehrd`, `orghr` | `scipy.linalg.hessenberg` | Householder reduction, `10/3 n^3` flops |
| `schur`, `rsf2csf`, `cdf2rdf` | `gees`, `trexc` | `scipy.linalg.schur`, `rsf2csf` | Francis double-shift QR with aggressive early deflation (small bulge multishift above `n = 75`) |
| `qz_generalized`, `ordqz` | `gges`, `tgsen` | `scipy.linalg.qz`, `ordqz` | QZ algorithm; `sort` in `{ lhp, rhp, iuc, ouc }` or callable |
| `eig`, `eigvals`, `eig_generalized` | `geev`, `ggev`, `gebal`, `trevc` | `numpy.linalg.eig`, `scipy.linalg.eig` | Hessenberg-QR; eigenvalues backward stable; eigenvectors normalised to unit 2-norm |
| `eigh`, `eigvalsh` (*) | `syevd` (default), `syevr`, `syev`, `syevx`, `sygvd` | `numpy.linalg.eigh`, `scipy.linalg.eigh` (`driver`, `subset_by_index`, `subset_by_value`, `type = 1..3`) | tridiagonalisation + D&C / MRRR; eigenvalue error `<= p(n) u ||A||_2` (absolute) |
| `eig_banded`, `eigh_tridiagonal` | `sbevd`, `stevd`, `stebz`+`stein` | `scipy.linalg.eig_banded`, `eigh_tridiagonal`, `eigvals_banded`, `eigvalsh_tridiagonal` | bisection + inverse iteration for index/value subsets |
| `svd`, `svdvals` (*) | `gesdd` (default), `gesvd`, `gesvdx` | `numpy.linalg.svd`, `scipy.linalg.svd` (`lapack_driver`) | bidiagonalisation + D&C; singular values with absolute error `<= p(n) u sigma_1`; `SvdDriver::JacobiOneSided` (Demmel-Veselic) gives *high relative accuracy* for graded matrices |
| `diagsvd`, `orth`, `null_space` | - | `scipy.linalg.diagsvd`, `orth`, `null_space` | via SVD with `rcond` rank cutoff |
| `pinv_moore_penrose`, `pinvh` | `gelsd` / SVD | `scipy.linalg.pinv`, `pinvh`, `numpy.linalg.pinv` | `V * diag(1/sigma_i for sigma_i > rcond sigma_1) * U^H` |
| `lstsq` | `gelsd`, `gelss`, `gelsy`, `gels` | `scipy.linalg.lstsq`, `numpy.linalg.lstsq` | see 1.2 |
| `polar_decompose` | SVD | `scipy.linalg.polar` | `U = W V^H`, `P = V Sigma V^H` |
| `cossin` | `orcsd`/`uncsd` | `scipy.linalg.cossin` | CS decomposition of a partitioned unitary matrix |
| `orthogonal_procrustes`, `subspace_angles` | SVD | `scipy.linalg.orthogonal_procrustes`, `subspace_angles` | `R = U V^H` of `svd(B^T A)`; angles from `arccos` (small angles via `arcsin` of the complementary projector for accuracy) |
| `gsvd` | `ggsvd3` | (SciPy: none; LAPACK) | Paige-Saunders CS-based |
| `lu_solve` / `solve_banded` / `solve_triangular` / `solve_toeplitz` / `solve_circulant` | `getrs`, `gbsv`, `trtrs`, Levinson-Durbin, FFT | `scipy.linalg.*` | Levinson `O(n^2)`, circulant via FFT `O(n log n)` (Bluestein for non-power-of-2) |
| `jordan_canonical_form` | none (ill-posed) | `sympy.Matrix.jordan_form` | refused beyond clusters of separation `< 1e3 eps ||A||` (`ERR_DECOMP_JORDAN_UNSTABLE`): the JCF is discontinuous in `A`; use Schur form for numerical work |
| `clarkson_woodruff_transform`, `rsvd`, `randomized_svd` | none | `scipy.linalg.clarkson_woodruff_transform`, `sklearn.utils.extmath.randomized_svd` | sketch-and-solve, error `<= (1 + eps) ||A - A_k||_F` with sketch size `O(k/eps)` |

## 2.3 Complexity and Algorithmic Notes

| Operation (`m x n`, `m >= n`, or `n x n`) | Flops (leading term) | Memory (beyond input) | Blocking / parallelism |
| :--- | :---: | :---: | :--- |
| LU | `2/3 n^3` | in place `O(n)` pivots | right-looking panels of width `nb = 64..256`; trailing update is GEMM |
| Cholesky | `1/3 n^3` | in place | blocked; left-looking for small `n` |
| QR (Householder) | `2 m n^2 - 2/3 n^3` (form `Q`: `+ 4/3 n^3`..`4 m^2 n - ...`) | `tau` vector `O(n)` | compact-WY blocks; TSQR for tall-skinny `m >> n` |
| Hessenberg | `10/3 n^3` | in place | memory-bound BLAS-2 half |
| Nonsymmetric eigenvalues | `~ 10 n^3` (values), `~ 25 n^3` (Schur vectors) | `O(n^2)` | multishift QR + AED |
| Symmetric eigenvalues | tridiagonalisation `4/3 n^3`, + `O(n^2)` (values) or `~ 3 n^3` (D&C vectors) | `O(n^2)` | tridiagonalisation is half BLAS-2 |
| SVD (values only) | `4 m n^2 - 4/3 n^3` | `O(n^2)` | |
| SVD (`U`, `V`) via D&C | `~ 8 n^3` (square), `gesvd` up to `~ 22 n^3` | `O(n^2)` | D&C is the default (`gesdd`) |
| `pinv` | SVD + `2 m n^2` | | |
| Sylvester (Bartels-Stewart) | `~ 25 (m^3 + n^3) + 5 m n (m + n)` | `O(m^2 + n^2)` | |
| `rsvd` (rank `k`, `q` power iterations) | `(2 q + 2) m n (k + p) + O((m + n)(k + p)^2)` | `O((m + n)(k + p))` | embarrassingly parallel GEMMs |

**Householder reflector** (used by QR, Hessenberg, bidiagonalisation): for `x in R^k`, `v = x + sign(x_1) ||x||_2 e_1`, `H = I - 2 v v^T / (v^T v)`, `H x = -sign(x_1) ||x||_2 e_1`; the sign choice avoids cancellation. LAPACK normalises `v_1 = 1` and stores `tau = 2 / (v^T v)`. **Givens rotation** `G(c, s)` with `c = a/r`, `s = b/r`, `r = hypot(a, b)` (no overflow for `|a|, |b|` up to `1e308`) annihilates the second component. **Francis double-shift**: the two shifts are the eigenvalues of the trailing `2 x 2` block (a real pair or a complex-conjugate pair, so a real Hessenberg matrix stays real); convergence is quadratic (cubic for symmetric tridiagonal with Wilkinson shift); deflation when `|h_(i+1,i)| <= u (|h_ii| + |h_(i+1,i+1)|)`, giving the `30 n` sweep cap behind `ERR_DECOMP_QR_FRANCIS_NO_CONVERGENCE`.

**Batched `TorchLinAlg` semantics.** The `TorchTensor[float64]` spelling in the class above is shorthand: every method is generic over `T in { float32, float64, cmplx-float32, cmplx-float64 }` (`bfloat16`/`float16` inputs are upcast to `float32` for the factorization and cast back, as `torch.linalg` does on GPU), batch dimensions broadcast like `matmul`, and the result lives on the input's device tier (`$tier1_vram` for GPU tensors; the `_ex` forms never synchronise host and device, `check_errors = true` forces one `info` readback). Gradients through the factorizations (`eigh`, `svd`, `qr`, `cholesky`, `lu`, `solve`, `inv`, `pinv`, `det`, `slogdet`, `matrix_exp`) are supplied to the WUBE engine ([`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md)); degenerate spectra make the `eigh`/`svd` backward formulas singular (`1/(lambda_i - lambda_j)`), which WUBE reports as a non-finite gradient rather than an error here.

## 2.4 Matrix Functions and Additional SciPy / NumPy Dense Entries

`expm`, `logm`, `sqrtm`, `signm`, `expm_frechet`, `expm_cond`, `kron`, structured constructors (`toeplitz`, `hankel`, `circulant`, `hilbert`, `pascal`, `block_diag`, `companion`) and BLAS/LAPACK introspection belong to [`std-linalg-vectors-matrices-library.md`](std-linalg-vectors-matrices-library.md) Sections 2 and 5. The functions below complete `scipy.linalg` dense parity and are built on `schur`.

```vetra
$cls: "MatrixFunctions" {
    # All COMPUTE; O(n^3). Schur-Parlett: A = Z T Z^H, f(A) = Z f(T) Z^H, f(T) by the Parlett recurrence on blocks (clusters of eigenvalues closer than delta = 0.1 are processed jointly with a Taylor series)
    $mtd: "funm"(&Mat[float64] A, Fn[cmplx-float64(cmplx-float64)] f, bool disp <- false) -> Result[(Mat[cmplx-float64] F, float64 err_est), DecompositionError];
    $mtd: "fractional_matrix_power"(&Mat[float64] A, float64 t) -> Result[Mat[cmplx-float64], DecompositionError];  # A^t = exp(t logm A), principal branch; eigenvalues on the negative real axis give complex results
    $mtd: "cosm"(&Mat[float64] A) -> Result[Mat[float64], DecompositionError];
    $mtd: "sinm"(&Mat[float64] A) -> Result[Mat[float64], DecompositionError];
    $mtd: "tanm"(&Mat[float64] A) -> Result[Mat[float64], DecompositionError];
    $mtd: "coshm"(&Mat[float64] A) -> Result[Mat[float64], DecompositionError];
    $mtd: "sinhm"(&Mat[float64] A) -> Result[Mat[float64], DecompositionError];
    $mtd: "tanhm"(&Mat[float64] A) -> Result[Mat[float64], DecompositionError];
    $mtd: "eigvals_banded"(&Mat[float64] a_band, bool lower <- false, Option[(u64, u64)] select_range <- None) -> Result[Vec[float64], DecompositionError];
    $mtd: "eigvalsh_tridiagonal"(&Vec[float64] d, &Vec[float64] e, Option[(u64, u64)] select_by_index <- None) -> Result[Vec[float64], DecompositionError];
    $mtd: "sort_schur"(&Mat[float64] T, &Mat[float64] Z, $string selector <- "lhp") -> Result[(Mat[float64] T_sorted, Mat[float64] Z_sorted, u64 sdim), DecompositionError];  # trexc/trsen
}
```

Identities used as test oracles: `exp(logm(A)) = A` for `A` with no eigenvalue on the closed negative real axis; `sqrtm(A)^2 = A`; `cosm(A)^2 + sinm(A)^2 = I`; `det(expm(A)) = exp(trace(A))`; `fractional_matrix_power(A, 0.5) = sqrtm(A)`.

## 2.5 Krylov and Sparse Solver Options, Convergence Codes, ARPACK Modes

The Krylov methods of `SparseLinalgSolvers` accept the full SciPy option set through `KrylovOptions` (the short signatures above are the `rtol`-only overloads):

```vetra
$struct: KrylovOptions {
    float64 rtol        <- 1e-5;      # ||r|| <= max(rtol ||b||, atol)
    float64 atol        <- 0.0;
    u32     maxiter     <- 0u;        # 0 selects 10 n (cg, bicg(stab), cgs, minres), 1000 outer (gmres)
    u32     restart     <- 20u;       # gmres / lgmres / gcrotmk inner dimension
    Option[Vec[float64]] x0 <- None;
    Option[LinearOperator] M <- None; # preconditioner: approximates A^-1 (apply = solve with the preconditioner)
    bool    record_history <- false;  # residual norm per iteration in KrylovInfo.history
}

$struct: KrylovInfo {
    i32 info;                         # 0 converged; > 0 maxiter reached (value = iterations); < 0 breakdown / illegal input (SciPy convention)
    u32 iterations;
    float64 residual_norm;
    $arr[float64] history;
    u64 matvecs;
}

$enum: EigsWhich { LM, SM, LA, SA, BE, LR, SR, LI, SI }   # ARPACK: largest/smallest magnitude, algebraic (sym.), both ends, real part, imaginary part
$enum: ArpackMode { Normal, ShiftInvert, Buckling, Cayley }

$struct: EigsOptions {
    u32 k <- 6u;                      # number of wanted pairs, must satisfy k < n (eigsh) or k < n - 1 (eigs)
    EigsWhich which <- EigsWhich::LM;
    Option[float64] sigma <- None;    # shift for ShiftInvert / Cayley (spectral transformation (A - sigma I)^-1)
    ArpackMode mode <- ArpackMode::Normal;
    Option[u32] ncv <- None;          # Lanczos/Arnoldi basis size, default min(n, max(2k + 1, 20)); must exceed k
    u32 maxiter <- 0u;                # default 10 n
    float64 tol <- 0.0;               # 0 = machine precision
    bool return_eigenvectors <- true;
    Option[Vec[float64]] v0 <- None;  # starting vector, default deterministic pseudo-random seeded from n
}

$cls: "SparseLinalgSolversEx" {
    # COMPUTE for matvec-bound problems (callback = operator apply); ASYNC twins _async
    $mtd: "cg_ex"(&LinearOperator A, &Vec[float64] b, &KrylovOptions opts) -> Result[(Vec[float64] x, KrylovInfo info), LinAlgErrorKind];
    $mtd: "gmres_ex"(&LinearOperator A, &Vec[float64] b, &KrylovOptions opts) -> Result[(Vec[float64] x, KrylovInfo info), LinAlgErrorKind];
    $mtd: "minres_ex"(&LinearOperator A, &Vec[float64] b, float64 shift <- 0.0, &KrylovOptions opts) -> Result[(Vec[float64] x, KrylovInfo info), LinAlgErrorKind];
    $mtd: "eigsh_ex"(&LinearOperator A, &EigsOptions opts, Option[&LinearOperator] M <- None) -> Result[(Vec[float64] vals, Mat[float64] vecs), LinAlgErrorKind];
    $mtd: "eigs_ex"(&LinearOperator A, &EigsOptions opts, Option[&LinearOperator] M <- None) -> Result[EigenResult, LinAlgErrorKind];
    $mtd: "svds_ex"(&LinearOperator A, &EigsOptions opts) -> Result[SvdResult, LinAlgErrorKind];
    $mtd: "lobpcg_ex"(&LinearOperator A, &Mat[float64] X0, Option[&LinearOperator] B <- None, Option[&LinearOperator] M <- None, Option[&Mat[float64]] Y_constraints <- None, u32 maxiter <- 20u, float64 tol <- 0.0, bool largest <- true) -> Result[(Vec[float64] lambda, Mat[float64] v), LinAlgErrorKind];
    $mtd: "aslinearoperator_dense"(&Mat[float64] A) -> LinearOperator;
    $mtd: "identity_operator"(u64 n) -> LinearOperator;
    $mtd: "laplacian_nd"(&$arr[u64] grid_shape, $string boundary <- "dirichlet") -> LinearOperator;    # scipy.sparse.linalg.LaplacianNd: matrix-free 2nd-difference operator, eigenpairs in closed form
    $mtd: "is_sptriangular"(&SparseMat[float64] A) -> (bool lower, bool upper);
    $mtd: "spbandwidth"(&SparseMat[float64] A) -> (u64 lower, u64 upper);
    $mtd: "use_solver"(SparseDirectBackend backend) -> $void;      # umfpack / superlu / cholmod selection; process-wide, set before any worker starts
}

$enum: SparseDirectBackend { SuperLu, Umfpack, Cholmod, Pardiso }
```

Method selection guide: SPD -> `cg` (with `IC(0)`/AMG); symmetric indefinite -> `minres` (or `symmlq`); nonsymmetric -> `gmres(m)` (monotone residual, memory `m n`), `bicgstab` (short recurrences, erratic residual), `tfqmr`/`qmr` (transpose-free / look-ahead); least squares `min ||A x - b||` -> `lsqr` (damped: `min ||A x - b||^2 + damp^2 ||x||^2`) or `lsmr` (monotone `||A^T r||`). CG convergence: `||e_k||_A <= 2 ((sqrt(kappa) - 1)/(sqrt(kappa) + 1))^k ||e_0||_A`, so iterations scale as `O(sqrt(kappa) log(1/rtol))`. Symmetry probe: `cg`/`minres`/`eigsh` verify `|x^T A y - y^T A x| <= 1e-8 ||x|| ||y|| ||A||` for one random pair before iterating (`ERR_LINALG_OPERATOR_NOT_SYMMETRIC`).

---

# 3. PRECONDITIONERS (`ILU`, `AMG`), SYLVESTER / LYAPUNOV MATRIX EQUATIONS & RANDOMIZED SKETCHING (`$std::linalg::decompositions::krylov`)

## 3.1 Incomplete Factorization / Algebraic Multigrid Preconditioners & Matrix Equations
- **Preconditioners for Sparse Krylov Solvers (`PreconditionerSpec`)**: Jacobi Diagonal, Symmetric Gauss–Seidel (`SGS`), **Incomplete Cholesky `IC(0)` / `ICT(drop_tol)`**, **Incomplete LU `ILU(0)` / `ILUT(p, \tau)`**, and **Smoothed Aggregation Algebraic Multigrid (`AMG`)** V-cycle and W-cycle hierarchy!
- **Sylvester, Continuous/Discrete Lyapunov & CARE/DARE Matrix Equations (`SylvesterLyapunovSolver`)**:
  - **Sylvester Equation**: $A X + X B = C$ solved via Bartels–Stewart Real-Schur reduction in $O(m^3 + n^3)$.
  - **Continuous Lyapunov**: $A X + X A^T + Q = 0$ and **Discrete Stein/Lyapunov**: $A X A^T - X + Q = 0$.
  - **Generalized Sylvester**: $A X B^T + C X D^T = E$ via Generalized Schur (`QZ`).

```vetra
$enum: PreconditionerType { NoneIdentity, JacobiDiagonal, SymmetricSgs, IncompleteCholesky, IlutThreshold, AlgebraicMultigridV }
@error_band("E12240..E12259")
$enum: DecompositionError : u16 {
    ERR_DECOMP_ZERO_PIVOT                 = 12240,   # legacy ZeroPivotEncountered: exact zero pivot in NoPivot LU/LDL
    ERR_DECOMP_QR_FRANCIS_NO_CONVERGENCE  = 12241,   # legacy QrFrancisNoConvergence: > 30 n QR sweeps without deflation
    ERR_DECOMP_NOT_SPD                    = 12242,   # legacy NotSymmetricPositiveDefinite (cholesky, IC, downdate)
    ERR_DECOMP_SYLVESTER_COMMON_EIGENVALUE = 12243,  # legacy SylvesterCommonEigenvalueSingular: lambda_i(A) + lambda_j(B) == 0
    ERR_DECOMP_SVD_NO_CONVERGENCE         = 12244,   # bidiagonal QR / D&C failed (gesdd info > 0); retry with SvdDriver::JacobiOneSided
    ERR_DECOMP_EIG_NO_CONVERGENCE         = 12245,   # Schur / QZ / eigh tridiagonal QL no convergence
    ERR_DECOMP_NOT_SYMMETRIC              = 12246,   # eigh/cholesky input violates |A - A^T| <= symmetry_tol * |A|
    ERR_DECOMP_RANK_DEFICIENT             = 12247,   # strict mode: qr/lstsq/solve with numerical rank < min(m, n)
    ERR_DECOMP_ARE_NO_STABILIZING_SOLUTION = 12248,  # CARE/DARE: Hamiltonian/symplectic pencil has eigenvalues on the stability boundary
    ERR_DECOMP_ARE_NOT_STABILIZABLE       = 12249,   # (A, B) not stabilizable or (A, Q^(1/2)) not detectable
    ERR_DECOMP_JORDAN_UNSTABLE            = 12250,   # jordan_canonical_form refused: eigenvalue clusters closer than 1e3 eps |A|
    ERR_DECOMP_INVALID_RANK               = 12251,   # target rank k == 0 or k > min(m, n)
    ERR_DECOMP_PRECONDITIONER_BREAKDOWN   = 12252,   # ILU/IC non-positive pivot after shifts exhausted
    ERR_DECOMP_BAND_STORAGE_INVALID       = 12253    # band widths (l, u) inconsistent with the packed array shape
}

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

## 3.2 Preconditioner Details, Riccati Equations and Factorization Updates

**Preconditioners** (`PreconditionerFactory::build` returns a `LinearOperator` whose `matvec` applies `M^-1`):
| Kind | Construction | Properties |
| :--- | :--- | :--- |
| `JacobiDiagonal` | `M = diag(A)` | parallel, weak; fails on zero diagonal (`ERR_DECOMP_PRECONDITIONER_BREAKDOWN`) |
| `SymmetricSgs` | `M = (D + L) D^-1 (D + U)` | symmetric if `A` is; one forward + one backward sweep per apply |
| `IncompleteCholesky` `IC(0)` / `ICT(tau, p)` | zero-fill pattern of `A` / threshold dropping `tau` relative to the column norm keeping the `p` largest entries per column | exists for M-matrices (Meijerink-van der Vorst); for general SPD a diagonal shift `A + alpha diag(A)` (Manteuffel) is tried with `alpha = 0, 1e-3, 1e-2, 1e-1, 1`; fails only if all shifts break down |
| `IlutThreshold` `ILU(0)` / `ILUT(p, tau)` | Saad: drop entries `< tau * ||row||_2`, keep `p` largest in each of `L` and `U` | non-symmetric; `fill_factor_p` bounds memory to `~ 2 p n` entries |
| `AlgebraicMultigridV` (smoothed aggregation) | strength-of-connection `theta = 0.25`, aggregation, tentative prolongator from near-nullspace vectors, one Jacobi smoothing of `P` with `omega = 4 / (3 rho(D^-1 A))`, Galerkin `A_c = P^T A P`, coarse direct solve below 500 unknowns | V- or W-cycle, 1 pre/post damped-Jacobi or SGS sweep; operator complexity `~ 1.3`; optimal `O(n)` for elliptic PDEs |

**Algebraic Riccati equations** (`R` SPD, `Q` symmetric PSD):
- CARE: `A^T X + X A - X B R^-1 B^T X + Q = 0`; solved by ordered real-Schur of the Hamiltonian matrix `H = [[A, -B R^-1 B^T], [-Q, -A^T]]` selecting the stable invariant subspace `[U1; U2]`, `X = U2 U1^-1`. Unique stabilizing solution exists iff `(A, B)` stabilizable and `(A, Q^(1/2))` detectable with no purely-imaginary-axis eigenvalue of `H`; otherwise `ERR_DECOMP_ARE_NOT_STABILIZABLE` / `ERR_DECOMP_ARE_NO_STABILIZING_SOLUTION`.
- DARE: `A^T X A - X - A^T X B (R + B^T X B)^-1 B^T X A + Q = 0`; solved by the generalized (QZ) deflating-subspace method on the symplectic pencil (works when `A` is singular, unlike the Schur method on `A^-1`). With the generalized form (`e`, `s` arguments) the pencil is `E` weighted and cross-term `S` included (`scipy.linalg.solve_continuous_are(a, b, q, r, e, s)`).
- Lyapunov `A X + X A^T = -Q` has a unique symmetric solution iff `lambda_i(A) + lambda_j(A) != 0`; it is PSD for stable `A` and PSD `Q`.

```vetra
$cls: "PreconditionerFactory" {
    # COMPUTE (ASYNC twin build_async for n > 2^20 unknowns); result owns its $vmem arrays in $tier2_dram
    $mtd: "build"(&SparseMat[float64] A, &PreconditionerSpec spec) -> Result[LinearOperator, DecompositionError];
    $mtd: "amg_hierarchy"(&SparseMat[float64] A, &AmgOptions opts) -> Result[AmgHierarchy, DecompositionError];
}

$struct: AmgOptions {
    float64 strength_theta <- 0.25;
    u32     max_levels     <- 12u;
    u32     coarse_size    <- 500u;
    u32     pre_smooth     <- 1u;
    u32     post_smooth    <- 1u;
    bool    w_cycle        <- false;
}

$struct: AmgHierarchy {
    u32 levels;
    float64 operator_complexity;   # sum nnz(A_l) / nnz(A_0)
    float64 grid_complexity;
    $fn:"as_operator"() -> LinearOperator;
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

# Edge-list form (Form E, state-machines.md 1.6.1). ASYNC actor; active-state commit is the single SYNC-GATE CAS.
$stmac: ($name <- "MatrixDecompositionStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_decomp_matrix_unfactored, $struct:$state_decomp_pivoting_panel,
        $struct:$state_decomp_householder_reduction, $struct:$state_decomp_francis_qr_bulge,
        $struct:$state_decomp_iterative_krylov, $struct:$state_decomp_backsubst_solved,
        $struct:$state_decomp_rank_deficient_fault
    ];
    $init: $struct:$state_decomp_matrix_unfactored;

    $transition: (from: $state_decomp_matrix_unfactored,       to: $state_decomp_pivoting_panel,          on: trigger);   # begin_blocked_lu_or_rrqr
    $transition: (from: $state_decomp_pivoting_panel,          to: $state_decomp_rank_deficient_fault,    on: fault);     # zero_pivot_or_non_spd
    $transition: (from: $state_decomp_pivoting_panel,          to: $state_decomp_backsubst_solved,        on: clock, if: $state_decomp_pivoting_panel.pivot_growth_factor < 1e8);   # triangular_solve_and_iterative_refinement
    $transition: (from: $state_decomp_matrix_unfactored,       to: $state_decomp_householder_reduction,   on: trigger);   # reduce_to_hessenberg_or_bidiagonal
    $transition: (from: $state_decomp_householder_reduction,   to: $state_decomp_francis_qr_bulge,        on: clock);     # chase_implicit_double_shift_bulge
    $transition: (from: $state_decomp_francis_qr_bulge,        to: $state_decomp_backsubst_solved,        on: clock, if: $state_decomp_francis_qr_bulge.deflated_eigenvalues == $state_decomp_matrix_unfactored.cols_n);
    $transition: (from: $state_decomp_francis_qr_bulge,        to: $state_decomp_rank_deficient_fault,    on: fault);     # 30 n sweeps exhausted
    $transition: (from: $state_decomp_matrix_unfactored,       to: $state_decomp_iterative_krylov,        on: trigger);   # launch_preconditioned_gmres_or_pcg
    $transition: (from: $state_decomp_iterative_krylov,        to: $state_decomp_backsubst_solved,        on: clock, if: $state_decomp_iterative_krylov.rel_residual_norm <= 1e-8);
}

# Working set: panel in $vmem.$tier0_cache / L2-sized blocks, matrix in $vmem.$tier2_dram (or $tier1_vram for GPU-resident Mat).
# Execution class: ASYNC (the pipeline returns through $handle). Preconditioner build, Arnoldi and solve are stages 1-3.
$pl: ($name <- "preconditioned_krylov_pl"; $threading <- SIME; $pipelining <- serial; $issue_width <- 1) {
    $stage: 1 <- $fn:"build_ilut_preconditioner"(&SparseMat[float64] A) -> Result[LinearOperator, DecompositionError] {
        # Threshold incomplete LU factorization M = L_tilde * U_tilde (ILUT(p, tau), Section 3.2)
        $ret PreconditionerFactory::build(A, &PreconditionerSpec { kind: PreconditionerType::IlutThreshold, drop_tolerance: 1e-4, fill_factor_p: 15u, sor_omega: 1.25 });
    };
    $stage: 2 <- $fn:"arnoldi_gmres"(&SparseMat[float64] A, &Vec[float64] b, &LinearOperator M) -> Result[Vec[float64], LinAlgErrorKind] {
        # Modified Gram-Schmidt Arnoldi with one re-orthogonalisation pass (DGKS) + Givens plane rotations on the Hessenberg column
        $var: KrylovOptions o <- KrylovOptions { rtol: 1e-10, restart: 30u, M: Some(M.clone()) };
        $var: (Vec[float64], KrylovInfo) r <- SparseLinalgSolversEx::gmres_ex(&SparseLinalgSolvers::aslinearoperator(A), b, &o)?;
        $ret Ok(r.0);
    };
}

$fn: "solve_preconditioned_krylov_pipeline"(&SparseMat[float64] A, &Vec[float64] b) -> Result[Vec[float64], DecompositionError] {
    $var: LinearOperator M <- PreconditionerFactory::build(A, &PreconditionerSpec {})?;
    $var: KrylovOptions o <- KrylovOptions { rtol: 1e-10, restart: 30u, M: Some(M) };
    $var: auto lam_1 <- $lambda(LinAlgErrorKind e): DecompositionError::ERR_DECOMP_PRECONDITIONER_BREAKDOWN;
    $var: (Vec[float64], KrylovInfo) r <- SparseLinalgSolversEx::gmres_ex(&SparseLinalgSolvers::aslinearoperator(A), b, &o).map_err(lam_1)?;
    $ret Ok(r.0);
}
```

---

# 5. END-TO-END WORKED EXAMPLES (`.vtra`)

```vetra
$import: {
    LinearSystemSolvers, Decompositions, SylvesterLyapunovSolver, ConditioningTools, RrefResult, SvdResult,
    SolveOptions, AssumeA, DecompositionError
} $from "$std::linalg::decompositions";

$fn: "entry_decompositions_demo"() -> Result[i32, DecompositionError] {
    Mat[float64] A <- Mat::from_rows([[4.0, 1.0, -1.0], [1.0, 3.0, 0.0], [-1.0, 0.0, 2.0]]);
    # 1. Exact Gauss-Jordan RREF & Four Fundamental Subspaces (A is nonsingular: rank 3, empty free set)
    RrefResult rref <- LinearSystemSolvers::gauss_jordan_rref(&A);
    assert_eq(rref.rank, 3u64);

    # 2. Full SVD & Moore-Penrose Pseudoinverse; for nonsingular A, pinv(A) == inv(A)
    SvdResult svd <- Decompositions::svd(&A, true)?;
    Mat[float64] A_pinv <- Decompositions::pinv_moore_penrose(&A, 1e-12)?;
    $var: Mat[float64] A_inv <- LinearSystemSolvers::inv(&A, true).unwrap();
    assert_true(A_pinv.sub(&A_inv).cond_report().norm_frobenius < 1e-12);

    # 3. Symmetric eigenproblem, eigenvalues ascending: [[2,1],[1,2]] -> {1, 3}
    $var: (Vec[float64], Mat[float64]) ev <- Decompositions::eigh(&Mat::from_rows([[2.0, 1.0], [1.0, 2.0]]))?;
    assert_close(ev.0[0], 1.0, 1e-14, 0.0, "lambda_min"); assert_close(ev.0[1], 3.0, 1e-14, 0.0, "lambda_max");
    $ret Ok(0);
}

# Worked example 2: ill-conditioned solve with refinement + condition estimate, least squares, Lyapunov
$fn: "entry_conditioning_demo"() -> Result[i32, LinAlgErrorKind] {
    # 3x3 Hilbert matrix, kappa_2 = 524.0568 (oracle)
    Mat[float64] H <- Mat::hilbert(3u64);
    assert_close(ConditioningTools::cond(&H, "2")?, 524.0568, 1e-6, 0.0, "kappa_2(H3)");
    $var: SolveOptions opts <- SolveOptions { assume_a: AssumeA::Pos, refine: true, equilibrate: false, check_finite: true, policy: FailurePolicy::ReturnReport };
    $var: Mat[float64] b <- Mat::from_cols([[1.0, 0.0, 0.0]]);
    $var: (Mat[float64], LinAlgDiagnostics) sol <- ConditioningTools::solve_with(&H, &b, &opts)?;
    assert_true(!sol.1.ill_conditioned);                       # rcond ~ 1/748 >> eps
    assert_close(sol.0[0, 0], 9.0, 1e-12, 0.0, "H3^-1[0,0] = 9");

    # Least squares y = c0 + c1 x through (0,1), (1,3), (2,5): exact fit c = (1, 2), residual 0, rank 2
    Mat[float64] X <- Mat::from_rows([[1.0, 0.0], [1.0, 1.0], [1.0, 2.0]]);
    $var: (Mat[float64], Vec[float64], u64, Vec[float64]) ls <- LinearSystemSolvers::lstsq(&X, &Mat::from_cols([[1.0, 3.0, 5.0]]), -1.0, 0.0, "gelsd")?;
    assert_close(ls.0[0, 0], 1.0, 1e-13, 0.0, "c0"); assert_close(ls.0[1, 0], 2.0, 1e-13, 0.0, "c1"); assert_eq(ls.2, 2u64);
    $ret Ok(0);
}
```

---

# 6. COMPLETE API REFERENCE ADDENDUM — SKETCHING, EDGE CASES & BENCHMARKS

## 6.1 Sketching and SVD Driver Enum (`PivotStrategy` lives in the umbrella)

`PivotStrategy { NoPivot, PartialRowPivot, CompleteFullPivot, RookPivot }` is the umbrella's enum (single definition; this member previously carried a duplicate copy which was removed to keep one authoritative symbol).

```vetra
$enum: SvdDriver { GesddDivideConquer, GesvdQr, GesvdxSubset, JacobiOneSided, Randomized }   # scipy lapack_driver / torch driver

$cls: "RandomizedSketchEngine" {
    $mtd: "gaussian_sketch"(&Mat[float64] A, u64 sketch_dim, Option[u64] seed <- None) -> Mat[float64];
    $mtd: "srht_sketch"(&Mat[float64] A, u64 sketch_dim, Option[u64] seed <- None) -> Mat[float64]; # Subsampled Randomized Hadamard Transform O(mn log m)
    $mtd: "count_sketch"(&Mat[float64] A, u64 sketch_dim, Option[u64] seed <- None) -> Mat[float64];
}
```

## 6.2 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / Error | Notes |
| :--- | :--- | :--- |
| `cholesky(A)` on indefinite / non-SPD matrix | `Err(DecompositionError::ERR_DECOMP_NOT_SPD)` (payload: failing minor index `k`) | Use `ldlt_bunch_kaufman` for symmetric indefinite matrices |
| `solve_sylvester(A, B, C)` with common eigenvalue `lambda_i(A) + lambda_j(B) == 0` | `Err(DecompositionError::ERR_DECOMP_SYLVESTER_COMMON_EIGENVALUE)` | Detected in Bartels–Stewart triangular back-substitution |
| `cholesky_rank1_update(..., downdate: true)` breaks SPD | `Err(DecompositionError::ERR_DECOMP_NOT_SPD)` | Hyperbolic Householder / Linpack `dchdd` guard |
| `TorchLinAlg::cholesky_ex` / `lu_factor_ex` (`check_errors: false`) | Returns `info[b] > 0` for singular batch slice `b` | Zero host-device sync overhead on GPU (`$tier1_vram`); the non-`_ex` forms return `ERR_LINALG_BATCH_INFO_NONZERO` |
| `solve` with exactly singular `A` | `Err(ERR_LINALG_SINGULAR_MATRIX)` | numerically singular (`rcond < eps`) returns `Ok` with `ill_conditioned = true` |
| `lstsq` underdetermined (`m < n`) | minimum-norm solution | `residuals` is empty when `rank < n` or `m <= n` (NumPy semantics) |
| `eigh` input not symmetric | `ERR_DECOMP_NOT_SYMMETRIC` when `|A - A^T|_max > 1e3 eps |A|_max`; otherwise only the `UPLO` triangle is read | NumPy silently reads one triangle |
| `svd` of an empty matrix (`m == 0` or `n == 0`) | empty factors, `Ok` | `U` is `m x m` identity when `full_matrices` |
| `eigs`/`eigsh` with `k >= n` | `ERR_ARPACK_ERROR` | use dense `eig`/`eigh` |
| NaN/inf input and `check_finite = true` | `ERR_LINALG_NON_FINITE_INPUT` before any factorization | `check_finite = false` is undefined behaviour of the result (bounded: no memory fault) |
| Sparse `spsolve` of a singular matrix | `ERR_LINALG_MATRIX_RANK` (structural: `ERR_LINALG_STRUCTURALLY_SINGULAR`) | SciPy returns `nan` + `MatrixRankWarning` |
| Synchronous call above `blocking_flop_budget` | `ERR_LINALG_WOULD_BLOCK` | use `*_async` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `LinAlgErrorKind` -> `@error_band("E12260..E12279")` (18 of 20 codes used: `E12260..E12277`; `E12278..E12279` free); `DecompositionError` -> `@error_band("E12240..E12259")` (14 of 20 codes used: `E12240..E12253`; `E12254..E12259` free). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `Decompositions`, `LinearSystemSolvers`, `SparseLinalgSolvers`, and `TorchLinAlg` are stateless & `$sync`-safe; outputs (`LuResult`, `SvdResult`, `SuperLU`) own their `$vmem` buffers (default `$tier2_dram`; `Mat` allocated in `$tier1_vram` stays on the device and the factorization runs on the GPU stream). Inputs are borrowed immutably for the call; in-place variants (`overwrite_a`) are the only mutating forms and are explicit parameters.
- **Determinism**: the dense kernels use a fixed blocking and reduction order per `(m, n, nb)`; with `Reproducibility::BitExact` results are identical on x86-64 and ARM64 regardless of worker count (`nb` and the panel reduction tree depend only on the shape). Sign/ordering conventions are fixed: `eigh` ascending eigenvalues, eigenvector sign normalised so that the component of largest magnitude is positive; `svd` singular values descending, `U`/`V` columns sign-normalised the same way; `qr` has non-negative `R` diagonal only when `positive_diag = true`.

```vetra
$test: "linalg_decompositions_cholesky_svd_smoke" {
    $var: Mat[float64] A <- Mat::from_rows([[4.0, 2.0], [2.0, 3.0]]);
    $var: Mat[float64] L <- Decompositions::cholesky(&A, true).unwrap();
    # L = [[2, 0], [1, sqrt(2)]]
    assert_close(L[0, 0], 2.0, 1e-15, 0.0, "L00");
    assert_close(L[1, 1], 1.4142135623730951, 1e-15, 0.0, "L11");
    $var: Mat[float64] recon <- L.matmul(&L.transpose());
    assert_true(recon.sub(&A).cond_report().norm_frobenius < 1e-12);

    # Thomas: tridiag(-1, 2, -1) x = [1, 0, 1]  ->  x = [1, 1, 1]
    $var: Vec[float64] x <- LinearSystemSolvers::thomas_tdma(
        &Vec::from([-1.0, -1.0]), &Vec::from([2.0, 2.0, 2.0]), &Vec::from([-1.0, -1.0]), &Vec::from([1.0, 0.0, 1.0])
    ).unwrap();
    assert_close(x[0], 1.0, 1e-12, 0.0, "x0"); assert_close(x[1], 1.0, 1e-12, 0.0, "x1"); assert_close(x[2], 1.0, 1e-12, 0.0, "x2");
}

$test: "linalg_decompositions_failure_and_equations" {
    # Not SPD: [[1,2],[2,1]] has eigenvalues 3 and -1
    $var: Mat[float64] B <- Mat::from_rows([[1.0, 2.0], [2.0, 1.0]]);
    assert_eq(Decompositions::cholesky(&B, true).unwrap_err(), DecompositionError::ERR_DECOMP_NOT_SPD);
    # SVD of diag(3, 4): singular values descending [4, 3]
    $var: Vec[float64] sv <- Decompositions::svdvals(&Mat::from_rows([[3.0, 0.0], [0.0, 4.0]])).unwrap();
    assert_close(sv[0], 4.0, 1e-15, 0.0, "sigma1"); assert_close(sv[1], 3.0, 1e-15, 0.0, "sigma2");
    # Sylvester 1x1: 1 X + X 1 = 4  ->  X = 2 ; common eigenvalue case: a = 1, b = -1 -> singular
    $var: Mat[float64] X <- SylvesterLyapunovSolver::solve_sylvester(&Mat::from_rows([[1.0]]), &Mat::from_rows([[1.0]]), &Mat::from_rows([[4.0]])).unwrap();
    assert_close(X[0, 0], 2.0, 1e-15, 0.0, "sylvester");
    assert_eq(SylvesterLyapunovSolver::solve_sylvester(&Mat::from_rows([[1.0]]), &Mat::from_rows([[-1.0]]), &Mat::from_rows([[1.0]])).unwrap_err(),
              DecompositionError::ERR_DECOMP_SYLVESTER_COMMON_EIGENVALUE);
    # Continuous Lyapunov A X + X A^T + Q = 0 with A = diag(-1, -2), Q = I  ->  X = diag(1/2, 1/4)
    $var: Mat[float64] P <- SylvesterLyapunovSolver::solve_lyapunov_continuous(&Mat::from_rows([[-1.0, 0.0], [0.0, -2.0]]), &Mat::eye(2u64, 0u64)).unwrap();
    assert_close(P[0, 0], 0.5, 1e-14, 0.0, "P00"); assert_close(P[1, 1], 0.25, 1e-14, 0.0, "P11");
}

$bench: "lu_solve_1024"(iterations: 20, warmup: 3) {
    $var: Mat[float64] A <- Mat::orthogonal_random(1024u64);
    $var: Mat[float64] b <- Mat::full(1024u64, 1u64, 1.0);
    $var: Mat[float64] x <- LinearSystemSolvers::solve(&A, &b, AssumeA::Gen, true).unwrap();   # ~ 0.72 GFlop
    black_box(&x);
}

$bench: "svd_512_dc"(iterations: 10, warmup: 2) {
    $var: Mat[float64] A <- Mat::orthogonal_random(512u64);
    $var: SvdResult r <- Decompositions::svd(&A, false).unwrap();
    black_box(&r);
}
```

---

# 7. ERROR MODEL AND EXECUTION CLASSES

| API group | Class | Complexity | Memory / tier | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Dense LU/Cholesky/QR/LDL/Hessenberg/Schur/eig/svd/lstsq/pinv, `_ex` and batched `TorchLinAlg` | `COMPUTE`; `_async` twin is `ASYNC` | Section 2.3 | `Mat` in `$tier2_dram` (or `$tier1_vram`); panel `$tier0_cache` | `DecompositionError`, `LinAlgErrorKind` |
| `gauss_jordan_*`, `thomas_tdma`, `solve_triangular`, `solve_banded`, `solve_toeplitz`, `solve_circulant` | `COMPUTE` | `O(n^3)` / `O(n)` / `O(n^2)` / `O(n log n)` | stack/`$tier2_dram` | `LinAlgErrorKind` |
| Krylov / ARPACK / LOBPCG | `COMPUTE` per matvec-bound call (callback = operator apply); `_async` is `ASYNC` | `O(nnz k)` | Krylov basis `O(n m)` in `$tier2_dram` | `ERR_LINALG_NOT_CONVERGED`, `ERR_ARPACK_*`, `ERR_LINALG_KRYLOV_BREAKDOWN` |
| `PreconditionerFactory::build`, `amg_hierarchy` | `COMPUTE`; `build_async` for `n > 2^20` | `O(nnz)`..`O(nnz p)` | hierarchy `~ 1.3 nnz` | `ERR_DECOMP_PRECONDITIONER_BREAKDOWN` |
| Sylvester/Lyapunov/CARE/DARE, rank-1 updates | `COMPUTE` | Section 2.3 / `O(n^2)` per update | `O(n^2)` | `DecompositionError` |
| `RandomizedSketchEngine`, `rsvd`, `randomized_svd` | `COMPUTE` (seeded, deterministic) | `O(m n s)` | `O(m s)` | `ERR_DECOMP_INVALID_RANK` |
| `$stmac` / `$pl` pipeline | `ASYNC`; state commit = the single SYNC-GATE CAS | n/a | state arena `$tier0_cache` | fault state carries `DecompositionError` |

---

# 8. MIGRATION TABLE AND GAPS

| Source | Upstream | Vetra |
| :--- | :--- | :--- |
| C (LAPACK/BLAS) | `dgesv`, `dposv`, `dsysv`, `dgels/gelsd/gelss/gelsy`, `dgeev`, `dsyevd/syevr`, `dgesdd/gesvd`, `dgges`, `dgees`, `dgetrf/potrf/geqrf/geqp3`, `dgecon` | Section 2.2 map (`solve`, `lstsq`, `eig`, `eigh`, `svd`, `qz_generalized`, `schur`, `lu`, `cholesky`, `qr`, `rcond_1norm`) |
| C (SuiteSparse / ARPACK / PETSc) | UMFPACK/CHOLMOD/SuperLU, `dsaupd/dnaupd`, KSP (`KSPCG`, `KSPGMRES`, `PCILU`, `PCGAMG`) | `use_solver`, `eigsh_ex`/`eigs_ex`, `cg_ex`/`gmres_ex`, `PreconditionerType` (`IlutThreshold`, `AlgebraicMultigridV`) |
| C++ (Eigen) | `PartialPivLU`, `FullPivLU`, `LLT`, `LDLT`, `HouseholderQR`, `ColPivHouseholderQR`, `BDCSVD`, `JacobiSVD`, `SelfAdjointEigenSolver`, `EigenSolver`, `RealSchur`, `ConjugateGradient`, `BiCGSTAB`, `SparseLU` | `lu`, `qr(col_pivoted)`, `cholesky`, `ldlt_bunch_kaufman`, `svd` (`GesddDivideConquer` / `JacobiOneSided`), `eigh`, `eig`, `schur`, `cg`, `bicgstab`, `splu` |
| C++ (Armadillo / Boost.uBLAS) | `arma::solve`, `eig_sym`, `svd`, `chol`, `inv`, `pinv` | same names |
| Java (Commons Math / EJML) | `LUDecomposition`, `QRDecomposition`, `CholeskyDecomposition`, `EigenDecomposition`, `SingularValueDecomposition`, `DecompositionSolver` | `Decompositions::*` (results are plain structs: `LuResult`, `QrResult`, `EigenResult`, `SvdResult`) |
| Python (NumPy / SciPy) | `numpy.linalg.*`, `scipy.linalg.*` (Section 2.2), `scipy.sparse.linalg.*`, `scipy.linalg.interpolative` | Sections 1-3; `interpolative` -> `InterpolativeDecomp` |
| Python (PyTorch) | `torch.linalg.*`, `torch.cholesky_solve`, `geqrf`, `ormqr`, `lu_solve`, `triangular_solve` | `TorchLinAlg` (batched, `_ex` forms never sync) |
| Python (scikit-learn) | `randomized_svd`, `TruncatedSVD`, `NMF`, `lars_path`, `lasso_path`, `enet_path`, `orthogonal_mp` | `RandomizedSvdEngine`, `NonNegativeMatrixSolvers`, `LinearPathSolvers` |
| Rust | `nalgebra` (`LU`, `QR`, `Cholesky`, `SVD`, `SymmetricEigen`, `Schur`), `ndarray-linalg`, `faer` | `Decompositions::*` |
| Not provided | LAPACK `*_work` workspace-query API, Fortran leading-dimension arguments, `scipy.linalg.lapack`/`blas` raw wrappers (introspection only: see vectors-matrices doc Section 2) | workspace is managed by `$vmem` arenas; strides are part of `Mat` |

> **PENDING CONVENTION (R2-D5-02)**: seed `$@Hod: "vmem_tier"(...)` decorators were removed (not defined in `conventions/`); working-set tiers are stated in comments and Section 7.

> **Cross-file note**: methods that were infallible-looking in earlier revisions (`cholesky`, `svd`, `eig`, `eigh`, `schur`, `pinv_moore_penrose`, `solve`, `lstsq`) now return `Result[.., DecompositionError | LinAlgErrorKind]`; callers in [`std-control-library.md`](std-control-library.md), [`std-signals-library.md`](std-signals-library.md) and `std-science-*` must `?`/`unwrap` them.

```vetra
$export: {
    AssumeA, SolveOptions, LinAlgDiagnostics, ConditioningTools, MatrixFunctions, SvdDriver,
    KrylovOptions, KrylovInfo, EigsWhich, ArpackMode, EigsOptions, SparseLinalgSolversEx, SparseDirectBackend,
    PreconditionerFactory, AmgOptions, AmgHierarchy
};
```

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `eigen_catalog_lookup` | structured matrix | spectrum | `NotStructured` | numeric eigensolver | [eigen](../../adv-math-calc/math/linear-algebra/eigen/eigen.md) |
| `matrix_identity` | expr | simplified | `ShapeError` | none | [matrix](../../adv-math-calc/math/linear-algebra/matrix/matrix.md) |
| `smith_normal_form`, `gf_solve` | int/GF matrix | form | `NotRing` | none | [discrete-linear-algebra](../../adv-math-calc/discrete/math/discrete-linear-algebra/) |


## Additional source libraries: linear algebra native (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `DBCSR` | distributed block compressed sparse matrices | sparse matrices of the linalg tensors module |
| `librsb` | recursive sparse blocks | sparse matrices of the linalg tensors module |
