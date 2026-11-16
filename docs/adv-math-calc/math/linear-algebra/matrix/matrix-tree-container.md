# MATRIX TREE CONTAINER — `MatrixTree` (`$std::tree::matrix`) : A FROZEN MATRIX OPERATIONS, INVERSIONS & DECOMPOSITIONS TREE OVER `matrix.md`

- **NOTE**: New **sub-namespace member** `$std::tree::matrix` of the **`std-graph-tree`** package (`$default` scope), part of the `adv-math-calc` tree suite.
- **NOTE**: Its leaves are **exactly the 1007 entries** of [`matrix.md`](./matrix.md) (276 table rows + 731 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a matrix operation, inversion, block Schur complement, decomposition (LU, Cholesky, QR, SVD, Polar, Moore-Penrose), matrix exponential, or matrix derivative, what is the exact formula, condition, and complexity?"*

```mermaid
flowchart LR
    CAT["matrix.md<br/>(1007 entries)"] --> BLD["MatrixTreeBuilder"] --> BIN[".vmat (mmap, CRC32C)"] --> TREE["MatrixTree"] --> EMIT["MatrixEmitter / LUSVDDecomposer"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **13 Parts**, **36 Chapters**, **45 Groups**, **1007 Leaves** (731 rules + 276 rows), **95 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **16794 B (~16.4 KiB)**; Cold (Tier 4) = 16N: 16112 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: MatrixKind : u8 { BasicOp = 0, InverseFormula = 1, DeterminantRank = 2, SpecialMatrixClass = 3, Decomposition = 4, KroneckerTensor = 5, MatrixExpLog = 6, MatrixCalculus = 7 }
$struct: MatrixLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: MatrixBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: MatrixLeafCold { u32 lhs_str_off; u32 rhs_str_off; u32 source_line; u16 flags; u8 domain_tag; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, EMISSION & `.vmat` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`MatrixEpochGuard`); `.vmat` magic `"VMAT"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8291..E8298`)
```vetra
$struct: $state_mattree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_mattree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_mattree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_mattree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_mattree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_mattree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_mattree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "matrix_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_mattree_empty;
    $transition: ($from <- &$state_mattree_empty,          $to <- &$state_mattree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_mattree_ingesting; }
    $transition: ($from <- &$state_mattree_ingesting,      $to <- &$state_mattree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_mattree_canonicalizing; }
    $transition: ($from <- &$state_mattree_canonicalizing, $to <- &$state_mattree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_mattree_phf_building; }
    $transition: ($from <- &$state_mattree_phf_building,   $to <- &$state_mattree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_mattree_frozen_ready; }
    $transition: ($from <- &$state_mattree_empty,          $to <- &$state_mattree_mmap_readonly,  $guard <- (bin_opened == true))             { $current_state <- &$state_mattree_mmap_readonly; }
    $transition: ($from <- &$state_mattree_mmap_readonly,  $to <- &$state_mattree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_mattree_corrupted; }
}
$struct: MatrixRuleNotFound        { u32 code <- 8291u; str error_id <- "E8291"; str head; str message; }
$struct: MatrixDomainViolation     { u32 code <- 8292u; str error_id <- "E8292"; u32 leaf; str detail; str message; }
$struct: MatrixCatalogCorruptError { u32 code <- 8298u; str error_id <- "E8298"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, MatrixKind },
    $struct: { MatrixLeafHot, MatrixBranchRecord, MatrixLeafCold,
               $state_mattree_empty, $state_mattree_ingesting, $state_mattree_canonicalizing, $state_mattree_phf_building, $state_mattree_frozen_ready, $state_mattree_mmap_readonly, $state_mattree_corrupted,
               MatrixRuleNotFound, MatrixDomainViolation, MatrixCatalogCorruptError },
    $stmac:  { matrix_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`eigen.md`](../eigen/eigen.md), [`solve.md`](../../algebra/solve/solve.md), [`matrix.md`](./matrix.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (Algebraic Ops, Determinants, Inverses, Special Matrices & Decompositions)** | 0 | 27 | 27 |
| P01.C01 | Core Matrix Laws & Inversion Theorems | 0 | 12 | 12 |
| P01.C02 | Matrix Operations & Decompositions Table | 12 | 27 | 15 |
| **P02** | **KRONECKER/HADAMARD PRODUCTS, MATRIX FUNCTIONS, KRYLOV SOLVERS & MATRIX CALCULUS** | 27 | 40 | 13 |
| P02.C01 | Advanced Matrix Theorems | 27 | 32 | 5 |
| P02.C02 | Advanced Matrix Table | 32 | 40 | 8 |
| **P03** | **MATRIX TYPES & CLASSES** | 40 | 145 | 105 |
| P03.C01 | Matrix Types Table (A in F**(m x n) with F = R or C; square means m = n) | 40 | 145 | 105 |
| **P04** | **DETERMINANTS** | 145 | 218 | 73 |
| P04.C01 | Determinant Properties and Formulas | 145 | 218 | 73 |
| **P05** | **TRACE, RANK, SUBSPACES & INVERSE FORMULAS** | 218 | 306 | 88 |
| P05.C01 | Trace Identities | 218 | 238 | 20 |
| P05.C02 | Rank Identities and Inequalities | 238 | 260 | 22 |
| P05.C03 | Subspaces | 260 | 275 | 15 |
| P05.C04 | Inverse Formulas and Updates | 275 | 306 | 31 |
| **P06** | **PSEUDOINVERSE & LEAST SQUARES** | 306 | 342 | 36 |
| P06.C01 | Moore-Penrose Pseudoinverse | 306 | 342 | 36 |
| **P07** | **MATRIX DECOMPOSITIONS** | 342 | 409 | 67 |
| P07.C01 | Matrix Decompositions Table (existence / uniqueness / cost; m x n, n x n square as stated; flops leading order) | 342 | 409 | 67 |
| **P08** | **MATRIX FUNCTIONS** | 409 | 473 | 64 |
| P08.C01 | Matrix Function Definitions and Formulas (A in C**(n x n), f analytic on a neighbourhood of sigma(A) unless stated) | 409 | 473 | 64 |
| **P09** | **NORMS, INEQUALITIES & ORDER** | 473 | 541 | 68 |
| P09.C01 | Vector and Matrix Norms | 473 | 541 | 68 |
| **P10** | **MATRIX PRODUCTS, VEC IDENTITIES & MATRIX EQUATIONS** | 541 | 603 | 62 |
| P10.C01 | Products and vec Identities | 541 | 572 | 31 |
| P10.C02 | Matrix Equations Table | 572 | 603 | 31 |
| **P11** | **MATRIX GROUPS, LIE ALGEBRAS & EXPONENTIAL MAP** | 603 | 653 | 50 |
| P11.C01 | Matrix Groups and Lie Algebras Table | 603 | 653 | 50 |
| **P12** | **NUMERICAL LINEAR ALGEBRA: CONDITIONING, SOLVERS, COMPLEXITY** | 653 | 713 | 60 |
| P12.C01 | Conditioning, Error Analysis and Sparse Formats | 653 | 671 | 18 |
| P12.C02 | Iterative Solvers and Preconditioning | 671 | 698 | 27 |
| P12.C03 | Complexity of Matrix Operations | 698 | 713 | 15 |
| **P13** | **RANDOMIZED LINEAR ALGEBRA, STATISTICS, QUANTUM & MACHINE LEARNING MATRICES** | 713 | 1007 | 294 |
| P13.C01 | Randomized Numerical Linear Algebra | 713 | 730 | 17 |
| P13.C02 | Statistics and Probability Matrices | 730 | 754 | 24 |
| P13.C03 | Quantum Information Matrices | 754 | 770 | 16 |
| P13.C04 | Machine Learning Matrices | 770 | 801 | 31 |
| P13.C05 | Matrix Fallback Selection and Diagnosis | 801 | 816 | 15 |
| P13.C06 | Factorization Selection, Pivoting and Growth | 816 | 835 | 19 |
| P13.C07 | Iterative Refinement and Mixed Precision Solvers | 835 | 850 | 15 |
| P13.C08 | Fast Matrix Multiplication and Communication Avoiding Algorithms | 850 | 871 | 21 |
| P13.C09 | Randomized Low-Rank, CUR, Interpolative and Sketch-and-Solve Methods | 871 | 891 | 20 |
| P13.C10 | Structured Matrices Displacement and Hierarchical Formats | 891 | 914 | 23 |
| P13.C11 | Matrix Functions Exponential Logarithm Root Sign and Krylov Methods | 914 | 939 | 25 |
| P13.C12 | Trace, Diagonal and Determinant Estimation | 939 | 953 | 14 |
| P13.C13 | Pseudoinverse, Rank-Deficient and Regularized Solves | 953 | 969 | 16 |
| P13.C14 | Kronecker, Tensor and Matrix Equation Fallbacks | 969 | 981 | 12 |
| P13.C15 | Interval, Verified and Certified Matrix Computation | 981 | 994 | 13 |
| P13.C16 | Floating Point Error Laws, Out of Core and Method Diagnostics | 994 | 1007 | 13 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `matrix.md`, 1166 lines, SHA-256 `1f34922c0151ae4c5db317d24c6370584bc0bfbeeb02600ede378700f144721d` |
| Table rows parsed | 276 |
| Rule lines parsed | 731 |
| **Leaves emitted below** | **1007** |
| Source pipe-lines accounted for | 302 = 276 rows + 731 rule rows + 6 header rows + 6 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1007 of 1007 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (Algebraic Ops, Determinants, Inverses, Special Matrices & Decompositions)  (leaves 0..26)


#### P01.C01 Core Matrix Laws & Inversion Theorems  (leaves 0..11, 12 leaves)

> Scope: Exhaustive catalog of matrix theory and matrix computation: operations (product, transpose/adjoint, trace, determinant, rank, four fundamental subspaces), matrix types and classes with defining properties (triangular, banded, sparse, symmetric, Hermitian, normal, orthogonal/unitary, PSD, M/Z-matrices, stochastic, nilpotent, idempotent, permutation, circulant, Toeplitz, Hankel, Vandermonde, Cauchy, Hilbert, Pascal, Hadamard, DFT, Householder, Givens, symplectic, Hamiltonian, Lorentz, Pauli, Gell-Mann, companion, Jordan, adjacency/Laplacian), determinant properties and closed forms, trace and rank identities, inverse formulas (adjugate, block, Woodbury, Sherman-Morrison, Neumann, Schur complement), Moore-Penrose pseudoinverse and least squares, decompositions with existence/uniqueness/cost (LU, Cholesky, LDL, QR, rank-revealing QR, SVD, eigendecomposition, Schur, Jordan, polar, Hessenberg, Takagi, CUR/ID, NMF, tensor pointers, Smith/Hermite normal forms), matrix functions (exp, log, sqrt, sign, powers, trigonometric, Cayley transform, Pade, scaling and squaring, Cauchy integral, Sylvester formula), norms and their equivalences, inequalities (Hadamard, Fischer, Minkowski, Oppenheim, Weyl, Golden-Thompson, Lieb, Araki-Lieb-Thirring, von Neumann, Young, Kantorovich, Schur product, Loewner order), Kronecker/Hadamard/Khatri-Rao products and vec identities, matrix equations (Sylvester, Lyapunov, Stein, Riccati, LMIs), matrix groups and Lie algebras (GL, SL, O, SO, U, SU, Sp, exponential map, BCH, Killing form), conditioning, floating-point error, sparse formats, iterative solvers (CG, MINRES, GMRES, BiCGSTAB) and preconditioning, complexity of matrix multiplication and factorizations, randomized numerical linear algebra, statistics and quantum matrices (covariance, precision, Wishart, Gaussian processes, density matrices, partial trace, channels), and machine-learning matrices (attention, LoRA, spectral norm, Jacobian/Hessian structure, K-FAC, Shampoo, Fisher, NTK).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `190caa6e` | `Rule` | `Matrix Multiplication` | `(A * B)_(ij) = sum_(k=1..p) A_(ik) * B_(kj); associative, distributive, non-commutative; (A*B)^T = B^T * A^T` |
| 1 | `16985c33` | `Rule` | `Conjugate Transpose (Hermitian Adjoint)` | `(A^H)_(ij) = conj(A_(ji)); (A*B)^H = B^H * A^H; (A^H)^(-1) = (A^(-1))^H` |
| 2 | `3b58207b` | `Rule` | `Trace Properties` | `tr(A) = sum A_(ii); linear; cyclic invariance tr(A*B*C) = tr(C*A*B) = tr(B*C*A)` |
| 3 | `9f7805e5` | `Rule` | `Determinant Properties` | `det(A*B) = det(A)*det(B); det(A^T) = det(A); det(c*A) = c**n * det(A); det(A^(-1)) = 1/det(A)` |
| 4 | `87bbad1f` | `Rule` | `Rank-Nullity Theorem` | `for m x n matrix A, rank(A) + nullity(A) = n; row rank = column rank` |
| 5 | `6072c3b1` | `Rule` | `Four Fundamental Subspaces (Strang)` | `C(A^T) perp N(A) in R**n; C(A) perp N(A^T) in R**m` |
| 6 | `1c2525b7` | `Rule` | `Invertibility Equivalence` | `A^(-1) exists <=> det(A) != 0 <=> rank(A) = n <=> N(A) = {0} <=> 0 not an eigenvalue` |
| 7 | `8e74b250` | `Rule` | `Adjugate Inverse Formula` | `A^(-1) = adj(A) / det(A) where adj(A)_(ij) = (-1)**(i+j) * det(M_(ji))` |
| 8 | `ce02b089` | `Rule` | `Cramer's Rule` | `solution of A*x = b (det A != 0) is x_i = det(A_i(b)) / det(A)` |
| 9 | `7a2f6c6c` | `Rule` | `Sherman-Morrison Rank-1 Inverse Update` | `(A + u*v^T)^(-1) = A^(-1) - (A^(-1)*u*v^T*A^(-1)) / (1 + v^T*A^(-1)*u)` |
| 10 | `c2f215e7` | `Rule` | `Woodbury Matrix Identity` | `(A + U*C*V)^(-1) = A^(-1) - A^(-1)*U*(C^(-1) + V*A^(-1)*U)^(-1)*V*A^(-1)` |
| 11 | `b4ad1d7c` | `Rule` | `Block Matrix Inversion (Schur Complement)` | `[A, B; C, D]^(-1) uses S = D - C*A^(-1)*B; det([A,B;C,D]) = det(A)*det(S)` |


#### P01.C02 Matrix Operations & Decompositions Table  (leaves 12..26, 15 leaves)

| ord | key | kind | expression | result / inverse / decomposition |
|---:|:---|:---|:---|:---|
| | | | **Explicit Inverses & Special Classes** | |
| 12 | `6c224633` | `Row` | `2x2 Matrix [a, b; c, d] inverse` | `(1 / (a*d - b*c)) * [d, -b; -c, a]` |
| 13 | `8578206b` | `Row` | `Diagonal diag(d_1, ..., d_n) inverse` | `diag(1/d_1, ..., 1/d_n) (all d_i != 0)` |
| 14 | `ea770972` | `Row` | `Orthogonal / Unitary Q (Q^T*Q = I or Q^H*Q = I)` | `Q^(-1) = Q^T (real) or Q^H (complex); norm-preserving, det = +-1 or abs(det)=1` |
| 15 | `a79893ba` | `Row` | `Symmetric Positive Definite (SPD) A = A^T > 0` | `x^T*A*x > 0 for x != 0; all pivots > 0, all eigenvalues > 0` |
| 16 | `3c275ba7` | `Row` | `Nilpotent N (N**k = 0)` | `(I - N)^(-1) = I + N + N**2 + ... + N**(k-1) (Neumann series terminates)` |
| 17 | `930a72ca` | `Row` | `Projection P (P**2 = P)` | `orthogonal projection onto C(A): P = A*(A^T*A)^(-1)*A^T` |
| 18 | `c69d6ec2` | `Row` | `Householder Reflector H = I - 2*v*v^T/(v^T*v)` | `symmetric, orthogonal, involutory: H = H^T = H^(-1), det(H) = -1` |
| 19 | `29b0b148` | `Row` | `Circulant matrix C (rows cyclic shifts of c)` | `diagonalized by DFT: C = F^(-1) * diag(F*c) * F; O(n log n) matvec & inverse` |
| 20 | `249f67c6` | `Row` | `Vandermonde matrix V_(ij) = x_i**(j-1)` | `det(V) = prod_(i<j) (x_j - x_i); invertible iff all x_i distinct` |
| | | | **Fundamental Decompositions** | |
| 21 | `ae3ceec2` | `Row` | `PLU Decomposition (Gaussian Elimination)` | `P*A = L*U (L unit lower, U upper triangular, P permutation); O((2/3)*n**3)` |
| 22 | `b71386d7` | `Row` | `Cholesky Decomposition (SPD A)` | `A = L*L^T (or L*D*L^T); unique lower triangular L with L_(ii) > 0; O((1/3)*n**3)` |
| 23 | `bbf7ee03` | `Row` | `QR Decomposition (Gram-Schmidt / Householder)` | `A = Q*R (Q orthogonal/unitary, R upper triangular); least-squares R*x = Q^T*b` |
| 24 | `7ddccc02` | `Row` | `Singular Value Decomposition (SVD)` | `A = U * Sigma * V^H (U, V unitary; Sigma = diag(sigma_1 >= ... >= sigma_r > 0))` |
| 25 | `fc48b174` | `Row` | `Moore-Penrose Pseudoinverse A^+` | `A^+ = V * Sigma^+ * U^H (minimum-norm least-squares solution x = A^+ * b)` |
| 26 | `fe61e95e` | `Row` | `Polar Decomposition` | `A = U * P (U unitary/orthogonal, P = sqrt(A^H*A) positive semidefinite)` |


### Part P02 — KRONECKER/HADAMARD PRODUCTS, MATRIX FUNCTIONS, KRYLOV SOLVERS & MATRIX CALCULUS  (leaves 27..39)


#### P02.C01 Advanced Matrix Theorems  (leaves 27..31, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 27 | `79bc94a6` | `Rule` | `Kronecker Product & Vec Identity` | `vec(A*X*B) = (B^T kron A)*vec(X); (A kron B)^(-1) = A^(-1) kron B^(-1); det(A kron B) = det(A)**m * det(B)**n` |
| 28 | `dd927650` | `Rule` | `Schur Product Theorem (Hadamard)` | `A, B positive semidefinite => Hadamard elementwise product A o B is positive semidefinite` |
| 29 | `3f54ade2` | `Rule` | `Condition Number & Sensitivity` | `kappa(A) = norm(A)*norm(A^(-1)) = sigma_max / sigma_min; relative error bound kappa(A)*eps` |
| 30 | `cca412ab` | `Rule` | `Strassen Fast Matrix Multiplication` | `recursive 7-subproduct block multiplication runs in O(n**(log_2 7)) ~ O(n**2.807)` |
| 31 | `6693ee49` | `Rule` | `Matrix Exponential & Lie Algebra` | `exp(A) = sum A**k / k!; det(exp(A)) = exp(tr(A)); exp(A+B) = exp(A)*exp(B) iff [A, B] = 0` |


#### P02.C02 Advanced Matrix Table  (leaves 32..39, 8 leaves)

| ord | key | kind | expression | identity / complexity / condition |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 32 | `aa36f15c` | `Row` | `Matrix exponential differential d(exp(A))` | `exp(A) * ((1 - e**(-ad_A)) / ad_A)(dA) (Duhamel / Lie derivative)` |
| 33 | `54b80c3a` | `Row` | `Inverse matrix derivative d(A**(-1))` | `-A**(-1) * (dA) * A**(-1)` |
| 34 | `536466f6` | `Row` | `Jacobi's formula (determinant derivative)` | `d(det(A)) = tr(adj(A) * dA) = det(A) * tr(A**(-1) * dA)` |
| 35 | `96a97ecd` | `Row` | `Log-determinant gradient (SPD X)` | `d/dX ln(det(X)) = X**(-1)` |
| 36 | `3b213965` | `Row` | `Trace gradients d/dX tr(A*X), d/dX tr(X^T*A*X)` | `A^T; (A + A^T)*X` |
| 37 | `c71ed7a2` | `Row` | `Conjugate Gradient (CG) for SPD A*x = b` | `exact in <= n steps in exact arithmetic; O(sqrt(kappa)) iterations to tolerance` |
| 38 | `2346fa94` | `Row` | `GMRES / BiCGSTAB for general nonsymmetric A*x = b` | `Krylov subspace min norm(A*x - b)_2 via Arnoldi process` |
| 39 | `d1b3d301` | `Row` | `Low-rank Eckart-Young-Mirsky best rank-k approx` | `argmin_(rank(B)<=k) norm(A - B)_(2,F) = sum_(i=1..k) sigma_i * u_i * v_i^H` |


### Part P03 — MATRIX TYPES & CLASSES  (leaves 40..144)


#### P03.C01 Matrix Types Table (A in F**(m x n) with F = R or C; square means m = n)  (leaves 40..144, 105 leaves)

| ord | key | kind | expression | defining property / key facts |
|---:|:---|:---|:---|:---|
| | | | **Shape and sparsity patterns** | |
| 40 | `b4e10768` | `Row` | `Square / rectangular matrix` | `m = n square, m != n rectangular (tall m > n, wide m < n); a square matrix defines a linear operator on F**n` |
| 41 | `5efa44e2` | `Row` | `Zero matrix 0` | `all entries 0; additive identity; rank 0` |
| 42 | `060b5e05` | `Row` | `Identity matrix I` | `I_(ij) = delta_(ij); A*I = I*A = A; det = 1; all eigenvalues 1` |
| 43 | `59c7e637` | `Row` | `Diagonal matrix` | `A_(ij) = 0 for i != j; products and inverses diagonal; det = prod d_i; eigenvalues d_i` |
| 44 | `b5c926ac` | `Row` | `Scalar matrix c*I` | `commutes with every matrix; center of the matrix algebra is the scalar matrices` |
| 45 | `f7f5c190` | `Row` | `Upper (lower) triangular` | `A_(ij) = 0 for i > j (i < j); closed under product and inverse; det = prod A_(ii); eigenvalues = diagonal` |
| 46 | `b96748b6` | `Row` | `Unit triangular` | `triangular with unit diagonal; det = 1; forms a group (unipotent)` |
| 47 | `72242b8a` | `Row` | `Strictly triangular` | `triangular with zero diagonal; nilpotent, N**n = 0` |
| 48 | `88e985fb` | `Row` | `Banded matrix (lower bandwidth p, upper bandwidth q)` | `A_(ij) = 0 if i - j > p or j - i > q; LU without pivoting preserves band; storage (p + q + 1)*n` |
| 49 | `b1d7fd0d` | `Row` | `Tridiagonal / bidiagonal / Hessenberg` | `bandwidth (1, 1) / one nonzero off-diagonal / A_(ij) = 0 for i > j + 1 (upper Hessenberg); Thomas algorithm solves tridiagonal systems in O(n)` |
| 50 | `4c1f473a` | `Row` | `Block diagonal / block triangular` | `diag(A_1, ..., A_k); det = prod det A_i; inverse blockwise` |
| 51 | `3293266c` | `Row` | `Sparse matrix` | `nnz(A) << m*n; stored as COO, CSR, CSC, ELL, DIA or block formats; matvec costs O(nnz)` |
| 52 | `4e9e9569` | `Row` | `Dense matrix` | `most entries nonzero; storage m*n` |
| 53 | `187afe57` | `Row` | `Low-rank matrix` | `rank(A) = r << min(m, n); A = U*V^T with U in F**(m x r), V in F**(n x r); storage r*(m + n)` |
| 54 | `209e47f9` | `Row` | `Symmetric matrix` | `A = A^T (real); real eigenvalues, orthogonal eigenvectors; n*(n + 1)/2 free parameters` |
| 55 | `31b56cb8` | `Row` | `Skew-symmetric matrix` | `A^T = -A; zero diagonal; n*(n - 1)/2 free parameters; x^T*A*x = 0; det = 0 for odd n; eigenvalues purely imaginary` |
| 56 | `f66900a3` | `Row` | `Hermitian matrix` | `A = A^H; real diagonal; real eigenvalues; n**2 real parameters` |
| 57 | `eaced246` | `Row` | `Skew-Hermitian matrix` | `A^H = -A; imaginary diagonal; i*A is Hermitian; eigenvalues purely imaginary` |
| 58 | `2dc47a5f` | `Row` | `Normal matrix` | `A*A^H = A^H*A; unitarily diagonalizable; includes Hermitian, skew-Hermitian, unitary, circulant` |
| 59 | `5044468f` | `Row` | `Orthogonal matrix` | `Q^T*Q = I (Q real); columns orthonormal; Q^(-1) = Q^T; det = +-1; preserves 2-norm and inner products; group O(n)` |
| 60 | `0d3e0bce` | `Row` | `Unitary matrix` | `U^H*U = I; abs(det) = 1; eigenvalues on the unit circle; group U(n)` |
| 61 | `5183f9d5` | `Row` | `Special orthogonal / special unitary` | `det = 1: SO(n), SU(n); proper rotations` |
| 62 | `0e5d7f19` | `Row` | `Isometry / semi-unitary` | `Q^H*Q = I_n with m >= n; preserves norms; Q*Q^H is an orthogonal projector` |
| 63 | `354f848d` | `Row` | `Positive definite (PD)` | `A = A^H, x^H*A*x > 0 for x != 0; equivalently all eigenvalues > 0, all leading minors > 0, A = B^H*B with B invertible, unique Cholesky` |
| 64 | `fdf096f2` | `Row` | `Positive semidefinite (PSD)` | `A = A^H, x^H*A*x >= 0; eigenvalues >= 0; all principal minors >= 0; A = B^H*B; Gram matrices` |
| 65 | `87225a13` | `Row` | `Negative (semi)definite / indefinite` | `-A is PD (PSD) / both signs of x^H*A*x occur; inertia (n_+, n_-, n_0)` |
| 66 | `167db06d` | `Row` | `Positive matrix / nonnegative matrix` | `entrywise A > 0 / A >= 0 (not the same as PD); Perron-Frobenius applies` |
| 67 | `e89b0d19` | `Row` | `Z-matrix` | `off-diagonal entries <= 0 (A_(ij) <= 0 for i != j)` |
| 68 | `114d2c52` | `Row` | `M-matrix` | `Z-matrix A = s*I - B with B >= 0 and s >= rho(B); nonsingular M-matrix iff s > rho(B) iff A**(-1) >= 0 iff all eigenvalues have positive real part; equivalently all principal minors positive` |
| 69 | `3578e46d` | `Row` | `Metzler matrix` | `off-diagonal entries >= 0 (negative of a Z-matrix); e**(t*A) >= 0 for t >= 0` |
| 70 | `bed0c1bc` | `Row` | `Diagonally dominant (row)` | `abs(A_(ii)) >= sum_(j != i) abs(A_(ij)); strict dominance implies nonsingular (Levy-Desplanques)` |
| 71 | `311d93b8` | `Row` | `Stochastic (row-stochastic) matrix` | `A >= 0, A*1 = 1; every row a probability vector; product of stochastic is stochastic; rho = 1` |
| 72 | `ef279ab4` | `Row` | `Doubly stochastic matrix` | `A >= 0, A*1 = 1 and 1^T*A = 1^T; convex hull of permutation matrices (Birkhoff-von Neumann)` |
| 73 | `ae520369` | `Row` | `Substochastic matrix` | `A >= 0 with row sums <= 1; I - A is an M-matrix if irreducible and some row sum < 1` |
| 74 | `e04badac` | `Row` | `Irreducible matrix` | `not permutation-similar to block upper triangular; strongly connected digraph; Perron root simple` |
| 75 | `a588d8d3` | `Row` | `Primitive matrix` | `nonnegative and A**k > 0 for some k; irreducible and aperiodic; exponent at most (n - 1)**2 + 1 (Wielandt)` |
| 76 | `250f69f5` | `Row` | `Nilpotent matrix` | `N**k = 0 for some k; all eigenvalues 0; index <= n; I - N invertible with (I - N)**(-1) = I + N + ... + N**(k-1)` |
| 77 | `8cb3810b` | `Row` | `Idempotent matrix` | `E**2 = E; eigenvalues 0, 1; rank(E) = tr(E); I - E also idempotent; projector (orthogonal iff E = E^H)` |
| 78 | `31cc83d7` | `Row` | `Involutory matrix` | `S**2 = I; eigenvalues +-1; (I + S)/2 is idempotent; reflections` |
| 79 | `44129904` | `Row` | `Unipotent matrix` | `A - I nilpotent; all eigenvalues 1` |
| 80 | `0db7fb02` | `Row` | `Orthogonal projector` | `P = P^2 = P^H; eigenvalues 0, 1; P = Q*Q^H for orthonormal basis Q of range` |
| 81 | `12fd786e` | `Row` | `Permutation matrix` | `exactly one 1 in each row and column; orthogonal, P**(-1) = P^T; product of permutations; det = sign of the permutation` |
| 82 | `156dd1e5` | `Row` | `Signed permutation / monomial matrix` | `one nonzero per row and column; product of permutation and diagonal` |
| 83 | `6c6b8196` | `Row` | `Exchange (reversal) matrix J` | `ones on the antidiagonal; J**2 = I; J*A*J reverses rows and columns` |
| 84 | `296ce947` | `Row` | `Cyclic shift matrix` | `permutation matrix of an n-cycle; generator of circulants; eigenvalues are n-th roots of unity` |
| 85 | `6bd4be19` | `Row` | `Circulant matrix` | `each row a cyclic shift of the previous; C = sum c_k*S**k; diagonalized by the DFT; commutative algebra` |
| 86 | `00b89801` | `Row` | `Toeplitz matrix` | `A_(ij) = t_(i-j) constant along diagonals; matvec in O(n log n) via embedding in a circulant; displacement rank 2` |
| 87 | `1f8f50b5` | `Row` | `Hankel matrix` | `A_(ij) = h_(i+j) constant along antidiagonals; H = T*J for a Toeplitz T; moment matrices` |
| 88 | `7cecf7db` | `Row` | `Vandermonde matrix` | `V_(ij) = x_i**(j-1); det = prod_(i<j) (x_j - x_i); polynomial interpolation` |
| 89 | `c68da8b7` | `Row` | `Cauchy matrix` | `C_(ij) = 1/(x_i - y_j) (x_i != y_j); det = prod_(i<j) (x_j - x_i)*(y_i - y_j)/prod_(i,j) (x_i - y_j); displacement rank 1` |
| 90 | `019883c0` | `Row` | `Hilbert matrix` | `H_(ij) = 1/(i + j - 1); SPD, Hankel and Cauchy-like; ill-conditioned (kappa_2 ~ e**(3.5*n))` |
| 91 | `d46a6aec` | `Row` | `Pascal matrix` | `P_(ij) = C(i + j - 2, i - 1); P = L*L^T with lower Pascal L; det = 1` |
| 92 | `cd97d078` | `Row` | `Hadamard matrix` | `entries +-1 with H*H^T = n*I; exists for n = 1, 2, 4k (Hadamard conjecture); Sylvester construction H_(2n) = [H, H; H, -H]` |
| 93 | `18d3f326` | `Row` | `Conference matrix` | `symmetric (or skew) with zero diagonal, +-1 off-diagonal, C*C^T = (n - 1)*I` |
| 94 | `c1fd4a78` | `Row` | `DFT matrix` | `F_(jk) = w**(j*k)/sqrt(n), w = e**(-2*pi*i/n); unitary, symmetric, F**4 = I; FFT multiplies in O(n log n)` |
| 95 | `5e1eebaf` | `Row` | `Householder reflector` | `H = I - 2*v*v^H/(v^H*v); Hermitian, unitary, involutory; reflects across hyperplane v perp; det = -1` |
| 96 | `558ef9a1` | `Row` | `Givens rotation` | `G(i, j, theta) = identity except [c, s; -s, c] in rows/columns i, j, c = cos(theta), s = sin(theta); orthogonal; zeroes one entry` |
| 97 | `756c917e` | `Row` | `Elementary matrix` | `I + u*v^T (rank-one perturbation of I) or row-operation matrix (swap, scale, add); inverse by Sherman-Morrison` |
| 98 | `1d1b3adc` | `Row` | `Gauss transform (elementary lower)` | `I - l*e_k^T with l_i = 0 for i <= k; inverse I + l*e_k^T; product of Gauss transforms yields L` |
| 99 | `c3ac3a7c` | `Row` | `Companion matrix` | `C(p) with 1's on subdiagonal and last column -a_0, ..., -a_(n-1); char poly p; Frobenius` |
| 100 | `a6e1e280` | `Row` | `Jordan block` | `J_m(lambda) = lambda*I + N; single eigenvalue, one eigenvector` |
| 101 | `949200d1` | `Row` | `Symplectic matrix` | `M**T*J*M = J with J = [0, I; -I, 0]; det = 1; spectrum closed under lambda -> 1/lambda; group Sp(2n)` |
| 102 | `e66a3196` | `Row` | `Hamiltonian matrix` | `(J*A)^T = J*A, equivalently A^T*J + J*A = 0; spectrum symmetric under lambda -> -lambda; Lie algebra sp(2n); A = [A, G; Q, -A^T] with G, Q symmetric` |
| 103 | `32455dc7` | `Row` | `Skew-Hamiltonian matrix` | `(J*W) skew-symmetric; eigenvalues have even multiplicity` |
| 104 | `0a14ed2a` | `Row` | `Lorentz matrix` | `L^T*eta*L = eta with eta = diag(-1, 1, 1, 1) (or diag(1, -1, -1, -1)); group O(3, 1); boosts have eigenvalues e**(+-phi), 1, 1` |
| 105 | `4d77189c` | `Row` | `Pseudo-orthogonal matrix` | `M^T*G*M = G with signature G = diag(I_p, -I_q); group O(p, q)` |
| 106 | `4257e1de` | `Row` | `Pauli matrices` | `sigma_x, sigma_y, sigma_z Hermitian, unitary, traceless, squares I; sigma_x*sigma_y = i*sigma_z` |
| 107 | `9e90392a` | `Row` | `Gell-Mann matrices` | `eight traceless Hermitian 3x3 generators of su(3) with tr(lambda_a*lambda_b) = 2*delta_(ab)` |
| 108 | `5ca2c041` | `Row` | `Dirac gamma matrices` | `4x4 with {gamma_mu, gamma_nu} = 2*eta_(mu nu)*I (Clifford algebra)` |
| 109 | `fecc4374` | `Row` | `Adjacency matrix` | `A_(ij) = 1 if edge (i, j) else 0; symmetric for undirected graphs; (A**k)_(ij) counts walks of length k` |
| 110 | `13e413b0` | `Row` | `Degree matrix` | `D = diag(d_i) with d_i = sum_j A_(ij) (row sums of A)` |
| 111 | `b27a3a33` | `Row` | `Laplacian matrix` | `L = D - A; symmetric PSD with L*1 = 0; x^T*L*x = sum_((i,j) in E) (x_i - x_j)**2` |
| 112 | `b0b47a98` | `Row` | `Incidence matrix` | `B in R**(n x m) oriented node-edge; L = B*B^T; rank n - c for c components` |
| 113 | `b686747d` | `Row` | `Normalized Laplacian` | `L_sym = I - D**(-1/2)*A*D**(-1/2); eigenvalues in [0, 2]` |
| 114 | `4e7be2ab` | `Row` | `Gram matrix` | `G_(ij) = <x_i, x_j>; PSD; rank = dim span` |
| 115 | `439a9d11` | `Row` | `Covariance matrix` | `Sigma = E[(X - mu)*(X - mu)^T]; symmetric PSD` |
| 116 | `b8b45992` | `Row` | `Correlation matrix` | `unit diagonal PSD matrix with entries in [-1, 1]` |
| 117 | `7af9d7ec` | `Row` | `Precision (concentration) matrix` | `Theta = Sigma**(-1); zero entry <=> conditional independence for Gaussians` |
| 118 | `1bf612ca` | `Row` | `Distance matrix (Euclidean)` | `D_(ij) = norm(x_i - x_j)**2; -J*D*J/2 is PSD (classical MDS) with J = I - 11^T/n` |
| 119 | `b9392246` | `Row` | `Kernel / Mercer matrix` | `K_(ij) = k(x_i, x_j) with k positive definite kernel; PSD` |
| 120 | `0833f1ce` | `Row` | `Density matrix` | `rho Hermitian PSD with tr(rho) = 1` |
| 121 | `14d2b378` | `Row` | `Markov generator (rate matrix)` | `Q with non-negative off-diagonal, row sums 0; e**(t*Q) stochastic` |
| 122 | `59050554` | `Row` | `Moment matrix` | `M_(ij) = E[X**(i+j)]; Hankel PSD` |
| 123 | `4604963b` | `Row` | `Fisher information matrix` | `I(theta) = E[grad log p * grad log p^T]; symmetric PSD` |
| 124 | `e398e0dd` | `Row` | `Hessian matrix` | `H_(ij) = d**2 f/(dx_i dx_j); symmetric when f is C**2` |
| 125 | `08cbdc9d` | `Row` | `Jacobian matrix` | `J_(ij) = d f_i/d x_j; derivative of a vector map; chain rule J_(g o f) = J_g*J_f` |
| 126 | `903eb5c1` | `Row` | `Wronskian / Alternant matrices` | `entries f_j**(i-1) (derivatives) / g_j(x_i) generalizing Vandermonde` |
| 127 | `17e6fd0b` | `Row` | `Sylvester matrix of two polynomials` | `(m + n) x (m + n) coefficient matrix; det = resultant; zero iff common root` |
| 128 | `383c403f` | `Row` | `Bezout matrix` | `symmetric matrix of the Bezoutian of two polynomials; det proportional to the resultant` |
| 129 | `271c86cc` | `Row` | `Totally positive matrix` | `all minors > 0; Vandermonde with 0 < x_1 < ... < x_n, Pascal, Cauchy with ordered positive nodes; eigenvalues positive and simple (Gantmacher-Krein)` |
| 130 | `099caf1f` | `Row` | `Stieltjes matrix` | `symmetric positive definite M-matrix; discrete Laplacians are Stieltjes` |
| 131 | `284e1f23` | `Row` | `P-matrix` | `all principal minors positive; includes PD and nonsingular M-matrices` |
| 132 | `62d8c1f4` | `Row` | `Hurwitz stable matrix` | `all eigenvalues have Re < 0; Schur stable if rho < 1` |
| 133 | `30bf64bb` | `Row` | `Block Toeplitz with Toeplitz blocks (BTTB)` | `2D convolution matrices; matvec via 2D FFT in O(N log N)` |
| 134 | `6781d3be` | `Row` | `Kronecker-structured matrix` | `A kron B; matvec (A kron B)*vec(X) = vec(B*X*A^T) costs less than forming the product` |
| 135 | `ea242a69` | `Row` | `Arrowhead matrix` | `nonzero only on diagonal, last row and last column; LU/Cholesky have no fill with the right ordering` |
| 136 | `cd8d34d3` | `Row` | `Bordered matrix` | `[A, b; c^T, d]; block inverse via Schur complement` |
| 137 | `2ae37899` | `Row` | `Quaternion matrix representation` | `q = a + b*i + c*j + d*k maps to a 2x2 complex or 4x4 real matrix; unit quaternions form SU(2)` |
| 138 | `ca4b068b` | `Row` | `Rotation matrix in 2D` | `R(theta) = [cos(theta), -sin(theta); sin(theta), cos(theta)]; SO(2); R(a)*R(b) = R(a + b)` |
| 139 | `e7a1b5b8` | `Row` | `Rotation matrix in 3D (axis-angle, Rodrigues)` | `R = I + sin(theta)*K + (1 - cos(theta))*K**2 with K the cross-product matrix of the unit axis` |
| 140 | `06f2731c` | `Row` | `Cross-product matrix [u]_x` | `skew-symmetric with [u]_x*v = u x v; ([u]_x)**3 = -norm(u)**2*[u]_x` |
| 141 | `0913c204` | `Row` | `Euler / elementary rotations` | `R_x(a), R_y(a), R_z(a) in SO(3); composition order matters (noncommutative)` |
| 142 | `c7f0b9bd` | `Row` | `Reflection matrix` | `I - 2*n*n^T for unit normal n; symmetric, orthogonal, det = -1` |
| 143 | `e91f3cd3` | `Row` | `Shear matrix` | `I + t*e_i*e_j^T (i != j); det = 1, unipotent, inverse I - t*e_i*e_j^T` |
| 144 | `f83e39ea` | `Row` | `Weyl-Heisenberg clock and shift matrices` | `X = cyclic shift, Z = diag(1, w, ..., w**(n-1)), w = e**(2*pi*i/n): Z*X = w*X*Z, X**n = Z**n = I; unitary, generalize Pauli x and z` |


### Part P04 — DETERMINANTS  (leaves 145..217)


#### P04.C01 Determinant Properties and Formulas  (leaves 145..217, 73 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 145 | `4582e273` | `Rule` | `Determinant Definition (Leibniz)` | `det(A) = sum over permutations sigma in S_n of sgn(sigma)*prod_(i=1..n) A_(i,sigma(i)); n! terms` |
| 146 | `925e13d1` | `Rule` | `Determinant Axioms` | `det is the unique function that is multilinear in rows, alternating (zero if two rows are equal) and normalized det(I) = 1` |
| 147 | `c1f87c01` | `Rule` | `Row Operations` | `swapping two rows multiplies det by -1; scaling a row by c multiplies det by c; adding a multiple of one row to another leaves det unchanged (same for columns)` |
| 148 | `1431b820` | `Rule` | `Multiplicativity` | `det(A*B) = det(A)*det(B) for square A, B of the same size; det(A**k) = det(A)**k; det(A**(-1)) = 1/det(A)` |
| 149 | `5f9a4810` | `Rule` | `Transpose and Adjoint` | `det(A^T) = det(A); det(A^H) = conj(det(A)); det(conj(A)) = conj(det(A))` |
| 150 | `b6c42f59` | `Rule` | `Scalar Multiple` | `det(c*A) = c**n*det(A) for A n x n` |
| 151 | `8d4abf0f` | `Rule` | `Triangular and Block Triangular` | `det = product of diagonal entries; det([A, B; 0, D]) = det(A)*det(D) for square diagonal blocks` |
| 152 | `f711d909` | `Rule` | `Determinant and Invertibility` | `det(A) != 0 <=> A invertible <=> rows (columns) linearly independent <=> rank n <=> 0 not an eigenvalue` |
| 153 | `9c1dd652` | `Rule` | `Determinant as Volume` | `abs(det(A)) = volume of the parallelepiped spanned by the columns of A = prod_i sigma_i(A)` |
| 154 | `3d2a29e9` | `Rule` | `Determinant and Eigenvalues` | `det(A) = prod lambda_i (with algebraic multiplicity); det(e**A) = e**(tr(A)); det(I + t*A) = prod (1 + t*lambda_i)` |
| 155 | `a39c60ad` | `Rule` | `Determinant of Orthogonal / Unitary` | `det(Q) = +-1 for orthogonal Q; abs(det(U)) = 1 for unitary U` |
| 156 | `14009dba` | `Rule` | `Laplace (Cofactor) Expansion` | `det(A) = sum_(j=1..n) (-1)**(i+j)*A_(ij)*M_(ij) along row i; likewise along any column; M_(ij) = minor (determinant after deleting row i and column j)` |
| 157 | `c0e5edf2` | `Rule` | `Cofactor and Adjugate` | `C_(ij) = (-1)**(i+j)*M_(ij), adj(A) = C^T, A*adj(A) = adj(A)*A = det(A)*I` |
| 158 | `0758408b` | `Rule` | `Adjugate Properties` | `det(adj(A)) = det(A)**(n-1); adj(A*B) = adj(B)*adj(A); adj(adj(A)) = det(A)**(n-2)*A (n >= 2); adj(c*A) = c**(n-1)*adj(A)` |
| 159 | `484e4381` | `Rule` | `Rank of Adjugate` | `rank(adj(A)) = n if rank A = n, 1 if rank A = n - 1, 0 if rank A <= n - 2` |
| 160 | `ee274bcf` | `Rule` | `Cauchy-Binet Formula` | `for A in F**(m x n), B in F**(n x m), m <= n: det(A*B) = sum over m-subsets S of {1..n} of det(A[:, S])*det(B[S, :]); zero if m > n` |
| 161 | `9ebac06d` | `Rule` | `Cauchy-Binet Application (Gram)` | `det(A^T*A) = sum over S of det(A[S, :])**2 (A is n x m, n >= m)` |
| 162 | `54c18477` | `Rule` | `Sylvester Determinant Identity` | `det(I_m + A*B) = det(I_n + B*A) for A m x n, B n x m` |
| 163 | `191cf2b9` | `Rule` | `Matrix Determinant Lemma` | `det(A + u*v^T) = det(A)*(1 + v^T*A**(-1)*u) for invertible A; generalized det(A + U*W*V^T) = det(W**(-1) + V^T*A**(-1)*U)*det(W)*det(A)` |
| 164 | `7fcb0d38` | `Rule` | `Rank-One Update of Identity` | `det(I + u*v^T) = 1 + v^T*u; det(I - u*u^T) = 1 - norm(u)**2` |
| 165 | `35e36831` | `Rule` | `Schur Complement Determinant` | `det([A, B; C, D]) = det(A)*det(D - C*A**(-1)*B) if A invertible; = det(D)*det(A - B*D**(-1)*C) if D invertible` |
| 166 | `bdecc1ca` | `Rule` | `Block Determinant with Commuting Blocks` | `if C*D = D*C then det([A, B; C, D]) = det(A*D - B*C); if A*C = C*A then det(A*D - C*B)` |
| 167 | `7aea7a02` | `Rule` | `Determinant of Block Anti-Diagonal` | `det([0, B; C, 0]) = (-1)**n*det(B)*det(C) for n x n blocks B, C` |
| 168 | `810bc004` | `Rule` | `Determinant of [A, B; -B, A] (real)` | `det = det(A + i*B)*det(A - i*B) = abs(det(A + i*B))**2` |
| 169 | `ce91e4d8` | `Rule` | `Determinant of Kronecker Product` | `det(A kron B) = det(A)**n*det(B)**m for A m x m, B n x n` |
| 170 | `f03181b8` | `Rule` | `Determinant of Hadamard-type Bound` | `abs(det(A)) <= prod_i norm(a_i)_2 (columns a_i); equality iff columns orthogonal (or a zero column)` |
| 171 | `a3ad52b5` | `Rule` | `Hadamard Inequality (PD)` | `A Hermitian PD => det(A) <= prod_i A_(ii) with equality iff A diagonal` |
| 172 | `2f4f7ef2` | `Rule` | `Fischer Inequality` | `det([A, B; B^H, D]) <= det(A)*det(D) for PD block matrices` |
| 173 | `3ec73e7d` | `Rule` | `Minkowski Determinant Inequality` | `A, B PSD n x n: det(A + B)**(1/n) >= det(A)**(1/n) + det(B)**(1/n)` |
| 174 | `80829fe7` | `Rule` | `Determinant Concavity: A` | `log(det(A)) is concave on PD matrices; A -> det(A)**(1/n) is concave on PSD matrices` |
| 175 | `81656573` | `Rule` | `Oppenheim Inequality` | `A, B PSD => det(A o B) >= det(A)*prod_i B_(ii); in particular det(A o B) >= det(A)*det(B)` |
| 176 | `ecc7a19a` | `Rule` | `Ostrowski-Taussky Inequality` | `if the Hermitian part H = (A + A^H)/2 of A is positive definite then det(H) <= abs(det(A))` |
| 177 | `990082ee` | `Rule` | `Characteristic Polynomial and Determinant` | `det(A - t*I) = (-1)**n*(t**n - tr(A)*t**(n-1) + ... + (-1)**n*det(A))` |
| 178 | `cb7c49e2` | `Rule` | `Jacobi's Complementary Minor Theorem` | `minor of A**(-1) at rows I, columns J equals (-1)**(sum I + sum J)*det(A[J^c, I^c])/det(A)` |
| 179 | `708ed2bd` | `Rule` | `Sylvester's Determinant Identity (Desnanot-Jacobi)` | `det(A)*det(A_(1n)^(1n)) = det(A_1^1)*det(A_n^n) - det(A_1^n)*det(A_n^1) (A_i^j = A with row i and column j deleted)` |
| 180 | `d96dcb12` | `Rule` | `Dodgson Condensation` | `compute determinant by repeatedly forming 2x2 connected minors and dividing by the interior of the previous step (from Desnanot-Jacobi); fails if interior entries vanish` |
| 181 | `b2c2d8ca` | `Rule` | `Gaussian Elimination Determinant` | `det(A) = (-1)**s*prod u_ii for P*A = L*U with s row swaps; O(n**3)` |
| 182 | `e4101bf2` | `Rule` | `Determinant via LU/Cholesky/QR` | `det(A) = det(P)*prod u_ii; det(A) = prod l_ii**2 for Cholesky A = L*L^T; abs(det(A)) = prod abs(r_ii) for QR; log-det = 2*sum log l_ii for numerical stability` |
| 183 | `8a777488` | `Rule` | `Determinant Complexity` | `same as matrix multiplication, O(n**omega) (Bunch-Hopcroft); division-free O(n**4) (Berkowitz) or O(n**(omega+1))` |
| 184 | `8c216a9d` | `Rule` | `Berkowitz / Samuelson Algorithm` | `division-free determinant via Toeplitz matrices of principal submatrices, O(n**4) ring operations` |
| 185 | `087233e5` | `Rule` | `Permanent` | `per(A) = sum over sigma of prod A_(i,sigma(i)) (no signs); not multiplicative; #P-complete (Valiant); per(A) = (1/2**(n-1))*sum over sign vectors delta with delta_1 = 1 of (prod_i delta_i)*prod_j sum_i delta_i*A_(ij) (Glynn), O(2**n * n)` |
| 186 | `84321e34` | `Rule` | `Van der Waerden Conjecture (Egorychev-Falikman)` | `doubly stochastic A in R**(n x n) has per(A) >= n!/n**n with equality iff all entries 1/n` |
| 187 | `b5b11fb2` | `Rule` | `Pfaffian` | `for skew-symmetric A of even order, Pf(A)**2 = det(A); Pf(B*A*B^T) = det(B)*Pf(A); Pf([0, a; -a, 0]) = a` |
| 188 | `bc45d621` | `Rule` | `Vandermonde Determinant` | `det(x_i**(j-1))_(i,j=1..n) = prod_(1<=i<j<=n) (x_j - x_i)` |
| 189 | `60cda772` | `Rule` | `Generalized Vandermonde (Schur)` | `det(x_i**(lambda_j + n - j)) / prod_(i<j) (x_i - x_j) = Schur polynomial s_lambda(x_1, ..., x_n)` |
| 190 | `3b1f434a` | `Rule` | `Confluent Vandermonde` | `for nodes x_i of multiplicity m_i with rows given by (1/k!)*d**k/dx**k of (1, x, ..., x**(n-1)) at x_i (k = 0..m_i - 1), det = prod_(i<j) (x_j - x_i)**(m_i*m_j)` |
| 191 | `e63a5de5` | `Rule` | `Cauchy Determinant` | `det(1/(x_i - y_j)) = prod_(i<j) (x_j - x_i)*(y_i - y_j) / prod_(i,j) (x_i - y_j)` |
| 192 | `559b2987` | `Rule` | `Cauchy Determinant (+)` | `det(1/(x_i + y_j)) = prod_(i<j) (x_j - x_i)*(y_j - y_i) / prod_(i,j) (x_i + y_j)` |
| 193 | `937b2fdb` | `Rule` | `Hilbert Matrix Determinant` | `det(H_n) = c_n**4/c_(2n) with c_n = prod_(i=1..n-1) i!; e.g. det(H_2) = 1/12, det(H_3) = 1/2160; decays like 4**(-n**2)` |
| 194 | `96a07b5b` | `Rule` | `Circulant Determinant` | `det(C(c_0, ..., c_(n-1))) = prod_(k=0..n-1) sum_(j=0..n-1) c_j*w**(j*k), w = e**(2*pi*i/n)` |
| 195 | `5c17183b` | `Rule` | `Circulant 2x2 and 3x3` | `det [a, b; b, a] = a**2 - b**2; det circ(a, b, c) = a**3 + b**3 + c**3 - 3*a*b*c` |
| 196 | `059b3e1f` | `Rule` | `Tridiagonal Toeplitz Determinant` | `D_n = a*D_(n-1) - b*c*D_(n-2), D_0 = 1, D_1 = a; D_n = (r_1**(n+1) - r_2**(n+1))/(r_1 - r_2) with r_(1,2) = (a +- sqrt(a**2 - 4*b*c))/2 (a**2 != 4*b*c); D_n = (n+1)*(a/2)**n if a**2 = 4*b*c` |
| 197 | `68b8472a` | `Rule` | `Tridiagonal Toeplitz Closed Form` | `D_n = prod_(k=1..n) (a - 2*sqrt(b*c)*cos(k*pi/(n+1)))` |
| 198 | `dbd8b526` | `Rule` | `Discrete Laplacian Determinant` | `det(tridiag(-1, 2, -1)_n) = n + 1; det of the Neumann-type (corner entries 1) version = 0; det(tridiag(-1, 2, -1) with A_(nn) = 1) = 1` |
| 199 | `0514a982` | `Rule` | `Continuant` | `determinant of a tridiagonal matrix K(a_1, ..., a_n; b_i, c_i) satisfies D_n = a_n*D_(n-1) - b_(n-1)*c_(n-1)*D_(n-2); continued fractions` |
| 200 | `bb81848b` | `Rule` | `Arrowhead Determinant` | `det([diag(d), z; z^T, alpha]) = prod_i d_i * (alpha - sum_i z_i**2/d_i) (d_i != 0)` |
| 201 | `686f554f` | `Rule` | `Determinant of I + diagonal + rank one` | `det(D + u*v^T) = prod d_i + sum_i u_i*v_i*prod_(j != i) d_j` |
| 202 | `1b7bf41f` | `Rule` | `All-Ones Perturbation` | `det(a*I + b*J) = a**(n-1)*(a + n*b) with J = all-ones n x n` |
| 203 | `7ebe5c1e` | `Rule` | `Equicorrelation Determinant` | `det((1 - r)*I + r*J) = (1 - r)**(n-1)*(1 + (n-1)*r)` |
| 204 | `8e13afd2` | `Rule` | `Kac-Murdock-Szego Determinant` | `det(rho**abs(i-j)) = (1 - rho**2)**(n-1)` |
| 205 | `cdf7f955` | `Rule` | `Min Matrix Determinant` | `det(min(i, j))_(n x n) = 1` |
| 206 | `12f0381f` | `Rule` | `Companion Matrix Determinant` | `det(C(p)) = (-1)**n*a_0 for p(t) = t**n + ... + a_0` |
| 207 | `6b2d1660` | `Rule` | `Pascal Determinant` | `det(C(i + j - 2, i - 1))_(n x n) = 1` |
| 208 | `e8653023` | `Rule` | `Hadamard Matrix Determinant` | `abs(det(H)) = n**(n/2) for a Hadamard matrix of order n (maximal)` |
| 209 | `36dd179a` | `Rule` | `Determinant of Permutation Matrix` | `det(P_sigma) = sgn(sigma) = (-1)**(n - number of cycles)` |
| 210 | `628504c4` | `Rule` | `Determinant of Projection and Reflection` | `det(I - 2*v*v^H/(v^H*v)) = -1; det of an orthogonal projector of rank < n is 0` |
| 211 | `17a156cc` | `Rule` | `Determinant of Exponential and Logarithm` | `det(e**A) = e**(tr A); log det(B) = tr(log B) for PD B` |
| 212 | `f46ff867` | `Rule` | `Jacobi Formula` | `d det(A(t))/dt = tr(adj(A)*A') = det(A)*tr(A**(-1)*A') (derivative-side rules in derivatives.md)` |
| 213 | `462c66e1` | `Rule` | `Determinant of Gram / Volume Formula` | `det(X^T*X)**(1/2) = volume of parallelepiped spanned by columns of X (n x m, n >= m)` |
| 214 | `da82be9f` | `Rule` | `Determinant and Change of Variables: for linear map x` | `A*x, integral over A(Omega) f dx = abs(det(A))*integral over Omega f(A*y) dy; Gaussian integral integral exp(-x^T*A*x/2) dx = (2*pi)**(n/2)/sqrt(det(A)) for A PD` |
| 215 | `3422a77b` | `Rule` | `Hadamard Gaussian Entropy` | `differential entropy of N(mu, Sigma) = (1/2)*log((2*pi*e)**n*det(Sigma))` |
| 216 | `0b434b0c` | `Rule` | `Determinant Sign and Orientation` | `det(A) > 0 preserves orientation, < 0 reverses; GL(n, R) has two connected components` |
| 217 | `ae7e008c` | `Rule` | `Resultant and Discriminant via Determinant` | `Res(f, g) = det(Sylvester(f, g)); disc(f) = (-1)**(n(n-1)/2)*Res(f, f')/a_n` |


### Part P05 — TRACE, RANK, SUBSPACES & INVERSE FORMULAS  (leaves 218..305)


#### P05.C01 Trace Identities  (leaves 218..237, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 218 | `e22f510f` | `Rule` | `Trace Definition and Linearity` | `tr(A) = sum_i A_(ii); tr(a*A + b*B) = a*tr(A) + b*tr(B); tr(A^T) = tr(A); tr(A^H) = conj(tr(A)); tr(I_n) = n` |
| 219 | `c3dd02a7` | `Rule` | `Cyclic Property` | `tr(A*B) = tr(B*A) for A m x n, B n x m; tr(A*B*C) = tr(B*C*A) = tr(C*A*B); not invariant under arbitrary permutations (tr(A*B*C) != tr(A*C*B) in general)` |
| 220 | `065d58ca` | `Rule` | `Similarity Invariance` | `tr(S**(-1)*A*S) = tr(A); tr(A) = sum of eigenvalues; tr(A**k) = sum lambda_i**k` |
| 221 | `636eca36` | `Rule` | `Trace of Commutator` | `tr(A*B - B*A) = 0; hence [A, B] = c*I forces c = 0 in finite dimension (no canonical commutation relation)` |
| 222 | `7ab55275` | `Rule` | `Trace Inner Product` | `<A, B> = tr(A^H*B) = sum_(ij) conj(A_(ij))*B_(ij) (Frobenius inner product); norm(A)_F**2 = tr(A^H*A)` |
| 223 | `38399b86` | `Rule` | `Trace and Hadamard Product` | `tr(A^T*B) = 1^T*(A o B)*1; tr(A*B^T) = sum_(ij) A_(ij)*B_(ij)` |
| 224 | `3c7d3f99` | `Rule` | `Trace of Outer Product` | `tr(u*v^H) = v^H*u; x^H*A*x = tr(A*x*x^H)` |
| 225 | `4bcf2cce` | `Rule` | `Trace of Kronecker Product` | `tr(A kron B) = tr(A)*tr(B)` |
| 226 | `b9b37f6a` | `Rule` | `Trace and Exponential` | `tr(e**(A + B)) <= tr(e**A * e**B) for Hermitian A, B (Golden-Thompson); d/dt tr(e**(A + t*B)) = tr(B*e**A)` |
| 227 | `f547feb0` | `Rule` | `Trace of Idempotent` | `tr(E) = rank(E) for E**2 = E` |
| 228 | `e562a9af` | `Rule` | `Trace and Determinant (log)` | `log det(A) = tr(log A) for A PD; det(e**A) = e**(tr A)` |
| 229 | `3c34792e` | `Rule` | `Trace of Nilpotent` | `tr(N**k) = 0 for all k >= 1 if N nilpotent; conversely tr(A**k) = 0 for k = 1..n implies A nilpotent (characteristic 0)` |
| 230 | `81b016f2` | `Rule` | `Trace Inequality (Cauchy-Schwarz)` | `abs(tr(A^H*B))**2 <= tr(A^H*A)*tr(B^H*B)` |
| 231 | `b3a4ca52` | `Rule` | `Trace Positivity` | `A PSD, B PSD => tr(A*B) >= 0 and tr(A*B) <= tr(A)*tr(B), tr(A*B) <= norm(A)_2*tr(B); tr(A*B) = 0 iff A*B = 0` |
| 232 | `4f73cd18` | `Rule` | `von Neumann Trace Inequality` | `abs(tr(A*B)) <= sum_i sigma_i(A)*sigma_i(B)` |
| 233 | `b2f37023` | `Rule` | `Ky Fan Trace Maximum` | `max over orthonormal X (n x k) of tr(X^H*A*X) = sum of the k largest eigenvalues of Hermitian A` |
| 234 | `ae16727b` | `Rule` | `Trace Bound by Eigenvalues` | `for A PSD, n*(det A)**(1/n) <= tr(A) (AM-GM on eigenvalues); tr(A)**2 <= rank(A)*tr(A**2)` |
| 235 | `3988bbcd` | `Rule` | `Trace Derivatives (algebraic form)` | `d tr(A*X)/dX = A^T; d tr(X^T*A*X)/dX = (A + A^T)*X; d tr(X**(-1))/dX = -(X**(-2))^T (derivative-side rules in derivatives.md)` |
| 236 | `2ef7e2a7` | `Rule` | `Partial Trace` | `tr_B(A kron B) = tr(B)*A; tr_A(rho_AB) gives reduced density matrix; tr(tr_B(M)) = tr(M)` |
| 237 | `b71daba9` | `Rule` | `Trace Class and Nuclear Norm` | `norm(A)_* = tr(sqrt(A^H*A)) = sum sigma_i; tr(A) <= norm(A)_*` |


#### P05.C02 Rank Identities and Inequalities  (leaves 238..259, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 238 | `e636555a` | `Rule` | `Rank Definition` | `rank(A) = dim C(A) = dim C(A^T) = number of nonzero singular values = size of largest nonvanishing minor = number of pivots` |
| 239 | `f7639d81` | `Rule` | `Rank-Nullity` | `rank(A) + dim N(A) = n for A in F**(m x n)` |
| 240 | `8dd746a2` | `Rule` | `Rank Bounds` | `rank(A) <= min(m, n); rank(A + B) <= rank(A) + rank(B); rank(A*B) <= min(rank A, rank B)` |
| 241 | `3998366b` | `Rule` | `Sylvester Rank Inequality` | `rank(A) + rank(B) - n <= rank(A*B) for A m x n, B n x p` |
| 242 | `c6cfebf3` | `Rule` | `Frobenius Rank Inequality` | `rank(A*B) + rank(B*C) <= rank(B) + rank(A*B*C)` |
| 243 | `a80f8ab1` | `Rule` | `Rank of Transpose and Adjoint` | `rank(A) = rank(A^T) = rank(A^H) = rank(conj(A))` |
| 244 | `94c56f96` | `Rule` | `Rank and Gram Matrix` | `rank(A^H*A) = rank(A*A^H) = rank(A) (over R or C); rank(A^T*A) can drop over C` |
| 245 | `8640e8a3` | `Rule` | `Rank of Kronecker Product` | `rank(A kron B) = rank(A)*rank(B)` |
| 246 | `995a72ff` | `Rule` | `Rank of Block Matrices` | `rank([A, 0; 0, B]) = rank(A) + rank(B); rank([A, B]) >= max(rank A, rank B); rank([A, B; C, D]) = rank(A) + rank(D - C*A**(-1)*B) when A is invertible (Schur complement)` |
| 247 | `be7e3710` | `Rule` | `Rank of Rank-One Update` | `rank(A + u*v^T) in {rank(A) - 1, rank(A), rank(A) + 1}` |
| 248 | `ddd4da81` | `Rule` | `Rank of Matrix Powers` | `rank(A) >= rank(A**2) >= ...; stabilizes at the number of nonzero eigenvalues counted with algebraic multiplicity (from index onward)` |
| 249 | `4699d43c` | `Rule` | `Rank Factorization: A = B*C with B in F**(m x r), C in F**(r x n), r = rank(A); unique up to B` | `B*G, C -> G**(-1)*C` |
| 250 | `fad40f26` | `Rule` | `Rank and Minors` | `rank(A) = r iff some r x r minor is nonzero and all (r+1) x (r+1) minors vanish` |
| 251 | `6f8c5576` | `Rule` | `Rank and Eigenvalues` | `rank(A) >= number of nonzero eigenvalues (counted with algebraic multiplicity); equality for diagonalizable A` |
| 252 | `94646b44` | `Rule` | `Full Rank and Conditioning` | `A in F**(m x n) has full column rank iff A^H*A is PD iff sigma_n(A) > 0` |
| 253 | `f490d7a7` | `Rule` | `Numerical Rank` | `eps-rank = number of singular values > eps; rank-revealing QR / SVD with threshold; sigma_(r+1) = distance to rank-r matrices (Eckart-Young)` |
| 254 | `1d01e9b9` | `Rule` | `Low-Rank Approximation (Eckart-Young-Mirsky)` | `min over rank(B) <= k of norm(A - B) = sigma_(k+1) (2-norm) or sqrt(sum_(i>k) sigma_i**2) (Frobenius), attained by truncated SVD` |
| 255 | `e4a904d8` | `Rule` | `Matrix Rank over Different Fields` | `rank can depend on the field (e.g. over GF(2) vs R); rank of a real matrix is the same over R and C` |
| 256 | `b7299576` | `Rule` | `Rank of Hankel / Toeplitz and Kronecker's Theorem` | `infinite Hankel matrix (h_(i+j)) has finite rank r iff the generating function is rational of degree r` |
| 257 | `b670cbe7` | `Rule` | `Rank of Vandermonde` | `m x n Vandermonde with k distinct nodes has rank min(k, n)` |
| 258 | `a4d52a5f` | `Rule` | `Border Rank and Tensor Rank (pointer)` | `matrix rank equals tensor rank for order 2; higher-order tensor rank differs from border rank (see tensor decompositions)` |
| 259 | `4dcd3cac` | `Rule` | `Rank-Revealing Properties` | `rank(A) = rank(P*A*Q) for invertible P, Q; elementary operations preserve rank` |


#### P05.C03 Subspaces  (leaves 260..274, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 260 | `89e6184d` | `Rule` | `Four Fundamental Subspaces` | `C(A) (column space, dim r) in F**m, N(A^T) (left null, dim m - r) in F**m, C(A^T) (row space, dim r) in F**n, N(A) (null, dim n - r) in F**n` |
| 261 | `0db27dd3` | `Rule` | `Orthogonality Relations` | `C(A) perp N(A^H) and C(A^H) perp N(A) (orthogonal complements: F**m = C(A) + N(A^H), F**n = C(A^H) + N(A))` |
| 262 | `2ec0fec4` | `Rule` | `Fundamental Theorem of Linear Algebra` | `A maps C(A^H) bijectively onto C(A); A^+ inverts it; N(A) is the kernel; best-fit solutions live in C(A^H)` |
| 263 | `110b112e` | `Rule` | `Solvability of A*x = b` | `consistent iff b in C(A) iff b perp N(A^H) iff rank([A, b]) = rank(A); solution set x_p + N(A)` |
| 264 | `5592309e` | `Rule` | `Range of Product and Sum` | `C(A*B) subset C(A); N(B) subset N(A*B); C(A + B) subset C(A) + C(B)` |
| 265 | `f0e5bd13` | `Rule` | `Dimension Formula` | `dim(U + W) = dim U + dim W - dim(U intersect W); dim C([A, B]) = rank(A) + rank(B) - dim(C(A) intersect C(B))` |
| 266 | `5aeef91f` | `Rule` | `Orthogonal Projector onto C(A)` | `P = A*(A^H*A)**(-1)*A^H (full column rank) = A*A^+; onto N(A^H): I - A*A^+; onto C(A^H): A^+*A; onto N(A): I - A^+*A` |
| 267 | `a5dc69b0` | `Rule` | `Column Space and Null Space of A^H*A` | `N(A^H*A) = N(A); C(A^H*A) = C(A^H)` |
| 268 | `96b59050` | `Rule` | `Angles Between Subspaces` | `cos(theta_i) = singular values of Q_A^H*Q_B for orthonormal bases; largest principal angle theta_max = arccos(sigma_min); distance norm(P_A - P_B)_2 = sin(theta_max) for equal dimensions` |
| 269 | `286c3fff` | `Rule` | `Invariant Subspace` | `S with A*S subset S; spanned by eigenvectors / Schur vectors; A*Q = Q*B for a basis Q` |
| 270 | `41c1c3ea` | `Rule` | `Gaussian Elimination and Row Space` | `row reduction preserves row space and null space; pivot columns of A give a basis of C(A)` |
| 271 | `8c0dbdef` | `Rule` | `Reduced Row Echelon Form` | `unique RREF R = E*A for invertible E; pivots identify rank; A and B are row-equivalent iff same RREF` |
| 272 | `5cf89aec` | `Rule` | `Equivalence Classes of Matrices` | `A ~ B (B = P*A*Q with invertible P, Q) iff same size and rank; Smith normal form diag(I_r, 0)` |
| 273 | `b245dd13` | `Rule` | `Similarity vs Equivalence` | `B = S**(-1)*A*S requires equal Jordan forms (finer than equal rank)` |
| 274 | `4b7be51a` | `Rule` | `Congruence` | `B = X^T*A*X with invertible X; for symmetric A classified by inertia (Sylvester's law of inertia)` |


#### P05.C04 Inverse Formulas and Updates  (leaves 275..305, 31 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 275 | `f1699bdf` | `Rule` | `Inverse Definition and Uniqueness` | `A*B = I implies B*A = I for square A, B; A**(-1) unique; (A*B)**(-1) = B**(-1)*A**(-1); (A**T)**(-1) = (A**(-1))**T` |
| 276 | `1492f3e9` | `Rule` | `Inverse of 2x2 and 3x3` | `[a, b; c, d]**(-1) = (1/(a*d - b*c))*[d, -b; -c, a]; 3x3 via adjugate: adj has entries the signed 2x2 minors` |
| 277 | `f0c260c7` | `Rule` | `Cayley-Hamilton Inverse` | `from p_A(t) = t**n + a_(n-1)*t**(n-1) + ... + a_0 with a_0 = (-1)**n*det(A) != 0: A**(-1) = -(A**(n-1) + a_(n-1)*A**(n-2) + ... + a_1*I)/a_0; 2x2: A**(-1) = (tr(A)*I - A)/det(A)` |
| 278 | `8c4990cc` | `Rule` | `Neumann Series` | `if norm(B) < 1 (any consistent norm) or rho(B) < 1 then (I - B)**(-1) = sum_(k>=0) B**k; norm((I - B)**(-1)) <= 1/(1 - norm(B)); norm((I - B)**(-1) - I) <= norm(B)/(1 - norm(B))` |
| 279 | `85270320` | `Rule` | `Perturbation of the Inverse` | `if norm(A**(-1)*E) < 1 then (A + E)**(-1) = sum_(k>=0) (-A**(-1)*E)**k*A**(-1); norm((A + E)**(-1) - A**(-1))/norm(A**(-1)) <= kappa(A)*(norm(E)/norm(A))/(1 - kappa(A)*norm(E)/norm(A))` |
| 280 | `233f04c7` | `Rule` | `Inverse of Diagonal / Triangular` | `diagonal inverse diag(1/d_i); triangular inverse triangular with diagonal 1/T_(ii), O(n**3/3) flops by back-substitution` |
| 281 | `59c622c6` | `Rule` | `Inverse of Orthogonal and Unitary` | `Q**(-1) = Q^T, U**(-1) = U^H` |
| 282 | `9d647312` | `Rule` | `Inverse of Permutation` | `P**(-1) = P^T` |
| 283 | `f905a7d0` | `Rule` | `Block Inverse (A invertible)` | `[A, B; C, D]**(-1) = [A**(-1) + A**(-1)*B*S**(-1)*C*A**(-1), -A**(-1)*B*S**(-1); -S**(-1)*C*A**(-1), S**(-1)] with Schur complement S = D - C*A**(-1)*B` |
| 284 | `396c4ee9` | `Rule` | `Block Inverse (D invertible)` | `[A, B; C, D]**(-1) = [T**(-1), -T**(-1)*B*D**(-1); -D**(-1)*C*T**(-1), D**(-1) + D**(-1)*C*T**(-1)*B*D**(-1)] with T = A - B*D**(-1)*C` |
| 285 | `93722421` | `Rule` | `Block Triangular Inverse` | `[A, B; 0, D]**(-1) = [A**(-1), -A**(-1)*B*D**(-1); 0, D**(-1)]` |
| 286 | `05a1afd5` | `Rule` | `Banachiewicz Formula` | `same as the block inverse via the Schur complement; invertibility of the block matrix <=> invertibility of S when A is invertible` |
| 287 | `6a5926e7` | `Rule` | `Sherman-Morrison` | `(A + u*v^T)**(-1) = A**(-1) - (A**(-1)*u*v^T*A**(-1))/(1 + v^T*A**(-1)*u), valid iff 1 + v^T*A**(-1)*u != 0` |
| 288 | `ff3c4de2` | `Rule` | `Woodbury Identity` | `(A + U*C*V)**(-1) = A**(-1) - A**(-1)*U*(C**(-1) + V*A**(-1)*U)**(-1)*V*A**(-1); useful when rank of U*C*V is small (k << n): cost O(n**2*k + k**3)` |
| 289 | `343d7487` | `Rule` | `Push-Through Identity` | `(I + A*B)**(-1)*A = A*(I + B*A)**(-1); (I + A*B)**(-1) = I - A*(I + B*A)**(-1)*B` |
| 290 | `4596243b` | `Rule` | `Hua Identity` | `A - A*(A + B)**(-1)*A = B - B*(A + B)**(-1)*B = (A**(-1) + B**(-1))**(-1) when A, B, A + B invertible (parallel sum)` |
| 291 | `6e5572c7` | `Rule` | `Matrix Inversion Lemma (Woodbury form for covariance)` | `(R + H*P*H^T)**(-1) = R**(-1) - R**(-1)*H*(P**(-1) + H^T*R**(-1)*H)**(-1)*H^T*R**(-1) (Kalman filter update)` |
| 292 | `c1d68d55` | `Rule` | `Inverse of A^H*A + lambda*I` | `(A^H*A + lambda*I)**(-1)*A^H = A^H*(A*A^H + lambda*I)**(-1) (ridge regression dual form)` |
| 293 | `1535e1f7` | `Rule` | `Inverse via Adjugate and Cramer` | `A**(-1) = adj(A)/det(A); x_i = det(A_i(b))/det(A) (Cramer's rule), O(n*n!) naive, impractical beyond n = 3` |
| 294 | `2ec95833` | `Rule` | `Inverse of Vandermonde` | `entries given by coefficients of Lagrange basis polynomials; (V**(-1))_(jk) = coefficient of x**(j-1) in L_k(x)` |
| 295 | `93327c71` | `Rule` | `Inverse of Hilbert Matrix` | `entries (H_n**(-1))_(ij) = (-1)**(i+j)*(i + j - 1)*C(n + i - 1, n - j)*C(n + j - 1, n - i)*C(i + j - 2, i - 1)**2; integers` |
| 296 | `ccfa1ee7` | `Rule` | `Inverse of Tridiagonal Toeplitz (Dirichlet Laplacian)` | `(tridiag(-1, 2, -1)_n)**(-1)_(ij) = min(i, j)*(n + 1 - max(i, j))/(n + 1)` |
| 297 | `e1bfddb1` | `Rule` | `Inverse of Circulant` | `circulant with eigenvalues lambda_k = sum c_j*w**(j*k): inverse circulant with eigenvalues 1/lambda_k (all nonzero)` |
| 298 | `d6ed519e` | `Rule` | `Inverse of Kac-Murdock-Szego` | `tridiagonal (1/(1 - rho**2))*tridiag(-rho, 1 + rho**2, -rho) with corner diagonal entries 1` |
| 299 | `b08f5f20` | `Rule` | `Inverse of I - N (nilpotent)` | `I + N + ... + N**(k-1); of unit triangular via forward substitution` |
| 300 | `c17b4ec2` | `Rule` | `Inverse of Rank-One Modification of Identity` | `(I + u*v^T)**(-1) = I - u*v^T/(1 + v^T*u)` |
| 301 | `bcde6041` | `Rule` | `Inverse of Companion Matrix` | `C(p) is invertible iff a_0 != 0; eigenvalues of the inverse are 1/lambda_i and its characteristic polynomial is the reversed polynomial t**n*p(1/t)/a_0` |
| 302 | `5846295a` | `Rule` | `Pseudoinverse vs Inverse` | `for invertible A, A^+ = A**(-1); see Moore-Penrose chapter` |
| 303 | `d19d6fdc` | `Rule` | `Left and Right Inverses` | `A in F**(m x n) has a left inverse iff rank = n (injective) and a right inverse iff rank = m (surjective); (A^H*A)**(-1)*A^H is a left inverse and A^H*(A*A^H)**(-1) a right inverse for full rank, both equal to A^+` |
| 304 | `f46fca09` | `Rule` | `Drazin and Group Inverse` | `A^D is the unique matrix with A^D*A*A^D = A^D, A*A^D = A^D*A, A**(k+1)*A^D = A**k (k = index); group inverse A^# when index <= 1` |
| 305 | `4c26a0fc` | `Rule` | `Inverse and Condition Number` | `kappa(A) = norm(A)*norm(A**(-1)); forming A**(-1) explicitly is rarely advisable, solve A*x = b by factorization` |


### Part P06 — PSEUDOINVERSE & LEAST SQUARES  (leaves 306..341)


#### P06.C01 Moore-Penrose Pseudoinverse  (leaves 306..341, 36 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 306 | `69fd43f9` | `Rule` | `Penrose Conditions` | `A^+ is the unique matrix X with (1) A*X*A = A, (2) X*A*X = X, (3) (A*X)^H = A*X, (4) (X*A)^H = X*A; exists and is unique for every matrix over R or C` |
| 307 | `2af8a482` | `Rule` | `SVD Formula` | `A = U*Sigma*V^H (reduced: r = rank) => A^+ = V*Sigma^+*U^H with Sigma^+ = diag(1/sigma_1, ..., 1/sigma_r) (zeros elsewhere)` |
| 308 | `9f8f8062` | `Rule` | `Full Column Rank Formula` | `rank(A) = n => A^+ = (A^H*A)**(-1)*A^H (left inverse), A^+*A = I_n` |
| 309 | `a6b63ea8` | `Rule` | `Full Row Rank Formula` | `rank(A) = m => A^+ = A^H*(A*A^H)**(-1) (right inverse), A*A^+ = I_m` |
| 310 | `ea79aa1a` | `Rule` | `Rank Factorization Formula` | `A = B*C (full-rank factorization) => A^+ = C^H*(C*C^H)**(-1)*(B^H*B)**(-1)*B^H` |
| 311 | `a4456705` | `Rule` | `Limit Formula (Tikhonov)` | `A^+ = lim_(delta->0+) (A^H*A + delta*I)**(-1)*A^H = lim_(delta->0+) A^H*(A*A^H + delta*I)**(-1)` |
| 312 | `e3e93afa` | `Rule` | `Projector Properties` | `A*A^+ = orthogonal projector onto C(A); A^+*A = orthogonal projector onto C(A^H); I - A*A^+ projects onto N(A^H); I - A^+*A onto N(A)` |
| 313 | `141f8954` | `Rule` | `Basic Properties` | `(A^+)^+ = A; (A^H)^+ = (A^+)^H; (A^T)^+ = (A^+)^T; (conj(A))^+ = conj(A^+); rank(A^+) = rank(A)` |
| 314 | `3968db4b` | `Rule` | `Pseudoinverse and Scalars` | `(c*A)^+ = c**(-1)*A^+ for c != 0; for scalar c, c^+ = 1/c (c != 0) and 0^+ = 0` |
| 315 | `a3c64337` | `Rule` | `Pseudoinverse of Special Matrices` | `diag(d_i)^+ = diag(d_i^+); nonzero vector x: x^+ = x^H/(x^H*x); orthogonal projector P: P^+ = P; unitary U: U^+ = U^H; 0_(m x n)^+ = 0_(n x m)` |
| 316 | `7c9f416e` | `Rule` | `Pseudoinverse of Outer Product` | `(u*v^H)^+ = (v*u^H)/(norm(u)**2*norm(v)**2) for nonzero u, v` |
| 317 | `b6d12eb2` | `Rule` | `Product Rule` | `(A*B)^+ = B^+*A^+ holds if A has orthonormal columns, or B has orthonormal rows, or A has full column rank and B has full row rank; fails in general` |
| 318 | `ba83d28e` | `Rule` | `Reverse Order Law (Greville)` | `(A*B)^+ = B^+*A^+ iff C(A^H*A*B) subset C(B) and C(B*B^H*A^H) subset C(A^H)` |
| 319 | `38dd9c05` | `Rule` | `Normal Equation Relations` | `A^+ = (A^H*A)^+*A^H = A^H*(A*A^H)^+; (A^H*A)^+ = A^+*(A^+)^H` |
| 320 | `862d0d24` | `Rule` | `Block Pseudoinverse (orthogonal blocks)` | `if C(A) is orthogonal to C(B) then [A, B]^+ = [A^+; B^+]; in general [A, B]^+ requires projecting B onto the complement of C(A) (Greville column-append formula)` |
| 321 | `3fcb6061` | `Rule` | `Least Squares Problem` | `min_x norm(A*x - b)_2 has solution set {A^+*b + (I - A^+*A)*z}; always consistent; x is a solution iff A^H*A*x = A^H*b (normal equations)` |
| 322 | `f77e0362` | `Rule` | `Minimum Norm Least Squares` | `x = A^+*b is the unique solution of smallest 2-norm among all minimizers of norm(A*x - b)` |
| 323 | `1ed52432` | `Rule` | `Minimum Norm Solution of Consistent System` | `if A*x = b is consistent, x = A^+*b is the solution of minimum 2-norm, lies in C(A^H)` |
| 324 | `c1b9a529` | `Rule` | `Least Squares Residual` | `r = b - A*A^+*b = (I - A*A^+)*b in N(A^H); norm(r)**2 = norm(b)**2 - norm(A*A^+*b)**2` |
| 325 | `7bc116c4` | `Rule` | `Underdetermined Systems` | `for m < n full row rank, solutions x = A^H*(A*A^H)**(-1)*b + N(A) component; minimum norm is the first term` |
| 326 | `935fd31a` | `Rule` | `Sensitivity of Least Squares` | `for a perturbation of A of relative size eps, the relative change of the solution is bounded to first order by eps*(2*kappa(A) + kappa(A)**2*tan(theta)) with tan(theta) = norm(r)/norm(A*x) (Golub-Van Loan); the squared term is present only for nonzero residual` |
| 327 | `c39e474c` | `Rule` | `Ridge (Tikhonov) Regression: min norm(A*x - b)**2 + lambda*norm(x)**2 has x_lambda = (A^H*A + lambda*I)**(-1)*A^H*b = V*diag(sigma_i/(sigma_i**2 + lambda))*U^H*b; x_lambda` | `A^+*b as lambda -> 0` |
| 328 | `8651b1f0` | `Rule` | `Truncated SVD Regularization` | `x_k = sum_(i<=k) (u_i^H*b/sigma_i)*v_i, the pseudoinverse of the best rank-k approximation` |
| 329 | `530bc9d3` | `Rule` | `Weighted Least Squares` | `min (A*x - b)^T*W*(A*x - b), W PD: x = (A^T*W*A)**(-1)*A^T*W*b = (W**(1/2)*A)^+*W**(1/2)*b` |
| 330 | `1e7b6157` | `Rule` | `Generalized Least Squares and BLUE` | `for noise covariance Sigma, x = (A^T*Sigma**(-1)*A)**(-1)*A^T*Sigma**(-1)*b is the BLUE with covariance (A^T*Sigma**(-1)*A)**(-1) (Gauss-Markov)` |
| 331 | `af7bf6ca` | `Rule` | `Total Least Squares` | `min over (E, r) norm([E, r])_F s.t. (A + E)*x = b + r solved by the smallest right singular vector of [A, b]` |
| 332 | `af6b3f28` | `Rule` | `Constrained Least Squares` | `min norm(A*x - b) s.t. C*x = d solved by KKT system [A^T*A, C^T; C, 0]*[x; mu] = [A^T*b; d] or null-space method` |
| 333 | `1bed7fb4` | `Rule` | `Moore-Penrose of Hermitian` | `for Hermitian A = U*Lambda*U^H, A^+ = U*Lambda^+*U^H; A^+ = A**(-1) iff invertible; A*A^+ = A^+*A` |
| 334 | `2f6882c5` | `Rule` | `Classes of Generalized Inverses` | `A{1} (G with A*G*A = A), A{1,2} (reflexive), A{1,3} (least-squares), A{1,4} (minimum-norm), A{1,2,3,4} = {A^+}; for consistent A*x = b every G in A{1} gives a solution x = G*b` |
| 335 | `ec06a666` | `Rule` | `Pseudoinverse Continuity: A` | `A^+ is continuous on matrices of constant rank; rank jumps cause discontinuity; norm(A^+) = 1/sigma_r` |
| 336 | `00789e95` | `Rule` | `Perturbation of Pseudoinverse (Wedin)` | `for rank(A + E) = rank(A) norm((A + E)^+ - A^+)_2 <= mu*norm(A^+)_2*norm((A + E)^+)_2*norm(E)_2 with mu <= (1 + sqrt(5))/2` |
| 337 | `1aa3f283` | `Rule` | `Rank-One Update of Pseudoinverse (Greville)` | `column-append formula: for [A, a], k = (I - A*A^+)*a nonzero: [A, a]^+ = [A^+ - A^+*a*k^+; k^+]` |
| 338 | `2cc92db1` | `Rule` | `Pseudoinverse Computation Cost` | `via SVD on the order of 4*m*n**2 + 8*n**3 flops (m >= n); via QR for full column rank about 2*m*n**2 - (2/3)*n**3; rank-revealing QR with column pivoting for rank-deficient A` |
| 339 | `a0bda5e7` | `Rule` | `Pseudoinverse and Orthogonal Procrustes` | `min over orthogonal Q of norm(A - B*Q)_F attained at Q = U*V^H where B^H*A = U*Sigma*V^H (polar factor of B^H*A)` |
| 340 | `a2cf6648` | `Rule` | `Pseudoinverse and Linear Maps` | `A^+ represents the map that sends b to its best preimage: orthogonal projection onto C(A), then inverse of A restricted from C(A^H) to C(A)` |
| 341 | `8ab2b5ba` | `Rule` | `Drazin versus Moore-Penrose` | `A^D = A^+ iff A is range-Hermitian (EP matrix: C(A) = C(A^H))` |


### Part P07 — MATRIX DECOMPOSITIONS  (leaves 342..408)


#### P07.C01 Matrix Decompositions Table (existence / uniqueness / cost; m x n, n x n square as stated; flops leading order)  (leaves 342..408, 67 leaves)

| ord | key | kind | expression | form, existence, uniqueness and cost |
|---:|:---|:---|:---|:---|
| | | | **Gaussian elimination family** | |
| 342 | `9c4e62c1` | `Row` | `LU decomposition` | `A = L*U, L unit lower, U upper triangular; exists without pivoting iff all leading principal minors det(A_k) != 0 (k < n), then unique; cost (2/3)*n**3 flops` |
| 343 | `3e4defa8` | `Row` | `PLU (partial pivoting)` | `P*A = L*U with abs(L_(ij)) <= 1; exists for every square A (unique if A nonsingular and tie-free); cost (2/3)*n**3; growth factor up to 2**(n-1) (practically small)` |
| 344 | `bfed6fc6` | `Row` | `Complete pivoting` | `P*A*Q = L*U, pivot = largest entry of the trailing submatrix; Wilkinson growth bound about n**(1/2 + log(n)/4) (conjectured at most n); more stable and more costly than partial pivoting; rook pivoting is a cheaper compromise` |
| 345 | `94e009d3` | `Row` | `LDU decomposition` | `A = L*D*U with unit triangular L, U and diagonal D; unique when LU exists without pivoting` |
| 346 | `ea315b3d` | `Row` | `LDL^T (symmetric)` | `A = L*D*L^T for symmetric A with nonzero leading minors; unique; (1/3)*n**3 flops` |
| 347 | `6cf59c84` | `Row` | `Bunch-Kaufman (symmetric indefinite)` | `P*A*P^T = L*D*L^T with D block diagonal of 1x1 and 2x2 blocks; stable; (1/3)*n**3 flops` |
| 348 | `80a62548` | `Row` | `Cholesky decomposition` | `A = L*L^H for Hermitian PD A; L lower triangular with positive diagonal, unique; exists iff A PD; (1/3)*n**3 flops; numerically stable without pivoting` |
| 349 | `ca844d92` | `Row` | `Pivoted Cholesky` | `P*A*P^T = L*L^T for PSD A (rank r: stops after r steps); basis for low-rank kernel approximations` |
| 350 | `d2de3678` | `Row` | `Incomplete LU / Cholesky (ILU, IC)` | `sparse approximate factors L*U ~ A used as preconditioners; ILU(0) keeps the sparsity pattern of A` |
| 351 | `72ab6d4e` | `Row` | `Band LU / Cholesky` | `bandwidth p, q: A = L*U with the same bands; cost O(n*p*q) (O(n*p**2) for SPD)` |
| 352 | `3a2da2f7` | `Row` | `Block LU / Schur complement` | `[A, B; C, D] = [I, 0; C*A**(-1), I]*[A, B; 0, S] with Schur complement S = D - C*A**(-1)*B (A invertible); recursive form underlies fast algorithms` |
| 353 | `235c7529` | `Row` | `Crout / Doolittle` | `LU variants: Doolittle has unit L, Crout has unit U; same factors up to diagonal scaling` |
| | | | **Orthogonal factorizations** | |
| 354 | `522a8b91` | `Row` | `QR decomposition` | `A = Q*R, A in F**(m x n), m >= n: full (Q m x m unitary, R m x n upper trapezoidal) or reduced (Q m x n isometry, R n x n); exists for all A; unique with R_(ii) > 0 if A has full column rank` |
| 355 | `afbe49f8` | `Row` | `QR via Householder` | `n reflectors; cost 2*m*n**2 - (2/3)*n**3 flops; backward stable; Q applied implicitly` |
| 356 | `9b740e03` | `Row` | `QR via Givens rotations` | `zero entries one at a time; cost 3*m*n**2 - n**3 flops; useful for sparse and Hessenberg updates` |
| 357 | `9a9b7e01` | `Row` | `QR via classical Gram-Schmidt (CGS)` | `orthogonality loss of order eps*kappa(A)**2; unstable` |
| 358 | `747f9ff9` | `Row` | `QR via modified Gram-Schmidt (MGS)` | `orthogonality loss of order eps*kappa(A); 2*m*n**2 flops; backward stable as least squares solver when augmented` |
| 359 | `5148cb12` | `Row` | `Reorthogonalized Gram-Schmidt (twice is enough)` | `one extra pass gives orthogonality to working precision (Giraud et al.)` |
| 360 | `ddd57e63` | `Row` | `Rank-revealing QR (column pivoting)` | `A*P = Q*R with abs(R_(kk)) >= norm of the trailing part of column k; for strong RRQR (Gu-Eisenstat) sigma_k(A)/sqrt(1 + f**2*k*(n - k)) <= sigma_k(R_11) <= sigma_k(A) and abs((R_11**(-1)*R_12)_(ij)) <= f` |
| 361 | `64b6f93f` | `Row` | `TSQR / CAQR` | `tall-skinny QR via tree reduction of local R factors; communication-optimal` |
| 362 | `d839a79e` | `Row` | `QL / RQ / LQ decompositions` | `A = Q*L, A = R*Q, A = L*Q: QR applied to reversed or transposed matrices` |
| 363 | `5d6497bc` | `Row` | `Complete orthogonal decomposition` | `A = Q*[T, 0; 0, 0]*Z^H with T nonsingular triangular; gives A^+ and minimum-norm solutions for rank-deficient A` |
| | | | **Spectral and singular value decompositions** | |
| 364 | `999bd68e` | `Row` | `Eigendecomposition` | `A = V*Lambda*V**(-1) exists iff A diagonalizable; Hermitian/normal A: A = U*Lambda*U^H with unitary U; (not unique for repeated eigenvalues)` |
| 365 | `f66da61a` | `Row` | `Spectral decomposition (symmetric)` | `A = Q*Lambda*Q^T = sum lambda_i*q_i*q_i^T; cost about (4/3)*n**3 (tridiag) + O(n**2) values, ~9*n**3 with vectors` |
| 366 | `4bb7632c` | `Row` | `Singular value decomposition` | `A = U*Sigma*V^H, U (m x m), V (n x n) unitary, Sigma diagonal with sigma_1 >= ... >= sigma_p >= 0, p = min(m, n); exists for every matrix; sigma_i unique, U, V unique up to phases when singular values are distinct` |
| 367 | `9a88b911` | `Row` | `Reduced / compact / truncated SVD` | `A = U_r*Sigma_r*V_r^H with r = rank; rank-k truncation is the best rank-k approximation in every unitarily invariant norm` |
| 368 | `97b1a04d` | `Row` | `SVD cost` | `about 4*m*n**2 - (4/3)*n**3 flops for singular values; about 21*n**3 for all vectors of a square matrix (Golub-Reinsch); R-SVD faster for m >> n` |
| 369 | `96b000b1` | `Row` | `Schur decomposition` | `A = U*T*U^H, U unitary, T upper triangular with eigenvalues on the diagonal in any prescribed order; exists for every square A; T diagonal iff A normal; cost about 25*n**3` |
| 370 | `86fdb2a9` | `Row` | `Real Schur decomposition` | `real A = Q*T*Q^T with T quasi upper triangular (1x1 and 2x2 blocks), Q orthogonal` |
| 371 | `4bac161c` | `Row` | `Generalized Schur (QZ)` | `Q^H*A*Z = S, Q^H*B*Z = T triangular; exists for any pair (A, B)` |
| 372 | `5c6c9175` | `Row` | `Jordan canonical form` | `A = S*J*S**(-1) with J direct sum of Jordan blocks; exists over C, J unique up to block order; numerically unstable to compute` |
| 373 | `ed2e3663` | `Row` | `Rational / Frobenius canonical form` | `A similar to block diagonal of companion matrices of invariant factors; exists over any field, unique` |
| 374 | `16a58bbe` | `Row` | `Polar decomposition` | `A = U*P with P = (A^H*A)**(1/2) PSD (unique) and U unitary (unique if A nonsingular); for rectangular A, U has orthonormal columns; A = P_L*U with P_L = (A*A^H)**(1/2); computed by Newton iteration U_(k+1) = (U_k + U_k**(-H))/2 or SVD U = W*V^H` |
| 375 | `91395fcb` | `Row` | `Takagi factorization` | `complex symmetric A = U*Sigma*U^T, U unitary, Sigma = diag(singular values)` |
| 376 | `6504c6e4` | `Row` | `Hessenberg decomposition` | `A = Q*H*Q^H, H upper Hessenberg; Householder reduction (10/3)*n**3 flops; unique up to signs (implicit Q theorem) when H unreduced and first column of Q fixed` |
| 377 | `97940ebd` | `Row` | `Tridiagonalization (symmetric/Hermitian)` | `A = Q*T*Q^H with T real symmetric tridiagonal; (4/3)*n**3 flops; Lanczos is the Krylov version` |
| 378 | `95f03181` | `Row` | `Bidiagonalization (Golub-Kahan)` | `A = U*B*V^H with B upper bidiagonal; first stage of SVD; (4/3)*n**2*(3*m - n) flops` |
| 379 | `db6d05ce` | `Row` | `Hermitian square root / Cholesky root` | `A = B*B^H: B = A**(1/2) (unique PSD) or B = L (Cholesky); any B*Q with unitary Q also works` |
| 380 | `bbf2d10d` | `Row` | `Williamson / symplectic decomposition` | `PD real symmetric M = S^T*diag(D, D)*S with symplectic S; D = symplectic eigenvalues` |
| 381 | `917394b2` | `Row` | `Youla decomposition` | `real skew-symmetric A = Q*blockdiag([0, b_j; -b_j, 0], ..., 0)*Q^T with Q orthogonal; companion canonical forms exist for orthogonal and general normal matrices` |
| 382 | `9fded510` | `Row` | `Cartesian decomposition` | `A = H + i*K with H = (A + A^H)/2, K = (A - A^H)/(2*i) Hermitian; unique; A normal iff H*K = K*H` |
| 383 | `f58a6fd6` | `Row` | `Symmetric/skew decomposition` | `real A = (A + A^T)/2 + (A - A^T)/2 uniquely into symmetric plus skew parts` |
| | | | **Low-rank and structured factorizations** | |
| 384 | `b0117a40` | `Row` | `Rank factorization` | `A = B*C with B m x r, C r x n of full rank r = rank(A); unique up to invertible r x r factor` |
| 385 | `9de63fa8` | `Row` | `CUR decomposition` | `A ~ C*U*R with C actual columns and R actual rows of A, U = C^+*A*R^+; relative-error guarantees norm(A - C*U*R)_F <= (1 + eps)*norm(A - A_k)_F exist with poly(k, 1/eps) sampled columns and rows (Drineas-Mahoney-Muthukrishnan); interpretable factors` |
| 386 | `b6bcbd30` | `Row` | `Interpolative decomposition (ID)` | `A ~ A[:, J]*X with J a set of k columns and X containing an identity block, abs(X_(ij)) <= 2 (strong RRQR bound); k-column skeleton` |
| 387 | `0caac3ea` | `Row` | `Skeleton (pseudo-skeleton) decomposition` | `rank r matrix A = A[:, J]*A[I, J]**(-1)*A[I, :] for suitable r x r nonsingular submatrix A[I, J]` |
| 388 | `f5d5b7ec` | `Row` | `Maxvol / cross approximation` | `choose the submatrix of maximal volume (abs(det)) to control error; ACA adaptive cross approximation for kernel matrices` |
| 389 | `f5f5fe0e` | `Row` | `Nystrom approximation` | `PSD A ~ C*W**(+)*C^T with C = A[:, J], W = A[J, J]; error controlled by pivoted-Cholesky / leverage sampling` |
| 390 | `9001197d` | `Row` | `Nonnegative matrix factorization (NMF)` | `A ~ W*H with W >= 0, H >= 0, rank k; NP-hard in general, non-unique; Lee-Seung multiplicative updates minimize Frobenius norm or KL divergence; unique under separability (Donoho-Stodden)` |
| 391 | `ccaec0ff` | `Row` | `Orthogonal NMF / Semi-NMF / Symmetric NMF` | `variants with orthogonality, mixed-sign, or A ~ W*W^T constraints (clustering)` |
| 392 | `cc1c4206` | `Row` | `Sparse PCA / dictionary learning` | `A ~ D*X with sparse X or sparse loadings; K-SVD, LASSO-penalized` |
| 393 | `f547cff6` | `Row` | `Robust PCA (Candes-Li-Ma-Wright)` | `A = L + S low-rank plus sparse, by principal component pursuit min norm(L)_* + lambda*norm(S)_1 with lambda = 1/sqrt(max(m, n))` |
| 394 | `8472c9d5` | `Row` | `Matrix completion (nuclear norm)` | `recover a low-rank incoherent A from a random sample of entries by min norm(X)_* subject to X_(ij) = A_(ij) on the sample; exact recovery with about n*r*polylog(n) samples (Candes-Recht)` |
| 395 | `8dceb833` | `Row` | `Hierarchical (H-) matrices and HSS` | `off-diagonal blocks are low rank; storage and matvec O(n log n) or O(n); fast solvers for integral equations` |
| 396 | `833fed67` | `Row` | `Butterfly and Monarch factorizations` | `product of sparse block permutation/butterfly factors representing DFT-like or learned structured matrices in O(n log n)` |
| 397 | `5ffa2f62` | `Row` | `Kronecker product decomposition (Van Loan-Pitsianis)` | `nearest Kronecker product A ~ B kron C by rank-one SVD of a rearrangement R(A)` |
| 398 | `795d7c33` | `Row` | `Displacement-rank structure (Gohberg-Kailath-Olshevsky)` | `Toeplitz, Hankel, Vandermonde, Cauchy have displacement rank 1-2; generalized Schur algorithm O(n**2) LU` |
| | | | **Tensor decompositions (pointers)** | |
| 399 | `9a41efd2` | `Row` | `CP / CANDECOMP-PARAFAC` | `T = sum_(r=1..R) a_r o b_r o c_r; essentially unique under Kruskal's condition k_A + k_B + k_C >= 2*R + 2; best rank-R approximation may not exist` |
| 400 | `67196428` | `Row` | `Tucker / HOSVD` | `T = G x_1 U_1 x_2 U_2 x_3 U_3 with orthonormal U_i and core G; HOSVD from SVDs of unfoldings; quasi-optimal truncation within sqrt(d) factor` |
| 401 | `84e002a4` | `Row` | `Tensor Train (TT) / MPS` | `T(i_1, ..., i_d) = G_1(i_1)*G_2(i_2)*...*G_d(i_d) product of matrices; storage O(d*n*r**2); TT-SVD quasi-optimal (Oseledets)` |
| 402 | `289dc831` | `Row` | `Hierarchical Tucker / tensor networks` | `tree-structured generalization; MERA, PEPS for quantum many-body states` |
| | | | **Integer and ring decompositions** | |
| 403 | `de077b41` | `Row` | `Smith normal form` | `for an integer matrix A: U*A*V = diag(d_1, ..., d_r, 0, ..., 0) with unimodular U, V and d_i dividing d_(i+1); unique; gives the invariants of the abelian group Z**n/A*Z**n` |
| 404 | `271cdd48` | `Row` | `Hermite normal form` | `integer matrix A: U*A = H upper triangular (row-style) with U unimodular, pivots positive, entries above pivots reduced modulo pivot; unique; solves integer linear systems and lattice basis reduction support` |
| 405 | `c7340e84` | `Row` | `LLL lattice basis reduction` | `polynomial-time basis with b_i* nearly orthogonal: norm(b_1) <= 2**((n-1)/2)*lambda_1(L); approximate shortest vector` |
| 406 | `ccc6ca94` | `Row` | `Unimodular matrix` | `integer matrix with det = +-1; inverse integer; forms GL(n, Z)` |
| 407 | `0e9ca02b` | `Row` | `Matrix over a field: Bruhat and Iwasawa` | `Bruhat: GL(n) = union of B*w*B (B upper triangular); Iwasawa/QR: GL(n, R) = K*A*N with K = O(n), A positive diagonal, N unipotent upper (this is QR)` |
| 408 | `70018b77` | `Row` | `Cartan (KAK) decomposition` | `A = K_1*diag(e**(a_i))*K_2 for real semisimple groups; SVD in GL(n, R)` |


### Part P08 — MATRIX FUNCTIONS  (leaves 409..472)


#### P08.C01 Matrix Function Definitions and Formulas (A in C**(n x n), f analytic on a neighbourhood of sigma(A) unless stated)  (leaves 409..472, 64 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 409 | `c8a42a5e` | `Rule` | `Polynomial Definition` | `p(A) = sum c_k*A**k; f(A) via power series sum c_k*A**k when sigma(A) lies in the disc of convergence (radius of convergence > rho(A) suffices)` |
| 410 | `3a861250` | `Rule` | `Jordan Canonical Form Definition` | `A = S*J*S**(-1) => f(A) = S*f(J)*S**(-1) with f(J_m(lambda)) = sum_(k=0..m-1) f^(k)(lambda)/k! * N**k (upper triangular Toeplitz with entries f^(k)(lambda)/k! on the k-th superdiagonal)` |
| 411 | `30c99f34` | `Rule` | `Hermite Interpolation Definition` | `f(A) = p(A) where p is the Hermite interpolating polynomial of f at sigma(A) with orders given by the index of each eigenvalue (degree < deg m_A)` |
| 412 | `1d6043cb` | `Rule` | `Cauchy Integral Definition` | `f(A) = (1/(2*pi*i))*contour integral over Gamma of f(z)*(z*I - A)**(-1) dz with Gamma enclosing sigma(A) in the domain of analyticity` |
| 413 | `ade559bd` | `Rule` | `Diagonalizable Case` | `A = V*Lambda*V**(-1) => f(A) = V*f(Lambda)*V**(-1); Hermitian/normal: f(A) = U*f(Lambda)*U^H, norm(f(A))_2 = max abs(f(lambda_i))` |
| 414 | `385afe18` | `Rule` | `Sylvester Formula` | `for distinct eigenvalues lambda_1..lambda_k of a diagonalizable A, f(A) = sum_i f(lambda_i)*prod_(j != i) (A - lambda_j*I)/(lambda_i - lambda_j)` |
| 415 | `5506e789` | `Rule` | `Spectral Mapping` | `sigma(f(A)) = f(sigma(A)) with multiplicities; f(S**(-1)*A*S) = S**(-1)*f(A)*S; f(A)*A = A*f(A); f(A^T) = f(A)^T` |
| 416 | `fae985d6` | `Rule` | `Composition and Products` | `(f o g)(A) = f(g(A)); (f + g)(A) = f(A) + g(A); (f*g)(A) = f(A)*g(A); f(A kron I) = f(A) kron I; f(diag(A_1, A_2)) = diag(f(A_1), f(A_2))` |
| 417 | `b928933c` | `Rule` | `Block Triangular Functions` | `f([A, B; 0, D]) = [f(A), X; 0, f(D)] where X solves the Sylvester-type equation A*X - X*D = f(A)*B - B*f(D); for f(t) = e**t, X = integral(0..1) e**((1-s)*A)*B*e**(s*D) ds` |
| 418 | `4fe3bd78` | `Rule` | `Frechet Derivative Pointer` | `L_f(A, E) = d/dt f(A + t*E) at t = 0; f([A, E; 0, A]) = [f(A), L_f(A, E); 0, f(A)] (block triangular trick); derivative rules in derivatives.md` |
| 419 | `13b5992e` | `Rule` | `Condition Number of f(A)` | `kappa_f(A) = norm(L_f(A))*norm(A)/norm(f(A)) with norm(L_f(A)) = max over norm(E) = 1 of norm(L_f(A, E))` |
| 420 | `349ac44e` | `Rule` | `Matrix Exponential Definition` | `exp(A) = sum_(k>=0) A**k/k!; converges for all A; exp(0) = I; exp(A)**(-1) = exp(-A)` |
| 421 | `7a13da6d` | `Rule` | `Exponential Properties` | `exp(A + B) = exp(A)*exp(B) if A*B = B*A; det(exp(A)) = exp(tr(A)); exp(A)^T = exp(A^T); exp(A)^H = exp(A^H); exp(S*A*S**(-1)) = S*exp(A)*S**(-1)` |
| 422 | `25f3fe2e` | `Rule` | `Exponential Eigenvalues` | `eigenvalues of exp(A) are exp(lambda_i) with same eigenvectors; exp(A) is invertible, positive definite if A is Hermitian, unitary if A is skew-Hermitian, orthogonal if A is real skew-symmetric (SO(n)), in SL(n) if tr(A) = 0` |
| 423 | `5cde2420` | `Rule` | `Exponential of Nilpotent` | `exp(N) = I + N + ... + N**(k-1)/(k-1)! (finite sum), exp of a Jordan block J_m(lambda) = e**lambda*sum_(k<m) N**k/k!` |
| 424 | `3cb235ee` | `Rule` | `Exponential of 2x2 Matrix` | `for A with eigenvalues lambda_1 != lambda_2, exp(A) = (e**(lambda_1)*(A - lambda_2*I) - e**(lambda_2)*(A - lambda_1*I))/(lambda_1 - lambda_2); for A = a*I + N with N**2 = 0, exp(A) = e**a*(I + N)` |
| 425 | `b3f478d0` | `Rule` | `Exponential of Rotation Generator` | `exp(theta*[0, -1; 1, 0]) = [cos(theta), -sin(theta); sin(theta), cos(theta)]; exp(theta*[0, 1; 1, 0]) = [cosh(theta), sinh(theta); sinh(theta), cosh(theta)]` |
| 426 | `ca5ae468` | `Rule` | `Rodrigues Formula (SO(3))` | `exp([w]_x) = I + (sin(theta)/theta)*[w]_x + ((1 - cos(theta))/theta**2)*[w]_x**2 with theta = norm(w)` |
| 427 | `648f0a5d` | `Rule` | `Exponential of Pauli Combination` | `exp(i*theta*(n . sigma)) = cos(theta)*I + i*sin(theta)*(n . sigma) for unit n; exp(t*sigma_z) = diag(e**t, e**(-t))` |
| 428 | `46fd551f` | `Rule` | `Exponential of Rank-One and Projections` | `exp(c*P) = I + (e**c - 1)*P for P**2 = P; exp(u*v^T) = I + ((e**(v^T*u) - 1)/(v^T*u))*u*v^T if v^T*u != 0` |
| 429 | `203133ac` | `Rule` | `Exponential of Kronecker Sum` | `exp(A kron I + I kron B) = exp(A) kron exp(B); exp(A kron B) is not exp(A) kron exp(B)` |
| 430 | `a05272e9` | `Rule` | `Exponential of Circulant / Companion` | `circulant exp via DFT: exp(C) is circulant with eigenvalues exp(lambda_k); exp(t*C(p)) solves the scalar ODE p(D)*y = 0 in the companion state` |
| 431 | `72b3b74f` | `Rule` | `Matrix Exponential ODE` | `x' = A*x, x(0) = x_0 has unique solution x(t) = exp(t*A)*x_0; inhomogeneous x' = A*x + b(t): x(t) = exp(t*A)*x_0 + integral(0..t) exp((t - s)*A)*b(s) ds (variation of constants)` |
| 432 | `fa3cf1b1` | `Rule` | `Exponential Derivative` | `d/dt exp(t*A) = A*exp(t*A) = exp(t*A)*A; d exp(A + t*E)/dt at 0 = integral(0..1) exp(s*A)*E*exp((1 - s)*A) ds` |
| 433 | `5e476b29` | `Rule` | `Exponential Bounds` | `norm(exp(A)) <= exp(norm(A)); norm(exp(t*A)) <= exp(t*mu(A)) with logarithmic norm mu(A); norm(exp(A) - I) <= exp(norm(A)) - 1` |
| 434 | `ea9701af` | `Rule` | `Lie-Trotter Product Formula` | `exp(A + B) = lim_(k->inf) (exp(A/k)*exp(B/k))**k for all A, B; error O(norm([A, B])/k)` |
| 435 | `649ad4cc` | `Rule` | `Strang Splitting` | `exp(h*(A + B)) = exp(h*A/2)*exp(h*B)*exp(h*A/2) + O(h**3) (second order)` |
| 436 | `f08e2758` | `Rule` | `Zassenhaus Formula` | `exp(t*(X + Y)) = exp(t*X)*exp(t*Y)*exp(-t**2*[X, Y]/2)*exp(t**3*(2*[Y, [X, Y]] + [X, [X, Y]])/6)*...` |
| 437 | `617b9f2c` | `Rule` | `Golden-Thompson Inequality` | `tr(exp(A + B)) <= tr(exp(A)*exp(B)) for Hermitian A, B (fails for three matrices in the naive form)` |
| 438 | `dafd2186` | `Rule` | `Scaling and Squaring (Higham)` | `exp(A) = (exp(A/2**s))**(2**s) with s chosen so that norm(A/2**s) <= theta_m, then a diagonal Pade approximant r_(mm) of degree m <= 13 (Higham 2005/2009, backward error at unit roundoff level); cost on the order of (pi_m + s)*n**3 flops` |
| 439 | `0325679c` | `Rule` | `Pade Approximation of exp` | `r_(km)(z) = p_(km)(z)/q_(km)(z) with p_(km)(z) = sum_(j=0..k) ((k + m - j)!*k!)/((k + m)!*j!*(k - j)!)*z**j and q_(km)(z) = p_(mk)(-z); diagonal case exp(z) - r_(mm)(z) = (-1)**m*(m!)**2/((2*m)!*(2*m + 1)!)*z**(2*m+1) + O(z**(2*m+2))` |
| 440 | `65f30677` | `Rule` | `Taylor Truncation for exp` | `sum_(k<=m) A**k/k! with error <= norm(A)**(m+1)/(m + 1)! * exp(norm(A)); Paterson-Stockmeyer evaluates degree-m polynomial in about 2*sqrt(m) matrix products` |
| 441 | `74d1ca2f` | `Rule` | `Krylov and Chebyshev Approximation of exp(t*A)*v` | `exp(t*A)*v ~ beta*V_m*exp(t*H_m)*e_1 with Arnoldi/Lanczos; Chebyshev: exp(t*A) ~ sum c_k(t)*T_k(A~) with Bessel coefficients I_k(.) for spectra in [-1, 1]; error decays superexponentially past m ~ t*norm(A)` |
| 442 | `907119da` | `Rule` | `Matrix Logarithm Definition` | `log(A) = X such that exp(X) = A; principal logarithm exists uniquely if A has no eigenvalues on the closed negative real axis (-inf, 0], with eigenvalues of log(A) having imaginary parts in (-pi, pi)` |
| 443 | `3c000ce9` | `Rule` | `Logarithm Series` | `log(I + X) = sum_(k>=1) (-1)**(k+1)*X**k/k for rho(X) < 1 (norm(X) < 1 sufficient)` |
| 444 | `8dbf577c` | `Rule` | `Logarithm Existence` | `nonsingular A has a (nonprincipal) logarithm over C; a real A has a real logarithm iff it is nonsingular and every Jordan block for a negative real eigenvalue occurs an even number of times` |
| 445 | `5fbb7061` | `Rule` | `Logarithm Properties` | `exp(log A) = A; log(A**(-1)) = -log(A); log(S*A*S**(-1)) = S*log(A)*S**(-1); log(A**t) = t*log(A) for the principal branch when t is real and arg of the eigenvalues allows (A**t defined as exp(t*log A)); log(A*B) = log A + log B if A*B = B*A and the branches add` |
| 446 | `133d67a9` | `Rule` | `Inverse Scaling and Squaring` | `log(A) = 2**k*log(A**(1/2**k)) with Pade approximant on A**(1/2**k) close to I (Higham, Cheng et al.)` |
| 447 | `b6b1f528` | `Rule` | `Logarithm of Determinant` | `log det(A) = tr(log A) for A PD` |
| 448 | `159ef69a` | `Rule` | `Matrix Square Root Definition` | `X with X**2 = A; principal square root exists uniquely for A with no eigenvalues on (-inf, 0], with eigenvalues in the right half-plane; for A PSD the PSD root is unique` |
| 449 | `56e27a79` | `Rule` | `Square Root Count` | `a nonsingular A whose s distinct eigenvalues each occupy a single Jordan block has exactly 2**s square roots; with repeated blocks there may be infinitely many (I_n for n >= 2 has infinitely many, e.g. all reflections)` |
| 450 | `2f247f45` | `Rule` | `Square Root Formulas` | `2x2 (Levinger): sqrt(A) = (A + sqrt(det A)*I)/sqrt(tr(A) + 2*sqrt(det A)) when the denominator is nonzero; diagonalizable: sqrt(A) = V*diag(sqrt(lambda_i))*V**(-1); a singular matrix may have no square root (e.g. the 2x2 nilpotent Jordan block)` |
| 451 | `e8805a73` | `Rule` | `Newton Iteration for Square Root: X_(k+1) = (X_k + X_k**(-1)*A)/2 (unstable); stable coupled Denman-Beavers iteration Y_(k+1) = (Y_k + Z_k**(-1))/2, Z_(k+1) = (Z_k + Y_k**(-1))/2 with Y_0 = A, Z_0 = I gives Y_k` | `A**(1/2), Z_k -> A**(-1/2); quadratic convergence` |
| 452 | `40752d99` | `Rule` | `Schur Method for Square Root` | `A = Q*T*Q^H, solve R**2 = T by r_(ii) = sqrt(t_(ii)), r_(ij) = (t_(ij) - sum_(k=i+1..j-1) r_(ik)*r_(kj))/(r_(ii) + r_(jj)) (Bjorck-Hammarling); O(n**3) flops` |
| 453 | `cbae306c` | `Rule` | `Sign Function` | `sign(A) = A*(A**2)**(-1/2) for A with no purely imaginary eigenvalues; eigenvalues +-1; sign(A)**2 = I; Newton iteration X_(k+1) = (X_k + X_k**(-1))/2 with X_0 = A converges quadratically` |
| 454 | `184508b6` | `Rule` | `Sign Function Projections` | `P_+ = (I + sign(A))/2 and P_- = (I - sign(A))/2 are spectral projectors onto invariant subspaces for eigenvalues in the right and left half-planes; solves Lyapunov and Riccati equations` |
| 455 | `70dc4b17` | `Rule` | `Polar Factor Iteration` | `the Newton iteration X_(k+1) = (X_k + X_k**(-H))/2 with X_0 = A converges quadratically to the unitary polar factor of nonsingular A (compare X_k**(-1) for the sign function)` |
| 456 | `54ea2a84` | `Rule` | `Matrix Power A**t` | `A**t = exp(t*log A) for principal log (A with no eigenvalues in (-inf, 0]); integer powers by repeated squaring O(log k) products; A**(1/p) principal p-th root` |
| 457 | `561919ca` | `Rule` | `Principal p-th Root` | `unique X with X**p = A and spectrum in the sector abs(arg(z)) < pi/p; Newton, Schur-Newton and inverse Newton methods; condition depends on the sector` |
| 458 | `c0973421` | `Rule` | `Fractional Powers of PSD: A**s = U*Lambda**s*U^H for s >= 0; for s < 0 requires PD; (A**s)**t = A**(s*t); A` | `A**s operator monotone for 0 <= s <= 1` |
| 459 | `908119e1` | `Rule` | `Matrix Sine and Cosine` | `cos(A) = sum (-1)**k*A**(2k)/(2*k)!, sin(A) = sum (-1)**k*A**(2k+1)/(2*k + 1)!; cos(A) = (exp(i*A) + exp(-i*A))/2, sin(A) = (exp(i*A) - exp(-i*A))/(2*i); sin(A)**2 + cos(A)**2 = I; second-order ODE x'' = -A*x has solution cos(t*sqrt(A))*x_0 + sqrt(A)**(-1)*sin(t*sqrt(A))*x_0'` |
| 460 | `64da75f8` | `Rule` | `Matrix Hyperbolic Functions` | `cosh(A) = (exp(A) + exp(-A))/2, sinh(A) = (exp(A) - exp(-A))/2; cosh(A)**2 - sinh(A)**2 = I; tanh(A) = sinh(A)*cosh(A)**(-1)` |
| 461 | `89e7e8c5` | `Rule` | `Inverse Trigonometric` | `arcsin, arccos, arctan(A) via power series for rho(A) < 1 or log formulas arctan(A) = (1/(2*i))*log((I + i*A)*(I - i*A)**(-1)) (principal, no eigenvalues on the branch cuts)` |
| 462 | `61840926` | `Rule` | `Cayley Transform` | `C(A) = (I - A)*(I + A)**(-1) for A without eigenvalue -1; involutive C(C(A)) = A; maps skew-symmetric to orthogonal (no eigenvalue -1) and symmetric PD to contractions; eigenvalues (1 - lambda)/(1 + lambda); also (A - I)*(A + I)**(-1) variant` |
| 463 | `aa7c8353` | `Rule` | `Cayley Transform for Unitary` | `skew-Hermitian K => U = (I - K)*(I + K)**(-1) is unitary; conversely U (without eigenvalue -1) gives K = (I - U)*(I + U)**(-1) skew-Hermitian` |
| 464 | `5ba93751` | `Rule` | `Resolvent and Neumann Functions` | `(z*I - A)**(-1) = sum_(k>=0) A**k/z**(k+1) for abs(z) > rho(A); (I - z*A)**(-1) = sum z**k*A**k for abs(z)*rho(A) < 1` |
| 465 | `0ccd88b8` | `Rule` | `Matrix Geometric Series` | `sum_(k=0..N-1) A**k = (I - A**N)*(I - A)**(-1) when I - A is invertible; sum_(k>=0) (k + 1)*A**k = (I - A)**(-2) for rho(A) < 1` |
| 466 | `4c111dbc` | `Rule` | `Mittag-Leffler and phi-Functions` | `E_alpha(A) = sum_(k>=0) A**k/Gamma(alpha*k + 1); phi_k(A) = sum_(j>=0) A**j/(j + k)!, phi_0 = exp, phi_(k+1)(A)*A = phi_k(A) - I/k!` |
| 467 | `47cd356c` | `Rule` | `Exponential Integrators (phi-functions)` | `exp(h*A)*x_0 + h*phi_1(h*A)*b solves x' = A*x + b for constant b; Rosenbrock/ETD schemes use phi_1, phi_2` |
| 468 | `0d3f70e3` | `Rule` | `Function Norm Bound (normal case)` | `for normal A, norm(f(A))_2 = max over lambda in sigma(A) of abs(f(lambda)); for general A the bound requires the numerical range (see Crouzeix-Palencia)` |
| 469 | `dcccfca2` | `Rule` | `Crouzeix-Palencia Theorem` | `norm(f(A))_2 <= (1 + sqrt(2))*max_(z in W(A)) abs(f(z)) for f analytic on a neighbourhood of the numerical range W(A) (conjectured constant 2)` |
| 470 | `3fb33370` | `Rule` | `Matrix Functions Computation` | `Schur-Parlett algorithm computes f(A) for general f via Schur form and blocking, O(n**3); direct Taylor, rational (Pade), polynomial (Chebyshev), contour-integral (trapezoid), and Krylov methods for f(A)*b` |
| 471 | `9e991a35` | `Rule` | `Contour Integral Quadrature (Hale-Higham-Trefethen)` | `f(A) ~ sum w_j*f(z_j)*(z_j*I - A)**(-1) with trapezoid rule and conformal maps for converging geometrically` |
| 472 | `34ee265b` | `Rule` | `Function of Matrix and Trace` | `tr(f(A)) = sum f(lambda_i); stochastic Lanczos quadrature estimates tr(f(A)) for large sparse A` |


### Part P09 — NORMS, INEQUALITIES & ORDER  (leaves 473..540)


#### P09.C01 Vector and Matrix Norms  (leaves 473..540, 68 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 473 | `7ccbed26` | `Rule` | `Norm Axioms` | `norm(x) >= 0 with equality iff x = 0; norm(c*x) = abs(c)*norm(x); triangle inequality norm(x + y) <= norm(x) + norm(y); matrix norms additionally submultiplicative norm(A*B) <= norm(A)*norm(B) (consistent / matrix norm)` |
| 474 | `a10493e0` | `Rule` | `Vector p-Norms` | `norm(x)_p = (sum abs(x_i)**p)**(1/p) for 1 <= p < inf; norm(x)_inf = max abs(x_i); norm(x)_1 = sum abs(x_i); not a norm for 0 < p < 1 (quasi-norm); norm(x)_0 = number of nonzeros (not a norm)` |
| 475 | `fc5b442b` | `Rule` | `Norm Equivalence Constants (vectors, x in C**n)` | `norm(x)_inf <= norm(x)_2 <= norm(x)_1 <= sqrt(n)*norm(x)_2 <= n*norm(x)_inf; generally for 1 <= p <= q <= inf: norm(x)_q <= norm(x)_p <= n**(1/p - 1/q)*norm(x)_q` |
| 476 | `dce135d8` | `Rule` | `Holder Inequality` | `abs(x^H*y) <= norm(x)_p*norm(y)_q for 1/p + 1/q = 1; Cauchy-Schwarz for p = q = 2: abs(x^H*y) <= norm(x)_2*norm(y)_2 with equality iff linearly dependent` |
| 477 | `d2c5cfd4` | `Rule` | `Minkowski Inequality` | `norm(x + y)_p <= norm(x)_p + norm(y)_p for p >= 1` |
| 478 | `8554f71d` | `Rule` | `Dual Norm` | `norm(y)_D = max over norm(x) = 1 of abs(y^H*x); dual of l_p is l_q with 1/p + 1/q = 1; self-dual l_2; norm(x)_DD = norm(x); Holder generalization abs(y^H*x) <= norm(x)*norm(y)_D` |
| 479 | `47a23cfb` | `Rule` | `Unit Balls` | `l_1 ball is a cross-polytope, l_inf ball a cube, l_2 ball Euclidean; ball volumes in R**n: V_p(n) = (2*Gamma(1/p + 1))**n/Gamma(n/p + 1)` |
| 480 | `2ea2f534` | `Rule` | `Weighted and Mahalanobis Norm` | `norm(x)_A = sqrt(x^H*A*x) for A PD; unit ball is the ellipsoid; dual norm sqrt(y^H*A**(-1)*y)` |
| 481 | `6aabcc60` | `Rule` | `Frobenius Norm` | `norm(A)_F = sqrt(sum abs(A_(ij))**2) = sqrt(tr(A^H*A)) = sqrt(sum sigma_i**2); unitarily invariant, submultiplicative, norm(A*B)_F <= norm(A)_2*norm(B)_F` |
| 482 | `6895a689` | `Rule` | `Induced (Operator) p-Norm` | `norm(A)_p = max_(x != 0) norm(A*x)_p/norm(x)_p; submultiplicative; norm(A*x) <= norm(A)*norm(x)` |
| 483 | `66e8e277` | `Rule` | `Induced 1-Norm` | `norm(A)_1 = max_j sum_i abs(A_(ij)) (maximum absolute column sum)` |
| 484 | `7f884fa0` | `Rule` | `Induced Infinity-Norm` | `norm(A)_inf = max_i sum_j abs(A_(ij)) (maximum absolute row sum); norm(A^H)_inf = norm(A)_1` |
| 485 | `0c770c6b` | `Rule` | `Spectral Norm` | `norm(A)_2 = sigma_max(A) = sqrt(lambda_max(A^H*A)); unitarily invariant; norm(A)_2 = max over unit x, y of abs(y^H*A*x); norm(A^H)_2 = norm(A)_2; norm(A)_2 = rho(A) for normal A` |
| 486 | `95bc2b06` | `Rule` | `Spectral Norm Bounds` | `norm(A)_2 <= sqrt(norm(A)_1*norm(A)_inf); norm(A)_2 <= norm(A)_F <= sqrt(rank(A))*norm(A)_2; norm(A^H*A)_2 = norm(A)_2**2 (C*-identity)` |
| 487 | `d2eb2974` | `Rule` | `Max-Norm and Entrywise Norms` | `norm(A)_max = max abs(A_(ij)) (not submultiplicative; n*norm(A)_max is); entrywise l_p norms (sum abs(A_(ij))**p)**(1/p) (p = 2 gives Frobenius, p = 1 the "sum" norm)` |
| 488 | `2b5145c6` | `Rule` | `Norm Equivalence Constants (matrices, m x n)` | `norm(A)_2 <= norm(A)_F <= sqrt(min(m, n))*norm(A)_2; norm(A)_max <= norm(A)_2 <= sqrt(m*n)*norm(A)_max; norm(A)_1/sqrt(m) <= norm(A)_2 <= sqrt(n)*norm(A)_1; norm(A)_inf/sqrt(n) <= norm(A)_2 <= sqrt(m)*norm(A)_inf; norm(A)_F/sqrt(n) <= norm(A)_1 <= sqrt(m)*norm(A)_F` |
| 489 | `50ce0611` | `Rule` | `Nuclear (Trace) Norm` | `norm(A)_* = sum sigma_i = tr(sqrt(A^H*A)); dual of the spectral norm; convex envelope of rank on the spectral-norm unit ball; norm(A)_* <= sqrt(rank)*norm(A)_F` |
| 490 | `1f153d3b` | `Rule` | `Schatten p-Norms` | `norm(A)_(S_p) = (sum sigma_i**p)**(1/p), p >= 1; S_1 nuclear, S_2 Frobenius, S_inf spectral; unitarily invariant; dual of S_p is S_q (1/p + 1/q = 1); Holder abs(tr(A^H*B)) <= norm(A)_(S_p)*norm(B)_(S_q)` |
| 491 | `f5b2c581` | `Rule` | `Ky Fan k-Norms` | `norm(A)_(k) = sum_(i<=k) sigma_i(A); k = 1 spectral, k = rank nuclear; unitarily invariant; dual is max(norm(.)_2, norm(.)_*/k)` |
| 492 | `d5f5c3c3` | `Rule` | `Unitarily Invariant Norms` | `norm(U*A*V) = norm(A); every such norm is a symmetric gauge function of the singular values (von Neumann); dominance: norm(A) <= norm(B) for all such norms iff Ky Fan norms are all <=` |
| 493 | `734e0841` | `Rule` | `Induced Norm of a Rank-One Matrix` | `norm(u*v^H)_2 = norm(u)_2*norm(v)_2 = norm(u*v^H)_F; norm(u*v^H)_1 = norm(u)_1*norm(v)_inf (column-sum form)` |
| 494 | `c857f95e` | `Rule` | `Operator Norms Table p -> q` | `norm(A)_(p->q) = max norm(A*x)_q/norm(x)_p; (2->2) spectral; (1->1) max column l_1 sum; (inf->inf) max row l_1 sum; (1->2) max column 2-norm; (2->inf) max row 2-norm; (1->inf) max abs entry; (inf->1) cut norm related; (2->1), (inf->2) etc. via duality norm(A)_(p->q) = norm(A^H)_(q'->p')` |
| 495 | `512f6739` | `Rule` | `Grothendieck Inequality` | `for A real, max over unit vectors u_i, v_j in a Hilbert space of sum A_(ij)*<u_i, v_j> <= K_G*max over signs x_i, y_j of sum A_(ij)*x_i*y_j with 1.67 <= K_G <= 1.78 (Davie-Reeds; Braverman et al.)` |
| 496 | `68e1e787` | `Rule` | `Spectral Radius and Norms` | `rho(A) <= norm(A) for every consistent norm; for each eps > 0 there is a norm with norm(A) <= rho(A) + eps; Gelfand: rho(A) = lim norm(A**k)**(1/k)` |
| 497 | `8b6b7279` | `Rule` | `Neumann Norm Bound` | `norm((I - A)**(-1)) <= 1/(1 - norm(A)) for norm(A) < 1` |
| 498 | `a4b4ad0b` | `Rule` | `Condition Number` | `kappa_p(A) = norm(A)_p*norm(A**(-1))_p >= 1; kappa_2(A) = sigma_max/sigma_min; kappa(A*B) <= kappa(A)*kappa(B); kappa_2(A^H*A) = kappa_2(A)**2` |
| 499 | `2e039459` | `Rule` | `Condition Number and Distance to Singularity` | `min norm(E)_2/norm(A)_2 over singular A + E equals 1/kappa_2(A) (Eckart-Young / Kahan); also for other norms (Gastinel-Kahan)` |
| 500 | `6815715d` | `Rule` | `Condition Number of Orthogonal / Normal` | `kappa_2(Q) = 1; normal A: kappa_2(A) = max abs(lambda)/min abs(lambda)` |
| 501 | `88e7b46f` | `Rule` | `Equilibration` | `scaling the columns of A to unit 2-norm gives kappa_2 within a factor sqrt(n) of the minimum over all column scalings (van der Sluis)` |
| 502 | `43e9b5e0` | `Rule` | `Matrix Norm Inequalities (Submultiplicative)` | `norm(A*B)_F <= norm(A)_F*norm(B)_F; norm(A*B)_F <= norm(A)_2*norm(B)_F; abs(tr(A*B)) <= norm(A)_F*norm(B)_F` |
| 503 | `351c1043` | `Rule` | `Mirsky Inequality` | `for unitarily invariant norm, norm(diag(sigma_i(A) - sigma_i(B))) <= norm(A - B) (singular value perturbation); in 2-norm: abs(sigma_i(A) - sigma_i(B)) <= norm(A - B)_2 (Weyl)` |
| 504 | `07faaf5b` | `Rule` | `Hoffman-Wielandt (Singular Values)` | `sum (sigma_i(A) - sigma_i(B))**2 <= norm(A - B)_F**2` |
| 505 | `e3f67352` | `Rule` | `Polar Factor Nearest Unitary` | `the unitary U minimizing norm(A - U) in any unitarily invariant norm is the polar factor of A (Fan-Hoffman); nearest PSD matrix to Hermitian A: clip negative eigenvalues (Frobenius); nearest correlation matrix by Higham alternating projections` |
| 506 | `03658430` | `Rule` | `Cauchy-Schwarz and Gram Determinant` | `abs(<x, y>)**2 <= <x, x>*<y, y>; Gram matrix G of vectors is PSD with det(G) >= 0, = 0 iff linearly dependent` |
| 507 | `d36d8838` | `Rule` | `Cauchy-Schwarz for Matrices` | `abs(tr(A^H*B))**2 <= tr(A^H*A)*tr(B^H*B); for PSD blocks [A, B; B^H, C] >= 0 implies B^H*A**(-1)*B <= C and abs(x^H*B*y)**2 <= (x^H*A*x)*(y^H*C*y)` |
| 508 | `086324d6` | `Rule` | `Bessel and Parseval` | `for orthonormal {q_i}, sum abs(<x, q_i>)**2 <= norm(x)**2 with equality for a complete basis; norm(A)_F**2 = sum_i norm(A*q_i)**2 for any orthonormal basis` |
| 509 | `a8b7cfb1` | `Rule` | `Young Inequality (scalars and matrices)` | `ab <= a**p/p + b**q/q (1/p + 1/q = 1); matrix version: norm(A*B)_(unitarily invariant) <= norm(A**p/p + B**q/q) for PSD A, B (Ando)` |
| 510 | `cefeb02a` | `Rule` | `Arithmetic-Geometric Mean (Matrix, Bhatia-Kittaneh)` | `norm(A**(1/2)*B**(1/2)) <= (1/2)*norm(A + B) for PSD A, B and every unitarily invariant norm; norm(A*B) <= (1/4)*norm((A + B)**2)-type inequalities` |
| 511 | `bfb16242` | `Rule` | `Kantorovich Inequality` | `A PD with eigenvalues in [m, M]: (x^H*A*x)*(x^H*A**(-1)*x) <= ((M + m)**2/(4*M*m))*norm(x)_2**4; steepest descent rate ((kappa - 1)/(kappa + 1))**2 follows` |
| 512 | `7c981f87` | `Rule` | `Schur Product Theorem` | `A, B PSD => A o B PSD; A PD and B PSD with positive diagonal => A o B PD; norm(A o B)_2 <= max_i A_(ii)*norm(B)_2 for PSD A` |
| 513 | `c2250584` | `Rule` | `PSD Entry Bound` | `PSD A has abs(A_(ij))**2 <= A_(ii)*A_(jj); every PSD matrix is a Gram matrix A_(ij) = <x_i, x_j>` |
| 514 | `4170cdd2` | `Rule` | `Weyl Eigenvalue Inequalities` | `A, B Hermitian: lambda_k(A) + lambda_min(B) <= lambda_k(A + B) <= lambda_k(A) + lambda_max(B); more generally lambda_(i+j-1)(A + B) <= lambda_i(A) + lambda_j(B) (decreasing order)` |
| 515 | `73c4ddd1` | `Rule` | `Weyl Singular Value Inequalities` | `sigma_(i+j-1)(A + B) <= sigma_i(A) + sigma_j(B); sigma_(i+j-1)(A*B) <= sigma_i(A)*sigma_j(B); for square A, sigma_min(A)*sigma_i(B) <= sigma_i(A*B) <= sigma_max(A)*sigma_i(B)` |
| 516 | `27e07884` | `Rule` | `Cauchy Interlacing` | `eigenvalues of a Hermitian matrix interlace those of any principal submatrix of order n - 1: lambda_k(A) <= lambda_k(A_(n-1)) <= lambda_(k+1)(A) (increasing order)` |
| 517 | `5d7fb611` | `Rule` | `Courant-Fischer Min-Max` | `lambda_k(A) = min_(dim S = k) max_(x in S, norm(x) = 1) x^H*A*x for Hermitian A (increasing order); sigma_k via A^H*A` |
| 518 | `60fb97e0` | `Rule` | `Weyl Majorization (eigenvalues vs singular values)` | `prod_(i<=k) abs(lambda_i(A)) <= prod_(i<=k) sigma_i(A) for all k, with equality at k = n; hence sum_(i<=k) abs(lambda_i) <= sum_(i<=k) sigma_i` |
| 519 | `50d395b5` | `Rule` | `Horn Inequalities and Lidskii` | `eigenvalues of A + B (Hermitian) satisfy the Horn inequalities (conjecture proven by Klyachko, Knutson-Tao): lambda(A + B) in the polytope; Lidskii: lambda(A + B) - lambda(A) is majorized by lambda(B)` |
| 520 | `f31ecb50` | `Rule` | `Schur-Horn Theorem` | `diagonal of Hermitian A is majorized by its eigenvalues; any vector majorized by lambda is the diagonal of some Hermitian matrix with spectrum lambda` |
| 521 | `68cac6b3` | `Rule` | `Lieb Concavity: (A, B)` | `tr(K^H*A**p*K*B**q) is jointly concave on PSD pairs for p, q >= 0, p + q <= 1; Lieb's theorem A -> tr(exp(H + log A)) concave on PD A` |
| 522 | `31b7314a` | `Rule` | `Araki-Lieb-Thirring` | `for PSD A, B, q >= 0, r >= 1: tr((B**(1/2)*A*B**(1/2))**(r*q)) <= tr((B**(r/2)*A**r*B**(r/2))**q); for 0 <= r <= 1 reversed` |
| 523 | `67271678` | `Rule` | `Von Neumann Trace Inequality` | `abs(tr(A*B)) <= sum_i sigma_i(A)*sigma_i(B); for Hermitian A, B: tr(A*B) <= sum_i lambda_i^down(A)*lambda_i^down(B)` |
| 524 | `d57a0b82` | `Rule` | `Peierls-Bogoliubov` | `tr(e**(A + B))/tr(e**A) >= e**(tr(B*e**A)/tr(e**A)) for Hermitian A, B (free energy variational bound)` |
| 525 | `c40b3cc2` | `Rule` | `Jensen Trace Inequality` | `for convex f on an interval and Hermitian A with spectrum in it, f(<x, A*x>) <= <x, f(A)*x> for unit x; tr(f(A)) convex in A` |
| 526 | `1cec733d` | `Rule` | `Klein Inequality` | `for convex f, tr(f(A) - f(B) - (A - B)*f'(B)) >= 0 for Hermitian A, B; relative entropy S(rho \|\| sigma) = tr(rho*(log rho - log sigma)) >= 0 with equality iff rho = sigma` |
| 527 | `3e5f1a4b` | `Rule` | `Loewner Order` | `A >= B iff A - B PSD; A >= B > 0 implies B**(-1) >= A**(-1), det(A) >= det(B), tr(A) >= tr(B), lambda_k(A) >= lambda_k(B), A**(1/2) >= B**(1/2); but A**2 >= B**2 can fail` |
| 528 | `a7b8e968` | `Rule` | `Operator Monotone Functions (Loewner)` | `f operator monotone on (0, inf) iff A >= B > 0 => f(A) >= f(B); examples: t**s (0 < s <= 1), log t, -1/t, t/(t + c); counterexample t**2, e**t` |
| 529 | `6cded2bf` | `Rule` | `Operator Convex Functions` | `t**2, t**(-1), t**s for 1 <= s <= 2 and -1 <= s <= 0, t*log(t), -t**s for 0 <= s <= 1 are operator convex on (0, inf); e**t is not` |
| 530 | `1494de1d` | `Rule` | `Congruence and Order` | `A >= B => X^H*A*X >= X^H*B*X for any X; A >= B > 0 iff B**(-1/2)*A*B**(-1/2) >= I` |
| 531 | `fefc3716` | `Rule` | `Schur Complement Order` | `[A, B; B^H, C] >= 0 iff A >= 0, C(B) subset C(A) and C - B^H*A^+*B >= 0; the Schur complement C - B^H*A**(-1)*B is jointly concave in (A, B, C) in the Loewner order` |
| 532 | `665478eb` | `Rule` | `Geometric Mean` | `A # B = A**(1/2)*(A**(-1/2)*B*A**(-1/2))**(1/2)*A**(1/2) for PD A, B; A # B = B # A; X = A # B is the unique PD solution of X*A**(-1)*X = B; det(A # B) = sqrt(det(A)*det(B)); harmonic <= geometric <= arithmetic: 2*(A**(-1) + B**(-1))**(-1) <= A # B <= (A + B)/2` |
| 533 | `70308a2c` | `Rule` | `Parallel Sum and Harmonic Mean` | `A : B = (A**(-1) + B**(-1))**(-1) = A*(A + B)**(-1)*B for PD A, B; harmonic mean 2*(A : B); monotone and concave in each argument` |
| 534 | `a7ea2311` | `Rule` | `Positive Definite Cone Geometry` | `PD matrices form an open convex cone; geodesic distance (affine-invariant) d(A, B) = norm(log(A**(-1/2)*B*A**(-1/2)))_F; log-Euclidean distance norm(log A - log B)_F; Bures-Wasserstein distance W(A, B)**2 = tr(A + B - 2*(A**(1/2)*B*A**(1/2))**(1/2))` |
| 535 | `38b3a0f6` | `Rule` | `Cone of PSD Matrices` | `self-dual under trace inner product (A PSD iff tr(A*B) >= 0 for all PSD B); extreme rays are rank-one x*x^H; face lattice by range` |
| 536 | `de7cddb8` | `Rule` | `Elliptope and Correlation Matrices` | `set of correlation matrices {A PSD, A_(ii) = 1} is a convex body (elliptope) of dimension n*(n - 1)/2; Grothendieck / max-cut SDP relaxation optimizes over it` |
| 537 | `c8e49a31` | `Rule` | `Doubly Stochastic and Birkhoff` | `set of doubly stochastic matrices is the convex hull of permutation matrices (Birkhoff-von Neumann); dimension (n - 1)**2; extreme points are permutation matrices` |
| 538 | `f181966d` | `Rule` | `Perron-Frobenius Summary` | `nonnegative irreducible A has rho(A) simple, positive eigenvector; rho(A) between min and max row sums; rho is monotone in entries` |
| 539 | `ff97ff91` | `Rule` | `Gershgorin` | `eigenvalues of A lie in union of discs centered A_(ii) with radius sum_(j != i) abs(A_(ij)); also for columns` |
| 540 | `71480816` | `Rule` | `Bauer-Fike` | `diagonalizable A = V*Lambda*V**(-1): every eigenvalue mu of A + E has min_i abs(mu - lambda_i) <= kappa_p(V)*norm(E)_p` |


### Part P10 — MATRIX PRODUCTS, VEC IDENTITIES & MATRIX EQUATIONS  (leaves 541..602)


#### P10.C01 Products and vec Identities  (leaves 541..571, 31 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 541 | `584dd075` | `Rule` | `Kronecker Product Definition` | `A kron B = [A_(ij)*B] block matrix of size (m*p) x (n*q) for A m x n, B p x q; not commutative but A kron B = P*(B kron A)*Q for perfect-shuffle permutations P, Q` |
| 542 | `27932467` | `Rule` | `Kronecker Mixed Product` | `(A kron B)*(C kron D) = (A*C) kron (B*D) when the products are defined` |
| 543 | `c3640beb` | `Rule` | `Kronecker Transpose, Inverse, Adjoint` | `(A kron B)^T = A^T kron B^T; (A kron B)^H = A^H kron B^H; (A kron B)**(-1) = A**(-1) kron B**(-1)` |
| 544 | `97ac145d` | `Rule` | `Kronecker Trace, Determinant, Rank` | `tr(A kron B) = tr(A)*tr(B); det(A kron B) = det(A)**p*det(B)**m (A m x m, B p x p); rank(A kron B) = rank(A)*rank(B)` |
| 545 | `f8296186` | `Rule` | `Kronecker Spectrum and Norms` | `eigenvalues lambda_i*mu_j; singular values sigma_i*tau_j; norm(A kron B)_2 = norm(A)_2*norm(B)_2; norm(A kron B)_F = norm(A)_F*norm(B)_F` |
| 546 | `c8966768` | `Rule` | `Kronecker Sum` | `A kron I + I kron B has eigenvalues lambda_i + mu_j and exp(A kron I + I kron B) = exp(A) kron exp(B); 2D Laplacian = T kron I + I kron T` |
| 547 | `511ea28b` | `Rule` | `Vec Operator: vec(A) stacks columns of A into a vector of length m*n (column-major); vec is a linear isomorphism F**(m x n)` | `F**(m*n)` |
| 548 | `d2579537` | `Rule` | `Vec of Product` | `vec(A*X*B) = (B^T kron A)*vec(X); vec(A*X) = (I kron A)*vec(X); vec(X*B) = (B^T kron I)*vec(X)` |
| 549 | `f3b919fb` | `Rule` | `Vec and Trace` | `tr(A^T*B) = vec(A)^T*vec(B); tr(A*B*C*D) = vec(A^T)^T*(D^T kron B)*vec(C)` |
| 550 | `69cfe2d7` | `Rule` | `Vec of Hadamard Product` | `vec(A o B) = diag(vec(A))*vec(B)` |
| 551 | `e7e3f027` | `Rule` | `Vec of Transpose` | `vec(A^T) = K_(mn)*vec(A) with commutation matrix K_(mn)` |
| 552 | `4832efe8` | `Rule` | `Commutation Matrix K_(mn)` | `permutation matrix with K_(mn)*vec(A) = vec(A^T) for A m x n; K_(mn)**T = K_(mn)**(-1) = K_(nm); K_(nm)*(A kron B)*K_(pq) = B kron A for A m x p, B n x q; tr(K_(nn)) = n` |
| 553 | `20dcd8ff` | `Rule` | `Duplication Matrix D_n` | `vec(A) = D_n*vech(A) for symmetric A (vech stacks the lower triangle, n*(n + 1)/2 entries); D_n^+ = (D_n^T*D_n)**(-1)*D_n^T` |
| 554 | `9fb83b3c` | `Rule` | `Elimination Matrix L_n` | `vech(A) = L_n*vec(A); L_n*D_n = I` |
| 555 | `43c7b12a` | `Rule` | `Hadamard (Schur) Product` | `(A o B)_(ij) = A_(ij)*B_(ij); commutative, associative, distributive; identity matrix J of ones; A o B PSD for PSD A, B` |
| 556 | `e6ad3202` | `Rule` | `Hadamard Product Identities` | `(a*b^T) o (c*d^T) = (a o c)*(b o d)^T; diag(x)*A*diag(y) = A o (x*y^T); 1^T*(A o B)*1 = tr(A*B^T)` |
| 557 | `8f91cb48` | `Rule` | `Khatri-Rao Product (column-wise Kronecker)` | `A odot B = [a_1 kron b_1, ..., a_k kron b_k] for A, B with k columns; (A odot B)^T*(A odot B) = (A^T*A) o (B^T*B)` |
| 558 | `86b72bde` | `Rule` | `Face-Splitting Product (row-wise Khatri-Rao)` | `row-wise Kronecker; (A bullet B)*(C kron D) = (A*C) bullet (B*D); used in tensor sketching` |
| 559 | `1afa64c9` | `Rule` | `Tracy-Singh Product` | `for partitioned A = [A_(ij)], B = [B_(kl)], A box B = [[A_(ij) kron B_(kl)]_(kl)]_(ij) (blockwise Kronecker); reduces to the Kronecker product for trivial partitions` |
| 560 | `90fd376f` | `Rule` | `Direct Sum` | `A directsum B = diag(A, B); det = det(A)*det(B); rank additive; (A directsum B)*(C directsum D) = A*C directsum B*D; eigenvalues union` |
| 561 | `2478439f` | `Rule` | `Cross Product Matrix` | `[a]_x*b = a x b; [a]_x = -[a]_x^T; (a x b) x c = b*(a . c) - a*(b . c); [a]_x**2 = a*a^T - norm(a)**2*I` |
| 562 | `34df6b4a` | `Rule` | `Outer Product and Rank One` | `a*b^T has rank one, (a*b^T)*(c*d^T) = (b^T*c)*a*d^T, tr(a*b^T) = b^T*a, norm(a*b^T)_2 = norm(a)*norm(b)` |
| 563 | `ca303b48` | `Rule` | `Matrix-Vector and Bilinear Forms` | `x^T*A*y = tr(A*y*x^T) = vec(x*y^T)^T*vec(A) = (y kron x)^T*vec(A)` |
| 564 | `fa50ba21` | `Rule` | `Block Matrix Multiplication` | `[A, B; C, D]*[E, F; G, H] = [A*E + B*G, A*F + B*H; C*E + D*G, C*F + D*H]` |
| 565 | `70e96fa9` | `Rule` | `Matrix Powers of Block Triangular` | `[A, B; 0, D]**k has (1,2) block sum_(j=0..k-1) A**j*B*D**(k-1-j)` |
| 566 | `94bea746` | `Rule` | `Matrix Polynomials and Commutation` | `matrices commute iff [A, B] = A*B - B*A = 0; commutes with all matrices iff scalar; centralizer of a nonderogatory A is the polynomials in A` |
| 567 | `8b20dd1b` | `Rule` | `Binomial Theorem for Matrices` | `(A + B)**n = sum C(n, k)*A**k*B**(n-k) if A*B = B*A; in general expands into 2**n words` |
| 568 | `4f32c806` | `Rule` | `Commutator Identities` | `[A, B] = -[B, A]; [A, B + C] = [A, B] + [A, C]; [A, B*C] = [A, B]*C + B*[A, C] (Leibniz); [A, [B, C]] + [B, [C, A]] + [C, [A, B]] = 0 (Jacobi)` |
| 569 | `8db989ae` | `Rule` | `Anticommutator Identities` | `{A, B} = A*B + B*A; [A, B*C] = {A, B}*C - B*{A, C}; Pauli matrices satisfy {sigma_i, sigma_j} = 2*delta_(ij)*I` |
| 570 | `e263673d` | `Rule` | `Hadamard Lemma (Adjoint Action)` | `e**A*B*e**(-A) = B + [A, B] + [A, [A, B]]/2! + ... = e**(ad_A)(B)` |
| 571 | `99b3da42` | `Rule` | `Powers via Diagonalization` | `A**k = V*Lambda**k*V**(-1); high powers by repeated squaring O(log k) products; Fibonacci via [1, 1; 1, 0]**k` |


#### P10.C02 Matrix Equations Table  (leaves 572..602, 31 leaves)

| ord | key | kind | expression | solvability, solution formula and algorithms |
|---:|:---|:---|:---|:---|
| | | | **Linear matrix equations** | |
| 572 | `853a6b82` | `Row` | `Sylvester equation A*X + X*B = C` | `A in C**(n x n), B in C**(m x m), X in C**(n x m); vectorized (I kron A + B^T kron I)*vec(X) = vec(C); unique solution for every C iff sigma(A) and sigma(-B) are disjoint (no lambda_i(A) + mu_j(B) = 0)` |
| 573 | `f4982d10` | `Row` | `Sylvester solution by integral` | `if all eigenvalues of A and B have Re > 0 then X = integral(0..inf) e**(-t*A)*C*e**(-t*B) dt; if Re(sigma(A)), Re(sigma(B)) < 0 then X = -integral(0..inf) e**(t*A)*C*e**(t*B) dt` |
| 574 | `2096b59a` | `Row` | `Bartels-Stewart algorithm` | `reduce A, B to (real) Schur form, solve the triangular Sylvester equation by back substitution, transform back; O(n**3 + m**3 + n*m*(n + m)) flops` |
| 575 | `34ca7fa6` | `Row` | `Hessenberg-Schur algorithm` | `Hessenberg form for the larger matrix and Schur for the other; cheaper variant of Bartels-Stewart` |
| 576 | `b7ca647d` | `Row` | `Lyapunov equation A*X + X*A^H = -Q` | `unique Hermitian solution X for Hermitian Q when lambda_i + conj(lambda_j) != 0; if A is Hurwitz (Re lambda < 0) and Q PSD then X = integral(0..inf) e**(t*A)*Q*e**(t*A^H) dt is PSD (controllability Gramian)` |
| 577 | `bbc56b54` | `Row` | `Lyapunov stability theorem` | `A is Hurwitz iff for every (some) Q > 0 the equation A^H*X + X*A = -Q has a solution X > 0` |
| 578 | `53fbb70b` | `Row` | `Stein (discrete Lyapunov) equation X - A*X*A^H = Q` | `unique solution iff lambda_i*conj(lambda_j) != 1; if rho(A) < 1, X = sum_(k>=0) A**k*Q*(A^H)**k (PSD if Q PSD); A is Schur stable iff Stein solution X > 0 for Q > 0` |
| 579 | `a2c50549` | `Row` | `Discrete Sylvester (Stein) equation X - A*X*B = C` | `unique iff lambda_i(A)*mu_j(B) != 1; if rho(A)*rho(B) < 1, X = sum_(k>=0) A**k*C*B**k; Smith's doubling iteration for fast convergence` |
| 580 | `de2c21db` | `Row` | `Equation A*X = B` | `solvable iff C(B) subset C(A); general solution X = A^+*B + (I - A^+*A)*Z; unique iff A has full column rank` |
| 581 | `9a84fe74` | `Row` | `Equation A*X*B = C` | `solvable iff A*A^+*C*B^+*B = C; general solution X = A^+*C*B^+ + Z - A^+*A*Z*B*B^+` |
| 582 | `994b7c5f` | `Row` | `Equation X*A = B` | `solution X = B*A^+ + Z*(I - A*A^+) when consistent` |
| 583 | `a5c84082` | `Row` | `Equation A*X + X*A = I and square root` | `for A with spectrum in the right half-plane, X = (1/2)*A**(-1)` |
| 584 | `9f5efa3b` | `Row` | `Polar and QR uniqueness` | `A = U*P: P unique, U unique iff A nonsingular; A = Q*R: unique with R_(ii) > 0 for full column rank; Cholesky L unique with positive diagonal` |
| 585 | `b0f78763` | `Row` | `Generalized Sylvester A*X*B + C*X*D = E` | `vectorized (B^T kron A + D^T kron C)*vec(X) = vec(E); unique solution iff this Kronecker matrix is nonsingular` |
| 586 | `f6119de8` | `Row` | `Coupled Sylvester (A*R - L*B = C, D*R - L*E = F)` | `generalized Sylvester pair; used in reordering generalized Schur forms; unique iff (A, D) and (B, E) have disjoint spectra` |
| 587 | `b206f00b` | `Row` | `Procrustes problem min norm(A*Q - B)_F over orthogonal Q` | `Q = U*V^H where A^H*B = U*Sigma*V^H (SVD); orthogonal Procrustes (Schonemann)` |
| 588 | `e4b3222f` | `Row` | `Matrix nearness (Frobenius)` | `nearest symmetric: (A + A^T)/2; nearest PSD: clip negative eigenvalues of the symmetric part (Higham); nearest orthogonal: polar factor; nearest rank-k: truncated SVD` |
| | | | **Riccati and quadratic matrix equations** | |
| 589 | `27fc9469` | `Row` | `Continuous algebraic Riccati equation (CARE)` | `A^H*X + X*A - X*B*R**(-1)*B^H*X + Q = 0 (R > 0, Q >= 0); stabilizing solution X >= 0 exists iff (A, B) stabilizable and (Q, A) detectable; unique stabilizing solution` |
| 590 | `3c6a7f81` | `Row` | `CARE via Hamiltonian matrix` | `H = [A, -B*R**(-1)*B^H; -Q, -A^H]; stable invariant subspace span([X_1; X_2]) gives X = X_2*X_1**(-1); H has spectrum symmetric about the imaginary axis` |
| 591 | `ff655b8b` | `Row` | `LQR optimal control` | `minimize integral(x^T*Q*x + u^T*R*u) dt for x' = A*x + B*u: u = -R**(-1)*B^T*X*x with X from CARE; closed loop A - B*R**(-1)*B^T*X Hurwitz` |
| 592 | `5adf762c` | `Row` | `Discrete algebraic Riccati equation (DARE)` | `X = A^H*X*A - A^H*X*B*(R + B^H*X*B)**(-1)*B^H*X*A + Q; stabilizing solution X >= 0 under stabilizability and detectability; gain K = (R + B^H*X*B)**(-1)*B^H*X*A` |
| 593 | `db067901` | `Row` | `DARE via symplectic pencil` | `generalized eigenproblem for the symplectic pencil [A, 0; -Q, I] - lambda*[I, B*R**(-1)*B^H; 0, A^H]; spectrum symmetric under lambda -> 1/conj(lambda)` |
| 594 | `c5ef1428` | `Row` | `Kalman filter Riccati` | `P = A*P*A^T - A*P*C^T*(C*P*C^T + R_v)**(-1)*C*P*A^T + Q_w; steady-state gain from the dual DARE` |
| 595 | `b90ea171` | `Row` | `Matrix quadratic equation A*X**2 + B*X + C = 0` | `solvents via linearization to a pencil; quadratic matrix equation arises in QBD Markov chains (minimal nonnegative solution via logarithmic reduction)` |
| 596 | `2d2133f4` | `Row` | `Algebraic Riccati for H-infinity` | `indefinite quadratic term A^T*X + X*A + X*(gamma**(-2)*B_1*B_1^T - B_2*B_2^T)*X + C^T*C = 0; bounded-real lemma` |
| 597 | `5b6d053c` | `Row` | `Linear matrix inequalities (LMIs)` | `F(x) = F_0 + sum x_i*F_i >= 0 (PSD); convex feasible set (spectrahedron); solved by interior-point SDP solvers` |
| 598 | `402fd5a5` | `Row` | `Lyapunov LMI` | `P > 0, A^T*P + P*A < 0 certifies stability; for A(delta) in a polytope use common P at the vertices (quadratic stability)` |
| 599 | `12a9646e` | `Row` | `Schur complement lemma for LMIs` | `[A, B; B^T, C] > 0 iff C > 0 and A - B*C**(-1)*B^T > 0; converts quadratic matrix inequalities into LMIs` |
| 600 | `384e341a` | `Row` | `Bounded Real Lemma` | `norm(C*(s*I - A)**(-1)*B + D)_inf < gamma iff exists P > 0 with [A^T*P + P*A, P*B, C^T; B^T*P, -gamma*I, D^T; C, D, -gamma*I] < 0` |
| 601 | `cc013007` | `Row` | `Semidefinite program (SDP)` | `min tr(C*X) s.t. tr(A_i*X) = b_i, X >= 0; dual max b^T*y s.t. C - sum y_i*A_i >= 0; strong duality under Slater` |
| 602 | `5837287e` | `Row` | `Matrix pencil and linear differential-algebraic equations` | `E*x' = A*x solved via Weierstrass/Kronecker form of the pencil (A - lambda*E)` |


### Part P11 — MATRIX GROUPS, LIE ALGEBRAS & EXPONENTIAL MAP  (leaves 603..652)


#### P11.C01 Matrix Groups and Lie Algebras Table  (leaves 603..652, 50 leaves)

| ord | key | kind | expression | definition, dimension and key facts |
|---:|:---|:---|:---|:---|
| | | | **Classical matrix groups** | |
| 603 | `4ef2113d` | `Row` | `General linear group GL(n, F)` | `invertible n x n matrices over F; dimension n**2 (over R or C as a manifold); Lie algebra gl(n) = all matrices; GL(n, R) has two components (det > 0, det < 0), GL(n, C) connected` |
| 604 | `328771ce` | `Row` | `Special linear group SL(n, F)` | `det = 1; dimension n**2 - 1; Lie algebra sl(n) = traceless matrices; connected (R, C); generated by elementary shears` |
| 605 | `0e8b8687` | `Row` | `Orthogonal group O(n)` | `Q^T*Q = I; dimension n*(n - 1)/2; two components (det = +-1); compact; Lie algebra so(n) = skew-symmetric matrices` |
| 606 | `b07d97c9` | `Row` | `Special orthogonal group SO(n)` | `O(n) with det = 1; connected, compact; dimension n*(n - 1)/2; SO(2) = circle, SO(3) rotations (fundamental group Z_2, double cover SU(2))` |
| 607 | `097fb8b6` | `Row` | `Unitary group U(n)` | `U^H*U = I; dimension n**2 (real); compact connected; Lie algebra u(n) = skew-Hermitian matrices` |
| 608 | `a6d55bfc` | `Row` | `Special unitary group SU(n)` | `U(n) with det = 1; dimension n**2 - 1; simply connected; su(n) = traceless skew-Hermitian; SU(2) = unit quaternions = S**3` |
| 609 | `2ec77c55` | `Row` | `Symplectic group Sp(2n, F)` | `M^T*J*M = J with J = [0, I; -I, 0]; dimension n*(2*n + 1); det = 1; Lie algebra sp(2n) = Hamiltonian matrices` |
| 610 | `73c4377e` | `Row` | `Compact symplectic group Sp(n)` | `Sp(2n, C) intersect U(2n) = quaternionic unitary group; dimension n*(2*n + 1)` |
| 611 | `d59fde25` | `Row` | `Indefinite orthogonal group O(p, q)` | `M^T*G*M = G with G = diag(I_p, -I_q); dimension n*(n - 1)/2 with n = p + q; O(3, 1) is the Lorentz group` |
| 612 | `fef984a2` | `Row` | `Lorentz group SO+(3, 1)` | `proper orthochronous Lorentz transformations; dimension 6 (3 rotations + 3 boosts); double cover SL(2, C)` |
| 613 | `0819fe59` | `Row` | `Poincare group` | `semidirect product R**4 with the Lorentz group; dimension 10` |
| 614 | `b79151e0` | `Row` | `Special Euclidean group SE(n)` | `rigid motions [R, t; 0, 1] with R in SO(n); dimension n*(n + 1)/2; SE(3) has dimension 6` |
| 615 | `d42eb375` | `Row` | `Affine group Aff(n)` | `[A, b; 0, 1] with A in GL(n); dimension n**2 + n` |
| 616 | `4c432112` | `Row` | `Upper triangular, Borel, unipotent groups` | `B_n invertible upper triangular (dimension n*(n + 1)/2); N_n unit upper triangular (n*(n - 1)/2, nilpotent); torus T_n diagonal (dimension n); B = T*N` |
| 617 | `b8b29a0e` | `Row` | `Heisenberg group` | `upper unitriangular 3x3 matrices [1, a, c; 0, 1, b; 0, 0, 1]; nilpotent, center {c}; Lie algebra [X, Y] = Z` |
| 618 | `0078e0fe` | `Row` | `Unimodular group SL(n, Z)` | `integer matrices with det 1; discrete; generated by elementary matrices; lattice in SL(n, R)` |
| 619 | `b0f2ba42` | `Row` | `Finite groups as matrices` | `permutation matrices S_n, signed permutations hyperoctahedral group (order 2**n*n!), GL(n, F_q) of order prod_(i=0..n-1) (q**n - q**i)` |
| 620 | `80fbff1d` | `Row` | `Order of GL(n, F_q) and SL(n, F_q)` | `abs(GL(n, F_q)) = prod_(i=0..n-1) (q**n - q**i); abs(SL(n, F_q)) = abs(GL)/(q - 1)` |
| 621 | `3710b1ff` | `Row` | `Spin and metaplectic groups (pointer)` | `double covers of SO(n) and Sp(2n); SU(2) -> SO(3) with kernel {+-I}` |
| | | | **Lie algebra structure** | |
| 622 | `1eabdbf7` | `Row` | `Lie bracket (commutator)` | `[X, Y] = X*Y - Y*X; bilinear, antisymmetric, Jacobi identity [X, [Y, Z]] + [Y, [Z, X]] + [Z, [X, Y]] = 0` |
| 623 | `6ee6f473` | `Row` | `Tangent space and Lie algebra` | `Lie(G) = {X : exp(t*X) in G for all t} = tangent space of G at I; so(n), u(n), sl(n), sp(2n) as above` |
| 624 | `b159f68f` | `Row` | `Lie algebra so(3)` | `basis L_x, L_y, L_z with [L_x, L_y] = L_z cyclic; isomorphic to (R**3, cross product); L_i = [e_i]_x` |
| 625 | `cc4a7b0c` | `Row` | `Lie algebra su(2)` | `basis t_k = -i*sigma_k/2 (k = 1, 2, 3) with [t_j, t_k] = eps_(jkl)*t_l; isomorphic to so(3); su(2) = {i*(a . sigma)} traceless skew-Hermitian` |
| 626 | `10278059` | `Row` | `Lie algebra sl(2)` | `basis E = [0, 1; 0, 0], F = [0, 0; 1, 0], H = [1, 0; 0, -1] with [H, E] = 2*E, [H, F] = -2*F, [E, F] = H` |
| 627 | `e8486889` | `Row` | `Lie algebra su(3)` | `eight Gell-Mann generators with structure constants f_(abc); rank 2 (Cartan subalgebra lambda_3, lambda_8)` |
| 628 | `3d5d6f05` | `Row` | `Cartan subalgebra and rank` | `maximal abelian subalgebra of diagonalizable elements; rank = dimension; so(2n) and so(2n + 1) rank n, sl(n) rank n - 1, su(n) rank n - 1, sp(2n) rank n` |
| 629 | `051ded0d` | `Row` | `Killing form` | `B(X, Y) = tr(ad_X*ad_Y); for gl(n)/sl(n): B(X, Y) = 2*n*tr(X*Y) - 2*tr(X)*tr(Y); semisimple iff B nondegenerate (Cartan criterion); so(n): B = (n - 2)*tr(X*Y); su(n) negative definite` |
| 630 | `f4eec509` | `Row` | `Adjoint representation` | `Ad_g(X) = g*X*g**(-1) (group), ad_X(Y) = [X, Y] (algebra); Ad_(exp X) = exp(ad_X)` |
| 631 | `d11dc1e3` | `Row` | `Simple and semisimple Lie algebras` | `sl(n, C) (A_(n-1)), so(2n + 1, C) (B_n), sp(2n, C) (C_n), so(2n, C) (D_n) plus exceptional G_2, F_4, E_6, E_7, E_8` |
| 632 | `6f998fc3` | `Row` | `Casimir operator` | `C = sum_a X_a*X^a (dual basis w.r.t. Killing form) commutes with the algebra; su(2): J**2 = j*(j + 1)` |
| 633 | `ca90216d` | `Row` | `Representations of su(2)` | `irreducible representations V_j of dimension 2*j + 1, j = 0, 1/2, 1, ...; tensor product V_j kron V_k = V_(j+k) + ... + V_(abs(j-k)) (Clebsch-Gordan)` |
| | | | **Exponential map and BCH** | |
| 634 | `e545fce1` | `Row` | `Exponential map exp: Lie(G) -> G` | `exp(X) = sum X**k/k!; local diffeomorphism near 0; onto for compact connected groups (SO(n), U(n), SU(n)); not onto for SL(2, R) or GL(n, R) (negative determinant)` |
| 635 | `8aa71470` | `Row` | `exp surjectivity facts` | `exp: so(n) -> SO(n), u(n) -> U(n), su(n) -> SU(n) and exp: gl(n, C) -> GL(n, C) are surjective; exp: sl(2, R) -> SL(2, R) is not surjective (for example [-1, 1; 0, -1] is not in the image)` |
| 636 | `c6b3f9a8` | `Row` | `Differential of exp` | `d exp_X(Y) = exp(X)*((1 - exp(-ad_X))/ad_X)(Y) = integral(0..1) exp(s*X)*Y*exp((1 - s)*X) ds` |
| 637 | `a7c16856` | `Row` | `Baker-Campbell-Hausdorff formula` | `exp(X)*exp(Y) = exp(X + Y + [X, Y]/2 + ([X, [X, Y]] + [Y, [Y, X]])/12 - [Y, [X, [X, Y]]]/24 + ...); converges for small X, Y; terms are Lie polynomials` |
| 638 | `30857ba0` | `Row` | `BCH for Nilpotent Case` | `if all triple commutators vanish: exp(X)*exp(Y) = exp(X + Y + [X, Y]/2) (Heisenberg/Weyl form); exp(X)*exp(Y) = exp(Y)*exp(X)*exp([X, Y]) when [X, Y] central` |
| 639 | `877a5d9f` | `Row` | `Hadamard Lemma` | `exp(X)*Y*exp(-X) = exp(ad_X)(Y) = Y + [X, Y] + [X, [X, Y]]/2! + ...` |
| 640 | `06a8f385` | `Row` | `Zassenhaus and Trotter` | `exp(t*(X + Y)) = exp(t*X)*exp(t*Y)*exp(-t**2*[X, Y]/2)*...; Lie-Trotter exp(X + Y) = lim (exp(X/k)*exp(Y/k))**k` |
| 641 | `f835bfe5` | `Row` | `Group commutator` | `exp(s*X)*exp(t*Y)*exp(-s*X)*exp(-t*Y) = exp(s*t*[X, Y] + O((s + t)**3))` |
| 642 | `7a5e2361` | `Row` | `Rodrigues rotation formula` | `exp(theta*K) = I + sin(theta)*K + (1 - cos(theta))*K**2 for skew K = [u]_x, norm(u) = 1; angle recovered by tr(R) = 1 + 2*cos(theta)` |
| 643 | `f9c945c9` | `Row` | `Logarithm on SO(3)` | `theta = arccos((tr(R) - 1)/2), log(R) = theta/(2*sin(theta))*(R - R^T) for 0 < theta < pi; singular at theta = pi` |
| 644 | `75e40780` | `Row` | `Quaternion exponential` | `unit quaternion q = cos(theta/2) + sin(theta/2)*u represents rotation by angle theta about axis u; exp((theta/2)*(u_x*i + u_y*j + u_z*k))` |
| 645 | `5ba6b541` | `Row` | `Lorentz boost exponential` | `exp(phi*K_x) = [cosh(phi), sinh(phi); sinh(phi), cosh(phi)] in the (t, x) block; rapidity phi additive` |
| 646 | `c4e80cb7` | `Row` | `Polar decomposition of GL(n, R)` | `M = Q*P with Q in O(n), P = exp(S) positive definite, S symmetric; GL(n, R) is diffeomorphic to O(n) x R**(n*(n+1)/2)` |
| 647 | `d36391ce` | `Row` | `Cartan decomposition of sl(n)` | `sl(n, R) = so(n) + sym0(n); symmetric space SL(n, R)/SO(n) = PD matrices of unit determinant with geodesics t -> A**(1/2)*exp(t*S)*A**(1/2)` |
| 648 | `267b039f` | `Row` | `Iwasawa decomposition` | `GL(n, R) = O(n)*A*N (QR: M = Q*R with R = diag * unipotent); unique` |
| 649 | `3c1855b0` | `Row` | `Bruhat decomposition` | `GL(n, F) = disjoint union over permutations w of B*w*B; Gaussian elimination PA = LU` |
| 650 | `2e167763` | `Row` | `Unitary/orthogonal Cayley and exponential parametrizations` | `Cayley (I - S)*(I + S)**(-1) rational, exp transcendental; both parametrize SO(n) from skew S` |
| 651 | `b7d68b21` | `Row` | `Lie group-algebra homomorphism` | `smooth homomorphism phi: G -> H has differential dphi: Lie(G) -> Lie(H) with phi(exp X) = exp(dphi(X)); covering SU(2) -> SO(3) induces isomorphism su(2) = so(3)` |
| 652 | `31c8693b` | `Row` | `Schur's lemma and Maschke` | `irreducible representations of a group: intertwiners are scalars; finite group representations are completely reducible; character orthogonality` |


### Part P12 — NUMERICAL LINEAR ALGEBRA: CONDITIONING, SOLVERS, COMPLEXITY  (leaves 653..712)


#### P12.C01 Conditioning, Error Analysis and Sparse Formats  (leaves 653..670, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 653 | `43d4994d` | `Rule` | `Linear System Condition Number Bound` | `for A*x = b and (A + dA)*(x + dx) = b + db with kappa(A)*norm(dA)/norm(A) < 1: norm(dx)/norm(x) <= kappa(A)/(1 - kappa(A)*norm(dA)/norm(A)) * (norm(dA)/norm(A) + norm(db)/norm(b))` |
| 654 | `8bc8b13a` | `Rule` | `Backward Error (Rigal-Gaches)` | `normwise backward error of an approximate solution y is eta = norm(b - A*y)/(norm(A)*norm(y) + norm(b)); forward error <= kappa(A)*eta to first order; algorithm is backward stable if eta = O(u)` |
| 655 | `78b0b7da` | `Rule` | `Residual and Forward Error` | `norm(x - y)/norm(x) <= kappa(A)*norm(r)/(norm(A)*norm(x)) with r = b - A*y; small residual does not imply small error when kappa is large` |
| 656 | `fea2cdeb` | `Rule` | `Componentwise Condition Number (Skeel)` | `cond(A, x) = norm(abs(A**(-1))*abs(A)*abs(x))_inf/norm(x)_inf; invariant under row scaling; Bauer-Skeel bound` |
| 657 | `18e39e81` | `Rule` | `Floating-Point Model` | `fl(a op b) = (a op b)*(1 + delta) with abs(delta) <= u; unit roundoff u = 2**(-53) (double), 2**(-24) (single), 2**(-11) (fp16), 2**(-8) (bfloat16)` |
| 658 | `ed9c62a0` | `Rule` | `Inner Product Error` | `fl(x^T*y) = x^T*y + E with abs(E) <= gamma_n*abs(x)^T*abs(y), gamma_n = n*u/(1 - n*u); matrix-matrix product abs(fl(A*B) - A*B) <= gamma_n*abs(A)*abs(B)` |
| 659 | `6d0d249c` | `Rule` | `Gaussian Elimination Backward Error` | `computed factors satisfy L~*U~ = A + dA with abs(dA) <= gamma_n*abs(L~)*abs(U~); with partial pivoting norm(dA)_inf <= p(n)*rho_n*u*norm(A)_inf for a low-degree polynomial p(n) and growth factor rho_n` |
| 660 | `f5f721f1` | `Rule` | `Growth Factor` | `rho_n = max abs(u_(ij))/max abs(a_(ij)); partial pivoting rho_n <= 2**(n-1) (attained by Wilkinson's example), complete pivoting rho_n <= n**(1/2)*(2*3**(1/2)*...*n**(1/(n-1)))**(1/2); average case modest` |
| 661 | `ab19f63f` | `Rule` | `Cholesky Backward Stability` | `Cholesky of a PD matrix runs to completion if 20*n**(3/2)*u*kappa_2(A) < 1 (roughly) and gives A + dA = R~^T*R~ with norm(dA) <= c*n*u*norm(A)` |
| 662 | `4354e411` | `Rule` | `QR (Householder) Backward Stability` | `computed R~ is the exact R of A + dA with norm(dA)_F <= c*m*n*u*norm(A)_F; Q~ orthogonal to O(u); least squares by Householder QR is backward stable` |
| 663 | `6052b661` | `Rule` | `Iterative Refinement` | `residual r = b - A*x in higher precision, solve A*d = r, x <- x + d; converges when kappa(A)*u < 1; mixed-precision refinement attains double-precision accuracy with single/half-precision factorization (kappa(A)*u_low < 1)` |
| 664 | `60590f13` | `Rule` | `Sparse Formats` | `COO stores (row, col, value) triples; CSR (compressed sparse row) stores row pointers, column indices, values with O(nnz + m) memory and O(nnz) matvec; CSC compressed by columns; ELL/ELLPACK fixed-width rows for GPUs; DIA diagonals for banded; BSR blocked; hybrid HYB` |
| 665 | `85e760b5` | `Rule` | `CSR Matrix-Vector Product` | `y_i = sum_(k = ptr_i..ptr_(i+1)-1) val_k*x_(col_k); memory-bound, about 2*nnz flops per 12*nnz bytes (value + index) so arithmetic intensity ~ 1/6 flop/byte` |
| 666 | `d1442364` | `Rule` | `Fill-In` | `elimination of a sparse matrix creates nonzeros not in A; fill depends on ordering; elimination graph / chordal completion; Cholesky of a 2D grid (N = k**2) under nested dissection costs O(N**1.5) with O(N log N) fill versus O(N**2) for banded ordering` |
| 667 | `baa560ef` | `Rule` | `Fill-Reducing Orderings` | `minimum degree / AMD (approximate minimum degree), nested dissection (METIS), reverse Cuthill-McKee for bandwidth; optimal ordering is NP-complete (Yannakakis)` |
| 668 | `2847b1c4` | `Rule` | `Sparse Direct Solvers` | `sparse Cholesky/LU with symbolic analysis (elimination tree, supernodes), numeric factorization, solve; multifrontal (MUMPS, UMFPACK), supernodal (SuperLU, CHOLMOD)` |
| 669 | `3f1ddcad` | `Rule` | `Nested Dissection Complexity` | `2D grid N unknowns: O(N log N) memory, O(N**1.5) flops; 3D grid: O(N**(4/3)) memory, O(N**2) flops (George; Lipton-Rose-Tarjan planar separator)` |
| 670 | `31547355` | `Rule` | `Graph Colouring and Parallel Sparse` | `coloring the matrix graph enables parallel Gauss-Seidel and Jacobian compression (Curtis-Powell-Reid): number of function evaluations equals chromatic number of the column intersection graph` |


#### P12.C02 Iterative Solvers and Preconditioning  (leaves 671..697, 27 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 671 | `62d534c7` | `Rule` | `Stationary Iterations` | `x_(k+1) = x_k + M**(-1)*(b - A*x_k) converges for every x_0 iff rho(I - M**(-1)*A) < 1; asymptotic rate rho(I - M**(-1)*A); Jacobi M = D, Gauss-Seidel M = D + L, SOR M = D/omega + L` |
| 672 | `aa059514` | `Rule` | `Jacobi Convergence` | `converges for strictly or irreducibly diagonally dominant A; for SPD A with 2D - A also SPD; for 2D Poisson rho_J = cos(pi/(n + 1)) so iterations ~ n**2 for fixed tolerance` |
| 673 | `dbaf6bbe` | `Rule` | `Gauss-Seidel and SOR` | `SOR iteration matrix G_omega = (D + omega*L)**(-1)*((1 - omega)*D - omega*U); converges only if 0 < omega < 2 (Kahan), for SPD A iff 0 < omega < 2 (Ostrowski-Reich); optimal omega_opt = 2/(1 + sqrt(1 - rho_J**2)) for consistently ordered matrices with rho(G_omega_opt) = omega_opt - 1` |
| 674 | `57e39c60` | `Rule` | `Conjugate Gradient (CG)` | `for SPD A, x_k minimizes the A-norm error over x_0 + K_k(A, r_0); finite termination in at most n steps (exact arithmetic) or number of distinct eigenvalues; cost per step one matvec plus 2 inner products` |
| 675 | `2f7a9cad` | `Rule` | `CG Error Bound` | `norm(e_k)_A/norm(e_0)_A <= 2*((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k with kappa = kappa_2(A); iterations to reduce error by eps: about (sqrt(kappa)/2)*ln(2/eps)` |
| 676 | `f2f8ef84` | `Rule` | `CG Polynomial View` | `e_k = p_k(A)*e_0 with p_k minimizing max over sigma(A) of abs(p(lambda)) subject to p(0) = 1; Chebyshev polynomials give the bound; clustered eigenvalues speed convergence (superlinear convergence)` |
| 677 | `c6e03204` | `Rule` | `Steepest Descent Rate` | `norm(e_k)_A <= ((kappa - 1)/(kappa + 1))**k*norm(e_0)_A (Kantorovich); square-root speedup of CG over steepest descent` |
| 678 | `4324028e` | `Rule` | `CG Recurrences` | `r_0 = b - A*x_0, p_0 = r_0; alpha_k = r_k^T*r_k/(p_k^T*A*p_k), x_(k+1) = x_k + alpha_k*p_k, r_(k+1) = r_k - alpha_k*A*p_k, beta_k = r_(k+1)^T*r_(k+1)/(r_k^T*r_k), p_(k+1) = r_(k+1) + beta_k*p_k` |
| 679 | `a4db779d` | `Rule` | `Preconditioned CG (PCG)` | `apply CG to M**(-1)*A with M SPD; rate governed by kappa(M**(-1)*A); preconditioners: Jacobi (diagonal), SSOR, incomplete Cholesky, multigrid, algebraic multigrid, domain decomposition` |
| 680 | `24cd92a7` | `Rule` | `MINRES` | `for symmetric (possibly indefinite) A minimizes norm(r_k)_2 over x_0 + K_k(A, r_0) using the three-term Lanczos recurrence; for definite A the residual obeys the CG-type bound 2*((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k; indefinite spectra converge more slowly` |
| 681 | `de0db8d8` | `Rule` | `SYMMLQ and CR` | `variants for symmetric indefinite systems based on Lanczos; conjugate residuals minimizes the residual for symmetric A` |
| 682 | `ab90f705` | `Rule` | `GMRES` | `for general A minimizes norm(b - A*x_k)_2 over x_0 + K_k(A, r_0) via Arnoldi with least squares on Hessenberg H_k; storage O(n*k) and work O(n*k**2); restarted GMRES(m) may stagnate` |
| 683 | `04a58426` | `Rule` | `GMRES Convergence Bound` | `for diagonalizable A = V*Lambda*V**(-1), norm(r_k)/norm(r_0) <= kappa(V)*min over p (deg <= k, p(0) = 1) of max over sigma(A) abs(p(lambda)); if H = (A + A^H)/2 is PD, norm(r_k)/norm(r_0) <= (1 - lambda_min(H)**2/norm(A)**2)**(k/2) (Elman); Greenbaum-Ptak-Strakos: any nonincreasing residual history is attainable for a matrix with any prescribed eigenvalues` |
| 684 | `df567226` | `Rule` | `BiCG` | `Lanczos biorthogonalization with A and A^T using short recurrences; possible breakdown; irregular residual behavior` |
| 685 | `1b7949c2` | `Rule` | `CGS (Conjugate Gradient Squared)` | `squares the BiCG polynomial, avoiding A^T but amplifying irregularities` |
| 686 | `453cce59` | `Rule` | `BiCGSTAB (van der Vorst)` | `combines BiCG step with a local GMRES(1) residual minimization; smoother convergence; two matvecs per iteration` |
| 687 | `db1d174a` | `Rule` | `QMR and TFQMR` | `quasi-minimal residual with look-ahead Lanczos; transpose-free variants` |
| 688 | `66f74bea` | `Rule` | `LSQR and LSMR` | `Golub-Kahan bidiagonalization methods for min norm(A*x - b); LSQR minimizes the residual norm and is mathematically equivalent to CG on the normal equations but numerically superior; LSMR minimizes norm(A^T*r) and gives monotone residual of the normal equations` |
| 689 | `4ae383e7` | `Rule` | `CGNR and CGNE` | `CG on A^T*A*x = A^T*b (minimizes residual) or A*A^T*y = b with x = A^T*y (minimizes error); condition number squared` |
| 690 | `49bf1fcb` | `Rule` | `Krylov Subspace Facts` | `K_k(A, b) = span{b, A*b, ..., A**(k-1)*b} = {p(A)*b : deg p < k}; dimension = degree of the minimal polynomial of b with respect to A` |
| 691 | `b160376a` | `Rule` | `Multigrid` | `V-cycle with smoothing and coarse-grid correction solves discretized elliptic PDEs in O(N) work with grid-independent convergence factor (about 0.1 per cycle for Poisson); full multigrid reaches truncation error in O(N)` |
| 692 | `9a14ea56` | `Rule` | `Algebraic Multigrid (AMG)` | `coarse variables and interpolation derived from matrix entries (Ruge-Stuben, smoothed aggregation); effective for M-matrices and elliptic problems` |
| 693 | `8356636c` | `Rule` | `Domain Decomposition` | `additive Schwarz preconditioner with overlap and coarse space has condition number O(1 + H/delta) independent of the number of subdomains with coarse grid` |
| 694 | `df97ae31` | `Rule` | `Preconditioner Quality` | `good preconditioner M ~ A with M**(-1)*A having clustered eigenvalues and cheap application; for CG, the eigenvalue spread (not only kappa) matters` |
| 695 | `2e5c5153` | `Rule` | `Spectral Equivalence` | `if c_1*x^T*M*x <= x^T*A*x <= c_2*x^T*M*x then kappa(M**(-1)*A) <= c_2/c_1; Poincare and Sobolev inequalities give mesh-independent bounds` |
| 696 | `e9e81573` | `Rule` | `Newton-Krylov: solve F(x) = 0 with Newton steps and inexact Krylov solves (Dembo-Eisenstat-Steihaug: forcing term eta_k < 1 gives local linear, eta_k` | `0 superlinear convergence); Jacobian-free via finite differences` |
| 697 | `4b042f04` | `Rule` | `Iterative Refinement with GMRES (GMRES-IR)` | `use LU in low precision as preconditioner for GMRES in higher precision to handle kappa(A)*u_low >= 1` |


#### P12.C03 Complexity of Matrix Operations  (leaves 698..712, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 698 | `8f5f1d91` | `Rule` | `Matrix Multiplication Exponent` | `omega = inf{tau : n x n matrices can be multiplied in O(n**tau) arithmetic operations}; 2 <= omega < 2.372 (current best bounds, Alman-Duan-Vassilevska Williams-Xu-Xu-Zhou ~ 2.3716)` |
| 699 | `2dd7452c` | `Rule` | `Naive Multiplication` | `n**3 multiplications and n**2*(n - 1) additions (2*n**3 flops for n x n); BLAS-3 reaches near peak flops by blocking` |
| 700 | `d0e90c1b` | `Rule` | `Strassen Algorithm` | `7 multiplications for 2x2 blocks (instead of 8): M_1 = (A_11 + A_22)*(B_11 + B_22), M_2 = (A_21 + A_22)*B_11, M_3 = A_11*(B_12 - B_22), M_4 = A_22*(B_21 - B_11), M_5 = (A_11 + A_12)*B_22, M_6 = (A_21 - A_11)*(B_11 + B_12), M_7 = (A_12 - A_22)*(B_21 + B_22); C_11 = M_1 + M_4 - M_5 + M_7, C_12 = M_3 + M_5, C_21 = M_2 + M_4, C_22 = M_1 - M_2 + M_3 + M_6; O(n**(log_2 7)) = O(n**2.807)` |
| 701 | `f4942d13` | `Rule` | `Winograd Variant` | `7 multiplications and 15 additions (instead of 18) for the 2x2 block recursion; same exponent log_2 7` |
| 702 | `b41fe7e0` | `Rule` | `Winograd Inner Product Trick` | `x^T*y = sum_(j=1..n/2) (x_(2j-1) + y_(2j))*(x_(2j) + y_(2j-1)) - sum x_(2j-1)*x_(2j) - sum y_(2j-1)*y_(2j); halves multiplications for matrix products (n**3/2 mults)` |
| 703 | `a003149d` | `Rule` | `Strassen Stability` | `componentwise error bound weaker than conventional (norm-wise only), norm(fl(C) - C) <= c*n**(log_2 12)*u*norm(A)*norm(B) roughly; practical for n above ~ 500-1000 with cutoff` |
| 704 | `65704e72` | `Rule` | `Coppersmith-Winograd Lineage` | `omega < 2.376 (Coppersmith-Winograd 1990), < 2.3728639 (Le Gall 2014), < 2.37286 (Alman-Vassilevska Williams 2021), < 2.371866 (Duan-Wu-Zhou 2023), < 2.371552 (Vassilevska Williams et al. 2024), tensor laser method; practical algorithms use Strassen-type` |
| 705 | `552a6298` | `Rule` | `Rank of Matrix Multiplication Tensor` | `the rank of the 2x2 multiplication tensor is 7 (Winograd, Hopcroft-Kerr); rank of <3, 3, 3> lies between 19 and 23 (best known 23, Laderman); AlphaTensor found 47 multiplications for 4x4 over F_2` |
| 706 | `2d4c9c05` | `Rule` | `Matrix Inversion, Determinant, LU and QR Complexity` | `all O(n**omega) (Bunch-Hopcroft, Strassen); equivalent to multiplication up to constants for inversion and determinant` |
| 707 | `4d69fbc1` | `Rule` | `Flop Counts (leading order, n x n)` | `matrix multiply 2*n**3; LU (2/3)*n**3; Cholesky (1/3)*n**3; QR Householder (4/3)*n**3 (2*m*n**2 - (2/3)*n**3 for m x n); triangular solve n**2; matrix inverse 2*n**3; symmetric eigenproblem (4/3)*n**3 reduction; SVD about 4*n**3 values (21*n**3 with vectors; 22*n**3 R-SVD)` |
| 708 | `0314ebe3` | `Rule` | `Matrix Chain Multiplication` | `product A_1*A_2*...*A_k with dimensions p_0 x p_1, ..., p_(k-1) x p_k ordered optimally by dynamic programming in O(k**3) time (O(k log k) by Hu-Shing); cost of order (ij) = p_(i-1)*p_i*p_j` |
| 709 | `9271e8f1` | `Rule` | `Communication Lower Bounds` | `Hong-Kung / Irony-Toledo-Tiskin: moving words W >= Omega(n**3/sqrt(M)) between slow and fast memory of size M for classical matrix multiplication; 2.5D and CA algorithms attain it` |
| 710 | `5d175351` | `Rule` | `Parallel Matrix Multiplication` | `Cannon's algorithm and SUMMA on p processors with block distribution; communication O(n**2/sqrt(p)) words per processor` |
| 711 | `d3a0194c` | `Rule` | `Sparse Matrix Complexity` | `SpMV O(nnz); SpGEMM output-sensitive; Cholesky of 2D grid O(N**1.5); sparse LU depends on ordering; Strassen-type methods are not used for sparse` |
| 712 | `f447bfed` | `Rule` | `Tensor Core / Mixed Precision` | `low-precision (FP16/BF16) multiply with FP32 accumulate; error bound gamma_n with accumulation precision, stochastic rounding variants` |


### Part P13 — RANDOMIZED LINEAR ALGEBRA, STATISTICS, QUANTUM & MACHINE LEARNING MATRICES  (leaves 713..1006)


#### P13.C01 Randomized Numerical Linear Algebra  (leaves 713..729, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 713 | `9c9f1a97` | `Rule` | `Johnson-Lindenstrauss Lemma: for 0 < eps < 1 and n points in R**d there is a linear map f: R**d` | `R**k with k = O(eps**(-2)*log(n)) (k >= 4*ln(n)/(eps**2/2 - eps**3/3)) such that (1 - eps)*norm(x - y)**2 <= norm(f(x) - f(y))**2 <= (1 + eps)*norm(x - y)**2 for all pairs; random Gaussian/sign/sparse maps work w.h.p.` |
| 714 | `97e7ffc2` | `Rule` | `Subspace Embedding` | `S in R**(k x n) is an eps-subspace embedding for a d-dimensional subspace U if (1 - eps)*norm(x)**2 <= norm(S*x)**2 <= (1 + eps)*norm(x)**2 for all x in U; Gaussian S needs k = O(d/eps**2), SRHT k = O((d + log n)*log(d)/eps**2), CountSketch k = O(d**2/eps**2)` |
| 715 | `cffa86f0` | `Rule` | `Sketch-and-Solve Least Squares` | `x~ = argmin norm(S*(A*x - b)) satisfies norm(A*x~ - b) <= (1 + eps)*min norm(A*x - b) when S is a subspace embedding for [A, b] (Sarlos); sketch-and-precondition (Blendenpik, LSRN) achieves high accuracy` |
| 716 | `59b29701` | `Rule` | `Gaussian Sketch Singular Values` | `G in R**(k x d) with iid N(0, 1/k): singular values in [1 - sqrt(d/k) - t, 1 + sqrt(d/k) + t] with probability 1 - 2*exp(-k*t**2/2)` |
| 717 | `c0c956f4` | `Rule` | `Subsampled Randomized Hadamard Transform (SRHT)` | `S = sqrt(n/k)*P*H*D with random signs D, Walsh-Hadamard H, row sampling P; applying costs O(n*log(n)) per vector` |
| 718 | `665eaeba` | `Rule` | `CountSketch / Sparse Embedding` | `each column of S has a single nonzero +-1 in a random row; S*A costs O(nnz(A)) (Clarkson-Woodruff); OSNAP uses s nonzeros per column` |
| 719 | `fbe7a2a0` | `Rule` | `Randomized SVD (Halko-Martinsson-Tropp)` | `Omega Gaussian n x (k + p), Y = A*Omega, Q = orth(Y), B = Q^H*A, SVD of B; E*norm(A - Q*Q^H*A)_2 <= (1 + sqrt(k/(p - 1)))*sigma_(k+1) + (e*sqrt(k + p)/p)*sqrt(sum_(j>k) sigma_j**2); with q power iterations the error factor is raised to 1/(2*q + 1)` |
| 720 | `542b21ec` | `Rule` | `Randomized Range Finder Probability Bound` | `with oversampling p >= 4: norm(A - Q*Q^H*A)_2 <= (1 + 11*sqrt(k + p)*sqrt(min(m, n)))*sigma_(k+1) with probability at least 1 - 6*p**(-p)` |
| 721 | `b596caa1` | `Rule` | `Leverage Scores` | `l_i = norm(U_(i,:))_2**2 = A_(i,:)*(A^T*A)**(-1)*A_(i,:)^T (row leverage with U an orthonormal basis of C(A)); sum_i l_i = rank; sampling rows with probability proportional to l_i gives subspace embeddings with O(d*log(d)/eps**2) rows` |
| 722 | `6c473fc8` | `Rule` | `Ridge Leverage Scores` | `l_i(lambda) = (A*(A^T*A + lambda*I)**(-1)*A^T)_(ii); sum = effective dimension d_eff(lambda) = sum sigma_i**2/(sigma_i**2 + lambda); Nystrom sampling with O(d_eff*log(d_eff)) landmarks (Alaoui-Mahoney)` |
| 723 | `83470caa` | `Rule` | `Approximate Matrix Multiplication` | `sampling columns of A and rows of B with probabilities proportional to norm(a_i)*norm(b_i): E*norm(A*B - C*R)_F**2 <= norm(A)_F**2*norm(B)_F**2/s (Drineas-Kannan-Mahoney)` |
| 724 | `40b79776` | `Rule` | `Randomized Trace Estimators` | `Hutchinson (Rademacher or Gaussian z): E*z^T*A*z = tr(A), Var = 2*(norm(A)_F**2 - sum_i A_(ii)**2) for Rademacher symmetric A; Hutch++ O(1/eps) matvecs for relative eps error on PSD A` |
| 725 | `44213521` | `Rule` | `Column Subset Selection` | `pick k columns C with norm(A - C*C^+*A)_F <= sqrt(k + 1)*norm(A - A_k)_F (Deshpande-Rademacher, volume sampling); deterministic strong RRQR bound sqrt(1 + f**2*k*(n - k))` |
| 726 | `e7c3ac0a` | `Rule` | `Matrix Concentration (Bernstein)` | `independent random Hermitian X_k with E*X_k = 0, norm(X_k) <= L: P(lambda_max(sum X_k) >= t) <= d*exp(-t**2/2/(sigma**2 + L*t/3)), sigma**2 = norm(sum E*X_k**2); governs sampling methods` |
| 727 | `01cecb6e` | `Rule` | `Random Projections and Preserving Distances` | `Gaussian random maps preserve the norm of any fixed vector with failure probability about exp(-c*eps**2*k); Achlioptas sparse maps (entries sqrt(3)*(+1, 0, -1) with probabilities 1/6, 2/3, 1/6, scaled by 1/sqrt(k)) satisfy the JL lemma` |
| 728 | `bf7d3b65` | `Rule` | `Sketched Gram / Kernel Approximations` | `random Fourier features z(x) with E[z(x)^T*z(y)] = k(x - y) (Bochner, Rahimi-Recht); error O(1/sqrt(D)) uniformly with D features` |
| 729 | `56ee23d3` | `Rule` | `Streaming Low-Rank (Frequent Directions)` | `deterministic sketch B with l rows satisfies 0 <= A^T*A - B^T*B in the Loewner order and norm(A^T*A - B^T*B)_2 <= norm(A - A_k)_F**2/(l - k) for k < l (Liberty)` |


#### P13.C02 Statistics and Probability Matrices  (leaves 730..753, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 730 | `cecda8f1` | `Rule` | `Covariance Matrix` | `Sigma = E[(X - mu)*(X - mu)^T], symmetric PSD; Cov(A*X + b) = A*Sigma*A^T; sample covariance S = (1/(n - 1))*sum (x_i - xbar)*(x_i - xbar)^T = X_c^T*X_c/(n - 1)` |
| 731 | `46603b72` | `Rule` | `Correlation Matrix` | `R = D**(-1/2)*Sigma*D**(-1/2) with D = diag(Sigma); unit diagonal, PSD, entries in [-1, 1]` |
| 732 | `c7f7ed8d` | `Rule` | `Covariance Properties` | `Sigma PD iff no linear relation among components almost surely; Sigma_ij**2 <= Sigma_ii*Sigma_jj; Schur complement Sigma_(11) - Sigma_(12)*Sigma_(22)**(-1)*Sigma_(21) = conditional covariance` |
| 733 | `d3c900b3` | `Rule` | `Precision Matrix and Conditional Independence` | `for Gaussian X, (Sigma**(-1))_(ij) = 0 iff X_i and X_j are conditionally independent given the rest; partial correlation rho_(ij\|rest) = -Theta_(ij)/sqrt(Theta_(ii)*Theta_(jj)) with Theta = Sigma**(-1)` |
| 734 | `f216e863` | `Rule` | `Multivariate Gaussian Density` | `N(mu, Sigma) has density (2*pi)**(-n/2)*det(Sigma)**(-1/2)*exp(-(x - mu)^T*Sigma**(-1)*(x - mu)/2); affine closure: A*X + b ~ N(A*mu + b, A*Sigma*A^T)` |
| 735 | `ecc0c605` | `Rule` | `Gaussian Conditioning` | `partition (X_1, X_2): X_1 \| X_2 = x_2 ~ N(mu_1 + Sigma_12*Sigma_22**(-1)*(x_2 - mu_2), Sigma_11 - Sigma_12*Sigma_22**(-1)*Sigma_21)` |
| 736 | `c2a9d9a5` | `Rule` | `Mahalanobis Distance` | `d(x, y)**2 = (x - y)^T*Sigma**(-1)*(x - y); under N(mu, Sigma) d(X, mu)**2 ~ chi-squared with n degrees of freedom` |
| 737 | `c31d664d` | `Rule` | `Gaussian Entropy and KL Divergence` | `h(N(mu, Sigma)) = (1/2)*log((2*pi*e)**n*det(Sigma)); KL(N_0 \|\| N_1) = (1/2)*(tr(Sigma_1**(-1)*Sigma_0) + (mu_1 - mu_0)^T*Sigma_1**(-1)*(mu_1 - mu_0) - n + log(det(Sigma_1)/det(Sigma_0)))` |
| 738 | `ace9bcf0` | `Rule` | `Gaussian Wasserstein-2 Distance` | `W_2**2(N(m_1, S_1), N(m_2, S_2)) = norm(m_1 - m_2)**2 + tr(S_1 + S_2 - 2*(S_2**(1/2)*S_1*S_2**(1/2))**(1/2)) (Bures metric)` |
| 739 | `0051bfdd` | `Rule` | `Wishart Distribution` | `W = sum_(i=1..n) x_i*x_i^T with x_i ~ N(0, Sigma) iid has Wishart W_p(n, Sigma); E*W = n*Sigma; for n >= p density proportional to det(W)**((n - p - 1)/2)*exp(-tr(Sigma**(-1)*W)/2)` |
| 740 | `ce857ec9` | `Rule` | `Inverse Wishart` | `if W ~ W_p(n, Sigma) then W**(-1) has inverse-Wishart with E*W**(-1) = Sigma**(-1)/(n - p - 1) for n > p + 1; conjugate prior for Gaussian covariance` |
| 741 | `11095f7a` | `Rule` | `Wishart Properties` | `A*W*A^T ~ W_q(n, A*Sigma*A^T); tr(Sigma**(-1)*W) ~ chi-squared with n*p degrees of freedom; W_(11) block Wishart; Bartlett decomposition W = L*L^T with L_(ii)**2 ~ chi-squared(n - i + 1), L_(ij) ~ N(0, 1) (Sigma = I)` |
| 742 | `c35abd47` | `Rule` | `Marchenko-Pastur Pointer: eigenvalues of sample covariance with p/n` | `gamma have MP distribution on [(1 - sqrt(gamma))**2, (1 + sqrt(gamma))**2] (see eigen catalog)` |
| 743 | `ed7a4739` | `Rule` | `Sample Covariance Estimation` | `the (n - 1)-normalized S is unbiased for Sigma; shrinkage (Ledoit-Wolf) estimator (1 - rho)*S + rho*mu*I with data-driven rho reduces estimation error when p is comparable to n; graphical lasso minimizes -log det(Theta) + tr(S*Theta) + lambda*norm(Theta)_1` |
| 744 | `176915e8` | `Rule` | `Maximum Likelihood Gaussian` | `mu^ = xbar, Sigma^ = (1/n)*sum (x_i - xbar)*(x_i - xbar)^T; log-likelihood -n/2*(log det Sigma + tr(Sigma**(-1)*S_n)) + const; concave in Theta = Sigma**(-1)` |
| 745 | `83d432bb` | `Rule` | `Fisher Information Matrix` | `I(theta) = E[grad log p*grad log p^T] = -E[Hessian of log p]; PSD; Cramer-Rao bound Cov(theta^) >= I(theta)**(-1) for unbiased estimators; Gaussian N(mu(theta), Sigma): I_(ij) = d mu^T/d theta_i*Sigma**(-1)*d mu/d theta_j (+ covariance term)` |
| 746 | `4653ce41` | `Rule` | `Linear Regression Matrices` | `normal equations X^T*X*beta = X^T*y; beta^ = (X^T*X)**(-1)*X^T*y = X^+*y; hat matrix H = X*(X^T*X)**(-1)*X^T symmetric idempotent with tr(H) = p, leverages h_ii in [0, 1]; residual maker M = I - H; Cov(beta^) = sigma**2*(X^T*X)**(-1)` |
| 747 | `36616d3b` | `Rule` | `Gauss-Markov Theorem` | `among linear unbiased estimators of beta (noise covariance sigma**2*I) OLS has minimal covariance in the Loewner order; for general Sigma use GLS` |
| 748 | `5e6a783a` | `Rule` | `Ridge and PCA Regression` | `beta_ridge = (X^T*X + lambda*I)**(-1)*X^T*y = V*diag(s_i/(s_i**2 + lambda))*U^T*y; principal component regression truncates small singular values` |
| 749 | `e4d66908` | `Rule` | `Markov Chain Transition Matrix` | `row-stochastic P with P_(ij) = Pr(X_(t+1) = j \| X_t = i); n-step P**n; stationary pi^T*P = pi^T; fundamental matrix Z = (I - P + 1*pi^T)**(-1); mean first passage time m_ij = (Z_jj - Z_ij)/pi_j` |
| 750 | `a416554f` | `Rule` | `Gaussian Process Kernel Matrix` | `K_(ij) = k(x_i, x_j) PSD; posterior mean K_*^T*(K + sigma**2*I)**(-1)*y, covariance K_** - K_*^T*(K + sigma**2*I)**(-1)*K_*; cost O(n**3) via Cholesky, log marginal likelihood -(1/2)*y^T*(K + sigma**2*I)**(-1)*y - (1/2)*log det(K + sigma**2*I) - (n/2)*log(2*pi)` |
| 751 | `c633ffde` | `Rule` | `Common Kernels` | `RBF k = exp(-norm(x - y)**2/(2*l**2)); Matern-nu; linear x^T*y; polynomial (x^T*y + c)**d; Laplace exp(-norm(x - y)_1/l); each yields PSD Gram matrices (Bochner / Schoenberg characterization for stationary kernels)` |
| 752 | `49e0d8e1` | `Rule` | `Kernel PCA and MDS` | `eigen-decomposition of centered kernel matrix H*K*H with H = I - 11^T/n; classical MDS from B = -H*D*H/2 where D squared distances; coordinates from top eigenvectors scaled by sqrt(lambda)` |
| 753 | `d4df3cc9` | `Rule` | `Moment Matrices` | `M_(ij) = E[X**(i+j)] Hankel PSD; a sequence is a moment sequence iff Hankel matrices H_n >= 0 (Hamburger, Hausdorff variants)` |


#### P13.C03 Quantum Information Matrices  (leaves 754..769, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 754 | `c6571e87` | `Rule` | `Density Matrix Axioms` | `rho = rho^H, rho >= 0, tr(rho) = 1; pure iff tr(rho**2) = 1 iff rank 1; maximally mixed I/d with tr(rho**2) = 1/d` |
| 755 | `5576cf7e` | `Rule` | `Purity and Entropy` | `purity tr(rho**2) in [1/d, 1]; von Neumann entropy S(rho) = -tr(rho*log(rho)) = H(spectrum) in [0, log(d)]; Renyi entropies S_alpha = log(tr(rho**alpha))/(1 - alpha)` |
| 756 | `40eafd02` | `Rule` | `Partial Trace (Reduced States): tr_B(A kron B) = A*tr(B); (tr_B M)_(ij) = sum_k M_((i,k),(j,k)); adjoint of X` | `X kron I; reduced state rho_A = tr_B(rho_AB)` |
| 757 | `dd34a26e` | `Rule` | `Schmidt Decomposition` | `pure bipartite \|psi> = sum_i s_i*\|a_i>\|b_i> with s_i singular values of the coefficient matrix; reduced states have spectrum s_i**2; entanglement entropy = H(s_i**2)` |
| 758 | `05bda502` | `Rule` | `Quantum Channels` | `completely positive trace-preserving map Phi(rho) = sum_k K_k*rho*K_k^H with sum K_k^H*K_k = I (Kraus); Choi matrix J(Phi) = sum_(ij) \|i><j\| kron Phi(\|i><j\|) PSD iff completely positive` |
| 759 | `416ab268` | `Rule` | `Unitary Evolution` | `rho(t) = U*rho*U^H with U = exp(-i*H*t/hbar); Heisenberg picture A(t) = U^H*A*U; von Neumann equation i*hbar*d rho/dt = [H, rho]` |
| 760 | `cc4c5845` | `Rule` | `Lindblad Equation` | `d rho/dt = -i[H, rho] + sum_k (L_k*rho*L_k^H - (1/2)*{L_k^H*L_k, rho}); generator of completely positive semigroups` |
| 761 | `1fad49ea` | `Rule` | `Fidelity and Trace Distance` | `F(rho, sigma) = (tr sqrt(sqrt(rho)*sigma*sqrt(rho)))**2; trace distance (1/2)*norm(rho - sigma)_1; Fuchs-van de Graaf: 1 - sqrt(F) <= T <= sqrt(1 - F)` |
| 762 | `fab22d93` | `Rule` | `Quantum Relative Entropy` | `S(rho \|\| sigma) = tr(rho*(log rho - log sigma)) >= 0, = 0 iff equal (Klein); jointly convex; monotone under quantum channels` |
| 763 | `8b52d3b1` | `Rule` | `Positive Partial Transpose (Peres-Horodecki)` | `separable bipartite states have PPT rho^(T_B) >= 0; sufficient for 2x2 and 2x3 systems; negativity N = (norm(rho^(T_B))_1 - 1)/2` |
| 764 | `d0e7ed4c` | `Rule` | `Pauli Basis` | `any 2x2 Hermitian matrix A = (a_0*I + a . sigma); Pauli strings P in {I, X, Y, Z}**(tensor n) form an orthogonal basis of 2**n x 2**n matrices with tr(P*Q) = 2**n*delta_(PQ)` |
| 765 | `0041189a` | `Rule` | `Bloch Sphere` | `rho = (I + r . sigma)/2 with norm(r) <= 1; pure states on the sphere; eigenvalues (1 +- norm(r))/2` |
| 766 | `6232fd05` | `Rule` | `Unitary Designs and Haar Measure` | `Haar-random U in U(d) has E*U^(tensor t)*A*U^(dagger tensor t) given by Weingarten calculus; Haar moments E*abs(U_ij)**2 = 1/d; E*abs(tr U)**2 = 1` |
| 767 | `80252018` | `Rule` | `Stabilizer and Clifford Matrices` | `Clifford group normalizes the Pauli group; generated by H, S, CNOT; Clifford unitaries map Pauli strings to Pauli strings` |
| 768 | `c9db008a` | `Rule` | `Quantum Gates` | `Hadamard H = [1, 1; 1, -1]/sqrt(2), phase S = diag(1, i), T = diag(1, e**(i*pi/4)), CNOT = [1, 0, 0, 0; 0, 1, 0, 0; 0, 0, 0, 1; 0, 0, 1, 0]; all unitary; QFT_n = DFT matrix F_(2**n)` |
| 769 | `be2c2a72` | `Rule` | `Uncertainty and Commutators` | `for Hermitian A, B, Delta_A*Delta_B >= (1/2)*abs(<[A, B]>) (Robertson); Pauli matrices have [sigma_x, sigma_y] = 2*i*sigma_z` |


#### P13.C04 Machine Learning Matrices  (leaves 770..800, 31 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 770 | `914db3d7` | `Rule` | `Linear Layer and Jacobian` | `y = W*x + b has Jacobian dy/dx = W; for batch Y = X*W^T + 1*b^T gradients dL/dW = (dL/dY)^T*X, dL/dX = (dL/dY)*W, dL/db = 1^T*(dL/dY)` |
| 771 | `8502bd2e` | `Rule` | `Gram and Kernel Matrices` | `K = X*X^T (n x n, Gram) vs X^T*X (d x d, covariance-like) share nonzero eigenvalues; dual form of ridge regression uses K` |
| 772 | `9bae1380` | `Rule` | `Attention Matrix` | `A = softmax(Q*K^T/sqrt(d_k)) in R**(n x n), row-stochastic (rows sum to 1, entries > 0); output A*V; rank at most d_k; cost O(n**2*d) time and O(n**2) memory for full attention` |
| 773 | `a7d28cf0` | `Rule` | `Attention Rank and Low-Rank Structure` | `Q*K^T has rank <= d_k; softmax(Q*K^T) can have full rank; Linformer/Performer approximate A by low-rank or random-feature factorizations (kernel feature map phi(q)^T*phi(k)); linear attention costs O(n*d**2)` |
| 774 | `2c61a178` | `Rule` | `Low-Rank Adaptation (LoRA)` | `W = W_0 + (alpha/r)*B*A with B in R**(d_out x r), A in R**(r x d_in); trainable parameters r*(d_in + d_out) versus d_in*d_out; update has rank <= r; B initialized to zero, A random` |
| 775 | `779762ce` | `Rule` | `Weight Orthogonality` | `orthogonal W (W^T*W = I) preserves norms, all singular values 1, kappa = 1; orthogonal initialization/regularization norm(W^T*W - I)_F**2; Cayley, matrix exponential and Householder parametrizations keep W orthogonal` |
| 776 | `3e9df762` | `Rule` | `Spectral Norm and Lipschitz Bound: norm(W)_2 = sigma_max(W) = Lipschitz constant of x` | `W*x in l_2; for a feedforward network with 1-Lipschitz activations Lip <= prod_l norm(W_l)_2; spectral normalization W/sigma_1(W) by power iteration` |
| 777 | `4a632970` | `Rule` | `Singular Value Bounds for Convolutions` | `for a circular convolution layer the singular values are the magnitudes of the 2D DFT of the kernel (per channel pair, a small matrix per frequency); norm(conv)_2 = max over frequencies of the spectral norm of the frequency-wise channel matrix (Sedghi et al.)` |
| 778 | `3e06df39` | `Rule` | `Jacobian of Softmax` | `d softmax(z)/dz = diag(s) - s*s^T (symmetric PSD, rank n - 1, null vector 1); Hessian of log-sum-exp is diag(s) - s*s^T` |
| 779 | `07d49394` | `Rule` | `Hessian of Cross-Entropy Loss` | `for softmax logits z, d**2 L/dz**2 = diag(s) - s*s^T independent of the label; Gauss-Newton matrix G = J^T*(diag(s) - s*s^T)*J PSD` |
| 780 | `09fb178e` | `Rule` | `Gauss-Newton and Fisher Matrices` | `GGN G = E[J^T*H_L*J] is PSD; for softmax cross-entropy G equals the empirical-free Fisher F = E_(x, y~model)[grad log p*grad log p^T]; natural gradient step F**(-1)*g` |
| 781 | `41db307e` | `Rule` | `Kronecker-Factored Approximate Curvature (K-FAC)` | `for a linear layer with input a and backpropagated gradient g, F_layer = E[(a*a^T) kron (g*g^T)] ~ E[a*a^T] kron E[g*g^T] = A kron G; inverse (A kron G)**(-1) = A**(-1) kron G**(-1) costs O(d_in**3 + d_out**3) instead of O((d_in*d_out)**3)` |
| 782 | `31e462cf` | `Rule` | `Shampoo Preconditioner` | `for matrix gradient G_t accumulate L_t = L_(t-1) + G*G^T, R_t = R_(t-1) + G^T*G; update W <- W - eta*L_t**(-1/4)*G*R_t**(-1/4) (Kronecker-factored AdaGrad with exponents -1/(2*order) per factor); L**(-1/4) via matrix roots / Newton iterations` |
| 783 | `c5f07058` | `Rule` | `Muon and Orthogonalized Updates` | `update W <- W - eta*polar(G) (nearest orthogonal factor U*V^H of G = U*Sigma*V^H, approximated by Newton-Schulz iteration X_(k+1) = (3*X_k - X_k*X_k^T*X_k)/2 scaled by norm(G)_F)` |
| 784 | `b0019aed` | `Rule` | `Newton-Schulz Iteration` | `X_(k+1) = X_k*(3*I - X_k^T*X_k)/2 converges quadratically to the orthogonal polar factor when singular values of X_0 are in (0, sqrt(3)); matrix multiplication only, GPU-friendly` |
| 785 | `38fb5bf1` | `Rule` | `Adam/AdaGrad Preconditioners` | `diagonal preconditioner D = diag(sqrt(v) + eps) approximates diag(F)**(1/2); full-matrix AdaGrad uses (sum g*g^T)**(-1/2)` |
| 786 | `638d6869` | `Rule` | `Hessian Spectrum and Curvature` | `lambda_max(Hessian) (sharpness) controls the largest stable step size 2/lambda_max for gradient descent; bulk plus outlier structure of Hessian spectra; Hessian-vector products by double backprop in O(cost of gradient)` |
| 787 | `f9b55633` | `Rule` | `Hutchinson/Lanczos Hessian Spectrum` | `stochastic Lanczos quadrature estimates the spectral density of the Hessian with O(m) Hessian-vector products` |
| 788 | `edfb93d3` | `Rule` | `Neural Tangent Kernel Matrix` | `Theta_(ij) = <grad_theta f(x_i), grad_theta f(x_j)> = J*J^T (n x n PSD); gradient flow on squared loss residuals decays as exp(-Theta*t); infinite-width limits constant kernels` |
| 789 | `69f5d7ec` | `Rule` | `Jacobian Singular Values and Dynamical Isometry` | `end-to-end Jacobian J = prod_l D_l*W_l; trainability at depth requires singular values of J concentrated near 1 (orthogonal weights with suitable activation)` |
| 790 | `9ff89cb4` | `Rule` | `Batch Normalization and Whitening Matrices` | `whitening transform W = Sigma**(-1/2) (ZCA) or Cholesky/PCA variants; decorrelated batch norm uses Newton iteration for Sigma**(-1/2)` |
| 791 | `d226fc55` | `Rule` | `Embedding Matrices and PCA` | `embedding matrix E in R**(V x d); word2vec implicit factorization of shifted PMI matrix (Levy-Goldberg); SVD-based analysis of anisotropy` |
| 792 | `433b18cd` | `Rule` | `Matrix Factorization for Recommender Systems` | `R ~ U*V^T with U in R**(m x r), V in R**(n x r) on observed entries; ALS alternates ridge regressions; nuclear norm relaxation; implicit feedback weighted ALS` |
| 793 | `671fdda0` | `Rule` | `Graph Neural Network Matrices: normalized adjacency A~ = D~**(-1/2)*(A + I)*D~**(-1/2) (Kipf-Welling); layer H' = sigma(A~*H*W); spectral filters p(L) with Chebyshev polynomials T_k(L~); oversmoothing as powers A~**k` | `rank-one` |
| 794 | `1275dcd1` | `Rule` | `Convolution as Toeplitz / Circulant Matrix` | `1D convolution y = k * x equals multiplication by a Toeplitz matrix T(k) (banded), circulant for periodic padding; im2col turns convolutions into matrix products; FFT diagonalizes circulant convolution` |
| 795 | `7139cde3` | `Rule` | `State-Space Models and Structured Matrices` | `linear recurrence x_t = A*x_(t-1) + B*u_t unrolled as a Toeplitz/Krylov structure y = K*u with kernel K_k = C*A**k*B; diagonal-plus-low-rank (S4) and diagonal (S4D, Mamba) parametrizations; stability iff rho(A) < 1` |
| 796 | `74ff1011` | `Rule` | `Optimal Transport and Sinkhorn` | `Sinkhorn iteration scales exp(-C/eps) by diagonal matrices D_1*K*D_2 to a doubly stochastic coupling; converges linearly (Birkhoff contraction) for positive K` |
| 797 | `c0dd0ebd` | `Rule` | `Doubly Stochastic Attention and Sinkhorn Normalization` | `alternating row/column normalization of a positive matrix converges to the unique doubly stochastic matrix D_1*A*D_2 (Sinkhorn-Knopp)` |
| 798 | `e55d3d16` | `Rule` | `Stochastic Matrix in Mixture-of-Experts Routing` | `top-k gating matrix G in R**(tokens x experts) row-sparse with row sums 1; load balancing loss encourages column sums near uniform` |
| 799 | `88a40b6a` | `Rule` | `Matrix Calculus Pointers` | `gradients of tr, log det, inverse, quadratic forms and backpropagation rules are in derivatives.md; the algebraic facts here (vec/Kronecker, trace cyclicity, Woodbury) are what those rules use` |
| 800 | `da2787ef` | `Rule` | `==== FALLBACK AND APPROXIMATION METHODS` | `MATRIX ====` |


#### P13.C05 Matrix Fallback Selection and Diagnosis  (leaves 801..815, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 801 | `14b06ef4` | `Rule` | `Matrix Ladder Dense Square Solve: general A` | `LU with partial pivoting (2/3 n**3 flops, growth factor 2**(n-1) worst case but below 100 in practice), SPD -> Cholesky (1/3 n**3, no pivoting, fails exactly when A is not numerically PD), symmetric indefinite -> Bunch-Kaufman LDL**T (1/3 n**3, 1x1 and 2x2 pivots, growth bound 2.57**(n-1)) or Aasen tridiagonal, ill-conditioned or rank-deficient -> QR with column pivoting (4/3 n**3) then SVD (about 8 n**3 with vectors via bidiagonalization).` |
| 802 | `2ccc7170` | `Rule` | `Matrix Ladder Finite Field And Integer Matrices` | `exact elimination counts, Smith and Hermite forms, GF(2) bit-packed methods, CRT and p-adic lifting, and structured finite-field matrices are catalogued in the discrete linear algebra catalog (discrete-linear-algebra); this part covers real and complex floating-point fallbacks only.` |
| 803 | `df71989c` | `Rule` | `Matrix Ladder Sparse Systems: symmetric positive definite sparse` | `Cholesky with nested dissection (2D: O(n**1.5) flops, O(n log n) fill; 3D: O(n**2) flops, O(n**(4/3)) fill) up to about 10**7 unknowns; beyond that preconditioned CG with multigrid or incomplete factorization; nonsymmetric -> sparse LU with threshold partial pivoting (supernodal) or GMRES with ILU(k), ILUT.` |
| 804 | `19eebe89` | `Rule` | `Matrix Ladder Low Rank Structure` | `if numerical rank r is much smaller than min(m,n) (singular values decay geometrically or algebraically) use randomized range finding (O(m n r) flops), CUR or interpolative decomposition for interpretable factors, or H-matrix and HSS formats for off-diagonally low rank (kernel, integral equations): cost O(r**2 n) or O(n log n) for solves.` |
| 805 | `7c8b99aa` | `Rule` | `Matrix Ladder Structured Dense` | `Toeplitz, Hankel, Cauchy, Vandermonde and their combinations (displacement rank alpha) allow O(alpha**2 n) or O(alpha n log**2 n) solves (Gohberg-Semencul, Schur, GKO), far below O(n**3); exploit only when the displacement rank is verified small (numerically: SVD of the displacement of the matrix has fast decay).` |
| 806 | `66744f19` | `Rule` | `Matrix Ladder Function Of A Matrix: f(A) for small dense A` | `Schur-Parlett for general f, scaling and squaring with Pade for exp, inverse scaling and squaring for log, Newton or Denman-Beavers for sqrt, Newton-Schulz or QDWH for sign and polar; large sparse -> Krylov (Arnoldi, rational Krylov) for f(A) b, never forming f(A).` |
| 807 | `6bcebc5a` | `Rule` | `Matrix Ladder Trace Determinant Diagonal Of Function` | `when tr(f(A)) or log det(A) of a huge matrix is wanted use stochastic estimators (Hutchinson, Hutch++, stochastic Lanczos quadrature) with variance and cost bounds, and exact methods only if A is sparse enough for a Cholesky factor (log det = 2 sum log L_ii exactly).` |
| 808 | `07c8f3fa` | `Rule` | `Matrix Ladder Ill-Posed And Rank-Deficient` | `for least squares with cond(A) above 1e8 or noisy data use regularization (truncated SVD, Tikhonov, iterated Tikhonov, LSQR/LSMR with early stopping) with a parameter rule (L-curve, GCV, discrepancy principle), not plain normal equations (squaring condition number to 1e16 in double).` |
| 809 | `eacacccd` | `Rule` | `Matrix Ladder Failure Trigger Table: Cholesky breakdown (negative pivot)` | `add diagonal shift or switch to LDL**T; LU pivot below 1e-12 times max entry -> rook or complete pivoting or switch to QR; growth factor above 1e3 in the monitor -> iterative refinement with extra-precision residual; condition estimate above 1/eps -> report no correct digits and use a regularized or verified method.` |
| 810 | `d76f0d93` | `Rule` | `Matrix Condition Estimation Cost` | `the 1-norm condition number from the LU factors by the Hager-Higham estimator costs 4 to 5 solves (O(n**2)) and is within a factor 3 of true in practice (LAPACK xGECON, xPOCON); the exact norm of the inverse costs O(n**3), and the SVD-based 2-norm cond costs 8 n**3 flops, so never compute it exactly unless n is below 500.` |
| 811 | `65a7b3ac` | `Rule` | `Matrix Digit Budget Law` | `for a backward stable solver the normwise forward error is about cond(A)*eps, and the componentwise error is about cond_Skeel(A,x)*eps with cond_Skeel(A,x) = norm(abs(inv(A))*abs(A)*abs(x))/norm(x), which is invariant under row scaling and can be orders of magnitude smaller than cond(A) for badly row-scaled systems; equilibrate rows and columns before judging digits.` |
| 812 | `66388d52` | `Rule` | `Matrix Equilibration Before Solve` | `scale rows and columns to unit infinity norm (Ruiz iteration: 3 to 5 sweeps of dividing by the square roots of the row and column infinity norms) or by the Sinkhorn-like doubly stochastic scaling; reduces cond by up to a factor n over the optimum for rows (van der Sluis) and often rescues LU without pivoting; costs O(nnz) per sweep.` |
| 813 | `78add17f` | `Rule` | `Matrix Residual Test For Any Solver` | `accept x when norm(b - A x)_inf <= n*eps*(norm(A)_inf*norm(x)_inf + norm(b)_inf) (normwise backward error eta = norm(r)/(norm(A)*norm(x) + norm(b)) of order eps means the solution is the exact solution of a nearby problem), and report cond*eta as the forward bound; a larger eta than 10 n eps means a pivoting failure or an algorithmic bug.` |
| 814 | `0aebb42c` | `Rule` | `Matrix Ladder Verified Result Needed` | `when a mathematically guaranteed enclosure is required (proofs, safety) use interval linear solvers: an approximate inverse R and the Krawczyk or Rump verification norm(I - R A) < 1, giving componentwise enclosures at about 6 times the double precision cost; see the interval chapter of this part.` |
| 815 | `901a4151` | `Rule` | `Matrix Ladder Memory Bound Problems` | `if n**2 words exceed memory, use out-of-core tiled factorization, sparse or low-rank formats, or an iterative method needing matrix-vector products only; the I/O volume of out-of-core LU or matrix multiplication is at least of order n**3/sqrt(M) words for fast memory M (Hong-Kung bound) and tiling with block size sqrt(M/3) attains it.` |


#### P13.C06 Factorization Selection, Pivoting and Growth  (leaves 816..834, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 816 | `d8462a18` | `Rule` | `LU Partial Pivoting Growth Law` | `max entry growth rho_n of Gaussian elimination with partial pivoting is at most 2**(n-1) (attained by Wilkinson's matrix with -1 below the diagonal and 1 on the last column), but observed growth is about n**(2/3) on random matrices; the backward error bound is 4 n**3 rho_n u norm(A), so growth is the diagnostic to watch.` |
| 817 | `02b33e91` | `Rule` | `Rook And Complete Pivoting Growth` | `rook pivoting (search alternately in the column and the row for an entry maximal in both) has observed growth close to complete pivoting at a cost near partial pivoting (about 2 to 3 times the comparisons), while complete pivoting costs O(n**3) comparisons and has the Wilkinson bound about n**(0.25*ln(n) + 0.5); Wilkinson's conjecture growth <= n was disproved for n = 13 and above by Gould and Edelman, but observed growth stays below about 1.5 n.` |
| 818 | `c944afda` | `Rule` | `Threshold Partial Pivoting Sparse LU` | `choose a pivot among candidates with \|a_ik\| >= tau*max \|a_jk\| (tau = 0.1 typical) to preserve sparsity (Markowitz criterion minimize (r_i - 1)(c_k - 1)); growth bound is (1 + 1/tau)**(n-1), harmless in practice; static pivoting (MC64 max-weight matching permutation plus scaling, then no dynamic pivoting) permits parallel scheduling with iterative refinement to correct perturbed pivots.` |
| 819 | `6f2cfc1f` | `Rule` | `Static Pivoting With Iterative Refinement` | `perturb tiny pivots to sqrt(eps)*norm(A) during factorization (SuperLU_DIST, PARDISO) and repair by 1 to 3 refinement steps against the original matrix; gives the parallel scalability of no-pivoting LU while keeping the componentwise accuracy of partial pivoting in nearly all test cases (Li-Demmel).` |
| 820 | `3397675e` | `Rule` | `Tournament Pivoting Communication Avoiding LU` | `choose the b pivot rows of a panel by a reduction tree of local GEPP on blocks (CALU, Grigori-Demmel-Xiang), attaining the communication lower bound words Omega(n**3/(P sqrt(M))) up to polylog factors; growth bound 2**(n(H+1)-1) with tree height H but practically indistinguishable from GEPP.` |
| 821 | `0eba460a` | `Rule` | `Cholesky Failure And Diagonal Shift Rescue` | `when a pivot d_j is not above a tolerance restart with A + shift*I (shift from the most negative pivot seen, then doubled until success), or use the modified Cholesky of Schnabel-Eskow which bounds the modification norm(E) by a modest multiple of max(0, -lambda_min(A)) plus tolerance; the definiteness test by Cholesky costs 1/3 n**3 flops and is the cheapest certificate of positive definiteness.` |
| 822 | `d1562099` | `Rule` | `Pivoted Cholesky Low Rank Approximation` | `complete pivoting by the largest remaining diagonal gives A approx L_k L_k**T in O(n k**2) flops touching only the diagonal and k columns of A; the trace error is bounded by 4**k times (n - k) lambda_(k+1) in the worst case (Harbrecht-Peters-Schneider) and is near the optimum in practice, with stopping rule remaining trace below tolerance times tr(A).` |
| 823 | `23344c84` | `Rule` | `LDL Transpose Bunch-Kaufman Pivoting` | `choose 1x1 or 2x2 pivots with alpha = (1 + sqrt(17))/8 about 0.64, growth per elimination step at most 1 + 1/alpha = 2.57, giving backward stable factorization of symmetric indefinite matrices in n**3/3 flops; the rook variant (bounded L entries) is needed for the inertia determination in the sparse case and for stable use in constrained problems.` |
| 824 | `8f337f34` | `Rule` | `Aasen Tridiagonalization For Symmetric Indefinite` | `P A P**T = L T L**T with T tridiagonal and L unit lower triangular, bounded multipliers (\|L_ij\| <= 1), cost n**3/3 flops plus the tridiagonal LU solve with partial pivoting; block variants (Ballard-Becker-Demmel-Ipsen) give communication optimality; attractive when the multiplier bound matters.` |
| 825 | `2f079d17` | `Rule` | `QR Factorization Choice Householder Versus Givens Versus CholeskyQR` | `Householder (2 m n**2 - 2/3 n**3, unconditionally stable orthogonality eps), Givens (50 percent more flops, useful for sparse/banded and updating), Gram-Schmidt twice (CGS2 or MGS2, orthogonality eps with flop count 2 m n**2), CholeskyQR (m n**2 + n**3/3 flops, orthogonality loss eps cond(A)**2, so applicable only for cond below u**(-1/2) and used with two passes CholeskyQR2 up to cond about u**(-1/2) after a shifted first pass for larger cond).` |
| 826 | `09df8b56` | `Rule` | `Shifted CholeskyQR3` | `for cond(A) up to about 1/(u) first form R from the Gram matrix of A with shift s = 11 (m n + n(n+1)) u norm(A)_2**2, then two CholeskyQR iterations (Fukaya et al), a communication-optimal alternative to Householder TSQR at one reduction per pass, orthogonality eps for cond(A) below u**-1 under the shift assumption.` |
| 827 | `9ff570db` | `Rule` | `TSQR Tall Skinny QR` | `reduction tree of local Householder QR on row blocks, the R factors combined pairwise (Demmel-Grigori-Hoemmen-Langou); one tree of log P messages, communication optimal, unconditionally stable orthogonality eps; implicit Q applied by the tree, used in block Krylov, randomized methods and least squares with m >> n.` |
| 828 | `dfcbd392` | `Rule` | `QR With Column Pivoting And Rank Revealing` | `Businger-Golub pivoting gives R with \|r_kk\| decreasing, rank revealing by \|r_kk\| below tol*\|r_11\|, with the worst-case failure (Kahan matrix, where the gap sigma_n is far below \|r_nn\| by a factor 2**n) but works on practically all data; strong RRQR (Gu-Eisenstat) guarantees sigma_k(R11) >= sigma_k/sqrt(1 + f**2 k(n-k)) with f = 2 at cost a modest multiple.` |
| 829 | `f9e51759` | `Rule` | `Kahan Matrix Pivoted QR Failure Example` | `K = diag(1, s, s**2, up to s**(n-1)) times the unit upper triangular matrix with -c above the diagonal, s**2 + c**2 = 1, is left unchanged by column pivoting yet its smallest singular value can be exponentially smaller than \|r_nn\|; so pivoted QR is not rank revealing in the worst case and strong RRQR or the SVD must give rank certificates.` |
| 830 | `82182174` | `Rule` | `Randomized Pivoted QR And Sketched Pivot Selection` | `compute pivots from the sketch S A (S of size l x m, l = k + 10) instead of A (Duersch-Gu randomized QRCP), reducing the pivot search to O(m n l) flops and communication 3x lower; achieves practically the same revealed rank as classical column pivoting with high probability when oversampling is at least 10.` |
| 831 | `fdd3204e` | `Rule` | `Block Householder Compact WY And TSQR Updates` | `represent the product of b reflectors as I - V T V**T (compact WY, Schreiber-Van Loan) giving level-3 BLAS speed in the panel updates; panel width b = 32 to 256 chosen by cache; cost leading term is unchanged and 70 to 90 percent of peak flops is achievable for n above 2000.` |
| 832 | `06b72fde` | `Rule` | `Hessenberg And Tridiagonal Reductions Memory Bound Fix` | `two-stage reductions (to band then to tridiagonal) have 2 to 4 times speedup for symmetric problems at the price of more flops in back transformation; for solvers only needing LU of a Hessenberg shifted system the cost is O(n**2) per shift after the reduction (the basis of Hessenberg-shift solve methods for repeated shifted systems).` |
| 833 | `38458a1d` | `Rule` | `Updating LU Cholesky QR For Rank One Changes` | `Cholesky rank one update by Givens-like rotations in O(n**2) (Gill-Golub-Murray-Saunders), downdate by hyperbolic rotations (unstable as the downdated matrix approaches singularity: loses digits proportional to the cond); QR update in O(n**2) for rank one modification (Daniel-Gragg-Kaufman-Stewart); Sherman-Morrison-Woodbury solve for rank k update with error amplification cond(A) cond(I + V**T A**-1 U).` |
| 834 | `452cd158` | `Rule` | `Sherman-Morrison-Woodbury Stability Rule` | `(A + U C V**T)**-1 = A**-1 - A**-1 U (C**-1 + V**T A**-1 U)**-1 V**T A**-1 is unstable when A is ill-conditioned or when the capacitance matrix is much worse conditioned than A (typically then use the augmented system [A U; V**T -C**-1] solved with a stable solver); the cost is O(n**2 k) given A**-1 products or O(n k**2) for a structured A.` |


#### P13.C07 Iterative Refinement and Mixed Precision Solvers  (leaves 835..849, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 835 | `f7e8b5a8` | `Rule` | `Classical Iterative Refinement Law` | `solve A x = b by LU in working precision u, compute r = b - A x in precision u_r, solve for the correction with the same LU, update; converges when cond(A) u is below 1, limiting normwise accuracy to u_r-bounded cond(A) u_r + u, with fixed precision u_r = u giving only componentwise backward stability (Skeel) and u_r = u**2 giving full accuracy cond(A) u below 1 (Wilkinson, Moler).` |
| 836 | `6dfb9e1a` | `Rule` | `Three Precision Refinement GMRES-IR` | `factor in low precision u_f, solve the correction by GMRES preconditioned by the low-precision LU factors in precision u_g (u), residual in u_r; converges to double accuracy for cond(A) up to about 1/u_f * (small) rather than 1/u_f only for classical refinement (Carson-Higham), enabling half or single precision LU for double precision answers when cond(A) is below about 1e8 (single) or 1e3 to 1e4 (half).` |
| 837 | `825d8b16` | `Rule` | `Refinement Convergence Condition` | `classical LU-based refinement contracts the error by cond(A)*u_f per step, so for half precision (u_f = 5e-4) it needs cond(A) below about 2e3, while GMRES-IR with a double working precision converges whenever cond(A)**2 * u_f * u is below about 1, that is cond(A) up to about 1/sqrt(u_f * u) (about 1e6 to 1e8 for fp16 and fp32 factors), usually in two to five outer iterations.` |
| 838 | `4d38108d` | `Rule` | `Mixed Precision Cholesky Preconditioned CG` | `factor SPD A in single precision, precondition CG in double; converges in about 5 to 20 iterations for cond(A) below 1e6 and cost n**3/3 in single plus O(n**2) per iteration in double, giving about 2 times the speed of double Cholesky on CPUs and 8 to 16 times on tensor-core GPUs.` |
| 839 | `edc89662` | `Rule` | `Tensor Core Half Precision LU Accumulation` | `tensor-core multiplication of fp16 inputs accumulates in fp32, so each product has input rounding u_16 but the sum has only u_32 accumulation error; blocked LU with fp16 trailing updates reaches 4 to 10 times the fp64 speed, requires scaling the matrix so that entries stay below the fp16 maximum 65504 (scale to maximum entry about 1e3 or below), and is used only as the factorization stage of mixed precision refinement.` |
| 840 | `496fa7d8` | `Rule` | `Floating Point Error Law For Inner Products` | `recursive summation error bound (n - 1) u sum\|x_i y_i\| first order, pairwise summation log2(n) u, blocked summation (n/b + b) u, Kahan or Neumaier compensated summation 2u + O(n u**2); probabilistic bound for random rounding errors c sqrt(n) u (Higham-Mary, with probability 1 - delta for lambda sqrt(n) u with lambda about sqrt(2 ln(2/delta))).` |
| 841 | `1b4e9adf` | `Rule` | `Compensated Dot Product Dot2` | `error of Ogita-Rump-Oishi Dot2 is u \|x**T y\| + gamma_n**2 * sum \|x_i y_i\| with gamma_n = n u/(1 - n u), giving results as if computed in twice the working precision; cost about 25 flops per term using two-sum and two-product (or 11 with FMA), usable for the residual in refinement and for the accurate polynomial and determinant evaluations.` |
| 842 | `aedfe9db` | `Rule` | `Error Free Transformations TwoSum TwoProduct` | `s = a + b, e = exact error via 6 flops (Knuth) with s + e = a + b exactly, and p = a*b with e via Dekker splitting (17 flops) or one FMA (2 flops), exact in IEEE round-to-nearest barring overflow; basis of double-double and of the compensated algorithms for sum, dot, polynomial (Horner), and triangular solve.` |
| 843 | `ba89bf16` | `Rule` | `Accurate Triangular Solve Compensated` | `compensated back-substitution with error free transformations achieves the accuracy of working precision doubled for the solution with cost about 4 to 6 times the standard solve, forward error u + cond(T) u**2; useful for refinement residual and for the final steps of verification algorithms.` |
| 844 | `24d87e82` | `Rule` | `Higham Backward Error Bounds For LU Solve` | `computed x solves (A + dA) x = b with \|dA\| <= gamma_(3n) \|L_hat\| \|U_hat\| elementwise and the infinity norm bound norm(dA)_inf <= 3 n u rho_n norm(A)_inf approx; for triangular systems the backward error is componentwise and forward error is cond(T,x) u; LU is stable when rho_n is moderate.` |
| 845 | `dcbb05ea` | `Rule` | `Block Floating Point And Posit Alternatives` | `block floating point (shared exponent) stores a tile with 8-bit mantissas and a common exponent, error about 2**(-b) relative to the tile maximum, losing small entries; posit formats offer tapered precision (more bits near 1); neither is backward stable in general factorization without scaling and a high-precision accumulate, so use only inside iterative refinement loops.` |
| 846 | `b6c166c6` | `Rule` | `Stochastic Rounding For Low Precision Accumulation` | `rounding up or down with probability proportional to the distance gives unbiased errors, error growth O(sqrt(n) u) rather than O(n u) for long sums and prevents stagnation of small updates in fp16 accumulation (Connolly-Higham-Mary); needs hardware or cheap random bits, useful for training and long recurrences.` |
| 847 | `ee3f3f15` | `Rule` | `Precision Selection Table For Matrix Computations` | `sums and dot products compensated (Dot2) when n u cond above 0.1; LU, QR in single or half only inside refinement; eigenvalue solvers and SVD in double with refinement of vectors, extended precision (quad, double-double with 106 bits) for Hilbert-like and graded problems; arbitrary precision (MPFR) for verification and cond above 1e16.` |
| 848 | `ff347025` | `Rule` | `Double-Double And Quad Arithmetic Cost` | `double-double add costs about 20 flops and multiply about 25 (or 10 with FMA), so linear algebra costs 10 to 30 times double; used for refinement residuals and accurate Cholesky of ill-conditioned (cond up to 1e30) matrices with error about cond * 2**-104.` |
| 849 | `56519df3` | `Rule` | `Static Pivoting Plus Refinement Convergence Test` | `monitor the ratio of consecutive residuals; refinement is accepted when the residual falls by at least a factor 2 per step and the componentwise backward error omega = max_i \|r_i\|/(\|A\|\|x\| + \|b\|)_i is below eps after 3 steps; otherwise the matrix is flagged as too ill-conditioned for the factorization precision (LAPACK xGERFS behavior).` |


#### P13.C08 Fast Matrix Multiplication and Communication Avoiding Algorithms  (leaves 850..870, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 850 | `3f767dbb` | `Rule` | `Strassen Winograd Variant Constants` | `7 multiplications and 15 additions per 2x2 block level (Winograd form) against 18 for classical Strassen; each recursion level cuts the multiplication count by 7/8, and full recursion to 1x1 costs about 6 n**(log2 7) flops in the Winograd form against 2 n**3 classical; error bound of order (n/n0)**(log2 12) * (n0**2 + 5 n0) u norm(A) norm(B) (Higham), so Strassen is normwise but not componentwise stable.` |
| 851 | `acaf79f7` | `Rule` | `Strassen Cutoff Selection` | `recurse until the block size n0 where the 7 multiplications plus 15 additions of size n0/2 stop beating one dense GEMM of size n0 on the machine; typical n0 = 256 to 1024 for double precision CPU, 1 or 2 levels used in practice (multiplication savings 12.5 percent or 23.4 percent for one or two levels, before the cost of the additions), more than two levels rarely help because memory-bound additions dominate and the error grows.` |
| 852 | `0918ba55` | `Rule` | `Strassen Numerical Example Of Stability Loss` | `the max-norm error of Strassen on random 1024 x 1024 data with 3 levels of recursion is typically several times the classical GEMM error, and unbounded relative to componentwise error for matrices with widely varying entry magnitudes (scaling rows of A and columns of B by powers of 2 before the product repairs it: Demmel-Dumitriu-Holtz-Kleinberg).` |
| 853 | `07758331` | `Rule` | `Winograd Variant Memory Schedule` | `the product can be computed with two temporary n/2 by n/2 matrices in place of seven via the schedule of Boyer-Dumas-Pernet-Zhou, reducing temporary storage and memory traffic and permitting an in-place fused GEMM at the cutoff; used in FFLAS-FFPACK for floating and finite field matrices.` |
| 854 | `c32d9589` | `Rule` | `Laderman And Pan Small Base Case Algorithms` | `3x3 with 23 multiplications (Laderman 1976, exponent log3 23 = 2.854), 5x5 with 99 (Makarov), and the 4x4 with 49 (Strassen squared), 47 over GF(2) found by AlphaTensor (Fawzi et al 2022) and 48 over the complex numbers also by AlphaEvolve (2025); practical gain requires a very low overhead of the additions, so these matter for recursion cutoffs only on fixed-size small blocks.` |
| 855 | `34f6611e` | `Rule` | `Asymptotic Fast Matrix Multiplication Exponent Table` | `omega at most 3, Strassen 2.8074, Pan 2.795, Coppersmith-Winograd 2.376, Williams 2.3729, Le Gall 2.3728639, Alman-Williams 2.3728596 and later bounds near 2.371; the galactic algorithms have constants so huge that no crossover exists for any matrix that fits in memory, so they are never a fallback; the practical fallback for large dense products is blocked classical GEMM with Strassen for one or two levels.` |
| 856 | `152cdee9` | `Rule` | `Blocked GEMM Peak Performance Model` | `with register block m_r x n_r and cache blocks m_c, k_c, n_c (BLIS/Goto design) the packing cost O(n**2) is amortized, throughput reaches 85 to 95 percent of peak for n above a few hundred; choose m_c k_c to fit half of L2, k_c n_r in L1, and k_c n_c in L3; the arithmetic intensity 2 m_c n_c/(m_c + n_c) must exceed the machine balance.` |
| 857 | `1f57c782` | `Rule` | `Communication Lower Bound Dense Product` | `any classical algorithm moves Omega(n**3/(P sqrt(M))) words per processor for P processors with memory M (Hong-Kung, Irony-Toledo-Tiskin), attained by 2.5D algorithms using c copies of the data with c up to P**(1/3) (Solomonik-Demmel), cutting the communicated volume by sqrt(c) at the memory cost c times; 3D layout needs memory n**2/P**(2/3) per processor.` |
| 858 | `1fcbe909` | `Rule` | `Strassen Communication Lower Bound` | `fast algorithms move Omega(n**omega0/(P M**(omega0/2 - 1))) words with omega0 = log2 7 (Ballard-Demmel-Holtz-Schwartz) and CAPS (communication-optimal parallel Strassen) attains it by a breadth-first and depth-first schedule chosen from the available memory; 1.1 to 1.5 times the speedup of the classical 2.5D at n = 10**5 on 10**4 cores.` |
| 859 | `2ed6ecee` | `Rule` | `SUMMA Distributed Product` | `block row and column broadcasts on a 2D grid, communication volume 2 n**2/sqrt(P) words per processor and latency about sqrt(P) log P messages per step with blocking factor b, scalability limited by the broadcast time for P above 10**4; use look-ahead and the 2.5D replicate-reduce combination for latency-bound sizes.` |
| 860 | `b32d1be4` | `Rule` | `Matrix Chain Multiplication Order Optimization` | `the multiplication order of A_1 through A_k with dimensions p_0 to p_k is chosen by dynamic programming in O(k**3) (or the Hu-Shing O(k log k) algorithm), minimizing flops sum p_(i-1) p_j p_k; the ratio of worst to best order is unbounded (a thin vector at the end gives a factor n), so apply it before any structured product.` |
| 861 | `a2f06cfb` | `Rule` | `Sparse Matrix Product Cost And Compression` | `C = A B with sparse factors costs the number of nontrivial scalar multiplications (flops = sum_k nnz(A(:,k)) nnz(B(k,:))), not the nnz of the result; use Gustavson row-wise with a hash or sorted accumulator, the compression ratio flops/nnz(C) decides between the hash and dense accumulator, and symbolic prediction of nnz(C) by the sampling estimator (Cohen: O(nnz) and 1 percent error).` |
| 862 | `f91f46bc` | `Rule` | `Rectangular Fast Multiplication And Skinny Products` | `n x n times n x m with m small is cheaper than square because omega(1, 1, alpha) is smaller (alpha = 0.3 gives exponent 2); in practice use blocked GEMM at the full speed because the Strassen gain requires large dimensions in all three; the product A**T A (Gram matrix) costs n**2 m flops in SYRK, half of GEMM by symmetry.` |
| 863 | `099fe1ce` | `Rule` | `Mixed Precision Block FMA Product` | `exact multiplication of low precision fragments with higher precision accumulation (fp16 times fp16 into fp32, int8 into int32), Ozaki scheme: split each double into slices of 8 to 10 bits so that the products are exact in int32 or fp32 accumulate, then recombine, to emulate fp64 GEMM on int8 tensor cores with 7 to 9 slices giving fp64 accuracy (Ozaki-Ogita-Oishi-Rump 2012; Ootomo-Ozaki-Yokota 2024).` |
| 864 | `e826da98` | `Rule` | `Complex Matrix Product Three Multiplication Trick` | `(A + iB)(C + iD) with 3 real products (A C, B D, (A + B)(C + D)) and 5 additions instead of 4 products and 2 additions (Gauss/4M method); saves 25 percent flops with a weaker error bound for the imaginary part (normwise stable but not componentwise: the error is relative to the larger of the real and imaginary norms; Higham), the default of BLAS 3M-type implementations.` |
| 865 | `9aa7efb2` | `Rule` | `Skew And Symmetric Special Products SYRK SYR2K` | `C = A A**T needs only n(n+1)/2 outputs, saving half the flops of GEMM; the recursion in blocks keeps the product in GEMM; triangular times full (TRMM) costs n**3 flops and the triangular inverse n**3/3.` |
| 866 | `26ac03fc` | `Rule` | `Batched Small Matrix Product Interleaved Layout` | `for 10**4 to 10**6 matrices of size 4 to 32 the batched interleaved layout (elements of equal index contiguous across the batch) vectorizes across the batch at about 50 to 90 percent of peak flops compared to 5 to 20 percent for calls of single GEMM; the break-even size is about n = 64 where single GEMM is already efficient.` |
| 867 | `27546ac2` | `Rule` | `Matrix Powers Kernel Communication Avoiding` | `computing [x, A x, A**2 x, up to A**s x] by exchanging a distance-s ghost region once (instead of s halo exchanges) at the cost of redundant computation; stable basis (Newton, Chebyshev) required for s above about 5; speedups of 2 to 5 for memory-bound sparse problems (Demmel-Hoemmen-Mohiyuddin-Yelick).` |
| 868 | `a88aeee0` | `Rule` | `Hierarchical Matrix Product H Arithmetic` | `product of H matrices with leaf size nmin and rank k costs O(k**2 n log**2 n) with recompression by truncated SVD (tolerance eps) per block; the arithmetic is approximate with error accumulating by a factor of the block tree depth; complexity O(n log n) for H2 matrices with nested bases (Hackbusch, Borm).` |
| 869 | `37ceaa88` | `Rule` | `Multiplication Via FFT For Circulant And Toeplitz Operators` | `T x for a Toeplitz matrix by embedding into a 2n circulant and three FFTs of length 2n, O(n log n), error about u log n times norm(T) times norm(x); the speedup over the direct O(n**2) product begins near n = 64 to 128 and error grows slowly (log n).` |
| 870 | `cad89532` | `Rule` | `Error Free Matrix Product Fallback Via Integer Slicing` | `to get a correctly rounded or reproducible matrix product use the splitting of Ozaki or the exact accumulation in a long accumulator (superaccumulator, Kulisch), at a cost of 5 to 20 times the standard GEMM, producing bit reproducible results independent of the summation order (ReproBLAS, Demmel-Nguyen).` |


#### P13.C09 Randomized Low-Rank, CUR, Interpolative and Sketch-and-Solve Methods  (leaves 871..890, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 871 | `6304b2a5` | `Rule` | `Interpolative Decomposition Column Skeleton` | `A approx A(:,J) X with J the index set of k selected columns and X containing an identity block with entries bounded by 2 (strong RRQR) or by sqrt(4**k) in the pivoted QR worst case; error norm(A - A(:,J) X)_2 <= sqrt(1 + 4 k (n - k)) sigma_(k+1) for strong rank revealing selection (Gu-Eisenstat, Cheng-Gimbutas-Martinsson-Rokhlin), cost O(m n k) with randomized sketching.` |
| 872 | `c8b9c4ff` | `Rule` | `Randomized ID Via Sketch Pivoting` | `compute Y = S A with S of size (k + p) x m (SRFT or Gaussian), select the k pivots by pivoted QR of Y (not of A) and form X by solving a small system; the cost O(m n log k) with an SRFT, with the selected columns having a bound of about 1 + sqrt(k) factor times the QR-optimum with high probability (Woolfe-Liberty-Rokhlin-Tygert).` |
| 873 | `2e823e0e` | `Rule` | `Two Sided ID And Skeleton Approximation` | `A approx A(:,J) U**-1 A(I,:) where U = A(I,J) (pseudo-skeleton approximation), error at most (1 + sqrt(k) (sqrt(m) + sqrt(n))) sigma_(k+1) when the intersection submatrix has maximal volume (Goreinov-Tyrtyshnikov-Zamarashkin); practical algorithms use maxvol (swap rows until the volume stops growing by factor 1.01) with cost O(m k**2) per sweep and 2 to 5 sweeps.` |
| 874 | `316d4fda` | `Rule` | `CUR Decomposition Leverage Score Sampling` | `choose c = O(k log k/eps**2) columns with probability proportional to the rank-k leverage scores and r rows likewise; norm(A - C U R)_F <= (1 + eps) norm(A - A_k)_F (Drineas-Mahoney-Muthukrishnan; Boutsidis-Woodruff for optimal rank-k CUR with c = r = O(k/eps)); U = C**+ A R**+ costs O(m n min(c,r)) and is better conditioned than C**-1 A(I,J) R**-1.` |
| 875 | `bf99fb4c` | `Rule` | `CUR Deterministic Selection DEIM` | `given the first k left singular vectors U_k select rows by the discrete empirical interpolation method (greedy residual maximization, one row per column of U_k) with error norm(A - Q (P**T Q)**-1 P**T A) <= norm((P**T U_k)**-1)_2 * sigma_(k+1) where P is the selection matrix and norm((P**T U_k)**-1) <= (1 + sqrt(2 n))**(k-1)/sqrt(n) (Sorensen-Embree), usually below 10 in practice; used in POD for nonlinear reduced models.` |
| 876 | `f6778f5a` | `Rule` | `Sketch And Solve Least Squares` | `x_s = argmin norm(S (A x - b)) with S a subspace embedding of the span of [A, b]; residual within (1 + eps) of optimal with embedding dimension s = O(d/eps) for a sparse embedding or s = O(d log d/eps) for SRHT (Sarlos, Clarkson-Woodruff, Drineas-Mahoney-Muthukrishnan), time O(nnz(A)) + poly(d/eps), but solution error large when A is ill-conditioned (forward error bounded by sqrt(eps) cond(A) times residual-related terms).` |
| 877 | `1973b90f` | `Rule` | `Blendenpik And LSRN Preconditioned Least Squares` | `sketch SA, QR SA = Q R, then solve min norm(A R**-1 y - b) by LSQR/CG which converges in O(log(1/tol)) iterations because cond(A R**-1) is at most (1 + eps)/(1 - eps) (about 2 for a sketch of 2d to 4d rows); error to full machine precision, total cost O(n d log n) + O(d**3) + iterations O(n d); LSRN uses Gaussian sketches with parallel scalability and handles rank deficiency.` |
| 878 | `60949f39` | `Rule` | `Sketch Embedding Dimension Rules` | `Gaussian s = d + O(log(1/delta)/eps**2) rows give a (1 +- eps) subspace embedding, with in practice s = 2d to 4d sufficient for preconditioning (cond bound (sqrt(s) + sqrt(d))/(sqrt(s) - sqrt(d)) = 3 for s = 4 d: measured by the extreme singular values of S Q); SRHT s = O(d log d); CountSketch s = O(d**2/eps**2) (or OSNAP O(d polylog) with O(log d) nonzeros per column).` |
| 879 | `ea42b87e` | `Rule` | `Sparse Embedding OSNAP Sketch Cost` | `S with s nonzeros per column (s = 1 for CountSketch to s = O(log d/eps)) applied in O(s nnz(A)) time; the sparsity s=1 version needs more rows s = O(d**2) but is fastest in streaming settings; implement by scatter-add and one pass over A.` |
| 880 | `bf64e37c` | `Rule` | `Randomized Gram Matrix Eigen Via Sketched Cholesky QR` | `orthonormalize the tall A by the sketch (SA = Q R, then A R**-1 is nearly orthonormal with cond below 2) then one CholeskyQR pass; stable for cond(A) up to u**-1, with 1 or 2 passes over A (Balabanov-Grigori), reducing orthogonalization communication in Krylov methods.` |
| 881 | `3befa8d6` | `Rule` | `Randomized Gram-Schmidt For Krylov Bases` | `sketched orthogonalization (orthogonal in the sketch inner product) costs O(s n) instead of O(n k) per vector and keeps cond(basis) under a constant, enabling large basis restarts for GMRES and Arnoldi at 2 to 4 times cheaper orthogonalization (Balabanov-Grigori, Nakatsukasa-Tropp sGMRES with randomized sketched least squares).` |
| 882 | `ce1214b5` | `Rule` | `Randomized Rank Estimation` | `estimate numerical rank r by the sketch singular values (the first r values of Y = A Omega and the ratio tests) with oversampling 10 and the drop test sigma_(r+1)/sigma_1 < 1e-8; or by the trace of the numerically computed projector with Hutchinson (tr of low-degree rational filter); never by pivoted QR alone for adversarial matrices (Kahan).` |
| 883 | `48b24f5f` | `Rule` | `Adaptive Randomized Range Finder` | `grow the basis in blocks of 10 until norm((I - Q Q**T) A omega_i) <= tol/(10 sqrt(2/pi)) holds for r = 10 consecutive random vectors omega_i, which certifies norm(A - Q Q**T A) <= tol with probability at least 1 - 10**-r (Halko et al Algorithm 4.2), cost the same as the fixed-rank finder plus the certificate.` |
| 884 | `40de2a25` | `Rule` | `Randomized Low Rank Via Block Krylov And Gap Independence` | `the Musco-Musco block Krylov with q iterations gives norm(A - Q Q**T A)_2 <= (1 + eps) sigma_(k+1) with q = O(log n/sqrt(eps)) independent of the singular value gaps, while simple subspace iteration needs q = O(log n/eps); cost proportional to q block products; Lanczos-like basis (orthonormalize block by block) mandatory for stability.` |
| 885 | `c345b9a0` | `Rule` | `Streaming SVD And Incremental Updating Brand` | `the thin SVD of [A b] from that of A in O(m k**2) flops per column by projecting b on the left space and reorthogonalizing the residual; with the truncation to rank k the error accumulates additively and the algorithm is not backward stable for long streams (loss of orthogonality needs periodic re-orthogonalization every 50 to 200 updates).` |
| 886 | `001826dc` | `Rule` | `Tensor Sketch For Kronecker Structured Matrices` | `for A = A_1 (x) A_2 the Kronecker-structured sketch S = S_1 (x) S_2 applies in O(nnz(A_1) + nnz(A_2)) time and is a subspace embedding with s = O(d**2/eps**2)-like dimension (Ahle et al), much cheaper than forming A explicitly (size n1 n2); TensorSketch of Pagh for polynomial kernels costs O(d + s log s) per vector.` |
| 887 | `2fac7a88` | `Rule` | `Nystrom Method For Kernel Matrices Low Rank` | `choose c landmark points by k-means centers, leverage-score sampling, or farthest-point; the approximate kernel K approx C W**+ C**T has error trace norm tr(K - K_hat) <= (1 + eps) tr(K - K_k) with c = O(k/eps) landmarks under ridge leverage sampling; error for uniform sampling O(n/c) times the max coherence, so uniform fails for clustered data.` |
| 888 | `f4e12b1e` | `Rule` | `Random Fourier Features For Shift Invariant Kernels` | `z(x) = sqrt(2/D) cos(W**T x + b) with W from the spectral measure, E z(x)**T z(y) = k(x - y), approximation error uniformly below eps with D = O(d/eps**2 log(1/eps)) features (Rahimi-Recht), cost O(n D) memory in place of O(n**2); error is additive not relative, so tiny kernel values are poorly captured; orthogonal random features reduce variance by 30 to 50 percent.` |
| 889 | `396d905c` | `Rule` | `Column Row Sampling Of Matrix Products` | `approximate A B by sampling indices with probabilities proportional to norm(A(:,k)) norm(B(k,:)): E norm(A B - C R)_F**2 <= norm(A)_F**2 norm(B)_F**2/s, so relative Frobenius accuracy eps needs s = O(1/eps**2) samples independent of dimensions only when the product has large norm relative to the factors (no cancellation), otherwise the error is huge.` |
| 890 | `cb93a024` | `Rule` | `Johnson-Lindenstrauss Dimension Table` | `for n points and distortion eps, s >= 4 ln(n)/(eps**2/2 - eps**3/3) rows suffice (Dasgupta-Gupta); computed: n = 10**6, eps = 0.1 gives s = 11842, n = 10**6, eps = 0.25 gives s = 2122; the bound is independent of the ambient dimension, and fast JL (Ailon-Chazelle) applies H D followed by a sparse projection in O(d log d + s**3).` |


#### P13.C10 Structured Matrices Displacement and Hierarchical Formats  (leaves 891..913, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 891 | `c4e9fbb1` | `Rule` | `Displacement Rank Definition` | `for the Sylvester operator L_(F,G)(A) = F A - A G the displacement rank alpha = rank L(A); Toeplitz with (Z, Z) has alpha at most 2, Hankel 2, Cauchy-like (diag(x), diag(y)) 1, Vandermonde-like 1, and products or inverses keep alpha (the inverse of a displacement rank alpha matrix has displacement rank alpha for the transposed operator); the generator pair (G, B) with A of size n stores 2 alpha n numbers.` |
| 892 | `78ce87fd` | `Rule` | `Gohberg-Semencul Toeplitz Inverse Formula` | `T**-1 = (1/x_1)(L(x) U(y) - L(Z y) U(Z x)) with x the solution of T x = e_1 and y the reversed e_n solution, L, U Toeplitz lower and upper triangular; applies T**-1 to a vector in O(n log n) after one solve, and the inverse is stored in 2n numbers; breaks down if x_1 = 0 (singular leading principal minors: need the look-ahead or the symmetrized version).` |
| 893 | `d02ded84` | `Rule` | `Levinson-Durbin Toeplitz Solve` | `O(n**2) flops with 2 n**2 multiplications for symmetric positive definite T, backward stable for positive definite (Cybenko) but only weakly stable in general for indefinite T (error bound grows like cond(T)**2 when leading minors are small); use the Bareiss or the Schur-based GKO with pivoting if indefinite.` |
| 894 | `fb5ef2d1` | `Rule` | `Superfast Toeplitz Solvers` | `the Bitmead-Anderson and Ammar-Gragg divide and conquer solves in O(n log**2 n) via displacement and fast polynomial arithmetic, numerically weakly stable only (cond(T) squared effect), practical crossover from the Levinson at n of order 256 to 1024; for sloppiness-tolerant problems use the preconditioned CG with circulant preconditioner (Strang or T. Chan optimal) converging in O(1) iterations for positive symbol (Chan-Strang).` |
| 895 | `eb3952d6` | `Rule` | `Circulant Preconditioners For Toeplitz CG` | `Strang's preconditioner copies the central diagonals of T; T. Chan's optimal circulant minimizes norm(C - T)_F over circulants; the preconditioned matrix has eigenvalues clustered at one except for O(1) outliers when the symbol f is positive in the Wiener class, so the PCG iteration count is independent of n; cost O(n log n) per iteration; fails for symbols with zeros (ill-conditioned: use band preconditioners or multilevel-multigrid).` |
| 896 | `adc2f110` | `Rule` | `GKO Gaussian Elimination With Pivoting For Cauchy-Like` | `convert Toeplitz-like or Vandermonde-like systems by FFT into Cauchy-like form (displacement with diagonal operators), then Gaussian elimination with partial pivoting on the generators in O(alpha n**2) flops, preserving backward stability (Gohberg-Kailath-Olshevsky) and allowing pivoting, which Levinson lacks; practical default for general Toeplitz solves up to n = 10**4.` |
| 897 | `8e0182d4` | `Rule` | `Cauchy Matrix Fast Solve And Accuracy` | `for C_ij = 1/(x_i - y_j) with ordered nodes the solution via GKO costs O(n**2) and, for totally positive structure (x ordered then y ordered appropriately), accurate to high relative accuracy by the structure-exploiting algorithms (Demmel, Koev): relative accuracy independent of cond in the sense of componentwise perturbation of the nodes, exceeding the guarantee of backward stable GE.` |
| 898 | `cb2f9111` | `Rule` | `Vandermonde Fast Solve Bjorck-Pereyra` | `O(n**2) flops, solves V**T a = f (polynomial interpolation) with high componentwise accuracy when the nodes are monotone and the right side has alternating signs (totally positive case, Higham: relative error of order n u, independent of the condition number); for nodes on the unit circle use the FFT, and for general nodes prefer orthogonal polynomial or Chebyshev bases rather than monomials.` |
| 899 | `45cf9023` | `Rule` | `Vandermonde Conditioning Law` | `for real nodes cond_2 of the Vandermonde matrix grows exponentially with the degree (Gautschi-Inglese: at least of order 2**(n/2) for any real nodes, about (1 + sqrt(2))**n for Chebyshev nodes on [-1,1]), while for the roots of unity V is the unitary-up-to-scaling DFT matrix with cond = 1; so monomial bases are a failure case beyond degree 20 and the Chebyshev or barycentric Lagrange form is the stable fallback.` |
| 900 | `02522dff` | `Rule` | `Hankel Matrix Rank And Prony Estimation Fallback` | `the rank of the Hankel matrix of samples h_k = sum_(j=1 to r) c_j z_j**k equals r for r nodes, so the SVD of the Hankel matrix (size at least (r+1) x (r+1)) with the gap rule finds r; the nodes are the generalized eigenvalues of the shifted Hankel pencil; conditioning grows with the closeness of z_j (separation of order 1/N on the circle with N samples is the resolution threshold; Moitra).` |
| 901 | `8dc15830` | `Rule` | `Block Toeplitz And Multilevel Toeplitz Solves` | `block Toeplitz with Toeplitz blocks (2D convolution operators) solved by 2D FFT preconditioners or multigrid with the symbol (Serra-Capizzano); displacement rank growing with the block size (alpha = 2 m for m x m blocks), so for large blocks use the fast matrix-vector product and PCG rather than direct methods.` |
| 902 | `dfb8c872` | `Rule` | `Semiseparable And Quasiseparable Matrices Solve` | `matrices with rank-k off-diagonal blocks (A_ij = u_i**T v_j for i > j) are solved by the O(k**2 n) recursive elimination with a representation by generators (Chandrasekaran-Gu), stable when the generator is in a balanced form, and the inverse of a tridiagonal matrix is semiseparable of order 1.` |
| 903 | `83cfbdde` | `Rule` | `H Matrix Format And Arithmetic` | `partition by the admissibility condition min(diam(tau), diam(sigma)) <= eta * dist(tau, sigma) with eta = 1, store admissible blocks as rank-k factors U V**T (storage O(k n log n)), the matrix-vector product costs O(k n log n), LU in H arithmetic O(k**2 n log**2 n); approximation error for asymptotically smooth kernels decays like exp(-c k**(1/(d+1))) in rank k for d dimensions (Hackbusch, Bebendorf).` |
| 904 | `518d5a49` | `Rule` | `H2 Matrix Nested Bases` | `nested cluster bases (the basis of a cluster expressible by the bases of its children via transfer matrices) reduce the cost to O(k n) in storage and matrix-vector product (like the fast multipole method), with a larger constant than H; construction by interpolation or by SVD compression (Borm, Hackbusch-Khoromskij-Sauter), practical for kernel matrices with n above 10**5.` |
| 905 | `e2491d7f` | `Rule` | `HSS Matrices Hierarchically Semiseparable Solve` | `with a binary tree of the index set, diagonal leaf blocks dense and off-diagonal blocks low rank sharing nested bases, the ULV or the Cholesky-like factorization costs O(r**2 n) and the solution O(r n) (Chandrasekaran-Gu-Pals-Xia); applicable when the off-diagonal ranks r are small (1D structure, or the elimination fronts of 2D sparse matrices, giving the HSS sparse multifrontal with O(n r**2 log n)).` |
| 906 | `9dcddba8` | `Rule` | `HODLR Hierarchical Off-Diagonal Low Rank Cholesky` | `the factorization of a matrix whose off-diagonal blocks have rank r is O(r**2 n log**2 n) and determinant and inverse follow in the same cost (Ambikasaran-Darve), log det computed exactly from the factors; works for 1D problems with a covariance kernel (Gaussian processes) and not for 2D or 3D (ranks grow like n**(1/2) or n**(2/3)).` |
| 907 | `016d2cf3` | `Rule` | `Randomized Peeling Construction Of HSS Or H Matrices` | `build the hierarchical representation from products with random vectors only (O(r log n) products with the matrix and its transpose, Lin-Lu-Ying, Martinsson), useful when the matrix is available only as a black box operator (e.g. a Schur complement or the Green function of an operator).` |
| 908 | `52ac27e2` | `Rule` | `Fast Multipole Method Matrix-Vector` | `evaluates sum_j K(x_i, y_j) q_j in O(N) (rather than O(N**2)) with accuracy eps from the multipole expansion order p about log(1/eps)/log(1/theta) (p = 10 to 20 for 1e-6 to 1e-12 in 3D with p**2 coefficients, theta = 1/2 separation); error constant grows with the kernel's singularity; fails for oscillatory (Helmholtz) kernels at high frequency without the diagonalized translation operators (O(N log N) with directional FMM).` |
| 909 | `f8365f0b` | `Rule` | `Nested Dissection Ordering And Fill` | `separators of size O(sqrt(n)) in 2D (planar graphs, Lipton-Tarjan) give O(n log n) fill and O(n**1.5) flops for the LDL**T factorization, 3D separators O(n**(2/3)) give O(n**(4/3)) fill and O(n**2) flops; minimum-degree orderings are 2 to 5 times worse in fill for large meshes but faster to compute (approximate minimum degree, AMD) and used when the graph has no geometric structure.` |
| 910 | `d02a0505` | `Rule` | `Sparse Multifrontal And Supernodal Factorization` | `assemble frontal matrices along the elimination tree and eliminate with dense level-3 kernels (50 to 90 percent of peak), cost the flops of the symbolic factorization; supernodal merges columns with identical structure; rank-structured fronts (block low-rank, BLR) compress 2D/3D fronts with tolerance 1e-6 to 1e-8 and cut flops by 2 to 5 times with the residual-controlled by iterative refinement or Krylov.` |
| 911 | `309f5591` | `Rule` | `Block Low Rank Factorization BLR` | `partition into b x b tiles each stored full or low rank to tolerance tau, with LU on tiles in the right-looking order and compress-update-recompress; the flop count of the sparse multifrontal BLR factorization drops to about O(n**(5/3)) for 3D problems against O(n**2) full-rank; backward error about tau times norm(A), so tau is the control parameter, with tau = 1e-4 to 1e-6 typical when the factorization is a preconditioner (Amestoy et al).` |
| 912 | `00cf309a` | `Rule` | `Sparse Approximate Inverse And ILU Preconditioners` | `ILU(k) fill level k, ILUT threshold tau with fill limit p (Saad), and SPAI minimize norm(A M - I)_F columnwise; incomplete Cholesky with shift (Manteuffel) for SPD matrices stabilizes against breakdown; condition improvement of 10 to 100 typical for 2D PDE, mesh-dependent without multigrid; use as smoothers or as preconditioners to Krylov, never for accurate direct solves.` |
| 913 | `8984a223` | `Rule` | `Algebraic Multigrid Setup And Cost` | `smoothed aggregation or classical Ruge-Stuben coarsening with operator complexity (sum of nnz over levels)/nnz(A) of 1.2 to 2 and grid complexity below 1.5, V-cycle cost about 4 nnz flops, convergence factor 0.1 to 0.3 per cycle for M-matrices independent of n (verified for Poisson); fails for strongly anisotropic or highly oscillatory (Helmholtz) problems without special smoothers or the adaptive AMG.` |


#### P13.C11 Matrix Functions Exponential Logarithm Root Sign and Krylov Methods  (leaves 914..938, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 914 | `8f15f117` | `Rule` | `Scaling And Squaring With Pade Degree 13` | `exp(A) = (r_13(A/2**s))**(2**s) with s = max(0, ceil(log2(norm(A)_1/theta_13))), theta_13 = 5.371920351148152 (double precision, backward error 2**-53 in the argument, Higham 2005), cost about (6 + s + 8/3) n**3 flops using matrix products and one solve; degree 3, 5, 7, 9 used when norm(A)_1 is below 0.015, 0.25, 0.95, 2.1.` |
| 915 | `a3393f13` | `Rule` | `Scaling And Squaring Optimal Degree Selection` | `Al-Mohy-Higham (2009) choose the degree m and s from the backward error of the Pade form against the norms of A**k (alpha_p(A) = max(norm(A**p)**(1/p), norm(A**(p+1))**(1/(p+1)))) giving smaller s for nonnormal matrices where norm(A**p)**(1/p) is far below norm(A); saves up to 2 squarings. Checked on a rotation generator [[0,50],[-50,0]] (exact exp is a rotation by 50 radians) with degree 12 Taylor: error 4.8e11 for s=0, 6.8e-3 at s=4, 3.5e-10 at s=6, 8.7e-15 at s=8, 9.0e-14 at s=10 and 9.3e-14 at s=12.` |
| 916 | `1e847388` | `Rule` | `Over-Scaling Failure Mode` | `choosing s larger than needed makes each squaring amplify the rounding errors of the previous step (error grows by about 2 per squaring plus the cancellation in exp(A) for non-normal A), so extra squarings lose digits (the observed rise from 8.7e-15 to 9.0e-14 between s=8 and s=10 for the rotation test); the optimal s balances truncation against squaring error, usually s with norm(A/2**s) about 1 to 5.` |
| 917 | `e3a12d6a` | `Rule` | `Exponential Of A Matrix Via Eigendecomposition Failure` | `exp(A) = V exp(D) V**-1 loses digits like cond(V) u, with total loss for nearly defective A; the Schur-Parlett form is stable but the divided-difference recurrence still amplifies for clustered eigenvalues, so use scaling and squaring or the block Parlett recurrence with clusters of tolerance delta = 0.1 (Davies-Higham).` |
| 918 | `5add7fef` | `Rule` | `Taylor Versus Pade Versus Chebyshev For Exponential` | `at equal matrix products the diagonal Pade is about twice as accurate as Taylor but needs one solve; for large negative-definite A the best polynomial (Chebyshev) approximation of exp(x) on [-x_max, 0] with degree d converges when d above sqrt(x_max) (error decays like exp(-d**2/x_max) up to a constant after d passes sqrt(x_max)) and is the basis of the Krylov and rational CRAM method.` |
| 919 | `8592f2cb` | `Rule` | `Exponential Action Without Forming exp(A)` | `compute exp(t A) b by truncated Taylor with the shifts and scaling by the Al-Mohy-Higham algorithm (expmv): s = ceil(t norm(A)/theta_m) steps each with m Taylor terms of matrix-vector products, cost about s m (nnz) + O(n s m), tolerance 2**-53 (double), no storage of matrix power; works for nonnormal A, error control through the backward error bound on the exponent.` |
| 920 | `0ef473fd` | `Rule` | `Krylov Exponential Action` | `exp(t A) b approx beta V_m exp(t H_m) e_1 with Arnoldi (Lanczos for Hermitian), error bounded by 10 exp(-m**2/(5 rho)) for m >= sqrt(4 rho) and rho = t * spectral radius for symmetric negative semidefinite A (Hochbruck-Lubich: m about sqrt(t norm(A)) for the superlinear regime); convergence superlinear after m exceeds t norm(A)/2, and the cost m products plus a small exponential.` |
| 921 | `0cd0763f` | `Rule` | `Rational Krylov Exponential For Stiff Operators` | `shift-invert Krylov with (I - gamma A)**-1 converges mesh-independently for the Laplacian with m = 10 to 20 (for gamma of order t/m, independent of the mesh size in the Hochbruck-Lubich analysis), cost m sparse solves; the shifted solves reusable for several times t, so the approach is the fallback when polynomial Krylov needs more than 100 steps.` |
| 922 | `809f1fea` | `Rule` | `Contour Integral And CRAM For Exponential Of Sparse Matrices` | `best rational approximation of exp(-x) on the positive axis of type (14,14) has error 1e-14 (Caratheodory-Fejer: CRAM of order 14 has error about 1e-14, Schmelzer-Trefethen), partial fractions with 7 complex poles give exp(-A) b = sum of 7 complex sparse solves in parallel; for A with a spectrum near the negative real axis only.` |
| 923 | `0fd78cd6` | `Rule` | `Phi Functions Via Augmented Matrix` | `phi_k(A) b and the exponential integrator terms are read from the exponential of an augmented (n + k) matrix [[A, B],[0, J]] (Sidje, Al-Mohy-Higham), so phi_1 to phi_k functions are available from one expmv call with cost like exp; exact in the sense of the backward error of the augmented exponential; used for exponential time integrators of stiff ODEs.` |
| 924 | `27f38507` | `Rule` | `Inverse Scaling And Squaring For Logarithm` | `log(A) = 2**k log(A**(1/2**k)) with k square roots until norm(A**(1/2**k) - I) is below 0.25 (degree 7 Pade of log(1+x): theta_7 = 0.264), then Pade evaluation by partial fractions (Gauss-Legendre nodes), cost about (k + 8/3 + m) n**3 flops; each square root costs 4/3 to 10 n**3 with the Schur method (Higham-Al-Mohy), stable for the principal log when A has no eigenvalues on the closed negative real axis.` |
| 925 | `d5555750` | `Rule` | `Matrix Logarithm Failure Cases` | `no principal logarithm if A has an eigenvalue on the closed negative real axis (zero eigenvalue or negative reals), the principal log is unique only otherwise; for A near the negative axis (angle of eigenvalues about pi) the condition number of the log blows up like 1/dist, and real A with negative eigenvalues needs a complex logarithm and Schur form.` |
| 926 | `c94bc630` | `Rule` | `Matrix Square Root Schur Method Cost` | `complex Schur form (25 n**3) then the recurrence for the upper triangular root U of T (n**3/3 flops), back transformation 3 n**3; real Schur form with 2x2 blocks for real A avoids complex arithmetic (Bjorck-Hammarling, Higham); stable when the eigenvalues are well separated and norm(U)**2/norm(A) is moderate, error u alpha(X) cond(sqrt), alpha(X) = norm(X)**2/norm(A).` |
| 927 | `dd97270e` | `Rule` | `Newton Iteration For Square Root Stability` | `the plain Newton X_(k+1) = (X_k + X_k**-1 A)/2 is numerically unstable (error amplification by cond(A)**0.5-like per step for ill-conditioned A) and diverges in practice for cond above 1e4; the Denman-Beavers or the product form Newton (M_k = (X_k, Y_k) coupled) is stable with cost 4 n**3 per iteration (6 iterations typical) (Higham 1997; Cheng-Higham-Kenney-Laub).` |
| 928 | `5b2e97c5` | `Rule` | `Newton-Schulz Iteration Cost And Domain` | `X_(k+1) = X_k (3 I - X_k**2)/2 for sign(A) and polar factor converges quadratically when norm(I - X_0**2) below 1, uses only matrix products (2 per step) good for GPUs and for implicit matrix-free applications; loses to QDWH when cond(A) is large (10 to 40 iterations of Newton-Schulz against 6 for QDWH).` |
| 929 | `41996794` | `Rule` | `Matrix Sign By Newton With Determinantal Scaling` | `X_(k+1) = (mu_k X_k + inv(mu_k X_k))/2 with mu_k = \|det X_k\|**(-1/n) (or norm scaling) converges quadratically after the initial phase, asymptotically 5 to 10 iterations at cost 2 n**3 each (inverse) (Higham); the Pade-based family (Halley) has cubic convergence; sign is the building block of the spectral divide and conquer and for the matrix polar and square root (sign of [[0, A],[I, 0]] = [[0, A**(1/2)],[A**(-1/2), 0]]).` |
| 930 | `1069d62e` | `Rule` | `Polar Decomposition Newton With Scaling` | `U_(k+1) = (mu_k U_k + inv(mu_k U_k)**H)/2 with the 1,inf-norm scaling (Higham), 6 to 9 iterations to unitarity of double precision, cost about 2 n**3 per iteration; the QDWH is the inverse-free, QR-based version stable in all situations, with dynamic parameters from sigma_min estimate (a lower bound l_0 with relative accuracy about 10 percent suffices).` |
| 931 | `de63a6ee` | `Rule` | `Inverse P-th Root Coupled Newton Iteration` | `X_(k+1) = X_k ((p + 1) I - M_k)/p, M_(k+1) = (((p + 1) I - M_k)/p)**p M_k with M_0 = c**p A and X_0 = c I, c chosen so that the spectral radius of M_0 is at most 1, converges quadratically to A**(-1/p) in about 10 to 20 iterations for cond up to 1e6, stable form of Bini-Higham-Meini and Guo-Higham, cost 2 n**3 per step for p = 2, 3, and exploits only products (used for Shampoo preconditioner on GPU).` |
| 932 | `e11a5e11` | `Rule` | `Schur-Parlett Algorithm For General Function` | `f(T) from the blocked Parlett recurrence with the Taylor series on diagonal blocks (blocks formed from eigenvalue clusters of separation 0.1, block size limit), cost 25 n**3 for the Schur form plus O(n**3) for the recurrence (about n**3/3 flops for 1x1 blocks); loses accuracy when eigenvalues are close and not grouped in one block (division by lambda_i - lambda_j) and falls back to blocks with the Taylor series of f of variable length (Davies-Higham).` |
| 933 | `3cea6554` | `Rule` | `Matrix Function Condition Number Via Frechet Derivative` | `cond_f(A) = norm(L_f(A)) norm(A)/norm(f(A)), computed by the block 2n x 2n matrix [[A, E],[0, A]] whose function has the upper right block L_f(A, E) (Mathias), and estimated by the power method on the Frechet derivative with 2 to 5 applications of L_f and L_f**H (Higham-Relton); gives the achievable forward error u cond_f.` |
| 934 | `f67c4be0` | `Rule` | `Matrix Function Via Contour Integral And Rational Approximation` | `f(A) = (1/(2 pi i)) integral f(z) (z I - A)**-1 dz, trapezoid on a circle with error rho**(-N) geometric for f analytic in the annulus (Hale-Higham-Trefethen), conformal maps for the interval-type spectrum improve to exp(-c N) with a better rate; best rational approximations via the AAA algorithm (Nakatsukasa-Sete-Trefethen) of type (m,m) on the spectrum hull give f(A) b with m shifted solves and error 1e-10 for m 10 to 20 for functions such as sqrt, exp, sign.` |
| 935 | `180e3102` | `Rule` | `Zolotarev Rational Approximation For Sign And Square Root` | `the best (r, r) rational approximation of sign(x) on [-1, -1/kappa] U [1/kappa, 1] has error of order exp(-pi**2 r/log(4 kappa)) (Zolotarev, as used in QDWH and Zolo-PD); for sqrt on [a, b] the error decays geometrically like exp(-2 pi**2 r/log(16 b/a)) in the number r of poles (Hale-Higham-Trefethen, rate set by the elliptic modulus of the interval), so a few tens of poles give 1e-12 even for b/a = 1e8, and the poles and weights come from Jacobi elliptic functions.` |
| 936 | `b890451d` | `Rule` | `Chebyshev Approximation Of f(A) For Hermitian A` | `f(A) = sum_k c_k T_k(B) with B the affine map of A to [-1,1], coefficients by the DCT of f at Chebyshev nodes; the Clenshaw recurrence applies f(A) b with d products; error bounded by the Chebyshev series tail (geometric in d for analytic f: rho**-d with rho the Bernstein ellipse parameter), needs only bounds [a,b] on the spectrum (from Lanczos with 20 steps), safe for the large sparse Hermitian operators.` |
| 937 | `3577daac` | `Rule` | `Stochastic Lanczos Quadrature Trace Of Function` | `tr(f(A)) approx (n/n_v) sum_(j=1 to n_v) e_1**T f(T_j) e_1 with T_j the Lanczos tridiagonal of m steps from a Rademacher probe z_j/sqrt(n); error is the sum of Gauss quadrature error (exponentially small in m for analytic f on the spectrum) and the Hutchinson variance (about (2/n_v)*norm(f(A))_F**2 for Rademacher); m = 20 to 50 and n_v = 10 to 100 give about 1 percent for log det of SPD matrices with moderate cond (Ubaru-Chen-Saad).` |
| 938 | `8a0ca591` | `Rule` | `Log Determinant By Chebyshev Or Lanczos Versus Cholesky` | `for sparse SPD matrices with a Cholesky factor of affordable fill the exact log det = 2 sum log L_ii is preferred; the stochastic estimators are used for n above 10**6 in 3D or dense kernel matrices; the relative error of SLQ for log det scales as 1/(sqrt(n_v n)) * (spectrum spread) for the concentration across probes (ratio of Frobenius norm of log A to its trace).` |


#### P13.C12 Trace, Diagonal and Determinant Estimation  (leaves 939..952, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 939 | `408c0ee8` | `Rule` | `Hutchinson Trace Estimator Variance Law` | `with probes z of independent Rademacher entries, E z**T A z = tr(A) and Var = 2 (norm(A)_F**2 - sum_i A_ii**2) for symmetric A, which is zero for diagonal A; with Gaussian probes Var = 2 norm(A)_F**2 (larger), so Rademacher is preferred; n_v probes give relative error about sqrt(2/n_v) norm(A)_F/\|tr(A)\| (at most sqrt(2/n_v) for PSD A since norm(A)_F is at most tr(A)). Checked: M_ij = 1/(1+\|i-j\|), n=30: variance 63.7 measured against 63.9 predicted over 20000 probes.` |
| 940 | `c9763d58` | `Rule` | `Hutchinson Sample Complexity Bound` | `for PSD A, n_v = O(log(1/delta)/eps**2) probes give (1 +- eps) tr(A) with probability 1 - delta (Avron-Toledo: n_v = 8 ln(2/delta)/eps**2 for Gaussian probes), independent of n; the bound is tight in eps without further structure, so 1 percent accuracy needs about 10**4 probes (hence Hutch++ when matrix products are costly).` |
| 941 | `3ef6516c` | `Rule` | `Hutch++ Algorithm And Cost` | `split m products as m/3 for the sketch S (Gaussian or Rademacher n x m/3), Q = orth(A S), estimate tr(Q**T A Q) exactly, plus Hutchinson with m/3 probes on (I - Q Q**T) A (I - Q Q**T), giving a (1 +- eps) tr(A) for PSD A with m = O(sqrt(log(1/delta))/eps + log(1/delta)) products against O(1/eps**2), matching the lower bound (Meyer-Musco-Musco-Woodruff 2021); wins when the spectrum decays (tr of the tail below a quarter of tr(A)).` |
| 942 | `05f32022` | `Rule` | `Hutch++ Failure And Variants` | `for matrices with a flat spectrum (identity-like, norm(A)_F about tr(A)/sqrt(n)) deflation does nothing and Hutchinson already has small variance (relative error sqrt(2/(n n_v))); adaptive Hutch++ chooses the split by an online variance estimate and NA-Hutch++ avoids the sequential dependence (all products in one parallel batch) with an extra factor 2 in cost.` |
| 943 | `3b11c800` | `Rule` | `Hutchinson For Matrix Function Traces And Diagonal` | `diag(f(A)) estimated by the Bekas-Kokiopoulou-Saad estimator sum_k (v_k o f(A) v_k)/sum_k (v_k o v_k) with Rademacher v_k, relative error in each entry decays like 1/sqrt(n_v) times the ratio of the off-diagonal row norm to the diagonal; useful for the electron density, the Green function, and leverage scores with 50 to 500 probes.` |
| 944 | `c316b8a4` | `Rule` | `Variance Reduction By Control Variates And Probing` | `the probing vectors from the distance-d coloring of the graph of A (or of the decay of f(A)) reduce the Hutchinson error to the off-diagonal entries beyond distance d, so with c colors the estimate of the trace is exact for banded A with bandwidth d (c = d + 1 colors), cost c products independent of n for exponentially decaying inverses (Tang-Saad).` |
| 945 | `abf7a0f6` | `Rule` | `Stochastic Lanczos Quadrature Error Law` | `for f analytic on a Bernstein ellipse with parameter rho containing the spectrum, the m-step Lanczos Gauss quadrature for z**T f(A) z has error at most 2 M rho**(-2m)/(rho - 1)-like decay with M = max\|f\| on the ellipse; for log on SPD A with condition number kappa, rho = (sqrt(kappa) + 1)/(sqrt(kappa) - 1) and m = O(sqrt(kappa) log(1/eps)) steps (Ubaru-Chen-Saad), so ill-conditioned log det needs preconditioning.` |
| 946 | `462f3ad3` | `Rule` | `Log Determinant Via Cholesky Of Preconditioned Matrix` | `log det A = log det M + log det(M**-1 A) with M = incomplete or low-rank-plus-diagonal Cholesky preconditioner, and the second term estimated by SLQ with a small spectrum spread (cond(M**-1 A) of order 10 to 100), reducing the number of Lanczos steps from hundreds to 10 to 30; exact for the M part; used for Gaussian process marginal likelihood.` |
| 947 | `80f9b84e` | `Rule` | `Gaussian Process Log Likelihood Derivative Estimator` | `d/dtheta log det K = tr(K**-1 dK/dtheta) estimated by Hutchinson with solves K**-1 z by preconditioned CG (pivoted Cholesky preconditioner of rank 100 reduces iterations from 10**3 to 10 to 30, Gardner et al), unbiased only to the CG tolerance; the bias is controlled by tolerance 0.01 for the solve and the Russian-roulette truncation for unbiased estimates.` |
| 948 | `c83103e0` | `Rule` | `Determinant Of Large Sparse Matrix Via Sparse LU` | `log\|det A\| = sum log\|U_ii\| exact, sign from the permutation parity, flop cost that of the sparse factorization (O(n**1.5) in 2D); overflow avoided by working with log; determinant of dense matrices by LU in 2/3 n**3 flops with the same stable logarithm; the determinant value itself is ill-conditioned: relative error cond(A) n u at worst, so use Bareiss only for integer matrices (see the discrete linear algebra catalog).` |
| 949 | `06c95bed` | `Rule` | `Determinant Conditioning Warning` | `det is a polynomial of degree n and its relative condition number with respect to perturbations of entries is bounded by n cond(A); the value is meaningless when cond(A) n u is above 1; the log\|det\| accuracy is better conditioned (absolute error about n cond(A) u in log), so compare log determinants of nearby matrices only through their ratio, det(A + E)/det(A) = det(I + A**-1 E).` |
| 950 | `da90783c` | `Rule` | `Trace Of Inverse Estimation And Exact Selected Inversion` | `tr(A**-1) of a sparse matrix is computed exactly from the sparse LU/Cholesky factors by the Takahashi (selected inversion) recurrence computing the entries of A**-1 on the sparsity pattern of L + U in about the flops of the factorization (Erisman-Tinney, Lin-Yang-Meza-Lu-Ying-E: PEXSI), without any approximation; use stochastic estimators only when the factor is unaffordable.` |
| 951 | `b700f0db` | `Rule` | `Matrix Norm Estimation Without Forming The Matrix` | `1-norm by Higham-Tisseur block estimator with 2 to 4 matrix-vector products (norm estimates within a factor 3 in practice, exact in at least one example class), spectral norm by Lanczos/power iteration on A**T A with rate (sigma_2/sigma_1)**2 per step, and the Frobenius norm by the Gaussian probe estimate norm(A)_F**2 = E norm(A z)**2.` |
| 952 | `09b0584b` | `Rule` | `Stochastic Estimation Of The Frobenius Norm And Rank` | `norm(A)_F**2 = E norm(A z)**2 with Gaussian z, relative variance 2 sum sigma_i**4/(sum sigma_i**2)**2 which is at most 2; stable rank norm(A)_F**2/norm(A)_2**2 combined with Lanczos on the largest eigenvalue gives the effective rank without any factorization.` |


#### P13.C13 Pseudoinverse, Rank-Deficient and Regularized Solves  (leaves 953..968, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 953 | `d8387c86` | `Rule` | `Least Squares Method Selection By Conditioning: full rank and cond(A) below 1e4` | `normal equations with Cholesky are tolerable (cond squared, error cond**2 u) but QR is safer; cond up to 1/u -> Householder QR (error cond u + cond**2 u times the residual norm); rank-deficient or cond above 1e8 -> pivoted QR then complete orthogonal decomposition, or SVD; noisy -> regularization.` |
| 954 | `22c1839d` | `Rule` | `Normal Equations Instability Example` | `forming A**T A squares the condition number, making singular values below sqrt(u) norm(A) numerically zero in A**T A; for the Lauchli matrix [1 1 1; e 0 0; 0 e 0; 0 0 e] with e = 1e-8 the computed A**T A is exactly singular in double precision, while QR gives the solution with full accuracy relative to cond; also the seminormal equations with one refinement (R**T R x = A**T b with R from QR) cut the cost with accuracy like QR.` |
| 955 | `e75ddde9` | `Rule` | `Rank-Deficient Least Squares Complete Orthogonal Decomposition` | `A P = Q [[T, 0],[0, 0]] Z**T with Z from a second QR of the trailing rows (ZQRCP or xGELSY), solution of minimum norm x = P Z [[T**-1 Q1**T b],[0]]; cost of order 4 m n r flops for rank r, cheaper than the SVD by a factor of several with numerical rank decisions by the diagonal of R and a tolerance of order sigma_1 times max(m,n) u.` |
| 956 | `8127576c` | `Rule` | `Numerical Rank Determination Rule` | `numerical rank r(tol) = number of singular values above tol with tol = max(m, n) u sigma_1 for exactly rank-deficient data, and above the noise level (Marchenko-Pastur edge s (sqrt m + sqrt n)) for noisy data; the rank is ill-posed (jumps at any gap), so report the gap sigma_r/sigma_(r+1) as the confidence measure; the Moore-Penrose pseudoinverse is discontinuous across rank changes.` |
| 957 | `0ab62c41` | `Rule` | `Pseudoinverse Via SVD Truncation And Perturbation Bound` | `A**+ = V S**+ U**T with 1/sigma set to zero below tol; perturbation bound norm(B**+ - A**+) <= mu norm(A**+) norm(B**+) norm(B - A) with mu = (1 + sqrt(5))/2 for rank(A) = rank(B) (Wedin) and no bound if the ranks differ; so a pseudoinverse is only meaningful at fixed rank, hence the truncation level is a modeling decision.` |
| 958 | `250fbf19` | `Rule` | `Tikhonov Regularization Filter And Cost` | `x_lambda = (A**T A + lambda**2 I)**-1 A**T b = sum_i sigma_i/(sigma_i**2 + lambda**2) (u_i**T b) v_i with filter factors f_i = sigma_i**2/(sigma_i**2 + lambda**2); computed stably by QR of the stacked [A; lambda I] (cost 2 (m + n) n**2) or by the SVD once for many lambda values (n**2 per lambda); the error is bias lambda**2 norm(x) term plus noise amplification delta/(2 lambda).` |
| 959 | `007d6f91` | `Rule` | `Truncated SVD Versus Tikhonov Choice` | `TSVD uses a sharp filter (1 for i <= k, 0 otherwise) and is better when the spectrum has a clear gap (discrete Picard condition: \|u_i**T b\| decays faster than sigma_i), Tikhonov smooth and better for continuous decay (error within a factor sqrt(2) of the TSVD optimum for the same noise level, Hansen); both lose to the iterative regularization for huge A.` |
| 960 | `a5f15ec8` | `Rule` | `Parameter Choice Discrepancy Principle: pick lambda so that norm(A x_lambda - b) = tau delta with delta the known noise norm and tau = 1.0 to 1.1 (Morozov), order-optimal convergence of the error as delta` | `0 for a smooth solution (error O(delta**(2/3)) for Tikhonov with the saturation), requires the noise level, which is unknown in practice.` |
| 961 | `dd753f58` | `Rule` | `Parameter Choice L-Curve And GCV` | `the L-curve (log norm(x_lambda) against log residual norm) corner at maximum curvature (Hansen), computed in O(n) per lambda from the SVD; generalized cross validation G(lambda) = norm(A x_lambda - b)**2/(m - sum_i f_i)**2 minimized over lambda (Golub-Heath-Wahba), accurate for independent noise but with occasional flat minima (GCV can pick a far too small lambda in a few percent of noise realizations) and the L-curve fails for very smooth solutions (heuristic with convergence counterexamples, Hanke).` |
| 962 | `fc156e18` | `Rule` | `Iterated Tikhonov And Higher Order Filters` | `m steps of x_k = x_(k-1) + (A**T A + lambda I)**-1 A**T (b - A x_(k-1)) have filter 1 - (lambda/(sigma**2 + lambda))**m raising the saturation level of the qualification from 2 to 2m with the same cost per step given one factorization; useful when the solution is very smooth.` |
| 963 | `24aa2034` | `Rule` | `Landweber And CGLS Iterative Regularization` | `x_(k+1) = x_k + omega A**T (b - A x_k) with omega below 2/sigma_1**2 has filter 1 - (1 - omega sigma**2)**k, number of iterations k about 1/(omega lambda**2) corresponds to Tikhonov parameter lambda (hence slow: k of order sigma_1**2/lambda**2); CGLS (Lanczos bidiagonalization with early stopping, Hansen) is polynomial-accelerated, k about sigma_1/lambda iterations; semiconvergence: error first decreases then increases once noise components enter.` |
| 964 | `ddea16f0` | `Rule` | `LSQR Algorithm And Stopping Rules` | `Golub-Kahan bidiagonalization with the recurrences giving x_k = V_k y_k, minimizing norm(b - A x_k) over the Krylov space, stopping on norm(r_k) <= btol norm(b) + atol norm(A) norm(x_k) or on the Paige-Saunders estimate of the condition number above 1/conlim; accurate for consistent systems to u cond(A), and LSMR (minimizes norm(A**T r_k)) gives monotone decrease of both norm(r_k) and norm(A**T r_k) (Fong-Saunders).` |
| 965 | `2d8f0839` | `Rule` | `Total Least Squares When Both A And b Are Noisy` | `min norm([E, r])_F subject to (A + E) x = b + r, solved from the SVD of [A, b]: x = -v(1:n)/v_(n+1) with v the right singular vector of the smallest singular value; unique if sigma_n(A) > sigma_(n+1)([A b]); sensitivity infinite when v_(n+1) = 0 (nongeneric TLS); error scale analysis: the TLS solution beats OLS when the relative noise in A is comparable to b, and loses by a factor up to cond(A) when only b is noisy.` |
| 966 | `78efa4a4` | `Rule` | `Constrained Least Squares Null Space And Weighting Methods` | `equality-constrained min norm(A x - b) s.t. B x = d by the null space method (QR of B**T) or by the weighting method with large weight W (error O(1/W**2) but cond of the weighted matrix grows as W; W = 1/sqrt(u) pairs with refinement), the null space is the stable choice, cost of order 2 m (n - p)**2 after the QR of B.` |
| 967 | `bc54361a` | `Rule` | `Rank-Revealing Truncated QR Alternative To The SVD` | `A P = Q R with R22 small; norm(A - Q R_k)_2 = norm(R22)_2 <= sigma_(k+1) times the factor sqrt(1 + f**2 k (n - k)) strong RRQR, cheaper (4 m n k per sweep) but less accurate for very close singular values; used inside rank-deficient least squares and the Gu-Eisenstat algorithm for numerical rank with 2 to 10 extra column swaps.` |
| 968 | `b2961409` | `Rule` | `Min-Norm Underdetermined Solve Via LQ And Preconditioned CG` | `for m < n the minimum norm solution x = A**T (A A**T)**-1 b via LQ factorization (A = L Q: x = Q**T L**-1 b, stable) or via CG on the normal equation of the second kind (CGNE with error monotone in the 2-norm, CG-based Craig's method), cost 2 m**2 n for LQ; the explicit A**T (A A**T)**-1 form with Cholesky squares the condition number as in the overdetermined case.` |


#### P13.C14 Kronecker, Tensor and Matrix Equation Fallbacks  (leaves 969..980, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 969 | `c6d2afd1` | `Rule` | `Kronecker Product Matrix Vector Product` | `(A (x) B) vec(X) = vec(B X A**T), cost n1 n2 (n1 + n2) flops instead of (n1 n2)**2; for d factors the cost is N sum n_k with N = prod n_k; never form A (x) B (size n1 n2 by n1 n2); the eigenvalues are the products lambda_i(A) lambda_j(B), the singular values likewise, and the inverse is the Kronecker product of inverses.` |
| 970 | `e5f1082b` | `Rule` | `Kronecker Sum Solve Via Eigendecompositions` | `(A (x) I + I (x) B) x = vec(F) is the Sylvester equation B X + X A**T = F, solved by the Bartels-Stewart algorithm: Schur forms of A and B (25 n**3 each), solve the triangular Sylvester equation (n**3 flops), back-transform; backward stable with error u cond-like 1/sep(A, -B); for symmetric A, B the diagonalization costs O(n**3) with one divided difference per entry.` |
| 971 | `d5393ea4` | `Rule` | `Bartels-Stewart And Hessenberg-Schur Costs` | `real Schur of A (about 10 n**3) and Hessenberg of B (5/3 n**3) with the Golub-Nash-Van Loan Hessenberg-Schur variant, saving about 25 percent over two Schur forms, with error governed by sep(A,-B); the Sylvester operator with separated spectra has sep(A,-B) at least dist(spec(A), -spec(B)) when the matrices are normal.` |
| 972 | `07eabe65` | `Rule` | `Lyapunov And Sylvester Equation Low Rank ADI` | `for large sparse A with low-rank right side C = B B**T solve A X + X A**T = -B B**T with the ADI iteration giving X approx Z Z**T with Z of rank (number of shifts) times (columns of B), cost one shifted sparse solve per step; with optimal shifts (Wachspress) the error contracts like exp(-pi**2 k/(log(4 kappa))) for a symmetric negative definite A with condition number kappa (Penzl, Li-White).` |
| 973 | `253f8d86` | `Rule` | `Krylov Projection For Lyapunov Equation` | `project A onto the (rational) Krylov space V_m of [A, B] to get the small Lyapunov equation H Y + Y H**T = -V**T B B**T V solved by Bartels-Stewart, X approx V Y V**T; rational Krylov with shifts from the adaptive pole selection converges with 10 to 30 shifts for 1e-8 residual (Druskin-Simoncini), memory n m; the residual is computed by the projected quantity without forming X.` |
| 974 | `dcaaa44b` | `Rule` | `Riccati Equation Via Newton-Kleinman And Sign Function` | `solve A**T X + X A - X G X + Q = 0 by the Newton-Kleinman iteration (Lyapunov solve per step, quadratically convergent from a stabilizing X_0, typically 5 to 10 steps) or by the Hamiltonian-eigenspace and the matrix sign function in 3 to 4 times the cost of Newton, or by the structure-preserving doubling algorithm; fails when the Hamiltonian has eigenvalues on the imaginary axis (no stabilizing solution).` |
| 975 | `6377c41a` | `Rule` | `Tensor Train And Hierarchical Tucker Matrix Format` | `store a tensor of order d in the TT format with ranks r_k as 3-index cores, cost O(d n r**2) in storage and operations, TT-SVD compression with error eps (sqrt(d - 1)) times the best approximation in the Frobenius norm (Oseledets); the ranks grow under multiplication (product rank r1 r2) so recompress after each operation (TT-rounding O(d n r**3)).` |
| 976 | `282d84a8` | `Rule` | `Tucker Decomposition HOSVD Error Bound` | `A approx G x_1 U_1 x_2 U_2 x_3 U_3 with U_k the leading left singular vectors of the mode-k unfolding gives error norm(A - A_hat)_F <= sqrt(d) times the best Tucker approximation (quasi-optimal, Vannieuwenhoven et al), improved by sequential truncation (ST-HOSVD) and by the higher-order orthogonal iteration (HOOI, local optimum); cost O(n**(d+1)) for the unfoldings, reduced by randomization to O(n**d r).` |
| 977 | `eafaee4b` | `Rule` | `CP Decomposition Alternating Least Squares Failure Modes` | `ALS on the canonical polyadic decomposition converges linearly and may stall in swamps (rank-deficient factors, degeneracy: two components with large opposite weights, diverging as the border rank is approached for tensors without a best rank-r approximation, De Silva-Lim); use Levenberg-Marquardt with exact Jacobian (Tensorlab, cost O(r**2 n d) per iteration) and regularization of the factor norms; uniqueness conditions by Kruskal rank sum k_A + k_B + k_C >= 2 r + 2.` |
| 978 | `f3953ee5` | `Rule` | `Randomized Kronecker And Tensor Product Preconditioners` | `for operators with a sum of Kronecker products (finite-difference or tensor-product Galerkin discretization) the fast diagonalization method solves the separable problem exactly in O(N sum n_k) via 1D eigendecompositions (Lynch-Rice-Thomas), and serves as a preconditioner for non-separable coefficients; the iteration count is independent of the mesh size for coefficient variation of bounded ratio.` |
| 979 | `26433e2f` | `Rule` | `Khatri-Rao And Hadamard Product Identities For Fast Computation` | `(A (x) B)(C (x) D) = A C (x) B D, the mixed product rule is the basis of all Kronecker fast algorithms; the Hadamard product of two PSD matrices is PSD (Schur product theorem) and bounds min eigenvalue by lambda_min(A) min_i B_ii (Schur); the Khatri-Rao product (column-wise Kronecker) appears in the normal equations of CP-ALS as the Hadamard product of Gram matrices (A**T A * B**T B) of size r x r, avoiding the explicit product of size n**2 x r.` |
| 980 | `85220afa` | `Rule` | `Matrix Free Operators And Operator Preconditioning` | `when A is available as a procedure the only fallbacks are Krylov methods and randomized estimators (no factorization), preconditioners from the structure (physics-based, multigrid, sparse approximate inverse of a related matrix) and probing to recover the diagonal or the sparse structure of A by graph coloring (cost c products with c the chromatic number of the sparsity graph, 5 to 30 in PDE problems, Curtis-Powell-Reid).` |


#### P13.C15 Interval, Verified and Certified Matrix Computation  (leaves 981..993, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 981 | `09c65824` | `Rule` | `Interval Matrix Arithmetic Overestimation` | `replacing every entry by an interval and multiplying gives enclosures whose width can exceed the true range by the dependency effect (wrapping effect) growing with the number of operations, so naive interval Gaussian elimination fails for n above about 10 to 20 unless A is an M-matrix or diagonally dominant or has a preconditioner (midpoint inverse).` |
| 982 | `a782333a` | `Rule` | `Interval Gaussian Elimination With Preconditioning` | `multiply the system by an approximate midpoint inverse R (preconditioning, cost 2 n**3 flops in floating point) so that R A is close to the identity and apply the interval Gauss-Seidel (Hansen-Sengupta) or the Krawczyk operator; the enclosure of the solution set of A x = b with the interval A of relative width w is obtained when the spectral radius of \|I - R A\| is below 1, with enclosure overestimation of order cond times w.` |
| 983 | `7b1d9952` | `Rule` | `Rump Verified Linear System Solver` | `from an approximate solution x_hat and approximate inverse R compute C = I - R A and residual r = R (b - A x_hat) in high precision (interval or error-free dot products), if norm(C)_inf < 1 then the true solution lies in x_hat + [-1, 1] norm(r)_inf/(1 - norm(C)_inf) componentwise; cost about 2 n**3 (matrix product) plus the approximate solve, verifies cond up to about 1/u, fails for singular or nearly singular matrices (cond above 1/u), where the output is no verification rather than a wrong answer.` |
| 984 | `f02edac1` | `Rule` | `Rump Verified Singularity Test And Regularity Certificates` | `A is nonsingular if norm(I - R A) < 1 for an approximate inverse R in any norm (Neumann series) or if spectral radius of \|I - R A\| below 1; the proof of singularity needs exact arithmetic or a rank-revealing integer certificate (cannot be certified in floating point), so the algorithm returns regular, or unknown.` |
| 985 | `8b2da4e2` | `Rule` | `Verified Eigenvalue Bounds By Interval Newton` | `see the eigen catalog verified inclusion entry for the pair-level Krawczyk method; the matrix-level result for the symmetric positive definite check is the certified Cholesky A - alpha I = R**T R with rounding error absorbed by the shift alpha = c n u tr(A) (Rump-Ogita): success proves lambda_min(A) above alpha.` |
| 986 | `e6b46be9` | `Rule` | `Verified Cholesky And Positive Definiteness Certificate` | `compute the floating Cholesky factorization of A - c u tr(A) I with the backward error bound c = (n + 1)/(1 - (n + 1) u)-type constant (Rump): if the factorization completes without a nonpositive pivot then A is provably positive definite in exact arithmetic (Demmel and Rump: the shift bound makes the floating Cholesky success a proof), cost 1/3 n**3, and it is the only practical certificate.` |
| 987 | `51f624c7` | `Rule` | `Interval Newton For Nonlinear Systems And Krawczyk Operator` | `K(X) = x_c - R F(x_c) + (I - R F'(X))(X - x_c) contained in the interior of X proves existence and uniqueness of a root in X (Krawczyk, Moore), with R approximate inverse of F'(x_c); quadratic convergence for the iterated enclosure, requires the Jacobian enclosure width well below 1 and fails for singular Jacobian (multiple roots can only be bounded by deflation or the multiplicity-preserving methods).` |
| 988 | `830e155a` | `Rule` | `Floating Point Verification Of Matrix Products And Inverses Fast` | `the enclosure of A B by midpoint-radius arithmetic (Rump 1999) uses 4 floating-point matrix products (instead of the 2 for naive interval arithmetic) with the directed rounding emulated by the error bound (n + 2) u \|A\|\|B\|, making use of the optimized BLAS at full speed and giving widths about 1.5 times the minimum, versus factors 4 to 10 for the endpoint interval arithmetic.` |
| 989 | `72bf3117` | `Rule` | `Verified Computation Of Matrix Function And Matrix Exponential` | `use the scaling and squaring with an interval Taylor remainder bound on the truncated series (remainder norm(A)**(m+1)/(m + 1)! times 1/(1 - norm(A)/(m+2))) and interval squarings with the wrapping effect controlled by the midpoint-radius representation and the Lohner QR method; certification achieves 12 correct digits for norm 10 and fails for stiff nonnormal A where radii blow up.` |
| 990 | `7cbbdd99` | `Rule` | `Affine Arithmetic And Taylor Model Alternatives` | `affine arithmetic keeps correlations (x = x0 + sum x_i eps_i with eps_i in [-1,1]) and reduces dependency overestimation to second order in the radius for smooth functions, and Taylor models (Makino-Berz) of degree 5 to 10 give enclosures with order-n+1 remainder; cost 10 to 100 times floating point; applied to nonlinear matrix equations with parametric uncertainty.` |
| 991 | `a0f865a0` | `Rule` | `Structured Perturbation Bound For Computed Factorizations A Posteriori` | `given computed L, U, check the residual norm(A - L U)_1 <= alpha norm(A)_1 with alpha = c n u rho and the componentwise form \|A - L U\| <= alpha \|L\|\|U\| (Oettli-Prager theorem: the componentwise backward error of x for A x = b is max_i \|r_i\|/(\|A\|\|x\| + \|b\|)_i, exact), giving an a posteriori certificate for any solver at the cost of one residual evaluation in precision u**2 or compensated Dot2.` |
| 992 | `3436a85b` | `Rule` | `Wilkinson Matrix Test Of A Solver` | `the W_n matrix with 1 on the diagonal, -1 below, and 1 in the last column has partial pivoting growth 2**(n-1); n = 60 destroys the solution in double precision (growth 5.8e17 exceeds 1/u), the standard test for growth-sensitive solvers; and the Hilbert matrix tests conditioning-based failure (see the Hilbert condition entry).` |
| 993 | `f7ed3cf0` | `Rule` | `Condition Number Of Hilbert Matrix And Digit Loss` | `the condition number of the Hilbert matrix H_n grows like a constant times 33.97**n = (1 + sqrt(2))**(4 n) up to a power of n; exact rational computation of the 1-norm condition number gives 3.4e10 for n = 8, 3.5e13 for n = 10, 4.1e16 for n = 12 and 1.3e18 for n = 13 (computed with Fractions), so H_13 is numerically singular in double precision; the inverse of H_n is an integer matrix (checked for n up to 13), so the exact solution is available by rational arithmetic for comparison with the cond u law.` |


#### P13.C16 Floating Point Error Laws, Out of Core and Method Diagnostics  (leaves 994..1006, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 994 | `2bb1c9a6` | `Rule` | `Higham Gamma Notation And Bounds` | `gamma_k = k u/(1 - k u) bounds the accumulated relative error of k operations in the model fl(a op b) = (a op b)(1 + delta), \|delta\| <= u; matrix-vector product \|fl(A x) - A x\| <= gamma_n \|A\|\|x\| componentwise, product of matrices \|fl(A B) - A B\| <= gamma_n \|A\|\|B\|; blocked algorithms replace n by n/b + b, and probabilistic bounds replace gamma_n by about sqrt(n) u c (Higham-Mary 2019).` |
| 995 | `63bc190f` | `Rule` | `Summation Algorithm Error Table` | `recursive summation (n - 1) u sum\|x_i\|, pairwise log2(n) u, Kahan-Babuska compensated 2 u + n u**2 times sum\|x_i\|, Neumaier's improvement exact for cancellation, sorted and increasing order better for positive terms, doubly compensated and exact methods (Priest, Shewchuk) producing exactly rounded sums at 3 to 10 times the cost; for 10**7 terms equal to the double 0.1 the recursive sum has relative error 1.6e-10 and the Kahan sum 0 (checked in pure Python against the exact rational sum).` |
| 996 | `968017af` | `Rule` | `Condition Number Estimation Failure Cases` | `the 1-norm estimator of Hager and Higham can underestimate cond by factors larger than 3 for specially constructed matrices (Higham-Tisseur counterexamples with parametrized families) while remaining an excellent heuristic in practice; for a rigorous bound use sigma_min lower bounds by Gershgorin-like methods on R**-1 or the interval verified inversion; 5 iterations of inverse power iteration give the 2-norm estimate with ratio rate.` |
| 997 | `7a9558b7` | `Rule` | `Matrix Scaling And Balancing For Conditioning` | `the Osborne-Parlett-Reinsch balancing for eigenvalues, the row-column equilibration for LU, and the Jacobi (diagonal) scaling for SPD systems reduces cond(D A D) to within a factor n of optimal over diagonal D (van der Sluis); scaling is exact when powers of the radix, so does not add rounding error.` |
| 998 | `42e51ebe` | `Rule` | `Out Of Core LU And QR Tiled Algorithms` | `store the matrix on disk in tiles of size b x b chosen so that three tiles fit in memory; right-looking tiled LU with I/O volume about (2/3 n**3)/b words plus n**2, QR similar (TS kernels), and Cholesky n**3/(3 b); with b = sqrt(M/3) the volume matches the communication lower bound, I/O hidden by the double buffering when the compute time per tile (2 b**3/R_flop) exceeds the transfer time (8 b**2/bandwidth).` |
| 999 | `f47a3ab8` | `Rule` | `Out Of Core Sparse Direct And Iterative Solvers` | `the factors of a sparse multifrontal factorization are written to disk (the stack and the factors cost O(n log n) in 2D and O(n**(4/3)) in 3D words), solved by two sweeps; iterative methods stream the matrix once per product (I/O bound) so block versions with b right-hand sides amortize I/O; check the ratio of bandwidth to flops: matrix-vector product arithmetic intensity is 2 flops per 8 bytes.` |
| 1000 | `6a1bffe3` | `Rule` | `Randomized And Streaming Algorithms For Data Larger Than Memory` | `single-pass sketching (Y = A Omega, W = Psi A, row-wise accumulation of S A with S in streaming CountSketch, Frequent Directions) uses memory O(k (m + n)) and exactly one pass; error is sigma_(k+1) times a modest factor in expectation for spectral decay, with failure for flat spectra; two-pass methods give the full accuracy of the randomized SVD with power iteration of q = 1 (three passes).` |
| 1001 | `e9b10041` | `Rule` | `Mixed Strategy Selection Table By Size And Structure` | `n below 1000 dense double with refinement; 1000 to 20000 dense GPU mixed precision with GMRES-IR; sparse 10**5 to 10**8 direct (nested dissection) for 2D, preconditioned Krylov (AMG) for 3D; kernel matrices H2 or FMM with Krylov, low rank by Nystrom or CUR; ill-posed regularized by LSQR; always attach a residual check and a condition estimate.` |
| 1002 | `60de3e88` | `Rule` | `Residual And Condition Based Stop Criteria For Krylov Solvers` | `stop when norm(r_k) <= tol (norm(A) norm(x_k) + norm(b)) (backward error criterion) rather than relative to the initial residual (which varies with the starting guess), with the CG energy-norm error estimate from the Gauss quadrature of the Lanczos coefficients (Hestenes-Stiefel, Meurant-Strakos: the energy-norm error at step k is bounded below by the sum of the squared step lengths of the following d iterations, with delay d = 4 to 10), for the correct reliable stopping.` |
| 1003 | `76c50fc7` | `Rule` | `Loss Of Accuracy In Krylov Methods Residual Gap` | `the recursively updated residual in CG, BiCG and short-recurrence methods drifts from the true residual b - A x_k by about u norm(A) max_j norm(x_j) (Greenbaum), so the computed solution has a final accuracy limited by that maximum iterate norm; replace the recursion by the true residual periodically (residual replacement of van der Vorst-Ye with a correctly chosen criterion) to attain u cond accuracy.` |
| 1004 | `70a86a15` | `Rule` | `GMRES Restart Stagnation And Selection` | `restarted GMRES(m) can stagnate (for a matrix whose symmetric part is positive definite GMRES(m) always converges, while an indefinite symmetric part allows stagnation) while full GMRES converges; use flexible and deflated variants (GMRES-DR, GCRO-DR with recycling of Ritz vectors) and the choice m = 30 to 100 limited by memory n m; for nonnormal A bound by the field of values (Eisenstat-Elman-Schultz: rate sqrt(1 - (min eig of sym part)**2/norm(A)**2)).` |
| 1005 | `4627b0b8` | `Rule` | `Preconditioner Selection By Matrix Class: SPD M-matrix elliptic` | `AMG or incomplete Cholesky; indefinite saddle point -> block preconditioners with Schur complement approximations (cond independent of mesh for inf-sup stable); Helmholtz -> shifted Laplacian preconditioner; convection-diffusion -> AMG with ILU smoothing; kernel matrices -> pivoted Cholesky or H-matrix preconditioners; check by computing the spectrum of the preconditioned operator with Lanczos.` |
| 1006 | `6a7a9337` | `Rule` | `Test Matrices For Matrix Fallback Selection` | `use Hilbert (cond), Kahan (rank revealing failure), Wilkinson growth (LU), Lauchli (normal equations), Vandermonde equispaced (structured accuracy), Frank (eigen sensitivity), Pei (all-ones plus a diagonal, cond about n), the nonnormal Grcar and Forsythe, and the 2D Poisson matrix (iterative convergence), each of which isolates one failure mode of one method, as in Higham's Test Matrix Toolbox.` |


# 17. REGENERATION
Rebuild `.vmat` from `matrix.md` whenever the embedded SHA-256 (§16.3) changes.
