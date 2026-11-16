# EIGEN TREE CONTAINER — `EigenTree` (`$std::tree::eigen`) : A FROZEN EIGENVALUE, EIGENVECTOR & SPECTRAL THEORY TREE OVER `eigen.md`

- **NOTE**: New **sub-namespace member** `$std::tree::eigen` of the **`std-graph-tree`** package (`$default` scope), part of the `adv-math-calc` tree suite.
- **NOTE**: Its leaves are **exactly the 927 entries** of [`eigen.md`](./eigen.md) (333 table rows + 594 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a square matrix, matrix pencil, polynomial eigenvalue problem, or compact operator, what are its eigenvalues, eigenvectors, Jordan structure, spectral bounds, and iterative solvers?"*

```mermaid
flowchart LR
    CAT["eigen.md<br/>(927 entries)"] --> BLD["EigenTreeBuilder"] --> BIN[".veig (mmap, CRC32C)"] --> TREE["EigenTree"] --> EMIT["SpectralEmitter / QRIteration"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **11 Parts**, **32 Chapters**, **47 Groups**, **927 Leaves** (594 rules + 333 rows), **91 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **15516 B (~15.2 KiB)**; Cold (Tier 4) = 16N: 14832 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: EigenKind : u8 { CharacteristicSpectrum = 0, SpectralTheorem = 1, JordanCanonical = 2, PerturbationBound = 3, ClosedFormMatrix = 4, IterativeKrylovQR = 5, GeneralizedNonlinear = 6, OperatorHilbert = 7 }
$struct: EigenLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: EigenBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: EigenLeafCold { u32 lhs_str_off; u32 rhs_str_off; u32 source_line; u16 flags; u8 domain_tag; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, EMISSION & `.veig` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`EigenEpochGuard`); `.veig` magic `"VEIG"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8301..E8308`)
```vetra
$struct: $state_eigtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_eigtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_eigtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_eigtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_eigtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_eigtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_eigtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "eigen_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_eigtree_empty;
    $transition: ($from <- &$state_eigtree_empty,          $to <- &$state_eigtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_eigtree_ingesting; }
    $transition: ($from <- &$state_eigtree_ingesting,      $to <- &$state_eigtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_eigtree_canonicalizing; }
    $transition: ($from <- &$state_eigtree_canonicalizing, $to <- &$state_eigtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_eigtree_phf_building; }
    $transition: ($from <- &$state_eigtree_phf_building,   $to <- &$state_eigtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_eigtree_frozen_ready; }
    $transition: ($from <- &$state_eigtree_empty,          $to <- &$state_eigtree_mmap_readonly,  $guard <- (bin_opened == true))             { $current_state <- &$state_eigtree_mmap_readonly; }
    $transition: ($from <- &$state_eigtree_mmap_readonly,  $to <- &$state_eigtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_eigtree_corrupted; }
}
$struct: EigenRuleNotFound        { u32 code <- 8301u; str error_id <- "E8301"; str head; str message; }
$struct: EigenDomainViolation     { u32 code <- 8302u; str error_id <- "E8302"; u32 leaf; str detail; str message; }
$struct: EigenCatalogCorruptError { u32 code <- 8308u; str error_id <- "E8308"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, EigenKind },
    $struct: { EigenLeafHot, EigenBranchRecord, EigenLeafCold,
               $state_eigtree_empty, $state_eigtree_ingesting, $state_eigtree_canonicalizing, $state_eigtree_phf_building, $state_eigtree_frozen_ready, $state_eigtree_mmap_readonly, $state_eigtree_corrupted,
               EigenRuleNotFound, EigenDomainViolation, EigenCatalogCorruptError },
    $stmac:  { eigen_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`matrix.md`](../matrix/matrix.md), [`ode.md`](../../../calculus/differential-equations/ode/ode.md), [`eigen.md`](./eigen.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (Characteristic Polynomial, Spectral Theorem, Jordan Form, Gershgorin & Closed Forms)** | 0 | 23 | 23 |
| P01.C01 | Core Eigenvalue & Spectral Theorems | 0 | 11 | 11 |
| P01.C02 | Eigenvalues & Eigenvectors Table | 11 | 23 | 12 |
| **P02** | **NUMERICAL QR/KRYLOV ALGORITHMS, GENERALIZED/NONLINEAR EIGENPROBLEMS & OPERATOR THEORY** | 23 | 34 | 11 |
| P02.C01 | Advanced Spectral Theorems | 23 | 27 | 4 |
| P02.C02 | Advanced Eigenproblem Table | 27 | 34 | 7 |
| **P03** | **DEFINITIONS, MULTIPLICITIES & CHARACTERISTIC POLYNOMIAL** | 34 | 102 | 68 |
| P03.C01 | Definitions and Basic Facts (A in C**(n x n) unless stated) | 34 | 69 | 35 |
| P03.C02 | Characteristic Polynomial and Cayley-Hamilton | 69 | 102 | 33 |
| **P04** | **EIGENVALUES OF STRUCTURED MATRIX FAMILIES (CLOSED FORMS)** | 102 | 253 | 151 |
| P04.C01 | Structured Families Table 1 (elementary, block, Toeplitz and circulant) | 102 | 162 | 60 |
| P04.C02 | Structured Families Table 2 (named matrices, updates, Markov, graphs, products) | 162 | 253 | 91 |
| **P05** | **SPECTRAL THEOREMS, CANONICAL FORMS & DEFINITENESS** | 253 | 359 | 106 |
| P05.C01 | Spectral Theorems and Normal Matrices | 253 | 291 | 38 |
| P05.C02 | Definiteness Criteria and Quadratic Forms | 291 | 312 | 21 |
| P05.C03 | Physics Operator Spectra Table | 312 | 359 | 47 |
| **P06** | **VARIATIONAL PRINCIPLES, INEQUALITIES & LOCALIZATION** | 359 | 430 | 71 |
| P06.C01 | Variational Characterizations (A Hermitian, eigenvalues lambda_1 <= ... <= lambda_n unless stated) | 359 | 408 | 49 |
| P06.C02 | Localization Theorems (Gershgorin, Brauer, Perron-Frobenius) | 408 | 430 | 22 |
| **P07** | **PERTURBATION THEORY & CONDITIONING** | 430 | 463 | 33 |
| P07.C01 | Perturbation Theory of Eigenvalues and Eigenvectors | 430 | 463 | 33 |
| **P08** | **EIGENVALUE ALGORITHMS** | 463 | 529 | 66 |
| P08.C01 | Eigenvalue Algorithms Table (n x n matrix, flops leading order, u = unit roundoff) | 463 | 529 | 66 |
| **P09** | **GENERALIZED, QUADRATIC, NONLINEAR & TENSOR EIGENPROBLEMS** | 529 | 611 | 82 |
| P09.C01 | Generalized and Nonlinear Eigenproblems | 529 | 562 | 33 |
| P09.C02 | Tensor Eigenvalues (symmetric order-m tensors A, vector x in R**n) | 562 | 576 | 14 |
| P09.C03 | Operator Spectra | 576 | 611 | 35 |
| **P10** | **RANDOM MATRIX THEORY** | 611 | 661 | 50 |
| P10.C01 | Random Matrix Spectra Table | 611 | 661 | 50 |
| **P11** | **EIGENVALUES IN MACHINE LEARNING, GRAPHS, DYNAMICS & PHYSICS** | 661 | 927 | 266 |
| P11.C01 | Spectral Applications | 661 | 725 | 64 |
| P11.C02 | Eigen Fallback Selection Ladder (when no closed form or catalog family applies) | 725 | 741 | 16 |
| P11.C03 | Dense Eigen Solver Internals and Selection Constants | 741 | 762 | 21 |
| P11.C04 | Krylov Subspace Eigen Methods | 762 | 786 | 24 |
| P11.C05 | Preconditioned Subspace and Contour Eigen Methods | 786 | 800 | 14 |
| P11.C06 | Randomized and Sketched Eigen Methods | 800 | 814 | 14 |
| P11.C07 | Structured Eigenproblems Fast Paths | 814 | 832 | 18 |
| P11.C08 | Nonnormality, Pseudospectra and Eigenvalue Conditioning | 832 | 850 | 18 |
| P11.C09 | Eigenvalue Enclosures and Perturbation Series | 850 | 865 | 15 |
| P11.C10 | Polynomial, Nonlinear, Parametric and Tensor Eigenproblems | 865 | 883 | 18 |
| P11.C11 | Matrix Functions, Deflation, Slicing, Precision and Hardware | 883 | 896 | 13 |
| P11.C12 | SVD, Low-Rank and Large-Scale Singular Value Fallbacks | 896 | 909 | 13 |
| P11.C13 | Eigen Diagnostics and Certification Checklist | 909 | 927 | 18 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `eigen.md`, 1080 lines, SHA-256 `b79ec0a6b0bc946aad09d9379f07de3d8970997263a1570552cf7c73b8800b3f` |
| Table rows parsed | 333 |
| Rule lines parsed | 594 |
| **Leaves emitted below** | **927** |
| Source pipe-lines accounted for | 368 = 333 rows + 594 rule rows + 7 header rows + 7 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 927 of 927 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (Characteristic Polynomial, Spectral Theorem, Jordan Form, Gershgorin & Closed Forms)  (leaves 0..22)


#### P01.C01 Core Eigenvalue & Spectral Theorems  (leaves 0..10, 11 leaves)

> Scope: Exhaustive catalog of eigenvalues, eigenvectors and spectral theory: definitions (eigenpairs, left/right, multiplicities, generalized eigenvectors, Jordan chains, spectral radius, numerical range), characteristic and minimal polynomials with Cayley-Hamilton and closed forms, spectra of structured families (diagonal/triangular/block, Jordan, companion, circulant, Toeplitz and tridiagonal, Hadamard, DFT, Hilbert, Pascal, Cauchy, Kac-Murdock-Szego, rank-one/arrowhead, reflections/rotations/projections, permutations, stochastic/Markov, graph adjacency and Laplacian spectra, Kronecker products and sums, Pauli/Gell-Mann/angular momentum, harmonic oscillator, hydrogen), spectral theorems and canonical forms (Schur, Jordan, rational, SVD/polar relations, simultaneous diagonalization, inertia and definiteness criteria), variational principles and inequalities (Rayleigh, Courant-Fischer, Cauchy interlacing, Weyl, Ky Fan, Lidskii, Schur-Horn, Hoffman-Wielandt, Golden-Thompson), localization (Gershgorin, Brauer, Perron-Frobenius, Collatz-Wielandt), perturbation theory (Hellmann-Feynman, Bauer-Fike, Davis-Kahan, pseudospectra, non-normality), eigen-algorithms with costs and rates (power, inverse, RQI, QR with shifts, Jacobi, bisection, divide-and-conquer, MRRR, Lanczos, Arnoldi, Krylov-Schur, Davidson, LOBPCG, randomized, FEAST), generalized/quadratic/nonlinear/tensor eigenproblems, operator spectra (compact, self-adjoint, Sturm-Liouville, Fredholm, Schrodinger, Weyl law), random matrix theory (semicircle, Marchenko-Pastur, Tracy-Widom, circular laws, Dyson), and applications in ML, graphs, dynamics, control and physics (PCA, spectral clustering, Cheeger, PageRank, Hessian and NTK spectra, spectral normalization, mixing times, vibration modes, quantum levels).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `595c58a5` | `Rule` | `Eigenvalue Definition` | `A*v = lambda*v (v != 0) <=> (A - lambda*I)*v = 0 <=> det(A - lambda*I) = 0` |
| 1 | `4c553ed7` | `Rule` | `Characteristic Polynomial Invariants` | `det(A - lambda*I) = (-1)**n*(lambda**n - tr(A)*lambda**(n-1) + ... + (-1)**n*det(A)); sum lambda_i = tr(A), prod lambda_i = det(A)` |
| 2 | `9274584a` | `Rule` | `Algebraic vs Geometric Multiplicity` | `1 <= dim(N(A - lambda*I)) = mu_g(lambda) <= mu_a(lambda); diagonalizable <=> sum mu_g = n` |
| 3 | `a19af46f` | `Rule` | `Cayley-Hamilton Theorem` | `every square matrix satisfies its own characteristic polynomial p(A) = 0` |
| 4 | `343cd8cc` | `Rule` | `Spectral Theorem (Normal & Hermitian)` | `A*A^H = A^H*A <=> A = U*Lambda*U^H (unitary U); real symmetric => real eigenvalues & orthogonal eigenvectors` |
| 5 | `8df1edb5` | `Rule` | `Jordan Canonical Form` | `every A in C**(n x n) is similar to diag(J_1, ..., J_k) of Jordan blocks (ones on superdiagonal)` |
| 6 | `4b041905` | `Rule` | `Perron-Frobenius Theorem` | `irreducible nonnegative (or positive) matrix has simple positive spectral radius rho(A) with strictly positive eigenvector` |
| 7 | `f303fb23` | `Rule` | `Gershgorin Circle Theorem` | `every eigenvalue lies in union_i {z : abs(z - A_(ii)) <= sum_(j!=i) abs(A_(ij))}` |
| 8 | `9bf79555` | `Rule` | `Rayleigh Quotient & Courant-Fischer Min-Max` | `R(x) = (x^H*A*x)/(x^H*x) in [lambda_min, lambda_max]; lambda_k = min_(dim V=k) max_(x in V\{0}) R(x)` |
| 9 | `3e08c539` | `Rule` | `Bauer-Fike Perturbation Theorem` | `for diagonalizable A = V*Lambda*V^(-1), any eigenvalue mu of A+E satisfies min_i abs(mu - lambda_i) <= kappa_p(V)*norm(E)_p` |
| 10 | `0eb7e5c3` | `Rule` | `Matrix Function Spectrum` | `if A*v = lambda*v then f(A)*v = f(lambda)*v for any analytic f (including A**k, A**(-1), exp(A))` |


#### P01.C02 Eigenvalues & Eigenvectors Table  (leaves 11..22, 12 leaves)

| ord | key | kind | expression | eigenvalues, eigenvectors & spectral structure |
|---:|:---|:---|:---|:---|
| | | | **Explicit & Structured Matrices** | |
| 11 | `623a74f3` | `Row` | `2x2 Matrix A = [a, b; c, d]` | `lambda = (tr(A) +- sqrt(tr(A)**2 - 4*det(A))) / 2; v = (b, lambda - a) or (lambda - d, c)` |
| 12 | `11ff26b3` | `Row` | `Triangular / Diagonal matrix` | `eigenvalues equal diagonal entries A_(ii)` |
| 13 | `53df7f18` | `Row` | `Rank-1 outer product u * v^T` | `lambda_1 = v^T*u (eigenvector u); lambda_(2..n) = 0 (hyperplane v^T*x = 0)` |
| 14 | `87116e73` | `Row` | `Orthogonal projection P (P**2 = P)` | `eigenvalues in {0, 1}; eigenspaces N(P) and C(P)` |
| 15 | `49b7001c` | `Row` | `Householder reflector I - 2*u*u^T (norm(u)=1)` | `lambda_1 = -1 (v = u), lambda_(2..n) = +1 (u^perp)` |
| 16 | `6675e01c` | `Row` | `2D Rotation matrix [cos t, -sin t; sin t, cos t]` | `lambda = e**(+- i*t), eigenvectors (1, -+ i)` |
| 17 | `4774a1de` | `Row` | `Circulant matrix C(c)` | `lambda_k = sum_(j=0..n-1) c_j * omega**(j*k), v_k = (1, omega**k, ..., omega**((n-1)*k))/sqrt(n)` |
| 18 | `23e066fe` | `Row` | `Companion matrix C(p) of monic p(x)` | `eigenvalues = roots of p(x); eigenvector for lambda is Vandermonde (1, lambda, ..., lambda**(n-1))^T` |
| 19 | `4f555a17` | `Row` | `Graph Laplacian L = D - W (undirected)` | `0 = lambda_1 <= lambda_2 <= ... <= lambda_n; multiplicity of 0 = connected components; lambda_2 = Fiedler value` |
| 20 | `df41b321` | `Row` | `Stochastic / Markov transition matrix P` | `spectral radius 1; Perron eigenvalue lambda_1 = 1 with stationary distribution pi^T*P = pi^T` |
| 21 | `813ec9df` | `Row` | `Pauli matrices sigma_x, sigma_y, sigma_z` | `eigenvalues +-1; traceless, Hermitian, unitary` |
| 22 | `7cdc4653` | `Row` | `Defective Jordan block J_m(lambda)` | `single eigenvalue lambda of mu_a = m, mu_g = 1; generalized chain (J - lambda*I)**k * e_k = e_1` |


### Part P02 — NUMERICAL QR/KRYLOV ALGORITHMS, GENERALIZED/NONLINEAR EIGENPROBLEMS & OPERATOR THEORY  (leaves 23..33)


#### P02.C01 Advanced Spectral Theorems  (leaves 23..26, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 23 | `14e65c17` | `Rule` | `Singular Value / Eigenvalue Relation` | `singular values of A equal sqrt(lambda_i(A^H*A)) and eigenvalues of Jordan-Wielandt [0, A; A^H, 0] are +-sigma_i` |
| 24 | `fdcd9627` | `Rule` | `Spectral Theorem for Compact Self-Adjoint Operators: compact self-adjoint T on Hilbert space has countable real eigenvalues` | `0 and orthonormal eigenbasis` |
| 25 | `ea36d9bf` | `Rule` | `Weyl's Asymptotic Law (Laplacian)` | `eigenvalues of -Delta on bounded domain Omega satisfy N(lambda) ~ C_n * vol(Omega) * lambda**(n/2)` |
| 26 | `f6c42c91` | `Rule` | `Pseudospectrum Definition` | `sigma_eps(A) = {z in C : norm((z*I - A)**(-1)) >= 1/eps}, reveals transient growth for non-normal matrices` |


#### P02.C02 Advanced Eigenproblem Table  (leaves 27..33, 7 leaves)

| ord | key | kind | expression | formulation / convergence / property |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 27 | `ec97e635` | `Row` | `Power Iteration` | `v_(k+1) = A*v_k / norm(A*v_k); converges to dominant lambda_1 at rate abs(lambda_2 / lambda_1)**k` |
| 28 | `e18195ef` | `Row` | `Inverse & Shifted Inverse Iteration` | `solve (A - sigma*I)*w = v_k; converges rapidly to eigenvalue nearest shift sigma` |
| 29 | `f301defb` | `Row` | `Rayleigh Quotient Iteration (RQI)` | `updates shift sigma_k = R(v_k) each step; cubic convergence for Hermitian/symmetric A` |
| 30 | `36152b55` | `Row` | `QR Algorithm (Francis / Wilkinson shift)` | `A_k = Q_k*R_k, A_(k+1) = R_k*Q_k via Hessenberg reduction; O(n**3) for full spectrum` |
| 31 | `3b6bd369` | `Row` | `Lanczos (symmetric) & Arnoldi (general)` | `Krylov projection onto tridiagonal T_m / upper Hessenberg H_m for large sparse extreme eigenvalues` |
| 32 | `16353f2f` | `Row` | `Generalized Eigenproblem A*x = lambda*B*x` | `QZ algorithm (generalized Schur) or Cholesky transform L**(-1)*A*L**(-T)*y = lambda*y (SPD B)` |
| 33 | `ff406961` | `Row` | `Quadratic Eigenproblem (lambda**2*M + lambda*C + K)*x = 0` | `linearize to 2n x 2n companion pencil [0, I; -K, -C] x = lambda*[I, 0; 0, M] x` |


### Part P03 — DEFINITIONS, MULTIPLICITIES & CHARACTERISTIC POLYNOMIAL  (leaves 34..101)


#### P03.C01 Definitions and Basic Facts (A in C**(n x n) unless stated)  (leaves 34..68, 35 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 34 | `6aa02e2c` | `Rule` | `Eigenpair (right)` | `A*x = lambda*x with x != 0; lambda in C is an eigenvalue, x a (right) eigenvector; eigenvectors for distinct eigenvalues are linearly independent` |
| 35 | `e6c07a9f` | `Rule` | `Left Eigenvector` | `y^H*A = lambda*y^H (y != 0); left and right eigenvectors for the same simple eigenvalue satisfy y^H*x != 0; left eigenvectors of A are right eigenvectors of A^H for conj(lambda)` |
| 36 | `45043503` | `Rule` | `Eigenspace` | `E_lambda = N(A - lambda*I) = {x : A*x = lambda*x}; dim E_lambda = mu_g(lambda) = n - rank(A - lambda*I)` |
| 37 | `72fb1a0a` | `Rule` | `Spectrum` | `sigma(A) = {lambda in C : det(A - lambda*I) = 0}, a nonempty set of at most n points; sigma(A^T) = sigma(A); sigma(A^H) = conj(sigma(A))` |
| 38 | `713cf28c` | `Rule` | `Algebraic Multiplicity` | `mu_a(lambda) = multiplicity of lambda as a root of det(lambda*I - A); sum_lambda mu_a(lambda) = n` |
| 39 | `208b5ee9` | `Rule` | `Geometric Multiplicity` | `mu_g(lambda) = dim N(A - lambda*I); 1 <= mu_g <= mu_a; semisimple eigenvalue <=> mu_g = mu_a; simple eigenvalue <=> mu_a = 1` |
| 40 | `347cca60` | `Rule` | `Index of an Eigenvalue` | `ind(lambda) = smallest k with N((A - lambda*I)**k) = N((A - lambda*I)**(k+1)); equals size of the largest Jordan block for lambda; 1 <= ind <= mu_a` |
| 41 | `6d3c08b4` | `Rule` | `Generalized Eigenvector` | `x with (A - lambda*I)**k * x = 0 for some k >= 1 (x != 0); generalized eigenspace G_lambda = N((A - lambda*I)**n) has dimension mu_a(lambda)` |
| 42 | `10686234` | `Rule` | `Primary Decomposition` | `C**n = direct sum over lambda in sigma(A) of G_lambda; each G_lambda is A-invariant` |
| 43 | `ffa69464` | `Rule` | `Jordan Chain` | `x_1, ..., x_m with (A - lambda*I)*x_1 = 0 and (A - lambda*I)*x_(j+1) = x_j; a chain of length m gives a Jordan block J_m(lambda)` |
| 44 | `db910e17` | `Rule` | `Spectral Radius` | `rho(A) = max abs(lambda) over sigma(A); rho(A) <= norm(A) for every induced (and every consistent) norm` |
| 45 | `2a0a6d26` | `Rule` | `Gelfand Formula` | `rho(A) = lim_(k->inf) norm(A**k)**(1/k) for any matrix norm` |
| 46 | `9474900b` | `Rule` | `Convergent Matrix: A**k` | `0 as k -> inf <=> rho(A) < 1; sum_(k>=0) A**k converges (to (I - A)**(-1)) <=> rho(A) < 1` |
| 47 | `c1e59152` | `Rule` | `Numerical Range` | `W(A) = {x^H*A*x : norm(x)_2 = 1}; convex (Toeplitz-Hausdorff), contains sigma(A), equals the convex hull of sigma(A) when A is normal` |
| 48 | `e1b5e233` | `Rule` | `Numerical Radius` | `w(A) = max abs(W(A)); rho(A) <= w(A) <= norm(A)_2 and norm(A)_2/2 <= w(A); w(A) = norm(A)_2 if A is normal` |
| 49 | `e880ca04` | `Rule` | `Similarity Invariance: B = S**(-1)*A*S has the same characteristic polynomial, spectrum, multiplicities, trace, determinant and rank as A; eigenvectors map x` | `S**(-1)*x` |
| 50 | `1c1491c4` | `Rule` | `Eigenvalues of Transpose and Inverse` | `A**(-1) has eigenvalues 1/lambda (same eigenvectors); A**T has the same eigenvalues with the same multiplicities` |
| 51 | `00187ae0` | `Rule` | `Eigenvalues of Polynomials (Spectral Mapping)` | `sigma(p(A)) = {p(lambda) : lambda in sigma(A)} for any polynomial p, with multiplicities counted accordingly (eigenvalues of p(A) are p(lambda_i) listed with multiplicity)` |
| 52 | `20cec1ec` | `Rule` | `Eigenvalues of Shifts and Scalings` | `sigma(a*A + b*I) = a*sigma(A) + b; eigenvectors unchanged` |
| 53 | `2e85fc2a` | `Rule` | `Eigenvalues of Conjugate and Adjoint` | `sigma(conj(A)) = conj(sigma(A)); real A has eigenvalues in conjugate pairs with conjugate eigenvectors` |
| 54 | `7d743f0b` | `Rule` | `Product Spectrum` | `sigma(A*B) and sigma(B*A) agree except possibly for 0; same nonzero eigenvalues with the same algebraic multiplicities; if A and B are both square the full spectra agree` |
| 55 | `54c18477` | `Rule` | `Sylvester Determinant Identity` | `det(I_m + A*B) = det(I_n + B*A) for A in C**(m x n), B in C**(n x m)` |
| 56 | `bd8ffb88` | `Rule` | `Diagonalizability Criterion` | `A diagonalizable <=> C**n has a basis of eigenvectors <=> mu_g = mu_a for all eigenvalues <=> minimal polynomial has only simple roots` |
| 57 | `7946e231` | `Rule` | `Distinct Eigenvalues Sufficient` | `n distinct eigenvalues => A diagonalizable (converse false: A = I)` |
| 58 | `282a870f` | `Rule` | `Defective Matrix` | `not diagonalizable, i.e. mu_g(lambda) < mu_a(lambda) for some lambda; the set of diagonalizable matrices is dense in C**(n x n)` |
| 59 | `2409fdea` | `Rule` | `Eigenvalue Continuity` | `eigenvalues depend continuously on entries (as an unordered multiset); simple eigenvalues depend analytically on entries` |
| 60 | `481bf41b` | `Rule` | `Eigenvector Orthogonality (Normal)` | `for normal A, eigenvectors for distinct eigenvalues are orthogonal; left eigenvectors equal right eigenvectors (conjugated eigenvalue for A^H)` |
| 61 | `8a9dca52` | `Rule` | `Trace as Eigenvalue Sum` | `tr(A) = sum_i lambda_i (with algebraic multiplicity); tr(A**k) = sum_i lambda_i**k for every integer k >= 0` |
| 62 | `5e5ca140` | `Rule` | `Determinant as Eigenvalue Product` | `det(A) = prod_i lambda_i; A singular <=> 0 in sigma(A)` |
| 63 | `2aea9c23` | `Rule` | `Eigenvalue Bounds by Norms` | `abs(lambda) <= norm(A) for every induced norm; abs(lambda) <= sqrt(norm(A)_1 * norm(A)_inf)` |
| 64 | `9d028feb` | `Rule` | `Hirsch Bounds` | `abs(lambda) <= n * max_(ij) abs(A_(ij)); Re(lambda) in [lambda_min(H), lambda_max(H)] and Im(lambda) in [lambda_min(K/i), lambda_max(K/i)] where H = (A + A^H)/2, K = (A - A^H)/2 (Bendixson/Hirsch)` |
| 65 | `ffbec69b` | `Rule` | `Schur Inequality (Frobenius)` | `sum_i abs(lambda_i)**2 <= norm(A)_F**2 with equality <=> A normal` |
| 66 | `80ef5a36` | `Rule` | `Eigenvalue Sum of Squares` | `sum_i lambda_i**2 = tr(A**2) = sum_(ij) A_(ij)*A_(ji)` |
| 67 | `b2543fe3` | `Rule` | `Trace Inequality for Real Spectrum` | `if all lambda_i real then (tr A)**2 <= n * tr(A**2)` |
| 68 | `77a1b93c` | `Rule` | `Laguerre-Samuelson Bound` | `for real symmetric A with mean m = tr(A)/n and s**2 = (1/n)*sum (lambda_i - m)**2, every eigenvalue lies in [m - s*sqrt(n-1), m + s*sqrt(n-1)]` |


#### P03.C02 Characteristic Polynomial and Cayley-Hamilton  (leaves 69..101, 33 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 69 | `a49be753` | `Rule` | `Characteristic Polynomial Definition` | `p_A(t) = det(t*I - A) = t**n - c_1*t**(n-1) + c_2*t**(n-2) - ... + (-1)**n * c_n, monic of degree n` |
| 70 | `62fac0a7` | `Rule` | `Coefficients via Principal Minors` | `c_k = E_k(lambda_1, ..., lambda_n) = sum of all k x k principal minors of A (elementary symmetric polynomial of the eigenvalues); c_1 = tr(A), c_n = det(A)` |
| 71 | `5990cb4b` | `Rule` | `Vieta for Eigenvalues` | `p_A(t) = prod_i (t - lambda_i); sum lambda_i = c_1, sum_(i<j) lambda_i*lambda_j = c_2, prod lambda_i = c_n` |
| 72 | `1e9b1cc4` | `Rule` | `Newton Identities` | `k*c_k = sum_(j=1..k) (-1)**(j-1) * c_(k-j) * s_j with c_0 = 1 and power sums s_j = tr(A**j)` |
| 73 | `8f02a274` | `Rule` | `Faddeev-LeVerrier Algorithm` | `M_0 = 0, c_0 = 1; M_k = A*M_(k-1) + c_(k-1)*I, c_k = -tr(A*M_k)/k (for p_A(t) = sum_k c_k * t**(n-k)); O(n**4) flops; det(A) = (-1)**n * c_n and A**(-1) = -M_n/c_n` |
| 74 | `e5f745e8` | `Rule` | `2x2 Characteristic Polynomial` | `p_A(t) = t**2 - tr(A)*t + det(A); discriminant tr(A)**2 - 4*det(A) (real A: >0 two real, =0 repeated, <0 complex conjugate pair)` |
| 75 | `bbd26140` | `Rule` | `3x3 Characteristic Polynomial` | `p_A(t) = t**3 - tr(A)*t**2 + c_2*t - det(A), c_2 = (tr(A)**2 - tr(A**2))/2 = sum of the three 2x2 principal minors` |
| 76 | `edb4bbb8` | `Rule` | `4x4 Characteristic Polynomial` | `p_A(t) = t**4 - c_1*t**3 + c_2*t**2 - c_3*t + c_4, c_2 = (tr(A)**2 - tr(A**2))/2, c_3 = (tr(A)**3 - 3*tr(A)*tr(A**2) + 2*tr(A**3))/6` |
| 77 | `98c84bf4` | `Rule` | `Characteristic Polynomial of AB and BA` | `for A in C**(m x n), B in C**(n x m), t**n * p_(A*B)(t) = t**m * p_(B*A)(t) (m <= n gives p_(B*A)(t) = t**(n-m) * p_(A*B)(t))` |
| 78 | `14247d59` | `Rule` | `Characteristic Polynomial of Block Triangular` | `p_([A, B; 0, D])(t) = p_A(t)*p_D(t)` |
| 79 | `872f5ade` | `Rule` | `Characteristic Polynomial of Transpose` | `p_(A^T) = p_A; p_(A^H)(t) = conj(p_A(conj(t)))` |
| 80 | `4c7412e5` | `Rule` | `Characteristic Polynomial of Inverse` | `p_(A**(-1))(t) = (-t)**n / det(A) * p_A(1/t) (A invertible)` |
| 81 | `d627ffb4` | `Rule` | `Characteristic Polynomial of Power` | `p_(A**k)(t**k) = prod_(j=0..k-1) p_A(omega_k**j * t) up to sign, omega_k = e**(2*pi*i/k); eigenvalues of A**k are lambda_i**k` |
| 82 | `bf3eccb1` | `Rule` | `Cayley-Hamilton` | `p_A(A) = 0; hence A**n is a linear combination of I, A, ..., A**(n-1); for invertible A, A**(-1) is a polynomial in A of degree n-1 (obtained by solving p_A(A) = 0 for I)` |
| 83 | `72748474` | `Rule` | `Cayley-Hamilton 2x2 Consequence` | `A**2 = tr(A)*A - det(A)*I and A**(-1) = (tr(A)*I - A)/det(A)` |
| 84 | `84c429ac` | `Rule` | `Cayley-Hamilton 3x3 Consequence` | `A**3 - tr(A)*A**2 + c_2*A - det(A)*I = 0` |
| 85 | `a9df66c6` | `Rule` | `Minimal Polynomial` | `m_A = unique monic polynomial of least degree with m_A(A) = 0; m_A divides every polynomial annihilating A, in particular p_A` |
| 86 | `7960b38e` | `Rule` | `Minimal Polynomial from Jordan Form` | `m_A(t) = prod_lambda (t - lambda)**(ind(lambda)); same roots as p_A; deg m_A <= n` |
| 87 | `03ca39dc` | `Rule` | `Minimal Polynomial Characterizations` | `A diagonalizable <=> m_A has distinct roots; A = c*I <=> deg m_A = 1; deg m_A = n <=> A nonderogatory (cyclic) <=> every eigenvalue has mu_g = 1 <=> A is similar to a companion matrix` |
| 88 | `029ed3d0` | `Rule` | `Derogatory Matrix` | `mu_g(lambda) > 1 for some lambda; then m_A strictly divides p_A (e.g. A = I has m_A = t - 1, p_A = (t - 1)**n)` |
| 89 | `e3a46e45` | `Rule` | `Krylov Minimal Polynomial` | `for a vector b, the monic polynomial of least degree with m_(A,b)(A)*b = 0 divides m_A; its degree is the Krylov dimension dim span{b, A*b, A**2*b, ...}` |
| 90 | `6366ff51` | `Rule` | `Resultant Characterization: lambda is an eigenvalue of A <=> rank-deficiency of (A - lambda*I); two matrices share an eigenvalue <=> Res(p_A, p_B) = 0 <=> the Sylvester operator X` | `A*X - X*B has nontrivial kernel` |
| 91 | `ed340010` | `Rule` | `Eigenvalue Locus via Resolvent` | `(t*I - A)**(-1) = adj(t*I - A)/p_A(t) has poles exactly at sigma(A); residue at a semisimple lambda is the spectral projector P_lambda` |
| 92 | `3e645d2e` | `Rule` | `Resolvent Expansion` | `(t*I - A)**(-1) = sum_(k>=0) A**k / t**(k+1) for abs(t) > rho(A)` |
| 93 | `28f36d05` | `Rule` | `Spectral Projector (Riesz)` | `P_lambda = (1/(2*pi*i)) * contour integral over a small circle around lambda of (z*I - A)**(-1) dz; P_lambda**2 = P_lambda, sum_lambda P_lambda = I, A*P_lambda = P_lambda*A` |
| 94 | `a95afa3f` | `Rule` | `Spectral Decomposition (General)` | `A = sum_lambda (lambda*P_lambda + D_lambda) with D_lambda = (A - lambda*I)*P_lambda nilpotent, D_lambda**ind = 0; A diagonalizable <=> all D_lambda = 0` |
| 95 | `d00ffcbb` | `Rule` | `Eigenvector via Adjugate` | `if lambda is a simple eigenvalue then adj(lambda*I - A) = c * x*y^H with x right and y left eigenvector, c != 0, and any nonzero column of adj(lambda*I - A) is a right eigenvector` |
| 96 | `521d7d8d` | `Rule` | `Rank of Adjugate at Eigenvalue` | `rank adj(A - lambda*I) = 1 if mu_g(lambda) = 1 and mu_a >= 1, and 0 if mu_g(lambda) >= 2` |
| 97 | `68148fd6` | `Rule` | `Derivative of Characteristic Polynomial` | `p_A'(t) = sum_i p_(A_i)(t) = tr(adj(t*I - A)), A_i = A with row and column i removed; p_A'(lambda) = prod_(j != i) (lambda - lambda_j) at a simple root` |
| 98 | `bb936487` | `Rule` | `Eigenvalue Multiplicity from Derivatives` | `lambda has mu_a(lambda) = m <=> p_A(lambda) = p_A'(lambda) = ... = p_A^(m-1)(lambda) = 0 and p_A^(m)(lambda) != 0` |
| 99 | `0d147192` | `Rule` | `Discriminant of Characteristic Polynomial` | `disc(p_A) = prod_(i<j) (lambda_i - lambda_j)**2 = 0 <=> repeated eigenvalue; for real symmetric A it is a sum of squares of polynomials in the entries (Ilyushechkin)` |
| 100 | `5f7926f1` | `Rule` | `Integer Matrices` | `p_A has integer coefficients; eigenvalues are algebraic integers; rational eigenvalues of an integer matrix are integers (rational root theorem)` |
| 101 | `6edf273c` | `Rule` | `Companion Characteristic Link` | `every monic polynomial p is the characteristic and minimal polynomial of its companion matrix, so every algebraic number is an eigenvalue of an integer matrix` |


### Part P04 — EIGENVALUES OF STRUCTURED MATRIX FAMILIES (CLOSED FORMS)  (leaves 102..252)


#### P04.C01 Structured Families Table 1 (elementary, block, Toeplitz and circulant)  (leaves 102..161, 60 leaves)

| ord | key | kind | expression | eigenvalues / eigenvectors (closed form, conditions) |
|---:|:---|:---|:---|:---|
| | | | **Diagonal, triangular and block** | |
| 102 | `d5ddfa18` | `Row` | `diag(d_1, ..., d_n)` | `eigenvalues d_i with eigenvectors e_i; mu_g = mu_a` |
| 103 | `8bd83d4a` | `Row` | `Upper or lower triangular T` | `eigenvalues T_(ii) with multiplicity = number of repeats on the diagonal; diagonalizable iff mu_g = mu_a for each` |
| 104 | `9a6ad945` | `Row` | `Block diagonal diag(A_1, ..., A_k)` | `sigma = union of sigma(A_i); eigenvectors padded with zeros; p_A = prod p_(A_i)` |
| 105 | `ccb8fd5d` | `Row` | `Block triangular [A, B; 0, D]` | `sigma = sigma(A) union sigma(D) with multiplicities added (B arbitrary)` |
| 106 | `b5c926ac` | `Row` | `Scalar matrix c*I` | `single eigenvalue c, mu_a = mu_g = n; every vector is an eigenvector` |
| 107 | `bf8bbce6` | `Row` | `Zero matrix` | `eigenvalue 0 with mu_a = mu_g = n` |
| 108 | `88ac21c2` | `Row` | `Jordan block J_m(lambda) = lambda*I + N (N superdiagonal ones)` | `single eigenvalue lambda, mu_a = m, mu_g = 1, eigenvector e_1; minimal polynomial (t - lambda)**m` |
| 109 | `36189b77` | `Row` | `Power of Jordan block J_m(lambda)**k` | `single eigenvalue lambda**k; J_m(lambda)**k has entries C(k, j)*lambda**(k-j) on the j-th superdiagonal; for lambda != 0 and k >= 1 still one Jordan block` |
| 110 | `b60841cf` | `Row` | `Direct sum of Jordan blocks diag(J_(m_1)(lambda), ..., J_(m_r)(lambda))` | `eigenvalue lambda, mu_a = sum m_i, mu_g = r, index = max m_i` |
| 111 | `105ea7e5` | `Row` | `Companion matrix C(p), p(t) = t**n + a_(n-1)*t**(n-1) + ... + a_0 (last column -a_i or last row, either convention)` | `p_C = p, m_C = p (nonderogatory); mu_g = 1 for every eigenvalue; eigenvector (1, lambda, ..., lambda**(n-1))^T for the transposed/last-row convention` |
| 112 | `7f92e3d4` | `Row` | `Bidiagonal with diagonal a and superdiagonal b != 0` | `eigenvalue a, mu_a = n, mu_g = 1 (single Jordan block)` |
| 113 | `46469ea8` | `Row` | `Rank-one matrix u*v^T` | `eigenvalues v^T*u and 0 (multiplicity n-1); diagonalizable iff v^T*u != 0; if v^T*u = 0 it is nilpotent with N**2 = 0` |
| 114 | `bbf06590` | `Row` | `Nilpotent matrix N (N**k = 0)` | `all eigenvalues 0, p_N(t) = t**n, index of nilpotency <= n; Jordan blocks of sizes <= k` |
| 115 | `273c244e` | `Row` | `Idempotent matrix E (E**2 = E)` | `eigenvalues in {0, 1}; always diagonalizable; mu_a(1) = rank(E) = tr(E)` |
| 116 | `9c283146` | `Row` | `Involutory matrix S (S**2 = I)` | `eigenvalues in {+1, -1}; diagonalizable; tr(S) = (mult of +1) - (mult of -1)` |
| 117 | `92af6a8e` | `Row` | `Matrix with A**k = I` | `eigenvalues are k-th roots of unity, diagonalizable (minimal polynomial divides t**k - 1 with distinct roots)` |
| 118 | `0d203b00` | `Row` | `Matrix with A**2 = -I` | `eigenvalues +-i; real such A has even n and is a complex structure (similar to [0, -I; I, 0])` |
| 119 | `387e3044` | `Row` | `Matrix with all row sums equal to r` | `r is an eigenvalue with eigenvector 1 = (1, ..., 1)^T` |
| 120 | `9f175c07` | `Row` | `Matrix with all column sums equal to c` | `c is an eigenvalue with left eigenvector 1^T` |
| 121 | `c4d12dea` | `Row` | `All-ones matrix J = 1*1^T` | `eigenvalues n (eigenvector 1) and 0 (multiplicity n-1)` |
| 122 | `0e9462f0` | `Row` | `a*I + b*J` | `eigenvalues a + n*b (once, eigenvector 1) and a (n-1 times)` |
| 123 | `ae3eda0d` | `Row` | `Matrix (a - b)*I + b*J (equicorrelation, a on diagonal, b off diagonal)` | `eigenvalues a + (n-1)*b once and a - b with multiplicity n-1; positive definite iff -1/(n-1) < b/a < 1 for a > 0` |
| | | | **Tridiagonal Toeplitz families** | |
| 124 | `c45b0643` | `Row` | `Symmetric tridiagonal Toeplitz tridiag(b, a, b)` | `lambda_k = a + 2*b*cos(k*pi/(n+1)), k = 1..n; eigenvector v_j = sin(j*k*pi/(n+1))` |
| 125 | `73cf16e4` | `Row` | `Nonsymmetric tridiagonal Toeplitz (subdiagonal c, diagonal a, superdiagonal b), b*c != 0` | `lambda_k = a + 2*sqrt(b*c)*cos(k*pi/(n+1)), k = 1..n; eigenvector v_j = (c/b)**(j/2) * sin(j*k*pi/(n+1)); real iff b*c > 0` |
| 126 | `51aab79a` | `Row` | `1D discrete Laplacian (Dirichlet) tridiag(-1, 2, -1)` | `lambda_k = 2 - 2*cos(k*pi/(n+1)) = 4*sin**2(k*pi/(2*(n+1))), k = 1..n; in (0, 4); cond_2 ~ 4*(n+1)**2/pi**2` |
| 127 | `b729f769` | `Row` | `Discrete Laplacian with Neumann ends (corner diagonal entries 1)` | `lambda_k = 2 - 2*cos(k*pi/n), k = 0..n-1; eigenvector cos((j - 1/2)*k*pi/n); zero eigenvalue with eigenvector 1` |
| 128 | `9ef36940` | `Row` | `tridiag(1, 0, 1) with A_(11) = 1 (one modified corner)` | `lambda_k = 2*cos((2*k - 1)*pi/(2*n + 1)), k = 1..n` |
| 129 | `ad024155` | `Row` | `tridiag(1, 0, 1) with A_(11) = A_(nn) = 1` | `lambda_k = 2*cos((k - 1)*pi/n), k = 1..n` |
| 130 | `404e0529` | `Row` | `Periodic tridiagonal circulant (corners b, entries b, a, b)` | `lambda_k = a + 2*b*cos(2*pi*k/n), k = 0..n-1; eigenvectors Fourier modes; double eigenvalues for 0 < k < n/2` |
| 131 | `c4d552ad` | `Row` | `Antiperiodic tridiagonal (corner entries -b)` | `lambda_k = a + 2*b*cos((2*k + 1)*pi/n), k = 0..n-1` |
| 132 | `cb924f34` | `Row` | `Second-difference with Dirichlet-Neumann ends tridiag(-1, 2, -1) with A_(nn) = 1` | `lambda_k = 2 - 2*cos((2*k - 1)*pi/(2*n + 1)), k = 1..n` |
| 133 | `4240171f` | `Row` | `2D discrete Laplacian (5-point, Dirichlet, n x n grid, N = n**2)` | `lambda_(jk) = 4 - 2*cos(j*pi/(n+1)) - 2*cos(k*pi/(n+1)), j, k = 1..n; eigenvector sin(j*pi*x)*sin(k*pi*y) sampled on the grid; Kronecker sum T kron I + I kron T` |
| 134 | `493a7958` | `Row` | `3D discrete Laplacian (7-point, Dirichlet, n**3 grid)` | `lambda_(ijk) = 6 - 2*cos(i*pi/(n+1)) - 2*cos(j*pi/(n+1)) - 2*cos(k*pi/(n+1))` |
| | | | **Circulant, Toeplitz, Hankel** | |
| 135 | `40806817` | `Row` | `Circulant C(c_0, ..., c_(n-1)) (C_(jk) = c_((k-j) mod n))` | `lambda_k = sum_(j=0..n-1) c_j * w**(j*k), w = e**(2*pi*i/n), k = 0..n-1; eigenvector v_k = (1, w**k, ..., w**((n-1)*k))^T / sqrt(n); C normal` |
| 136 | `d112f706` | `Row` | `Cyclic shift (forward) S: S*e_j = e_(j+1 mod n)` | `eigenvalues w**k, k = 0..n-1 (all n-th roots of unity, simple), eigenvectors Fourier modes; characteristic polynomial t**n - 1` |
| 137 | `5de622bf` | `Row` | `Symmetric circulant (c_j = c_(n-j))` | `lambda_k = c_0 + sum_(j=1..n-1) c_j*cos(2*pi*j*k/n), real; lambda_k = lambda_(n-k)` |
| 138 | `d8a329bf` | `Row` | `Anticirculant / negacirculant (corner entries -c)` | `eigenvalues sum_j c_j*(e**(i*pi*(2*k+1)/n))**j, k = 0..n-1; roots-of-(-1) analog of circulant` |
| 139 | `dfbed5bb` | `Row` | `Block circulant with blocks A_0, ..., A_(m-1)` | `sigma = union over k of sigma(sum_j A_j * w**(j*k)), w = e**(2*pi*i/m)` |
| 140 | `c9e8208d` | `Row` | `Circulant matrix of (1, 1, 0, ..., 0) = I + S` | `eigenvalues 1 + w**k, with abs value 2*abs(cos(pi*k/n)); singular iff n even` |
| 141 | `88783fe8` | `Row` | `Toeplitz matrix T_n(f) with symbol f(theta) = sum_k t_k e**(i*k*theta) real` | `Hermitian T_n; eigenvalues in (ess inf f, ess sup f) (Szego); distribution of eigenvalues follows f (first Szego theorem: (1/n)*sum F(lambda_j) -> (1/(2*pi))*integral(0..2*pi) F(f(theta)) dtheta)` |
| 142 | `5d511ae2` | `Row` | `Hankel matrix H = (h_(i+j)) real symmetric` | `real eigenvalues; Hankel operators are compact when the symbol is continuous (Hartman); singular values of Hilbert Hankel operator fill [0, pi]` |
| 143 | `35b6df2c` | `Row` | `Exchange (flip) matrix J_n (ones on antidiagonal)` | `J**2 = I, eigenvalues +1 with multiplicity ceil(n/2) and -1 with multiplicity floor(n/2); eigenvectors symmetric / antisymmetric vectors` |
| 144 | `f8010588` | `Row` | `Persymmetric and centrosymmetric matrices` | `spectrum splits into eigenvalues of two half-size blocks (symmetric and skew-symmetric modes)` |
| | | | **Unitary and orthogonal families** | |
| 145 | `56e9464c` | `Row` | `Hadamard matrix (Sylvester construction, symmetric, size n = 2**k, k >= 1)` | `eigenvalues +sqrt(n) and -sqrt(n), each with multiplicity n/2; H**2 = n*I` |
| 146 | `0d8b1aaf` | `Row` | `General real Hadamard matrix H (H*H^T = n*I)` | `singular values all sqrt(n); eigenvalues have abs value sqrt(n)` |
| 147 | `76aa01b8` | `Row` | `Unitary DFT matrix F_n = (w**(j*k))/sqrt(n), w = e**(-2*pi*i/n)` | `F**4 = I, eigenvalues in {1, -1, -i, i}; multiplicities of (1, -1, -i, i) are (floor(n/4) + 1, floor((n+2)/4), floor((n+1)/4), floor((n-1)/4)); Hermite functions are eigenfunctions of the continuous transform` |
| 148 | `8aa5d5d0` | `Row` | `Permutation matrix with cycle lengths l_1, ..., l_r` | `eigenvalues = union over cycles of the l_i-th roots of unity; eigenvalue 1 has multiplicity r (number of cycles); always diagonalizable; p(t) = prod (t**(l_i) - 1)` |
| 149 | `11820eb0` | `Row` | `Transposition (swap) permutation` | `eigenvalues +1 (n - 1 times) and -1 (once)` |
| 150 | `a7b39282` | `Row` | `Rotation R(theta) in the plane` | `eigenvalues e**(+-i*theta) with eigenvectors (1, -+i)^T/sqrt(2); real-diagonalizable only for theta in {0, pi}` |
| 151 | `00ebe7ee` | `Row` | `Rotation in R**3 about unit axis u by angle theta` | `eigenvalues 1 (eigenvector u), e**(+-i*theta); tr = 1 + 2*cos(theta) so theta = arccos((tr(R) - 1)/2)` |
| 152 | `9d9a33d1` | `Row` | `General orthogonal Q in R**(n x n)` | `eigenvalues come in conjugate pairs on the unit circle plus +-1; det(Q) = (-1)**(mult of -1); real normal form blockdiag(R(theta_1), ..., R(theta_k), +-1)` |
| 153 | `e84204be` | `Row` | `Givens rotation G(i, j, theta)` | `eigenvalues e**(+-i*theta) (block on the i, j plane) and 1 with multiplicity n - 2` |
| 154 | `0acb5852` | `Row` | `Householder reflector H = I - 2*v*v^H/(v^H*v)` | `eigenvalue -1 (eigenvector v) once and +1 (n - 1 times, eigenspace v perp); det(H) = -1` |
| 155 | `10800293` | `Row` | `Generalized Householder I - (1 - tau)*v*v^H/(v^H*v), abs(tau) = 1` | `eigenvalue tau (eigenvector v) and 1 (n - 1 times); unitary` |
| 156 | `b7cbb991` | `Row` | `Reflection through a subspace (2P - I, P orthogonal projection)` | `eigenvalue +1 on range(P), -1 on its orthogonal complement` |
| 157 | `7be275c6` | `Row` | `Orthogonal projection P onto subspace of dimension r` | `eigenvalues 1 (multiplicity r) and 0 (multiplicity n - r); eigenspaces range(P) and null(P); tr(P) = r` |
| 158 | `0cfc2364` | `Row` | `Oblique projection E (E**2 = E, E != E^H)` | `eigenvalues 0 and 1, diagonalizable, but eigenvectors not orthogonal; norm(E)_2 = 1/sin(theta) with theta the minimal angle between range(E) and null(E) (E != 0, I)` |
| 159 | `472d5591` | `Row` | `Quaternion left-multiplication matrix of unit quaternion q = a + b*i + c*j + d*k (4x4 real)` | `eigenvalues a +- i*sqrt(b**2 + c**2 + d**2), each double (a = cos(theta), so e**(+-i*theta))` |
| 160 | `11cf840d` | `Row` | `Cayley transform (I - S)*(I + S)**(-1) of real skew S` | `orthogonal, eigenvalues (1 - i*b)/(1 + i*b) = e**(-2*i*arctan(b)) for eigenvalues i*b of S` |
| 161 | `53ffb8f5` | `Row` | `Matrix exponential e**A` | `eigenvalues e**(lambda_i); eigenvectors of A; det = e**(tr A); e**A is normal iff A is normal` |


#### P04.C02 Structured Families Table 2 (named matrices, updates, Markov, graphs, products)  (leaves 162..252, 91 leaves)

| ord | key | kind | expression | eigenvalues / spectral structure (closed form, conditions) |
|---:|:---|:---|:---|:---|
| | | | **Named dense matrices** | |
| 162 | `1058fd96` | `Row` | `Hilbert matrix H_n = (1/(i + j - 1))` | `symmetric positive definite, all eigenvalues in (0, pi) with lambda_max -> pi (Hilbert inequality, infinite Hilbert matrix has spectrum [0, pi], norm pi); lambda_min decays like (1 + sqrt(2))**(-4*n) up to polynomial factors` |
| 163 | `4a065290` | `Row` | `Hilbert matrix condition number` | `kappa_2(H_n) ~ (1 + sqrt(2))**(4*n + 4) / (2**(15/4) * sqrt(pi*n)) as n -> inf (about e**(3.525*n)); H_n**(-1) has integer entries` |
| 164 | `1725f7a6` | `Row` | `Pascal matrix P_n = (C(i + j - 2, i - 1)) symmetric` | `det = 1, P = L*L^T with L lower triangular Pascal; spectrum closed under lambda -> 1/lambda (P similar to P**(-1)); p_P palindromic (reciprocal)` |
| 165 | `721f6844` | `Row` | `Lower triangular Pascal matrix L (C(i - 1, j - 1))` | `all eigenvalues 1, single Jordan block (nonderogatory); L**(-1) has entries (-1)**(i-j)*C(i - 1, j - 1)` |
| 166 | `8455ac8a` | `Row` | `Cauchy matrix C_(ij) = 1/(x_i + y_j) with x_i = y_i > 0 distinct` | `symmetric positive definite (all eigenvalues > 0) ; det = prod_(i<j) (x_j - x_i)*(y_j - y_i) / prod_(i,j) (x_i + y_j)` |
| 167 | `d327ccac` | `Row` | `Vandermonde matrix V = (x_i**(j-1))` | `nonsingular iff x_i distinct; for nodes on the unit circle (roots of unity) V/sqrt(n) = DFT is unitary; real node Vandermonde matrices are exponentially ill-conditioned` |
| 168 | `b6734efc` | `Row` | `Kac-Murdock-Szego matrix K_(ij) = rho**abs(i - j), abs(rho) < 1` | `SPD, det = (1 - rho**2)**(n-1); K**(-1) = (1/(1 - rho**2))*tridiag(-rho, 1 + rho**2, -rho) with corner diagonal entries 1; eigenvalues lambda_k = (1 - rho**2)/(1 - 2*rho*cos(theta_k) + rho**2) with theta_k the n roots in (0, pi) of sin((n+1)*theta) - 2*rho*sin(n*theta) + rho**2*sin((n-1)*theta) = 0; all in ((1 - abs(rho))/(1 + abs(rho)), (1 + abs(rho))/(1 - abs(rho)))` |
| 169 | `0679d657` | `Row` | `Min matrix M_(ij) = min(i, j)` | `eigenvalues lambda_k = 1/(4*sin**2((2*k - 1)*pi/(2*(2*n + 1)))) = 1/(2 - 2*cos((2*k - 1)*pi/(2*n + 1))), k = 1..n (inverse of tridiag(-1, 2, -1) with last corner 1)` |
| 170 | `0bb06688` | `Row` | `Matrix min(i, j) inverse` | `tridiag(-1, 2, -1) with A_(nn) = 1; this is the covariance of Brownian motion at integer times` |
| 171 | `fe001f4f` | `Row` | `Brownian bridge covariance C_(ij) = (min(i, j) - i*j/(n+1))/(n+1) (times s_i = i/(n+1))` | `C = T**(-1)/(n+1) with T = tridiag(-1, 2, -1); eigenvalues 1/((n+1)*(2 - 2*cos(k*pi/(n+1)))), k = 1..n` |
| 172 | `690a2ac6` | `Row` | `Frank matrix` | `eigenvalues come in reciprocal pairs and are real positive; the smallest are ill-conditioned (standard test for eigensolvers)` |
| 173 | `81e8e457` | `Row` | `Wilkinson W_n^+ (symmetric tridiagonal, off-diagonals 1, diagonal abs(i - (n+1)/2))` | `eigenvalues occur in extremely close pairs at the top of the spectrum, a standard test case for tridiagonal eigensolvers` |
| 174 | `96ebe062` | `Row` | `Jordan-Wielandt matrix [0, A; A^H, 0]` | `eigenvalues +-sigma_i(A) and 0 with multiplicity abs(m - n); links SVD to Hermitian eigenproblem` |
| 175 | `87c62fed` | `Row` | `Gram matrix G = X^H*X` | `Hermitian PSD, eigenvalues sigma_i(X)**2 (plus zeros); nonzero eigenvalues equal those of X*X^H` |
| 176 | `82f299e2` | `Row` | `Normal-equation matrix A^T*A` | `SPD iff A has full column rank; kappa_2(A^T*A) = kappa_2(A)**2` |
| | | | **Rank-one updates, arrowhead, bordered** | |
| 177 | `22993dbc` | `Row` | `Identity plus rank one I + u*v^H` | `eigenvalues 1 + v^H*u (eigenvector u) and 1 (multiplicity n - 1); det = 1 + v^H*u` |
| 178 | `2f6758ab` | `Row` | `Diagonal plus rank-one D + rho*z*z^T (rho != 0, d_i distinct, z_i != 0)` | `eigenvalues are the n roots of the secular equation 1 + rho*sum_i z_i**2/(d_i - lambda) = 0; eigenvector (D - lambda*I)**(-1)*z; for rho > 0 they strictly interlace d_1 < lambda_1 < d_2 < ... < d_n < lambda_n` |
| 179 | `c37ec166` | `Row` | `Rank-one update A + rho*u*u^T (A symmetric, rho > 0)` | `eigenvalues interlace: lambda_k(A) <= lambda_k(A + rho*u*u^T) <= lambda_(k+1)(A) (k < n, ascending order); sum of shifts = rho*norm(u)**2` |
| 180 | `739eae37` | `Row` | `Arrowhead matrix [diag(d), z; z^T, alpha] (d_i distinct, z_i != 0)` | `eigenvalues are the n + 1 roots of alpha - lambda - sum_i z_i**2/(d_i - lambda) = 0, which interlace the d_i` |
| 181 | `44a84fdb` | `Row` | `Bordered matrix [A, b; b^T, c] (A symmetric n x n)` | `eigenvalues interlace those of A (Cauchy); roots of c - lambda - b^T*(A - lambda*I)**(-1)*b = 0 outside sigma(A)` |
| 182 | `87323cd0` | `Row` | `Block matrix [0, B; B^H, 0]` | `eigenvalues +-sigma_i(B), 0 with multiplicity abs(m - n)` |
| 183 | `85dd1afa` | `Row` | `Block matrix [A, B; B, A]` | `sigma = sigma(A + B) union sigma(A - B)` |
| 184 | `472d0f77` | `Row` | `Block matrix [A, B; -B, A] (real A, B)` | `sigma = sigma(A + i*B) union sigma(A - i*B)` |
| 185 | `77fe8904` | `Row` | `Schur complement determinant criterion` | `lambda in sigma([A, B; C, D]) off sigma(A) iff det(D - lambda*I - C*(A - lambda*I)**(-1)*B) = 0` |
| 186 | `4ef51858` | `Row` | `Matrix I - 2*P with P orthogonal projection` | `eigenvalues -1 (on range P) and +1 (on null P); a reflection` |
| 187 | `a66462cd` | `Row` | `Fixed-rank structure: A = B*C with B in C**(n x r), C in C**(r x n)` | `at most r nonzero eigenvalues, equal to eigenvalues of C*B (r x r)` |
| 188 | `e34df3fe` | `Row` | `Eigenvalues of A + t*I and exponentials` | `e**(t*A) has eigenvalues e**(t*lambda_i); (I - t*A)**(-1) has 1/(1 - t*lambda_i) when t*lambda_i != 1` |
| | | | **Stochastic and nonnegative matrices** | |
| 189 | `d7861549` | `Row` | `Row-stochastic matrix P (P >= 0, P*1 = 1)` | `rho(P) = 1, eigenvalue 1 with eigenvector 1; all eigenvalues lie in the closed unit disc; left Perron vector pi (stationary distribution)` |
| 190 | `f8f0d5d9` | `Row` | `Irreducible stochastic matrix` | `eigenvalue 1 is simple; unique stationary distribution pi > 0; the peripheral eigenvalues are the h-th roots of unity where h is the period` |
| 191 | `2ee9720d` | `Row` | `Primitive stochastic matrix (irreducible, aperiodic)` | `1 is the unique eigenvalue of modulus 1; P**k -> 1*pi^T geometrically with rate abs(lambda_2)**k` |
| 192 | `68c6b9a8` | `Row` | `Reducible stochastic matrix` | `eigenvalue 1 has multiplicity equal to the number of closed communicating classes; spectrum is the union over classes (Frobenius normal form)` |
| 193 | `ef279ab4` | `Row` | `Doubly stochastic matrix` | `eigenvalues in the unit disc with 1 having eigenvector 1; uniform distribution is stationary; Birkhoff: convex hull of permutation matrices` |
| 194 | `041338fa` | `Row` | `Reversible Markov chain (pi_i*P_ij = pi_j*P_ji)` | `P is similar to the symmetric matrix D**(1/2)*P*D**(-1/2) (D = diag(pi)), so all eigenvalues are real in [-1, 1]` |
| 195 | `d7c9b266` | `Row` | `Lazy chain (I + P)/2` | `eigenvalues (1 + lambda_i)/2 in [0, 1] for reversible P; no negative eigenvalues` |
| 196 | `61bdce52` | `Row` | `Random walk on d-regular graph P = A/d` | `eigenvalues lambda_i(A)/d; spectral gap 1 - lambda_2(A)/d` |
| 197 | `4533d7b8` | `Row` | `Birth-death chain (tridiagonal P with positive off-diagonals)` | `reversible; eigenvalues real and simple, in [-1, 1]` |
| 198 | `0ad8187d` | `Row` | `Two-state chain [1 - a, a; b, 1 - b]` | `eigenvalues 1 and 1 - a - b; stationary distribution (b, a)/(a + b); P**k -> 1*pi^T at rate abs(1 - a - b)**k` |
| 199 | `a7600cc4` | `Row` | `Random walk on cycle C_n (steps +-1 with prob 1/2)` | `eigenvalues cos(2*pi*k/n), k = 0..n-1; relaxation time ~ n**2/(2*pi**2)` |
| 200 | `0bf01186` | `Row` | `Ehrenfest urn / random walk on hypercube (d bits)` | `eigenvalues 1 - 2*j/d with multiplicity C(d, j), j = 0..d (for the simple hypercube walk with one coordinate flip per step)` |
| 201 | `166fdc54` | `Row` | `Top-to-random shuffle chain` | `eigenvalues j/n for j = 0..n-2 and 1, with multiplicity of j/n equal to the number of permutations of n with exactly j fixed points` |
| 202 | `452e8aac` | `Row` | `Generator (rate) matrix Q of a CTMC (Q*1 = 0, off-diagonal >= 0)` | `eigenvalues have Re(lambda) <= 0; 0 is an eigenvalue with eigenvector 1; e**(t*Q) is stochastic` |
| 203 | `23343036` | `Row` | `Metzler matrix (off-diagonal >= 0)` | `spectral abscissa alpha(A) = max Re(lambda) is itself a real eigenvalue with a nonnegative eigenvector` |
| 204 | `fcd356e9` | `Row` | `Nonnegative irreducible matrix A` | `Perron root rho(A) > 0 is a simple eigenvalue with a positive eigenvector; the only eigenvector that is nonnegative (up to scale)` |
| 205 | `e646b9f9` | `Row` | `Nonnegative matrix with period h` | `spectrum is invariant under rotation by 2*pi/h; exactly h eigenvalues of modulus rho(A), namely rho(A)*e**(2*pi*i*k/h)` |
| 206 | `0ba335bb` | `Row` | `M-matrix A = s*I - B (B >= 0, s >= rho(B))` | `eigenvalues have Re(lambda) >= s - rho(B) >= 0; nonsingular M-matrix iff s > rho(B) iff all eigenvalues have positive real part iff A**(-1) >= 0` |
| | | | **Graph spectra: adjacency A and Laplacian L = D - A** | |
| 207 | `0b681b57` | `Row` | `Path P_n adjacency` | `lambda_k = 2*cos(k*pi/(n+1)), k = 1..n; eigenvector sin(j*k*pi/(n+1)); bipartite, spectrum symmetric about 0` |
| 208 | `b64fe508` | `Row` | `Path P_n Laplacian` | `mu_k = 2 - 2*cos(k*pi/n), k = 0..n-1; Fiedler value 2 - 2*cos(pi/n) ~ pi**2/n**2` |
| 209 | `690c905b` | `Row` | `Cycle C_n adjacency` | `lambda_k = 2*cos(2*pi*k/n), k = 0..n-1` |
| 210 | `ceb73ffc` | `Row` | `Cycle C_n Laplacian` | `mu_k = 2 - 2*cos(2*pi*k/n) = 4*sin**2(pi*k/n), k = 0..n-1; algebraic connectivity 2 - 2*cos(2*pi/n)` |
| 211 | `5863cfa0` | `Row` | `Complete graph K_n adjacency` | `n - 1 (once) and -1 (multiplicity n - 1)` |
| 212 | `5c53f41f` | `Row` | `Complete graph K_n Laplacian` | `0 (once) and n (multiplicity n - 1)` |
| 213 | `7806e60f` | `Row` | `Star K_(1, n-1) adjacency` | `+-sqrt(n - 1) and 0 (multiplicity n - 2)` |
| 214 | `2f0872f0` | `Row` | `Star K_(1, n-1) Laplacian` | `0, 1 (multiplicity n - 2), n` |
| 215 | `58c783fe` | `Row` | `Complete bipartite K_(a, b) adjacency` | `+-sqrt(a*b) and 0 (multiplicity a + b - 2)` |
| 216 | `99070b2d` | `Row` | `Complete bipartite K_(a, b) Laplacian` | `0, a (multiplicity b - 1), b (multiplicity a - 1), a + b` |
| 217 | `d416da5b` | `Row` | `Complete multipartite / Turan-type regular K_(m*s) with m parts of size s` | `adjacency (m - 1)*s (once), 0 (m*(s - 1) times), -s (m - 1 times)` |
| 218 | `f88f7682` | `Row` | `Hypercube Q_d adjacency` | `d - 2*j with multiplicity C(d, j), j = 0..d; eigenvector (-1)**(x . S) indexed by subsets S` |
| 219 | `f4580131` | `Row` | `Hypercube Q_d Laplacian` | `2*j with multiplicity C(d, j), j = 0..d; algebraic connectivity 2` |
| 220 | `cadc1fcb` | `Row` | `Petersen graph adjacency` | `3 (mult 1), 1 (mult 5), -2 (mult 4); strongly regular srg(10, 3, 0, 1)` |
| 221 | `9792176c` | `Row` | `Petersen graph Laplacian` | `0 (mult 1), 2 (mult 5), 5 (mult 4)` |
| 222 | `4ceaf1a6` | `Row` | `Cartesian product G square H` | `adjacency eigenvalues lambda_i(G) + mu_j(H); Laplacian eigenvalues likewise; A = A_G kron I + I kron A_H` |
| 223 | `1432f4a3` | `Row` | `Grid graph P_m square P_n` | `adjacency 2*cos(j*pi/(m+1)) + 2*cos(k*pi/(n+1)); Laplacian (2 - 2*cos(j*pi/m)) + (2 - 2*cos(k*pi/n)), j = 0..m-1, k = 0..n-1` |
| 224 | `8a673ed8` | `Row` | `Torus graph C_m square C_n` | `adjacency 2*cos(2*pi*j/m) + 2*cos(2*pi*k/n); Laplacian 4 - 2*cos(2*pi*j/m) - 2*cos(2*pi*k/n)` |
| 225 | `c3dea7ef` | `Row` | `Tensor (categorical) product G x H` | `adjacency eigenvalues lambda_i(G)*mu_j(H)` |
| 226 | `54c82d75` | `Row` | `Strong product G boxtimes H` | `adjacency (lambda_i + 1)*(mu_j + 1) - 1` |
| 227 | `9dc9eb0c` | `Row` | `Complement of regular graph G (degree k, n vertices)` | `adjacency eigenvalues n - k - 1 (eigenvector 1) and -1 - lambda_i(G) for the other eigenvalues` |
| 228 | `36119880` | `Row` | `Line graph of d-regular graph G (n vertices)` | `adjacency eigenvalues lambda_i(G) + d - 2 and -2 (multiplicity m - n for m edges, if m > n)` |
| 229 | `d51be84e` | `Row` | `Cayley graph of abelian group with generating set S = -S` | `eigenvalues sum_(s in S) chi(s) over the characters chi of the group; cycle (Z_n, S = {+-1}) gives 2*cos(2*pi*k/n); hypercube (Z_2**d, S = unit vectors) gives d - 2*abs(x) for x of Hamming weight abs(x)` |
| 230 | `2642f1f3` | `Row` | `Strongly regular graph srg(n, k, a, c)` | `adjacency eigenvalues k and the two roots theta of theta**2 - (a - c)*theta - (k - c) = 0` |
| 231 | `da49d3d5` | `Row` | `Paley graph on q = 1 mod 4 prime power vertices` | `srg(q, (q-1)/2, (q-5)/4, (q-1)/4), eigenvalues (q - 1)/2 (once) and (-1 +- sqrt(q))/2 each with multiplicity (q - 1)/2` |
| 232 | `a077e3f7` | `Row` | `Regular graph, Laplacian vs adjacency` | `for d-regular G, L = d*I - A so mu_i = d - lambda_i with the same eigenvectors; normalized Laplacian eigenvalues 1 - lambda_i/d` |
| 233 | `0b27185b` | `Row` | `Graph Laplacian general facts` | `L PSD, 0 = mu_1 <= ... <= mu_n <= 2*d_max; multiplicity of 0 = number of connected components; mu_n <= n; sum mu_i = 2*abs(E)` |
| 234 | `cc7b6901` | `Row` | `Matrix-tree theorem` | `number of spanning trees tau(G) = (1/n)*prod_(i=2..n) mu_i = det of any (n-1)x(n-1) principal minor of L` |
| 235 | `afca5b0b` | `Row` | `Normalized Laplacian L_sym = I - D**(-1/2)*A*D**(-1/2)` | `eigenvalues in [0, 2]; 2 attained iff a bipartite component; same spectrum as I - D**(-1)*A (random-walk Laplacian)` |
| 236 | `a1fcf299` | `Row` | `Bipartite graph adjacency` | `spectrum symmetric about 0 (A = [0, B; B^T, 0]); eigenvalues +-sigma_i(B)` |
| 237 | `d6deb38b` | `Row` | `Largest adjacency eigenvalue bounds` | `average degree <= lambda_1 <= d_max; for connected G, lambda_1 = d_max iff G regular; lambda_1 >= sqrt(d_max)` |
| 238 | `11c4413d` | `Row` | `Number of closed walks` | `tr(A**k) = sum_i lambda_i**k; tr(A**3) = 6*(number of triangles)` |
| 239 | `3270bac2` | `Row` | `Hoffman chromatic bound` | `chi(G) >= 1 - lambda_1/lambda_n for graphs with at least one edge` |
| 240 | `cddfc303` | `Row` | `Hoffman ratio (independence) bound for d-regular G` | `alpha(G) <= n*(-lambda_n)/(d - lambda_n)` |
| 241 | `106d11b9` | `Row` | `Expander mixing lemma (d-regular, lambda = max(abs(lambda_2), abs(lambda_n)))` | `abs(e(S, T) - d*abs(S)*abs(T)/n) <= lambda*sqrt(abs(S)*abs(T))` |
| 242 | `695f813b` | `Row` | `Alon-Boppana / Ramanujan` | `lambda_2 >= 2*sqrt(d - 1) - o(1) for d-regular graphs of growing size; Ramanujan graph has abs(lambda) <= 2*sqrt(d - 1) for all nontrivial lambda` |
| | | | **Kronecker product and sum** | |
| 243 | `5ee2e4ab` | `Row` | `Kronecker product A kron B` | `eigenvalues lambda_i(A)*mu_j(B), eigenvectors x_i kron y_j (A is m x m, B is n x n); tr = tr(A)*tr(B), det = det(A)**n*det(B)**m` |
| 244 | `1b28ecff` | `Row` | `Kronecker sum A kron I_n + I_m kron B` | `eigenvalues lambda_i + mu_j with eigenvectors x_i kron y_j; e**(A kron I + I kron B) = e**A kron e**B` |
| 245 | `75a111ed` | `Row` | `Kronecker product of unitary / Hermitian` | `stays unitary / Hermitian; singular values multiply` |
| 246 | `09834a1d` | `Row` | `Hadamard (entrywise) product A o B, A and B Hermitian PSD` | `A o B is PSD (Schur product); lambda_min(A o B) >= lambda_min(A)*min_i B_(ii) and lambda_max(A o B) <= lambda_max(A)*max_i B_(ii)` |
| 247 | `d28732f1` | `Row` | `Sylvester operator X -> A*X + X*B` | `eigenvalues lambda_i(A) + mu_j(B) (it is the Kronecker sum I kron A + B^T kron I on vec(X))` |
| 248 | `914493b9` | `Row` | `Lyapunov operator X -> A*X + X*A^H` | `eigenvalues lambda_i + conj(lambda_j); invertible iff no pair with lambda_i + conj(lambda_j) = 0` |
| 249 | `3e6aab7d` | `Row` | `Commutator operator ad_A: X -> A*X - X*A` | `eigenvalues lambda_i - lambda_j (n**2 of them); 0 has multiplicity at least n; kernel is the centralizer of A` |
| 250 | `d43303b9` | `Row` | `Symmetric square (second compound / Sym**2)` | `eigenvalues lambda_i*lambda_j, i <= j (n*(n+1)/2 of them)` |
| 251 | `dbdd95e6` | `Row` | `k-th compound matrix C_k(A)` | `eigenvalues prod_(i in I) lambda_i over k-subsets I (C(n, k) of them); det(C_k(A)) = det(A)**C(n-1, k-1); C_2(A) is the exterior square` |
| 252 | `fc7188cb` | `Row` | `Adjugate matrix` | `eigenvalues prod_(j != i) lambda_j = det(A)/lambda_i (when lambda_i != 0)` |


### Part P05 — SPECTRAL THEOREMS, CANONICAL FORMS & DEFINITENESS  (leaves 253..358)


#### P05.C01 Spectral Theorems and Normal Matrices  (leaves 253..290, 38 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 253 | `69fe3247` | `Rule` | `Normal Matrix Characterizations` | `A*A^H = A^H*A <=> A = U*Lambda*U^H with U unitary <=> A has an orthonormal eigenbasis <=> norm(A*x)_2 = norm(A^H*x)_2 for all x <=> sum abs(lambda_i)**2 = norm(A)_F**2 <=> A^H = p(A) for some polynomial p` |
| 254 | `f431a310` | `Rule` | `Real Symmetric Spectral Theorem` | `A = A^T in R**(n x n) => A = Q*Lambda*Q^T, Q orthogonal, Lambda = diag of real eigenvalues; A = sum_i lambda_i*q_i*q_i^T (spectral resolution)` |
| 255 | `2217efa6` | `Rule` | `Hermitian Spectral Theorem` | `A = A^H => real eigenvalues, A = U*Lambda*U^H; eigenvectors for distinct eigenvalues are orthogonal` |
| 256 | `ecaf9555` | `Rule` | `Unitary Spectral Theorem` | `U^H*U = I => abs(lambda) = 1, U = V*diag(e**(i*theta_k))*V^H` |
| 257 | `a6337fd3` | `Rule` | `Real Orthogonal Normal Form` | `Q orthogonal => Q = P*blockdiag(R(theta_1), ..., R(theta_k), I_p, -I_q)*P^T with P orthogonal` |
| 258 | `7688508d` | `Rule` | `Skew-Hermitian Spectral Theorem` | `A^H = -A => eigenvalues purely imaginary, A = U*diag(i*b_k)*U^H` |
| 259 | `b16af550` | `Rule` | `Real Skew-Symmetric Normal Form` | `A = -A^T real => A = Q*blockdiag([0, b_1; -b_1, 0], ..., [0, b_k; -b_k, 0], 0, ..., 0)*Q^T; nonzero eigenvalues +-i*b_j; rank is even; det(A) = 0 for odd n and det(A) = Pf(A)**2` |
| 260 | `7ab5af56` | `Rule` | `Real Normal Matrix Normal Form` | `real normal A = Q*blockdiag(a_1*I + b_1*J_2, ..., real scalars)*Q^T, blocks [a, b; -b, a] with eigenvalues a +- i*b` |
| 261 | `a067e23e` | `Rule` | `Positive (Semi)Definite Spectral Characterization` | `A = A^H is PSD <=> all lambda_i >= 0 <=> A = B^H*B; PD <=> all lambda_i > 0` |
| 262 | `e7a54e1b` | `Rule` | `Spectral Resolution` | `A = sum_k lambda_k*P_k with orthogonal projectors P_k P_j = delta_(kj)*P_k, sum P_k = I (distinct eigenvalues lambda_k)` |
| 263 | `5f65872a` | `Rule` | `Functional Calculus (Normal)` | `f(A) = U*f(Lambda)*U^H = sum_k f(lambda_k)*P_k; norm(f(A))_2 = max_i abs(f(lambda_i))` |
| 264 | `8e60030e` | `Rule` | `Square Root of PSD` | `unique PSD B with B**2 = A given by B = U*Lambda**(1/2)*U^H` |
| 265 | `a579c331` | `Rule` | `Simultaneous Diagonalization (Commuting)` | `diagonalizable A, B commute <=> simultaneously diagonalizable by one similarity; commuting normal matrices are simultaneously unitarily diagonalizable` |
| 266 | `5d053678` | `Rule` | `Commuting Family` | `any commuting family of matrices has a common eigenvector and is simultaneously unitarily triangularizable (Schur); hermitian commuting family is simultaneously diagonalizable` |
| 267 | `33fc0653` | `Rule` | `Simultaneous Diagonalization by Congruence` | `if A is Hermitian and B is Hermitian positive definite, there is invertible X with X^H*A*X = Lambda and X^H*B*X = I (generalized eigenvectors)` |
| 268 | `daaba82c` | `Rule` | `Two Quadratic Forms` | `for A, B Hermitian with some combination alpha*A + beta*B positive definite, A and B are simultaneously diagonalizable by congruence` |
| 269 | `3113bda8` | `Rule` | `Exponential of Commuting Hermitian Sum` | `A*B = B*A and A, B Hermitian => e**(i*A)*e**(i*B) = e**(i*(A + B)); conversely Lie-Trotter product formula lim (e**(A/k)*e**(B/k))**k = e**(A+B) holds for all A, B` |
| 270 | `8be7ac51` | `Rule` | `Schur Decomposition` | `every A has A = U*T*U^H, U unitary, T upper triangular with eigenvalues of A on diagonal in any prescribed order; normal <=> T diagonal` |
| 271 | `c6f1d709` | `Rule` | `Real Schur Decomposition` | `real A has A = Q*T*Q^T, T quasi-upper-triangular with 1x1 and 2x2 diagonal blocks; 2x2 blocks carry complex conjugate pairs` |
| 272 | `af040b07` | `Rule` | `Jordan Decomposition Existence and Uniqueness` | `A = S*J*S**(-1) with J a direct sum of Jordan blocks, unique up to block order; for eigenvalue lambda with r_k = rank((A - lambda*I)**k) the number of blocks of size exactly k is r_(k-1) - 2*r_k + r_(k+1)` |
| 273 | `6e40663d` | `Rule` | `Real Jordan Form` | `complex pair a +- i*b is realized by block [a, b; -b, a] on the diagonal and I_2 on the superdiagonal of the block structure` |
| 274 | `bd5731fb` | `Rule` | `Jordan Form of Nilpotent` | `sizes of blocks form a partition of n; number of blocks = dim N(N); N**k = 0 <=> largest block <= k` |
| 275 | `04d2ede5` | `Rule` | `Jordan Form and Similarity` | `A ~ B <=> same Jordan form <=> same ranks of (A - lambda*I)**k for all lambda, k; A ~ A^T always (every matrix is similar to its transpose)` |
| 276 | `685274bb` | `Rule` | `Rational (Frobenius) Canonical Form` | `A is similar to a unique block diagonal of companion matrices of invariant factors d_1 \| d_2 \| ... \| d_r (rational canonical form), sum deg d_i = n, d_r = m_A, prod d_i = p_A` |
| 277 | `fff5a3b5` | `Rule` | `Smith Normal Form Link` | `invariant factors of A are the nonconstant diagonal entries of the Smith form of t*I - A over F[t]` |
| 278 | `67d1acf9` | `Rule` | `Cyclic Decomposition` | `F**n = direct sum of A-cyclic subspaces, one per invariant factor; A cyclic <=> m_A = p_A` |
| 279 | `05e30bf3` | `Rule` | `Polar Decomposition and Eigenvalues` | `A = U*P, P = (A^H*A)**(1/2) has eigenvalues sigma_i(A); for normal A, eigenvalues of A are sigma_i*e**(i*phi_i) with U having the phases` |
| 280 | `b9dfe669` | `Rule` | `Singular Values vs Eigenvalues` | `sigma_i(A)**2 = lambda_i(A^H*A) = lambda_i(A*A^H); abs(lambda_i(A)) = sigma_i(A) for all i iff A normal` |
| 281 | `9d53df38` | `Rule` | `Weyl Product Inequalities` | `prod_(i<=k) abs(lambda_i(A)) <= prod_(i<=k) sigma_i(A) for k = 1..n (eigenvalues ordered by decreasing modulus) with equality at k = n` |
| 282 | `7c990936` | `Rule` | `Weyl Majorant Theorem` | `for any increasing f with f(e**t) convex in t, sum_(i<=k) f(abs(lambda_i)) <= sum_(i<=k) f(sigma_i); in particular sum abs(lambda_i)**p <= sum sigma_i**p for p > 0` |
| 283 | `8256902b` | `Rule` | `Takagi Factorization` | `complex symmetric A = A^T = U*Sigma*U^T with U unitary and Sigma = diag(singular values); eigenvalues of A are not directly the singular values` |
| 284 | `68768813` | `Rule` | `Spectral Radius vs Singular Values` | `for Hermitian A singular values equal abs(lambda_i(A)); for general A, rho(A) <= sigma_1(A) = norm(A)_2` |
| 285 | `6be4014e` | `Rule` | `Jordan-Chevalley Decomposition` | `A = S + N with S diagonalizable, N nilpotent, S*N = N*S, uniquely; S = sum_lambda lambda*P_lambda` |
| 286 | `5da2186f` | `Rule` | `Eigenvalue-Eigenvector Perturbation of Simple Eigenvalue (Condition)` | `condition number of a simple eigenvalue is 1/abs(y^H*x) for unit left/right eigenvectors y, x` |
| 287 | `b047088d` | `Rule` | `Orthogonal Invariants of Normal Matrices` | `two normal matrices are unitarily similar iff they have the same eigenvalues (multiplicities included); general unitary similarity classification is via Specht's trace conditions (words in A, A^H)` |
| 288 | `0283c293` | `Rule` | `Hermitian Matrix Inertia` | `In(A) = (n_+, n_-, n_0) numbers of positive, negative, zero eigenvalues; Sylvester's Law of Inertia: In(X^H*A*X) = In(A) for invertible X` |
| 289 | `f6d7fea3` | `Rule` | `Haynsworth Inertia Additivity` | `In([A, B; B^H, D]) = In(A) + In(D - B^H*A**(-1)*B) for A Hermitian invertible` |
| 290 | `34751c34` | `Rule` | `Ostrowski Theorem` | `for invertible X, lambda_k(X*A*X^H) = theta_k*lambda_k(A) with theta_k in [sigma_min(X)**2, sigma_max(X)**2]` |


#### P05.C02 Definiteness Criteria and Quadratic Forms  (leaves 291..311, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 291 | `7701e637` | `Rule` | `Sylvester Criterion (Positive Definite)` | `Hermitian A is positive definite <=> all leading principal minors det(A_k) > 0 for k = 1..n` |
| 292 | `d14f4817` | `Rule` | `Positive Semidefinite Criterion` | `Hermitian A is PSD <=> all principal minors (not only leading) are >= 0 (leading minors >= 0 is insufficient)` |
| 293 | `b8dc2a6d` | `Rule` | `Negative Definite Criterion` | `Hermitian A is negative definite <=> (-1)**k*det(A_k) > 0 for k = 1..n` |
| 294 | `c5f19090` | `Rule` | `Cholesky Criterion` | `Hermitian A is positive definite <=> Cholesky factorization A = L*L^H exists with positive diagonal; breakdown (nonpositive pivot) <=> not PD` |
| 295 | `76e09d9a` | `Rule` | `Pivot Criterion` | `symmetric A is PD <=> Gaussian elimination without pivoting yields n positive pivots; the number of positive/negative pivots of LDL^T equals n_+ / n_-` |
| 296 | `4b8c6e99` | `Rule` | `Diagonal Dominance Criterion` | `Hermitian with A_(ii) > sum_(j != i) abs(A_(ij)) for all i is positive definite; weak dominance with irreducibility and strict inequality in one row also gives PD` |
| 297 | `141cf7ad` | `Rule` | `Schur Complement Criterion` | `[A, B; B^H, D] > 0 <=> A > 0 and D - B^H*A**(-1)*B > 0 <=> D > 0 and A - B*D**(-1)*B^H > 0` |
| 298 | `6a1e1436` | `Rule` | `Gram Matrix Criterion` | `G is PSD <=> G = X^H*X for some X; PD iff X has independent columns` |
| 299 | `d4f98e23` | `Rule` | `Quadratic Form Classification` | `x^T*A*x > 0 for x != 0 (PD), >= 0 (PSD), <= 0 (NSD), < 0 (ND), indefinite if both signs occur; for real A only the symmetric part (A + A^T)/2 matters` |
| 300 | `00473cb4` | `Rule` | `Principal Axes Theorem` | `x^T*A*x = sum_i lambda_i*y_i**2 in the coordinates y = Q^T*x; level sets {x^T*A*x = 1} are ellipsoids with semi-axes 1/sqrt(lambda_i) when A is PD` |
| 301 | `d07fdb22` | `Rule` | `Conic Classification (2x2)` | `[a, b; b, c] is PD iff a > 0 and a*c - b**2 > 0; hyperbolic iff det < 0; parabolic iff det = 0` |
| 302 | `d52fa3e0` | `Rule` | `Hessian Test` | `critical point is a strict local min if the Hessian is PD, local max if ND, saddle if indefinite; semidefinite case inconclusive` |
| 303 | `a6994257` | `Rule` | `Eigenvalue Positivity of Nonsymmetric Matrices` | `x^T*A*x > 0 for all x != 0 (A real) => all eigenvalues have positive real part (converse false)` |
| 304 | `604ba404` | `Rule` | `Positive Stable Matrix` | `all eigenvalues have Re(lambda) > 0; Lyapunov: A positive stable <=> exists H > 0 with A*H + H*A^H > 0` |
| 305 | `c0be49b4` | `Rule` | `Hurwitz Stable Matrix` | `all eigenvalues have Re(lambda) < 0 <=> exists P > 0 with A^T*P + P*A < 0 (Lyapunov equation A^T*P + P*A = -Q has a unique solution P > 0 for every Q > 0)` |
| 306 | `3e8838d5` | `Rule` | `Schur Stable Matrix (discrete time)` | `rho(A) < 1 <=> exists P > 0 with A^T*P*A - P < 0 (Stein equation)` |
| 307 | `5b7817d0` | `Rule` | `Routh-Hurwitz Criterion` | `real polynomial t**n + a_1*t**(n-1) + ... + a_n has all roots with Re < 0 <=> all leading principal minors of the Hurwitz matrix are positive; necessary: all a_i > 0` |
| 308 | `3d86bdc0` | `Rule` | `Hurwitz Conditions n = 2 and n = 3` | `t**2 + a*t + b is stable iff a > 0, b > 0; t**3 + a*t**2 + b*t + c is stable iff a > 0, c > 0, a*b > c` |
| 309 | `9144c9b9` | `Rule` | `Schur-Cohn / Jury Criterion` | `polynomial has all roots in the open unit disc iff the Schur-Cohn determinants (Jury table) satisfy the sign conditions; n = 2: t**2 + a*t + b with abs(b) < 1 and abs(a) < 1 + b` |
| 310 | `2171c9aa` | `Rule` | `Orthogonal Matrix Eigenvalue Test` | `Q real orthogonal and det(Q) = 1 in odd dimension => eigenvalue 1 (axis of rotation, Euler's theorem)` |
| 311 | `92ad50dd` | `Rule` | `Matrix with Positive Entries` | `all-positive A has a positive Perron eigenvalue and the corresponding eigenvector is positive; any other eigenvalue has strictly smaller modulus` |


#### P05.C03 Physics Operator Spectra Table  (leaves 312..358, 47 leaves)

| ord | key | kind | expression | eigenvalues and eigenvectors / spectrum |
|---:|:---|:---|:---|:---|
| | | | **Pauli and spin matrices** | |
| 312 | `9cd9169d` | `Row` | `sigma_x = [0, 1; 1, 0]` | `eigenvalues +1, -1; eigenvectors (1, 1)/sqrt(2), (1, -1)/sqrt(2)` |
| 313 | `40538f85` | `Row` | `sigma_y = [0, -i; i, 0]` | `eigenvalues +1, -1; eigenvectors (1, i)/sqrt(2), (1, -i)/sqrt(2)` |
| 314 | `6932c832` | `Row` | `sigma_z = [1, 0; 0, -1]` | `eigenvalues +1, -1; eigenvectors e_1, e_2` |
| 315 | `63048b09` | `Row` | `n . sigma = n_x*sigma_x + n_y*sigma_y + n_z*sigma_z (unit n)` | `eigenvalues +-1; (n . sigma)**2 = I; projectors (I +- n . sigma)/2` |
| 316 | `7fee29ad` | `Row` | `Spin-1/2 operators S = (hbar/2)*sigma` | `eigenvalues +-hbar/2 for each component; S**2 = (3/4)*hbar**2*I` |
| 317 | `82a9ff6e` | `Row` | `Pauli algebra` | `sigma_j*sigma_k = delta_(jk)*I + i*eps_(jkl)*sigma_l; products of Paulis are unitary with eigenvalues in {+-1, +-i}` |
| 318 | `f27717c4` | `Row` | `e**(i*theta*(n . sigma))` | `= cos(theta)*I + i*sin(theta)*(n . sigma); eigenvalues e**(+-i*theta); SU(2) rotation by angle 2*theta` |
| 319 | `36a81d38` | `Row` | `Dirac gamma matrices (4x4, (gamma_0)**2 = I, (gamma_k)**2 = -I)` | `gamma_0 has eigenvalues +-1 (each double); gamma_k has eigenvalues +-i (each double)` |
| | | | **Gell-Mann matrices (SU(3))** | |
| 320 | `8bbe0af2` | `Row` | `lambda_3 = diag(1, -1, 0)` | `eigenvalues 1, -1, 0` |
| 321 | `a68100b4` | `Row` | `lambda_8 = diag(1, 1, -2)/sqrt(3)` | `eigenvalues 1/sqrt(3) (double) and -2/sqrt(3)` |
| 322 | `fafec230` | `Row` | `lambda_1, lambda_2, lambda_4, lambda_5, lambda_6, lambda_7` | `each is a Pauli matrix embedded in a 2x2 block: eigenvalues +1, -1, 0` |
| 323 | `231d0867` | `Row` | `Gell-Mann normalization` | `tr(lambda_a*lambda_b) = 2*delta_(ab); [lambda_a, lambda_b] = 2*i*f_(abc)*lambda_c with structure constants f_(abc)` |
| 324 | `5ddff56e` | `Row` | `Generalized Gell-Mann / SU(N) generators` | `N**2 - 1 traceless Hermitian matrices; diagonal Cartan generators have N - 1 independent members; eigenvalue spectra from embedded Pauli blocks` |
| | | | **Angular momentum and ladder operators** | |
| 325 | `1d638fb7` | `Row` | `J_z in spin j` | `eigenvalues m*hbar, m = -j, -j+1, ..., j (2*j + 1 values, j integer or half-integer)` |
| 326 | `639bf677` | `Row` | `J_x, J_y in spin j` | `same spectrum {m*hbar}, since rotations map J_z to J_x, J_y` |
| 327 | `74642814` | `Row` | `J**2 = J_x**2 + J_y**2 + J_z**2` | `eigenvalue j*(j+1)*hbar**2 with multiplicity 2*j + 1` |
| 328 | `4edb1984` | `Row` | `Ladder operators J_+- = J_x +- i*J_y` | `J_+- \|j, m> = hbar*sqrt(j*(j+1) - m*(m +- 1)) \|j, m +- 1>; J_+ is nilpotent of index 2*j + 1 (no nonzero eigenvalues)` |
| 329 | `69a50f75` | `Row` | `Commutators` | `[J_x, J_y] = i*hbar*J_z (cyclic); [J_z, J_+-] = +-hbar*J_+-; [J_+, J_-] = 2*hbar*J_z` |
| 330 | `907cb51d` | `Row` | `Addition of angular momenta j_1 + j_2` | `total J takes values \|j_1 - j_2\|, ..., j_1 + j_2; spectrum of J_z total is the sumset of spectra; Clebsch-Gordan decomposition of Kronecker sum` |
| 331 | `ffacdd68` | `Row` | `Orbital angular momentum L**2 on sphere` | `eigenvalues l*(l+1)*hbar**2, l = 0, 1, 2, ..., multiplicity 2*l + 1 (spherical harmonics Y_l^m)` |
| 332 | `521e04d7` | `Row` | `Spherical Laplacian (Laplace-Beltrami on S**2)` | `eigenvalues -l*(l+1), multiplicity 2*l + 1, eigenfunctions Y_l^m` |
| 333 | `ed211fc5` | `Row` | `Laplace-Beltrami on S**(d-1)` | `eigenvalues -l*(l + d - 2) with multiplicity dim of degree-l harmonic polynomials in d variables` |
| 334 | `31530750` | `Row` | `Rigid rotor H = L**2/(2*I)` | `E_l = hbar**2*l*(l+1)/(2*I), degeneracy 2*l + 1` |
| | | | **Harmonic oscillator and hydrogen** | |
| 335 | `e1a62e2d` | `Row` | `Number operator N = a^dagger*a` | `eigenvalues n = 0, 1, 2, ... (simple), eigenvectors \|n> = (a^dagger)**n \|0> / sqrt(n!)` |
| 336 | `e38a2997` | `Row` | `Harmonic oscillator H = hbar*omega*(N + 1/2)` | `E_n = hbar*omega*(n + 1/2), eigenfunctions Hermite functions psi_n(x) = (m*omega/(pi*hbar))**(1/4) / sqrt(2**n * n!) * H_n(x*sqrt(m*omega/hbar)) * e**(-m*omega*x**2/(2*hbar))` |
| 337 | `ae494ffb` | `Row` | `d-dimensional isotropic oscillator` | `E = hbar*omega*(n_1 + ... + n_d + d/2), degeneracy C(N + d - 1, d - 1) at level N = sum n_i` |
| 338 | `99fc14e0` | `Row` | `Annihilation operator a` | `on l**2 every complex alpha is an eigenvalue: a \|alpha> = alpha \|alpha>, \|alpha> = e**(-abs(alpha)**2/2) * sum_n alpha**n/sqrt(n!) \|n> (coherent states)` |
| 339 | `2f7515f5` | `Row` | `Creation operator a^dagger` | `has no eigenvalues on l**2 (point spectrum empty); a^dagger \|n> = sqrt(n + 1) \|n + 1>` |
| 340 | `bb1149f8` | `Row` | `Truncated a_N (N x N)` | `nilpotent, a_N**N = 0, single Jordan block; truncated N-matrix diag(0, ..., N - 1)` |
| 341 | `24b8d94d` | `Row` | `Position operator on tridiagonal Jacobi truncation of Hermite recurrence` | `eigenvalues = zeros of Hermite polynomial H_N (Golub-Welsch), giving Gauss-Hermite nodes` |
| 342 | `60c225b1` | `Row` | `Hydrogen atom H = -hbar**2*Laplacian/(2*m) - e**2/(4*pi*eps_0*r)` | `E_n = -13.6057 eV / n**2 (= -1/(2*n**2) Hartree), n = 1, 2, ...; degeneracy n**2 (2*n**2 with spin); l = 0..n-1, m = -l..l; continuum [0, inf)` |
| 343 | `94b261f4` | `Row` | `Hydrogen with Coulomb/Runge-Lenz symmetry` | `SO(4) symmetry explains the n**2 degeneracy (accidental degeneracy in l)` |
| 344 | `f32a48a0` | `Row` | `Particle in 1D box [0, L]` | `E_n = n**2*pi**2*hbar**2/(2*m*L**2), eigenfunctions sqrt(2/L)*sin(n*pi*x/L), n = 1, 2, ...` |
| 345 | `01b96e3e` | `Row` | `Particle in a periodic box of length L` | `E_n = (2*pi*hbar*n)**2/(2*m*L**2), n in Z, doubly degenerate for n != 0` |
| 346 | `a7bafe89` | `Row` | `Dirichlet Laplacian on interval (0, L)` | `eigenvalues (n*pi/L)**2, n >= 1, eigenfunctions sin(n*pi*x/L)` |
| 347 | `b5dc0c89` | `Row` | `Neumann Laplacian on interval (0, L)` | `eigenvalues (n*pi/L)**2, n >= 0, eigenfunctions cos(n*pi*x/L)` |
| 348 | `4d033acf` | `Row` | `Dirichlet Laplacian on rectangle (0, a) x (0, b)` | `eigenvalues pi**2*(m**2/a**2 + n**2/b**2), m, n >= 1` |
| 349 | `4e9144e1` | `Row` | `Dirichlet Laplacian on disc of radius R` | `eigenvalues (j_(m,k)/R)**2 where j_(m,k) is the k-th positive zero of Bessel J_m; m = 0 simple, m >= 1 double` |
| 350 | `f35f81a5` | `Row` | `Dirichlet Laplacian on d-cube` | `sum of d one-dimensional eigenvalues (Kronecker sum structure)` |
| 351 | `bdffd053` | `Row` | `Morse and Poschl-Teller potentials` | `finite discrete spectra; Morse E_n = hbar*omega*(n + 1/2) - (hbar*omega)**2*(n + 1/2)**2/(4*D_e) for n < number of bound states` |
| 352 | `3647a5fe` | `Row` | `Dirac delta well` | `single bound state E = -m*alpha**2/(2*hbar**2) for V = -alpha*delta(x)` |
| 353 | `61638005` | `Row` | `Tight-binding chain (ring of N sites, hopping t)` | `E_k = -2*t*cos(2*pi*k/N), k = 0..N-1; open chain E_k = -2*t*cos(k*pi/(N+1))` |
| 354 | `844b2ba6` | `Row` | `Two-level system (Hubbard dimer) H = [a, b; b, d]` | `E = (a + d)/2 +- sqrt(((a - d)/2)**2 + b**2); avoided crossing gap 2*abs(b)` |
| 355 | `4e3af135` | `Row` | `Landau levels` | `E_n = hbar*omega_c*(n + 1/2), degeneracy per unit area eB/h` |
| 356 | `c64cd421` | `Row` | `Density matrix rho` | `Hermitian, rho >= 0, tr(rho) = 1; eigenvalues are probabilities p_i; pure iff rho**2 = rho iff one eigenvalue is 1` |
| 357 | `5d65e7f3` | `Row` | `Von Neumann entropy` | `S(rho) = -tr(rho*ln(rho)) = -sum_i p_i*ln(p_i) over eigenvalues of rho; 0 <= S <= ln(d)` |
| 358 | `c6066a50` | `Row` | `Schmidt decomposition and reduced density matrix` | `for pure bipartite state with singular values s_i, reduced states have eigenvalues s_i**2; entanglement entropy -sum s_i**2*ln(s_i**2)` |


### Part P06 — VARIATIONAL PRINCIPLES, INEQUALITIES & LOCALIZATION  (leaves 359..429)


#### P06.C01 Variational Characterizations (A Hermitian, eigenvalues lambda_1 <= ... <= lambda_n unless stated)  (leaves 359..407, 49 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 359 | `03877e38` | `Rule` | `Rayleigh Quotient Definition` | `R_A(x) = x^H*A*x / x^H*x for x != 0; real for Hermitian A; homogeneous of degree 0; stationary exactly at eigenvectors with value the eigenvalue` |
| 360 | `2675ddc3` | `Rule` | `Extreme Eigenvalues` | `lambda_min = min_(x != 0) R_A(x), lambda_max = max_(x != 0) R_A(x); gradient grad R = 2*(A*x - R*x)/(x^H*x)` |
| 361 | `81caf5a9` | `Rule` | `Rayleigh Quotient Error` | `for unit x with R(x) = rho, lambda_i the eigenvalue nearest rho and g the distance from rho to the other eigenvalues, abs(rho - lambda_i) <= norm(A*x - rho*x)**2 / g; also R(x) - lambda_k = O(norm(x - q_k)**2), quadratic in the eigenvector error` |
| 362 | `3f060f5c` | `Rule` | `Residual Bound (Kato/Temple)` | `there is an eigenvalue with abs(lambda - rho) <= norm(A*x - rho*x)_2 for unit x (Hermitian A)` |
| 363 | `877c159c` | `Rule` | `Courant-Fischer (min-max)` | `lambda_k = min_(dim V = k) max_(x in V, x != 0) R_A(x) = max_(dim V = n-k+1) min_(x in V, x != 0) R_A(x)` |
| 364 | `07634fa4` | `Rule` | `Courant-Fischer (Orthogonality Form)` | `lambda_k = min over x perp {q_1, ..., q_(k-1)} (true eigenvectors) of R_A(x) (Rayleigh-Ritz successive minima)` |
| 365 | `8c68591c` | `Rule` | `Ky Fan Maximum Principle` | `sum_(i=1..k) lambda_(n-i+1)(A) = max over orthonormal X in C**(n x k) of tr(X^H*A*X)` |
| 366 | `4f058596` | `Rule` | `Ky Fan Minimum Principle` | `sum_(i=1..k) lambda_i(A) = min over orthonormal X in C**(n x k) of tr(X^H*A*X)` |
| 367 | `bbb5fb26` | `Rule` | `Ky Fan Norm Duality` | `sum of k largest singular values = max over orthonormal U, V of abs(tr(U^H*A*V))` |
| 368 | `3d5b4cb4` | `Rule` | `Cauchy Interlacing Theorem` | `for compression B = V^H*A*V (V in C**(n x m), V^H*V = I) lambda_k(A) <= lambda_k(B) <= lambda_(k+n-m)(A), k = 1..m` |
| 369 | `3b468212` | `Rule` | `Principal Submatrix Interlacing` | `for A_(n-1) obtained by deleting a row and column, lambda_k(A) <= lambda_k(A_(n-1)) <= lambda_(k+1)(A)` |
| 370 | `4b682600` | `Rule` | `Interlacing Converse` | `any sequence mu_1..mu_(n-1) interlacing lambda_1..lambda_n is the spectrum of a principal submatrix of some Hermitian matrix with spectrum lambda (and of a bordered matrix)` |
| 371 | `06ea3afb` | `Rule` | `Weyl Inequality (Sum)` | `ascending order, lambda_(i+j-n)(A + B) <= lambda_i(A) + lambda_j(B) (needs i + j - n >= 1) and lambda_i(A) + lambda_j(B) <= lambda_(i+j-1)(A + B) (needs i + j - 1 <= n); e.g. lambda_min is superadditive, lambda_max subadditive` |
| 372 | `dda7279f` | `Rule` | `Weyl Perturbation Bound` | `abs(lambda_k(A + E) - lambda_k(A)) <= norm(E)_2 for all k (Hermitian A, E); each eigenvalue is 1-Lipschitz in the spectral norm` |
| 373 | `cb5d124c` | `Rule` | `Weyl Monotonicity` | `B PSD => lambda_k(A + B) >= lambda_k(A) for all k` |
| 374 | `fdb30157` | `Rule` | `Rank-Perturbation Interlacing` | `rank(E) <= r => lambda_(k-r)(A) <= lambda_k(A + E) <= lambda_(k+r)(A) (indices within 1..n)` |
| 375 | `06be6755` | `Rule` | `Hoffman-Wielandt` | `for normal A, B there is a permutation pi with sum_i abs(lambda_i(A) - lambda_(pi(i))(B))**2 <= norm(A - B)_F**2; for Hermitian A, B with eigenvalues sorted the same way, sum_k (lambda_k(A) - lambda_k(B))**2 <= norm(A - B)_F**2` |
| 376 | `b2136885` | `Rule` | `Lidskii-Wielandt Theorem` | `for Hermitian A, B and indices i_1 < ... < i_k, sum_j (lambda_(i_j)(A + B) - lambda_(i_j)(A)) <= sum_(j=1..k) lambda_(n-k+j)(B) (largest k of B); equivalently lambda(A + B) - lambda(A) is majorized by lambda(B)` |
| 377 | `5959163d` | `Rule` | `Lidskii Majorization` | `vector (lambda_i^down(A) - lambda_i^down(B)) is majorized by vector lambda^down(A - B) (components sorted decreasingly)` |
| 378 | `f31ecb50` | `Rule` | `Schur-Horn Theorem` | `a vector d is the diagonal of a Hermitian matrix with eigenvalues lambda iff d is majorized by lambda (d precedes lambda); diagonal d of Hermitian A is majorized by eigenvalues` |
| 379 | `f99d528b` | `Rule` | `Majorization Definition` | `x precedes y iff sum of the k largest entries of x <= sum of k largest of y for all k with equality at k = n` |
| 380 | `67271678` | `Rule` | `Von Neumann Trace Inequality` | `abs(tr(A*B)) <= sum_i sigma_i(A)*sigma_i(B) for any square A, B` |
| 381 | `1a411eea` | `Rule` | `Rearrangement Form` | `sum_i lambda_i^down(A)*lambda_(n+1-i)^down(B) <= tr(A*B) <= sum_i lambda_i^down(A)*lambda_i^down(B) for Hermitian A, B` |
| 382 | `a6c94e02` | `Rule` | `Convexity of Spectral Functions: x` | `sum_(i<=k) lambda_i^down(A) (sum of largest k eigenvalues) is convex on Hermitian matrices; lambda_max is convex, lambda_min concave` |
| 383 | `46042022` | `Rule` | `Spectral Function Convexity` | `F(A) = f(lambda(A)) with f symmetric and convex is convex on Hermitian matrices (Davis); includes tr(A**p) for p >= 1 on PSD, Schatten norms and -log(det(A)) on PD` |
| 384 | `180d1c7e` | `Rule` | `Courant-Fischer for Singular Values` | `sigma_k(A) = max_(dim V = k) min_(x in V) norm(A*x)/norm(x) = min_(dim W = n-k+1) max_(x in W) norm(A*x)/norm(x)` |
| 385 | `a9edf3dd` | `Rule` | `Generalized Rayleigh Quotient` | `for A Hermitian, B Hermitian PD, R(x) = x^H*A*x / x^H*B*x; lambda_k = min-max of R over k-dimensional subspaces; eigenvalues of B**(-1)*A` |
| 386 | `79b17a51` | `Rule` | `Rayleigh-Ritz Method` | `for orthonormal V, eigenvalues (Ritz values) of V^H*A*V approximate eigenvalues of A from within [lambda_min, lambda_max]; Ritz value theta_k >= lambda_k (ascending order)` |
| 387 | `02fe1f2f` | `Rule` | `Temple Inequality` | `if rho = R(x) and lambda_1 < rho < gap bound b <= lambda_2, then rho - norm(r)**2/(b - rho) <= lambda_1 <= rho (r = A*x - rho*x)` |
| 388 | `b36109e2` | `Rule` | `Poincare Separation` | `for orthonormal V in C**(n x m), lambda_k(A) <= lambda_k(V^H*A*V) <= lambda_(k+n-m)(A) (equivalent to Cauchy interlacing)` |
| 389 | `bfdc9c4b` | `Rule` | `Fischer Determinant Inequality` | `A PD, 2x2 block form: det(A) <= det(A_11)*det(A_22)` |
| 390 | `7f141657` | `Rule` | `Hadamard Determinant Inequality` | `A PD => det(A) <= prod_i A_(ii); general A: abs(det(A)) <= prod_i norm(a_i)_2 (columns)` |
| 391 | `72f48e99` | `Rule` | `Hadamard Maximal Determinant` | `abs(det(A)) <= n**(n/2) for entries in [-1, 1] with equality iff Hadamard matrix` |
| 392 | `271581f6` | `Rule` | `Koteljanskii Inequality` | `A PD, index sets alpha, beta: det(A_(alpha u beta))*det(A_(alpha n beta)) <= det(A_alpha)*det(A_beta)` |
| 393 | `3ec73e7d` | `Rule` | `Minkowski Determinant Inequality` | `A, B PSD n x n: det(A + B)**(1/n) >= det(A)**(1/n) + det(B)**(1/n)` |
| 394 | `81656573` | `Rule` | `Oppenheim Inequality` | `A, B PSD => det(A o B) >= det(A)*prod_i B_(ii)` |
| 395 | `a70f0b38` | `Rule` | `Gelfand-Naimark Product Majorization` | `for PD A, B, log lambda^down(A*B) is majorized by log lambda^down(A) + log lambda^down(B)` |
| 396 | `e89e1eaa` | `Rule` | `Weyl-Horn` | `eigenvalues and singular values of the same matrix satisfy sum_(i<=k) log abs(lambda_i) <= sum_(i<=k) log sigma_i (Weyl) and conversely any such pair arises (Horn)` |
| 397 | `7d29f7cb` | `Rule` | `Golden-Thompson` | `tr(e**(A + B)) <= tr(e**A * e**B) for Hermitian A, B` |
| 398 | `07bab781` | `Rule` | `Lieb Concavity Theorem: (A, B)` | `tr(K^H*A**p*K*B**(1-p)) is jointly concave on PSD pairs for 0 <= p <= 1; also A -> tr(exp(H + ln A)) is concave on PD A` |
| 399 | `31b7314a` | `Rule` | `Araki-Lieb-Thirring` | `for PSD A, B and q >= 0, r >= 1: tr((B**(1/2)*A*B**(1/2))**(r*q)) <= tr((B**(r/2)*A**r*B**(r/2))**q)` |
| 400 | `3e5f1a4b` | `Rule` | `Loewner Order` | `A >= B <=> A - B PSD; partial order; A >= B > 0 => B**(-1) >= A**(-1) and A**s >= B**s for 0 <= s <= 1 (Loewner-Heinz) but not for s = 2 in general` |
| 401 | `c6c2bdc7` | `Rule` | `Operator Monotone Functions` | `x**s (0 < s <= 1), log(x), -1/x and x/(x + t) (t > 0) are operator monotone on (0, inf); x**2 and exp are not; Loewner: f operator monotone on an interval iff it extends to a Pick (Nevanlinna) function` |
| 402 | `47c37777` | `Rule` | `Jensen Operator Inequality` | `f operator convex on I, U isometry => f(U^H*A*U) <= U^H*f(A)*U for Hermitian A with spectrum in I` |
| 403 | `bfb16242` | `Rule` | `Kantorovich Inequality` | `A PD with eigenvalues in [m, M]: (x^H*A*x)*(x^H*A**(-1)*x) <= ((m + M)**2/(4*m*M))*(x^H*x)**2` |
| 404 | `0747f2cc` | `Rule` | `Wielandt Inequality` | `for PD A with condition number kappa and orthogonal x, y: abs(x^H*A*y)**2 <= ((kappa - 1)/(kappa + 1))**2 * (x^H*A*x)*(y^H*A*y)` |
| 405 | `7c981f87` | `Rule` | `Schur Product Theorem` | `A, B PSD => A o B PSD; A o B PD if A PD and B has positive diagonal` |
| 406 | `2e5962cd` | `Rule` | `Weyl Inequality for Singular Values` | `sigma_(i+j-1)(A + B) <= sigma_i(A) + sigma_j(B); sigma_(i+j-1)(A*B) <= sigma_i(A)*sigma_j(B)` |
| 407 | `f9489a40` | `Rule` | `Eckart-Young-Mirsky` | `min over rank(B) <= k of norm(A - B)_2 = sigma_(k+1), min of norm(A - B)_F = sqrt(sum_(i>k) sigma_i**2)` |


#### P06.C02 Localization Theorems (Gershgorin, Brauer, Perron-Frobenius)  (leaves 408..429, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 408 | `0b1c953c` | `Rule` | `Gershgorin Disc Theorem (Rows)` | `sigma(A) is contained in union_i D_i with D_i = {z : abs(z - A_(ii)) <= R_i}, R_i = sum_(j != i) abs(A_(ij))` |
| 409 | `f3ed526d` | `Rule` | `Gershgorin (Columns)` | `applying the theorem to A^T gives discs of radius C_j = sum_(i != j) abs(A_(ij)); sigma(A) lies in the intersection of the row-union and the column-union` |
| 410 | `e7bae5a9` | `Rule` | `Gershgorin Disjoint Components` | `if a union of k discs is disjoint from the other n - k discs, it contains exactly k eigenvalues (counted with algebraic multiplicity)` |
| 411 | `e739b66b` | `Rule` | `Gershgorin with Diagonal Scaling` | `for any positive weights w_i, sigma(A) lies in union_i {z : abs(z - A_(ii)) <= (1/w_i) * sum_(j != i) w_j*abs(A_(ij))}; tightens isolated discs` |
| 412 | `2646dfc5` | `Rule` | `Levy-Desplanques Theorem` | `strictly diagonally dominant matrices (abs(A_(ii)) > R_i for all i) are nonsingular; Hermitian with positive diagonal => PD` |
| 413 | `d0cf3cb9` | `Rule` | `Taussky Theorem` | `irreducible weakly diagonally dominant matrices with strict dominance in at least one row are nonsingular; an eigenvalue on the boundary of the Gershgorin union lies on the boundary of every disc` |
| 414 | `cabe7f00` | `Rule` | `Brauer Ovals of Cassini` | `sigma(A) is contained in union_(i != j) {z : abs(z - A_(ii))*abs(z - A_(jj)) <= R_i*R_j}, contained in the Gershgorin union` |
| 415 | `aca98806` | `Rule` | `Ostrowski Discs` | `for p in [0, 1], sigma(A) lies in union_i {z : abs(z - A_(ii)) <= R_i**p * C_i**(1-p)}` |
| 416 | `55169821` | `Rule` | `Brualdi Cycle Sets` | `for A with strongly connected digraph, sigma(A) lies in union over directed cycles gamma of {z : prod_(i in gamma) abs(z - A_(ii)) <= prod_(i in gamma) R_i}` |
| 417 | `c2873ced` | `Rule` | `Real Eigenvalue Bounds from Discs` | `if A is Hermitian then lambda_i in the real interval union [A_(ii) - R_i, A_(ii) + R_i]` |
| 418 | `08bbeafe` | `Rule` | `Perron-Frobenius (Positive Matrix)` | `A > 0 entrywise => rho(A) > 0 is a simple eigenvalue with a positive eigenvector, and abs(lambda) < rho(A) for all other eigenvalues; no other eigenvector is nonnegative` |
| 419 | `6818372a` | `Rule` | `Perron-Frobenius (Irreducible Nonnegative)` | `rho(A) > 0 is a simple eigenvalue with positive right and left eigenvectors; if A has h eigenvalues of modulus rho then they are rho*e**(2*pi*i*k/h)` |
| 420 | `74fd1f1a` | `Rule` | `Perron-Frobenius (Nonnegative)` | `rho(A) is an eigenvalue with a nonnegative eigenvector (possibly not simple, possibly zero e.g. nilpotent)` |
| 421 | `70234ec5` | `Rule` | `Collatz-Wielandt Formula` | `for irreducible A >= 0, rho(A) = max_(x >= 0, x != 0) min_(i : x_i > 0) (A*x)_i / x_i = min_(x > 0) max_i (A*x)_i / x_i` |
| 422 | `0f270eb0` | `Rule` | `Collatz-Wielandt Bounds` | `for x > 0, min_i (A*x)_i/x_i <= rho(A) <= max_i (A*x)_i/x_i; row sums give min_i r_i <= rho(A) <= max_i r_i` |
| 423 | `638a9613` | `Rule` | `Perron Root Monotonicity` | `0 <= A <= B entrywise => rho(A) <= rho(B); strict if A irreducible and A != B` |
| 424 | `7405e20e` | `Rule` | `Perron Root Derivative` | `d(rho)/dA_(ij) = y_i*x_j/(y^T*x) for positive right/left Perron vectors x, y` |
| 425 | `9d0c841a` | `Rule` | `Wielandt Comparison` | `if abs(B) <= A entrywise (A >= 0) then rho(B) <= rho(A); equality with abs(B) = A and irreducible A iff B = e**(i*phi)*D*A*D**(-1) with unimodular diagonal D` |
| 426 | `ee16bbf3` | `Rule` | `Primitive Matrix` | `A >= 0 primitive <=> A**k > 0 for some k <= (n-1)**2 + 1 (Wielandt bound) <=> irreducible with a unique eigenvalue of modulus rho` |
| 427 | `03c4944d` | `Rule` | `Varah Bound` | `for strictly row diagonally dominant A, sigma_min(A) >= min_i (abs(A_(ii)) - R_i) and norm(A**(-1))_inf <= 1/min_i (abs(A_(ii)) - R_i)` |
| 428 | `dce6c84a` | `Rule` | `Logarithmic Norm Bound` | `spectral abscissa alpha(A) <= mu_2(A) = lambda_max((A + A^H)/2) and norm(e**(t*A))_2 <= e**(t*mu_2(A)) for t >= 0` |
| 429 | `21b8521a` | `Rule` | `Lozinskii Logarithmic Norm` | `mu(A) = lim_(h->0+) (norm(I + h*A) - 1)/h; alpha(A) <= mu(A); mu_1(A) = max_j (Re(A_(jj)) + sum_(i != j) abs(A_(ij))), mu_inf row analog` |


### Part P07 — PERTURBATION THEORY & CONDITIONING  (leaves 430..462)


#### P07.C01 Perturbation Theory of Eigenvalues and Eigenvectors  (leaves 430..462, 33 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 430 | `4a746c68` | `Rule` | `Simple Eigenvalue First-Order Perturbation` | `A(t) = A + t*E, simple lambda with right x and left y: d lambda/dt at 0 = y^H*E*x / y^H*x` |
| 431 | `31dc7675` | `Rule` | `Hellmann-Feynman Theorem` | `for Hermitian A(t) with normalized eigenvector x(t), d lambda/dt = x^H*(dA/dt)*x` |
| 432 | `4fa230a7` | `Rule` | `First-Order Eigenvector Perturbation (Hermitian, nondegenerate)` | `d x_k = sum_(j != k) (x_j^H*E*x_k / (lambda_k - lambda_j)) * x_j` |
| 433 | `58012a1b` | `Rule` | `Second-Order Eigenvalue (Hermitian)` | `lambda_k(t) = lambda_k + t*E_kk + t**2 * sum_(j != k) abs(E_jk)**2/(lambda_k - lambda_j) + O(t**3), E_jk = x_j^H*E*x_k` |
| 434 | `b4653f2e` | `Rule` | `Concavity of the Lowest Eigenvalue: t` | `lambda_min(A + t*E) is concave (a minimum of linear functions of t), so lambda_min(A + t*E) <= lambda_min(A) + t*E_11 and the second-order correction is nonpositive` |
| 435 | `3a72dc82` | `Rule` | `Rayleigh-Schrodinger Series` | `lambda(t) = lambda^(0) + t*lambda^(1) + t**2*lambda^(2) + ... with lambda^(1) = E_kk, lambda^(2) = sum_(j != k) abs(E_jk)**2/(lambda_k - lambda_j), lambda^(3) = sum_(j,l != k) E_kj*E_jl*E_lk/((lambda_k - lambda_j)*(lambda_k - lambda_l)) - E_kk * sum_(j != k) abs(E_jk)**2/(lambda_k - lambda_j)**2` |
| 436 | `3838dba5` | `Rule` | `Degenerate Perturbation Theory` | `for an eigenvalue with multiplicity m the first-order corrections are the eigenvalues of the m x m compression X^H*E*X onto the eigenspace; splitting of level` |
| 437 | `f495b131` | `Rule` | `Non-Hermitian Simple Eigenvalue Condition Number` | `kappa(lambda) = 1/abs(y^H*x) = 1/cos(theta(x, y)) for unit right and left eigenvectors; eigenvalue change <= kappa(lambda)*norm(E)_2 + O(norm(E)**2)` |
| 438 | `aae3924f` | `Rule` | `Normal Matrices Condition` | `for normal A every eigenvalue has kappa = 1; Hermitian eigenvalues are perfectly conditioned (Weyl)` |
| 439 | `29d0051a` | `Rule` | `Defective Eigenvalue Sensitivity` | `eigenvalue of multiplicity m in a single Jordan block of size m moves by O(eps**(1/m)); example J_m(0) + eps*e_m*e_1^T has eigenvalues eps**(1/m)*e**(2*pi*i*k/m)` |
| 440 | `c2037a8e` | `Rule` | `Wilkinson Polynomial Sensitivity` | `roots of prod_(k=1..20) (x - k) perturbed at the x**19 coefficient by 2**(-23) move by O(1) (up to complex), illustrating ill-conditioned eigenproblems of companion matrices` |
| 441 | `62ea8432` | `Rule` | `Bauer-Fike Theorem` | `diagonalizable A = V*Lambda*V**(-1), any eigenvalue mu of A + E satisfies min_i abs(mu - lambda_i) <= kappa_p(V)*norm(E)_p for p = 1, 2, inf, F` |
| 442 | `7a9a7ef1` | `Rule` | `Bauer-Fike Normal Case` | `normal A has kappa_2(V) = 1 so min_i abs(mu - lambda_i) <= norm(E)_2` |
| 443 | `32305326` | `Rule` | `Elsner Theorem` | `matching distance between sigma(A) and sigma(B) is at most (norm(A)_2 + norm(B)_2)**(1 - 1/n)*norm(A - B)_2**(1/n)` |
| 444 | `f82643cc` | `Rule` | `Henrici Departure from Normality` | `dep(A) = sqrt(norm(A)_F**2 - sum_i abs(lambda_i)**2) >= 0, zero iff A normal; unitarily invariant, equals norm(N)_F in any Schur form` |
| 445 | `54d45a4d` | `Rule` | `Davis-Kahan sin(Theta) Theorem` | `for Hermitian A, orthonormal Y with M = Y^H*A*Y and residual R = A*Y - Y*M, if the eigenvalues of A belonging to the complementary invariant subspace are separated by delta > 0 from the spectrum of M then norm(sin Theta(X, Y))_(2,F) <= norm(R)_(2,F)/delta` |
| 446 | `07f2d840` | `Rule` | `Davis-Kahan Eigenvector Form (Yu-Wang-Samworth)` | `for unit leading eigenvectors v of A and v~ of A + E (Hermitian) with gap delta = lambda_1(A) - lambda_2(A) (in terms of A only), sin theta(v, v~) <= 2*norm(E)_2/delta` |
| 447 | `4edac353` | `Rule` | `Wedin sin(theta) Theorem (SVD)` | `left and right singular subspace perturbation: max(norm(sin Phi), norm(sin Theta)) <= max(norm(R), norm(S))/delta with residuals R, S and singular value gap delta` |
| 448 | `a8066a12` | `Rule` | `Subspace Distance` | `for orthonormal bases X, Y, norm(sin Theta(X, Y))_2 = norm(X X^H - Y Y^H)_2 when the subspaces have equal dimension; singular values of X^H*Y are cos(theta_i)` |
| 449 | `53a55054` | `Rule` | `Invariant Subspace Perturbation (Stewart-Sun)` | `sep(A_11, A_22) = min_(norm(X)_F = 1) norm(A_11*X - X*A_22)_F governs sensitivity of an invariant subspace; condition number ~ norm(E)/sep` |
| 450 | `2028ea0f` | `Rule` | `Eigenvector Sensitivity (Hermitian, simple)` | `sin theta(x_k, x~_k) <~ norm(E)_2 / min_(j != k) abs(lambda_k - lambda_j) to first order` |
| 451 | `691f9208` | `Rule` | `Spectral Projector Condition` | `norm(P_lambda)_2 = kappa(lambda) = 1/cos theta for simple lambda; norm(P) >= 1 with equality iff P orthogonal (normal case)` |
| 452 | `178cfe08` | `Rule` | `Backward Stability of Eigen Algorithms` | `computed eigenpairs (lambda~, x~) satisfy (A + E)*x~ = lambda~*x~ with norm(E)_2 <= c(n)*u*norm(A)_2 (u = unit roundoff) for QR algorithm; forward error ~ kappa(lambda)*u*norm(A)` |
| 453 | `69157f7a` | `Rule` | `Pseudospectrum (Resolvent Definition)` | `sigma_eps(A) = {z : norm((z*I - A)**(-1))_2 >= 1/eps}` |
| 454 | `75c4dddb` | `Rule` | `Pseudospectrum (Perturbation Definition)` | `sigma_eps(A) = {z : z in sigma(A + E) for some norm(E)_2 <= eps} = {z : sigma_min(z*I - A) <= eps}` |
| 455 | `bae81013` | `Rule` | `Pseudospectrum (Pseudomode Definition)` | `z in sigma_eps(A) iff exists unit x with norm((A - z*I)*x)_2 <= eps` |
| 456 | `ba8f37eb` | `Rule` | `Pseudospectrum Inclusions` | `for normal A, sigma_eps(A) = union of closed eps-discs around the eigenvalues; for diagonalizable A = V*Lambda*V**(-1), sigma(A) + B_eps subset sigma_eps(A) subset sigma(A) + B_(eps*kappa_2(V)) (Bauer-Fike)` |
| 457 | `676d4f8f` | `Rule` | `Kreiss Matrix Theorem` | `K(A) <= sup_(k >= 0) norm(A**k) <= e*n*K(A) with K(A) = sup_(abs(z) > 1) (abs(z) - 1)*norm((z*I - A)**(-1)); a continuous-time analog bounds sup_t norm(e**(t*A)) by e*n times sup_(Re z > 0) Re(z)*norm((z*I - A)**(-1))` |
| 458 | `39921729` | `Rule` | `Transient Growth Lower Bound` | `sup_t norm(e**(t*A)) >= alpha_eps/eps where alpha_eps = sup{Re(z) : z in sigma_eps(A)} is the eps-pseudospectral abscissa (when alpha(A) <= 0)` |
| 459 | `ad850321` | `Rule` | `Non-Normality Measures` | `departure from normality dep(A); Kreiss constant; numerical abscissa omega(A) = lambda_max((A + A^H)/2); condition number of eigenvector matrix kappa(V); all are 1 or 0 for normal A` |
| 460 | `b646c949` | `Rule` | `Schur-form Growth Bound (Henrici/Van Loan)` | `with Schur form A = U*(D + N)*U^H (D diagonal, N strictly upper triangular), norm(e**(t*A))_2 <= e**(t*alpha(A)) * sum_(k=0..n-1) (t*norm(N)_2)**k/k! for t >= 0` |
| 461 | `92d70b02` | `Rule` | `Numerical Abscissa vs Spectral Abscissa` | `omega(A) >= alpha(A); initial growth d/dt norm(e**(t*A)) at t = 0 equals omega(A); e**(t*A) can grow transiently if omega(A) > 0 > alpha(A)` |
| 462 | `6dd5ea9d` | `Rule` | `Pseudospectral Abscissa and Radius` | `alpha_eps(A) = sup Re sigma_eps(A), rho_eps(A) = sup abs sigma_eps(A); rho_eps(A) <= rho(A) + eps*kappa(V)` |


### Part P08 — EIGENVALUE ALGORITHMS  (leaves 463..528)


#### P08.C01 Eigenvalue Algorithms Table (n x n matrix, flops leading order, u = unit roundoff)  (leaves 463..528, 66 leaves)

| ord | key | kind | expression | method / cost / convergence |
|---:|:---|:---|:---|:---|
| | | | **Single-vector and subspace iterations** | |
| 463 | `2f4e644b` | `Row` | `Power method` | `x_(k+1) = A*x_k/norm(A*x_k); converges to dominant eigenvector if abs(lambda_1) > abs(lambda_2) and x_0 has a component along it; error ratio (abs(lambda_2)/abs(lambda_1))**k; cost O(nnz) per step` |
| 464 | `e0a7c0be` | `Row` | `Power method eigenvalue error (symmetric)` | `Rayleigh quotient error decays like (lambda_2/lambda_1)**(2*k) (twice the rate of the vector)` |
| 465 | `9cdc2231` | `Row` | `Power method with shift` | `apply the power method to A - sigma*I; for real spectrum lambda_1 > lambda_2 >= ... >= lambda_n the ratio max(abs(lambda_2 - sigma), abs(lambda_n - sigma))/abs(lambda_1 - sigma) is minimized by sigma = (lambda_2 + lambda_n)/2` |
| 466 | `a364f2d2` | `Row` | `Inverse iteration` | `solve (A - sigma*I)*y_(k+1) = x_k, normalize; converges to eigenvalue nearest sigma with ratio abs(lambda_c - sigma)/abs(lambda_next - sigma); one LU factorization O(n**3) reused (O(n) for tridiagonal)` |
| 467 | `d40ef03b` | `Row` | `Rayleigh quotient iteration (RQI)` | `sigma_k = R(x_k) each step; local convergence cubic for Hermitian A, quadratic for non-Hermitian; global convergence not guaranteed (may converge to unintended eigenpair)` |
| 468 | `30b3950a` | `Row` | `Subspace (simultaneous / orthogonal) iteration` | `Q_0 in R**(n x p); Z = A*Q_k; Q_(k+1)*R = Z (QR); converges to dominant invariant subspace at rate abs(lambda_(p+1)/lambda_p)**k` |
| 469 | `4f55b6f2` | `Row` | `Block power with Rayleigh-Ritz` | `add a small projected eigenproblem each iteration; Ritz values converge at rate (lambda_(p+1)/lambda_k)**(2*k) for symmetric` |
| 470 | `b3161055` | `Row` | `Deflation (Hotelling / Wielandt)` | `Hotelling A - lambda_1*x_1*x_1^T for symmetric A; Wielandt A - x_1*v^H with v^H*x_1 = lambda_1 removes one eigenvalue; numerically unstable in repeated use` |
| 471 | `61aa2b6c` | `Row` | `Chebyshev-accelerated power / polynomial filtering` | `iterate with p(A), p a Chebyshev polynomial that damps the unwanted part of the spectrum; convergence factor about exp(-2*sqrt(gap/spread)) per matvec instead of 1 - gap/spread` |
| | | | **Dense QR algorithm** | |
| 472 | `a5b629fe` | `Row` | `Hessenberg reduction` | `A = Q*H*Q^H by Householder reflectors, about (10/3)*n**3 flops (Q not formed; another (4/3)*n**3-type cost to accumulate Q), backward stable; makes each QR step O(n**2)` |
| 473 | `63c6689b` | `Row` | `Symmetric tridiagonal reduction` | `A = Q*T*Q^T with T tridiagonal, about (4/3)*n**3 flops without Q; accumulating Q costs another (4/3)*n**3` |
| 474 | `a10f7cff` | `Row` | `Basic QR algorithm` | `A_k = Q_k*R_k, A_(k+1) = R_k*Q_k = Q_k^H*A_k*Q_k; unitarily similar iterates; converges to Schur form with rate abs(lambda_(i+1)/lambda_i) on subdiagonal entries` |
| 475 | `5de52ab1` | `Row` | `QR with Rayleigh shift` | `shift sigma = (A_k)_(nn); local quadratic convergence (cubic for symmetric) but can stagnate (e.g. on [0, 1; 1, 0])` |
| 476 | `941f9327` | `Row` | `Wilkinson shift` | `shift = eigenvalue of trailing 2x2 block closer to (A_k)_(nn); guarantees global convergence for symmetric tridiagonal; cubic local convergence; ~2 iterations per eigenvalue` |
| 477 | `f16a1e6d` | `Row` | `Francis double-shift step` | `implicit QR step with shifts s_1, s_2 (complex conjugate pair from trailing 2x2) in real arithmetic by chasing a bulge, O(n**2) per sweep on Hessenberg` |
| 478 | `20236a08` | `Row` | `Multishift / small-bulge QR with aggressive early deflation` | `Braman-Byers-Mathias: O(n**3) with large constants reduced, level-3 BLAS; standard in LAPACK xHSEQR` |
| 479 | `d98a9683` | `Row` | `Implicit Q theorem` | `if Q*H = A*Q with H unreduced Hessenberg and Q's first column fixed, Q (and H) are unique up to signs; justifies implicit shifts` |
| 480 | `5c36ef58` | `Row` | `Deflation criterion` | `set h_(i+1,i) = 0 when abs(h_(i+1,i)) <= u*(abs(h_(ii)) + abs(h_(i+1,i+1)))` |
| 481 | `f75615ec` | `Row` | `Balancing` | `diagonal similarity D**(-1)*A*D to equalize row and column norms before the eigenproblem (xGEBAL); permutes to isolate eigenvalues` |
| 482 | `9da81149` | `Row` | `Real Schur via QR` | `converges to quasi-triangular form; eigenvectors by back-substitution on T then multiplied by Q (xTREVC)` |
| 483 | `17bfd3d0` | `Row` | `Reordering of Schur form` | `swap adjacent diagonal blocks via Sylvester equation / Givens rotations (xTRSEN) to get an invariant subspace for chosen eigenvalues` |
| | | | **Symmetric tridiagonal and special solvers** | |
| 484 | `af2ec6bf` | `Row` | `Jacobi eigenvalue algorithm` | `sequence of plane (Givens) rotations that annihilate off-diagonal entries (classical: largest entry; cyclic sweeps); asymptotically quadratically convergent; several times slower than tridiagonal QR but highly accurate in the relative sense for positive definite matrices after scaling` |
| 485 | `a1f00474` | `Row` | `Jacobi rotation angle` | `tan(2*theta) = 2*A_(pq)/(A_(qq) - A_(pp)); off-diagonal norm decreases by 2*A_(pq)**2 each rotation (Frobenius)` |
| 486 | `39b6750e` | `Row` | `One-sided Jacobi (Hestenes) SVD` | `orthogonalize columns of A by plane rotations; high relative accuracy for scaled graded matrices` |
| 487 | `afd89533` | `Row` | `Bisection with Sturm sequence` | `number of eigenvalues of symmetric tridiagonal T below x equals the number of negative pivots in LDL^T of T - x*I; bisection to accuracy tol costs O(n*log(1/tol)) per eigenvalue` |
| 488 | `26512d7f` | `Row` | `Sturm sequence recurrence` | `d_1 = a_1 - x, d_i = a_i - x - b_(i-1)**2/d_(i-1); count of negative d_i = number of eigenvalues < x` |
| 489 | `911d6e31` | `Row` | `Tridiagonal QL/QR implicit` | `O(n**2) for all eigenvalues, O(n**3) for eigenvectors; (EISPACK tql2, LAPACK xSTEQR)` |
| 490 | `bc25ee70` | `Row` | `Divide and conquer (Cuppen)` | `split T = diag(T_1, T_2) + rho*v*v^T, solve the two halves recursively, merge via the secular equation 1 + rho*sum z_i**2/(d_i - lambda) = 0; O(n**3) worst case, empirically about O(n**2.3) with deflation; LAPACK xSTEDC` |
| 491 | `49e4b984` | `Row` | `Gu-Eisenstat stable D&C` | `recompute z via Lowner formula to guarantee orthogonality of computed eigenvectors` |
| 492 | `59cc1151` | `Row` | `MRRR (Multiple Relatively Robust Representations)` | `Dhillon-Parlett: O(n) per eigenvector for symmetric tridiagonal, O(n**2) for all; xSTEMR; uses LDL^T representations and twisted factorizations` |
| 493 | `d7ac076c` | `Row` | `dqds algorithm` | `differential quotient-difference with shifts for bidiagonal SVD / positive definite tridiagonal eigenvalues to high relative accuracy` |
| 494 | `d3107255` | `Row` | `Twisted factorization eigenvector` | `for eigenvalue approximation lambda~ choose twist index r minimizing abs(gamma_r) to compute eigenvector in O(n)` |
| 495 | `82f7d66b` | `Row` | `Spectrum slicing` | `LDL^T factorizations of A - sigma*I count eigenvalues in intervals (inertia/Sylvester) to partition work` |
| | | | **Krylov and large sparse methods** | |
| 496 | `7d72614c` | `Row` | `Krylov subspace` | `K_m(A, b) = span{b, A*b, ..., A**(m-1)*b}; dimension equals the degree of the minimal polynomial of b w.r.t. A at most` |
| 497 | `aac39cb5` | `Row` | `Arnoldi process` | `A*V_m = V_m*H_m + h_(m+1,m)*v_(m+1)*e_m^T, V_m orthonormal, H_m upper Hessenberg; Ritz values = eig(H_m); cost O(m**2*n) plus m matvecs` |
| 498 | `7a043568` | `Row` | `Lanczos process (Hermitian)` | `A*V_m = V_m*T_m + beta_m*v_(m+1)*e_m^T, T_m = tridiag(beta, alpha, beta); three-term recurrence; O(m*n) storage if no reorthogonalization` |
| 499 | `8f4d7892` | `Row` | `Lanczos loss of orthogonality` | `Paige: loss of orthogonality occurs exactly when a Ritz value converges; remedies: full, selective (Parlett-Scott) or periodic reorthogonalization` |
| 500 | `4b7be492` | `Row` | `Lanczos convergence (Kaniel-Paige-Saad)` | `tan theta(q_1, K_m) bound for extreme eigenvalue: lambda_1 error <= (lambda_n - lambda_1)*(tan theta_1/T_(m-1)(1 + 2*gamma_1))**2 with gamma_1 = (lambda_2 - lambda_1)/(lambda_n - lambda_2), T Chebyshev polynomial of the first kind` |
| 501 | `38156059` | `Row` | `Lanczos rate` | `extreme eigenvalue converges with factor ~ exp(-2*m*sqrt(gamma)) where gamma is the relative gap; interior eigenvalues converge much slower` |
| 502 | `b7e55ce8` | `Row` | `Implicitly restarted Arnoldi (IRAM, ARPACK)` | `restart with polynomial filter using unwanted Ritz values as shifts via implicit QR; fixed memory O(n*k); eigs in MATLAB/SciPy` |
| 503 | `a59b1c97` | `Row` | `Krylov-Schur (Stewart)` | `restart by truncating the Krylov decomposition in Schur form, easier deflation/locking than IRAM; SLEPc default` |
| 504 | `76c8f410` | `Row` | `Thick-restart Lanczos` | `keep k Ritz vectors and restart; equivalent to implicit restart for symmetric case (TRLan, PRIMME)` |
| 505 | `2ec26ccb` | `Row` | `Shift-and-invert Krylov` | `apply Lanczos/Arnoldi to (A - sigma*I)**(-1) to find eigenvalues near sigma; needs sparse factorization; transforms interior into extreme spectrum` |
| 506 | `dfa0e830` | `Row` | `Jacobi-Davidson` | `expand subspace with correction t solving (I - u*u^H)*(A - theta*I)*(I - u*u^H)*t = -r approximately; locally quadratic with exact solves, cubic for symmetric` |
| 507 | `b614fc52` | `Row` | `Davidson method` | `expands subspace with preconditioned residual t = (D - theta*I)**(-1)*r for diagonally dominant A (quantum chemistry); Olsen/Liu variants` |
| 508 | `f2f5fb10` | `Row` | `LOBPCG` | `locally optimal block preconditioned CG for symmetric (generalized) problems; x_(k+1) in span{x_k, x_(k-1), T*r_k}, Rayleigh-Ritz on the 3-block basis; no factorization required` |
| 509 | `71007736` | `Row` | `Subspace iteration with Chebyshev filter (CheFSI)` | `dense Chebyshev polynomial filter of degree m with Rayleigh-Ritz; popular in electronic structure` |
| 510 | `ca85e2d3` | `Row` | `Lanczos for SVD (Golub-Kahan bidiagonalization)` | `A*V = U*B, A^H*U = V*B^H with B bidiagonal; Ritz singular values; LSQR/LSMR rely on it` |
| 511 | `3437c4e2` | `Row` | `Randomized range finder (Halko-Martinsson-Tropp)` | `Y = A*Omega with Gaussian Omega (n x (k + p), oversampling p >= 2), Q = orth(Y); then E*norm(A - Q*Q^H*A)_F <= sqrt(1 + k/(p - 1)) * sqrt(sum_(j>k) sigma_j**2)` |
| 512 | `8a5bed4c` | `Row` | `Randomized SVD spectral-norm bound` | `E*norm(A - Q*Q^H*A)_2 <= (1 + sqrt(k/(p - 1)))*sigma_(k+1) + (e*sqrt(k + p)/p)*sqrt(sum_(j>k) sigma_j**2); B = Q^H*A then SVD of the small B gives A ~ (Q*U_B)*Sigma_B*V_B^H; cost O(m*n*(k + p))` |
| 513 | `47417f08` | `Row` | `Randomized power iteration` | `use Y = (A*A^H)**q * A * Omega with reorthogonalization between multiplications; E*norm(A - Q*Q^H*A)_2 <= [(1 + sqrt(k/(p - 1)))*sigma_(k+1)**(2*q+1) + (e*sqrt(k + p)/p)*(sum_(j>k) sigma_j**(2*(2*q+1)))**(1/2)]**(1/(2*q+1))` |
| 514 | `ed994908` | `Row` | `Nystrom approximation (PSD)` | `A ~ (A*Omega)*(Omega^H*A*Omega)**(+)*(A*Omega)^H; rank-k approximation from sketch; error bound in nuclear norm relative to best rank-k` |
| 515 | `bd6d77ef` | `Row` | `Hutchinson trace estimator` | `tr(A) ~ (1/m)*sum_i z_i^T*A*z_i with Rademacher z_i; unbiased with variance 2*(norm(A)_F**2 - sum_j A_(jj)**2)/m for symmetric A; Hutch++ attains relative error eps with O(1/eps) matvecs for PSD A` |
| 516 | `417a4a48` | `Row` | `Stochastic Lanczos quadrature` | `tr(f(A)) ~ (n/m)*sum_i e_1^T*f(T_i)*e_1 using Lanczos from random vectors; used for log-det, spectral density estimation` |
| 517 | `123d39e3` | `Row` | `Kernel polynomial method` | `expands spectral density in Chebyshev polynomials with Jackson damping; moments mu_k = tr(T_k(A~))/n estimated stochastically` |
| 518 | `9a98359d` | `Row` | `FEAST algorithm` | `approximate the spectral projector P = (1/(2*pi*i))*contour integral over a contour enclosing the target interval of (z*I - A)**(-1) dz by quadrature; subspace iteration with the filtered subspace and Rayleigh-Ritz; finds all eigenvalues inside the contour; linear convergence, rate set by the rational filter` |
| 519 | `aa3c9f72` | `Row` | `Sakurai-Sugiura / contour Hankel methods` | `block moments of the resolvent on contours form Hankel pencil whose eigenvalues are the interior eigenvalues` |
| 520 | `cf67ee77` | `Row` | `Harmonic Ritz values` | `Ritz values of (A - sigma*I)**(-1) computed from a Krylov space of A without factorization (Petrov-Galerkin with test space (A - sigma*I)*K); good approximations to interior eigenvalues near sigma` |
| 521 | `a62cd42d` | `Row` | `Refined Ritz vectors` | `minimize norm(A*x - theta*x) over the Krylov subspace; guaranteed residual convergence` |
| 522 | `4e75473a` | `Row` | `Residual norms in Lanczos` | `for Ritz pair (theta_i, y_i = V_m*s_i): norm(A*y_i - theta_i*y_i) = abs(beta_m*e_m^T*s_i) computed from T_m without forming y_i` |
| | | | **Cost and convergence summary** | |
| 523 | `2c4cb0e6` | `Row` | `Dense nonsymmetric eigenvalues (QR)` | `O(n**3), ~10*n**3 flops; eigenvectors ~25*n**3` |
| 524 | `18b0ab5f` | `Row` | `Dense symmetric eigenvalues` | `(4/3)*n**3 for tridiagonal reduction plus O(n**2) for eigenvalues; with vectors add (4/3)*n**3 to form Q and about 6*n**3 for QR iteration vectors (about 9*n**3 total); divide-and-conquer and MRRR lower the last term` |
| 525 | `6231829a` | `Row` | `Dense SVD (Golub-Kahan-Reinsch, m >= n)` | `singular values only about 4*m*n**2 - (4/3)*n**3 flops; all of U, Sigma, V for square matrices about 21*n**3 (4*m**2*n + 8*m*n**2 + 9*n**3); R-SVD (QR first) is cheaper when m >> n` |
| 526 | `e40ac516` | `Row` | `Power iteration vs Lanczos` | `power rate ratio rho vs Lanczos rate ~ exp(-2*sqrt(gap/spread)): square-root speedup, analogous to CG vs steepest descent` |
| 527 | `bc822a6f` | `Row` | `QZ algorithm` | `generalized Schur A = Q*S*Z^H, B = Q*T*Z^H (S upper (quasi-)triangular, T upper triangular); generalized eigenvalues s_ii/t_ii; about 30*n**3 flops for values only and 66*n**3 with Q and Z` |
| 528 | `f35b2d9f` | `Row` | `Cost of matrix-vector based eigen solvers` | `m Lanczos/Arnoldi steps cost m matvecs + O(n*m) (Lanczos) / O(n*m**2) (Arnoldi) flops; storage O(n*m)` |


### Part P09 — GENERALIZED, QUADRATIC, NONLINEAR & TENSOR EIGENPROBLEMS  (leaves 529..610)


#### P09.C01 Generalized and Nonlinear Eigenproblems  (leaves 529..561, 33 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 529 | `2cc1a787` | `Rule` | `Generalized Eigenproblem Definition` | `A*x = lambda*B*x with x != 0; eigenvalues are roots of det(A - lambda*B); pencil (A, B) regular if det(A - lambda*B) is not identically zero` |
| 530 | `a88a6719` | `Rule` | `Infinite and Indeterminate Eigenvalues` | `B singular gives infinite eigenvalues (lambda = inf, B*x = 0 with A*x != 0 in the 1/lambda formulation); singular pencil if det(A - lambda*B) = 0 for all lambda` |
| 531 | `d27bfa83` | `Rule` | `Generalized Eigenvalue Count` | `regular pencil of size n has n eigenvalues counting infinite ones; degree of det(A - lambda*B) = n - (number of infinite eigenvalues)` |
| 532 | `a86a44a1` | `Rule` | `Weierstrass Canonical Form` | `regular pencil is equivalent via P*(A - lambda*B)*Q to diag(J - lambda*I, I - lambda*N) with J Jordan (finite eigenvalues) and N nilpotent (infinite eigenvalues)` |
| 533 | `8edfe7e7` | `Rule` | `Kronecker Canonical Form` | `general (singular) pencil decomposes into Jordan blocks (finite), nilpotent blocks (infinite), and left/right minimal-index singular blocks L_k, L_k^T` |
| 534 | `c2810f1a` | `Rule` | `Symmetric-Definite Pencil` | `A Hermitian, B Hermitian positive definite => real eigenvalues, B-orthogonal eigenvectors x_i^H*B*x_j = delta_(ij), diagonalizable by congruence X^H*A*X = Lambda, X^H*B*X = I` |
| 535 | `57a52b22` | `Rule` | `Cholesky Reduction` | `B = L*L^H, C = L**(-1)*A*L**(-H) Hermitian; eigenvalues of C equal those of the pencil, x = L**(-H)*y; accuracy degrades with kappa(B)` |
| 536 | `990413e0` | `Rule` | `Generalized Rayleigh Quotient Bounds` | `lambda_min <= x^H*A*x/x^H*B*x <= lambda_max; Courant-Fischer holds for the pencil` |
| 537 | `5431c853` | `Rule` | `Generalized Eigenvalue Equivalent Forms` | `A*x = lambda*B*x <=> B**(-1)*A*x = lambda*x (B invertible) <=> (A - sigma*B)**(-1)*B*x = (lambda - sigma)**(-1)*x (shift-and-invert)` |
| 538 | `cdceb40c` | `Rule` | `Generalized Schur (QZ) Theorem` | `for any square A, B there are unitary Q, Z with Q^H*A*Z = S, Q^H*B*Z = T upper triangular; eigenvalues are s_ii/t_ii (with t_ii = 0 meaning infinite)` |
| 539 | `c46f2a3a` | `Rule` | `Real QZ` | `for real pencils, real orthogonal Q, Z with S quasi-triangular and T triangular` |
| 540 | `6d704067` | `Rule` | `Moler-Stewart QZ Cost and Stability` | `backward stable, about 30*n**3 flops for eigenvalues, 66*n**3 with vectors; Hessenberg-triangular reduction first costs about 8*n**3` |
| 541 | `b9076a5b` | `Rule` | `Chordal Metric for Pencils` | `chi(lambda, mu) = abs(lambda - mu)/(sqrt(1 + abs(lambda)**2)*sqrt(1 + abs(mu)**2)) is the natural distance between generalized eigenvalues (treats lambda = inf as an ordinary point on the Riemann sphere); perturbation theory of pencils is stated in chi (Stewart-Sun)` |
| 542 | `cebc07f2` | `Rule` | `Hermitian Pencil with Indefinite B` | `eigenvalues occur as real or complex conjugate pairs; may be non-diagonalizable; Krein signature of real eigenvalues` |
| 543 | `d3ab5968` | `Rule` | `Definite Pencil` | `A, B Hermitian with min over unit x of sqrt((x^H*A*x)**2 + (x^H*B*x)**2) > 0 (Crawford number); then simultaneously diagonalizable by congruence, eigenvalues real` |
| 544 | `61835c0b` | `Rule` | `Generalized Eigenproblem Orthogonality` | `x_i^H*B*x_j = 0 for i != j and x_i^H*A*x_j = 0 for i != j (distinct eigenvalues)` |
| 545 | `ff0e7faf` | `Rule` | `Vibration Modes` | `M*q'' + K*q = 0 with M SPD, K symmetric PSD: q = x*e**(i*omega*t), K*x = omega**2*M*x; natural frequencies omega_k = sqrt(lambda_k) with M-orthogonal mode shapes` |
| 546 | `19916ed2` | `Rule` | `Generalized Eigenproblem for Buckling` | `K*x = lambda*K_G*x critical load factors lambda; smallest positive eigenvalue is the buckling load` |
| 547 | `250ecd62` | `Rule` | `Rayleigh Quotient for Vibration` | `omega**2 = (x^T*K*x)/(x^T*M*x); Rayleigh principle: omega_1**2 = min R; upper bound for fundamental frequency from any trial shape` |
| 548 | `d098502f` | `Rule` | `Quadratic Eigenvalue Problem` | `(lambda**2*M + lambda*C + K)*x = 0, 2n eigenvalues (if M nonsingular); damped vibrations, gyroscopic systems` |
| 549 | `4f99ccee` | `Rule` | `Linearization of QEP (first companion)` | `[0, I; -K, -C] [x; lambda*x] = lambda [I, 0; 0, M] [x; lambda*x]; other linearizations (second companion, symmetric linearizations of Mackey-Mackey-Mehl-Mehrmann) preserve structure` |
| 550 | `76112015` | `Rule` | `Polynomial Eigenvalue Problem` | `P(lambda)*x = (sum_(k=0..d) lambda**k*A_k)*x = 0; n*d eigenvalues for regular P with nonsingular A_d; linearized to nd x nd pencil (companion form)` |
| 551 | `098f3780` | `Rule` | `Hyperbolic QEP` | `M, C, K Hermitian, M > 0, (x^H*C*x)**2 > 4*(x^H*M*x)*(x^H*K*x) for all x != 0 => all 2n eigenvalues are real, n primary and n secondary separated by a gap, with n linearly independent eigenvectors in each group (Duffin); if also C > 0, K > 0 the system is overdamped and all eigenvalues are negative` |
| 552 | `8f78461f` | `Rule` | `Gyroscopic QEP` | `M, K symmetric, G skew-symmetric: eigenvalues symmetric about both axes (come in quadruples lambda, -lambda, conj, -conj); stable iff all eigenvalues purely imaginary` |
| 553 | `44810eb5` | `Rule` | `Palindromic and T-Palindromic QEP` | `(lambda**2*A^T + lambda*B + A)*x = 0 with B = B^T: eigenvalues come in pairs (lambda, 1/lambda); arises in rail track and crack models` |
| 554 | `8e7fde5e` | `Rule` | `Quadratic Residual Bound (Backward Error)` | `eta(x, lambda) = norm(P(lambda)*x)/((sum abs(lambda)**k*norm(A_k))*norm(x)) is the normwise backward error of an approximate eigenpair` |
| 555 | `41bbb4f3` | `Rule` | `Nonlinear Eigenvalue Problem` | `T(lambda)*x = 0 with T an analytic matrix-valued function; Newton's method on (T(lambda)*x, v^H*x - 1) = 0 converges locally quadratically; applications: delay equations, fluid-structure, photonics` |
| 556 | `e4aa86c5` | `Rule` | `Rational Eigenvalue Problem` | `T(lambda) = A_0 - lambda*B_0 + sum_j (lambda/(s_j - lambda))*C_j with low-rank C_j; solved by linearization after partial fractions` |
| 557 | `59c0edd8` | `Rule` | `Delay Eigenvalue Problem` | `(-lambda*I + A_0 + A_1*e**(-tau*lambda))*x = 0, infinitely many eigenvalues; stability iff all roots have Re(lambda) < 0` |
| 558 | `ccf0dc95` | `Rule` | `Residual Inverse Iteration` | `x_(k+1) = T(sigma)**(-1)*T(lambda_k)*x_k; Beyn contour integral method and NLEIGS (rational Krylov) for nonlinear eigenproblems` |
| 559 | `46bcf71d` | `Rule` | `Eigenvalue Problem for Matrix Pencils in Control` | `Hamiltonian eigenproblem [A, -G; -Q, -A^T] has eigenvalues symmetric about the imaginary axis (lambda, -conj(lambda)); stable invariant subspace gives the CARE solution X (see Riccati)` |
| 560 | `346e4821` | `Rule` | `Symplectic Eigenvalues: symplectic matrices have spectrum closed under lambda` | `1/lambda and conj; Hamiltonian matrices closed under lambda -> -lambda and conj` |
| 561 | `0b971eae` | `Rule` | `Williamson Theorem` | `any real symmetric PD M has M = S^T*diag(D, D)*S with S symplectic and symplectic eigenvalues d_i > 0 (d_i = positive eigenvalues of i*J*M); used in quantum optics` |


#### P09.C02 Tensor Eigenvalues (symmetric order-m tensors A, vector x in R**n)  (leaves 562..575, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 562 | `372ba292` | `Rule` | `Tensor Apply Notation` | `(A*x**(m-1))_i = sum_(i_2..i_m) A_(i,i_2,...,i_m)*x_(i_2)*...*x_(i_m); A*x**m = x^T*(A*x**(m-1)) = sum A_(i_1..i_m)*x_(i_1)*...*x_(i_m)` |
| 563 | `9d6945b4` | `Rule` | `Z-eigenvalue (Qi, Lim l**2)` | `A*x**(m-1) = lambda*x with norm(x)_2 = 1; real Z-eigenpairs are critical points of A*x**m on the unit sphere; lambda = A*x**m` |
| 564 | `ad1a5c1d` | `Rule` | `H-eigenvalue (Qi, Lim l**m)` | `A*x**(m-1) = lambda*x**[m-1] (entrywise power x_i**(m-1)); for even m with symmetric A, lambda = A*x**m/ norm(x)_m**m at critical points on the l**m sphere` |
| 565 | `1e9e860f` | `Rule` | `E-eigenvalue (Qi)` | `A*x**(m-1) = lambda*x, x^T*x = 1 over C (complex eigenpairs); Z-eigenvalues are real E-eigenvalues with real x` |
| 566 | `54177879` | `Rule` | `Number of Eigenvectors (Cartwright-Sturmfels)` | `a generic tensor of order m > 2 in C**(n x ... x n) has ((m-1)**n - 1)/(m - 2) eigenvectors up to scale (E-eigenpairs, counted over C); for m = 3, n = 2 there are 3` |
| 567 | `eb3601a7` | `Rule` | `Characteristic Polynomial Degree (Qi)` | `the eigenvalue (H-type) characteristic polynomial of an order-m, dimension-n tensor has degree n*(m-1)**(n-1)` |
| 568 | `1fe1787e` | `Rule` | `Perron-Frobenius for Tensors (Chang-Pearson-Zhang)` | `nonnegative irreducible tensor has a positive H-eigenvalue rho(A) = spectral radius with positive eigenvector; Collatz-Wielandt analog holds` |
| 569 | `70da06b7` | `Rule` | `Z-eigenvalue Power Method (SS-HOPM)` | `x_(k+1) = (A*x_k**(m-1) + alpha*x_k)/norm(...) with shift alpha large enough converges to a local Z-eigenpair of symmetric A (Kolda-Mayo)` |
| 570 | `30da3f43` | `Rule` | `Best Rank-One Approximation` | `for symmetric tensor A the maximizer of abs(A*x**m) over unit x gives the largest-magnitude Z-eigenvalue lambda_max, with best rank-one approx lambda*x**(tensor m); lambda_max equals the spectral norm of A` |
| 571 | `d97e6044` | `Rule` | `Matrix Case Consistency` | `for m = 2, H-, Z-, and E-eigenvalues reduce to the usual eigenvalues of the symmetric matrix A` |
| 572 | `89d67690` | `Rule` | `Singular Values of Tensors (Lim)` | `critical values of A(x, y, z) = sum a_(ijk)*x_i*y_j*z_k on the product of unit spheres (l**2 case); the largest is the spectral norm of A` |
| 573 | `1e56ca3b` | `Rule` | `Orthogonally Decomposable Tensors` | `A = sum_i lambda_i*v_i**(tensor m) with orthonormal v_i: Z-eigenpairs (lambda_i, v_i) exactly (plus others), power iteration + deflation recovers the decomposition (used in tensor methods for latent-variable models)` |
| 574 | `1d7b4178` | `Rule` | `Tensor Gershgorin Row Bound` | `every H-eigenvalue satisfies abs(lambda) <= max_i sum_(i_2..i_m) abs(A_(i,i_2,...,i_m)) (Qi)` |
| 575 | `657c81c6` | `Rule` | `Multilinear PageRank` | `x = alpha*R*(x tensor x) + (1 - alpha)*v with R a stochastic transition tensor; Z-eigenvector-like fixed point of a quadratic map; unique solution for alpha < 1/(m - 1)` |


#### P09.C03 Operator Spectra  (leaves 576..610, 35 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 576 | `0a913067` | `Rule` | `Spectrum of a Bounded Operator` | `sigma(T) = {lambda in C : T - lambda*I not invertible} compact, nonempty subset of C, rho(T) = max abs(sigma(T)) = lim norm(T**k)**(1/k) <= norm(T) (complex Banach space)` |
| 577 | `ab23abe1` | `Rule` | `Point, Continuous and Residual Spectrum` | `sigma_p (eigenvalues), sigma_c (T - lambda*I injective with dense range but unbounded inverse), sigma_r (injective, range not dense); for self-adjoint T the residual spectrum is empty` |
| 578 | `66de2352` | `Rule` | `Approximate Point Spectrum: lambda in sigma_ap(T) iff exists unit x_n with norm((T - lambda*I)*x_n)` | `0 (Weyl sequence); contains boundary of sigma(T)` |
| 579 | `7419782a` | `Rule` | `Essential Spectrum and Weyl's Theorem` | `sigma_ess(T + K) = sigma_ess(T) for compact K (Weyl); discrete spectrum = isolated eigenvalues of finite multiplicity outside sigma_ess for self-adjoint T` |
| 580 | `6e15b25f` | `Rule` | `Compact Operator Spectrum (Riesz-Schauder)` | `sigma(K) is at most countable with 0 the only possible accumulation point; nonzero lambda in sigma(K) are eigenvalues of finite multiplicity` |
| 581 | `a628cead` | `Rule` | `Fredholm Alternative` | `for compact K and lambda != 0, either (K - lambda*I)*x = f has a unique solution for every f, or K*x = lambda*x has a nontrivial solution; in the latter case (K - lambda*I)*x = f is solvable iff f is orthogonal to N(K^* - conj(lambda)*I)` |
| 582 | `8d78643e` | `Rule` | `Fredholm Index` | `operator T with finite-dimensional kernel and cokernel has index dim N(T) - dim N(T^*); index(T + K) = index(T) for compact K` |
| 583 | `8707e16c` | `Rule` | `Hilbert-Schmidt Theorem: compact self-adjoint T on separable Hilbert space has orthonormal eigenvectors e_n with T*x = sum_n lambda_n*<x, e_n>*e_n and lambda_n` | `0` |
| 584 | `dcb999cc` | `Rule` | `Hilbert-Schmidt Integral Operator` | `kernel k in L**2 gives a compact operator; singular values satisfy sum sigma_n**2 = integral integral abs(k(x, y))**2 dx dy` |
| 585 | `8d682eab` | `Rule` | `Mercer's Theorem` | `continuous symmetric positive semidefinite kernel k on [a, b]**2: k(x, y) = sum_n lambda_n*phi_n(x)*phi_n(y), uniform and absolute convergence; sum lambda_n = integral(a..b) k(x, x) dx (trace class)` |
| 586 | `8919d664` | `Rule` | `Karhunen-Loeve Expansion` | `process X(t) with covariance k: X(t) = sum_n sqrt(lambda_n)*Z_n*phi_n(t) with uncorrelated unit-variance Z_n; mean-squared truncation error = sum_(n>N) lambda_n` |
| 587 | `773b7d59` | `Rule` | `Kernel Eigenvalue Decay` | `Matern-nu kernel in R**d has eigenvalues lambda_n ~ n**(-(2*nu + d)/d); the Gaussian kernel has faster-than-polynomial (exponential-type, exp(-c*n**(1/d))) decay` |
| 588 | `3b9bf07a` | `Rule` | `Brownian Motion Covariance Operator` | `kernel min(s, t) on [0, 1] has eigenvalues 1/((k - 1/2)**2*pi**2) = 4/((2*k - 1)**2*pi**2), eigenfunctions sqrt(2)*sin((k - 1/2)*pi*t), k = 1, 2, ...` |
| 589 | `185cdbe0` | `Rule` | `Brownian Bridge Operator` | `kernel min(s, t) - s*t has eigenvalues 1/(k**2*pi**2), eigenfunctions sqrt(2)*sin(k*pi*t)` |
| 590 | `17bf4660` | `Rule` | `Volterra Operator (V*f)(x) = integral(0..x) f(t) dt on L**2(0, 1)` | `compact, quasinilpotent, sigma(V) = {0} with no eigenvalues; singular values 1/((k - 1/2)*pi)` |
| 591 | `4db996bc` | `Rule` | `Shift Operators` | `unilateral shift S on l**2 has sigma(S) = closed unit disc, point spectrum empty, S^* has every abs(lambda) < 1 as an eigenvalue; bilateral shift unitary with spectrum the unit circle (continuous)` |
| 592 | `e58a1193` | `Rule` | `Multiplication Operator` | `(M_f g)(x) = f(x)*g(x) on L**2 has spectrum the essential range of f; no eigenvalues unless f is constant on a positive-measure set` |
| 593 | `edc3944a` | `Rule` | `Differentiation Operator` | `-i*d/dx on L**2(R) is self-adjoint on H**1 with purely continuous spectrum R; on L**2(0, 2*pi) with periodic conditions its eigenvalues are n in Z with eigenfunctions e**(i*n*x)` |
| 594 | `7bd40727` | `Rule` | `Free Laplacian on R**d` | `-Laplacian on L**2(R**d) is self-adjoint with purely absolutely continuous spectrum [0, inf)` |
| 595 | `464c43e2` | `Rule` | `Sturm-Liouville Problem: -(p*y')' + q*y = lambda*w*y on [a, b] with separated boundary conditions, p, w > 0: eigenvalues real, simple, lambda_1 < lambda_2 < ...` | `inf, eigenfunction y_n has exactly n - 1 interior zeros, orthogonal w.r.t. weight w` |
| 596 | `0171bab9` | `Rule` | `Sturm Oscillation and Comparison` | `eigenfunctions of consecutive eigenvalues interlace their zeros; larger lambda gives more oscillation; Weyl asymptotics lambda_n ~ (n*pi/integral(a..b) sqrt(w/p) dx)**2` |
| 597 | `03496c0e` | `Rule` | `Weyl's Law for Laplacian` | `N(lambda) = number of Dirichlet eigenvalues <= lambda ~ (omega_d/(2*pi)**d)*vol(Omega)*lambda**(d/2) with omega_d volume of the unit ball in R**d` |
| 598 | `f0ad3da5` | `Rule` | `Courant Nodal Domain Theorem` | `the k-th Dirichlet Laplace eigenfunction has at most k nodal domains` |
| 599 | `e103cbf5` | `Rule` | `Faber-Krahn Inequality` | `among domains of given volume the ball minimizes the first Dirichlet eigenvalue` |
| 600 | `27240b88` | `Rule` | `Rayleigh-Faber-Krahn Constant` | `lambda_1(Omega) >= lambda_1(ball with same volume) = (omega_d/vol(Omega))**(2/d)*j_(d/2-1,1)**2` |
| 601 | `50a73921` | `Rule` | `Szego-Weinberger Inequality` | `among domains of given volume the ball maximizes the first nonzero Neumann eigenvalue` |
| 602 | `67baa694` | `Rule` | `Payne-Polya-Weinberger Ratio` | `lambda_2/lambda_1 <= 3 for Dirichlet problems on planar domains (PPW); the sharp bound lambda_2/lambda_1 <= value for the ball was proved by Ashbaugh-Benguria in all dimensions` |
| 603 | `aeb7b3b7` | `Rule` | `Weyl Two-Term Law (Ivrii)` | `N(lambda) = (omega_d/(2*pi)**d)*vol(Omega)*lambda**(d/2) -+ (omega_(d-1)/(4*(2*pi)**(d-1)))*vol_(d-1)(boundary)*lambda**((d-1)/2) + o(lambda**((d-1)/2)), minus for Dirichlet and plus for Neumann (proved by Ivrii under a billiard non-periodicity condition)` |
| 604 | `540468ad` | `Rule` | `Kac Question (Hear the Shape of a Drum)` | `the spectrum determines dimension, volume and boundary area through the small-t heat trace, but not the domain: Gordon-Webb-Wolpert constructed isospectral non-congruent planar polygons` |
| 605 | `ec6640dd` | `Rule` | `Heat Trace for Planar Dirichlet Domain: sum_n e**(-t*lambda_n) = A/(4*pi*t) - L/(8*sqrt(pi*t)) + (1 - h)/6 + o(1) as t` | `0+, with area A, perimeter L and h holes (Kac)` |
| 606 | `84669329` | `Rule` | `Spectral Mapping for Self-Adjoint Operators` | `sigma(f(T)) = f(sigma(T)) for continuous f; spectral theorem T = integral lambda dE(lambda) with projection-valued measure E` |
| 607 | `ba7ea90c` | `Rule` | `Stone's Theorem` | `strongly continuous unitary group U(t) = e**(i*t*A) <-> self-adjoint generator A; Schrodinger evolution e**(-i*t*H/hbar)` |
| 608 | `04a6ecba` | `Rule` | `Schrodinger Operator Spectrum: H = -Laplacian + V on L**2(R**d) with V` | `infinity has purely discrete spectrum; V in L**(d/2) decaying: sigma_ess = [0, inf); bound states negative; Lieb-Thirring inequality sum abs(E_j)**gamma <= L_(gamma,d)*integral V_-**(gamma + d/2)` |
| 609 | `0ae8ba44` | `Rule` | `Cwikel-Lieb-Rozenblum Bound` | `number of negative eigenvalues N(V) <= C_d*integral V_-(x)**(d/2) dx for d >= 3` |
| 610 | `c9ff03c8` | `Rule` | `Hardy Inequality` | `integral abs(grad u)**2 dx >= ((d - 2)**2/4)*integral abs(u)**2/abs(x)**2 dx on R**d, d >= 3, sharp constant (spectral lower bound of -Laplacian - c/abs(x)**2)` |


### Part P10 — RANDOM MATRIX THEORY  (leaves 611..660)


#### P10.C01 Random Matrix Spectra Table  (leaves 611..660, 50 leaves)

| ord | key | kind | expression | spectral law / result (conditions) |
|---:|:---|:---|:---|:---|
| | | | **Wigner matrices** | |
| 611 | `852407db` | `Row` | `Wigner semicircle law` | `Hermitian n x n with iid entries (mean 0, variance sigma**2/n off-diagonal, finite moments): empirical spectral distribution -> density (1/(2*pi*sigma**2))*sqrt(4*sigma**2 - x**2) on [-2*sigma, 2*sigma]` |
| 612 | `fa0f7768` | `Row` | `Semicircle moments` | `even moments m_(2k) = sigma**(2k)*C_k with Catalan numbers C_k = C(2k, k)/(k+1); odd moments 0` |
| 613 | `f9812e84` | `Row` | `Semicircle Stieltjes transform` | `m(z) = (-z + sqrt(z**2 - 4))/2 satisfies m**2 + z*m + 1 = 0 (sigma = 1)` |
| 614 | `6a8d02b2` | `Row` | `Edge of the semicircle` | `largest eigenvalue -> 2*sigma almost surely (Bai-Yin, finite fourth moment) with fluctuations of order n**(-2/3)` |
| 615 | `89f5b48a` | `Row` | `GOE` | `real symmetric, orthogonally invariant, density proportional to exp(-n*tr(H**2)/4) (off-diagonal variance 1/n, diagonal variance 2/n), beta = 1` |
| 616 | `860f4624` | `Row` | `GUE` | `Hermitian with density proportional to exp(-n*tr(H**2)/2) (variance 1/n), beta = 2; unitarily invariant` |
| 617 | `ca142e5e` | `Row` | `GSE` | `quaternion self-dual, beta = 4` |
| 618 | `0d791dc4` | `Row` | `Dyson index beta` | `joint eigenvalue density proportional to prod_(i<j) abs(x_i - x_j)**beta * exp(-(beta*n/4)*sum x_i**2) for G-beta-E (beta = 1, 2, 4)` |
| 619 | `9f941e91` | `Row` | `Dumitriu-Edelman beta-Hermite model` | `H_beta = (1/sqrt(2))*tridiag with N(0, 2) diagonal and chi_((n-1)*beta), ..., chi_beta off-diagonals has joint eigenvalue density proportional to prod_(i<j) abs(x_i - x_j)**beta * exp(-sum x_i**2/2) for every beta > 0` |
| 620 | `8e90feb8` | `Row` | `Wigner surmise (beta = 1, 2, 4)` | `nearest-neighbor spacing density p(s) = (pi/2)*s*e**(-pi*s**2/4) (GOE), (32/pi**2)*s**2*e**(-4*s**2/pi) (GUE), with level repulsion s**beta at small s` |
| 621 | `9866f0b5` | `Row` | `Poisson spacing` | `uncorrelated levels: p(s) = e**(-s); no level repulsion (integrable systems, Berry-Tabor)` |
| 622 | `52816987` | `Row` | `Bohigas-Giannoni-Schmit` | `quantum chaotic systems follow GOE / GUE spacing statistics` |
| 623 | `9199c364` | `Row` | `Dyson Brownian motion` | `d lambda_i = sqrt(2/(beta*n))*dB_i + (1/n)*sum_(j != i) dt/(lambda_i - lambda_j); adding the Ornstein-Uhlenbeck drift -lambda_i/2*dt makes the beta-ensemble the stationary law` |
| 624 | `5d25a13a` | `Row` | `Sine kernel (bulk universality, GUE)` | `local correlation K(x, y) = sin(pi*(x - y))/(pi*(x - y)); gap probability E(0; s) is a Fredholm determinant, Painleve V` |
| 625 | `a67902b1` | `Row` | `Tracy-Widom law` | `scaled largest eigenvalue (lambda_max - 2)*n**(2/3) -> F_beta (beta = 1, 2, 4), F_2(s) = exp(-integral(s..inf) (x - s)*q(x)**2 dx), q'' = s*q + 2*q**3 (Painleve II, Hastings-McLeod q ~ Ai(s))` |
| 626 | `76bc49b8` | `Row` | `Tracy-Widom F_2 as Fredholm determinant` | `F_2(s) = det(I - K_Ai) on L**2(s, inf) with Airy kernel K_Ai(x, y) = (Ai(x)*Ai'(y) - Ai'(x)*Ai(y))/(x - y)` |
| 627 | `4005a2af` | `Row` | `Tracy-Widom means` | `mean of F_1 approx -1.2065, F_2 approx -1.7711, F_4 approx -2.3069 (standard deviations 1.2680, 0.9018, 0.7195)` |
| 628 | `0c2b764b` | `Row` | `Global level density (GUE, finite n)` | `one-point density from Hermite functions: rho_n(x) = sum_(k=0..n-1) psi_k(x)**2 (Christoffel-Darboux)` |
| 629 | `685948b6` | `Row` | `Eigenvector delocalization` | `Haar/GUE eigenvectors are uniformly distributed on the sphere; entries ~ N(0, 1/n); max entry O(sqrt(log n / n))` |
| 630 | `2e96bdb6` | `Row` | `Circular ensembles (CUE/COE/CSE)` | `eigenvalues of Haar unitary: density proportional to prod_(j<k) abs(e**(i*theta_j) - e**(i*theta_k))**beta on the unit circle` |
| 631 | `bc6a79c4` | `Row` | `CUE spacing and Montgomery-Odlyzko` | `Riemann zeta zeros normalized spacing follow GUE statistics (Montgomery pair correlation 1 - (sin(pi*u)/(pi*u))**2)` |
| 632 | `d6ef5305` | `Row` | `Haar unitary traces` | `tr(U**k) -> sqrt(k)*Z_k with Z_k iid complex normal (Diaconis-Shahshahani) for k <= n; E abs(tr U)**2 = 1 for n >= 1` |
| 633 | `b112ed20` | `Row` | `Keating-Snaith` | `moments of abs(det(I - U)) give conjectured moments of zeta on the critical line` |
| | | | **Wishart / sample covariance** | |
| 634 | `c2896ef9` | `Row` | `Marchenko-Pastur law` | `S = X^T*X/n for X in R**(n x p) with iid N(0, sigma**2) entries, p/n -> gamma in (0, inf): spectral density (1/(2*pi*sigma**2*gamma*x))*sqrt((b - x)*(x - a)) on [a, b], a, b = sigma**2*(1 -+ sqrt(gamma))**2, plus atom (1 - 1/gamma) at 0 if gamma > 1` |
| 635 | `12fede05` | `Row` | `MP moments` | `mean sigma**2, variance gamma*sigma**4; first moments of MP: m_1 = 1, m_2 = 1 + gamma (sigma = 1)` |
| 636 | `5e3fbf8f` | `Row` | `MP Stieltjes transform` | `m(z) solves gamma*z*m**2 + (z + gamma - 1)*m + 1 = 0 (sigma = 1)` |
| 637 | `a8b1faaf` | `Row` | `Bai-Yin edge` | `largest eigenvalue -> (1 + sqrt(gamma))**2, smallest nonzero eigenvalue -> (1 - sqrt(gamma))**2 (sigma = 1)` |
| 638 | `801fa337` | `Row` | `Tracy-Widom for Wishart (Johnstone)` | `for W = X^T*X (X real n x p, unnormalized): (lambda_max(W) - mu)/s -> F_1 with mu = (sqrt(n - 1) + sqrt(p))**2 and s = (sqrt(n - 1) + sqrt(p))*(1/sqrt(n - 1) + 1/sqrt(p))**(1/3)` |
| 639 | `b17dc000` | `Row` | `Spiked covariance (BBP transition)` | `population covariance I + ell*v*v^T: top sample eigenvalue -> (1 + ell)*(1 + gamma/ell) if ell > sqrt(gamma), else (1 + sqrt(gamma))**2; eigenvector overlap squared -> (1 - gamma/ell**2)/(1 + gamma/ell) above threshold, 0 below` |
| 640 | `a63ed02d` | `Row` | `Baik-Ben Arous-Peche transition` | `phase transition at ell = sqrt(gamma) between Tracy-Widom (sticking to bulk edge) and Gaussian fluctuations of outlier` |
| 641 | `24b04a6a` | `Row` | `Wishart eigenvalue density` | `joint density of eigenvalues of W = X^T*X (X n x p real Gaussian): proportional to prod x_i**((n - p - 1)/2) * e**(-x_i/2) * prod_(i<j) abs(x_i - x_j)` |
| 642 | `7c61396c` | `Row` | `Condition number of Gaussian matrices (Edelman)` | `square n x n Gaussian: kappa/n converges in law to a limit with density 2*(x + 2)/x**3*e**(-2/x - 2/x**2); P(sigma_min < eps/sqrt(n)) ~ eps` |
| 643 | `d08484f7` | `Row` | `Smallest singular value of square Gaussian` | `n*sigma_min**2 -> Exponential-type (real: density (1 + sqrt(x))/(2*sqrt(x))*e**(-(x/2 + sqrt(x))) )` |
| 644 | `791d54cc` | `Row` | `Free probability: free convolution` | `spectral distribution of A + B for asymptotically free A, B is the free additive convolution mu_A boxplus mu_B; R-transforms add; semicircle is free analog of Gaussian` |
| 645 | `983a4e69` | `Row` | `Free multiplicative convolution` | `spectrum of A*B (or A**(1/2)*B*A**(1/2)) for free PSD A, B: S-transforms multiply; MP is the free Poisson law` |
| 646 | `4867487b` | `Row` | `Circular law (Ginibre)` | `n x n with iid entries mean 0 variance 1/n: eigenvalue distribution -> uniform on the unit disc (Girko, Tao-Vu universality)` |
| 647 | `865842c4` | `Row` | `Ginibre ensemble density` | `complex Ginibre eigenvalue joint density proportional to prod_(i<j) abs(z_i - z_j)**2 * e**(-n*sum abs(z_i)**2) (determinantal, Kostlan: moduli are independent Gamma)` |
| 648 | `0db20141` | `Row` | `Elliptic law` | `matrices with correlation tau between X_(ij) and X_(ji): eigenvalues uniform on ellipse with semi-axes 1 + tau and 1 - tau` |
| 649 | `05d63b49` | `Row` | `Single ring theorem (Guionnet-Krishnapur-Zeitouni)` | `bi-unitarily invariant random matrix with limiting singular value law mu: eigenvalues fill the annulus with inner radius (integral x**(-2) dmu)**(-1/2) and outer radius (integral x**2 dmu)**(1/2)` |
| 650 | `59280f51` | `Row` | `Girko Hermitization / Brown measure` | `non-Hermitian eigenvalue density from log-potential of Hermitian dilations, mu = (1/(2*pi))*Laplacian of integral log abs(z - w)` |
| 651 | `df4252a0` | `Row` | `Random walk / sparse graph: Kesten-McKay law` | `adjacency of random d-regular graph has limiting spectral density (d*sqrt(4*(d - 1) - x**2))/(2*pi*(d**2 - x**2)) on abs(x) <= 2*sqrt(d - 1)` |
| 652 | `65cb8bad` | `Row` | `Friedman Theorem` | `random d-regular graphs are nearly Ramanujan: second eigenvalue <= 2*sqrt(d - 1) + eps with high probability` |
| 653 | `b0911f08` | `Row` | `Erdos-Renyi G(n, p)` | `adjacency eigenvalues: top ~ n*p, rest in semicircle of radius 2*sqrt(n*p*(1 - p)); Laplacian spectrum concentrates near np +- 2*sqrt(np)` |
| 654 | `30bccb47` | `Row` | `Band matrices (Anderson-type transition)` | `random band matrices of width W: delocalization for W >> sqrt(n) and localization for W << sqrt(n) (conjectured crossover; proved in parts)` |
| 655 | `fa7c39a2` | `Row` | `Anderson localization (1D)` | `-d**2/dx**2 + V(x) with iid random V: pure point spectrum, exponentially localized eigenfunctions with positive Lyapunov exponent (Furstenberg, Kunz-Souillard)` |
| 656 | `42882655` | `Row` | `Matrix concentration (Tropp)` | `for sum of independent random Hermitian X_k with E X_k = 0 and norm(X_k) <= R: P(lambda_max(sum X_k) >= t) <= n*exp(-t**2/(2*sigma**2 + 2*R*t/3)) with sigma**2 = norm(sum E X_k**2)` |
| 657 | `1bdb2c89` | `Row` | `Gaussian matrix norm` | `for G in R**(n x m) iid N(0, 1): E*norm(G)_2 <= sqrt(n) + sqrt(m) (Gordon), concentration with sub-Gaussian tail e**(-t**2/2)` |
| 658 | `0b3fedcc` | `Row` | `Marchenko-Pastur singular values` | `singular values of X/sqrt(n) (X n x p, iid N(0, 1)) concentrate in [1 - sqrt(gamma), 1 + sqrt(gamma)] for gamma = p/n <= 1` |
| 659 | `6f038881` | `Row` | `Random projection (JL) spectrum` | `Gaussian k x n matrix G/sqrt(k) has singular values in [1 - sqrt(n/k) - t, 1 + sqrt(n/k) + t] w.h.p. (n <= k)` |
| 660 | `ac5f45a9` | `Row` | `Free semicircular / Catalan connection` | `Catalan numbers count non-crossing pair partitions giving even moments; Wigner moments E*tr(H**(2k))/n -> C_k` |


### Part P11 — EIGENVALUES IN MACHINE LEARNING, GRAPHS, DYNAMICS & PHYSICS  (leaves 661..926)


#### P11.C01 Spectral Applications  (leaves 661..724, 64 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 661 | `fbef72ce` | `Rule` | `PCA via Eigendecomposition` | `covariance C = X^T*X/(n - 1) = V*Lambda*V^T; principal components are eigenvectors, explained variance of component k is lambda_k/sum lambda_i; equals SVD of centered X with lambda_k = sigma_k**2/(n - 1)` |
| 662 | `6fd8703d` | `Rule` | `PCA Optimality` | `top-k eigenvectors maximize retained variance tr(W^T*C*W) over orthonormal W (Ky Fan) and minimize reconstruction error sum_(i>k) lambda_i (Eckart-Young)` |
| 663 | `e8330cd2` | `Rule` | `Whitening: x` | `Lambda**(-1/2)*V^T*(x - mean) (PCA whitening) or V*Lambda**(-1/2)*V^T (ZCA) gives identity covariance` |
| 664 | `80ba4017` | `Rule` | `Spectral Clustering` | `cluster by the k smallest eigenvectors of the graph Laplacian L = D - W (unnormalized), L_sym or L_rw (Shi-Malik, Ng-Jordan-Weiss); relaxes RatioCut / Ncut` |
| 665 | `9dfa0d54` | `Rule` | `RatioCut and Ncut Relaxation` | `min over indicator vectors h of h^T*L*h/(h^T*h) relaxes to Fiedler vector; Ncut relaxes to generalized problem L*v = lambda*D*v` |
| 666 | `eb429eeb` | `Rule` | `Fiedler Vector` | `eigenvector for lambda_2(L); its sign pattern gives a bisection; nodal domain theorem: at most two nodal domains (connected graphs)` |
| 667 | `2ba1f840` | `Rule` | `Cheeger Inequality (d-regular graphs)` | `h(G)**2/(2*d) <= lambda_2(L) <= 2*h(G) with edge expansion h(G) = min over abs(S) <= n/2 of e(S, S^c)/abs(S) and L = d*I - A` |
| 668 | `c8abb42d` | `Rule` | `Cheeger Inequality (normalized)` | `lambda_2(L_sym)/2 <= phi(G) <= sqrt(2*lambda_2(L_sym)) for conductance phi(G) = min_S cut(S)/min(vol S, vol S^c) (Alon-Milman, Jerrum-Sinclair)` |
| 669 | `adbfce98` | `Rule` | `Higher-Order Cheeger (Lee-Oveis Gharan-Trevisan)` | `lambda_k/2 <= rho_k(G) <= O(k**2)*sqrt(lambda_k) for k-way expansion constant rho_k` |
| 670 | `2f806830` | `Rule` | `Cheeger Constant of Manifolds` | `h(M) = inf area(boundary A)/vol(A) over vol(A) <= vol(M)/2; Cheeger lambda_1 >= h**2/4; Buser (Ric >= -(n-1)*K): lambda_1 <= 2*sqrt((n-1)*K)*h + 10*h**2` |
| 671 | `34493bf9` | `Rule` | `Mixing Time and Spectral Gap` | `for reversible ergodic chain with absolute spectral gap gamma_* = 1 - max(abs(lambda_2), abs(lambda_n)): (t_rel - 1)*ln(1/(2*eps)) <= t_mix(eps) <= t_rel*ln(1/(eps*pi_min)) with t_rel = 1/gamma_*` |
| 672 | `e7fa339b` | `Rule` | `Mixing Time Total Variation Bound` | `for reversible ergodic P with lambda_* = max(abs(lambda_2), abs(lambda_n)), norm(P**t(x, .) - pi)_TV <= (1/2)*lambda_*(P)**t/sqrt(pi(x))` |
| 673 | `03e5583d` | `Rule` | `Cutoff Phenomenon` | `the lazy walk on the hypercube {0, 1}**d (pick a coordinate, resample it uniformly) mixes in total variation with a sharp cutoff at (1/2)*d*ln(d) steps with window O(d)` |
| 674 | `d8020d30` | `Rule` | `PageRank` | `G = alpha*P + (1 - alpha)*(1/n)*1*1^T (damping alpha = 0.85), stationary vector is the dominant left eigenvector with eigenvalue 1; second eigenvalue satisfies abs(lambda_2(G)) <= alpha (Haveliwala-Kamvar), so power iteration converges as alpha**k` |
| 675 | `b7ac0bbc` | `Rule` | `Google Matrix Spectrum` | `if P has eigenvalues 1, mu_2, ..., mu_n then G has eigenvalues 1, alpha*mu_2, ..., alpha*mu_n (rank-one teleportation shifts the nonunit eigenvalues by factor alpha)` |
| 676 | `f6d253f8` | `Rule` | `HITS Algorithm` | `authority scores = dominant eigenvector of A^T*A, hub scores = dominant eigenvector of A*A^T (SVD of adjacency)` |
| 677 | `2012f80b` | `Rule` | `Eigenvector Centrality` | `x = lambda_1**(-1)*A*x with positive Perron vector of the adjacency matrix; Katz centrality (I - alpha*A)**(-1)*1 for alpha < 1/lambda_1` |
| 678 | `ac6179ee` | `Rule` | `Network Epidemic Threshold` | `in the mean-field (NIMFA) SIS model on a graph the epidemic persists when beta/delta > 1/lambda_1(A), tau_c = 1/lambda_1` |
| 679 | `c892c90a` | `Rule` | `Consensus Dynamics` | `x' = -L*x converges to the mean (connected graph) at rate lambda_2(L); discrete x_(k+1) = W*x_k with doubly stochastic W: rate abs(lambda_2(W))**k` |
| 680 | `e75b6de3` | `Rule` | `Laplacian Embedding / Eigenmaps` | `embed using eigenvectors of lambda_2, ..., lambda_(k+1) of the normalized Laplacian; converges to Laplace-Beltrami eigenfunctions (Belkin-Niyogi)` |
| 681 | `2f269cc8` | `Rule` | `Linear Dynamical System x' = A*x` | `solution x(t) = e**(t*A)*x(0); asymptotically stable iff Re(lambda_i) < 0 for all i; marginal stability iff Re <= 0 with semisimple eigenvalues on the axis` |
| 682 | `f8ac2cb0` | `Rule` | `Discrete System x_(k+1) = A*x_k` | `x_k = A**k*x_0; stable iff rho(A) < 1; growth rate rho(A)**k * k**(ind - 1) with index ind of the dominant eigenvalue` |
| 683 | `6f282719` | `Rule` | `Fibonacci via Eigenvalues` | `[1, 1; 1, 0]**n = [F_(n+1), F_n; F_n, F_(n-1)] with eigenvalues phi = (1 + sqrt(5))/2 and -1/phi; F_n = (phi**n - (-1/phi)**n)/sqrt(5) (Binet)` |
| 684 | `02fdb03e` | `Rule` | `Normal Modes` | `system M*x'' = -K*x has modes x_k(t) = v_k*cos(omega_k*t + phi_k) with omega_k**2 eigenvalues of M**(-1)*K; general motion is superposition` |
| 685 | `857e4801` | `Rule` | `Quantum Energy Levels` | `H*psi = E*psi; time-independent Schrodinger equation is an eigenproblem for the Hermitian Hamiltonian H; time evolution psi(t) = sum_k c_k*e**(-i*E_k*t/hbar)*phi_k` |
| 686 | `dfb88488` | `Rule` | `Hessian Spectrum at Critical Points` | `local min iff all Hessian eigenvalues >= 0 (second-order necessary), > 0 sufficient; saddles have negative eigenvalues; strict-saddle property (all saddles have a negative curvature direction) ensures gradient descent escapes` |
| 687 | `73281d01` | `Rule` | `Gradient Descent and Hessian Eigenvalues` | `for quadratic f = x^T*H*x/2, GD step eta converges iff eta < 2/lambda_max(H); error component along eigenvector i contracts by abs(1 - eta*lambda_i) per step; optimal eta = 2/(lambda_min + lambda_max), rate (kappa - 1)/(kappa + 1)` |
| 688 | `312ee370` | `Rule` | `Edge of Stability` | `full-batch gradient descent on neural nets drives sharpness lambda_max(Hessian) up to about 2/eta and hovers there (Cohen et al.); stability threshold of GD is 2/eta` |
| 689 | `770ff49f` | `Rule` | `Sharpness-Aware Notions` | `sharpness = lambda_max(Hessian); trace of Hessian and Hessian spectral density (outliers plus bulk) are used to characterize loss landscapes; Lanczos/stochastic Lanczos quadrature compute them for large nets` |
| 690 | `4af544dd` | `Rule` | `Hessian Spectrum Structure in Deep Nets` | `bulk near zero plus few outliers whose number ~ number of classes (Papyan, Sagun et al.); Gauss-Newton term G = J^T*H_loss*J dominates, PSD` |
| 691 | `01e744de` | `Rule` | `Gauss-Newton and Fisher` | `G = J^T*(d**2 L/d z**2)*J is PSD; for log-loss with softmax the Fisher information F = E*[g*g^T] equals the GGN matrix (exact for exponential-family outputs); eigenvalues of F bound natural gradient conditioning` |
| 692 | `80d11ad1` | `Rule` | `Neural Tangent Kernel Spectrum` | `NTK Theta(x, x') = <grad_theta f(x), grad_theta f(x')>; gradient flow on squared loss in function space decays along kernel eigenfunctions with rates lambda_k (training error component k ~ e**(-lambda_k*t)); spectral bias: low-frequency (large eigenvalue) components learned first` |
| 693 | `bc0e5775` | `Rule` | `NTK Eigenvalue Decay on Sphere` | `for ReLU NTK on S**(d-1), eigenvalues for degree-k spherical harmonics decay like k**(-d) (Bietti-Mairal), same polynomial rate as the Laplace kernel` |
| 694 | `e574ff76` | `Rule` | `Kernel Matrix Spectrum` | `K_(ij) = k(x_i, x_j) PSD; eigenvalues/n approximate integral operator eigenvalues; effective dimension d_eff(lambda) = sum_i lambda_i/(lambda_i + lambda) for kernel ridge regression` |
| 695 | `c02a5cfe` | `Rule` | `Spectral Normalization` | `replace W by W/sigma_1(W) (sigma_1 via power iteration) to enforce 1-Lipschitz layers (Miyato et al.); Lipschitz constant of a network with 1-Lipschitz activations <= prod_l sigma_1(W_l)` |
| 696 | `f952ed7e` | `Rule` | `Orthogonal Weight Initialization` | `W with W^T*W = I preserves norms; all singular values 1, eigenvalues on unit circle; dynamical isometry keeps Jacobian singular values near 1 (Pennington et al.)` |
| 697 | `ba5f2bf1` | `Rule` | `Signal Propagation in Deep Linear Nets` | `gradient or activation norm scales like sigma_i(W)**L along singular directions; stability near sigma = 1` |
| 698 | `dc6f4f01` | `Rule` | `Weight Matrix Spectra (Heavy-Tailed Self-Regularization)` | `empirical spectral density of trained weight matrices deviates from Marchenko-Pastur by heavy tails, power-law exponent alpha used as quality metric (Martin-Mahoney)` |
| 699 | `74e57b21` | `Rule` | `Low-Rank Adapters (LoRA)` | `W + B*A with B in R**(d x r), A in R**(r x k): rank <= r; spectral content of update limited to r nonzero singular values` |
| 700 | `124e45af` | `Rule` | `Attention Matrix Spectrum` | `softmax attention A = softmax(Q*K^T/sqrt(d)) is row-stochastic, so its spectral radius is 1 with right eigenvector 1; all eigenvalues lie in the closed unit disc` |
| 701 | `d268b2af` | `Rule` | `Rank Collapse in Transformers` | `pure self-attention output converges doubly exponentially to a rank-one matrix with depth (Dong et al.), residual connections preserve rank` |
| 702 | `5873e738` | `Rule` | `Jacobian Spectrum of RNN` | `gradient vanishing / explosion governed by spectral radius of recurrent Jacobian: rho(W_h*diag(phi')) < 1 vanishes, > 1 may explode (Pascanu); echo state property needs rho(W) < 1` |
| 703 | `59718602` | `Rule` | `Echo State Reservoir` | `spectral radius of reservoir matrix scaled to rho < 1 (sufficient: norm(W)_2 < 1) for fading memory` |
| 704 | `25ad4007` | `Rule` | `Covariance Eigenvalue Decay and Intrinsic Dimension` | `effective rank exp(-sum p_i*ln(p_i)) with p_i = lambda_i/sum lambda, stable rank sum lambda_i/lambda_1; participation ratio (sum lambda)**2/sum lambda**2` |
| 705 | `deb2fab8` | `Rule` | `Fisher Information Eigenvalues` | `eigenvalues of Fisher matrix quantify parameter identifiability; sloppy models have eigenvalues spread over many orders of magnitude; Cramer-Rao bound covariance >= F**(-1)` |
| 706 | `b75fa051` | `Rule` | `Hotelling T2 and Mahalanobis` | `Mahalanobis distance squared (x - mu)^T*Sigma**(-1)*(x - mu) = sum_k (v_k^T*(x - mu))**2/lambda_k; ellipsoid axes sqrt(lambda_k)` |
| 707 | `cf16c57f` | `Rule` | `Linear Discriminant Analysis` | `directions are eigenvectors of S_W**(-1)*S_B (generalized symmetric-definite problem S_B*v = lambda*S_W*v), at most C - 1 nonzero eigenvalues for C classes` |
| 708 | `503ce411` | `Rule` | `Canonical Correlation Analysis` | `canonical correlations rho_i are the singular values of Sigma_xx**(-1/2)*Sigma_xy*Sigma_yy**(-1/2); squared values are eigenvalues of Sigma_xx**(-1)*Sigma_xy*Sigma_yy**(-1)*Sigma_yx` |
| 709 | `a0d9da37` | `Rule` | `Diffusion Maps and Heat Kernel` | `eigenvalues lambda_k of Markov operator give diffusion distance D_t(x, y)**2 = sum_k lambda_k**(2*t)*(psi_k(x) - psi_k(y))**2` |
| 710 | `5ad5ff08` | `Rule` | `Quantum Chemistry` | `Hartree-Fock Roothaan equation F*C = S*C*eps is a symmetric-definite generalized eigenproblem; Kohn-Sham equations likewise; Hueckel theory uses adjacency eigenvalues (pi-electron energies E = alpha + x_k*beta with x_k eigenvalues of the molecular graph)` |
| 711 | `48cb951f` | `Rule` | `Hueckel Benzene` | `cycle graph C_6 adjacency eigenvalues 2, 1, 1, -1, -1, -2, so orbital energies alpha + 2*beta, alpha + beta (x2), alpha - beta (x2), alpha - 2*beta` |
| 712 | `81b5790b` | `Rule` | `Bloch Theorem Band Structure` | `crystal Hamiltonian block-diagonalizes by quasi-momentum k; band energies E_n(k) are eigenvalues of Bloch Hamiltonian H(k); circulant/Toeplitz structure in one dimension gives E(k) = -2*t*cos(k*a)` |
| 713 | `ecf5f286` | `Rule` | `Vibrational Spectra of Molecules` | `Hessian of potential in mass-weighted coordinates has eigenvalues omega**2; six (five) zero modes for translations/rotations of a nonlinear (linear) molecule` |
| 714 | `46df69c4` | `Rule` | `Stability of Fixed Points of Maps` | `Jacobian eigenvalues inside the unit circle => attracting; Hartman-Grobman: hyperbolic fixed point has local flow conjugate to the linearization; Floquet multipliers = eigenvalues of the monodromy matrix` |
| 715 | `5fd474e6` | `Rule` | `Lyapunov Exponents Linearization` | `exponents of x' = A(t)*x for constant A are Re(lambda_i); for products of random matrices given by Oseledets multiplicative ergodic theorem` |
| 716 | `467d5d2b` | `Rule` | `Controllability and Eigenvalue Placement` | `(A, B) controllable iff rank [B, A*B, ..., A**(n-1)*B] = n iff no left eigenvector of A is orthogonal to range(B); pole placement assigns eigenvalues of A - B*K arbitrarily (conjugate-symmetric set)` |
| 717 | `8a4785b7` | `Rule` | `Observability / PBH Test` | `(A, C) observable iff no eigenvector x of A has C*x = 0; (A, B) controllable iff rank [A - lambda*I, B] = n for all lambda in sigma(A)` |
| 718 | `2db335ae` | `Rule` | `Kalman-Yakubovich-Popov and Riccati Spectra` | `Hamiltonian matrix [A, -B*B^T; -Q, -A^T] has spectrum symmetric about the imaginary axis; stabilizing CARE solution from its stable invariant subspace` |
| 719 | `e0e2f984` | `Rule` | `Gershgorin in Dynamics (Diagonal Dominance)` | `strictly row diagonally dominant matrix with negative diagonal is Hurwitz stable (all eigenvalues in left half-plane)` |
| 720 | `c67b3f3a` | `Rule` | `Stationary Distribution via Eigenvector` | `solve pi^T*(P - I) = 0, pi^T*1 = 1; for irreducible chain the unique left Perron eigenvector; computed by power iteration or GTH algorithm` |
| 721 | `273b40e8` | `Rule` | `Spectral Graph Sparsification` | `graph Laplacian approximation (1 - eps)*L_G <= L_H <= (1 + eps)*L_G (Loewner) preserves cuts and eigenvalues up to 1 +- eps (Spielman-Teng, Batson-Spielman-Srivastava O(n/eps**2) edges)` |
| 722 | `d526940d` | `Rule` | `Effective Resistance and Laplacian Pseudoinverse` | `R_eff(u, v) = (e_u - e_v)^T*L^+*(e_u - e_v) = sum_(k>=2) ((phi_k(u) - phi_k(v))**2)/mu_k` |
| 723 | `27be5b89` | `Rule` | `Kirchhoff Index` | `Kf(G) = n*sum_(k=2..n) 1/mu_k = sum over pairs of effective resistances` |
| 724 | `da2787ef` | `Rule` | `==== FALLBACK AND APPROXIMATION METHODS` | `EIGEN ====` |


#### P11.C02 Eigen Fallback Selection Ladder (when no closed form or catalog family applies)  (leaves 725..740, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 725 | `3b955a90` | `Rule` | `Eigen Ladder Dense Full Spectrum` | `for n up to about 20000 on one node and all eigenpairs wanted use dense reduction (Hessenberg 10/3 n**3 flops nonsymmetric, tridiagonal 4/3 n**3 symmetric) then the QR, divide and conquer or MRRR stage; memory n**2 words, reduction is memory-bound (half the flops are matrix-vector products) unless a two-stage band reduction is used.` |
| 726 | `786bfd6a` | `Rule` | `Eigen Ladder Few Extreme Pairs` | `for k << n eigenpairs at the spectrum edge with a fast matrix-vector product use thick-restart Lanczos (Hermitian) or Krylov-Schur (nonsymmetric); cost k_total * nnz + O(n * m**2) with m = 2k to 3k basis size; fall back to LOBPCG when a preconditioner is available and memory must stay at 3 to 4 blocks.` |
| 727 | `165ca0cc` | `Rule` | `Eigen Ladder Interior Pairs` | `interior eigenvalues near sigma need shift-invert (one sparse factorization of A - sigma*I, cost of a direct solve per iteration, convergence set by gap ratio \|lambda - sigma\| / \|lambda_next - sigma\|), or harmonic Ritz extraction without factorization (slow, residual-driven), or contour filtering (FEAST, CIRR) when many eigenvalues in an interval are wanted.` |
| 728 | `5148858d` | `Rule` | `Eigen Ladder Spectrum Slicing` | `for all eigenvalues in an interval of a huge Hermitian matrix count with LDL**T inertia (Sylvester) at slice ends, split into slices holding 100 to 1000 eigenvalues each, and run independent shift-invert Lanczos per slice; inertia counts cost one sparse factorization each and are exact in exact arithmetic.` |
| 729 | `0a985cfb` | `Rule` | `Eigen Ladder Generalized Problem: A x = lambda B x with B symmetric positive definite` | `Cholesky B = L*L**T and standard problem inv(L)*A*inv(L**T), unless cond(B) is large (lose log10 cond(B) digits) in which case use B-orthogonal Lanczos with the B-inner product and solves with B only; B singular or indefinite -> QZ (dense) or shift-invert with a shift not in the spectrum.` |
| 730 | `b665e537` | `Rule` | `Eigen Ladder Nonnormal Warning` | `if cond(V) of the eigenvector matrix or the departure from normality is large then eigenvalues are sensitive (condition number 1/\|y**H x\| per eigenvalue) and a small backward error does not imply a small forward error; compute pseudospectra or condition numbers (LAPACK xTRSNA) before trusting digits.` |
| 731 | `ae5d8105` | `Rule` | `Eigen Ladder SVD Choice` | `bidiagonalize (8/3 n**3 flops without vectors for a square matrix) then dqds (high relative accuracy, values only), divide and conquer (vectors, fastest), or Jacobi (one-sided, high relative accuracy for scaled-graded matrices, about 3 to 10 times slower); tall m >> n use QR first, cost 2 m n**2 extra but halves the bidiagonalization work.` |
| 732 | `f4e8011b` | `Rule` | `Eigen Ladder Huge Rank-Deficient SVD` | `when only the top k singular triplets of a very large or streamed matrix are needed use randomized SVD with q power iterations (cost (2q+2) k matrix passes), or block Lanczos bidiagonalization (Golub-Kahan with restarts) when the spectrum decays slowly; use full dense SVD only below about 5000 rows by columns.` |
| 733 | `84e19ed3` | `Rule` | `Eigen Ladder Structured Shortcuts` | `Toeplitz/circulant (FFT eigenvalues exact for circulant, Lanczos with FFT matrix-vector product O(n log n) for Toeplitz), banded (bulge chasing, O(n**2 b)), tridiagonal (bisection, MRRR, dqds), symplectic or Hamiltonian (structure-preserving SR or URV, never general QR), sparse graph Laplacian (Lanczos with deflation of the null vector); each loses structure if processed by a generic algorithm.` |
| 734 | `88748e1d` | `Rule` | `Eigen Ladder Parametric Families` | `for A(t) analytic in a parameter follow eigenpairs by continuation with predictor from d(lambda)/dt = y**H A'(t) x / (y**H x) and corrector by one Newton or Rayleigh quotient step; detect avoided crossings by gap below sqrt(eps)*norm(A) and exceptional points by condition number blow-up.` |
| 735 | `49b95590` | `Rule` | `Eigen Ladder Nonlinear Problem Choice: T(lambda) x = 0 with T polynomial` | `companion or Lagrange linearization plus structured solver; T rational or with delay/exponentials -> rational Krylov (NLEIGS), contour integral (Beyn, SS), or Newton-type (nonlinear Arnoldi, residual inverse iteration); pick by whether eigenvalues are wanted in a region (contour) or near a target (Krylov, Newton).` |
| 736 | `86c477c2` | `Rule` | `Eigen Ladder Precision Choice` | `eigenvalue count or clustering beyond double accuracy (Wilkinson matrices, graded problems, Hilbert-like) needs high-relative-accuracy algorithms (Jacobi, dqds, RRR representations) or extended precision; mixed precision (half or single factorization, double refinement) works for eigenvalues only inside iterative refinement of shift-invert or Newton corrections.` |
| 737 | `db85c5b5` | `Rule` | `Eigen Ladder Cost Versus Memory Rule` | `dense solvers cost c n**3 time and 8 n**2 bytes (double); the iterative Lanczos family costs (m + restarts) matrix-vector products and 8 n m bytes; the break-even is about k > 0.1 n for eigenvalue count, below which an iterative solver wins when nnz*n_iter < n**3.` |
| 738 | `650e5038` | `Rule` | `Eigen Ladder Failure Trigger Table: (a) loss of orthogonality of Lanczos vectors when a Ritz value converges` | `selective or partial reorthogonalization; (b) stagnation of Arnoldi on nonnormal A -> restart with Krylov-Schur locking and purge; (c) QR iteration not converging (exceptional shifts after 10 and 20 iterations as in LAPACK) -> ad hoc shifts; (d) shift-invert singular factorization -> perturb sigma by 1e-8*norm(A).` |
| 739 | `78736bc4` | `Rule` | `Eigen Ladder Residual Test` | `accept a computed pair (theta, z) of A if norm(A*z - theta*z) <= tol * norm(A) * norm(z) (backward error of a nearby matrix A + E with norm(E) = residual); for Hermitian A this also bounds the eigenvalue error by residual norm and the eigenvalue error by residual**2/gap.` |
| 740 | `336f1ca6` | `Rule` | `Eigen Ladder Count Check` | `before trusting a partial spectrum verify the number of eigenvalues in the interval by inertia (Sylvester law, LDL**T of A - sigma*I at both ends) or by a stochastic trace estimate of the spectral projector (Hutchinson on a rational filter, 10 to 30 probes give the count within about 0.5).` |


#### P11.C03 Dense Eigen Solver Internals and Selection Constants  (leaves 741..761, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 741 | `ab3f131c` | `Rule` | `Francis Implicit Double Shift QR` | `one sweep on an upper Hessenberg matrix costs about 10 n**2 flops (two chased bulges), convergence is locally quadratic, about 2 to 3 sweeps per eigenvalue so 10 n**3 total flops without vectors for the real Schur form (25 n**3 with vectors); deflate when \|h(i+1,i)\| <= u*(\|h(i,i)\| + \|h(i+1,i+1)\|) (Wilkinson) or the Ahues-Tisseur criterion for graded matrices.` |
| 742 | `b31abd22` | `Rule` | `Aggressive Early Deflation` | `Braman-Byers-Mathias multishift QR with a trailing window (size about 0.1 n to 0.2 n) Schur-decomposed and tested for deflation at each sweep; deflates 20 to 40 percent of the window eigenvalues per round, giving level-3 BLAS dominated cost near 10 n**3 flops; LAPACK dhseqr uses it above order 75 (NMIN 75) and multishift sweeps with 2 to 4 shifts per bulge packet.` |
| 743 | `764ee907` | `Rule` | `Small Bulge Multishift Packing` | `with ns shifts chase ns/2 two-by-two bulges in a tightly packed chain and apply the accumulated orthogonal factor as a GEMM on 2*ns-wide slabs; yields 80 percent of peak flops against 5 to 10 percent of the old double-shift code at n = 4000 (measured in Braman-Byers-Mathias 2002).` |
| 744 | `771921bc` | `Rule` | `Symmetric Tridiagonal QL and QR Choice` | `implicit QL when \|d_1\| > \|d_n\| else QR (graded matrices converge faster with the small end deflating first); cubic convergence with the Wilkinson shift; 3 n**2 flops for values only (about 6 sweeps per ten eigenvalues) and 6 n**2 more per vector set accumulated.` |
| 745 | `177b2ab2` | `Rule` | `Tridiagonal Divide and Conquer` | `split T = diag(T1, T2) + rho*v*v**T with rho = off-diagonal, solve halves, merge by the secular equation 1 + rho * sum_i v_i**2/(d_i - lambda) = 0 whose roots interlace d_i; each root costs O(n) so merge is O(n**2), vectors O(n**3) in a GEMM-friendly form; deflation when \|z_i\| or \|d_i - d_j\| is at most 8*eps*norm(T) often removes 50 to 90 percent of the merge work, giving about 4/3 n**3 * (small constant) in practice.` |
| 746 | `2b173d94` | `Rule` | `Secular Equation Gu-Eisenstat Stabilization` | `recompute the vector z from the computed roots by the Loewner formula z_i**2 = prod_j (lambda_j - d_i) / prod_(j != i) (d_j - d_i) / rho, so that the computed vectors are orthogonal to working accuracy without extended precision; the older approach lost orthogonality for clustered d.` |
| 747 | `3e187b7f` | `Rule` | `MRRR Algorithm` | `compute eigenvectors of a symmetric tridiagonal matrix in O(n k) flops for k vectors by building a relatively robust representation L*D*L**T - sigma*I with no element growth, isolating eigenvalues with relative gap above 1e-3 and computing each vector by twisted factorization; failures occur for dense clusters of size above a few hundred, resolved by new shifted representations (children in the representation tree).` |
| 748 | `4e8578d5` | `Rule` | `Twisted Factorization Eigenvector` | `with an eigenvalue estimate lambda choose the twist index r minimizing \|gamma_r\| and solve z(r) = 1 by the two-sided recurrences; residual is about \|gamma_r\| * \|z_r\| and the vector is accurate to 1/(relgap) times eps; gives a vector in O(n) flops per eigenvalue.` |
| 749 | `037d3308` | `Rule` | `Jacobi Eigenvalue Method Cyclic` | `sweeps of plane rotations with the threshold or classical choice; asymptotically quadratic convergence in sweeps (4 to 10 sweeps for double precision), 4 n**3 flops per sweep for symmetric A; the unique advantage is high relative accuracy for positive definite A of the form D*A*D with well-conditioned A (Demmel-Veselic).` |
| 750 | `eda1f4f6` | `Rule` | `One-Sided Jacobi SVD with Preconditioning` | `rotate column pairs of G until orthogonal, with a QR factorization with column pivoting first (Drmac-Veselic) so that convergence takes 2 to 6 sweeps; high relative accuracy of singular values with error bound eps * cond(D-scaled factor) rather than eps*cond(A).` |
| 751 | `a381200c` | `Rule` | `dqds Algorithm` | `differential quotient-difference with shifts for bidiagonal singular values; computes all singular values to high relative accuracy in O(n**2) flops with no cancellation (step: qhat_i = d_i + e_i, ehat_i = e_i*q_(i+1)/qhat_i, d_(i+1) = d_i*q_(i+1)/qhat_i - s, with shift s below the smallest singular value squared so all quantities stay positive); the standard fast path for values-only SVD in LAPACK dbdsqr/dlasq.` |
| 752 | `3769a3a6` | `Rule` | `Bisection With Sturm Counts` | `count eigenvalues below x of symmetric tridiagonal T via sign changes of the Sturm sequence q_i = a_i - x - b_(i-1)**2/q_(i-1) (use the safe-guard q = tiny when q is zero), cost 5 n flops per count; k eigenvalues to absolute accuracy eps*norm(T) in O(n k log(1/eps)), perfectly parallel and the only method allowing any chosen index range.` |
| 753 | `5ecf0972` | `Rule` | `Bisection Accuracy Law` | `Sturm bisection on the floating tridiagonal matrix computes eigenvalues with absolute error at most p(n)*eps*norm(T); componentwise-relative error for the graded or Jacobi-type matrices requires the stationary qd transform; the count itself is monotone in floating point (Demmel-Kahan).` |
| 754 | `e47e0695` | `Rule` | `Generalized Eigenproblem QZ` | `reduce (A,B) to Hessenberg-triangular by Householder and Givens (cost 46 n**3 / 3 with vectors), then implicit double-shift QZ steps (about 30 n**3 total flops for the Schur form); eigenvalues are pairs (alpha_i, beta_i) with lambda = alpha/beta; beta = 0 marks infinite eigenvalues, both zero marks a singular pencil and then GUPTRI staircase must be used.` |
| 755 | `9f11a66c` | `Rule` | `Singular Pencil Staircase Form` | `for A - lambda B singular (determinant identically zero) compute the Kronecker canonical structure by the GUPTRI staircase algorithm (Demmel-Kagstrom): Jordan blocks, infinite blocks, and L and L**T minimal-index blocks; the rank decisions are not backward stable, use a tolerance sweep and report the gap in the singular values.` |
| 756 | `2ed4d605` | `Rule` | `Reduction to Standard Form Conditioning Rule` | `A x = lambda B x with B = L*L**T: computed eigenvalue error is about eps * norm(A) * cond(B) in the worst case but eps * norm(A) * norm(B**-1) with a scaled Cholesky; scale rows and columns of B to unit diagonal first (reduces cond(B) up to a factor n of the optimum, van der Sluis).` |
| 757 | `c49400ad` | `Rule` | `Hermitian Two-Stage Tridiagonalization` | `full to band of width nb (level-3 BLAS) then bulge chasing band to tridiagonal (2 to 4 times faster than one-stage dsytrd at n = 10000+ on multicore), back transformation costs an extra 2 n**3 when all vectors are wanted, so two-stage pays off only for values or a small fraction of vectors.` |
| 758 | `67d46e3e` | `Rule` | `SVD Via Hermitian Eigenproblem Warning` | `eigenvalues of A**T A give sigma**2 and lose half the digits: singular values below sqrt(eps)*sigma_1 (about 1.5e-8) are garbage when computed this way; use the Golub-Kahan form [0 A; A**T 0] (eigenvalues +-sigma) or direct bidiagonalization for small singular values.` |
| 759 | `8433773c` | `Rule` | `Singular Value Algorithm Table By Goal` | `values only dqds (O(n**2) after bidiagonalization), vectors divide and conquer (about 4 n**3 more flops), high relative accuracy Jacobi (about 20 n**3), subset of vectors bisection plus inverse iteration (O(n k) after reduction), thin SVD of tall A by TSQR plus small SVD (communication-optimal).` |
| 760 | `976ba253` | `Rule` | `Schur Reordering For Invariant Subspaces` | `swap adjacent diagonal blocks of a (quasi-)triangular Schur form by solving a Sylvester equation or by Bai-Demmel Givens swaps (about 20 n flops per swap, backward stable); gives an orthonormal basis for the invariant subspace of any selected eigenvalue set, with sensitivity 1/sep(T11, T22).` |
| 761 | `9c50e978` | `Rule` | `Balancing Before Eigen Solve` | `permute to isolate eigenvalues then scale by powers of 2 so row and column norms agree (Parlett-Reinsch); no rounding error added, often reduces norm by orders of magnitude and improves eigenvalue accuracy for badly scaled A, but can hurt for nearly-normal matrices with large entries by changing the eigenvector scaling used in a residual check.` |


#### P11.C04 Krylov Subspace Eigen Methods  (leaves 762..785, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 762 | `1ab6b7a0` | `Rule` | `Lanczos Convergence Law` | `for Hermitian A with eigenvalues lambda_1 < lambda_2 <= lambda_3 and so on up to lambda_n, k steps give Ritz value theta_1 with 0 <= theta_1 - lambda_1 <= (lambda_n - lambda_1) * tan(angle(v,x_1))**2 / T_(k-1)(1 + 2*gap)**2 with gap = (lambda_2 - lambda_1)/(lambda_n - lambda_2) (Kaniel-Paige-Saad); T_(k-1)(1+2g) is about exp(2*(k-1)*sqrt(g)) / 2 so k is about log(1/tol)/(2*sqrt(g)). Checked on the diagonal matrix with entries 1 to 100: error 4.8 at k=5, 1.5 at k=10, 0.25 at k=20, 2e-3 at k=30, consistent with the bound.` |
| 763 | `7605efc7` | `Rule` | `Lanczos Cost Model` | `k steps cost k matrix-vector products plus 5 n k flops for the three-term recurrence (or 4 n k**2 with full reorthogonalization) and O(k**2) for the tridiagonal eigenproblem; memory 3 vectors without reorthogonalization (values only) or n*k with it.` |
| 764 | `07707c32` | `Rule` | `Lanczos Loss Of Orthogonality` | `Paige theorem, orthogonality is lost exactly when a Ritz value converges: \|v_(k+1)**T y_j\| is about eps*norm(A)/\|beta_k * s_(k,j)\| where s_(k,j) is the last component of the Ritz vector; ghost copies of converged eigenvalues appear (multiplicity spurious but harmless for extreme values).` |
| 765 | `fe409589` | `Rule` | `Selective Reorthogonalization` | `orthogonalize v_(k+1) only against Ritz vectors whose bound beta_k*\|s_(k,j)\| is below sqrt(eps)*norm(A) (Parlett-Scott), cost about 10 percent extra over no reorthogonalization while keeping semi-orthogonality \|v_i**T v_j\| <= sqrt(eps).` |
| 766 | `f5b2dcd6` | `Rule` | `Partial Reorthogonalization Simon` | `track the omega recurrence for the loss of orthogonality \|v_i**T v_(k+1)\| cheaply in O(k) per step and reorthogonalize against all earlier vectors when the estimate passes sqrt(eps); the same semi-orthogonality guarantee as selective, no Ritz vectors needed.` |
| 767 | `a4ce979f` | `Rule` | `Thick Restart Lanczos` | `after m steps keep the k wanted Ritz vectors plus the residual vector and continue with the arrowhead matrix; exactly equivalent to implicitly restarted Lanczos with exact shifts, cost savings of 30 to 50 percent from avoiding QR shifts, memory n*m with m = 2k to 4k.` |
| 768 | `23c60260` | `Rule` | `Implicitly Restarted Arnoldi` | `apply p = m - k shifts (the unwanted Ritz values) by implicit QR steps on the Hessenberg matrix to filter the starting vector with polynomial prod (A - mu_j*I), restart size k; implemented in ARPACK with 2*10**3 to 10**4 restarts as a typical cap; unwanted growth of the corner element can destroy the Krylov relation numerically (forward instability, Lehoucq-Sorensen).` |
| 769 | `3c59af6f` | `Rule` | `Krylov-Schur Restart` | `transform the Arnoldi relation A*V = V*H + h*v*e_m**T to Schur form of H, reorder wanted Ritz values to the leading block, truncate to k columns, extend; backward stable (Stewart), allows locking of converged Schur vectors and purging of unwanted ones with no forward instability, the method of choice in SLEPc and in modern eigs.` |
| 770 | `77c0a072` | `Rule` | `Arnoldi Cost Model` | `step j costs one matrix-vector product, 4 n j flops for modified Gram-Schmidt (twice that with one reorthogonalization pass) and O(m**3) per restart for the small Hessenberg QR; reorthogonalize with the "twice is enough" rule (Kahan-Parlett) when the norm drops by more than 1/sqrt(2).` |
| 771 | `83604a33` | `Rule` | `Arnoldi Ritz Value Quality On Nonnormal A` | `Ritz values converge to the spectrum edges seen by the numerical range, not necessarily the eigenvalues; for non-normal A the field-of-values and the pseudospectrum control early iterations (Trefethen-Embree), so the residual not the Ritz-value difference must be the stopping test.` |
| 772 | `d6e99204` | `Rule` | `Harmonic Ritz Extraction` | `solve (V**H (A - sigma*I)**H (A - sigma*I) V) y = theta V**H (A - sigma*I)**H V y to get harmonic Ritz values approximating eigenvalues near the target sigma without inversion; the values converge monotonically to the interior eigenvalue in the Hermitian case in the sense of the reciprocal, but the eigenvector may be poor (use the Rayleigh quotient of the harmonic vector).` |
| 773 | `ad1f772c` | `Rule` | `Refined Ritz Vector` | `instead of the Ritz vector V*y choose z in span(V) minimizing norm((A - theta*I)z), obtained from the smallest singular vector of the (m+1) x m matrix; has residual no larger than the Ritz vector's and converges whenever theta does (Jia), at the cost of one small SVD per candidate.` |
| 774 | `c422cd3e` | `Rule` | `Shift-Invert Lanczos` | `apply Lanczos to inv(A - sigma*I) (or to inv(A - sigma*B)*B in the generalized case with B-inner product); eigenvalues near sigma become extreme with separation ratio \|lambda_1 - sigma\|/\|lambda_2 - sigma\|, so 10 to 30 iterations suffice for several wanted eigenvalues; cost is a sparse LDL**T or LU of A - sigma*I plus k triangular solves of size nnz(L) each.` |
| 775 | `569695db` | `Rule` | `Shift-Invert Pitfall Inexact Solve` | `if A - sigma*I is solved by CG or GMRES with tolerance tol_s the Ritz values get error about tol_s * condition-of-the-shifted-operator; use inner tolerance decreasing with outer residual (relaxation strategies of Simoncini-Elden) or switch to Jacobi-Davidson which is built for inexact solves.` |
| 776 | `473fb8a7` | `Rule` | `Spectral Transformation Cayley` | `C = inv(A - sigma*I)*(A - tau*I) maps the half-plane to the unit disc for stability (eigenvalue mu = (lambda - tau)/(lambda - sigma)); used for eigenproblems with a stability boundary (Navier-Stokes linearizations, Cayley transform for the generalized problem), cost the same as shift-invert.` |
| 777 | `86f75fc1` | `Rule` | `Block Lanczos Band` | `use a starting block of b vectors to resolve clusters of multiplicity up to b and to convert level-2 into level-3 BLAS; the banded block matrix has bandwidth b, Ritz convergence rate is governed by the gap relative to the b-th eigenvalue, so choose b at least the multiplicity (6 or 3 for degenerate physics operators).` |
| 778 | `91eefe4c` | `Rule` | `Lanczos Without Reorthogonalization Cullum-Willoughby` | `take thousands of steps with the three-term recurrence only, identify genuine eigenvalues of the large T_k as those not also eigenvalues of T_k with its first row and column removed (the "ghosts" are duplicates of converged values); memory O(n), only values (vectors need a second pass); useful for density of states and a huge matrix.` |
| 779 | `10fb45a8` | `Rule` | `Lanczos For Spectral Density (KPM and SLQ)` | `the Chebyshev moments mu_k = tr(T_k(A)) estimated with random vectors give the density of states with resolution about 1/K per K moments (kernel polynomial method with the Jackson kernel); stochastic Lanczos quadrature gives sum_i w_i**2 f(theta_i) with Gauss quadrature exactness 2k-1; see also the trace estimators of the matrix catalog by name.` |
| 780 | `6804a61e` | `Rule` | `Non-Hermitian Lanczos Two-Sided` | `biorthogonal bases of K(A,v) and K(A**H,w), tridiagonal T, cost 2 matrix-vector products per step but three-term recurrences (memory constant); breakdown if w_k**H v_k = 0 (serious breakdown) and near-breakdown loses accuracy; look-ahead Lanczos (Parlett-Taylor-Liu, Freund-Gutknecht-Nachtigal) cures it by blocks.` |
| 781 | `4ab802f5` | `Rule` | `Golub-Kahan-Lanczos Bidiagonalization` | `A*Q = P*B with B upper bidiagonal gives Ritz singular values, eigenproblem of the Jordan-Wielandt matrix [0 A; A**T 0]; with implicit restarting (IRLBA, Baglama-Reichel) or thick restart (PRIMME-SVD) the cost is m (A and A**T products) per cycle; convergence of the largest singular values follows the Lanczos law with gap (sigma_1 - sigma_2)/(sigma_2 - sigma_n).` |
| 782 | `4034ae28` | `Rule` | `Polynomial Filter Chebyshev Acceleration` | `replace A by p_d(A) with p_d the Chebyshev polynomial of degree d on [a,b] (the unwanted interval) scaled to be large at the wanted end; the filter amplification is T_d((2*lambda - a - b)/(b - a)) growing like exp(d*arccosh(x)); degree 10 to 50 per outer iteration, cost d matrix-vector products with only Rayleigh-Ritz orthogonalization (communication-light) so good for distributed memory (ChASE, Zhou-Saad).` |
| 783 | `dc8afde5` | `Rule` | `Filtered Lanczos For Interior Eigenvalues` | `Lanczos on a filter polynomial or rational function of A approximating a window indicator, with degree chosen by the number of eigenvalues in the window, avoids factorizations; cost about 3 to 10 times a shift-invert solve count in the number of products but no sparse direct solver is required (Li-Xi-Saad-Vecharynski-Yang).` |
| 784 | `f29708ce` | `Rule` | `Krylov Eigen Stopping Rule` | `stop when the residual norm of the wanted Ritz pair is at most tol * max(eps^(2/3), \|theta\|) * norm(A)-like scale (ARPACK uses eps^(2/3)) for Hermitian; for non-normal problems divide by the condition estimate y**H x of the left and right Ritz vectors to get an error estimate, otherwise a small residual may hide a large eigenvalue error.` |
| 785 | `28e2c297` | `Rule` | `Wanted Spectrum Selection Rule` | `Krylov methods find extremes cheaply (exponentially fast in sqrt of the relative gap) and interior values only through a transform; the work for interior value at distance d from the edge without transform grows as sqrt(n) for a Laplacian-like spectrum (gap shrinks as 1/n**2), which is why shift-invert or filtering is mandatory.` |


#### P11.C05 Preconditioned Subspace and Contour Eigen Methods  (leaves 786..799, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 786 | `2ecfb2b6` | `Rule` | `Jacobi-Davidson Correction Equation` | `with Ritz pair (theta, u), residual r = A*u - theta*u solve (I - u*u**H)(A - theta*I)(I - u*u**H) t = -r for t orthogonal to u, expand the search space with t, and Rayleigh-Ritz; converges quadratically if solved exactly (Rayleigh quotient iteration equivalent for Hermitian A), linearly with fixed accuracy otherwise; inner solves by GMRES or MINRES with a preconditioner K of the same projected form.` |
| 787 | `b6566072` | `Rule` | `Jacobi-Davidson Deflation And Restart` | `locked converged Schur vectors Q give the projector (I - Q*Q**H) in the correction equation and a restart to 10 to 20 vectors with the 3 to 5 best Ritz vectors; the target tau for interior eigenvalues uses harmonic Ritz values and the corrected equation with A - tau*I; the typical total matrix-vector count is 30 to 100 per eigenpair for a 3D elasticity problem.` |
| 788 | `860ec328` | `Rule` | `Davidson Method Diagonal Preconditioner` | `t = inv(diag(A) - theta*I)*r; works when A is strongly diagonally dominant (quantum chemistry CI matrices) with 10 to 50 iterations; fails (stagnates) when diagonal does not resemble the operator, in which case Jacobi-Davidson with a proper correction equation or LOBPCG is required.` |
| 789 | `35205ccd` | `Rule` | `LOBPCG Algorithm` | `for the pencil (A,B) with block X of k vectors, preconditioner T, iterate with the three-term space span(X, T*R, P) where R = A*X - B*X*Lambda and P the previous direction, solve the 3k by 3k Rayleigh-Ritz problem; cost about 3 k matrix-vector products plus 3 preconditioner applications per iteration and O(n k**2) flops, memory 3 to 5 blocks (Knyazev 2001).` |
| 790 | `04e7ed17` | `Rule` | `LOBPCG Convergence Law` | `with a preconditioner such that the spectral condition of T*(A - lambda*B) on the orthogonal complement is kappa, the eigenvalue error contracts per iteration by at most ((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**2 like preconditioned CG with the Chebyshev rate, and by the multigrid-preconditioned condition kappa = O(1) gives mesh-independent iteration counts (about 10 to 25 for the Laplacian eigenproblem).` |
| 791 | `c5d9403a` | `Rule` | `LOBPCG Instability And Fix` | `the basis (X, W, P) becomes ill-conditioned as the iteration converges (P and X nearly dependent); fix by orthonormalizing the three blocks separately before the Rayleigh-Ritz step (Hetmaniuk-Lehoucq) or using the basis (X, W, P) with Cholesky QR and a restart that discards P when the Gram matrix condition exceeds 1e8; accuracy of residual cannot go below sqrt(eps)*scale in the plain implementation.` |
| 792 | `b7c94efe` | `Rule` | `LOBPCG Soft Locking And Block Size` | `converged vectors are removed from the active block ("soft locking") so cost per iteration falls; use block size k plus 10 to 20 percent extra vectors to protect against slow convergence of the last wanted eigenvalue caused by clustered neighbors.` |
| 793 | `d7099af5` | `Rule` | `FEAST Contour Integral Eigensolver` | `approximate the spectral projector P = (1/(2*pi*i)) * integral over the contour Gamma of inv(z*I - A) dz by an N_c-point quadrature (Gauss-Legendre on a circle or ellipse, N_c = 8 to 16), apply to a block Y of size m0 >= number of eigenvalues inside, Rayleigh-Ritz on span(P_hat*Y), iterate; the filter value at an eigenvalue outside decays like rho**(-2*N_c) with rho the contour-to-eigenvalue distance ratio (Polizzi 2009).` |
| 794 | `b55975e4` | `Rule` | `FEAST Cost And Parallelism` | `each outer iteration requires N_c independent shifted solves with m0 right-hand sides (contour points embarrassingly parallel), 2 to 5 outer iterations reach 10**-12 residual; total about N_c * outer * m0 solves; m0 must be 1.25 to 2 times the true count, estimated by a stochastic trace of the projector (Hutchinson with P_hat).` |
| 795 | `3506db3e` | `Rule` | `FEAST Failure Modes` | `eigenvalues close to the contour (relative distance below 1e-2 of the radius) get filter value near one half and converge slowly or cause spurious pairs; choose the contour away from clusters, use an ellipse for an interval of a real spectrum, and increase m0 if the stochastic count is above 80 percent of the subspace size.` |
| 796 | `45f2ab67` | `Rule` | `Sakurai-Sugiura And Block Hankel` | `moments M_k = (1/(2*pi*i)) integral z**k inv(z*I - A) U dz, k = 0 to 2m-1, form block Hankel pencils H_(m)<s> whose generalized eigenvalues are the eigenvalues in the contour; numerically fragile at high moments (condition grows exponentially in the degree), hence the RR/CIRR variant using the span of low moments with an SVD truncation of tolerance 1e-10.` |
| 797 | `ad68cf68` | `Rule` | `CIRR Rayleigh-Ritz Version Of Contour Method` | `use the subspace spanned by S_0 = sum_j w_j * inv(z_j*I - A)*U and moments through S_(l-1), orthonormalize by SVD with drop tolerance, project A and B, solve the small dense problem; l = 2 to 4 moments are far better conditioned than plain Sakurai-Sugiura moments, and the singular value drop of the moment matrix also gives the eigenvalue count.` |
| 798 | `3a12b885` | `Rule` | `Rational Krylov For Interior Eigenvalues` | `build the subspace span of inv(A - sigma_1*I)v, inv(A - sigma_2*I)v and so on with shifts at the targets, using a pole-selection adaptive strategy (Ruhe); each shift costs a factorization, the Ritz values around each shift converge at rates governed by the rational filter and the method generalizes Lanczos with shifts changing at restarts.` |
| 799 | `ab331945` | `Rule` | `Conjugate Gradient Eigen Minimization Rayleigh Quotient` | `minimize x**T A x / x**T B x by preconditioned CG on the sphere (Knyazev-Neymeyr-type) with constant memory 3 vectors; a block version is LOBPCG, linear convergence only with the preconditioned-CG rate (sqrt(kappa) - 1)/(sqrt(kappa) + 1) per step on the Rayleigh quotient gap; saddle points are escaped with probability one, but interior eigenvalues are slow.` |


#### P11.C06 Randomized and Sketched Eigen Methods  (leaves 800..813, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 800 | `c1d491f9` | `Rule` | `Randomized Range Finder With Power Iteration` | `Y = (A*A**H)**q * A * Omega with Omega Gaussian n x (k+p), orthonormalize between multiplications; expected spectral error E*norm(A - Q*Q**H*A) <= (1 + sqrt(k/(p-1)) + e*sqrt(k+p)/p * sqrt(n-k)) ** (1/(2q+1)) * sigma_(k+1) (Halko-Martinsson-Tropp); q = 1 or 2 suffices for slow decay, p = 5 to 10, cost (2q+2) passes. Checked: n=60, sigma_i = 2**(-i/2), k=10, p=5: error 3.3e-2 at q=0 (optimal sigma_11 = 3.1e-2), 5.8e-3 at q=1.` |
| 801 | `305aaedd` | `Rule` | `Randomized SVD Failure Modes` | `flat spectrum (sigma_(k+1) close to sigma_1) gives error close to sigma_(k+1) times a polynomial factor in n only through the bound, large relative errors in small singular values (relative accuracy lost below sigma_(k+1)), and loss of orthogonality in unorthonormalized power iteration (rank deficiency beyond eps**(1/(2q+1)) relative threshold).` |
| 802 | `509fb1d9` | `Rule` | `Randomized Subspace Iteration Block Krylov` | `use the block Krylov space [A*Omega, A**2*Omega, up to A**q*Omega] (Musco-Musco) with a Rayleigh-Ritz; gives (1+eps) spectral approximation in O(log(n)/sqrt(eps)) products against O(log(n)/eps) for simple power iteration with the same block size, with the requirement of a stable orthogonal basis.` |
| 803 | `0b989eff` | `Rule` | `Single-Pass Randomized SVD Via Co-Range Sketch` | `keep Y = A*Omega and W = Psi*A (Psi of size l x m, l = 2k + 1 or more), form Q = orth(Y), solve (Psi*Q) X = W for X, and A_hat = Q*X; one pass over A suitable for streaming data, error bound sigma_(k+1) times (1 + modest) only in expectation; with Tropp-Yurtsever-Udell-Cevher the sketch sizes r = 2k + 1 (range) and s = 4k + 3 (core) give stable results.` |
| 804 | `9a85328e` | `Rule` | `Generalized Nystrom Approximation` | `for a PSD matrix A choose Omega, C = A*Omega, W = Omega**T*A*Omega, A_hat = C*pinv(W)*C**T; one pass over A, cost n*k**2 plus the sketch products; stabilize as in Tropp-Yurtsever-Udell-Cevher by shifting C by nu = sqrt(n)*eps*norm(C), a Cholesky of W, and a final truncation to rank k by eigenvalue; error in trace norm about (1 + O(1)) tr(A - A_k) with oversampling p >= k/eps.` |
| 805 | `d0500d6d` | `Rule` | `Nystrom Versus Randomized SVD For PSD` | `Nystrom is never worse than the randomized SVD (Q*Q**H*A*Q*Q**H) for the same sketch in the Loewner order (A_hat_nystrom >= projected approximation) and costs the same number of matrix products, so use it for kernel and covariance matrices; at one pass it needs pivoted-Cholesky-like stabilization.` |
| 806 | `1d5a598a` | `Rule` | `Column Sampling Nystrom (Landmarks)` | `choose k landmark columns by ridge leverage scores or by recursive sampling (RLS-Nystrom), error in trace norm near (1 + eps) tr(A - A_k) with k = O(d_eff/eps * log) columns; uniform sampling fails for coherent matrices where a few rows hold most mass.` |
| 807 | `9e6f30d4` | `Rule` | `Randomized Eigensolver For Hermitian Via Rayleigh-Ritz` | `Q from the range finder, T = Q**H*A*Q, eigenpairs of T lifted by Q; eigenvalue error governed by norm(A - Q*Q**H*A*Q*Q**H) in the Hermitian case (is the quadratic accuracy: eigenvalue error about the squared residual divided by the gap), so a single pass already gives eigenvalues at double the digits of the vectors.` |
| 808 | `a758de2b` | `Rule` | `Sketched Eigenproblem Compress-Then-Solve` | `replace A x = lambda x by (S*A*S**T) y = lambda y or the generalized (S*A*Omega) y = lambda (S*Omega) y; the Ritz values are within (1 + eps) of true ones for A positive semidefinite when S is an eps-subspace embedding of the top-k eigenspace with columns O(k/eps**2) (Gaussian) or O(k/eps) (SRHT-like with oversampling); bad for interior eigenvalues.` |
| 809 | `e656c93d` | `Rule` | `Randomized Subspace Iteration With Chebyshev Filter For Spectrum Slicing` | `random block of size 1.5 k through degree-d Chebyshev filter on the interval complement with Rayleigh-Ritz; works for the count of eigenvalues in an interval using the stochastic trace of the filter and the filter's step-function quality (Jackson damping smooths the Gibbs oscillation at cost of resolution 1/d).` |
| 810 | `06ba1baa` | `Rule` | `Hutchinson Eigenvalue Counting` | `the number of eigenvalues of a Hermitian A inside [a,b] is tr(h(A)) with h a polynomial or rational approximation to the indicator; estimate by (1/n_v) sum z_j**T h(A) z_j with Rademacher probes, standard deviation about sqrt(2 * count_unresolved/n_v) per Rademacher bound; 20 probes and degree 100 count within 1 in typical 10**5 dimensional problems (checked variance law, see Hutchinson Variance entry).` |
| 811 | `c7242907` | `Rule` | `Hutchinson Variance Check` | `for Rademacher z the estimator z**T M z has mean tr(M) and variance 2*(norm(M)_F**2 - sum_i M_ii**2); verified on M_ij = 1/(1+\|i-j\|), n=30 over 20000 draws: variance 63.7 against predicted 63.9, mean 29.98 against trace 30.` |
| 812 | `985fbb9f` | `Rule` | `Hutch++ Eigenvalue Variant` | `split the budget into 1/3 for a sketch capturing the top eigenspace Q (n = 3k/eps guard), exact trace on Q, Hutchinson on the deflated residual (I - Q*Q**T) A (I - Q*Q**T); O(1/eps) products for PSD A against O(1/eps**2) for Hutchinson, the variance reduction following from the residual Frobenius norm falling to the tail (Meyer-Musco-Musco-Woodruff).` |
| 813 | `904b409f` | `Rule` | `Randomized Perturbation Of Eigenvalues Of A Nonnormal Matrix` | `add a random complex perturbation of norm delta (about 1e-8 * norm(A)) and compute eigenvalues many times; the scatter of the eigenvalues approximates the delta-pseudospectrum boundary (Trefethen-Wright), 10 to 50 realizations per matrix give the pseudospectral picture at the cost of dense solves.` |


#### P11.C07 Structured Eigenproblems Fast Paths  (leaves 814..831, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 814 | `0cf5b54a` | `Rule` | `Circulant Eigenvalues Via FFT` | `circulant C with first column c has eigenvalues lambda_j = sum_k c_k * w**(j*k), w = exp(2*pi*i/n), and eigenvectors the Fourier modes; cost O(n log n) exact, all spectrum; the block-circulant with circulant blocks version costs O(N log N) with 2D FFT; a Toeplitz matrix is only asymptotically close (Szego/Gray, eigenvalue distribution equals the symbol sampling) with error O(1/n) for smooth positive symbol.` |
| 815 | `47d9eee6` | `Rule` | `Toeplitz Eigenvalue Via Lanczos And FFT Products` | `for symmetric Toeplitz T_n(f) the product with a vector costs O(n log n) via embedding in a circulant of size 2n; Lanczos gets k extreme eigenvalues in O(k n log n); for a smooth symbol f the eigenvalues satisfy lambda_j = f(pi*j/(n+1)) + O(1/n) (Szego-type, symbol sampling formula with an O(1/n) correction), and the tridiagonal Toeplitz is exact with lambda_j = a + 2*b*cos(pi*j/(n+1)).` |
| 816 | `1f08ba45` | `Rule` | `Superfast Symmetric Toeplitz Eigen Via Structure` | `use the Levinson-Durbin (or Schur) based inverse iteration with O(n**2) per shifted solve (Trench-Zohar), or the superfast O(n log**2 n) solve by displacement rank 2 (Gohberg-Semencul formula for the inverse in terms of two vectors) for each inverse iteration step, giving individual eigenpairs in O(n log**2 n) per iteration.` |
| 817 | `76da4732` | `Rule` | `Banded Symmetric Eigen Via Bulge Chasing` | `reduce bandwidth b to tridiagonal by Schwarz or Kaufman rotations, cost about 6 n**2 b flops for values and memory n*b; this beats the dense 4/3 n**3 tridiagonalization when b < n/5 roughly, and above that densify and use the dense path.` |
| 818 | `9c918124` | `Rule` | `Sparse Symmetric Banded Via Lanczos Instead` | `for bandwidth b with n b**2 small the shift-invert factorization cost is n b**2 and solves 2 n b per vector; choose bulge chasing when all eigenvalues are needed, shift-invert Lanczos when k << n.` |
| 819 | `2f8861e7` | `Rule` | `Hamiltonian Eigenvalue Structure` | `eigenvalues of H = [A G; Q -A**T] (G, Q symmetric) come in pairs (lambda, -conj(lambda)); a general QR algorithm destroys this pairing by roundoff (a pair on the imaginary axis can leave it), so use the symplectic URV method (Benner-Mehrmann-Xu, Van Loan trick via the square of H: eigenvalues of H**2, an upper Hessenberg-skew form) or the Hamiltonian-Jacobi/Schur ordering to retain structure; accuracy independent of the pairing error.` |
| 820 | `cdf9b387` | `Rule` | `Skew-Hamiltonian Square-Reduced Algorithm` | `reduce a Hamiltonian H to Paige-Van Loan form by symplectic orthogonal similarities, square it (skew-Hamiltonian, so each eigenvalue is doubled) and compute eigenvalues of the 2n x 2n matrix H**2 by a structured QR giving mu = lambda**2 with sqrt; loses half the digits for small eigenvalues (\|lambda\| below sqrt(eps)*norm(H)) so the URV variant avoids squaring for the small ones.` |
| 821 | `f65e4ed5` | `Rule` | `Symplectic Lanczos And Eigenvalues Of Symplectic Matrices` | `eigenvalues come as (lambda, 1/lambda, conj, 1/conj); structure-preserving Lanczos (Benner-Fassbender) uses the symplectic basis and a thick restart with a J-orthogonal form; for a generic QR the pairs lose reciprocity; unit-circle eigenvalues are structurally unstable, so count them by a Krein signature.` |
| 822 | `6a70b44a` | `Rule` | `Real Symmetric Plus Rank One Eigenvalue Update` | `eigenvalues of D + rho*z*z**T solve the secular equation f(lambda) = 1 + rho * sum z_i**2 / (d_i - lambda) = 0 with exactly one root in each interval between consecutive sorted d_i; the root is found by rational (middle way) interpolation, quadratically convergent from the correct side with two-pole models (Bunch-Nielsen-Sorensen, Li), O(n) per eigenvalue.` |
| 823 | `c028265a` | `Rule` | `Arrowhead And Diagonal-Plus-Rank-Structure Eigen` | `symmetric arrowhead [D z; z**T alpha] has characteristic function alpha - lambda - sum_i z_i**2/(d_i - lambda) with one root per interval between sorted d_i, solved as a secular equation with high relative accuracy by stable Loewner vector recomputation; eigenvector (z_i/(d_i - lambda), -1) up to normalization; diagonal plus rank k gives a secular determinant of size k.` |
| 824 | `0cb71f60` | `Rule` | `Tridiagonal Toeplitz Plus Corner Perturbation` | `periodic tridiagonal (cyclic Jacobi) matrices have eigenvalues from the closed form of the circulant for constant diagonals and from a Floquet-Bloch discriminant det[transfer product] = 2*cos(theta) otherwise, solved for lambda by bisection in O(n) per evaluation per root; no dense solve required.` |
| 825 | `93a169df` | `Rule` | `Sturm-Liouville Spectral Collocation Eigen` | `discretize -(p*u')' + q*u = lambda*w*u with Chebyshev collocation (matrices of size N x N dense, O(N**3)), eigenvalue error decays like exp(-c*N) for analytic coefficients but the number of accurate eigenvalues is only N/pi (points per wavelength) for the first quarter at N points, so the trustworthy lambda_k require N > 3*sqrt(lambda_k)-type resolution.` |
| 826 | `1eda4c42` | `Rule` | `Spurious Eigenvalues Of Collocation On Nonnormal Operators: Chebyshev differentiation matrices have eigenvalues with large pseudospectra growing like N**(2m) for m-th order operators and rounding errors produce outliers; test a candidate eigenvalue by varying N and the boundary-row treatment: a true eigenvalue is stable to 1e-8 under N` | `N + 10 and spurious ones are not (Boyd).` |
| 827 | `078a4cc0` | `Rule` | `Sparse Direct Shift-Invert Factorization Choices` | `use nested dissection or minimum-degree ordering of A - sigma*I; 2D mesh with n nodes: O(n**1.5) flops and O(n log n) fill; 3D: O(n**2) flops and O(n**(4/3)) fill, so the break-even of shift-invert versus unpreconditioned Lanczos is a few hundred thousand unknowns in 3D; for symmetric indefinite use Bunch-Kaufman 1x1 and 2x2 pivots with inertia from the D factor.` |
| 828 | `93558545` | `Rule` | `Inertia Count For Spectrum Slicing` | `Sylvester law of inertia, the number of negative pivots in LDL**T = A - sigma*I equals the number of eigenvalues below sigma (exact for exact arithmetic; floating point requires the pivoting strategy to be strictly consistent, otherwise the count can be off by the clusters within roundoff distance); cost one sparse factorization per sigma.` |
| 829 | `e4486518` | `Rule` | `Graph Laplacian Eigenvectors Low Frequencies` | `smallest nonzero eigenpairs of L = D - A by LOBPCG with an algebraic multigrid preconditioner (O(nnz) per iteration, 10 to 40 iterations) or by shift-invert at a small negative shift; the iteration count follows the relative gap (lambda_3 - lambda_2)/lambda_2 so a tiny lambda_2 (nearly disconnected graph) is slow: first find connected components by a graph search and run per component.` |
| 830 | `e214d5cd` | `Rule` | `Perron Vector Of A Nonnegative Matrix` | `use the power method with the shift (A + c*I) with c = trace/n to remove periodicity (period-d graph, eigenvalues of modulus rho at d points), convergence factor \|lambda_2 + c\|/(rho + c); for Google-like matrices use damping alpha (\|lambda_2\| <= alpha) giving rate alpha per iteration (0.85 gives 50 iterations to 1e-3).` |
| 831 | `d1fa8960` | `Rule` | `Block Tridiagonal And Quasiseparable Eigen Via Fast QR` | `rank-structured matrices (companion, Hessenberg plus low rank, quasiseparable) are kept in a generator representation under the QR iteration (Aurentz-Mach-Vandebril-Watkins core-chasing), O(n**2) flops and O(n) memory for the companion matrix of a degree n polynomial, backward stable with respect to the coefficients.` |


#### P11.C08 Nonnormality, Pseudospectra and Eigenvalue Conditioning  (leaves 832..849, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 832 | `5f7f160a` | `Rule` | `Eigenvalue Condition Number Wilkinson` | `for a simple eigenvalue lambda with right and left unit eigenvectors x and y, the first-order sensitivity to a perturbation E is \|d lambda\| <= norm(E)_2 / \|y**H x\|, so s = 1/\|y**H x\| = 1/cos(angle(x,y)); s = 1 for normal matrices and large near defectiveness; LAPACK xGEEVX returns RCONDE = \|y**H x\|, with the computed eigenvalue error about eps*norm(A)/RCONDE.` |
| 833 | `549f647a` | `Rule` | `Defective Eigenvalue Perturbation Law` | `for a Jordan block of size m the perturbation of the eigenvalue behaves like (delta)**(1/m) (Lidskii-Vishik-Lyusternik), so a 10x10 Jordan block under 1e-16 perturbation shifts the eigenvalue by 1e-1.6 = 0.025; the computed eigenvalues of a defective matrix lie on a circle of radius (eps*norm(A))**(1/m) around the true one (checkable by the ring pattern in the complex plane).` |
| 834 | `22d9d090` | `Rule` | `Pseudospectrum Definition Equivalent Forms` | `Lambda_eps(A) = set of z with sigma_min(z*I - A) <= eps = set of z with norm(inv(z*I - A)) >= 1/eps = union over norm(E) <= eps of spec(A + E); the form with the smallest singular value is the algorithmic one, cost per grid point min singular value by inverse Lanczos on (z*I - A)**H (z*I - A) after a Schur reduction (O(n**2) per point on triangular T).` |
| 835 | `60c3c467` | `Rule` | `Pseudospectrum Grid Algorithm Fast` | `reduce A to complex Schur form T (25 n**3 flops once), then at each grid point compute sigma_min(z*I - T) by inverse iteration (or Lanczos on the Hermitian matrix) with triangular solves, O(n**2) per iteration and 2 to 5 iterations; total about n**2 * 5 * N_grid, versus n**3 per point for plain SVD (Trefethen EigTool).` |
| 836 | `8b5c9213` | `Rule` | `Pseudospectrum Contour Tracking` | `follow the eps-level curve of sigma_min(z*I - A) by a predictor-corrector step along the tangent perpendicular to the gradient (gradient from the singular vectors u, v of sigma_min as Re or Im of v**H u), about 100 points per curve and so 100 sigma_min evaluations, which beats a full grid by a factor 100 to 1000 when one level is needed; the Bekas-Gallopoulos criss-cross algorithm finds the boundary crossings on grid lines instead.` |
| 837 | `efe7dff1` | `Rule` | `Kreiss Matrix Theorem Transient Bound` | `K(A) = sup over Re z > 0 of Re(z) * norm(inv(z*I - A)) satisfies K(A) <= sup_k norm(exp(t*A)) <= e*n*K(A) (continuous time), and for powers sup_k norm(A**k) <= e*n*K(A) in discrete time; so the transient growth of non-normal systems is predicted by the pseudospectral abscissa without time stepping; sharp growth like n for the Toeplitz-like examples.` |
| 838 | `da37d157` | `Rule` | `Pseudospectral Abscissa And Transient Growth Lower Bound` | `alpha_eps(A) = max Re(z) over Lambda_eps(A) and sup_t norm(exp(t*A)) >= alpha_eps(A)/eps for every eps > 0 (Kreiss lower bound); computed by the Burke-Lewis-Overton quadratically convergent level-set algorithm, a few eigenvalue solves of a Hamiltonian matrix of size 2n.` |
| 839 | `24e67585` | `Rule` | `Non-Normality Measure Departure From Normality Henrici` | `dep(A)**2 = norm(A)_F**2 - sum_i \|lambda_i\|**2 (Frobenius norm of the strictly upper triangular part of any Schur form), zero iff A is normal; the eigenvalue perturbation bound is that every eigenvalue of A + E lies within max(gamma, gamma**(1/n)) of the spectrum of A with gamma = norm(E)_2 * sum_(k=0 to n-1) dep(A)**k / k! (Henrici).` |
| 840 | `ec998035` | `Rule` | `Bauer-Fike Enclosure Computation` | `for diagonalizable A = V*D*V**-1 every eigenvalue of A + E lies within kappa_p(V)*norm(E)_p of some eigenvalue of A; cheap with the computed V (cost cond estimate O(n**2)); if V is ill-conditioned the bound is pessimistic by orders (Jordan-like), so combine with the individual condition numbers (Wilkinson) rather than kappa(V) alone.` |
| 841 | `343b7e04` | `Rule` | `Kahan-Parlett-Jiang Cluster Condition` | `for a cluster of m eigenvalues with invariant subspace condition the mean of the cluster is better conditioned than individuals: sensitivity of the average lambda_bar = (1/m)*trace(T11) is 1/\|trace condition\|, norm(P) projector condition; computed via the spectral projector norm which for a block T11 and T22 equals sqrt(1 + norm(inv-Sylvester-solution)**2).` |
| 842 | `d771bae7` | `Rule` | `Sep Function And Invariant Subspace Sensitivity` | `sep(T11, T22) = min norm(T11*X - X*T22)_F over unit X, equals sigma_min of the Kronecker matrix I (x) T11 - T22**T (x) I, estimated in O(n**3) by solving Sylvester equations with the Higham-Hager 1-norm estimator (LAPACK xTRSEN with condition estimates); angle of the computed subspace is about eps*norm(A)/sep.` |
| 843 | `b005caae` | `Rule` | `Eigenvector Sensitivity Of Simple Eigenvalues` | `first-order angle(x(A+E), x(A)) <= norm(E) / min_(j != 1) \|lambda_j - lambda_1\| for normal A, and in general norm(E) * norm(reduced resolvent) = norm(E)/sep(lambda_1, T22) for the triangularized T; loss of digits at a small gap by factor 1/gap; no meaningful vector at gap below eps*norm(A).` |
| 844 | `120bf085` | `Rule` | `Mixed Backward-Forward Error Reporting` | `for a computed pair report (a) residual r = A*z - theta*z, (b) backward error eta = norm(r)/(norm(A)*norm(z) + \|theta\|*norm(z)) = relative norm of the smallest E with (A + E) z = theta z, (c) forward bound \|theta - lambda\| <= eta*norm(A)/RCONDE to first order; a pair with eta < eps*10 is as good as the data warrants (Wilkinson's criterion).` |
| 845 | `994d9eae` | `Rule` | `Wilkinson 20 Polynomial Companion Eigenvalue Failure Case` | `the integer roots 1 to 20 of prod(x - k) via the companion matrix in double precision give errors about 1e-1 relative in the middle roots because the relative root condition number is about 1e13; the QR algorithm is backward stable but the problem is ill-conditioned; the compensation is high-precision or the polynomial in a better basis (Chebyshev) or an iterative refinement against the Vandermonde-free evaluation.` |
| 846 | `349a5862` | `Rule` | `Normal-Matrix Test For Fast Path` | `if norm(A*A**H - A**H*A)_F <= 10*eps*norm(A)_F**2 the matrix is numerically normal and Schur form is diagonal, eigenvector matrix unitary (use the Hermitian-like algorithm for the real or imaginary part separately for commuting Hermitian and skew parts), saving a factor 2 to 4 in the vectors computation and avoiding condition-number worry.` |
| 847 | `59d95348` | `Rule` | `Real Schur Form 2x2 Block Standardization` | `real matrix eigenvalues in complex pairs are held in 2x2 blocks with equal diagonal entries (standardized by a rotation so that h11 = h22 and h12*h21 < 0); eigenvalues a +- i*sqrt(-h12*h21); standardizing is needed before reordering and before condition estimation (LAPACK dlanv2).` |
| 848 | `f880119c` | `Rule` | `Eigenvalue Via Schur-Parlett Versus Eigendecomposition For Non-Normal Matrix Function` | `function values from the eigendecomposition have relative error about eps*kappa(V) while the Schur-Parlett method has error eps times the growth factors of the block recurrence; use Schur when kappa(V) exceeds 1e6.` |
| 849 | `225b4e89` | `Rule` | `Numerical Range Bounds And Crouzeix Conjecture` | `the numerical range W(A) contains the spectrum, and norm(p(A)) <= (1 + sqrt(2)) * max over W(A) of \|p(z)\| (Crouzeix-Palencia 2017); this bounds polynomial Krylov and GMRES-type residuals for nonnormal A in terms of W(A) (computed by Johnson's algorithm: support function from the largest eigenvalue of the Hermitian part of exp(i*theta)*A).` |


#### P11.C09 Eigenvalue Enclosures and Perturbation Series  (leaves 850..864, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 850 | `bb139d3f` | `Rule` | `Gershgorin With Scaling Optimization` | `all eigenvalues of A lie in the union of discs \|z - a_ii\| <= sum_(j != i) \|a_ij\| d_j/d_i for any positive diagonal D; choose d from the Perron vector of the matrix \|offdiag(A)\| to equalize the radii (Varga), giving the tightest union in the sense of the spectral radius of the comparison matrix; each isolated union of k discs holds exactly k eigenvalues.` |
| 851 | `4273b6e0` | `Rule` | `Brauer Ovals Of Cassini` | `each eigenvalue lies in the union over i != j of ovals \|z - a_ii\| * \|z - a_jj\| <= R_i * R_j (row sums off-diagonal), contained in the Gershgorin union and at most n(n-1)/2 ovals; the computational check costs O(n**2) and tightens bounds for matrices with pairs of near-equal diagonal entries.` |
| 852 | `ab26c6a2` | `Rule` | `Weyl Inequalities For Hermitian Sum` | `lambda_(i+j-1)(A+B) <= lambda_i(A) + lambda_j(B) and the min-max forms; an eigenvalue of A + E is within norm(E)_2 of the corresponding eigenvalue of A (Weyl), and the perturbation for a low-rank E of rank r moves at most r eigenvalues across a given point (interlacing), used in counting.` |
| 853 | `ea6e453b` | `Rule` | `Cauchy Interlacing For Compression` | `for a Hermitian A with eigenvalues lambda_1 <= lambda_2 <= lambda_n and an orthonormal Q of k columns, the Ritz values theta_1 <= theta_2 <= theta_k of Q**H*A*Q satisfy lambda_i <= theta_i <= lambda_(n-k+i) for each i; this gives rigorous one-sided bounds (upper bounds for the lowest eigenvalues) from any subspace and is the basis of Rayleigh-Ritz certification.` |
| 854 | `7c93d708` | `Rule` | `Kato-Temple And Lehmann-Maehly Bounds` | `if (theta, z) is a Rayleigh quotient pair with residual norm r and the interval (a, b) contains theta and exactly one eigenvalue lambda with a gap beyond, then \|theta - lambda\| <= r**2/(gap) (Temple/Kato: -r**2/(b - theta) <= lambda - theta <= r**2/(theta - a)); quadratic in the residual, gives intervals with rigorous bounds when a gap to the rest of the spectrum is known.` |
| 855 | `7fbb0f1b` | `Rule` | `Lehmann Optimal Bound With Shifts` | `for a set of Ritz values and the residual matrix the Lehmann-Goerisch method gives sharp lower bounds for eigenvalues of a differential operator from a finite-element space plus an auxiliary flux basis; achieves bounds with error O(h**4) against the O(h**2) of the upper bound in 1D to 2D Laplacian examples (Goerisch, Plum).` |
| 856 | `ea48f606` | `Rule` | `Rump Verified Eigenvalue Inclusion` | `for an approximate pair (lambda_hat, x_hat) solve for a residual correction in interval arithmetic using Krawczyk or an interval Newton on the (n+1)-dimensional system A*x - lambda*x = 0, x(k) = 1; cost about 6 times an approximate solve; returns a bounding disc containing exactly one eigenvalue when the verification succeeds, and fails (returns no result) for multiple eigenvalues.` |
| 857 | `873b1dc9` | `Rule` | `Verified Cluster Inclusion Via Invariant Subspace` | `for an approximate invariant subspace basis X and residual R = A*X - X*M, the eigenvalues of the cluster lie in a verified union of discs around the eigenvalues of M with radius from norm(R) and a computed bound on the inverse of the Sylvester operator, using interval residual evaluations (Miyajima, Rump-Ogita); the number of eigenvalues per disc is certified by continuity, and the method fails when the cluster separation is below the radius.` |
| 858 | `3309dc0c` | `Rule` | `Rayleigh-Schroedinger Perturbation Series` | `for A(t) = A0 + t*A1 with simple eigenvalue lambda0 and reduced resolvent S = (lambda0*I - A0)**+, lambda(t) = lambda0 + t * <A1> + t**2 * <A1*S*A1> + t**3 * (<A1*S*A1*S*A1> - <A1>*<A1*S**2*A1>) + big-O(t**4); the radius of convergence is the distance to the nearest exceptional point (branch point) of the analytic continuation, found by the Kato criterion norm(A1) < gap/2 sufficient (Kato) for Hermitian A0.` |
| 859 | `c31d1de2` | `Rule` | `Kato Resolvent Series Convergence Radius` | `the eigenprojection P(t) = sum_(n >= 0) t**n P_n is analytic for \|t\| < gap/(2*norm(A1)) in the Hermitian case, with the n-th term built from products of the reduced resolvent S and the perturbation A1 (n factors of A1); the Kato bound is not sharp (the true radius is the distance to the nearest complex exceptional point), so use Pade approximants on the series to continue beyond it.` |
| 860 | `bdcaccd6` | `Rule` | `Pade Resummation Of Perturbation Series` | `the diagonal Pade of the Rayleigh-Schroedinger series extends the radius to the nearest pole-free region; for the anharmonic oscillator H = p**2 + x**2 + g*x**4 the series diverges factorially (coefficients grow like (3**n)*n!) but the Pade and Borel-Pade give 6 to 10 digits at g = 1 from 20 terms, a classic checked example (Bender-Wu).` |
| 861 | `3b095402` | `Rule` | `Exceptional Point Detection` | `a branch point of order m (m eigenvalues coalesce with a Jordan block) is detected by eigenvalue condition numbers diverging as 1/(distance) and the characteristic polynomial's discriminant vanishing; eigenvalues near it split like (t - t0)**(1/m), continuation must use arclength steps in complex t to cross; simple continuation fails by swapping branches.` |
| 862 | `ce1c6a7c` | `Rule` | `Eigenvalue Derivatives By Adjoint Formula` | `d lambda/dp = y**H (dA/dp) x / (y**H x) for a simple eigenvalue; second derivative adds the reduced-resolvent term 2 y**H (dA/dp) S (dA/dp) x/(y**H x); eigenvector derivative by the Nelson method (one bordered solve); for repeated eigenvalues the derivatives are eigenvalues of the small projected matrix Y**H (dA/dp) X; cost one solve per parameter.` |
| 863 | `c5195c1b` | `Rule` | `Wielandt Hoffman Sum Bound For Hermitian` | `sum_i (lambda_i(A+E) - lambda_i(A))**2 <= norm(E)_F**2, hence the sorted spectrum is 1-Lipschitz in Frobenius norm (stability of spectrum under sample covariance noise, useful for PCA error planning); for singular values the analogous bound sum (sigma_i(A+E) - sigma_i(A))**2 <= norm(E)_F**2 (Mirsky).` |
| 864 | `a320f578` | `Rule` | `Davis-Kahan Sin Theta Bound` | `the angle between spectral subspaces of A and A + E satisfies norm(sin Theta) <= norm(E*U)/delta with delta the separation of the wanted eigenvalues from the rest; for Hermitian sin Theta uses delta without constant, for a general bound with the factor pi/2 (Davis-Kahan sin theta theorem); sets the achievable subspace precision of randomized and noisy eigen computations.` |


#### P11.C10 Polynomial, Nonlinear, Parametric and Tensor Eigenproblems  (leaves 865..882, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 865 | `24cd011f` | `Rule` | `Polynomial Eigenproblem Linearization Companion` | `P(lambda) = sum_(k=0 to d) lambda**k A_k with a d*n x d*n pencil (first or second companion form); eigenvalues exact but conditioning can be worse than the original by the factor (max norm A_k / norm A_d)**d-like growth, so scale the coefficients first (Fan-Lin-Van Dooren scaling with tau = sqrt(norm A_0/norm A_2) for the quadratic) and monitor the backward error of the original problem (Tisseur) not of the pencil.` |
| 866 | `7aae0a19` | `Rule` | `Quadratic Eigenproblem Backward Error Rule` | `for Q(lambda) = lambda**2 M + lambda C + K, the linearization's backward error is acceptable for the original problem when norm(M), norm(C), norm(K) are of the same order (heavy damping or poor scaling breaks it); apply the eigenvalue scaling lambda = gamma*mu with gamma = sqrt(norm(K)/norm(M)) and the balance of the pencil before QZ; cost 8 n**3 flops times a constant for 2n x 2n QZ.` |
| 867 | `8df8af52` | `Rule` | `Structured Linearization Palindromic And Hamiltonian: T-palindromic polynomials P(z) = z**d P(1/z)**T have spectra symmetric under z` | `1/z, T-even gives lambda -> -lambda; use structured linearizations (Mackey-Mackey-Mehl-Mehrmann) with a structured algorithm so the pairing survives roundoff; gyroscopic and rail-track vibration are the standard cases.` |
| 868 | `a1da8546` | `Rule` | `Vector Space DL(P) Of Linearizations` | `the space of pencils L(lambda) with ansatz vector v, L*(lambda (x) I) = v (x) P(lambda), contains all symmetric linearizations (B(v) symmetric when P is), and contains almost all linearizations in the generic sense; choose v by minimizing the condition number of the eigenvalues, v = e_1 (first companion) or v = e_d are two extreme choices.` |
| 869 | `58c9b08d` | `Rule` | `Fiedler Linearizations And Block Minimal Bases` | `permuted products of block elementary matrices give n! types of linearizations with the same cost as companion forms and different conditioning, selectable for orthogonality of Chebyshev-basis polynomials (colleague pencil for Chebyshev basis avoids monomial conversion error).` |
| 870 | `dc94fb18` | `Rule` | `Rational Eigenproblem Via Pade Or AAA Interpolation` | `replace a nonlinear T(lambda) by a rational R(lambda) of type (m,m) fitted on the region by AAA (adaptive Antoulas-Anderson, barycentric, nodes chosen greedy by maximal error), then solve the linear generalized eigenproblem of size m*n from the barycentric linearization; error is the interpolation error on the contour with typical m = 10 to 40 for a target accuracy 1e-8 (NLEIGS, Guttel-Van Beeumen-Meerbergen-Michiels).` |
| 871 | `b738be09` | `Rule` | `NLEIGS Rational Krylov For Nonlinear Eigenproblems` | `choose poles (singularities of f) and Leja-Bagby interpolation nodes in the target region Sigma, form a dynamic linearization; rational Krylov with the shifts inside Sigma converge geometrically with rate set by the Walsh-Hermite potential of the node distribution; cost is a sparse LU per shift and cheap updates, memory n*m.` |
| 872 | `31490230` | `Rule` | `Beyn Contour Integral Nonlinear Solver` | `A_0 = (1/(2*pi*i)) integral over Gamma T(z)**-1 * V dz and A_1 = (1/(2*pi*i)) integral z T(z)**-1 V dz with random V of size n x l, then the SVD of A_0 (rank = number of eigenvalues inside Gamma, truncated at 1e-10) gives a small matrix B whose eigenvalues are those of T inside Gamma; quadrature error decays geometrically with N_c (distance to the contour); needs l at least the largest geometric multiplicity.` |
| 873 | `0985a1f9` | `Rule` | `Beyn Failure Modes` | `eigenvalues near the contour create a large quadrature error (filter value around 1/2); a rank decision by singular values is fragile when the numerical rank of A_0 is ambiguous (rank gap smaller than the quadrature error), then re-run with a different contour or probing block (2 to 3 runs shift the failure); nonnormal T amplifies the rank issue.` |
| 874 | `f0e2f594` | `Rule` | `Newton Type Methods For T(lambda) x = 0` | `Newton on F(x, lambda) = (T(lambda) x; v**H x - 1) converges quadratically for a simple eigenvalue, each step solves a bordered system with T(lambda) and T'(lambda) (one factorization per step), the residual inverse iteration of Neumaier uses a fixed LU of T(sigma) and converges linearly with a rate proportional to \|lambda - sigma\|.` |
| 875 | `69046c26` | `Rule` | `Nonlinear Arnoldi Safeguarded Iteration` | `expand a projection space with the direction x = inv(T(sigma))*T(theta) u and solve the projected nonlinear eigenproblem by dense methods; the Rayleigh functional iteration (Hermitian-type, T(lambda) with min-max characterization, Voss) gives eigenvalues in order with guaranteed monotone convergence; restarts reduce memory by locking.` |
| 876 | `060277db` | `Rule` | `Delay Eigenvalue Problem Solution Operator Discretization` | `for x'(t) = A x(t) + B x(t - tau) the characteristic equation (lambda I - A - B exp(-lambda tau)) x = 0; the Chebyshev collocation of the infinitesimal generator (Breda-Maset-Vermiglio) gives an N*n x N*n eigenproblem with spectral accuracy exp(-c*N) for the rightmost eigenvalues; the stability decision needs the rightmost eigenvalue count up to 20 collocation points.` |
| 877 | `fd115388` | `Rule` | `Parameter Dependent Eigenpair Continuation Details` | `track (lambda(t), x(t)) by the bordered Newton corrector (A(t) - lambda I, x_0**H) and a step size controlled by the corrector contraction (target 2 to 3 Newton iterations); bifurcation points are detected by a sign change of the determinant of the bordered Jacobian (test function), then branch switching by the eigenvector of the Jacobian.` |
| 878 | `7105232a` | `Rule` | `Eigenvalue Optimization Parametric Spectral Abscissa` | `minimize the largest real part of A(p), a nonsmooth nonconvex function; the gradient sampling algorithm or BFGS with a nonsmooth line search (Overton, HANSO) finds local minimizers, often with eigenvalue multiplicities (Lewis-Overton), at local minimizers several eigenvalues typically share the optimal real part (active set on a vertical line), which is why smooth optimizers stall.` |
| 879 | `3a2f418e` | `Rule` | `Tensor Eigenvalue Z-Eigenvalue Via SS-HOPM` | `for a symmetric order-m tensor A, A x**(m-1) = lambda x with norm(x) = 1, the shifted symmetric higher-order power method x <- (A x**(m-1) + alpha x)/norm(A x**(m-1) + alpha x) with shift alpha > (m-1)*beta where beta is the largest Hessian-type bound ensures monotone convergence to a Z-eigenpair (Kolda-Mayo); local solution only, several random starts needed since the number of Z-eigenvalues for m = 3 is at most 2**n - 1 (Cartwright-Sturmfels count ((m-1)**n - 1)/(m - 2) for generic tensors).` |
| 880 | `fb058831` | `Rule` | `Tensor Eigenvalue H-Eigenvalue Perron-Frobenius` | `for a nonnegative irreducible tensor the NQZ power-type iteration (Ng-Qi-Zhou) x_i <- (A x**(m-1))_i**(1/(m-1)) converges to the unique positive H-eigenvector when the tensor is primitive; the spectral radius is bounded by the min and max of the row ratios (A x**(m-1))_i / x_i**(m-1) during the iteration, giving certified two-sided bounds each step.` |
| 881 | `b2e4a0c0` | `Rule` | `Tensor Eigenvalue Global Solution By Polynomial Systems` | `all eigenpairs of a small tensor (n up to 5, m = 3 or 4) by homotopy continuation or by Groebner basis of the system A x**(m-1) = lambda x, sum x**2 = 1, number of solutions ((m-1)**n - 1)/(m-2) (Cartwright-Sturmfels) for generic A; no cheap alternative exists for the global spectrum (the problem is NP-hard in general, Hillar-Lim).` |
| 882 | `fdf4bc42` | `Rule` | `Matrix Pencil Method Via Hankel Eigenproblem` | `for sampled sums of exponentials y_k = sum_j c_j z_j**k the poles z_j are the eigenvalues of the pencil Y_1 - z Y_0 built from Hankel matrices of the data and truncated by SVD to the model order; error about the noise-to-signal ratio times conditioning, order determined by the singular value gap, superresolution beyond the FFT limit; ESPRIT is the same with a shift-invariance subspace formulation.` |


#### P11.C11 Matrix Functions, Deflation, Slicing, Precision and Hardware  (leaves 883..895, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 883 | `21ea558a` | `Rule` | `Eigen Based Matrix Function Of Hermitian Matrix` | `f(A) = V f(D) V**H is backward stable in the sense that f(A_hat) with A_hat = A + E, norm(E) = O(eps*norm(A)); the cost 10/3 n**3 for the tridiagonal route plus 2 n**3 for the product; for f with large derivatives at the spectrum (exp of a negative large matrix) the forward error is cond_f(A)*eps with cond_f the Frechet derivative condition number.` |
| 884 | `4b306303` | `Rule` | `Frechet Derivative Via Divided Differences On Eigenbasis` | `for A = V D V**-1 the Frechet derivative L_f(A, E) = V (f[lambda_i, lambda_j] o (V**-1 E V)) V**-1 with divided differences f[x,y] = (f(x)-f(y))/(x-y) (diagonal: f'(x)); cost O(n**3) once and then O(n**3) per direction; for close eigenvalues compute the divided difference by the stable (contour or log-sum-exp) form to avoid cancellation.` |
| 885 | `9d7a9200` | `Rule` | `Deflation Hotelling Wielandt Schur Locking Comparison` | `Hotelling (A - lambda_1 v1 v1**H) only for Hermitian/normal A and unstable in floating point for poorly converged vectors (error growth of eps/gap), Wielandt (A - sigma v1 w**H, w**H v1 = 1) preserves all other eigenvalues exactly for any w with the same property, and Schur locking (orthogonal projection against locked Schur vectors) is backward stable and used in ARPACK and SLEPc; use the last one when more than a handful of pairs are needed.` |
| 886 | `74414dd2` | `Rule` | `Deflation Of Converged Pairs In Block Methods Lock Versus Purge` | `lock converged vectors (keep them in the basis, orthogonalize against them) when the problem is Hermitian with moderate clusters, purge unwanted Ritz vectors on the other hand to bound memory; locking cost is the extra orthogonalization n*k_locked per step, soft locking saves the matrix products only.` |
| 887 | `f1fb94b9` | `Rule` | `Spectrum Slicing Partition Rule Balanced Counts` | `choose the slice endpoints so that each interval contains about N_k/p eigenvalues from the inertia counts (bisection on the counting function with a stochastic count first, then exact LDL**T counts at the chosen points); a Hermitian problem of n = 10**6 with 10**4 wanted eigenvalues needs about 20 to 100 slices with factorizations of cost c(n) each, embarrassingly parallel (Campos-Roman, Li-Xi-Saad).` |
| 888 | `d7d31413` | `Rule` | `Spectral Density Estimate For Slice Planning` | `the KPM density of states with 10**2 moments and 10 to 30 random vectors predicts the eigenvalue count per slice within a few percent at the cost of 10**3 to 10**4 matrix-vector products, enough to balance load and to choose the degree for polynomial filtering (Lin-Saad-Yang).` |
| 889 | `5759190e` | `Rule` | `Mixed Precision Eigensolver Refinement` | `compute eigenpairs in single precision then refine each pair in double by Newton on (A - lambda I) x = 0, x(k) = 1 with a single-precision LU reused as the preconditioner (needs the shifted matrix not too close to singular, gap above 1e-4), cost about 2n matrix-vector products and a low-precision factorization; convergence quadratic digits per step limited by the condition of the pair (Dongarra-Tomov-Tsai-type refinement for eigenvectors).` |
| 890 | `de2c14b3` | `Rule` | `Half Precision Subspace Iteration With Higher Precision Rayleigh-Ritz` | `apply A in fp16 or bf16 (with fp32 accumulate on tensor cores), orthonormalize in fp32 or fp64, Rayleigh-Ritz in fp64; accuracy limited to u_low*norm(A)*sqrt(n) in the matrix application, so eigenvalue accuracy of order 1e-3 relative per application, useful as a filtering step followed by a double refinement.` |
| 891 | `e17ae68f` | `Rule` | `Jacobi Method On GPU Batched Small Matrices` | `for batches of 16 x 16 to 128 x 128 symmetric matrices one-sided or two-sided Jacobi with parallel orderings (round-robin: n/2 independent rotations per step, n-1 steps per sweep) outperforms QR on GPUs (cuSOLVER batched syevj) by factors 5 to 20; accuracy near eps with 6 to 10 sweeps.` |
| 892 | `c2cee796` | `Rule` | `Distributed Dense Eigensolver Communication Costs` | `two-dimensional block-cyclic ScaLAPACK-like pdsyevd has communication volume about n**2/sqrt(p) words per process and latency about n log p, so strong scaling stops where tridiagonalization (memory bound, half level-2 BLAS) dominates; ELPA two-stage with a band reduction reaches 2 to 4 times better scaling for n above 50000.` |
| 893 | `48bf42fe` | `Rule` | `Distributed Sparse Eigensolver Scaling` | `Lanczos and LOBPCG spend per iteration one halo exchange (surface to volume ratio) and global reductions of size k**2 for orthogonalization; the reductions limit scaling at about 10**4 cores for k above 50, communication-avoiding versions (s-step) group s steps per reduction at a loss of stability growing like the conditioning of the monomial or Newton s-step basis.` |
| 894 | `665280ee` | `Rule` | `Communication Avoiding Lanczos S-step` | `build the basis [v, A v, up to A**s v] by the Newton basis with Leja-ordered Ritz shifts (stable for s up to 10 to 20) and orthogonalize by a TSQR block, with one reduction per s steps; accuracy loss against standard Lanczos is a factor about the condition number of the basis, monitored by the Gram matrix condition number.` |
| 895 | `b1f80c57` | `Rule` | `Eigenvalue Computation Out Of Core` | `for matrices not fitting in memory use Lanczos with the matrix streamed from disk each product (cost nnz/bandwidth per product, for a 1 TB matrix at 3 GB/s about 5 minutes per product, so the number of products dominates); block methods with b vectors share each stream b times, so choose the block size by the ratio of the disk time to the computation time.` |


#### P11.C12 SVD, Low-Rank and Large-Scale Singular Value Fallbacks  (leaves 896..908, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 896 | `6e18d6b7` | `Rule` | `Truncated SVD By Lanczos Bidiagonalization With Reorthogonalization` | `k largest triplets of an m x n sparse A cost about (m_it) products with A and A**T where m_it is about 2k to 3k per restart cycle and the one-sided reorthogonalization of the right vectors only (Simon-Zha) halves the orthogonalization cost; residual for each triplet is beta_m*\|last component\| and error in sigma at most residual**2/gap.` |
| 897 | `d698533e` | `Rule` | `Singular Value Gap Condition For Truncation Rank` | `choose the truncation rank r where sigma_(r+1)/sigma_r falls below 0.1 or the cumulative energy exceeds 1 - delta; Eckart-Young-Mirsky guarantees the truncated SVD is the best rank-r approximation in spectral and Frobenius norm, error sigma_(r+1) and sqrt(sum_(i>r) sigma_i**2) respectively, so any competitor is judged against these values.` |
| 898 | `f1833177` | `Rule` | `Optimal Hard Threshold For Noisy Singular Values` | `for an m x n matrix with iid noise of known standard deviation s the optimal truncation threshold is tau = lambda(beta)*sqrt(n)*s, with lambda(beta) = sqrt(2*(beta + 1) + 8*beta/((beta + 1) + sqrt(beta**2 + 14*beta + 1))) for beta = m/n at most 1 (Gavish-Donoho) and lambda(1) = 4/sqrt(3) = 2.309 for a square matrix (computed); with unknown noise level use tau = omega(beta)*median(sigma) with omega approx 0.56*beta**3 - 0.95*beta**2 + 1.82*beta + 1.43 (omega(1) = 2.86).` |
| 899 | `61b3f1f7` | `Rule` | `Marchenko-Pastur Edge Rule Of Thumb` | `noise-only singular values of an m x n matrix with iid entries of variance s**2 lie below s*(sqrt(m) + sqrt(n)); signal singular values below this edge are not separable from noise (BBP phase transition: a spike of strength theta is detected when theta > (m*n)**(1/4)*s), so do not request eigenvectors under that threshold.` |
| 900 | `429b5d45` | `Rule` | `Streaming Frequent Directions Eigen Sketch` | `maintain a 2l x n sketch B, when full compute the SVD, subtract sigma_l**2 from the squares and shrink, deterministic bound 0 <= A**T A - B**T B <= norm(A - A_k)_F**2/(l - k) (Liberty, Ghashami et al), cost O(n l) per row amortized O(n l) / l per row = O(n) with the fast variant, one pass, mergeable across machines.` |
| 901 | `d6909195` | `Rule` | `Jacobi SVD For Matrices With Graded Rows` | `one-sided Jacobi after row and column scaling computes small singular values with high relative accuracy when the matrix is of the form D*B with well-conditioned B (Demmel-Veselic), whereas bidiagonalization-based methods lose relative accuracy for singular values below eps*sigma_1; the price is 3 to 10 times more time.` |
| 902 | `9c2ebc8a` | `Rule` | `Low-Rank Plus Sparse Decomposition Fallback Via Principal Component Pursuit` | `when A = L + S with L low rank and S sparse minimize norm(L)_* + lambda*norm(S)_1 with lambda = 1/sqrt(max(m,n)) by ADMM (singular value thresholding per iteration, cost an SVD of size m x n each iteration); exact recovery under incoherence of L and random support of S (Candes et al) requires a rank r <= rho_r*n/log(n)**2.` |
| 903 | `edb2ff33` | `Rule` | `Matrix Completion Fallback Via Singular Value Thresholding` | `when entries are missing and a low-rank structure is assumed use iterative soft thresholding of singular values with step size delta in (0, 2) (Cai-Candes-Shen) or alternating least squares (cost O(\|Omega\| r**2 + (m+n) r**3) per sweep); recovery needs \|Omega\| of order n*r*log n sampled entries under incoherence.` |
| 904 | `8b159c6d` | `Rule` | `Eigenfaces Style PCA Via Gram Matrix Trick` | `for n samples of dimension d >> n take eigenvectors of the n x n Gram matrix X X**T (cost n**2 d + n**3 rather than d**3) and lift by X**T u / sigma; loses small singular values to the squaring effect (relative accuracy below sqrt(eps)) so use a thin QR first when the small ones matter.` |
| 905 | `0344ecf4` | `Rule` | `Generalized SVD Of Matrix Pair GSVD` | `for (A, B) with the same number of columns compute A = U C X**H, B = V S X**H with C**2 + S**2 = I by the Paige-Saunders CS decomposition after a QR of [A; B] (LAPACK xGGSVD3), cost cost of order 20 n**3 flops for the square case; the generalized singular values c_i/s_i equal sqrt of the eigenvalues of the pencil A**H A - lambda B**H B.` |
| 906 | `360fb659` | `Rule` | `Polar Decomposition By Zolotarev Iterations QDWH` | `A = U_p H with the QR-based dynamically weighted Halley iteration X_(k+1) = X_k (a_k I + b_k X_k**H X_k)(I + c_k X_k**H X_k)**-1 converging in at most 6 iterations for cond up to 1e16 (Nakatsukasa-Bai-Gygi), each step a QR of [sqrt(c)X; I]; cost a few multiples of 10 n**3 flops in total, the stable parallel route to the SVD by polar decomposition plus Hermitian eigenproblem (QDWH-SVD).` |
| 907 | `e93808c8` | `Rule` | `Zolo-PD And Zolo-eig Via Zolotarev Rational Functions` | `the best rational approximant of sign(x) on [1/kappa, 1] of type (r, r) has error decaying like exp(-pi**2 r/ log(4 kappa)) (Zolotarev), so r = 8 at kappa 1e16 and just 2 iterations suffice with 8 parallel QR factorizations per iteration (Nakatsukasa-Freund), enabling spectral divide and conquer for Hermitian eigenproblems with the polar factor as a spectral projector (I + sign(A - sigma I))/2.` |
| 908 | `3c018013` | `Rule` | `Spectral Divide And Conquer By Matrix Sign` | `for a general matrix split the spectrum at a line by computing sign(A - sigma I) (Newton or Halley iteration with scaling), project onto the invariant subspaces via the QR with column pivoting of the projector, recurse; communication-optimal (Ballard-Demmel-Dumitriu) with cost O(n**3) and log n levels, accuracy lost when an eigenvalue lies within the distance eps-ish of the splitting line.` |


#### P11.C13 Eigen Diagnostics and Certification Checklist  (leaves 909..926, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 909 | `79f8cda9` | `Rule` | `Eigen Diagnostic Backward Error Test` | `for every returned pair compute the scaled residual eta = norm(A*x - lambda*x)_2 / (norm(A)_F*norm(x)_2) and accept when eta <= 10*n*eps for dense solvers and eta <= tol_user otherwise; this is the LAPACK testing standard (tests accept ratios below 30 to 100) and costs one matrix-vector product per pair.` |
| 910 | `15ef731d` | `Rule` | `Eigen Diagnostic Orthogonality Test` | `for Hermitian problems check norm(V**H V - I)_F <= 10*n*eps for the computed vectors, which fails for MRRR with non-isolated clusters (rare, then rerun with divide and conquer) and for unreorthogonalized Lanczos; for Ritz vectors in a B-inner product test norm(V**H B V - I).` |
| 911 | `8d3f72d7` | `Rule` | `Eigen Diagnostic Residual Of Trace And Frobenius Identities` | `check sum lambda_i = trace(A) within n*eps*norm(A) and sum \|lambda_i\|**2 = norm(A)_F**2 - dep(A)**2 (equality for normal A); a deficit between the two flags missing eigenvalues in a partial computation (the counts in an interval are verified by inertia).` |
| 912 | `b0d4b8fa` | `Rule` | `Eigen Diagnostic Two Method Comparison` | `run an independent algorithm for the same wanted eigenvalues (shift-invert Lanczos against LOBPCG, QR against divide and conquer) and compare to 1e-10 relative; disagreement bounds the larger uncertainty and detects missed eigenvalues of multiplicity (a Krylov method started from one vector never sees more than one copy of a multiple eigenvalue).` |
| 913 | `671b8f85` | `Rule` | `Multiple Eigenvalue Miss In Single Vector Krylov Methods` | `an exact multiple eigenvalue appears once in the Lanczos Ritz values for a single starting vector, and the extra copies appear only through roundoff delayed by thousands of steps; use block Lanczos with block size at least the multiplicity, or deflate known eigenspaces, or verify the count by inertia.` |
| 914 | `672e4004` | `Rule` | `Starting Vector Orthogonality Trap` | `a Krylov method started from a vector with no component along the wanted eigenvector (symmetry-orthogonal start, for instance an even start vector for an odd mode) never finds it in exact arithmetic; rounding eventually produces it, so use a random vector with a component in each symmetry class or one start per irreducible representation.` |
| 915 | `817acb8f` | `Rule` | `Convergence Stagnation Diagnosis` | `a stalled residual with Ritz value motion below 1e-3 relative signals either a cluster below the resolution (increase block size), a non-normal Ritz problem (switch to Krylov-Schur and a harmonic or refined extraction), or an inexact inner solve with a loose tolerance (tighten to 0.1 times the outer residual).` |
| 916 | `118e0e92` | `Rule` | `Spurious Ritz Value Detection` | `a Ritz value of A far from the spectrum (nonnormal) is spurious if its residual stays above 1e-6 relative as the basis grows; Ritz values whose pairs have residual below tolerance and appear in two different runs with different starting vectors are genuine.` |
| 917 | `b7bdfe5a` | `Rule` | `Eigenvalue Count By Argument Principle Certificate` | `the number of eigenvalues of A inside a closed contour equals (1/(2*pi*i)) integral of tr(inv(z I - A)) dz, evaluated by trapezoid on a circle with the error geometric in N_c and rounded to an integer; the rounding to an integer is the certificate when the computed value is within 0.1 of an integer, otherwise refine the quadrature.` |
| 918 | `6f6927ec` | `Rule` | `Conditioning-Based Digit Budget` | `digits correct in a computed simple eigenvalue about -log10(eps) - log10(cond_lambda) - log10(norm(A)/\|lambda\|), so a small eigenvalue of a large-norm matrix carries only absolute accuracy eps*norm(A); relative accuracy in all eigenvalues requires a structure (graded, positive definite D*A*D) with a Jacobi or dqds algorithm.` |
| 919 | `4c36c665` | `Rule` | `Test Matrices For Eigen Method Selection` | `use the Wilkinson W21+ (clusters of pairs differing by 1e-14, tests Lanczos/MRRR cluster handling), the Frank matrix (very large eigenvalue condition numbers for the small eigenvalues, tests nonnormal sensitivity), the Grcar and Toeplitz matrices (pseudospectra far from the spectrum), and the Laplacian (test of the gap ratio rule); each exposes one failure mode of a method.` |
| 920 | `9c77d7c6` | `Rule` | `Eigenvalue Solver Selection By Matrix Size Table` | `n below 500 dense QR (milliseconds), 500 to 20000 dense divide and conquer or MRRR with two-stage reduction, above 20000 iterative; the break-even moves with nnz: if nnz per row is below about 50 and k below 0.01 n use Krylov-Schur or LOBPCG, otherwise densify.` |
| 921 | `a3aca352` | `Rule` | `Eigenvalues Of Large Sparse Nonsymmetric Matrices Stability Strip` | `for stability analysis (rightmost eigenvalues) use shift-invert Arnoldi with the shift on the imaginary axis or the Cayley transform; the eigenvalues nearest the axis converge first and the count of unstable modes is certified by the Newton continuation of the rightmost eigenvalue; at Reynolds-scale problems the pseudospectra may make the spectrum irrelevant (transient growth).` |
| 922 | `4940c131` | `Rule` | `Hermitian Positive Definite Generalized Problem Without Factoring B` | `use LOBPCG or the Lanczos method in the B inner product with B-orthonormalization, requiring only B products; the Ritz values converge as for the standard problem with the gap measured in the B-weighted spectrum, and the cost of inv(B) is avoided when B is a mass matrix (apply with lumped mass or Chebyshev iteration, 5 to 10 steps for a well-conditioned mass matrix).` |
| 923 | `32f4f664` | `Rule` | `Eigenvalue Problems From Finite Elements Mass Lumping` | `lumped mass makes B diagonal and the problem standard at the price of an accuracy loss, the eigenvalue error switching from an upper bound (consistent mass) to a lower-leaning bound, convergence O(h**(2p)) for degree p elements for smooth eigenfunctions; both bounds bracket the true value for a Laplacian eigenproblem and give an error estimate from the pair.` |
| 924 | `0f1d56df` | `Rule` | `Eigenvalue Error Estimate For Discretization` | `compare lambda_h at h and h/2: the Richardson estimate lambda - lambda_(h/2) about (lambda_(h/2) - lambda_h)/(2**(2p) - 1) for the eigenvalue order 2p; a-posteriori residual estimators (Dorfler marking) yield adaptive refinement with optimal convergence in the number of degrees of freedom.` |
| 925 | `de9fbb3c` | `Rule` | `Extrapolation Of Eigenvalues Under Mesh Refinement` | `eigenvalues of the discretized Laplacian converge as h**2 for linear elements with a leading error term proportional to lambda**2 h**2 so the error grows with the mode number (accuracy only for modes whose wavelength spans over 10 elements); apply Richardson extrapolation to the sequence for a gain of two orders.` |
| 926 | `26bd6af9` | `Rule` | `Lanczos Eigenvalue Estimate Of The Condition Number For CG` | `the extreme Ritz values of the Lanczos tridiagonal built inside conjugate gradient estimate lambda_min and lambda_max after 10 to 30 iterations to within 1 percent, giving cond estimates for free for preconditioner assessment (the tridiagonal from alpha_k, beta_k: T_kk = 1/alpha_k + beta_(k-1)/alpha_(k-1)).` |


# 17. REGENERATION
Rebuild `.veig` from `eigen.md` whenever the embedded SHA-256 (§16.3) changes.
