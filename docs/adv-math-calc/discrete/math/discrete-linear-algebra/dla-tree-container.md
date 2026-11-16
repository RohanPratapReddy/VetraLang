# DISCRETE LINEAR ALGEBRA TREE CONTAINER — `DlaTree` (`$std::tree::dla`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-linear-algebra.md`

- **NOTE**: New **sub-namespace member** `$std::tree::dla` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1011 entries** of [`discrete-linear-algebra.md`](./discrete-linear-algebra.md) (452 table rows + 559 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16551..E16558` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"discrete linear algebra: finite-field and integer matrices, structured matrices, normal forms, tropical algebra and computation fallbacks"*

```mermaid
flowchart LR
    CAT["discrete-linear-algebra.md<br/>(1011 entries)"] --> BLD["DlaTreeBuilder"] --> V[".vdla (mmap, CRC32C)"] --> TREE["DlaTree"] --> EMIT["DlaEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **9 Parts**, **34 Chapters**, **67 Groups**, **1011 Leaves** (559 rules + 452 rows), **111 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **17114 B (~16.7 KiB)**; Cold (Tier 4) = 16N: 16176 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DlaLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DlaBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DlaLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdla` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DlaEpochGuard`); `.vdla` magic `"VDLA"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16551..E16558`)
```vetra
$struct: $state_dlatree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_dlatree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_dlatree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_dlatree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_dlatree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_dlatree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_dlatree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "dla_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dlatree_empty;
    $transition: ($from <- &$state_dlatree_empty,          $to <- &$state_dlatree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_dlatree_ingesting; }
    $transition: ($from <- &$state_dlatree_ingesting,      $to <- &$state_dlatree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_dlatree_canonicalizing; }
    $transition: ($from <- &$state_dlatree_canonicalizing, $to <- &$state_dlatree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_dlatree_phf_building; }
    $transition: ($from <- &$state_dlatree_phf_building,   $to <- &$state_dlatree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_dlatree_frozen_ready; }
    $transition: ($from <- &$state_dlatree_empty,          $to <- &$state_dlatree_mmap_readonly,  $guard <- (vdla_opened == true))            { $current_state <- &$state_dlatree_mmap_readonly; }
    $transition: ($from <- &$state_dlatree_mmap_readonly,  $to <- &$state_dlatree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_dlatree_corrupted; }
}
$struct: DlaRuleNotFound        { u32 code <- 16551u; str error_id <- "E16551"; str head; str message; }
$struct: DlaOutsideValidity     { u32 code <- 16552u; str error_id <- "E16552"; u32 leaf; str validity_note; str message; }
$struct: DlaCatalogCorruptError { u32 code <- 16558u; str error_id <- "E16558"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DlaLeafHot, DlaBranchRecord, DlaLeafCold,
               $state_dlatree_empty, $state_dlatree_ingesting, $state_dlatree_canonicalizing, $state_dlatree_phf_building, $state_dlatree_frozen_ready, $state_dlatree_mmap_readonly, $state_dlatree_corrupted,
               DlaRuleNotFound, DlaOutsideValidity, DlaCatalogCorruptError },
    $stmac:  { dla_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-linear-algebra.md`](./discrete-linear-algebra.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **MATRICES OVER FINITE FIELDS AND RINGS** | 0 | 256 | 256 |
| P01.C01 | Field and Ring Conventions | 0 | 16 | 16 |
| P01.C02 | Invertible Matrix Counts and Group Orders | 16 | 52 | 36 |
| P01.C03 | Counting Tables over Finite Fields | 52 | 256 | 204 |
| **P02** | **INTEGER MATRICES, NORMAL FORMS AND LATTICES** | 256 | 312 | 56 |
| P02.C01 | Unimodular Group and Elementary Operations | 256 | 267 | 11 |
| P02.C02 | Hermite Normal Form | 267 | 281 | 14 |
| P02.C03 | Smith Normal Form | 281 | 296 | 15 |
| P02.C04 | Modular Determinants and Rank | 296 | 312 | 16 |
| **P03** | **STRUCTURED MATRICES: EXACT DETERMINANTS AND INVERSES** | 312 | 431 | 119 |
| P03.C01 | Circulant Matrices | 312 | 327 | 15 |
| P03.C02 | Toeplitz and Hankel Matrices | 327 | 346 | 19 |
| P03.C03 | Vandermonde and Cauchy Matrices | 346 | 370 | 24 |
| P03.C04 | Pascal, Fibonacci and Combinatorial Matrices | 370 | 411 | 41 |
| P03.C05 | Krattenthaler-Type Determinant Evaluations | 411 | 431 | 20 |
| **P04** | **TOTALLY UNIMODULAR, STOCHASTIC, PERMUTATION AND GRAPH MATRICES** | 431 | 504 | 73 |
| P04.C01 | Totally Unimodular and Network Matrices | 431 | 447 | 16 |
| P04.C02 | Permutation and Doubly Stochastic Matrices | 447 | 474 | 27 |
| P04.C03 | Graph Matrices (Matrix-Level Facts) | 474 | 498 | 24 |
| P04.C04 | Permutation Group Matrices and Representations | 498 | 504 | 6 |
| **P05** | **TROPICAL, BOOLEAN AND SEMIRING MATRIX ALGEBRA** | 504 | 552 | 48 |
| P05.C01 | Semiring Matrix Basics | 504 | 518 | 14 |
| P05.C02 | Min-Plus and Max-Plus Algebra | 518 | 543 | 25 |
| P05.C03 | Counts and Examples for Boolean and Tropical Matrices | 543 | 552 | 9 |
| **P06** | **ELIMINATION, OPERATION COUNTS AND GF(2) LINEAR ALGEBRA** | 552 | 661 | 109 |
| P06.C01 | Elimination Operation Counts | 552 | 588 | 36 |
| P06.C02 | GF(2) Linear Algebra and Bit-Packed Methods | 588 | 616 | 28 |
| P06.C03 | Dense Bit and Word-Operation Estimates | 616 | 661 | 45 |
| **P07** | **MATRICES OVER RINGS, MODULES AND DISCRETE STRUCTURES** | 661 | 708 | 47 |
| P07.C01 | Matrices over Rings Z_m and Local Rings | 661 | 676 | 15 |
| P07.C02 | Modules, Fitting Ideals and Presentations | 676 | 694 | 18 |
| P07.C03 | Linear Recurrences, LFSR and Companion Matrix Algebra | 694 | 708 | 14 |
| **P08** | **COMPUTED REFERENCE TABLES** | 708 | 911 | 203 |
| P08.C01 | Computed Reference Tables | 708 | 911 | 203 |
| **P09** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE LINEAR ALGEBRA** | 911 | 1011 | 100 |
| P09.C01 | Diagnosis and Method Selection | 911 | 923 | 12 |
| P09.C02 | Modular, CRT and p-Adic Methods | 923 | 941 | 18 |
| P09.C03 | Black-Box, Krylov and Iterative Methods over Finite Fields | 941 | 955 | 14 |
| P09.C04 | Randomized Verification and Rank Estimation | 955 | 968 | 13 |
| P09.C05 | Fast Multiplication Cutoffs and Structured Fast Algorithms | 968 | 978 | 10 |
| P09.C06 | Floating-Point Surrogates and Verified Bounds | 978 | 989 | 11 |
| P09.C07 | Sparse Elimination Ordering, Fill and Tropical Fallbacks | 989 | 1003 | 14 |
| P09.C08 | Low-Rank, Sketching and Heuristic Approximations | 1003 | 1011 | 8 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-linear-algebra.md`, 1148 lines, SHA-256 `edfcfead20e155e0890242988d39ffc9c7a1ad939c39ec6410534ccdbeee9fe8` |
| Table rows parsed | 452 |
| Rule lines parsed | 559 |
| **Leaves emitted below** | **1011** |
| Source pipe-lines accounted for | 494 = 452 rows + 559 rule rows + 3 header rows + 3 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1011 of 1011 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — MATRICES OVER FINITE FIELDS AND RINGS  (leaves 0..255)


#### P01.C01 Field and Ring Conventions  (leaves 0..15, 16 leaves)

> Scope: Discrete linear algebra: matrices over finite fields, rings and semirings (counts of invertible, symmetric, alternating, rank-r, nilpotent and random matrices, Gaussian binomials, subspace counts), integer matrices and normal forms (unimodular groups, Hermite, Smith, Howell, lattice bases, Bareiss and determinants mod p), totally unimodular and network matrices, Birkhoff-von Neumann and permutation/doubly stochastic/magic matrices, structured matrices with exact determinants and inverses (circulant, Toeplitz, Hankel, Vandermonde, Cauchy, Hilbert, Pascal, Fibonacci, Hadamard, Walsh, Fourier over Z_n, Lehmer, min, gcd, Redheffer, Sylvester, Bezout, Jacobi, companion), Krattenthaler-type determinant evaluations, tropical (min-plus, max-plus) and Boolean matrix algebra, matrix rank over different fields, exact elimination operation counts and bit complexity, fast matrix multiplication exponents, GF(2) bit-packed linear algebra (M4RM, M4RI, Gray code tables), sparse and black-box finite-field solvers, plus a closing part of fallback and approximation methods (modular/CRT determinants, p-adic lifting, Wiedemann/Lanczos, Freivalds and randomized rank, verified bounds, sparse elimination ordering). Graph spectra at count level are in graph-theory, LLL basics in number-theory, Boolean functions in boolean-algebra, codes in coding-crypto; this catalog adds the matrix-level tables, normal forms and operation counts.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `ccbed532` | `Rule` | `Finite field existence` | `GF(q) exists iff q=p**m with p prime and m>=1, unique up to isomorphism; GF(q) subset GF(q**k) as subfield; matrices over GF(q) form the algebra M_n(GF(q)) of q**(n**2) elements` |
| 1 | `b50c45ab` | `Rule` | `Invertibility criterion over a commutative ring` | `A in M_n(R) is invertible iff det(A) is a unit of R (adjugate formula A**-1 = adj(A)/det(A)); over Z only det = +-1, over Z_m iff gcd(det A, m)=1` |
| 2 | `5efe36a8` | `Rule` | `Rank over a field` | `row rank = column rank = size of the largest nonvanishing minor; over a PID rank = number of nonzero invariant factors; rank over a finite field depends on the field (a 0-1 matrix may have different ranks over GF(2), GF(3), Q)` |
| 3 | `378b61a0` | `Rule` | `Rank over GF(p) versus Q` | `rank_GF(p)(A) <= rank_Q(A) for integer A, with strict inequality exactly for the primes p dividing every (rank_Q)-sized nonzero-minor gcd, i.e. dividing the last nonzero Smith invariant factor` |
| 4 | `0285792d` | `Rule` | `Frobenius endomorphism on matrices: entrywise A` | `A**p over GF(q), q=p**m gives (A+B)**(p) = A**(p)+B**(p) entrywise; A**(p) = A when all entries lie in GF(p) and the characteristic polynomial of A is fixed by the Frobenius twist` |
| 5 | `b0853d3d` | `Rule` | `Characteristic polynomial over GF(q)` | `chi_A(x) = det(xI-A) in GF(q)[x]; chi_A(0) = (-1)**n det A; the trace is -coefficient of x**(n-1)` |
| 6 | `1a188189` | `Rule` | `Cayley-Hamilton over any commutative ring` | `chi_A(A)=0; holds over GF(q) and Z identically` |
| 7 | `c09bdde6` | `Rule` | `Minimal polynomial` | `monic generator of the ideal {f : f(A)=0}; divides chi_A; has the same irreducible factors; A is diagonalizable over GF(q) iff the minimal polynomial is squarefree and splits over GF(q)` |
| 8 | `6c0f5c59` | `Rule` | `Rational canonical form` | `every A over a field is similar to a unique block diagonal of companion matrices of the invariant factors f_1 \| f_2 \| ... \| f_k; two matrices are similar iff they have the same invariant factors (Smith form of xI-A)` |
| 9 | `4008faad` | `Rule` | `Smith normal form of xI-A` | `diag(1,..,1,f_1,..,f_k) over GF(q)[x]; this gives similarity classification and the cyclic decomposition` |
| 10 | `46088751` | `Rule` | `Number of similarity classes of M_n(GF(q))` | `a polynomial in q of degree n; for n=1: q; n=2: q**2+q; n=3: q**3+q**2+q (matrices, not invertible only)` |
| 11 | `2944fd6c` | `Rule` | `Number of conjugacy classes of GL(2,q)` | `q**2-1; of GL(3,q): q**3-q; of GL(n,q) it is a polynomial in q with the generating function prod_(k>=1)(1-x**k)/(1-q x**k)` |
| 12 | `4ab77152` | `Rule` | `Frobenius theorem on nilpotent classes` | `nilpotent matrices of M_n(GF(q)) are classified by partitions of n (Jordan block sizes); there are p(n) such classes` |
| 13 | `aef4f037` | `Rule` | `Number of nilpotent matrices over GF(q) (Fine-Herstein)` | `q**(n**2-n) = q**(n(n-1)), checked by brute force for (n,q) in (2,2),(3,2),(2,3),(3,3)` |
| 14 | `8bfe2fba` | `Rule` | `Cyclic matrices` | `A is cyclic (minimal = characteristic polynomial) iff its centralizer is the polynomial ring GF(q)[A]; the number of cyclic matrices in M_n(GF(q)) tends to proportion 1 - q**-5 + ... for large n (Fulman: limit proportion (1-q**-5)/(1+q**-3))` |
| 15 | `1be5b403` | `Rule` | `Regular semisimple` | `n x n over GF(q) with distinct eigenvalues in the algebraic closure; their proportion in GL(n,q) tends to 1-1/q as n->inf` |


#### P01.C02 Invertible Matrix Counts and Group Orders  (leaves 16..51, 36 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 16 | `dd57105b` | `Rule` | `General linear group order` | `\|GL(n,q)\| = prod_(i=0..n-1)(q**n-q**i) = q**(n(n-1)/2) prod_(i=1..n)(q**i-1), counting ordered bases of GF(q)**n` |
| 17 | `e751eca8` | `Rule` | `Special linear group order` | `\|SL(n,q)\| = \|GL(n,q)\|/(q-1); projective: \|PGL(n,q)\| = \|SL(n,q)\| and \|PSL(n,q)\| = \|SL(n,q)\|/gcd(n,q-1)` |
| 18 | `f31ac829` | `Rule` | `Determinant homomorphism on GL: Determinant is a surjective homomorphism GL(n,q)` | `GF(q)* with kernel SL(n,q); each nonzero determinant value is taken by \|SL(n,q)\| matrices` |
| 19 | `8a2bcf6e` | `Rule` | `Probability that a random matrix is invertible` | `P_n(q) = prod_(i=1..n)(1-q**-i), decreasing in n to the limit prod_(i>=1)(1-q**-i) > 1-1/q-1/q**2; in particular P_n(q) > 1/4 for all q>=2 and all n (limit 0.2888 for q=2)` |
| 20 | `7dd3284e` | `Rule` | `Euler pentagonal limit` | `prod_(i>=1)(1-q**-i) = sum_(k in Z)(-1)**k q**(-k(3k-1)/2) = 1 - 1/q - 1/q**2 + 1/q**5 + 1/q**7 - 1/q**12 - ...` |
| 21 | `9a59409d` | `Rule` | `Number of singular matrices in M_n(GF(q))` | `q**(n**2) - \|GL(n,q)\|; for q=2, n=2: 10 of 16` |
| 22 | `393aa3be` | `Rule` | `Number of ordered k-tuples of linearly independent vectors in GF(q)**n` | `prod_(i=0..k-1)(q**n-q**i); k=n gives \|GL(n,q)\|` |
| 23 | `ad896fa9` | `Rule` | `Number of ordered bases of a k-dimensional subspace` | `\|GL(k,q)\|; hence number of k-subspaces = prod_(i=0..k-1)(q**n-q**i)/\|GL(k,q)\| = Gaussian binomial [n,k]_q` |
| 24 | `493827fb` | `Rule` | `Gaussian binomial` | `[n,k]_q = prod_(i=0..k-1)(q**(n-i)-1)/(q**(i+1)-1) = [n,n-k]_q, counting k-dimensional subspaces of GF(q)**n; polynomial in q of degree k(n-k) with nonnegative integer coefficients` |
| 25 | `58b062ba` | `Rule` | `q-Pascal recurrences` | `[n,k]_q = [n-1,k-1]_q + q**k [n-1,k]_q = q**(n-k) [n-1,k-1]_q + [n-1,k]_q, with [n,0]=[n,n]=1` |
| 26 | `e23d14e2` | `Rule` | `q-binomial theorem (Gauss)` | `prod_(i=0..n-1)(1+q**i t) = sum_(k=0..n) q**(k(k-1)/2) [n,k]_q t**k` |
| 27 | `df542a36` | `Rule` | `Cauchy binomial theorem consequence` | `number of subspaces of GF(q)**n is the Galois number G_n(q) = sum_k [n,k]_q with recurrence G_(n+1) = 2 G_n + (q**n-1) G_(n-1)` |
| 28 | `766811da` | `Rule` | `Subspace count as q->1: [n,k]_q` | `binomial(n,k) (the field with one element heuristic); degree of [n,k]_q in q is k(n-k)` |
| 29 | `c17b425c` | `Rule` | `Number of m x n matrices of rank r over GF(q)` | `[m,r]_q prod_(i=0..r-1)(q**n-q**i) = prod_(i=0..r-1)(q**m-q**i)(q**n-q**i)/(q**r-q**i)` |
| 30 | `1706862f` | `Rule` | `Rank distribution symmetry` | `Rank distribution is symmetric in (m,n); r=0 gives 1, r=min(m,n) gives the number of full-rank matrices; sum over r equals q**(mn)` |
| 31 | `8b2e9def` | `Rule` | `Full-rank probability of a random m x n matrix (m<=n) over GF(q)` | `prod_(i=0..m-1)(1-q**(i-n)) = prod_(i=n-m+1..n)(1-q**-i); with n-m=k extra columns it is at least prod_(i>k)(1-q**-i) > 1-q**-k/(q-1)` |
| 32 | `25923bda` | `Rule` | `Expected vectors to span` | `Expected number of uniformly random vectors needed to span GF(2)**n tends to n + sum_(i>=1) 1/(2**i-1) = n + 1.6066... (Erdos-Renyi constant); the tail of excess vectors decays like 2**-k` |
| 33 | `da656b8a` | `Rule` | `Distribution of corank of a large random square matrix over GF(q): P(corank r)` | `q**(-r**2) prod_(i>=1)(1-q**-i) / prod_(i=1..r)(1-q**-i)**2 as n->inf (checked numerically against exact counts at n=40, q=2; sums to 1)` |
| 34 | `1f85cfe5` | `Rule` | `Expected kernel size` | `Expected kernel size of a uniformly random n x n matrix over GF(q) is 1+(q**n-1)/q**n, tending to 2 for all q (average number of solutions of A x = 0)` |
| 35 | `6c0da9f7` | `Rule` | `Number of invertible symmetric matrices over GF(q)` | `q**(n(n+1)/2) prod_(i=1..ceil(n/2))(1-q**(1-2i)) valid for all q (even and odd); verified for (n,q) in {(2,2),(3,2),(4,2),(2,3),(3,3)}` |
| 36 | `8f3ebebc` | `Rule` | `Number of symmetric matrices of rank r (MacWilliams 1969)` | `given by a product formula depending on parity of r; for r=n it is the invertible count above` |
| 37 | `acd4ee5e` | `Rule` | `Number of nonsingular alternating (skew-symmetric with zero diagonal) matrices of even size 2m over GF(q)` | `q**(m(m-1)) prod_(i=1..m)(q**(2i-1)-1); odd sizes are always singular; for q=2, 2m=4 gives 28` |
| 38 | `0c156fda` | `Rule` | `Number of alternating matrices` | `q**(n(n-1)/2); a nonsingular alternating form is a symplectic form with Pfaffian Pf(A)**2 = det(A)` |
| 39 | `b5b11fb2` | `Rule` | `Pfaffian` | `Pf(A)**2 = det(A) for skew-symmetric A over a commutative ring; Pf is a polynomial with (2m-1)!! monomials, each a perfect matching of K_(2m)` |
| 40 | `5b490b56` | `Rule` | `Number of invertible symmetric matrices counted by quadratic forms` | `nondegenerate symmetric bilinear forms on GF(q)**n split into two similarity classes (q odd, by discriminant) of sizes \|GL(n,q)\|/\|O_+\| and \|GL(n,q)\|/\|O_-\|` |
| 41 | `27957a5f` | `Rule` | `Number of Hermitian n x n matrices over GF(q**2)` | `q**(n**2); unitary group order \|U(n,q)\| = q**(n(n-1)/2) prod_(i=1..n)(q**i-(-1)**i)` |
| 42 | `85db5629` | `Rule` | `Number of orthogonal-group elements` | `\|O(2m+1,q)\| = 2 q**(m**2) prod_(i=1..m)(q**(2i)-1) for odd q; \|Sp(2m,q)\| = q**(m**2) prod_(i=1..m)(q**(2i)-1)` |
| 43 | `f4889a12` | `Rule` | `Number of unitriangular matrices (Sylow p-subgroup of GL(n,p))` | `p**(n(n-1)/2); upper triangular invertible: (q-1)**n q**(n(n-1)/2); Borel subgroup index in GL(n,q) equals the Poincare-polynomial value [n]_q! (q-factorial)` |
| 44 | `3c1855b0` | `Rule` | `Bruhat decomposition` | `GL(n,q) = disjoint union over permutations w in S_n of B w B, with \|B w B\| = \|B\| q**(inv(w)); hence sum_(w in S_n) q**inv(w) = [n]_q!` |
| 45 | `ad98d722` | `Rule` | `q-factorial` | `[n]_q! = prod_(i=1..n)(1+q+...+q**(i-1)); the number of complete flags in GF(q)**n equals [n]_q!` |
| 46 | `d72ac838` | `Rule` | `Number of complete flags of GF(2)**n` | `1, 3, 21, 315, 9765 for n=1..5 (equals [n]_2! = prod (2**i-1))` |
| 47 | `91bd1b74` | `Rule` | `Number of idempotent n x n matrices of rank r over GF(q)` | `\|GL(n,q)\|/(\|GL(r,q)\|\|GL(n-r,q)\|) = Gaussian-type orbit count; they correspond to ordered pairs (image, kernel) of complementary subspaces` |
| 48 | `3d056e40` | `Rule` | `Number of n x n matrices over GF(q) with A**2 = 0` | `sum over r<=n/2 of the number of rank-r matrices with image inside kernel; for n=2 it equals q**2` |
| 49 | `cb84a181` | `Rule` | `Primitive (Singer) cycle` | `GL(n,q) contains a cyclic subgroup of order q**n-1 (multiplicative group of GF(q**n) acting on itself); its generator is the companion matrix of a primitive polynomial of degree n` |
| 50 | `20e8eab6` | `Rule` | `Maximal element order in GL(n,q)` | `at least q**n-1; the number of primitive polynomials of degree n over GF(q) is phi(q**n-1)/n` |
| 51 | `2a787d30` | `Rule` | `Number of irreducible monic polynomials of degree n over GF(q)` | `(1/n) sum_(d\|n) mu(d) q**(n/d) (necklace/Gauss formula); equals the number of conjugacy classes of Singer-type regular elements` |


#### P01.C03 Counting Tables over Finite Fields  (leaves 52..255, 204 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Order of GL(n,q) by (n,q)** | |
| 52 | `af918f2c` | `Row` | `GL(1,2) = prod_(i=0..0)(2**1-2**i)` | `1` |
| 53 | `a58399d3` | `Row` | `GL(2,2) = prod_(i=0..1)(2**2-2**i)` | `6` |
| 54 | `fd05f402` | `Row` | `GL(3,2) = prod_(i=0..2)(2**3-2**i)` | `168` |
| 55 | `56170161` | `Row` | `GL(4,2) = prod_(i=0..3)(2**4-2**i)` | `20160` |
| 56 | `7418ba70` | `Row` | `GL(5,2) = prod_(i=0..4)(2**5-2**i)` | `9999360` |
| 57 | `bce5d16f` | `Row` | `GL(6,2) = prod_(i=0..5)(2**6-2**i)` | `20158709760` |
| 58 | `7acb1971` | `Row` | `GL(1,3) = prod_(i=0..0)(3**1-3**i)` | `2` |
| 59 | `546ed5fe` | `Row` | `GL(2,3) = prod_(i=0..1)(3**2-3**i)` | `48` |
| 60 | `b1f43743` | `Row` | `GL(3,3) = prod_(i=0..2)(3**3-3**i)` | `11232` |
| 61 | `3eca5398` | `Row` | `GL(4,3) = prod_(i=0..3)(3**4-3**i)` | `24261120` |
| 62 | `83cb42d5` | `Row` | `GL(5,3) = prod_(i=0..4)(3**5-3**i)` | `475566474240` |
| 63 | `9c13a512` | `Row` | `GL(6,3) = prod_(i=0..5)(3**6-3**i)` | `84129611558952960` |
| 64 | `f2508b02` | `Row` | `GL(1,4) = prod_(i=0..0)(4**1-4**i)` | `3` |
| 65 | `4c9b8311` | `Row` | `GL(2,4) = prod_(i=0..1)(4**2-4**i)` | `180` |
| 66 | `190ab14c` | `Row` | `GL(3,4) = prod_(i=0..2)(4**3-4**i)` | `181440` |
| 67 | `806a5003` | `Row` | `GL(4,4) = prod_(i=0..3)(4**4-4**i)` | `2961100800` |
| 68 | `f4ca5cce` | `Row` | `GL(5,4) = prod_(i=0..4)(4**5-4**i)` | `775476766310400` |
| 69 | `a13739d5` | `Row` | `GL(6,4) = prod_(i=0..5)(4**6-4**i)` | `3251791214634074112000` |
| 70 | `e2ebc997` | `Row` | `GL(1,5) = prod_(i=0..0)(5**1-5**i)` | `4` |
| 71 | `dca123a4` | `Row` | `GL(2,5) = prod_(i=0..1)(5**2-5**i)` | `480` |
| 72 | `0a9b4375` | `Row` | `GL(3,5) = prod_(i=0..2)(5**3-5**i)` | `1488000` |
| 73 | `dbf567a2` | `Row` | `GL(4,5) = prod_(i=0..3)(5**4-5**i)` | `116064000000` |
| 74 | `15c2ad4b` | `Row` | `GL(5,5) = prod_(i=0..4)(5**5-5**i)` | `226614960000000000` |
| 75 | `c5b13be8` | `Row` | `GL(6,5) = prod_(i=0..5)(5**6-5**i)` | `11064475422000000000000000` |
| 76 | `c4109d9d` | `Row` | `GL(1,7) = prod_(i=0..0)(7**1-7**i)` | `6` |
| 77 | `b8fef41a` | `Row` | `GL(2,7) = prod_(i=0..1)(7**2-7**i)` | `2016` |
| 78 | `634aef97` | `Row` | `GL(3,7) = prod_(i=0..2)(7**3-7**i)` | `33784128` |
| 79 | `01bc272c` | `Row` | `GL(4,7) = prod_(i=0..3)(7**4-7**i)` | `27811094169600` |
| 80 | `750fb9e9` | `Row` | `GL(5,7) = prod_(i=0..4)(7**5-7**i)` | `1122211189922928537600` |
| 81 | `8e47e706` | `Row` | `GL(6,7) = prod_(i=0..5)(7**6-7**i)` | `2218959336124989671614429593600` |
| | | | **Order of SL(n,q) = GL/(q-1)** | |
| 82 | `2bab6e5d` | `Row` | `SL(2,2)` | `6` |
| 83 | `b4231748` | `Row` | `SL(3,2)` | `168` |
| 84 | `dc4ef567` | `Row` | `SL(4,2)` | `20160` |
| 85 | `f949dbda` | `Row` | `SL(5,2)` | `9999360` |
| 86 | `3fadcc70` | `Row` | `SL(2,3)` | `24` |
| 87 | `c020eb95` | `Row` | `SL(3,3)` | `5616` |
| 88 | `4051d16a` | `Row` | `SL(4,3)` | `12130560` |
| 89 | `d5476497` | `Row` | `SL(5,3)` | `237783237120` |
| 90 | `cbb32602` | `Row` | `SL(2,5)` | `120` |
| 91 | `1c25f997` | `Row` | `SL(3,5)` | `372000` |
| 92 | `b44c77d8` | `Row` | `SL(4,5)` | `29016000000` |
| 93 | `79425695` | `Row` | `SL(5,5)` | `56653740000000000` |
| | | | **Invertible symmetric n x n matrices** | |
| 94 | `6bc22e74` | `Row` | `Symmetric invertible over GF(2), n=1` | `1` |
| 95 | `6ec2332d` | `Row` | `Symmetric invertible over GF(2), n=2` | `4` |
| 96 | `6dc2319a` | `Row` | `Symmetric invertible over GF(2), n=3` | `28` |
| 97 | `68c229bb` | `Row` | `Symmetric invertible over GF(2), n=4` | `448` |
| 98 | `67c22828` | `Row` | `Symmetric invertible over GF(2), n=5` | `13888` |
| 99 | `6ac22ce1` | `Row` | `Symmetric invertible over GF(2), n=6` | `888832` |
| 100 | `bf15f139` | `Row` | `Symmetric invertible over GF(3), n=1` | `2` |
| 101 | `bc15ec80` | `Row` | `Symmetric invertible over GF(3), n=2` | `18` |
| 102 | `bd15ee13` | `Row` | `Symmetric invertible over GF(3), n=3` | `468` |
| 103 | `c215f5f2` | `Row` | `Symmetric invertible over GF(3), n=4` | `37908` |
| 104 | `c315f785` | `Row` | `Symmetric invertible over GF(3), n=5` | `9173736` |
| 105 | `c015f2cc` | `Row` | `Symmetric invertible over GF(3), n=6` | `6687653544` |
| 106 | `8b7b4def` | `Row` | `Symmetric invertible over GF(5), n=1` | `4` |
| 107 | `8c7b4f82` | `Row` | `Symmetric invertible over GF(5), n=2` | `100` |
| 108 | `8d7b5115` | `Row` | `Symmetric invertible over GF(5), n=3` | `12400` |
| 109 | `867b4610` | `Row` | `Symmetric invertible over GF(5), n=4` | `7750000` |
| 110 | `877b47a3` | `Row` | `Symmetric invertible over GF(5), n=5` | `24211000000` |
| 111 | `887b4936` | `Row` | `Symmetric invertible over GF(5), n=6` | `378296875000000` |
| | | | **Nonsingular alternating 2m x 2m matrices (nonzero Pfaffian)** | |
| 112 | `78640c0f` | `Row` | `Alternating invertible over GF(2), n=2` | `1` |
| 113 | `766408e9` | `Row` | `Alternating invertible over GF(2), n=4` | `28` |
| 114 | `746405c3` | `Row` | `Alternating invertible over GF(2), n=6` | `13888` |
| 115 | `a431191a` | `Row` | `Alternating invertible over GF(3), n=2` | `2` |
| 116 | `9e310fa8` | `Row` | `Alternating invertible over GF(3), n=4` | `468` |
| 117 | `a03112ce` | `Row` | `Alternating invertible over GF(3), n=6` | `9173736` |
| 118 | `4363cb38` | `Row` | `Alternating invertible over GF(5), n=2` | `4` |
| 119 | `4963d4aa` | `Row` | `Alternating invertible over GF(5), n=4` | `12400` |
| 120 | `4763d184` | `Row` | `Alternating invertible over GF(5), n=6` | `24211000000` |
| | | | **Rank distribution of square matrices** | |
| 121 | `194691d7` | `Row` | `Rank 0 among 3 x 3 matrices over GF(2)` | `1` |
| 122 | `ecf34e26` | `Row` | `Rank 1 among 3 x 3 matrices over GF(2)` | `49` |
| 123 | `145ed98d` | `Row` | `Rank 2 among 3 x 3 matrices over GF(2)` | `294` |
| 124 | `4d9b04ec` | `Row` | `Rank 3 among 3 x 3 matrices over GF(2)` | `168` |
| 125 | `dad253ff` | `Row` | `Rank 0 among 4 x 4 matrices over GF(2)` | `1` |
| 126 | `7786290e` | `Row` | `Rank 1 among 4 x 4 matrices over GF(2)` | `225` |
| 127 | `64992295` | `Row` | `Rank 2 among 4 x 4 matrices over GF(2)` | `7350` |
| 128 | `6e1ebfc4` | `Row` | `Rank 3 among 4 x 4 matrices over GF(2)` | `37800` |
| 129 | `b0e4decb` | `Row` | `Rank 4 among 4 x 4 matrices over GF(2)` | `20160` |
| 130 | `f82578c7` | `Row` | `Rank 0 among 5 x 5 matrices over GF(2)` | `1` |
| 131 | `e1fc9cf6` | `Row` | `Rank 1 among 5 x 5 matrices over GF(2)` | `961` |
| 132 | `7df0be9d` | `Row` | `Rank 2 among 5 x 5 matrices over GF(2)` | `144150` |
| 133 | `e9ace09c` | `Row` | `Rank 3 among 5 x 5 matrices over GF(2)` | `4036200` |
| 134 | `3b9be823` | `Row` | `Rank 4 among 5 x 5 matrices over GF(2)` | `19373760` |
| 135 | `a445aaf2` | `Row` | `Rank 5 among 5 x 5 matrices over GF(2)` | `9999360` |
| 136 | `3d49091a` | `Row` | `Rank 0 among 3 x 3 matrices over GF(3)` | `1` |
| 137 | `08f13ba3` | `Row` | `Rank 1 among 3 x 3 matrices over GF(3)` | `338` |
| 138 | `68619c60` | `Row` | `Rank 2 among 3 x 3 matrices over GF(3)` | `8112` |
| 139 | `e99828e9` | `Row` | `Rank 3 among 3 x 3 matrices over GF(3)` | `11232` |
| 140 | `fed4cb42` | `Row` | `Rank 0 among 4 x 4 matrices over GF(3)` | `1` |
| 141 | `5383b1cb` | `Row` | `Rank 1 among 4 x 4 matrices over GF(3)` | `3200` |
| 142 | `589b4e48` | `Row` | `Rank 2 among 4 x 4 matrices over GF(3)` | `811200` |
| 143 | `0a1be3c1` | `Row` | `Rank 3 among 4 x 4 matrices over GF(3)` | `17971200` |
| 144 | `d4e7560e` | `Row` | `Rank 4 among 4 x 4 matrices over GF(3)` | `24261120` |
| | | | **Rank distribution of rectangular matrices** | |
| 145 | `14acabfa` | `Row` | `Rank 0 among 2 x 3 matrices over GF(2)` | `1` |
| 146 | `0349cab3` | `Row` | `Rank 1 among 2 x 3 matrices over GF(2)` | `21` |
| 147 | `785f3a80` | `Row` | `Rank 2 among 2 x 3 matrices over GF(2)` | `42` |
| 148 | `e72fe680` | `Row` | `Rank 0 among 3 x 4 matrices over GF(2)` | `1` |
| 149 | `8ce19731` | `Row` | `Rank 1 among 3 x 4 matrices over GF(2)` | `105` |
| 150 | `e5885b4a` | `Row` | `Rank 2 among 3 x 4 matrices over GF(2)` | `1470` |
| 151 | `3425326b` | `Row` | `Rank 3 among 3 x 4 matrices over GF(2)` | `2520` |
| 152 | `45822690` | `Row` | `Rank 0 among 2 x 4 matrices over GF(3)` | `1` |
| 153 | `ebffb451` | `Row` | `Rank 1 among 2 x 4 matrices over GF(3)` | `320` |
| 154 | `ce785d1a` | `Row` | `Rank 2 among 2 x 4 matrices over GF(3)` | `6240` |
| | | | **Number of subspaces of F_q**n (Galois numbers)** | |
| 155 | `ed9796b6` | `Row` | `Total subspaces of GF(2)**1` | `2` |
| 156 | `ec979523` | `Row` | `Total subspaces of GF(2)**2` | `5` |
| 157 | `eb979390` | `Row` | `Total subspaces of GF(2)**3` | `16` |
| 158 | `f2979e95` | `Row` | `Total subspaces of GF(2)**4` | `67` |
| 159 | `f1979d02` | `Row` | `Total subspaces of GF(2)**5` | `374` |
| 160 | `f0979b6f` | `Row` | `Total subspaces of GF(2)**6` | `2825` |
| 161 | `ef9799dc` | `Row` | `Total subspaces of GF(2)**7` | `29212` |
| 162 | `f697a4e1` | `Row` | `Total subspaces of GF(2)**8` | `417199` |
| 163 | `2e175c91` | `Row` | `Total subspaces of GF(3)**1` | `2` |
| 164 | `2b1757d8` | `Row` | `Total subspaces of GF(3)**2` | `6` |
| 165 | `2c17596b` | `Row` | `Total subspaces of GF(3)**3` | `28` |
| 166 | `3117614a` | `Row` | `Total subspaces of GF(3)**4` | `212` |
| 167 | `321762dd` | `Row` | `Total subspaces of GF(3)**5` | `2664` |
| 168 | `2f175e24` | `Row` | `Total subspaces of GF(3)**6` | `56632` |
| 169 | `30175fb7` | `Row` | `Total subspaces of GF(3)**7` | `2052656` |
| 170 | `25174e66` | `Row` | `Total subspaces of GF(3)**8` | `127902864` |
| | | | **Gaussian binomials [n,k]_q (k-subspaces of GF(q)**n)** | |
| 171 | `d768a46d` | `Row` | `[2,k]_2, k=0..2` | `1, 3, 1` |
| 172 | `f78b3359` | `Row` | `[3,k]_2, k=0..3` | `1, 7, 7, 1` |
| 173 | `4e55c11d` | `Row` | `[4,k]_2, k=0..4` | `1, 15, 35, 15, 1` |
| 174 | `af9d5d31` | `Row` | `[5,k]_2, k=0..5` | `1, 31, 155, 155, 31, 1` |
| 175 | `cec89dfd` | `Row` | `[6,k]_2, k=0..6` | `1, 63, 651, 1395, 651, 63, 1` |
| 176 | `a558be88` | `Row` | `[2,k]_3, k=0..2` | `1, 4, 1` |
| 177 | `4b5ca250` | `Row` | `[3,k]_3, k=0..3` | `1, 13, 13, 1` |
| 178 | `6cf048b4` | `Row` | `[4,k]_3, k=0..4` | `1, 40, 130, 40, 1` |
| 179 | `58234f7c` | `Row` | `[5,k]_3, k=0..5` | `1, 121, 1210, 1210, 121, 1` |
| 180 | `8dee9560` | `Row` | `[6,k]_3, k=0..6` | `1, 364, 11011, 33880, 11011, 364, 1` |
| | | | **Random-matrix constants prod_(i>=1)(1-q**-i)** | |
| 181 | `0b331cc6` | `Row` | `Limit probability that a random n x n matrix over GF(2) is invertible (n->inf)` | `0.2887880951` |
| 182 | `f3ae4ea3` | `Row` | `Limit probability that a random n x n matrix over GF(3) is invertible (n->inf)` | `0.5601260779` |
| 183 | `3f8196d4` | `Row` | `Limit probability that a random n x n matrix over GF(4) is invertible (n->inf)` | `0.6885375371` |
| 184 | `e8b82839` | `Row` | `Limit probability that a random n x n matrix over GF(5) is invertible (n->inf)` | `0.7603327959` |
| 185 | `6e17910f` | `Row` | `Limit probability that a random n x n matrix over GF(7) is invertible (n->inf)` | `0.8367954071` |
| 186 | `35cf2440` | `Row` | `Limit probability that a random n x n matrix over GF(8) is invertible (n->inf)` | `0.8594059944` |
| 187 | `98855735` | `Row` | `Limit probability that a random n x n matrix over GF(9) is invertible (n->inf)` | `0.8765603540` |
| 188 | `c78faa29` | `Row` | `Limit probability that a random n x n matrix over GF(16) is invertible (n->inf)` | `0.9335947074` |
| | | | **Finite-n invertibility probability prod_(i=1..n)(1-q**-i) over GF(2)** | |
| 189 | `9d8d45dc` | `Row` | `P(random 1 x 1 matrix over GF(2) invertible)` | `0.5000000000` |
| 190 | `b8735214` | `Row` | `P(random 2 x 2 matrix over GF(2) invertible)` | `0.3750000000` |
| 191 | `3bc0cd7c` | `Row` | `P(random 3 x 3 matrix over GF(2) invertible)` | `0.3281250000` |
| 192 | `44b27684` | `Row` | `P(random 4 x 4 matrix over GF(2) invertible)` | `0.3076171875` |
| 193 | `1c6957ec` | `Row` | `P(random 5 x 5 matrix over GF(2) invertible)` | `0.2980041504` |
| 194 | `6cd66384` | `Row` | `P(random 8 x 8 matrix over GF(2) invertible)` | `0.2899191179` |
| 195 | `62449536` | `Row` | `P(random 16 x 16 matrix over GF(2) invertible)` | `0.2887925017` |
| 196 | `799e370e` | `Row` | `P(random 32 x 32 matrix over GF(2) invertible)` | `0.2887880952` |
| 197 | `12d57c70` | `Row` | `P(random 64 x 64 matrix over GF(2) invertible)` | `0.2887880951` |
| | | | **Hilbert matrix H_n=(1/(i+j-1)) exact determinants** | |
| 198 | `207801c6` | `Row` | `det H_1` | `1/1` |
| 199 | `1f780033` | `Row` | `det H_2` | `1/12` |
| 200 | `1e77fea0` | `Row` | `det H_3` | `1/2160` |
| 201 | `257809a5` | `Row` | `det H_4` | `1/6048000` |
| 202 | `24780812` | `Row` | `det H_5` | `1/266716800000` |
| 203 | `2378067f` | `Row` | `det H_6` | `1/186313420339200000` |
| 204 | `227804ec` | `Row` | `det H_7` | `1/2067909047925770649600000` |
| 205 | `29780ff1` | `Row` | `det H_8` | `1/365356847125734485878112256000000` |
| 206 | `28780e5e` | `Row` | `det H_9` | `1/1028781784378569697887052962909388800000000` |
| 207 | `12eb1642` | `Row` | `det H_10` | `1/46206893947914691316295628839036278726983680000000000` |
| | | | **Hilbert matrix 2-norm condition numbers (power iteration, 3 digits)** | |
| 208 | `b141de5f` | `Row` | `kappa_2(H_2)` | `1.928e+01` |
| 209 | `d54455a2` | `Row` | `kappa_2(H_3)` | `5.241e+02` |
| 210 | `b53d677d` | `Row` | `kappa_2(H_4)` | `1.551e+04` |
| 211 | `c93fc590` | `Row` | `kappa_2(H_5)` | `4.766e+05` |
| 212 | `29380deb` | `Row` | `kappa_2(H_6)` | `1.495e+07` |
| 213 | `4d3a852e` | `Row` | `kappa_2(H_7)` | `4.754e+08` |
| 214 | `2d5aa679` | `Row` | `kappa_2(H_8)` | `1.526e+10` |
| 215 | `515d1dbc` | `Row` | `kappa_2(H_9)` | `4.932e+11` |
| 216 | `a79e4d12` | `Row` | `kappa_2(H_10)` | `1.603e+13` |
| | | | **Vandermonde at nodes 1..n: det = prod_(k=1..n-1) k!** | |
| 217 | `48f1f3e0` | `Row` | `det V(1,2,..,2)` | `1` |
| 218 | `f4ef310d` | `Row` | `det V(1,2,..,3)` | `2` |
| 219 | `54f683f2` | `Row` | `det V(1,2,..,4)` | `12` |
| 220 | `70f4716f` | `Row` | `det V(1,2,..,5)` | `288` |
| 221 | `f0fbf6b4` | `Row` | `det V(1,2,..,6)` | `34560` |
| 222 | `ccf97f71` | `Row` | `det V(1,2,..,7)` | `24883200` |
| 223 | `ed006d96` | `Row` | `det V(1,2,..,8)` | `125411328000` |
| 224 | `c8fdf653` | `Row` | `det V(1,2,..,9)` | `5056584744960000` |
| | | | **Hadamard maximal determinant of +-1 matrices** | |
| 225 | `f3175735` | `Row` | `max det of n x n +-1 matrix, n=1` | `1` |
| 226 | `f017527c` | `Row` | `max det of n x n +-1 matrix, n=2` | `2` |
| 227 | `f117540f` | `Row` | `max det of n x n +-1 matrix, n=3` | `4` |
| 228 | `ee174f56` | `Row` | `max det of n x n +-1 matrix, n=4` | `16` |
| 229 | `ef1750e9` | `Row` | `max det of n x n +-1 matrix, n=5` | `48` |
| 230 | `ec174c30` | `Row` | `max det of n x n +-1 matrix, n=6` | `160` |
| 231 | `ed174dc3` | `Row` | `max det of n x n +-1 matrix, n=7` | `576` |
| 232 | `fa17623a` | `Row` | `max det of n x n +-1 matrix, n=8` | `4096` |
| 233 | `fb1763cd` | `Row` | `max det of n x n +-1 matrix, n=9` | `14336` |
| 234 | `b2bdfcdf` | `Row` | `max det of n x n +-1 matrix, n=10` | `73728` |
| 235 | `b1bdfb4c` | `Row` | `max det of n x n +-1 matrix, n=11` | `327680` |
| 236 | `b4be0005` | `Row` | `max det of n x n +-1 matrix, n=12` | `2985984` |
| | | | **Counts of 0-1 matrices by determinant** | |
| 237 | `c495ebf8` | `Row` | `Nonsingular (over Q) 0-1 n x n matrices, n=2` | `6 of 16` |
| 238 | `c595ed8b` | `Row` | `Nonsingular (over Q) 0-1 n x n matrices, n=3` | `174 of 512` |
| 239 | `ca95f56a` | `Row` | `Nonsingular (over Q) 0-1 n x n matrices, n=4` | `22560 of 65536` |
| | | | **Strassen recursion: multiplications for n=2**k (no cutoff)** | |
| 240 | `b298482e` | `Row` | `n=2**1=2` | `7**1=7 multiplications vs 8 classical, ratio 0.8750` |
| 241 | `e3c17fb5` | `Row` | `n=2**2=4` | `7**2=49 multiplications vs 64 classical, ratio 0.7656` |
| 242 | `5a545c1a` | `Row` | `n=2**3=8` | `7**3=343 multiplications vs 512 classical, ratio 0.6699` |
| 243 | `ab944692` | `Row` | `n=2**4=16` | `7**4=2401 multiplications vs 4096 classical, ratio 0.5862` |
| 244 | `1df0cc4d` | `Row` | `n=2**5=32` | `7**5=16807 multiplications vs 32768 classical, ratio 0.5129` |
| 245 | `dc119bf5` | `Row` | `n=2**6=64` | `7**6=117649 multiplications vs 262144 classical, ratio 0.4488` |
| 246 | `60bb62e3` | `Row` | `n=2**7=128` | `7**7=823543 multiplications vs 2097152 classical, ratio 0.3927` |
| 247 | `d9631f72` | `Row` | `n=2**8=256` | `7**8=5764801 multiplications vs 16777216 classical, ratio 0.3436` |
| 248 | `294e9af8` | `Row` | `n=2**9=512` | `7**9=40353607 multiplications vs 134217728 classical, ratio 0.3007` |
| 249 | `69f04049` | `Row` | `n=2**10=1024` | `7**10=282475249 multiplications vs 1073741824 classical, ratio 0.2631` |
| | | | **Doubly stochastic polytope B_n** | |
| 250 | `9ba41414` | `Row` | `B_2` | `dimension 1, 2 vertices, 4 facets (n>=3)` |
| 251 | `9ca415a7` | `Row` | `B_3` | `dimension 4, 6 vertices, 9 facets (n>=3)` |
| 252 | `99a410ee` | `Row` | `B_4` | `dimension 9, 24 vertices, 16 facets (n>=3)` |
| 253 | `9aa41281` | `Row` | `B_5` | `dimension 16, 120 vertices, 25 facets (n>=3)` |
| 254 | `97a40dc8` | `Row` | `B_6` | `dimension 25, 720 vertices, 36 facets (n>=3)` |
| 255 | `98a40f5b` | `Row` | `B_7` | `dimension 36, 5040 vertices, 49 facets (n>=3)` |


### Part P02 — INTEGER MATRICES, NORMAL FORMS AND LATTICES  (leaves 256..311)


#### P02.C01 Unimodular Group and Elementary Operations  (leaves 256..266, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 256 | `ccc6ca94` | `Rule` | `Unimodular matrix` | `A in M_n(Z) with det A = +-1; the set is the group GL(n,Z), whose inverse is again integral; SL(n,Z) is the index-2 subgroup with det 1` |
| 257 | `515666bb` | `Rule` | `Generators of SL(n,Z) (n>=3)` | `the elementary matrices E_ij(1) = I + e_i e_j**T (i != j); SL(2,Z) is generated by S=[[0,-1],[1,0]] and T=[[1,1],[0,1]] with S**2=(ST)**3=-I` |
| 258 | `0bd60d1b` | `Rule` | `GL(n,Z) generators` | `elementary matrices plus diag(-1,1,..,1); it acts on Z**n as the automorphism group of the lattice, and rows of a unimodular matrix are a basis of Z**n` |
| 259 | `10ebc273` | `Rule` | `Elementary integer row operations` | `swap two rows; negate a row; add an integer multiple of one row to another; each is left multiplication by a unimodular matrix and preserves the row lattice` |
| 260 | `02921dbc` | `Rule` | `Integer Gaussian elimination via the extended Euclidean algorithm` | `a 2 x 2 unimodular transform [[s,t],[-b/g,a/g]] with s a + t b = g = gcd(a,b) zeroes one entry using one Euclid step (O(log max(a,b)) bit operations)` |
| 261 | `40e7fdf7` | `Rule` | `Unimodular equivalence` | `A ~ B iff B = U A V with U,V unimodular; row equivalence uses only U; the invariants are the Smith normal form and (for row equivalence) the Hermite normal form` |
| 262 | `28ae2119` | `Rule` | `Index of a full-rank sublattice` | `[Z**n : L(B)] = \|det B\| for B in M_n(Z) nonsingular rows spanning L; the number of lattice points of L in a fundamental parallelepiped is \|det B\|` |
| 263 | `35c0c990` | `Rule` | `Abelian group presentation` | `Z**n / (row lattice of A) is isomorphic to Z_(d1) + ... + Z_(dr) + Z**(n-r), with d_i the nontrivial invariant factors of A` |
| 264 | `6bc4f295` | `Rule` | `Number of sublattices of Z**n of index m` | `sum over Hermite normal forms; for n=2 it equals sigma(m) (sum of divisors); for general n it is multiplicative in m and equals prod over prime powers of Gaussian-binomial-type sums` |
| 265 | `d7786512` | `Rule` | `Number of index-p sublattices of Z**n` | `(p**n-1)/(p-1) (hyperplanes of GF(p)**n)` |
| 266 | `5ff3fb28` | `Rule` | `Number of Hermite normal forms (row style) of n x n nonsingular matrices with determinant m` | `equals the number of sublattices of index m, e.g. n=2: sigma(m)` |


#### P02.C02 Hermite Normal Form  (leaves 267..280, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 267 | `5edccbc0` | `Rule` | `Hermite normal form (row style)` | `for A in Z**(m x n) of rank r there is a unique unimodular U such that H=UA is in row echelon form with positive pivots and entries above each pivot reduced to 0<=h<pivot; H generates the same row lattice as A` |
| 268 | `c1399bbc` | `Rule` | `Uniqueness of HNF` | `the HNF of a lattice is unique, so two integer matrices have the same row lattice iff they have the same HNF; used as a lattice-equality test and for canonical forms of integer subgroups` |
| 269 | `09d7494e` | `Rule` | `Column-style Hermite normal form` | `lower triangular H = A U with U unimodular; the transpose convention (Cohen uses columns, Schrijver rows) differs, so state the convention before comparing outputs` |
| 270 | `22ff155f` | `Rule` | `HNF entry bound` | `for a nonsingular n x n integer matrix, all entries of the HNF are bounded by det A in absolute value, and the product of the pivots equals \|det A\|` |
| 271 | `16b80a34` | `Rule` | `Entry explosion of naive HNF` | `intermediate numbers can grow exponentially in the number of elimination steps; modular HNF (Domich-Kannan-Trotter) works modulo the determinant d (or a multiple) keeping all entries below d` |
| 272 | `34ac3d68` | `Rule` | `Kannan-Bachem polynomial-time HNF (1979)` | `choose pivots by processing leading principal minors; bit complexity polynomial in n and log of entries, avoiding exponential growth` |
| 273 | `1da509e2` | `Rule` | `Storjohann-Labahn HNF` | `O~(n**omega * log\|\|A\|\|) bit operations (omega the matrix multiplication exponent) for nonsingular n x n inputs; practical codes use modular HNF with determinant modulus` |
| 274 | `93903f16` | `Rule` | `Howell form` | `the canonical echelon form over Z_m (principal ideal rings) that generalizes the reduced echelon form to non-fields; row span of a Howell form is preserved including the annihilator part` |
| 275 | `b00b701c` | `Rule` | `Lattice basis from a generating set` | `the HNF of the stacked generators gives a basis of the integer span; the number of nonzero rows equals the rank` |
| 276 | `39d77124` | `Rule` | `Integer row-lattice membership` | `v in the row lattice of A iff v = x A is solvable in integers; decide by reducing v with the HNF of A in O(n**2) operations per vector after HNF` |
| 277 | `c59fb3c7` | `Rule` | `Solving A x = b over Z` | `solvable iff the Smith invariants d_i divide the transformed right-hand side entries (U b)_i for i<=r and the rest are zero; the solution set is x_0 + kernel lattice of rank n-r` |
| 278 | `f88ce677` | `Rule` | `Kernel lattice of an integer matrix` | `the integer null space is a lattice of rank n-r obtained from the unimodular transform of the column HNF/Smith form; saturated (primitive) automatically` |
| 279 | `c0dd06cf` | `Rule` | `Saturation of a lattice` | `L_sat = (L tensor Q) intersect Z**n; index [L_sat : L] equals the product of the nonunit invariant factors (the torsion of the quotient)` |
| 280 | `17a6d5e8` | `Rule` | `Primitive vector criterion` | `v in Z**n is part of a basis of Z**n iff gcd of its entries is 1; the number of primitive vectors in [1,N]**n is asymptotically N**n / zeta(n)` |


#### P02.C03 Smith Normal Form  (leaves 281..295, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 281 | `de077b41` | `Rule` | `Smith normal form` | `every A in Z**(m x n) equals U D V with U,V unimodular and D = diag(d_1,..,d_r,0,..) with d_i > 0 and d_i \| d_(i+1); D is unique (the invariant factors)` |
| 282 | `26308e42` | `Rule` | `Determinantal divisors` | `Delta_k = gcd of all k x k minors of A (Delta_0=1); the invariant factors are d_k = Delta_k / Delta_(k-1)` |
| 283 | `12931341` | `Rule` | `Example` | `A=[[2,4,4],[-6,6,12],[10,-4,-16]] has Delta = (2,12,144) hence Smith form diag(2,6,12) (gcds of minors checked by exact determinants; det A = -144)` |
| 284 | `1ff116cd` | `Rule` | `Smith form of a product of invariants` | `det A = +-prod d_i for nonsingular square A; Smith form diag(1,..,1,det A) iff the cokernel Z**n / A Z**n is cyclic` |
| 285 | `61cc01a0` | `Rule` | `Smith form over a PID` | `same statement over any principal ideal domain (e.g. Z, k[x], Z[i], Z[omega]) with divisibility instead of positivity; over k[x] it gives the rational canonical form of a matrix` |
| 286 | `d2588393` | `Rule` | `Cokernel of an integer matrix` | `coker(A) = Z**m / A Z**n is isomorphic to Z_(d1)+...+Z_(dr)+Z**(m-r); its order (when finite) is \|det A\| for square nonsingular A` |
| 287 | `ef0581a1` | `Rule` | `Chinese remainder splitting of invariants` | `the p-primary part of coker(A) equals coker over Z_(p) (localization), so Smith form can be computed prime by prime with the valuations v_p(d_i)` |
| 288 | `8cbb2853` | `Rule` | `Smith form modulo a prime power` | `over Z/p**k the Smith form has diagonal entries p**(min(v_p(d_i),k)); rank over GF(p) equals the number of d_i not divisible by p` |
| 289 | `e7caa313` | `Rule` | `Smith form of the Laplacian (sandpile/critical group)` | `coker of the reduced Laplacian L_0 is the critical group K(G) of order equal to the number of spanning trees (matrix-tree theorem, graph-theory); K(K_n) = (Z_n)**(n-2)` |
| 290 | `620b60ad` | `Rule` | `Smith form of the adjacency matrix` | `the invariant factors give the Smith group of the graph; the p-rank of A(G) over GF(p) bounds the multiplicity of eigenvalues mod p` |
| 291 | `bf97c409` | `Rule` | `Smith form of the incidence matrix of a graph` | `all invariant factors equal 1 for the oriented incidence matrix (totally unimodular), so its cokernel is free` |
| 292 | `2023d37a` | `Rule` | `Smith form of the Pascal matrix P=(binomial(i+j,i))` | `all invariant factors are 1 because P=L L**T with L unit lower triangular integral, so det P=1 and P is unimodular` |
| 293 | `b3de24c6` | `Rule` | `Smith form complexity` | `Kannan-Bachem polynomial time (1979); Storjohann about O~(n**(omega+1) log\|\|A\|\|) bit operations; Eberly-Giesbrecht-Villard Monte Carlo O~(n**3.5 log) via random preconditioners; Kaltofen-Villard O~(n**2.697263) bit operations for n x n integer matrices (exponent as published, not re-derived here)` |
| 294 | `74f549ed` | `Rule` | `Determinant versus Smith` | `det A = +-d_1...d_n; the largest invariant factor d_n (the exponent of the cokernel) divides det A and can be much smaller; d_n is the minimal positive integer m with m A**-1 integral` |
| 295 | `570da17b` | `Rule` | `Denominator of the inverse` | `the lcm of denominators of A**-1 equals d_n = Delta_n / Delta_(n-1) = det A / gcd of (n-1) x (n-1) minors` |


#### P02.C04 Modular Determinants and Rank  (leaves 296..311, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 296 | `17ddd290` | `Rule` | `Determinant modulo a prime` | `det A mod p via Gaussian elimination over GF(p) in n**3/3 multiplications; modular inverses via extended Euclid, or fraction-free to avoid inverses` |
| 297 | `f2918602` | `Rule` | `Hadamard bound on determinants` | `\|det A\| <= prod_i \|\|row_i\|\|_2 <= (sqrt(n) B)**n for entries bounded by B; number of primes of size 2**k needed in CRT is about n (log2(sqrt(n) B) + 1)/k` |
| 298 | `58eac44a` | `Rule` | `Chinese remainder determinant` | `compute det A mod p_1,...,p_s with prod p_i > 2 H (H the Hadamard bound), recombine by CRT to the symmetric residue; cost O(s n**3) word operations plus recombination` |
| 299 | `2fd5eaf5` | `Rule` | `Early termination CRT` | `stop when the reconstructed value stabilizes across several extra primes; probabilistic but with error at most the probability that one additional prime divides the difference` |
| 300 | `85cf9c58` | `Rule` | `Rank of integer matrices` | `rank over Q equals rank mod p for all but finitely many p, namely those p dividing the gcd of the nonvanishing r x r minors; random p of size 2**31 fails with probability about n log(Hadamard)/(p)` |
| 301 | `711ae693` | `Rule` | `Adjugate and Cramer` | `A**-1 = adj(A)/det(A); solution of A x=b has x_i = det(A_i)/det(A) with A_i the matrix with column i replaced by b; each numerator bounded by Hadamard bound of the modified matrix` |
| 302 | `12afe30a` | `Rule` | `Bareiss fraction-free elimination` | `M_(ij)^(k) = (M_kk^(k-1) M_ij^(k-1) - M_ik^(k-1) M_kj^(k-1)) / M_(k-1,k-1)^(k-2), exact integer division; every intermediate entry is a k x k minor of A, so bounded by the Hadamard bound` |
| 303 | `486666cb` | `Rule` | `Bareiss cost` | `O(n**3) arithmetic operations on integers of O(n (log n + log B)) bits; about n**5 (log B)**2 bit operations with schoolbook multiplication` |
| 304 | `3438acb7` | `Rule` | `Sylvester determinant identity` | `if A_k is the leading k x k block of an n x n matrix, the (n-k) x (n-k) matrix of bordered minors det(A_k with row i and column j appended) has determinant det(A_k)**(n-k-1) det(A); this justifies the exact division in Bareiss elimination` |
| 305 | `f5b42191` | `Rule` | `Desnanot-Jacobi (Dodgson) identity` | `det(A) det(A_(1n)^(1n)) = det(A_1^1) det(A_n^n) - det(A_1^n) det(A_n^1), superscripts removed rows and subscripts removed columns` |
| 306 | `d3a39432` | `Rule` | `Dodgson condensation` | `computes det by repeated 2 x 2 minors of the previous layer divided by interior entries; n**3 operations but fails if an interior entry is zero (needs pivot reordering)` |
| 307 | `3858508e` | `Rule` | `Division-free determinant (Berkowitz)` | `O(n**4) ring operations and no divisions, works over any commutative ring including integer matrices; parallel NC**2 algorithm` |
| 308 | `f8840c8f` | `Rule` | `Samuelson-Berkowitz, Faddeev-LeVerrier, Csanky` | `characteristic polynomial algorithms; Csanky O(log**2 n) depth but needs characteristic zero (divides by 1..n); Berkowitz division-free; Keller-Gehrig O(n**omega log n)` |
| 309 | `16122ab8` | `Rule` | `Mahajan-Vinay combinatorial determinant` | `clow sequences give division-free NC**2 formula; sum over clow sequences with sign gives det A` |
| 310 | `8c1ecc1b` | `Rule` | `Determinant of a matrix with entries in a polynomial ring` | `evaluation/interpolation at deg+1 points mod p then Chinese remaindering coefficientwise; degree bound n * max degree` |
| 311 | `52075630` | `Rule` | `Matrix inverse over Z/m` | `exists iff gcd(det, m)=1; for prime power moduli lift inverse by Hensel/Newton iteration X <- X(2I-AX) doubling precision` |


### Part P03 — STRUCTURED MATRICES: EXACT DETERMINANTS AND INVERSES  (leaves 312..430)


#### P03.C01 Circulant Matrices  (leaves 312..326, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 312 | `6bd4be19` | `Rule` | `Circulant matrix` | `C=circ(c_0,..,c_(n-1)) with C_ij = c_((j-i) mod n); C = sum_k c_k P**k with P the cyclic shift permutation matrix, so circulants form a commutative algebra isomorphic to F[x]/(x**n-1)` |
| 313 | `a203e665` | `Rule` | `Circulant eigen-decomposition over C` | `eigenvalues lambda_k = sum_j c_j omega**(jk), omega = e**(2*pi*i/n), eigenvectors the Fourier vectors (omega**(jk))_j; C = F* diag(lambda) F / n; matrix-vector product costs one cyclic convolution` |
| 314 | `1f07b2fb` | `Rule` | `Circulant determinant` | `det circ(c_0..c_(n-1)) = prod_(k=0..n-1)(sum_j c_j omega**(jk)) = prod_k f(omega**k) with f(x)=sum c_j x**j; equals the resultant of f and x**n-1 (checked: circ(1,2,3,4,5) has det 1875)` |
| 315 | `c1c3dcc3` | `Rule` | `Circulant singularity` | `singular iff f(omega**k)=0 for some k i.e. gcd(f, x**n-1) nonconstant over C; over GF(q) with gcd(n,q)=1 the same criterion with n-th roots of unity in an extension field` |
| 316 | `cef4538c` | `Rule` | `Circulant inverse` | `C**-1 is circulant with polynomial g(x) = f(x)**-1 mod (x**n-1) when gcd(f,x**n-1)=1; over Z the inverse exists in Z iff the resultant is +-1` |
| 317 | `f89c5500` | `Rule` | `Circulant of the all-ones vector` | `circ(1,..,1)=J has eigenvalue n once and 0 (n-1) times; circ(0,1,0,..,0)=P has eigenvalues the n-th roots of unity and det(P) = (-1)**(n-1)` |
| 318 | `a4bafd12` | `Rule` | `Circulant mod a prime` | `for n=p prime, det circ(c_0..c_(p-1)) = c_0+...+c_(p-1) mod p (Frobenius congruence; checked on random circulants for p=7)` |
| 319 | `9eaa7ff8` | `Rule` | `Left circulant and skew-circulant` | `skew-circulant (x**n+1) has eigenvalues f(zeta) at the primitive 2n-th roots zeta**(2k+1); Toeplitz embedding into a 2n circulant gives fast products` |
| 320 | `bca7f49b` | `Rule` | `r-circulant (constacyclic)` | `entries wrap with factor r, algebra F[x]/(x**n-r), diagonalizable when x**n-r is squarefree and splits; determinant prod over the n roots of x**n=r of f(root)` |
| 321 | `fd06afb5` | `Rule` | `Block circulant` | `matrices with circulant block structure are block-diagonalized by Fourier transform on the group Z_n; group matrices over a finite abelian group G are diagonalized by characters` |
| 322 | `ac193ccd` | `Rule` | `Group matrices and Frobenius determinant` | `for a finite group G and variables x_g, det(x_(g h**-1)) = prod over irreducible characters chi of det(sum_g x_g rho_chi(g))**(deg chi) (Dedekind-Frobenius factorization)` |
| 323 | `331316bd` | `Rule` | `Cayley table determinant` | `Cayley table determinant for cyclic groups is the circulant determinant; for G abelian it is prod over characters chi of sum_g x_g chi(g)` |
| 324 | `ce961987` | `Rule` | `Walsh-Hadamard as group matrix` | `for G=Z_2**m the group matrix (x_(g+h)) is diagonalized by the Sylvester Hadamard matrix H_(2**m); determinant prod_chi sum_g x_g chi(g)` |
| 325 | `c5ef3012` | `Rule` | `Discrete Fourier matrix F_N = (omega**(jk)): F_N F_N* = N I, F_N**2 = N times the reversal permutation j` | `-j mod N, F_N**4 = N**2 I; eigenvalues of F_N/sqrt(N) lie in {1,-1,-i,i}` |
| 326 | `e498c4fe` | `Rule` | `Multiplicities of the DFT eigenvalues (1,-1,-i,+i) of F_N/sqrt(N) for N=4m+r (McClellan-Parks)` | `r=0: (m+1,m,m,m-1); r=1: (m+1,m,m,m); r=2: (m+1,m+1,m,m); r=3: (m+1,m+1,m+1,m)` |


#### P03.C02 Toeplitz and Hankel Matrices  (leaves 327..345, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 327 | `00b89801` | `Rule` | `Toeplitz matrix` | `T_ij = t_(i-j) (constant diagonals), n x n has 2n-1 parameters; Hankel matrix H_ij = h_(i+j) (constant anti-diagonals); H = T J with J the reversal permutation` |
| 328 | `e9a6811a` | `Rule` | `Toeplitz matrix-vector product` | `embed into a 2n x 2n circulant; cost O(n log n) using FFT or O(n**log2(3)) with Karatsuba-style splitting (exact over any ring)` |
| 329 | `e393303c` | `Rule` | `Levinson-Durbin recursion` | `solves a symmetric positive definite Toeplitz system in O(n**2) operations; Schur algorithm gives the Cholesky factorization of T in O(n**2) and is better for parallelism` |
| 330 | `3cbb0931` | `Rule` | `Superfast Toeplitz solvers` | `O(n log**2 n) (Bitmead-Anderson, Brent-Gustavson-Yun, Ammar-Gragg) via displacement rank and fast polynomial arithmetic; numerical stability needs care (weakly stable)` |
| 331 | `aafd9a70` | `Rule` | `Displacement rank` | `for Toeplitz T, T - Z T Z**T has rank <=2 (Z the lower shift); Toeplitz-like, Cauchy-like, Vandermonde-like matrices have small displacement rank and O(alpha**2 n) or O~(alpha n) solvers (Kailath-Kung-Morf)` |
| 332 | `d7d58288` | `Rule` | `Gohberg-Semencul formula` | `the inverse of a Toeplitz matrix with nonvanishing leading entries of its solution vectors is a sum of two products of triangular Toeplitz matrices, determined by one column of T**-1 (O(n) storage)` |
| 333 | `f5973569` | `Rule` | `Toeplitz determinant evaluation` | `det of a tridiagonal Toeplitz matrix with diagonal a and off-diagonal b,c is (r_1**(n+1) - r_2**(n+1))/(r_1 - r_2) with r_(1,2) the roots of r**2 - a r + bc; eigenvalues a + 2 sqrt(bc) cos(k*pi/(n+1)), k=1..n` |
| 334 | `05702ff9` | `Rule` | `Tridiagonal Toeplitz determinant recurrence` | `D_n = a D_(n-1) - bc D_(n-2), D_0=1, D_1=a; with a=2,b=c=-1 gives D_n=n+1 (path graph Laplacian-type matrix); with a=0,b=c=1 gives Chebyshev U_n(0): 1,0,-1,0,1,..` |
| 335 | `075d56de` | `Rule` | `Szego limit theorem (discrete form): for Hermitian Toeplitz T_n(f) with symbol f, (1/n) tr g(T_n(f))` | `(1/2pi) integral g(f(theta)) dtheta; eigenvalues of T_n distribute as the values of f; spectrum lies in [ess inf f, ess sup f]` |
| 336 | `bae4f528` | `Rule` | `Circulant preconditioning of Toeplitz systems` | `T. Chan and Strang preconditioners cluster the spectrum so that conjugate gradients converge in O(1) iterations for smooth positive symbols` |
| 337 | `bf31d29a` | `Rule` | `Hankel determinants and moments` | `det(m_(i+j))_(i,j=0..n-1) = prod over orthogonal-polynomial norms h_0 h_1...h_(n-1) for a moment functional; positive definite iff all Hankel determinants of the moments are positive` |
| 338 | `993931cc` | `Rule` | `Catalan Hankel determinants` | `det(C_(i+j))_(0..n-1) = 1 and det(C_(i+j+1))_(0..n-1) = 1 for all n, det(C_(i+j+2)) = n+1 (checked n<=5)` |
| 339 | `52888ec8` | `Rule` | `Bell number Hankel` | `det(B_(i+j))_(0..n-1) = prod_(k=0..n-1) k! (checked n<=4: 1,1,2,12)` |
| 340 | `e95a1d4d` | `Rule` | `Motzkin and central-binomial Hankels` | `det(M_(i+j)) = 1; det(M_(i+j+1)) = 1,0,-1,-1,0,1 periodic of period 6; det(binomial(2(i+j),i+j))_(0..n-1) = 2**(n-1) (checked n<=5)` |
| 341 | `1973f3a3` | `Rule` | `Hankel determinants of Fibonacci numbers` | `det(F_(i+j))_(0..n-1) = 0 for n>=3 because F_(i+j) = (phi**(i+j)-psi**(i+j))/sqrt5 has rank 2` |
| 342 | `5f056419` | `Rule` | `Kronecker rank theorem` | `an infinite Hankel matrix has finite rank r iff the generating series is a rational function of degree r; the rank of a finite Hankel matrix bounds the order of a linear recurrence generating the sequence` |
| 343 | `4f27330e` | `Rule` | `Berlekamp-Massey from Hankel rank` | `the minimal LFSR length L of a sequence equals the rank of the Hankel matrix of the first 2L terms; algorithm costs O(n**2) field operations for n terms` |
| 344 | `5f4bf373` | `Rule` | `Pade and Hankel` | `the Hankel determinants of the Taylor coefficients decide the existence and degrees of Pade approximants (Frobenius), connecting to continued fractions and orthogonal polynomials` |
| 345 | `0d78c610` | `Rule` | `Toeplitz-Hankel duality` | `H = T J implies det H = (-1)**(n(n-1)/2) det T, and singular values coincide` |


#### P03.C03 Vandermonde and Cauchy Matrices  (leaves 346..369, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 346 | `7cecf7db` | `Rule` | `Vandermonde matrix` | `V=(x_i**(j-1)), det V = prod_(i<j)(x_j - x_i); nonzero iff nodes are distinct; checked exactly for nodes (2,3,5,7)` |
| 347 | `0c01620e` | `Rule` | `Vandermonde inverse` | `column j of V**-1 holds the coefficients of the Lagrange basis polynomial L_j(x) = prod_(m != j)(x - x_m)/(x_j - x_m); V**-1 costs O(n**2) operations (Traub, Parker)` |
| 348 | `bc8a75bb` | `Rule` | `Fast Vandermonde system solvers` | `Bjorck-Pereyra O(n**2) for V a = f (primal and dual systems), exact in rational arithmetic and unexpectedly accurate for ordered positive nodes; O(n log**2 n) via fast multipoint evaluation and interpolation` |
| 349 | `3b1f434a` | `Rule` | `Confluent Vandermonde` | `with node x_i repeated m_i times and rows given by derivatives divided by k!, det = prod_(i<j)(x_j-x_i)**(m_i m_j) (Hermite interpolation matrix)` |
| 350 | `60cda772` | `Rule` | `Generalized Vandermonde (Schur)` | `the matrix (x_i**(lambda_j + n - j)) has determinant s_lambda(x) V(x) with s_lambda the Schur polynomial; lambda=0 gives the ordinary Vandermonde` |
| 351 | `53481412` | `Rule` | `Vandermonde over finite fields` | `V(a_1..a_n) over GF(q) with distinct a_i is invertible; with all q elements (n=q) the Vandermonde-type matrix is the evaluation map on polynomials of degree <q and underlies Reed-Solomon codes and Lagrange secret sharing` |
| 352 | `27a42a7d` | `Rule` | `Vandermonde conditioning` | `for real nodes kappa(V) grows exponentially in n (equispaced and Chebyshev nodes alike); Gautschi bound \|V**-1\|_inf <= max_j prod_(i != j)(1+\|x_i\|)/\|x_j-x_i\|` |
| 353 | `81fb1e52` | `Rule` | `Vandermonde at roots of unity` | `V=(omega**(jk)) is the DFT matrix, unitary up to sqrt(N), kappa_2 = 1 after scaling; the only well-conditioned Vandermonde family` |
| 354 | `67d597e6` | `Rule` | `Vandermonde determinant at nodes 1..n` | `prod_(k=1..n-1) k! (superfactorial); n=2..9 values in the table of this chapter` |
| 355 | `c68da8b7` | `Rule` | `Cauchy matrix` | `C=(1/(x_i + y_j)), det C = prod_(i<j)(x_j-x_i)(y_j-y_i) / prod_(i,j)(x_i+y_j); checked exactly for n=4, x=(2,3,5,7), y=(1,4,6,11)` |
| 356 | `e2acaa92` | `Rule` | `Cauchy inverse` | `with A_j(t)=prod_(m != j)(t-x_m)/(x_j-x_m) and B_i(t)=prod_(m != i)(t-y_m)/(y_i-y_m), (C**-1)_(ji) = (x_i+y_j) A_i(-y_j) B_j(-x_i) for C=(1/(x_i+y_j)); checked exactly for n=4` |
| 357 | `51e1559b` | `Rule` | `Cauchy matrix total positivity` | `for 0<x_1<...<x_n, 0<y_1<...<y_n all minors of (1/(x_i+y_j)) are positive, so Cauchy matrices are totally positive` |
| 358 | `a79fba80` | `Rule` | `Cauchy minors` | `every minor of a Cauchy matrix is again a Cauchy determinant, so the family is closed under taking submatrices (the same applies to Vandermonde minors via Schur functions)` |
| 359 | `e282c71c` | `Rule` | `Cauchy-like systems` | `matrices with displacement rank r under D_x C - C D_y are solved by GKO elimination with partial pivoting in O(r n**2); Toeplitz-like and Vandermonde-like matrices convert to Cauchy-like by FFT/DCT-type diagonalizations` |
| 360 | `6a240fff` | `Rule` | `Cauchy matrices in coding` | `generalized Reed-Solomon codes have parity-check matrices of Cauchy type; systematic generator matrices of MDS codes built from a Cauchy matrix have every square submatrix invertible` |
| 361 | `a25bcef5` | `Rule` | `Cauchy determinant with x_i = y_i` | `det(1/(x_i+x_j)) = prod_(i<j)((x_i-x_j)/(x_i+x_j))**2 / prod_i 2 x_i` |
| 362 | `019883c0` | `Rule` | `Hilbert matrix` | `H_n=(1/(i+j-1)) is a Cauchy matrix with x_i = i-1, y_j = j (shifted), positive definite, totally positive, Hankel, moment matrix of Lebesgue measure on [0,1]` |
| 363 | `2e0b37bc` | `Rule` | `Hilbert determinant` | `det H_n = c_n**4 / c_(2n) with c_n = prod_(i=1..n-1) i! ; exact values n=1..10 are 1/d with d=1,12,2160,6048000,266716800000,... listed in the table (all checked by exact inversion for n<=5 and by exact determinants to n=10)` |
| 364 | `4777dea5` | `Rule` | `Hilbert inverse entries` | `(H_n**-1)_ij = (-1)**(i+j) (i+j-1) binomial(n+i-1,n-j) binomial(n+j-1,n-i) binomial(i+j-2,i-1)**2, integral; the sum of all entries of H_n**-1 equals n**2 (checked n=4: 16)` |
| 365 | `47d22726` | `Rule` | `Hilbert conditioning` | `kappa_2(H_n) grows like (1+sqrt2)**(4n) up to a polynomial factor, i.e. e**(3.5255 n); values 1.55e4 (n=4), 1.53e10 (n=8), 1.60e13 (n=10) computed by power iteration with the exact inverse` |
| 366 | `5218b5e6` | `Rule` | `Hilbert determinant asymptotics (Widom-Wilf)` | `det H_n ~ 2**(1/12) e**(1/4) A**-3 n**(-1/4) (2 pi)**n 4**(-n**2) with A the Glaisher-Kinkelin constant; checked numerically at n=8 and n=10 (ratio 0.9998)` |
| 367 | `18b671b9` | `Rule` | `Integer Hilbert-like matrix lcm(1..2n-1)*H_n` | `each entry integral; generalized Hilbert matrix (1/(i+j+a)) is a Cauchy matrix with x_i=i, y_j=j+a-1 and has an analogous product determinant for a not a nonpositive integer` |
| 368 | `56f8d63f` | `Rule` | `Inverse binomial structure` | `the Hilbert matrix inverse is the matrix of Gram-Schmidt coefficients of the shifted Legendre polynomials (the orthogonal polynomials of the Lebesgue measure on [0,1]), integer coefficient matrices` |
| 369 | `bc49593b` | `Rule` | `Loewner and Pick matrices` | `Cauchy-like matrices (a_i-b_j)/(x_i-y_j) appear in rational interpolation; their rank equals the McMillan degree of the interpolating function` |


#### P03.C04 Pascal, Fibonacci and Combinatorial Matrices  (leaves 370..410, 41 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 370 | `aacd72f1` | `Rule` | `Pascal matrices` | `lower P_L = (binomial(i,j)) , symmetric P_S = (binomial(i+j,i)) = P_L P_L**T, all with det 1 and integer inverses; checked P_S = P_L P_L**T for n=5` |
| 371 | `d39a6883` | `Rule` | `Pascal inverse` | `P_L**-1 = ((-1)**(i-j) binomial(i,j)); P_S**-1 = P_L**-T P_L**-1 is an integer matrix since P_S = P_L P_L**T` |
| 372 | `a6b9a0d2` | `Rule` | `Pascal matrix powers` | `P_L**k = (k**(i-j) binomial(i,j)), so P_L**k has entries given by binomial coefficients times powers of k; P_L**-1 corresponds to k=-1` |
| 373 | `4900ba93` | `Rule` | `Pascal matrix as exponential` | `P_L = exp(L) with L the matrix whose subdiagonal is 1,2,..,n-1 and zeros elsewhere (Edelman-Strang)` |
| 374 | `5791b4a9` | `Rule` | `Pascal determinant and eigenvalues` | `det P_S = 1; eigenvalues come in reciprocal pairs (P_S is similar to its inverse via signed reversal); characteristic polynomial of P_S (n=2): x**2-3x+1` |
| 375 | `34cecb81` | `Rule` | `Pascal Cholesky and LU` | `P_S = L L**T with L = P_L, no pivoting, integer; P_S is totally positive; the Smith form is the identity` |
| 376 | `4b84d978` | `Rule` | `Binomial transform` | `matrix P_L acts as the binomial transform b_n = sum_k binomial(n,k) a_k with inverse the signed transform; eigenvector structure ties to Euler transform of generating functions` |
| 377 | `6f23643d` | `Rule` | `Stirling matrices` | `lower triangular matrices (s(n,k)) of Stirling numbers of the first kind and (S(n,k)) of the second kind are mutual inverses (signed first kind): sum_k s(n,k) S(k,m) = delta_nm (combinatorics); det of each is 1` |
| 378 | `f358e2ef` | `Rule` | `Lah matrix` | `L(n,k) = binomial(n-1,k-1) n!/k! satisfies L**2 = I (an involution) for signed Lah numbers (-1)**n L(n,k)` |
| 379 | `ccd4f638` | `Rule` | `Fibonacci Q-matrix` | `Q=[[1,1],[1,0]], Q**n = [[F_(n+1),F_n],[F_n,F_(n-1)]], det Q**n = (-1)**n; Q**10 = [[89,55],[55,34]] (checked); Cassini identity F_(n+1)F_(n-1)-F_n**2=(-1)**n` |
| 380 | `c609b4db` | `Rule` | `Lucas, Pell and general companion powers` | `C = [[a,b],[1,0]] gives C**n = [[u_(n+1), b u_n],[u_n, b u_(n-1)]] for the Lucas sequence u with u_(n+1) = a u_n + b u_(n-1); det C**n = (-b)**n` |
| 381 | `c3ac3a7c` | `Rule` | `Companion matrix` | `C(f) for f = x**n + c_(n-1) x**(n-1) + ... + c_0 has characteristic and minimal polynomial f, det C(f) = (-1)**n c_0, and C(f)**k acts as multiplication by x**k in F[x]/(f); it is the matrix of the LFSR state transition` |
| 382 | `a965501c` | `Rule` | `Companion matrix over GF(2)` | `C(f) with f primitive of degree n has multiplicative order 2**n-1 and generates all nonzero states of an n-bit LFSR (Fibonacci/Galois form are similar matrices)` |
| 383 | `c9d23647` | `Rule` | `Lehmer matrix` | `L_ij = min(i,j)/max(i,j); its inverse is tridiagonal (Lehmer 1948); exact determinants for n=1..4 are 1, 3/4, 5/12, 35/192` |
| 384 | `fc914f2a` | `Rule` | `Min matrix` | `M=(min(i,j)) has det 1, inverse tridiagonal (2,-1 with last diagonal 1), and equals L L**T with L the all-ones lower triangular matrix (checked det for n=5)` |
| 385 | `d22a021b` | `Rule` | `GCD matrix (Smith's determinant)` | `det(gcd(i,j))_(1..n) = prod_(k=1..n) phi(k) (Smith 1875), checked n=5: 16; the maximum matrix (max(i,j)) has det (-1)**(n-1) n (checked n<=5)` |
| 386 | `ea5aa3c9` | `Rule` | `Redheffer matrix` | `R_ij=1 if j=1 or i\|j else 0; det R_n = M(n) (the Mertens function sum_(k<=n) mu(k)); checked n=1..10; the Riemann hypothesis is equivalent to det R_n = O(n**(1/2+eps)); R_n has n-floor(log2 n)-1 eigenvalues equal to 1` |
| 387 | `ef069b18` | `Rule` | `Divisor and zeta matrices` | `Z_ij=[i divides j] has inverse the Moebius matrix mu(j/i) on divisibility; gcd(i,j) = sum_(d \| i, d \| j) phi(d) gives the gcd matrix E diag(phi) E**T with E_(id)=[d divides i]` |
| 388 | `fe1bd45c` | `Rule` | `Mobius inversion as matrix inverse` | `for any locally finite poset the zeta matrix has inverse the Moebius function matrix; applied to subset lattices it gives inclusion-exclusion with inverse (-1)**(\|B\|-\|A\|)` |
| 389 | `82fce9f2` | `Rule` | `Walsh/Hadamard (Boolean lattice) zeta transform` | `the 2**n x 2**n subset-sum matrix Z_n = [[1,0],[1,1]]**(tensor n) has inverse [[1,0],[-1,1]]**(tensor n); transforms cost n 2**n additions` |
| 390 | `800d3c55` | `Rule` | `Matrix of the binomial lattice` | `the incidence matrix W(k,l) of k-subsets versus l-subsets of an n-set has rank min(binomial(n,k),binomial(n,l)) over Q for k<=l<=n-k (Gottlieb); over GF(p) the rank is given by Wilson's formula sum over i with p not dividing binomial(l-i,k-i)` |
| 391 | `0f84a99f` | `Rule` | `Wilson's rank theorem` | `the inclusion matrix of t-subsets versus k-subsets (t<=min(k,n-k)) has rank over GF(p) equal to sum over i in {0..t} with p not dividing binomial(k-i,t-i) of (binomial(n,i)-binomial(n,i-1))` |
| 392 | `9e8c6382` | `Rule` | `Smith normal form of the inclusion matrix W_(tk) (Wilson 1990)` | `invariant factors binomial(k-i,t-i) with multiplicity binomial(n,i)-binomial(n,i-1), i=0..t` |
| 393 | `732fcfab` | `Rule` | `Paley and conference matrices` | `for prime power q = 1 mod 4, the Jacobsthal matrix Q_ij = chi(i-j) gives a symmetric conference matrix C with C C**T=q I; q = 3 mod 4 gives skew` |
| 394 | `c4bf6ffd` | `Rule` | `Jacobsthal matrix` | `Q_ab = chi(a-b) (chi quadratic character of GF(q)); Q J = J Q = 0, Q Q**T = qI - J, Q**T = (-1)**((q-1)/2) Q` |
| 395 | `17e6fd0b` | `Rule` | `Sylvester matrix of two polynomials` | `det = resultant; Bezout matrix: entries from (f(x)g(y)-f(y)g(x))/(x-y), det = +-resultant, symmetric, n x n for degree n, cheaper than Sylvester for greatest common divisor tests (rank deficiency = degree of gcd)` |
| 396 | `23b9da1f` | `Rule` | `Hurwitz and Routh matrices` | `Hurwitz matrix of a real polynomial has leading principal minors (Hurwitz determinants) all positive iff the polynomial is Hurwitz stable (Routh-Hurwitz); discrete analogue is the Schur-Cohn/Jury test` |
| 397 | `61a313f6` | `Rule` | `Jacobi matrices and orthogonal polynomials` | `a symmetric tridiagonal matrix with positive off-diagonals has simple real eigenvalues, the zeros of the orthogonal polynomial of degree n (Golub-Welsch); characteristic polynomials satisfy the three-term recurrence` |
| 398 | `51f6ba2e` | `Rule` | `Kac-Sylvester (Clement) matrix` | `the tridiagonal matrix with zero diagonal and off-diagonals k and n-k has integer eigenvalues -n,-n+2,...,n (n+1 eigenvalues); it represents the spin-n/2 Pauli operator and the Krawtchouk transform on the hypercube` |
| 399 | `be399d21` | `Rule` | `Krawtchouk matrix` | `K_n(k,j) = sum_s (-1)**s binomial(j,s) binomial(n-j,k-s), entries of the MacWilliams transform of the hypercube, satisfies K**2 = 2**n I and diagonalizes the Hamming scheme (coding-crypto, graph-theory)` |
| 400 | `cd97d078` | `Rule` | `Hadamard matrix` | `H in {+-1}**(n x n) with H H**T = n I; det H = +-n**(n/2) is the maximum (Hadamard bound) among matrices with entries of modulus at most 1; exists only for n=1,2 or n divisible by 4` |
| 401 | `c00698fb` | `Rule` | `Sylvester construction` | `H_(2n) = [[H_n, H_n],[H_n,-H_n]] gives all orders 2**k (checked det of H_8 = 8**4 and orthogonality); Walsh-Hadamard transform costs n log2 n additions via Kronecker factorization` |
| 402 | `ed412fee` | `Rule` | `Paley constructions` | `Paley I (q = 3 mod 4) gives H of order q+1 from H = I + S with S the skew conference matrix; Paley II (q = 1 mod 4) gives order 2(q+1); Williamson and other methods fill orders such as 12,20,28,36` |
| 403 | `26a38a75` | `Rule` | `Hadamard conjecture` | `a Hadamard matrix exists for every order 4k; the smallest order for which none is known is 668 (literature statement, not verified here)` |
| 404 | `2ea6a9fe` | `Rule` | `Equivalence of Hadamard matrices` | `H ~ H' under signed row and column permutations; number of inequivalent Hadamard matrices of order 1,2,4,8,12,16,20,24,28: 1,1,1,1,1,5,3,60,487 (standard enumeration, not recomputed)` |
| 405 | `eb7e4cb8` | `Rule` | `Hadamard maximal determinant problem` | `max det of n x n +-1 matrices equals n**(n/2) iff Hadamard matrix exists; for n=1..12 the values 1,2,4,16,48,160,576,4096,14336,73728,327680,2985984 are in the Hadamard table of this chapter; relation 2**(n-1) times max 0-1 determinant of order n-1` |
| 406 | `1eb3ad95` | `Rule` | `Barba bound (odd n)` | `max det of n x n +-1 matrices <= sqrt(2n-1) (n-1)**((n-1)/2); Ehlich-Wojtas bound (n=2 mod 4): max det <= (2n-2)(n-2)**((n-2)/2), attained only if 2n-2 is a sum of two squares` |
| 407 | `0b546d0c` | `Rule` | `Spectral bounds` | `eigenvalues of a Hadamard matrix have modulus sqrt(n); H/sqrt(n) is orthogonal, so all singular values equal sqrt(n)` |
| 408 | `b7a2fffe` | `Rule` | `Generalized Hadamard and complex Hadamard` | `complex Hadamard matrices satisfy H H* = n I with unimodular entries (Fourier matrices F_N for every N); generalized Hadamard matrices GH(n,G) have entries in a group G with block rows balanced` |
| 409 | `415066d4` | `Rule` | `Weighing matrices W(n,w)` | `entries 0,+-1 with W W**T = w I; W(n,n) is Hadamard; conference matrices are W(n,n-1); the weight of a circulant weighing matrix must be a perfect square` |
| 410 | `86f573ec` | `Rule` | `Circulant Hadamard conjecture (Ryser)` | `no circulant Hadamard matrix of order n>4 exists; verified for large n, known examples only n=1 and n=4` |


#### P03.C05 Krattenthaler-Type Determinant Evaluations  (leaves 411..430, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 411 | `bdc44b2f` | `Rule` | `Cauchy-Binet formula` | `det(AB) = sum over k-subsets S of det(A_(:,S)) det(B_(S,:)) for A of size k x m, B of size m x k; the discrete basis of Lindstrom-Gessel-Viennot counting` |
| 412 | `7af43e7d` | `Rule` | `Lindstrom-Gessel-Viennot lemma` | `for weighted acyclic digraph, det(path-weight matrix e(a_i,b_j)) equals the signed weight sum over vertex-disjoint path systems; so such determinants count non-intersecting lattice paths` |
| 413 | `2a8fb64e` | `Rule` | `Jacobi-Trudi identity` | `s_lambda = det(h_(lambda_i-i+j)) = det(e_(lambda'_i-i+j)), a Toeplitz-type determinant in complete or elementary symmetric functions; number of semistandard tableaux is the Schur polynomial at all variables 1 (combinatorics)` |
| 414 | `f27c4f36` | `Rule` | `Plane partition count (MacMahon box formula)` | `number of plane partitions in an a x b x c box is prod_(i=1..a) prod_(j=1..b) (i+j+c-1)/(i+j-1), expressible as a Lindstrom-Gessel-Viennot determinant` |
| 415 | `d266d9fa` | `Rule` | `Alternating sign matrices count` | `A_n = prod_(k=0..n-1) (3k+1)!/(n+k)! = 1,2,7,42,429,7436,... (Zeilberger 1996); proof by determinant evaluations and Dodgson condensation (conjectured by Mills-Robbins-Rumsey)` |
| 416 | `1faf5b6e` | `Rule` | `Number of alternating sign matrices of order n=1..8` | `1,2,7,42,429,7436,218348,10850216 (formula prod_(k=0..n-1)(3k+1)!/(n+k)!; first six machine-checkable from the product)` |
| 417 | `33262f66` | `Rule` | `Alternating sign matrix` | `n x n matrix of 0,1,-1 with row and column sums 1 and nonzero entries alternating in sign in every row and column; permutation matrices are the ASMs without -1; the lattice of ASMs is the MacNeille completion of the Bruhat order` |
| 418 | `5d407a0a` | `Rule` | `Krattenthaler method toolbox` | `(1) factor linear polynomials in the variable, (2) condensation (Desnanot-Jacobi), (3) identification of factors via zeros, (4) LU decomposition, (5) Hankel and orthogonal polynomial method, (6) Lindstrom-Gessel-Viennot, (7) Cauchy-Binet; each produces a product formula or a sum` |
| 419 | `45d9df6c` | `Rule` | `Cauchy-type evaluations` | `det((x_i + a_j)**-1) Cauchy; det(1/(x_i + y_j)**2) and permanental analogues (Borchardt identity: det(1/(x_i-y_j)**2) = det(1/(x_i-y_j)) perm(1/(x_i-y_j)))` |
| 420 | `142e191a` | `Rule` | `Borchardt identity` | `det(1/(x_i-y_j)**2) = det(1/(x_i-y_j)) times perm(1/(x_i-y_j)) for n x n arrays of distinct values` |
| 421 | `c9321173` | `Rule` | `Vandermonde-like binomial determinants` | `det(binomial(x_i, j-1))_(n x n) = prod_(i<j)(x_j - x_i)/prod_(k<n) k!` |
| 422 | `fd0d40b9` | `Rule` | `Pfaffian evaluations` | `Pf((x_j-x_i)/(x_j+x_i)) = prod_(i<j)(x_j-x_i)/(x_j+x_i) (Schur's Pfaffian identity) for even size` |
| 423 | `151f0f37` | `Rule` | `Schur Pfaffian identity` | `for even n, Pf((x_i-x_j)/(x_i+x_j)) = prod_(i<j)(x_i-x_j)/(x_i+x_j); an analogue of the Cauchy determinant for skew matrices` |
| 424 | `33aa60e6` | `Rule` | `Stembridge Pfaffian theorem` | `sums over nonintersecting lattice path systems with free endpoints are Pfaffians (extension of Lindstrom-Gessel-Viennot)` |
| 425 | `f0da88ec` | `Rule` | `Matrix-tree theorem as determinant` | `number of spanning trees equals any cofactor of the Laplacian (graph-theory); weighted versions give the forest polynomial; all-minors matrix tree theorem counts spanning forests with specified roots` |
| 426 | `f12690f4` | `Rule` | `Kasteleyn determinant` | `number of perfect matchings of a planar graph equals sqrt(\|det K\|) for a Kasteleyn orientation; domino tilings of the 2m x 2n rectangle equal prod_(j=1..m) prod_(k=1..n) (4 cos**2(j*pi/(2m+1)) + 4 cos**2(k*pi/(2n+1))) (Kasteleyn, Temperley-Fisher)` |
| 427 | `cb8b3ce8` | `Rule` | `Domino tilings of the 2n x 2n square` | `2, 36, 6728, 12988816, 258584046368 for n=1..5 (Kasteleyn product formula; first values easily reproduced)` |
| 428 | `087233e5` | `Rule` | `Permanent` | `perm(A) = sum_(sigma in S_n) prod a_(i,sigma(i)); #P-complete for 0-1 matrices (Valiant 1979), counting perfect matchings in bipartite graphs; Ryser formula perm A = (-1)**n sum_(S subset [n]) (-1)**\|S\| prod_i sum_(j in S) a_ij in O(2**n n) operations (Glynn/Nijenhuis-Wilf Gray-code variant n 2**(n-1))` |
| 429 | `31253628` | `Rule` | `Permanent bounds` | `van der Waerden (Egorychev-Falikman): perm(A) >= n!/n**n for doubly stochastic A with equality at J/n; Bregman-Minc: perm(A) <= prod_i (r_i!)**(1/r_i) for 0-1 matrices with row sums r_i` |
| 430 | `cc79c890` | `Rule` | `Permanent approximation` | `Jerrum-Sinclair-Vigoda FPRAS for nonnegative matrices (2004); Gurvits deterministic approximation within e**n; Barvinok-type zero-free-region methods for complex perturbations` |


### Part P04 — TOTALLY UNIMODULAR, STOCHASTIC, PERMUTATION AND GRAPH MATRICES  (leaves 431..503)


#### P04.C01 Totally Unimodular and Network Matrices  (leaves 431..446, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 431 | `bb27703b` | `Rule` | `Totally unimodular matrix` | `every square submatrix has determinant 0, +1 or -1 (all entries in {0,+-1}); closed under transposition, negation of a row or column, permutations, deleting rows/columns, appending a unit vector row or column, and pivoting` |
| 432 | `17f05c82` | `Rule` | `Hoffman-Kruskal theorem` | `A is totally unimodular iff for every integral b the polyhedron {x : A x <= b, x >= 0} is integral (all vertices integer); equivalently for every integral b,c linear programming duality gives integer optimal solutions` |
| 433 | `fa6956ed` | `Rule` | `Consequence for LP` | `if A is TU and b integral, {x>=0 : Ax=b} has integral vertices, so shortest path, max flow, min cost flow, bipartite matching, transportation and assignment LPs have integral optima` |
| 434 | `6582e422` | `Rule` | `Oriented incidence is totally unimodular` | `Oriented incidence matrix of a digraph is totally unimodular (Poincare 1900); the node-arc incidence matrix has exactly one +1 and one -1 per column; rank n minus number of weakly connected components` |
| 435 | `c27e9ef4` | `Rule` | `Bipartite incidence is totally unimodular` | `Bipartite graph incidence matrix (vertex-edge, unsigned) is totally unimodular; the odd-cycle incidence matrix is not (a 3-cycle gives determinant 2); this is the algebraic form of Konig's theorem on matchings and vertex covers` |
| 436 | `258236e5` | `Rule` | `Interval and network matrices` | `Interval matrices (consecutive ones in every column) are totally unimodular; so are network matrices (fundamental cycle/cut matrices of directed trees)` |
| 437 | `4cc0159f` | `Rule` | `Ghouila-Houri characterization` | `A is TU iff every subset R of rows splits into R_1,R_2 with sum_(i in R_1) a_i - sum_(i in R_2) a_i in {0,+1,-1}**n` |
| 438 | `71c9e79b` | `Rule` | `Seymour decomposition theorem (1980)` | `every totally unimodular matrix is obtained from network matrices, their transposes and the matrix of the matroid R10 by 1-, 2- and 3-sums; this yields polynomial-time recognition` |
| 439 | `30531df1` | `Rule` | `Regular matroid` | `matroid representable over every field, equivalently by a TU matrix; excludes U_(2,4) and the Fano plane F_7 and its dual as minors (Tutte)` |
| 440 | `c7102327` | `Rule` | `Recognition of total unimodularity` | `polynomial-time algorithm via Seymour's decomposition (Truemper 1990, Walter-Truemper 2013 O((n+m)**3)); checking all submatrices is exponential` |
| 441 | `5ca76ca8` | `Rule` | `Veinott-Dantzig theorem` | `an integral full-row-rank matrix A has all bases of determinant +-1 iff {x >= 0 : A x = b} is an integral polyhedron for every integral b` |
| 442 | `a731ea69` | `Rule` | `Balanced matrices` | `Balanced 0-1 matrices (no odd square submatrix with exactly two ones in every row and column) give integral set packing and covering polytopes (Berge, Fulkerson-Hoffman-Oppenheim); totally unimodular matrices are balanced` |
| 443 | `01c21533` | `Rule` | `Total dual integrality (Edmonds-Giles)` | `a system A x <= b is TDI if for every integer c with finite max c x the dual has an integral optimum; if A x <= b is TDI and b integral the polyhedron is integral; TU gives TDI for every integral b` |
| 444 | `56172e4a` | `Rule` | `Matrix with consecutive ones property` | `rows or columns can be permuted so that the ones in each row are consecutive (PQ-trees, Booth-Lueker, linear time); testing relates to interval graph recognition` |
| 445 | `8cd87a26` | `Rule` | `Camion theorem` | `a 0,+-1 matrix is totally unimodular iff every Eulerian square submatrix (all row and column sums even) has entry sum divisible by 4` |
| 446 | `5bb3a217` | `Rule` | `Transportation polytope` | `{X >= 0 : row sums r, column sums c} with integral r,c has integral vertices because the bipartite incidence matrix is totally unimodular; the vertices are the spanning-forest (basis) solutions` |


#### P04.C02 Permutation and Doubly Stochastic Matrices  (leaves 447..473, 27 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 447 | `12fd786e` | `Rule` | `Permutation matrix` | `P_sigma = (delta_(i,sigma(j))) with P_(sigma tau) = P_sigma P_tau, P**-1 = P**T, det P_sigma = sgn(sigma); the group of permutation matrices is isomorphic to S_n, of order n!` |
| 448 | `d452b959` | `Rule` | `Permutation matrix spectrum` | `eigenvalues are the roots of unity of the cycle lengths; characteristic polynomial prod_(cycles) (x**len - 1); order of P_sigma = lcm of cycle lengths (Landau function g(n) bounds the maximal order)` |
| 449 | `cadd7953` | `Rule` | `Permutation matrix trace` | `Trace of a permutation matrix equals the number of fixed points; trace of powers counts points fixed by sigma**k, so the number of orbits of <sigma> is (1/ord) sum_k tr P_sigma**k (Burnside, combinatorics)` |
| 450 | `f582971b` | `Rule` | `Number of invertible 0-1 matrices over GF(2) with exactly one 1 in each row and column` | `n!; over the Boolean semiring the units of M_n are exactly the permutation matrices` |
| 451 | `ef279ab4` | `Rule` | `Doubly stochastic matrix` | `nonnegative with all row and column sums 1; the set Omega_n is a convex polytope closed under products and transposes` |
| 452 | `0cc6e96a` | `Rule` | `Birkhoff-von Neumann theorem` | `Omega_n is the convex hull of the n! permutation matrices; its vertices are exactly the permutation matrices (the Birkhoff polytope B_n)` |
| 453 | `d1d5f33b` | `Rule` | `Birkhoff polytope dimension and facets` | `dim B_n = (n-1)**2; n**2 facets x_ij >= 0 for n>=3; B_2 is a segment (2 vertices); B_3 has 6 vertices, 9 facets, dimension 4` |
| 454 | `731b2b37` | `Rule` | `Caratheodory bound for Birkhoff decomposition` | `every doubly stochastic matrix is a convex combination of at most (n-1)**2+1 = n**2-2n+2 permutation matrices (Marcus-Ree: n**2-2n+2); this bound is attained` |
| 455 | `9586e6a2` | `Rule` | `Birkhoff decomposition algorithm` | `repeatedly find a perfect matching in the support graph (Hall/Frobenius-Konig guarantees existence), subtract the minimum entry times that permutation matrix; terminates in at most n**2-2n+2 steps, each step O(n**2.5) with Hopcroft-Karp` |
| 456 | `2095de09` | `Rule` | `Hall's condition proof sketch` | `the support of a doubly stochastic matrix satisfies Hall's marriage condition (each k rows touch at least k columns because column sums 1 and total k), so a permutation inside the support exists` |
| 457 | `40eb2ab1` | `Rule` | `Dulmage-Mendelsohn decomposition` | `a nonnegative matrix with a perfect matching in its bipartite support decomposes into fully indecomposable blocks; used to detect structural rank and block triangular forms` |
| 458 | `02bc4ccf` | `Rule` | `Fully indecomposable matrix` | `no permutation puts it in the form [[A,0],[C,B]] with square A,B; a nonneg square matrix has total support iff it can be scaled doubly stochastic` |
| 459 | `893c8924` | `Rule` | `Sinkhorn-Knopp theorem` | `a nonnegative square matrix A can be scaled to doubly stochastic D_1 A D_2 (diagonal positive D) iff A has total support; the iteration alternately normalizing rows and columns converges linearly if A has total support and the scaling is unique if A is fully indecomposable` |
| 460 | `ab4ecf87` | `Rule` | `Sinkhorn iteration cost` | `O(nnz) per sweep with linear convergence for total support; entropic optimal transport by Sinkhorn reaches additive error eps in O~(n**2 eps**-3) (Altschuler-Weed-Rigollet), improved by later work (cited, not re-derived)` |
| 461 | `a6a1d3f5` | `Rule` | `Doubly stochastic eigenvalues` | `all have modulus at most 1 and 1 is an eigenvalue with the constant eigenvector; x = D y for some doubly stochastic D iff x is majorized by y (Hardy-Littlewood-Polya)` |
| 462 | `6630a25a` | `Rule` | `Majorization` | `x is majorized by y iff sum of the k largest entries of x is <= that of y for all k with equal totals; equivalently x lies in the convex hull of coordinate permutations of y (Rado); the order is a partial order on sorted vectors` |
| 463 | `c2745cb0` | `Rule` | `Schur-Horn theorem` | `the diagonals of Hermitian matrices with spectrum lambda are exactly the vectors majorized by lambda; the unitary-orbit image of Hermitian matrices projects onto the permutahedron` |
| 464 | `92208ab5` | `Rule` | `Van der Waerden constant` | `perm(A) >= n!/n**n for every doubly stochastic A, equality iff A = J/n (Falikman 1981, Egorychev 1981)` |
| 465 | `30b59cdd` | `Rule` | `Number of n x n nonnegative integer matrices with all row and column sums r (magic squares H_n(r))` | `H_n(1)=n!; H_3(r) = (r+1)(r+2)(r**2+3r+4)/8 giving 6,21,55,120 for r=1..4 (checked by brute force); H_4(1)=24, H_4(2)=282 (checked)` |
| 466 | `4b35425b` | `Rule` | `Anand-Dumir-Gupta theorem` | `H_n(r) is a polynomial in r of degree (n-1)**2 (the Ehrhart quasi-polynomial of B_n is actually a polynomial), and H_n(-r-n) = (-1)**(n-1) H_n(r) (Stanley reciprocity)` |
| 467 | `c2a27d74` | `Rule` | `Ehrhart polynomial of the Birkhoff polytope` | `leading coefficient is the normalized volume; vol(B_n) known for n<=10 (Beck-Pixton, Chan-Robbins-Yuen conjecture proved by Zeilberger for the Chan-Robbins-Yuen polytope CRY_n volume prod Catalan numbers)` |
| 468 | `3335dc3c` | `Rule` | `Normalized volume of the Birkhoff polytope B_n for n=1..5` | `1, 1, 3, 352, 4718075 (Beck-Pixton 2003; cited, not recomputed)` |
| 469 | `07c52add` | `Rule` | `Chan-Robbins-Yuen polytope` | `face of B_(n+1) of dimension binom(n,2) with normalized volume prod_(i=0..n-2) C_i (Catalan numbers) (Zeilberger 1999)` |
| 470 | `cdd35ed4` | `Rule` | `Fractional perfect matching polytope of a general graph` | `vertices are half-integral with the half-integral support consisting of odd cycles; for bipartite graphs integral (Birkhoff)` |
| 471 | `8355ce31` | `Rule` | `Permanent of doubly stochastic matrices and permanental scaling` | `the permanent of a nonnegative matrix is approximated within e**n by Sinkhorn scaling (Linial-Samorodnitsky-Wigderson)` |
| 472 | `6934e77d` | `Rule` | `Latin square, Latin rectangle and Birkhoff` | `any regular bipartite multigraph decomposes into perfect matchings (Konig), giving the decomposition of r-regular bipartite multigraphs and of integral magic squares into r permutation matrices` |
| 473 | `09b354eb` | `Rule` | `Normal magic squares (entries 1..n**2, all lines equal)` | `order 3: 8 (one up to symmetry), order 4: 7040 (880 up to rotation and reflection), order 5: 275305224 up to symmetry (standard enumerations, not recomputed)` |


#### P04.C03 Graph Matrices (Matrix-Level Facts)  (leaves 474..497, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 474 | `fecc4374` | `Rule` | `Adjacency matrix` | `A_ij = 1 iff i~j; A**T = A for undirected graphs, (A**k)_ij counts walks of length k from i to j; trace(A**3) = 6 times the number of triangles` |
| 475 | `8feb1a0b` | `Rule` | `Degree matrix and Laplacians` | `L = D - A, L_sym = I - D**(-1/2) A D**(-1/2), L_rw = I - D**-1 A; x**T L x = sum_(ij in E) (x_i-x_j)**2 so L is positive semidefinite with kernel the constants on each component` |
| 476 | `7484dfde` | `Rule` | `Signless Laplacian` | `Signless Laplacian Q = D + A = N N**T with N the unsigned incidence matrix; rank n - (number of bipartite components); smallest eigenvalue zero iff a bipartite component exists` |
| 477 | `99a57b35` | `Rule` | `Incidence matrices` | `oriented N (vertex-edge) satisfies N N**T = L, unsigned M satisfies M M**T = D + A (= Q) and M**T M = 2 I + A(line graph); rank over Q of N is n - c` |
| 478 | `7061b426` | `Rule` | `Smith group and rank over finite fields` | `the p-rank of adjacency and Laplacian matrices (e.g. over GF(2)) is a graph invariant with applications to Lights Out, graph identification and sandpile groups` |
| 479 | `8ee5365a` | `Rule` | `Lights Out on a graph with adjacency matrix A` | `the puzzle (press a vertex toggles it and its neighbours) is solvable from every configuration iff A+I is invertible over GF(2); n x n grid nullities of A+I over GF(2) for n=1..10 are 0,0,0,4,2,0,0,0,8,0 (computed)` |
| 480 | `8a9567c0` | `Rule` | `Number of spanning trees` | `tau(G) = det of Laplacian with a row and column deleted = (1/n) prod of nonzero Laplacian eigenvalues (Kirchhoff, graph-theory); tau(K_n) = n**(n-2)` |
| 481 | `3a6e7be5` | `Rule` | `Walk-regular and distance matrices` | `distance matrix D of a tree on n vertices has det D = (-1)**(n-1)(n-1) 2**(n-2) (Graham-Pollak), independent of the tree; inverse D**-1 = -L/2 + tau tau**T/(2(n-1)) (Graham-Lovasz)` |
| 482 | `d4c713f1` | `Rule` | `Graham-Pollak theorem` | `the complete graph K_n cannot be partitioned into fewer than n-1 complete bipartite subgraphs; proved by rank of the distance matrix (inertia: exactly one positive eigenvalue and n-1 negative)` |
| 483 | `e2bd0eb2` | `Rule` | `Effective resistance matrix and Laplacian pseudoinverse` | `R_ij = L+_ii + L+_jj - 2 L+_ij, a squared Euclidean distance matrix; Kirchhoff index Kf(G) = n tr(L+) = n sum_(i>=2) 1/lambda_i` |
| 484 | `0f8c90fc` | `Rule` | `Perron-Frobenius for nonnegative irreducible matrices` | `spectral radius rho is a simple eigenvalue with positive eigenvector, any other eigenvalue has modulus at most rho; the number of eigenvalues of modulus rho equals the index of imprimitivity h (the gcd of cycle lengths of the digraph)` |
| 485 | `e3eb5c46` | `Rule` | `Primitive matrices` | `nonnegative A is primitive iff A**k > 0 for some k; Wielandt's bound: the exponent is at most (n-1)**2+1, attained by the Wielandt matrix with a cycle of length n and a chord of length n-1` |
| 486 | `e6f4ef08` | `Rule` | `Wielandt exponent` | `the smallest k with A**k positive for primitive A is at most n**2-2n+2 = (n-1)**2+1; for digraphs with shortest cycle length s it is at most n + s(n-2) (Heap-Lynn, Dulmage-Mendelsohn)` |
| 487 | `081bb74a` | `Rule` | `Integer matrix eigenvalues` | `Eigenvalues of integer matrices are algebraic integers; the eigenvalues of a symmetric integer matrix are real algebraic integers with all conjugates real; adjacency eigenvalues of regular graph include degree k with multiplicity equal the number of components` |
| 488 | `9c39fcee` | `Rule` | `Interlacing and Courant-Fischer for graph matrices` | `deleting a vertex interlaces eigenvalues of A; Cauchy interlacing gives lambda_(i+1)(A) <= lambda_i(B) <= lambda_i(A) for principal submatrix B of order n-1; applied to bound independence and chromatic numbers (Hoffman bounds, graph-theory)` |
| 489 | `151adb18` | `Rule` | `Hoffman bound` | `chi(G) >= 1 - lambda_max/lambda_min and alpha(G) <= n (-lambda_min)/(lambda_max - lambda_min) for regular graphs (graph-theory); proved by interlacing on the adjacency matrix` |
| 490 | `0575a2d5` | `Rule` | `Circulant graphs` | `the adjacency matrix of a circulant graph with connection set S in Z_n has eigenvalues sum_(s in S) omega**(jk s), real since S = -S; cycle C_n has 2 cos(2 pi j/n), complete graph K_n has n-1 once and -1 (n-1) times, hypercube Q_d has d-2k with multiplicity binomial(d,k)` |
| 491 | `461975a0` | `Rule` | `Cayley graphs of abelian groups` | `adjacency eigenvalues are character sums chi(S) = sum_(s in S) chi(s); Cayley graphs on Z_2**d diagonalized by the Walsh-Hadamard matrix` |
| 492 | `215d462e` | `Rule` | `Paley graph adjacency` | `A = (Q+J-I)/2 with Q the Jacobsthal matrix gives a strongly regular graph srg(q,(q-1)/2,(q-5)/4,(q-1)/4) for q=1 mod 4 with eigenvalues (q-1)/2, (-1 +- sqrt q)/2` |
| 493 | `4570d042` | `Rule` | `Strongly regular graph matrix identity` | `A**2 = k I + lambda A + mu (J-I-A), eigenvalues k and the roots of x**2 - (lambda-mu) x - (k-mu) = 0 (graph-theory for tables)` |
| 494 | `a3f1f8ab` | `Rule` | `Kronecker product spectrum` | `eigenvalues of A tensor B are products lambda_i mu_j; of the Cartesian product graph adjacency A tensor I + I tensor B are sums; the Hamming and torus graphs use this rule` |
| 495 | `92be27c7` | `Rule` | `Complement and line graph spectrum` | `A(complement) = J - I - A; for regular G of degree k the eigenvalues are n-k-1 and -1-lambda_i; line graph adjacency = N**T N - 2I with eigenvalues lambda_i + k - 2 and -2 of multiplicity m-n (regular case)` |
| 496 | `f8256f59` | `Rule` | `Matrix representations over GF(2) for graph isomorphism and cut spaces` | `cycle space = kernel of the incidence matrix N over GF(2) of dimension m-n+c; cut space = row space of dimension n-c; the two are orthogonal complements` |
| 497 | `42db94f4` | `Rule` | `Adjacency matrix power and Cayley-Hamilton` | `the minimal polynomial degree of A is at least diam(G)+1; the number of distinct eigenvalues of a connected graph exceeds its diameter` |


#### P04.C04 Permutation Group Matrices and Representations  (leaves 498..503, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 498 | `036654b3` | `Rule` | `Orthogonality of characters` | `sum_(g in G) chi_i(g) conj(chi_j(g)) = \|G\| delta_ij and sum_i chi_i(g) conj(chi_i(h)) = \|C_G(g)\| if g,h are conjugate (else 0); equivalently the scaled character table is a unitary matrix` |
| 499 | `506a1612` | `Rule` | `Regular representation matrices` | `for finite group G the matrices R(g) = (delta_(x,gy)) are permutation matrices; the group algebra decomposes into blocks of size d_chi by Artin-Wedderburn` |
| 500 | `64fa802e` | `Rule` | `Schur orthogonality and Fourier on finite groups` | `the matrix with entries sqrt(d_rho/\|G\|) rho_ij(g) (all irreducible unitary representations) is unitary; its cost via FFT on abelian groups is O(\|G\| log \|G\|) (see transforms)` |
| 501 | `18d9e4df` | `Rule` | `Symmetric group representations` | `the permutation matrix representation of S_n decomposes as trivial plus standard (dimension n-1); S_n has p(n) irreducible representations, dimensions given by the hook length formula f**lambda = n!/prod hooks` |
| 502 | `7cb52440` | `Rule` | `Hook length formula` | `dimension of the S_n irreducible indexed by lambda equals n!/prod_(cells) h(c), counted by standard Young tableaux; sum_lambda (f**lambda)**2 = n! (RSK correspondence)` |
| 503 | `45eb640f` | `Rule` | `Permanent and determinant of group matrices` | `the group determinant factors over irreducible characters (Frobenius); the group permanent has no simple factorization` |


### Part P05 — TROPICAL, BOOLEAN AND SEMIRING MATRIX ALGEBRA  (leaves 504..551)


#### P05.C01 Semiring Matrix Basics  (leaves 504..517, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 504 | `c844f975` | `Rule` | `Semiring` | `(S,+,x,0,1) with + commutative monoid, x monoid, distributive, 0 annihilating; matrices M_n(S) form a semiring under the usual product (AB)_ij = sum_k a_ik x b_kj; invertible elements exist only as generalized permutation matrices over idempotent semirings` |
| 505 | `7033afe6` | `Rule` | `Boolean semiring B = ({0,1}, or, and)` | `Boolean matrix product (AB)_ij = or_k (a_ik and b_kj); the matrix of a relation, so AB is relation composition and A**k is the k-step reachability relation (sets-relations-functions)` |
| 506 | `4254e4ee` | `Rule` | `Boolean matrix product via integer product` | `C = A*B over Z then threshold (c_ij > 0); costs one integer matrix multiplication, O(n**omega) bit operations, with word-RAM bit-parallel O(n**3/w) classical` |
| 507 | `bb74349b` | `Rule` | `Warshall transitive closure` | `for k, i, j: a_ij = a_ij or (a_ik and a_kj) computes the reflexive-transitive closure in O(n**3) bit operations, O(n**3/w) with bit rows; same recurrence as Floyd-Warshall in the min-plus semiring` |
| 508 | `c97373ed` | `Rule` | `Transitive closure equals matrix multiplication (Fischer-Meyer 1971)` | `closure of a digraph on n vertices is computable in the time of Boolean matrix multiplication, and the converse holds up to constants` |
| 509 | `39bb42b9` | `Rule` | `Kleene star` | `A* = I + A + A**2 + ... in a closed semiring; satisfies A* = I + A A*, and A* = (I-A)**-1 in the real case; for Boolean A it is the reflexive transitive closure; for min-plus the all-pairs shortest-path matrix` |
| 510 | `8a6e2b7b` | `Rule` | `Algebraic path problem` | `in a closed semiring the solution of x = A x + b is A* b; instances: reachability (Boolean), shortest paths (min-plus), widest paths (max-min), most reliable paths (max-times), path counting (N), regular expressions of paths (Kleene algebra)` |
| 511 | `5b216f1a` | `Rule` | `Gauss-Jordan-Floyd-Warshall-Kleene` | `one O(n**3) elimination scheme computes A* over any closed semiring (Lehmann 1977, Tarjan 1981); the elimination order controls sparsity fill exactly as in sparse Gaussian elimination` |
| 512 | `321f4768` | `Rule` | `Boolean (Schein) rank` | `the least k with A = B C over the Boolean semiring, B n x k and C k x n; equals the biclique cover number of the bipartite graph of A; NP-hard to compute (Orlin 1977)` |
| 513 | `72892449` | `Rule` | `Boolean rank of J - I_n` | `equals the least k such that n <= binomial(k, floor(k/2)) (Sperner), e.g. n=6 needs k=4; this is the biclique cover of the crown graph` |
| 514 | `38aea89f` | `Rule` | `Boolean matrix semigroup` | `B_n has 2**(n**2) elements and group of units S_n; the numbers of idempotent matrices (A A = A) for n=1,2,3,4 are 2, 11, 123, 2360 (brute force)` |
| 515 | `96cd80b0` | `Rule` | `Kronecker and Boolean convolution` | `Boolean circulant matrices over the cyclic group correspond to subsets of Z_n; Boolean product of circulants is the sumset indicator (cyclic additive combinatorics)` |
| 516 | `7ce7c050` | `Rule` | `Index and period of a Boolean matrix` | `the powers A**k eventually become periodic; the index is at most (n-1)**2+1 and the period is the lcm of the cycle lengths in the strongly connected components (Wielandt bound for primitive A)` |
| 517 | `6b2e180f` | `Rule` | `Frobenius form of nonnegative matrices` | `any square Boolean matrix is permutation-similar to a block upper triangular form with irreducible diagonal blocks (the strongly connected components, Tarjan, linear time O(n+m))` |


#### P05.C02 Min-Plus and Max-Plus Algebra  (leaves 518..542, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 518 | `d22c3b29` | `Rule` | `Tropical semiring` | `Tropical (min-plus) semiring T = (R union {inf}, min, +, inf, 0); max-plus semiring (R union {-inf}, max, +, -inf, 0); isomorphic by negation; Boolean and (min,max) fuzzy semirings are related by thresholding` |
| 519 | `74cadb8e` | `Rule` | `Min-plus matrix product` | `(A (x) B)_ij = min_k (a_ik + b_kj); the (i,j) entry of A**(k) (tropical power) is the shortest weight of a walk of exactly k edges from i to j; checked on a 3-vertex example (A (x) A = [[0,3,4],[3,0,1],[2,5,0]])` |
| 520 | `065115c7` | `Rule` | `All-pairs shortest paths via min-plus powers` | `if A has zero diagonal and no negative cycle then A**(n-1) (tropical) is the distance matrix; repeated squaring needs ceil(log2(n-1)) products: O(n**3 log n) naive, Floyd-Warshall O(n**3), Seidel (unweighted) O(n**omega log n)` |
| 521 | `a2638b7d` | `Rule` | `Min-plus product complexity` | `no truly subcubic algorithm known for arbitrary weights; best n**3/2**(Omega(sqrt(log n))) (Williams 2014, Chan-Williams derandomization); equivalent (subcubic) to all-pairs shortest paths, negative triangle and several other problems (Williams-Williams 2010, APSP-equivalence class)` |
| 522 | `6e0a8b95` | `Rule` | `Bounded-weight min-plus product` | `for integer entries in [0,M] it reduces to ordinary matrix multiplication by encoding a as x**a, cost O~(M n**omega) (Alon-Galil-Margalit, Yuster-Zwick); Zwick's bridging sets give directed APSP in about O(M**0.68 n**2.575)` |
| 523 | `435c8ed7` | `Rule` | `Tropical eigenvalue problem (max-plus)` | `for irreducible A, A (x) v = lambda (x) v has a unique eigenvalue lambda = maximum cycle mean = max over cycles of (weight)/(length); the eigenvectors are columns of the Kleene star of A - lambda` |
| 524 | `74525166` | `Rule` | `Maximum cycle mean algorithms` | `Karp O(nm) with the formula lambda = max_i min_k (D_n(i) - D_k(i))/(n-k); Howard policy iteration (fast in practice, observed near-linear iterations); Young-Tarjan-Orlin O(nm + n**2 log n)` |
| 525 | `d5ec4a03` | `Rule` | `Karp's theorem` | `lambda* = max_(v) min_(0<=k<n) (D_n(v)-D_k(v))/(n-k) with D_k(v) the maximum weight of walks of length k ending at v from a fixed source reaching all vertices` |
| 526 | `89b8b62b` | `Rule` | `Cyclicity theorem (Cohen et al. 1983)` | `for irreducible max-plus A with eigenvalue lambda, the sequence A**(k) / lambda**k is eventually periodic: A**(k+c) = lambda**c (x) A**k for k >= K, with c the cyclicity (lcm of critical-component cyclicities) and transient K bounded by O(n**2) times scaled constants` |
| 527 | `7cafa476` | `Rule` | `Transient of tropical powers` | `bounded by max(n**2, ...)-type bounds depending on the ratio of weight spread to the gap between critical and non-critical cycle means (Hartmann-Arguelles, Nachtigall, Charron-Bost et al.); can be large but finite` |
| 528 | `a301c8fd` | `Rule` | `Critical graph and eigenvectors` | `nodes and arcs on cycles of maximal mean form the critical graph; the eigenspace is spanned by one eigenvector per strongly connected component of the critical graph (a tropical convex cone)` |
| 529 | `a96107e2` | `Rule` | `Tropical linear systems` | `A (x) x = b over max-plus is solvable iff the greatest subsolution xbar_j = min_i (b_i - a_ij) satisfies A (x) xbar = b; the solution set is a tropical polytope (residuation)` |
| 530 | `25dda113` | `Rule` | `Tropical rank notions` | `Barvinok (min number of rank-1 terms), Kapranov (dimension via tropical hypersurface), Gondran-Minoux rank, Schein rank, tropical rank; for matrices over (R,max,+) these satisfy tropical <= Kapranov <= Barvinok and can all differ (Develin-Santos-Sturmfels 2005)` |
| 531 | `04aaa311` | `Rule` | `Tropical determinant (permanent)` | `tropical det of A = max_sigma sum_i a_(i,sigma(i)) = optimal assignment value; computed by the Hungarian algorithm in O(n**3); A is tropically singular iff the maximum is attained at least twice` |
| 532 | `19ef5e87` | `Rule` | `Tropical Cramer's rule (Richter-Gebert, Sturmfels, Theobald)` | `solution of a tropically nonsingular system given by tropical determinants of submatrices of the augmented matrix` |
| 533 | `a2f32438` | `Rule` | `Tropical Hankel/Toeplitz` | `min-plus convolution (c_k = min_(i+j=k)(a_i + b_j)) is the min-plus product of Toeplitz matrices; for convex sequences a,b it is computed in O(n) by merging slopes (Minkowski sum of epigraphs); general min-plus convolution has n**2/2**(Omega(sqrt(log n))) bound and subquadratic equivalence to other hard problems` |
| 534 | `ac95af01` | `Rule` | `Monge matrices` | `an n x n matrix with a_ij + a_kl <= a_il + a_kj for i<k, j<l; row minima are monotone; SMAWK finds all row minima in O(n) (Aggarwal-Klawe-Moran-Shor-Wilber); min-plus product of Monge matrices is Monge and computable in O(n**2) (Aggarwal et al., Tiskin)` |
| 535 | `67c8b760` | `Rule` | `Unit-Monge matrices and seaweed combing` | `the min-plus product of two unit-Monge (permutation-derived) matrices is computed in O(n log n) (Tiskin), used for semi-local longest common subsequence` |
| 536 | `27fd3dd1` | `Rule` | `Tropical matrix inversion` | `a matrix has a multiplicative inverse in the min-plus semiring iff it is a generalized permutation matrix (one finite entry per row and column), the units being weighted permutation matrices` |
| 537 | `34c3aaa7` | `Rule` | `Discrete event systems and scheduling` | `x(k+1) = A (x) x(k) in max-plus models timed event graphs (synchronization without choice), the growth rate of x(k) is the maximum cycle mean (cycle time of the system, Baccelli et al.)` |
| 538 | `67120d44` | `Rule` | `Floyd-Warshall in matrix form` | `d_ij^(k) = min(d_ij^(k-1), d_ik^(k-1)+d_kj^(k-1)); the same pattern gives Warshall (Boolean), widest path (max-min) and counting (N, A* = (I-A)**-1 on DAGs)` |
| 539 | `f335b6f7` | `Rule` | `Fuzzy and max-min matrices` | `(max, min) matrix powers stabilize after at most n-1 products; the closure is the widest-path (bottleneck) matrix, computed by maximum spanning tree` |
| 540 | `c25c7f71` | `Rule` | `Tropical Cayley-Hamilton (Izhakian-Rowen)` | `over the symmetrized max-plus semiring a matrix satisfies its tropical characteristic polynomial as a balance relation, not as an equality` |
| 541 | `7fd7f23b` | `Rule` | `Tropical Gauss-Jordan limits` | `because there are no additive inverses, Gaussian elimination does not apply; use Kleene star computations, assignment problems and residuation` |
| 542 | `dddb9602` | `Rule` | `Tropical Frobenius` | `in max-plus scalars (a (+) b)**(k) = a**(k) (+) b**(k), i.e. k max(a,b) = max(ka,kb), the analogue of the characteristic-p Frobenius identity; in an idempotent semiring a (+) a = a` |


#### P05.C03 Counts and Examples for Boolean and Tropical Matrices  (leaves 543..551, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 543 | `1e6f9229` | `Rule` | `Number of n x n Boolean matrices that are invertible over the Boolean semiring` | `n! (permutation matrices only)` |
| 544 | `1b7aa491` | `Rule` | `Number of Boolean n x n matrices of Boolean rank 1` | `(2**n-1)**2 (outer product of two nonzero vectors, distinct pairs give distinct matrices)` |
| 545 | `0e20beb7` | `Rule` | `Number of reflexive transitive (preorder) Boolean matrices on n labelled points` | `1, 4, 29, 355, 6942, 209527 for n=1..6 (standard enumeration of quasi-orders, sets-relations-functions)` |
| 546 | `5f398523` | `Rule` | `Number of acyclic digraph adjacency matrices (labelled DAGs)` | `1, 3, 25, 543, 29281, 3781503 for n=1..6 (Robinson/Stanley recurrence sum_(k=1..n)(-1)**(k-1) binomial(n,k) 2**(k(n-k)) a_(n-k)); n=4: 543` |
| 547 | `bea3c65e` | `Rule` | `Singular matrices over GF(2) of size n` | `2**(n**2) minus the invertible count; for n=2,3,4: 10, 344, 45376 (from the invertible counts 6, 168, 20160)` |
| 548 | `f5220ae7` | `Rule` | `Number of Boolean matrices with a given row-space or lattice-type structure` | `row-space lattices correspond to closure systems on n points (Moore families): 2, 7, 61, 2480, 1385552 for n=1..5 (Moore family counts, standard)` |
| 549 | `a8518482` | `Rule` | `Gale-Ryser theorem` | `a 0-1 matrix with row sums R=(r_1>=...>=r_m) and column sums S exists iff sum S = sum R and S is majorized by the conjugate partition R*` |
| 550 | `d260323a` | `Rule` | `Number of 0-1 matrices with all row and column sums 2 (2-regular bipartite multigraphs without parallel edges)` | `1, 0, 1, 6, 90, 2040 for n=0..5; with all sums 1 the count is n! (permutation matrices)` |
| 551 | `1fcd18f5` | `Rule` | `Number of labelled n x n 0-1 symmetric matrices with zero diagonal (labelled simple graphs)` | `2**(n(n-1)/2); symmetric 0-1 matrices with arbitrary diagonal: 2**(n(n+1)/2)` |


### Part P06 — ELIMINATION, OPERATION COUNTS AND GF(2) LINEAR ALGEBRA  (leaves 552..660)


#### P06.C01 Elimination Operation Counts  (leaves 552..587, 36 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 552 | `b07d0260` | `Rule` | `Gaussian elimination (LU without pivoting) on n x n` | `multiplications (n-1)n(2n-1)/6, divisions n(n-1)/2, subtractions (n-1)n(2n-1)/6; total multiplicative operations (n**3-n)/3 (instrumented for n=2..10)` |
| 553 | `5972fbcd` | `Rule` | `Forward and back substitution` | `each triangular solve costs n(n-1)/2 multiplications and n divisions (n(n+1)/2 total for the back solve), O(n**2); solving A x = b by LU costs (n**3-n)/3 + n**2 multiplicative operations` |
| 554 | `704b23f0` | `Rule` | `Gauss-Jordan elimination` | `about n**3/2 multiplications to reduce to the identity (50 percent more than LU); computing A**-1 by Gauss-Jordan on [A \| I] costs n**3 multiplications, by LU plus n triangular solves about n**3` |
| 555 | `2b87cc94` | `Rule` | `Cholesky for symmetric positive definite matrices` | `n**3/6 multiplications, n square roots, half the storage; for symmetric matrices over a field of odd characteristic LDL**T needs no square roots` |
| 556 | `8abef0cd` | `Rule` | `Operation count by method` | `LU 2n**3/3 flops, Cholesky n**3/3 flops, QR (Householder) 4n**3/3 flops, Gauss-Jordan inverse 2n**3 flops, Strassen multiplication about 4.7 n**2.807 flops` |
| 557 | `37e43d26` | `Rule` | `Partial pivoting growth factor` | `rho_n = max_ij,k \|a_ij^(k)\| / max_ij \|a_ij\| <= 2**(n-1) (Wilkinson 1961), attained by the matrix with 1 on the diagonal, -1 below the diagonal and 1 in the last column; typical growth is about n**(2/3) to n**(1/2) (Trefethen-Schreiber)` |
| 558 | `089bb3e1` | `Rule` | `Complete pivoting growth bound (Wilkinson 1961)` | `rho_n <= n**(1/2) (2 3**(1/2) 4**(1/3) ... n**(1/(n-1)))**(1/2), of size about n**(log(n)/4+1/2), far above the observed values` |
| 559 | `6d81d020` | `Rule` | `Cryer conjecture` | `for real matrices the complete pivoting growth factor is at most n (attained by Hadamard-type matrices for small n); false in general: Gould (1991) found growth 13.0205 at n=13 and larger-than-n examples up to n=16 (cited)` |
| 560 | `0a7a3b82` | `Rule` | `Backward error of Gaussian elimination in floating point` | `computed factors satisfy A + dA = L U with \|dA\| <= gamma_n \|\|L\|\| \|\|U\|\| and gamma_n = n u/(1-n u) (Higham); stable iff the growth factor is moderate` |
| 561 | `30642517` | `Rule` | `Condition number versus entries` | `Hilbert matrix kappa_2 grows like e**(3.5255 n); relative error of floating-point solve about kappa u; exact rational elimination is immune but costs bit complexity growth` |
| 562 | `38bf682d` | `Rule` | `Fraction-free elimination bit size` | `Bareiss entries are minors bounded by the Hadamard bound (sqrt(n) B)**k; total bit complexity O(n**5 log**2(nB)) classical, O~(n**(omega+1) log(nB)) with fast integer arithmetic` |
| 563 | `625d0578` | `Rule` | `Dixon p-adic lifting` | `solves A x = b over Q by computing C = A**-1 mod p once (O(n**3)) and iterating r_(i+1) = (r_i - A x_i)/p, x_i = C r_i mod p, then rational reconstruction; bit complexity O~(n**3 log(nB)), better than Bareiss by a factor n for dense systems` |
| 564 | `76cec08f` | `Rule` | `Rational reconstruction` | `from x mod M recover a/b with \|a\| <= N, b <= D, 2 N D < M by the extended Euclid algorithm on (M, x) (Wang 1981); unique when it exists` |
| 565 | `93ec0c5f` | `Rule` | `Hensel lifting of an inverse` | `Newton-Hensel iteration X_(k+1) = X_k (2 I - A X_k) doubles the precision (p**(2**k)) at each step; cost dominated by two matrix products at the working precision` |
| 566 | `199911ad` | `Rule` | `Chinese remaindering of linear systems` | `solve mod several primes then CRT then rational reconstruction; cost O~(n**3 * number_of_primes) and embarrassingly parallel` |
| 567 | `4f38ed09` | `Rule` | `Output-sensitive Smith and Hermite` | `Giesbrecht, Storjohann and Kaltofen-Villard algorithms compute the Smith form with O~(n**3) bit operations by preconditioning with random banded matrices, using modular rank computations for each candidate prime` |
| 568 | `b713ee7a` | `Rule` | `Rank-profile and echelon form` | `the leading-pivot (column) profile of a matrix is invariant under row operations and can be computed with PLE/PLUQ/CUP decompositions in O(m n r**(omega-2)) field operations (Jeannerod-Pernet-Storjohann)` |
| 569 | `8597e356` | `Rule` | `PLUQ decomposition` | `A = P L U Q with permutations P,Q, L unit lower trapezoidal, U upper trapezoidal; fast block-recursive algorithm (Ibarra-Moran-Hui) reduces rank-profile computation to matrix multiplication in O(n**omega)` |
| 570 | `521ab0d3` | `Rule` | `Matrix inversion equals matrix multiplication` | `Strassen's inversion formula via Schur complements gives A**-1 in O(M(n)) with M(n) the multiplication cost; determinants, rank and LU also reduce to M(n) (Bunch-Hopcroft)` |
| 571 | `e45b0225` | `Rule` | `Strassen's algorithm` | `7 multiplications and 18 additions for 2 x 2 blocks; recursion gives T(n)=7T(n/2)+18(n/2)**2, T(n) = O(n**(log2 7)); the Winograd variant uses 7 multiplications and 15 additions` |
| 572 | `4531517d` | `Rule` | `Strassen-Winograd count` | `with 15 additions per level, A(n) = 7 A(n/2) + 15 (n/2)**2 and total additions 5(7**k - 4**k) for n=2**k with base case 1 x 1` |
| 573 | `4c8cc684` | `Rule` | `Strassen crossover` | `practical cutoff to classical multiplication around n=64 to 512 depending on cache; Strassen is not numerically as accurate (error bound \|\|E\|\| = O(n**(log2 12)) u \|\|A\|\|\|\|B\|\|) but is acceptable for normwise stability (Higham)` |
| 574 | `e272d563` | `Rule` | `Winograd inner-product trick` | `ab_ij = sum_(k pairs) (a_(i,2k-1)+b_(2k,j))(a_(i,2k)+b_(2k-1,j)) - row correction - column correction halves the multiplications to n**3/2 at the cost of extra additions` |
| 575 | `e169d54e` | `Rule` | `Laderman 3 x 3 scheme` | `23 multiplications for 3 x 3 (vs 27 classical), giving exponent log3(23) = 2.854 (worse than Strassen); AlphaTensor/flip-graph searches found 47 multiplications for 4 x 4 over GF(2) (vs 49) and improved counts for some sizes (cited)` |
| 576 | `34182665` | `Rule` | `Matrix multiplication tensor rank` | `R(<2,2,2>) = 7 (Winograd, Hopcroft-Kerr), border rank 7; R(<3,3,3>) between 19 and 23; border rank and asymptotic rank govern omega via the Schonhage asymptotic sum inequality` |
| 577 | `f2b40326` | `Rule` | `Practical mult exponents` | `Coppersmith-Winograd-type algorithms have enormous constants and are galactic; Strassen-type (omega=2.807) and the Pan/Bini-type approximate-bilinear schemes are the only ones used in practice` |
| 578 | `9ea2f132` | `Rule` | `Karatsuba-style structured products` | `Toeplitz matrix-vector product in O(n log n), Vandermonde multiplication and inversion O(n log**2 n), Cauchy and Hankel analogues via displacement rank` |
| 579 | `302f8d41` | `Rule` | `Block elimination and Schur complement` | `[[A,B],[C,D]] with A nonsingular has det = det(A) det(D - C A**-1 B); inverse via Schur complement S = D - C A**-1 B with blocks A**-1 B and S**-1; determinant lemma det(A + u v**T) = det(A)(1 + v**T A**-1 u)` |
| 580 | `ba3238c7` | `Rule` | `Sherman-Morrison-Woodbury` | `(A + U C V)**-1 = A**-1 - A**-1 U (C**-1 + V A**-1 U)**-1 V A**-1; rank-k update of an inverse costs O(n**2 k); valid over any field and over rings when the intermediate matrices are invertible` |
| 581 | `a569eef9` | `Rule` | `Matrix determinant lemma` | `det(A + u v**T) = det A + v**T adj(A) u = det(A)(1 + v**T A**-1 u) for invertible A; maintaining A**-1 under a rank-one change costs O(n**2) by Sherman-Morrison` |
| 582 | `2f9c8ab8` | `Rule` | `Dynamic matrix inverse (Sankowski 2004)` | `single-entry updates in O(n**1.575) with queries in O(n**0.575), or O(n**2) updates with O(1) queries; supports dynamic rank, determinant and transitive closure` |
| 583 | `8d988558` | `Rule` | `Matching via determinants (Lovasz, Mucha-Sankowski, Harvey)` | `the Tutte matrix of a graph has det nonzero iff a perfect matching exists; random evaluation mod p detects perfect matchings with failure probability <= n/p (Schwartz-Zippel); rank of the Tutte matrix is twice the maximum matching size` |
| 584 | `504fe982` | `Rule` | `Tutte matrix and Edmonds matrix` | `skew-symmetric T_ij = x_ij, T_ji = -x_ij for edges; Pf(T)**2 = det(T) = sum over perfect matchings squared; the bipartite Edmonds matrix has det nonzero iff a bipartite perfect matching exists; a random modular evaluation is the Lovasz test` |
| 585 | `611bfe28` | `Rule` | `Mucha-Sankowski` | `maximum matching in O(n**omega) via random Tutte matrix elimination; Harvey O(n**omega) with simpler dynamic structure; maximum matching construction in O(n**omega) by inverting the Tutte matrix` |
| 586 | `e9979a08` | `Rule` | `Randomized rank of a matrix with entries in a large field` | `rank of a random linear compression (Kaltofen-Saunders, Wiedemann) equals rank with probability at least 1 - O(n**2/q); preconditioners (Toeplitz, diagonal) give generic rank profile` |
| 587 | `57d914ce` | `Rule` | `Schwartz-Zippel lemma` | `a nonzero polynomial of total degree d vanishes at a uniformly random point of S**k with probability at most d/\|S\|; applied to determinants (degree n) the failure probability is n/\|S\| for one random evaluation` |


#### P06.C02 GF(2) Linear Algebra and Bit-Packed Methods  (leaves 588..615, 28 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 588 | `d2aed116` | `Rule` | `Bit-packed representation` | `store each row of an n-column GF(2) matrix in ceil(n/64) 64-bit words; adding two rows costs ceil(n/64) xors; M4RI stores 64-bit-aligned packed rows with SSE2/AVX2 acceleration` |
| 589 | `3b1f661d` | `Rule` | `Gaussian elimination over GF(2)` | `O(n**3/w) word xors for n x n with word size w=64; each pivot row is added to about half of the remaining rows and each row addition costs ceil(n/w) word xors` |
| 590 | `983bfb90` | `Rule` | `Method of Four Russians for multiplication (M4RM, Arlazarov-Dinic-Kronrod-Faradzev 1970)` | `split the inner dimension into blocks of k columns of A, precompute all 2**k xor-combinations of the matching k rows of B in 2**k steps (Gray code, one xor each), then each row of A adds one table row per block; cost O(n**3/(w log n)) with k about log2 n` |
| 591 | `f63a69ad` | `Rule` | `M4RM operation count` | `table construction n/k blocks x 2**k rows x n/w words plus n x n/k lookups x n/w words; k about log2(n) - log2(log2 n) minimizes it, giving about n**3/(w log2 n) word operations (for n=64000 k=8 is typical in M4RI)` |
| 592 | `7fb8d7ac` | `Rule` | `Method of Four Russians for inversion and elimination (M4RI, Albrecht-Bard-Hart 2010)` | `PLE/PLUQ with k-bit pivot batches and precomputed combination tables; Gray code order lets each table row be built with one row xor; cost O(n**3/ log n) bit operations with word parallelism n**3/(w log n)` |
| 593 | `e63ad729` | `Rule` | `Gray code table` | `enumerating all 2**k combinations with consecutive codes differing in one bit (binary reflected Gray code g(i) = i xor (i >> 1)) builds the table with one row addition per entry` |
| 594 | `d05b866c` | `Rule` | `GF(2) rank of random matrices: P(random n x n matrix over GF(2) invertible) = prod_(i=1..n)(1-2**-i)` | `0.2887880951; the expected corank tends to 0.8502 (computed from the limiting corank distribution) and the expected kernel size to 2` |
| 595 | `96028ab7` | `Rule` | `Number of random bits to span` | `n+k random vectors over GF(2) are linearly spanning GF(2)**n with probability at least 1 - 2**-k; hence sampling n+20 vectors guarantees full rank with failure probability below 10**-6` |
| 596 | `fcccb0cc` | `Rule` | `Block Lanczos over GF(2) (Montgomery 1995)` | `uses 64 vectors at a time (a machine word) to solve x A = 0 for symmetric n x n sparse matrices with about n/(w-0.76) iterations, each costing one sparse product by A and A**T plus O(n w**2) work; failure probability small` |
| 597 | `9ebf54a6` | `Rule` | `Block Wiedemann over GF(2) (Coppersmith 1994)` | `m,n projection blocks shorten the Krylov sequence to about N/m + N/n terms, the matrix recurrence is found by block Berlekamp-Massey, and the n sequences are computed in parallel; used in the RSA-768 factorization and large discrete-logarithm computations` |
| 598 | `809dc11e` | `Rule` | `Wiedemann algorithm` | `for a black-box matrix A over GF(q), compute the minimal polynomial of the Krylov sequence u**T A**i v by Berlekamp-Massey from 2n terms, solving A x = b with 2n black-box products and O(n**2) extra field operations; the preconditioner or an extension field ensures randomness` |
| 599 | `164f4490` | `Rule` | `Lanczos over finite fields breaks down when a vector becomes self-orthogonal (v**T A v = 0) because the bilinear form is not positive definite; remedies` | `block versions, look-ahead, random preconditioners` |
| 600 | `6482c705` | `Rule` | `Krylov/Wiedemann costs` | `sparse matrix with nnz nonzeros: O(n * nnz) field operations and O(n) memory for solving A x = b, versus O(n**3) and O(n**2) memory dense; for n=10**6 and 100 nonzeros per row Wiedemann needs about 2*10**14 operations` |
| 601 | `6cd905c2` | `Rule` | `Structured Gaussian elimination` | `eliminate columns of weight 1, then weight 2, merging rows (Markowitz-style) to reduce a sparse GF(2) system to a smaller denser one; typical reduction from millions of columns to hundreds of thousands in NFS` |
| 602 | `c46b0205` | `Rule` | `Sparse matrix storage` | `CSR/CSC store nnz entries and index arrays; over GF(2) store only column indices per row; matrix-vector product costs nnz xors with random access pattern, bound by memory bandwidth` |
| 603 | `4eacce19` | `Rule` | `Linear algebra step of the number field sieve` | `block Wiedemann/Lanczos on a sparse GF(2) matrix of dimension about 1.9*10**8 for RSA-768 (cited); cost O(n * nnz) bit operations with n the dimension` |
| 604 | `26e0a99b` | `Rule` | `Wiedemann failure modes` | `the minimal polynomial of the projected sequence can be a proper divisor of the minimal polynomial of A with probability about (deg)/q; extend field, use block, or re-randomize` |
| 605 | `3927b1e4` | `Rule` | `Bit-sliced GF(2**m) matrices` | `matrices over GF(2**k) are stored as k bit planes or via lookup tables (log/antilog) per element; M4RIE extends the Four Russians method to GF(2**e) for e<=16 using Newton-John tables` |
| 606 | `28fb935b` | `Rule` | `Gray code order for combination enumeration of null-space vectors` | `iterating all 2**d vectors of a d-dimensional kernel costs one xor per vector, used to brute force low-weight codewords and Lights Out solutions` |
| 607 | `2d39079d` | `Rule` | `Syndrome matrix mod 2` | `for a parity-check matrix H (r x n), the number of solutions to H x = s is 2**(n-rank H) or 0; the number of codewords is 2**(n-rank H) (coding-crypto)` |
| 608 | `f2e719c3` | `Rule` | `Permanent mod 2` | `perm(A) = det(A) mod 2, so the parity of the number of perfect matchings of a bipartite graph is computed in O(n**omega); for odd primes p the permanent mod p is complete for the class Mod_p P (Valiant)` |
| 609 | `0fa01aeb` | `Rule` | `Determinant mod 2 via XOR basis` | `for a set of n vectors of n bits, Gaussian elimination with a basis table (XOR basis, 'linear basis') inserts each vector in O(n) word operations with the highest-bit pivot trick, giving O(n**2 * n/w) overall` |
| 610 | `87d5040a` | `Rule` | `Linear independence of Boolean function monomials` | `the 2**n ANF monomials are a basis for GF(2)-valued functions; the Moebius/Walsh-type transform matrix [[1,0],[1,1]]**(tensor n) is its own inverse over GF(2) (boolean-algebra)` |
| 611 | `df0d0ba9` | `Rule` | `Walsh-Hadamard transform` | `H(x,y) = (-1)**(<x,y>) is an integer matrix with H**2 = 2**m I (inverse H/2**m); the Reed-Muller code generators are rows of the Moebius-type [[1,0],[1,1]]**(tensor m) construction (coding-crypto)` |
| 612 | `9f62df0d` | `Rule` | `Rank of Sylvester-type Hadamard matrix over GF(2)` | `after mapping +-1 to 0/1, the matrix of inner-product bits <x,y> mod 2 for x,y in GF(2)**m has rank m over GF(2) (a linear function of x for each y), while its integer rank is 2**m` |
| 613 | `13c2a070` | `Rule` | `2-rank of Sylvester Hadamard matrices` | `the 0-1 matrix (J-H)/2 with entries <x,y> mod 2 has GF(2)-rank m for order 2**m, and rank m+1 once the all-ones row is included; in general the 2-rank of a Hadamard matrix of order n is at most n/2+1` |
| 614 | `0fb4aa14` | `Rule` | `Adjacency matrix over GF(2)` | `a symmetric matrix with zero diagonal is alternating, and an alternating matrix over any field has even rank; hence the GF(2)-rank of the adjacency matrix of a loopless graph is even` |
| 615 | `f2ce4b72` | `Rule` | `Isomorphism-invariant` | `the rank over GF(2) of A(G)+I (Lights Out matrix) and the dimension of the null space are graph invariants computable in O(n**omega)` |


#### P06.C03 Dense Bit and Word-Operation Estimates  (leaves 616..660, 45 leaves)

| ord | key | kind | expression | Count or estimate |
|---:|:---|:---|:---|:---|
| | | | **Instrumented LU without pivoting (multiplications, divisions, subtractions)** | |
| 616 | `745257d0` | `Row` | `LU of n x n, n=2` | `1 mult, 1 div, 1 sub; mult+div = (n**3-n)/3 = 2` |
| 617 | `75525963` | `Row` | `LU of n x n, n=3` | `5 mult, 3 div, 5 sub; mult+div = (n**3-n)/3 = 8` |
| 618 | `7a526142` | `Row` | `LU of n x n, n=4` | `14 mult, 6 div, 14 sub; mult+div = (n**3-n)/3 = 20` |
| 619 | `7b5262d5` | `Row` | `LU of n x n, n=5` | `30 mult, 10 div, 30 sub; mult+div = (n**3-n)/3 = 40` |
| 620 | `78525e1c` | `Row` | `LU of n x n, n=6` | `55 mult, 15 div, 55 sub; mult+div = (n**3-n)/3 = 70` |
| 621 | `79525faf` | `Row` | `LU of n x n, n=7` | `91 mult, 21 div, 91 sub; mult+div = (n**3-n)/3 = 112` |
| 622 | `7e52678e` | `Row` | `LU of n x n, n=8` | `140 mult, 28 div, 140 sub; mult+div = (n**3-n)/3 = 168` |
| 623 | `7f526921` | `Row` | `LU of n x n, n=9` | `204 mult, 36 div, 204 sub; mult+div = (n**3-n)/3 = 240` |
| 624 | `8fa7f73b` | `Row` | `LU of n x n, n=10` | `285 mult, 45 div, 285 sub; mult+div = (n**3-n)/3 = 330` |
| | | | **Bareiss fraction-free elimination (instrumented)** | |
| 625 | `bd8ca953` | `Row` | `Bareiss n=2` | `2 multiplications, 1 exact divisions (= 2 and 1 times (n-1)n(2n-1)/6)` |
| 626 | `bc8ca7c0` | `Row` | `Bareiss n=3` | `10 multiplications, 5 exact divisions (= 2 and 1 times (n-1)n(2n-1)/6)` |
| 627 | `c38cb2c5` | `Row` | `Bareiss n=4` | `28 multiplications, 14 exact divisions (= 2 and 1 times (n-1)n(2n-1)/6)` |
| 628 | `c28cb132` | `Row` | `Bareiss n=5` | `60 multiplications, 30 exact divisions (= 2 and 1 times (n-1)n(2n-1)/6)` |
| 629 | `c18caf9f` | `Row` | `Bareiss n=6` | `110 multiplications, 55 exact divisions (= 2 and 1 times (n-1)n(2n-1)/6)` |
| 630 | `c08cae0c` | `Row` | `Bareiss n=7` | `182 multiplications, 91 exact divisions (= 2 and 1 times (n-1)n(2n-1)/6)` |
| 631 | `c78cb911` | `Row` | `Bareiss n=8` | `280 multiplications, 140 exact divisions (= 2 and 1 times (n-1)n(2n-1)/6)` |
| | | | **Dense LU flop estimates 2n**3/3 (real arithmetic)** | |
| 632 | `afa0c1e7` | `Row` | `n=100` | `6.667e+05 flops` |
| 633 | `51112575` | `Row` | `n=1000` | `6.667e+08 flops` |
| 634 | `e2fdab9f` | `Row` | `n=10000` | `6.667e+11 flops` |
| 635 | `0455447d` | `Row` | `n=100000` | `6.667e+14 flops` |
| | | | **Dense GF(2) storage and word-op estimates (64-bit words)** | |
| 636 | `51112575` | `Row` | `n=1000` | `0.1192 MiB storage; classical product n**3/64 = 1.562e+07 word ops; elimination about n**3/(3*64) = 5.208e+06 word xors` |
| 637 | `e2fdab9f` | `Row` | `n=10000` | `11.92 MiB storage; classical product n**3/64 = 1.562e+10 word ops; elimination about n**3/(3*64) = 5.208e+09 word xors` |
| 638 | `0455447d` | `Row` | `n=100000` | `1192 MiB storage; classical product n**3/64 = 1.562e+13 word ops; elimination about n**3/(3*64) = 5.208e+12 word xors` |
| 639 | `1f3a8537` | `Row` | `n=1000000` | `1.192e+05 MiB storage; classical product n**3/64 = 1.562e+16 word ops; elimination about n**3/(3*64) = 5.208e+15 word xors` |
| | | | **Matrix multiplication exponent omega (best known upper bounds, published)** | |
| 640 | `5d5ed62e` | `Row` | `classical` | `omega <= 3` |
| 641 | `7782cb65` | `Row` | `Strassen 1969` | `omega <= log2(7) = 2.8074` |
| 642 | `0d452f3d` | `Row` | `Pan 1978` | `omega <= 2.7952` |
| 643 | `db721d17` | `Row` | `Bini-Capovani-Romani-Lotti 1979` | `omega <= 2.7799` |
| 644 | `cb38c306` | `Row` | `Schonhage 1981` | `omega <= 2.522` |
| 645 | `6f94f8f0` | `Row` | `Coppersmith-Winograd 1981` | `omega <= 2.496` |
| 646 | `7873c26e` | `Row` | `Strassen 1986` | `omega <= 2.4785` |
| 647 | `8a92e4da` | `Row` | `Coppersmith-Winograd 1990` | `omega <= 2.3755` |
| 648 | `53b00c12` | `Row` | `Stothers 2010` | `omega <= 2.3737` |
| 649 | `8e540bf6` | `Row` | `Vassilevska Williams 2012` | `omega <= 2.3729` |
| 650 | `f5ade365` | `Row` | `Le Gall 2014` | `omega <= 2.3728639` |
| 651 | `0d1fb302` | `Row` | `Alman-Vassilevska Williams 2021` | `omega <= 2.3728596` |
| 652 | `ceec62d8` | `Row` | `Duan-Wu-Zhou 2023` | `omega <= 2.371866` |
| 653 | `1ae2d360` | `Row` | `Williams-Xu-Xu-Zhou 2024` | `omega <= 2.371552` |
| 654 | `c4d274e2` | `Row` | `Alman-Duan-Vassilevska Williams-Xu-Xu-Zhou 2024 (SODA 2025)` | `omega <= 2.371339` |
| | | | **Recursive Strassen addition counts (n=2**k, 18 additions per level, classical base)** | |
| 655 | `de4bc66f` | `Row` | `n=2 (full recursion to 1 x 1)` | `7 multiplications, 18 additions (6(7**k-4**k))` |
| 656 | `d7370c95` | `Row` | `n=4 (full recursion to 1 x 1)` | `49 multiplications, 198 additions (6(7**k-4**k))` |
| 657 | `9b8588a9` | `Row` | `n=8 (full recursion to 1 x 1)` | `343 multiplications, 1674 additions (6(7**k-4**k))` |
| 658 | `f348fabe` | `Row` | `n=16 (full recursion to 1 x 1)` | `2401 multiplications, 12870 additions (6(7**k-4**k))` |
| 659 | `ec982270` | `Row` | `n=32 (full recursion to 1 x 1)` | `16807 multiplications, 94698 additions (6(7**k-4**k))` |
| 660 | `f6965963` | `Row` | `n=64 (full recursion to 1 x 1)` | `117649 multiplications, 681318 additions (6(7**k-4**k))` |


### Part P07 — MATRICES OVER RINGS, MODULES AND DISCRETE STRUCTURES  (leaves 661..707)


#### P07.C01 Matrices over Rings Z_m and Local Rings  (leaves 661..675, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 661 | `6772ddfa` | `Rule` | `Chinese remainder for matrices` | `M_n(Z_m) is isomorphic to the product of M_n(Z_(p_i**e_i)) over the prime-power factorization of m; invertibility and rank questions reduce to prime powers` |
| 662 | `98b66d9e` | `Rule` | `Invertible matrices modulo m` | `\|GL(n,Z_m)\| = m**(n**2) prod_(p \| m) prod_(i=1..n)(1-p**-i); for m=p**e it equals p**((e-1)n**2) \|GL(n,p)\|` |
| 663 | `559b0019` | `Rule` | `Reduction map kernel: Reduction map GL(n,Z_(p**e))` | `GL(n,Z_(p**(e-1))) is surjective with kernel the group of matrices I + p**(e-1) M of order p**(n**2) for e>=2; this gives the order formula and the structure of the p-Sylow subgroup` |
| 664 | `d4cf2fb8` | `Rule` | `Order of SL(n,Z_m)` | `\|GL(n,Z_m)\|/phi(m), since the determinant maps GL(n,Z_m) onto the unit group Z_m**; in particular \|SL(2,Z_m)\| = m**3 prod_(p \| m)(1-p**-2)` |
| 665 | `08294e16` | `Rule` | `Congruence subgroups: Gamma(m) = ker(SL(2,Z)` | `SL(2,Z_m)) has index m**3 prod_(p \| m)(1-p**-2) in SL(2,Z) and the quotient is SL(2,Z_m); the index of Gamma_0(m) is m prod_(p \| m)(1+1/p)` |
| 666 | `2c622c91` | `Rule` | `Strong approximation: SL(n,Z)` | `SL(n,Z_m) is surjective for every m and n>=2; this is the mod-m reduction used for random unimodular matrices` |
| 667 | `eb511737` | `Rule` | `Local ring invariants` | `over a local principal ideal ring (Z_(p**e), k[x]/(x**e)) every matrix has Smith form diag(p**a_1,...,p**a_r) with 0<=a_1<=...<=a_r<=e; the number of matrices with given type is a polynomial in p` |
| 668 | `7bef085c` | `Rule` | `Cohen-Lenstra distribution` | `the cokernel of a large random square matrix over Z_p is a random finite abelian p-group G with probability prod_(i>=1)(1-p**-i)/\|Aut G\|; the probability that the cokernel is trivial equals the invertibility probability prod(1-p**-i)` |
| 669 | `6beed4c8` | `Rule` | `Cohen-Lenstra rank law` | `the p-rank k of the cokernel of a large random matrix over Z_p has probability p**(-k**2) prod_(i>=1)(1-p**-i) / prod_(i=1..k)(1-p**-i)**2, the same as the corank law over GF(p)` |
| 670 | `3245ec91` | `Rule` | `Probability that a random integer matrix has det zero or cokernel with given structure` | `random n x n integer matrices with entries uniform in [-N,N] have P(det nonzero)->1; the distribution of coker prime parts follows Cohen-Lenstra as N->inf (Wood 2019)` |
| 671 | `8274602c` | `Rule` | `Sandpile groups of random graphs (Clancy-Kaplan-Leake-Payne-Wood)` | `the p-parts of the cokernel of the Laplacian of G(n,1/2) follow a distribution built from symmetric pairings, not the plain Cohen-Lenstra law` |
| 672 | `87313a88` | `Rule` | `Probability of singularity of random 0-1 or +-1 matrices` | `Komlos (1967) o(1); Kahn-Komlos-Szemeredi: at most 0.999**n; Tikhomirov 2020: (1/2 + o(1))**n for +-1 matrices, matching the obvious lower bound from two equal rows or columns` |
| 673 | `0b7a619c` | `Rule` | `Singularity of random matrices mod 2` | `over GF(2) the probability of singularity tends to 1 - 0.2888 = 0.7112, while over Z the singularity probability decays exponentially in n` |
| 674 | `a6c8baf0` | `Rule` | `Smith normal form of Hadamard matrices` | `since H H**T = n I, n H**-1 = H**T is integral, hence every invariant factor of a Hadamard matrix of order n divides n` |
| 675 | `92e09b7d` | `Rule` | `Smith normal form of Sylvester Hadamard matrices` | `the elementary divisors of H_(2**m) are 2**k with multiplicity binomial(m,k), k=0..m (checked for m=2: 1,2,2,4 and m=3: 1,2,2,2,4,4,4,8)` |


#### P07.C02 Modules, Fitting Ideals and Presentations  (leaves 676..693, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 676 | `1d903682` | `Rule` | `Fitting ideals` | `Fitt_k(M) of a finitely presented module with presentation matrix A is generated by the (n-k) x (n-k) minors of A; for Z-modules Fitt_0 = (order) for finite modules` |
| 677 | `94bc5951` | `Rule` | `Module presentation` | `a finitely generated module over a PID is Z**f + torsion, with torsion given by the invariant factors; presentation matrix reduces by unimodular row and column operations to Smith form` |
| 678 | `b82bcfe6` | `Rule` | `Cokernel of the map Z**n -> Z**n given by a matrix with det d` | `\|coker\| = \|d\|; the dual cokernel (transpose) is isomorphic in structure (same Smith form)` |
| 679 | `bdbd9b20` | `Rule` | `Group orders from matrix counts` | `\|PSL(2,5)\| = 60, \|PSL(2,7)\| = 168 = \|GL(3,2)\|, \|PSL(3,4)\| = 20160 = \|GL(4,2)\| (equal orders; GL(4,2) = A_8 but PSL(3,4) is not isomorphic to A_8)` |
| 680 | `30cd1b6b` | `Rule` | `Exceptional isomorphisms from matrix groups` | `GL(4,2) = A_8, GL(3,2) = PSL(2,7), SL(2,4) = PSL(2,5) = A_5 (order 60), PSL(2,9) = A_6` |
| 681 | `9bb9c960` | `Rule` | `Counting solutions over Z_m` | `the system A x = b (x in Z_m**n) has either no solution or exactly prod_(i=1..n) gcd(d_i, m) solutions, with d_i the Smith invariants of A (d_i = 0 for i>r gives factor m)` |
| 682 | `9285bfdc` | `Rule` | `Zeros of nondegenerate quadratic forms over GF(q)` | `n=2m+1 variables: q**(2m); n=2m variables: q**(2m-1) + epsilon (q**m - q**(m-1)) with epsilon = +1 (hyperbolic) or -1 (elliptic)` |
| 683 | `ec48b1f8` | `Rule` | `Quadratic forms over GF(2)` | `a nondegenerate quadratic form on GF(2)**(2m) has Arf invariant 0 or 1; the number of zeros is 2**(2m-1) + 2**(m-1) or 2**(2m-1) - 2**(m-1); the bilinear polar form is alternating` |
| 684 | `a1a358c4` | `Rule` | `Bilinear forms over finite fields` | `for odd q nondegenerate symmetric forms fall into two isometry classes by discriminant (square or nonsquare); \|O_(2m)^+(q)\| = 2 q**(m(m-1)) (q**m-1) prod_(i=1..m-1)(q**(2i)-1)` |
| 685 | `a28bd985` | `Rule` | `Lattice of subspaces` | `the subspace lattice L_n(q) has Moebius function mu(0,V) = (-1)**n q**(n(n-1)/2); the characteristic polynomial of the lattice is prod_(i=0..n-1)(x - q**i); the sum of Moebius values over intervals is zero` |
| 686 | `df7f0bc7` | `Rule` | `Flag counts` | `the number of complete flags of GF(q)**n is [n]_q!; the number of chains of subspaces with prescribed dimensions is a q-multinomial coefficient` |
| 687 | `bb37e206` | `Rule` | `Number of k-subspaces intersecting a fixed m-subspace trivially` | `q**(km) [n-m,k]_q; number of complements of a fixed m-subspace in GF(q)**n is q**(m(n-m))` |
| 688 | `9ef6a923` | `Rule` | `Spreads and partial spreads` | `a spread of GF(q)**(2k) is a partition into q**k + 1 subspaces of dimension k; exists (Desarguesian spread from GF(q**k)**2) for all q,k; relates to projective planes of order q**k` |
| 689 | `b8d4a45d` | `Rule` | `Singer cycles and difference sets` | `the points of PG(n-1,q) are the cosets of GF(q)* in GF(q**n)*, giving a cyclic Singer difference set with parameters ((q**n-1)/(q-1), (q**(n-1)-1)/(q-1), (q**(n-2)-1)/(q-1)); its incidence matrix is a circulant (coding-crypto, combinatorics)` |
| 690 | `993e1ea8` | `Rule` | `Incidence matrix of PG(2,q)` | `(q**2+q+1) x (q**2+q+1) 0-1 matrix N with N N**T = q I + J, det = (q+1) q**((q**2+q)/2), the case of a symmetric 2-design; for the Fano plane (q=2) det N = 24` |
| 691 | `c197b87d` | `Rule` | `Bruck-Ryser-Chowla theorem` | `if a projective plane of order n exists with n = 1 or 2 mod 4 then n is a sum of two squares; proof via rational congruence of N N**T = n I + J (matrix equation); rules out orders 6 and 14` |
| 692 | `4d52a547` | `Rule` | `Incidence matrices of designs` | `for a 2-(v,k,lambda) design N N**T = (r-lambda) I + lambda J, det(N N**T) = (r-lambda)**(v-1) (r+lambda(v-1)) = (r-lambda)**(v-1) r k; Fisher's inequality b >= v follows from the nonsingularity when r > lambda` |
| 693 | `9aed72a3` | `Rule` | `Hadamard 2-designs` | `a Hadamard matrix of order 4k gives a 2-(4k-1,2k-1,k-1) design (Paley/Hadamard design) by removing the normalizing row and column, so Hadamard and symmetric designs are equivalent objects` |


#### P07.C03 Linear Recurrences, LFSR and Companion Matrix Algebra  (leaves 694..707, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 694 | `53e2d579` | `Rule` | `Linear recurrence over GF(q)` | `s_(i+n) = c_(n-1) s_(i+n-1)+...+c_0 s_i is s_i = u A**i v with A the companion matrix; the sequence period divides the order of A in GL(n,q) and equals the order when the initial state is generic` |
| 695 | `0d998df2` | `Rule` | `LFSR maximal period` | `a recurrence with primitive characteristic polynomial of degree n over GF(2) has period 2**n-1 (maximal length sequence, m-sequence) for any nonzero seed; number of such polynomials phi(2**n-1)/n` |
| 696 | `667c91de` | `Rule` | `Berlekamp-Massey algorithm` | `finds the shortest LFSR generating a length-N sequence in O(N**2) field operations; the linear complexity profile of random sequences grows like N/2 with O(1) fluctuations` |
| 697 | `a7b13992` | `Rule` | `Linear complexity of periodic sequences` | `the linear complexity of a period-N sequence over GF(q) equals N - deg gcd(x**N - 1, S(x)) with S(x)=sum s_i x**i (Games-Chan for N=2**m: O(N) algorithm)` |
| 698 | `c2ff70d8` | `Rule` | `Companion matrix powers and fast computation` | `A**k via repeated squaring costs O(n**3 log k) naive, O(M(n) log k) fast, or O(n log n log k) by polynomial arithmetic x**k mod f(x) (Kitamasa); k-th term of a linear recurrence in O(n log n log k)` |
| 699 | `5256078f` | `Rule` | `Fiduccia algorithm (Kitamasa method)` | `compute x**k mod f(x) by binary exponentiation with polynomial multiplication mod f; gives the k-th term of an order-n recurrence in O(M(n) log k); the Bostan-Mori method is a variant with the same count` |
| 700 | `fd22a31d` | `Rule` | `Bostan-Mori: the k-th coefficient of P(x)/Q(x) by repeating Q(x)` | `Q(x)Q(-x) and halving k; cost O(M(n) log k) with a smaller constant than Kitamasa` |
| 701 | `29046b8c` | `Rule` | `Matrix of Fibonacci mod m` | `the Pisano period pi(m) is the order of Q in GL(2,Z_m); pi(2)=3, pi(10)=60, pi(p) divides p-1 if p = +-1 mod 5 and 2(p+1) if p = +-2 mod 5` |
| 702 | `0b0ce852` | `Rule` | `Transfer matrix method` | `a finite-state counting problem with transition matrix T has count_n = u**T T**n v, generating function u**T (I - x T)**-1 v rational with denominator det(I-xT) (graph-theory, recurrences-genfuncs)` |
| 703 | `6eb4a730` | `Rule` | `Perron eigenvalue of transfer matrices` | `growth rate of count_n is the spectral radius of an irreducible nonnegative T; number of closed walks of length n equals trace(T**n) = sum lambda_i**n` |
| 704 | `2f18da64` | `Rule` | `Subshift entropy` | `topological entropy of the subshift of finite type with matrix T is log(rho(T)); the golden mean shift has T=[[1,1],[1,0]] and entropy log((1+sqrt5)/2)` |
| 705 | `ce6024ec` | `Rule` | `De Bruijn matrices` | `the de Bruijn graph B(k,n) has adjacency matrix with eigenvalues k (once) and 0, so A**n = J (every pair is joined by exactly one walk of length n)` |
| 706 | `2a42e7bb` | `Rule` | `Cayley-Hamilton and linear recurrence of matrix powers` | `the entries of A**k satisfy the linear recurrence given by the characteristic polynomial chi_A, hence each entry sequence has linear complexity at most the degree of the minimal polynomial` |
| 707 | `0ee6fabd` | `Rule` | `Symmetric bilinear forms over GF(2)` | `a nondegenerate symmetric form is either alternating (even dimension) or isometric to the identity form (diagonalizable); the two cases are distinguished by whether all diagonal entries vanish` |


### Part P08 — COMPUTED REFERENCE TABLES  (leaves 708..910)


#### P08.C01 Computed Reference Tables  (leaves 708..910, 203 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Order of GL(n,q) for further q** | |
| 708 | `4a80e3c4` | `Row` | `GL(1,8)` | `7` |
| 709 | `6a8ea037` | `Row` | `GL(2,8)` | `3528` |
| 710 | `0f84e3e2` | `Row` | `GL(3,8)` | `115379712` |
| 711 | `ebc025ed` | `Row` | `GL(4,8)` | `241909719367680` |
| 712 | `e67e07c1` | `Row` | `GL(1,9)` | `8` |
| 713 | `8e91177a` | `Row` | `GL(2,9)` | `5760` |
| 714 | `eb826c9f` | `Row` | `GL(3,9)` | `339655680` |
| 715 | `bfc21f40` | `Row` | `GL(4,9)` | `1624314979123200` |
| 716 | `284e1558` | `Row` | `GL(1,11)` | `10` |
| 717 | `ba953db9` | `Row` | `GL(2,11)` | `13200` |
| 718 | `3c606c32` | `Row` | `GL(3,11)` | `2124276000` |
| 719 | `4fa720bb` | `Row` | `GL(4,11)` | `41393302251840000` |
| 720 | `cc490756` | `Row` | `GL(1,13)` | `12` |
| 721 | `be90c6d7` | `Row` | `GL(2,13)` | `26208` |
| 722 | `d865def4` | `Row` | `GL(3,13)` | `9726417792` |
| 723 | `5babb0cd` | `Row` | `GL(4,13)` | `610296923230525440` |
| | | | **Order of SL(2,q) and PSL(2,q)** | |
| 724 | `ad028369` | `Row` | `SL(2,2), PSL(2,2)` | `6, 6` |
| 725 | `bc904fd7` | `Row` | `SL(2,3), PSL(2,3)` | `24, 12` |
| 726 | `5bce5a81` | `Row` | `SL(2,4), PSL(2,4)` | `60, 60` |
| 727 | `51a11f9b` | `Row` | `SL(2,5), PSL(2,5)` | `120, 60` |
| 728 | `d6b2e7cf` | `Row` | `SL(2,7), PSL(2,7)` | `336, 168` |
| 729 | `a6fe0f99` | `Row` | `SL(2,8), PSL(2,8)` | `504, 504` |
| 730 | `c541ef8b` | `Row` | `SL(2,9), PSL(2,9)` | `720, 360` |
| 731 | `eca5d771` | `Row` | `SL(2,11), PSL(2,11)` | `1320, 660` |
| 732 | `c52f1129` | `Row` | `SL(2,13), PSL(2,13)` | `2184, 1092` |
| 733 | `a73cf8d5` | `Row` | `SL(2,16), PSL(2,16)` | `4080, 4080` |
| 734 | `2285fdf9` | `Row` | `SL(2,17), PSL(2,17)` | `4896, 2448` |
| 735 | `eee11ec1` | `Row` | `SL(2,19), PSL(2,19)` | `6840, 3420` |
| 736 | `4bfae231` | `Row` | `SL(2,23), PSL(2,23)` | `12144, 6072` |
| 737 | `6560f8ed` | `Row` | `SL(2,25), PSL(2,25)` | `15600, 7800` |
| 738 | `cb4d7409` | `Row` | `SL(2,27), PSL(2,27)` | `19656, 9828` |
| 739 | `7635758d` | `Row` | `SL(2,29), PSL(2,29)` | `24360, 12180` |
| 740 | `e4044ab9` | `Row` | `SL(2,31), PSL(2,31)` | `29760, 14880` |
| 741 | `3843e3f9` | `Row` | `SL(2,32), PSL(2,32)` | `32736, 32736` |
| | | | **Number of conjugacy classes of GL(n,q)** | |
| 742 | `ee8f5d7a` | `Row` | `GL(1,2)` | `1` |
| 743 | `867fc1c1` | `Row` | `GL(2,2)` | `3` |
| 744 | `8b9dabfc` | `Row` | `GL(3,2)` | `6` |
| 745 | `bfceeb33` | `Row` | `GL(4,2)` | `14` |
| 746 | `ca8ce637` | `Row` | `GL(1,3)` | `2` |
| 747 | `ea829dc4` | `Row` | `GL(2,3)` | `8` |
| 748 | `679b34b9` | `Row` | `GL(3,3)` | `24` |
| 749 | `e3d16276` | `Row` | `GL(4,3)` | `78` |
| 750 | `e28acd68` | `Row` | `GL(1,4)` | `3` |
| 751 | `e271480b` | `Row` | `GL(2,4)` | `15` |
| 752 | `e78f3246` | `Row` | `GL(3,4)` | `60` |
| 753 | `63dd64e9` | `Row` | `GL(4,4)` | `252` |
| 754 | `6e87d835` | `Row` | `GL(1,5)` | `4` |
| 755 | `0673bf4e` | `Row` | `GL(2,5)` | `24` |
| 756 | `838c5643` | `Row` | `GL(3,5)` | `120` |
| 757 | `c7e040ec` | `Row` | `GL(4,5)` | `620` |
| | | | **Gaussian binomials [n,k]_q for q=4 and q=5** | |
| 758 | `ee135357` | `Row` | `[2,k]_4, k=0..2` | `1, 5, 1` |
| 759 | `67757c5f` | `Row` | `[3,k]_4, k=0..3` | `1, 21, 21, 1` |
| 760 | `8af36fff` | `Row` | `[4,k]_4, k=0..4` | `1, 85, 357, 85, 1` |
| 761 | `17797c17` | `Row` | `[5,k]_4, k=0..5` | `1, 341, 5797, 5797, 341, 1` |
| 762 | `539415ba` | `Row` | `[2,k]_5, k=0..2` | `1, 6, 1` |
| 763 | `b1a135be` | `Row` | `[3,k]_5, k=0..3` | `1, 31, 31, 1` |
| 764 | `9118fa0e` | `Row` | `[4,k]_5, k=0..4` | `1, 156, 806, 156, 1` |
| 765 | `f039525a` | `Row` | `[5,k]_5, k=0..5` | `1, 781, 20306, 20306, 781, 1` |
| | | | **Maximal determinant of 0-1 matrices (A003432)** | |
| 766 | `7d235afc` | `Row` | `max det of n x n 0-1 matrix, n=1` | `1` |
| 767 | `80235fb5` | `Row` | `max det of n x n 0-1 matrix, n=2` | `1` |
| 768 | `7f235e22` | `Row` | `max det of n x n 0-1 matrix, n=3` | `2` |
| 769 | `7a235643` | `Row` | `max det of n x n 0-1 matrix, n=4` | `3` |
| 770 | `792354b0` | `Row` | `max det of n x n 0-1 matrix, n=5` | `5` |
| 771 | `7c235969` | `Row` | `max det of n x n 0-1 matrix, n=6` | `9` |
| 772 | `7b2357d6` | `Row` | `max det of n x n 0-1 matrix, n=7` | `32` |
| 773 | `86236927` | `Row` | `max det of n x n 0-1 matrix, n=8` | `56` |
| 774 | `85236794` | `Row` | `max det of n x n 0-1 matrix, n=9` | `144` |
| 775 | `caa7ef24` | `Row` | `max det of n x n 0-1 matrix, n=10` | `320` |
| 776 | `cba7f0b7` | `Row` | `max det of n x n 0-1 matrix, n=11` | `1458` |
| 777 | `cca7f24a` | `Row` | `max det of n x n 0-1 matrix, n=12` | `3645` |
| 778 | `cda7f3dd` | `Row` | `max det of n x n 0-1 matrix, n=13` | `9477` |
| | | | **Alternating sign matrices A_n = prod_(k=0..n-1)(3k+1)!/(n+k)!** | |
| 779 | `ca901588` | `Row` | `A_1` | `1` |
| 780 | `cd901a41` | `Row` | `A_2` | `2` |
| 781 | `cc9018ae` | `Row` | `A_3` | `7` |
| 782 | `cf901d67` | `Row` | `A_4` | `42` |
| 783 | `ce901bd4` | `Row` | `A_5` | `429` |
| 784 | `d190208d` | `Row` | `A_6` | `7436` |
| 785 | `d0901efa` | `Row` | `A_7` | `218348` |
| 786 | `c3900a83` | `Row` | `A_8` | `10850216` |
| 787 | `c29008f0` | `Row` | `A_9` | `911835460` |
| 788 | `98d230a8` | `Row` | `A_10` | `129534272700` |
| 789 | `99d2323b` | `Row` | `A_11` | `31095744852375` |
| 790 | `9ad233ce` | `Row` | `A_12` | `12611311859677500` |
| | | | **Domino tilings of the m x n rectangle (Kasteleyn product, rounded)** | |
| 791 | `b15cf1ff` | `Row` | `2 x 2` | `2` |
| 792 | `b05cf06c` | `Row` | `2 x 3` | `3` |
| 793 | `af5ceed9` | `Row` | `2 x 4` | `5` |
| 794 | `ae5ced46` | `Row` | `2 x 5` | `8` |
| 795 | `bb5d01bd` | `Row` | `2 x 8` | `34` |
| 796 | `50c5bb0e` | `Row` | `3 x 4` | `11` |
| 797 | `4ec5b7e8` | `Row` | `3 x 6` | `41` |
| 798 | `9da5acef` | `Row` | `4 x 4` | `36` |
| 799 | `9ca5ab5c` | `Row` | `4 x 5` | `95` |
| 800 | `9fa5b015` | `Row` | `4 x 6` | `281` |
| 801 | `c10db2ca` | `Row` | `5 x 6` | `1183` |
| 802 | `fb26d3cf` | `Row` | `6 x 6` | `6728` |
| 803 | `0126dd41` | `Row` | `6 x 8` | `167089` |
| 804 | `c514370f` | `Row` | `8 x 8` | `12988816` |
| | | | **Magic squares (nonnegative integer, all line sums r) H_3(r)=(r+1)(r+2)(r**2+3r+4)/8** | |
| 805 | `cdd56635` | `Row` | `H_3(1)` | `6` |
| 806 | `a5d2e8a6` | `Row` | `H_3(2)` | `21` |
| 807 | `c1d0d623` | `Row` | `H_3(3)` | `55` |
| 808 | `c9e22bdc` | `Row` | `H_3(4)` | `120` |
| 809 | `a5dfb499` | `Row` | `H_3(5)` | `231` |
| 810 | `4ddceb7a` | `Row` | `H_3(6)` | `406` |
| 811 | `29da7437` | `Row` | `H_3(7)` | `666` |
| 812 | `c1c40a30` | `Row` | `H_3(8)` | `1035` |
| | | | **Redheffer determinant = Mertens function** | |
| 813 | `85b9f27c` | `Row` | `det R_1 = M(1)` | `1` |
| 814 | `d3ff498c` | `Row` | `det R_2 = M(2)` | `0` |
| 815 | `c4f84b60` | `Row` | `det R_3 = M(3)` | `-1` |
| 816 | `3e65bbb8` | `Row` | `det R_4 = M(4)` | `-1` |
| 817 | `e0f553fc` | `Row` | `det R_5 = M(5)` | `-2` |
| 818 | `a3f065fc` | `Row` | `det R_6 = M(6)` | `-1` |
| 819 | `12d5ece8` | `Row` | `det R_7 = M(7)` | `-2` |
| 820 | `64ba6850` | `Row` | `det R_8 = M(8)` | `-2` |
| 821 | `937fa28c` | `Row` | `det R_9 = M(9)` | `-2` |
| 822 | `dc2175f2` | `Row` | `det R_10 = M(10)` | `-1` |
| 823 | `269c764c` | `Row` | `det R_11 = M(11)` | `-2` |
| 824 | `3d47bed6` | `Row` | `det R_12 = M(12)` | `-2` |
| 825 | `d46981bc` | `Row` | `det R_13 = M(13)` | `-3` |
| 826 | `860978fa` | `Row` | `det R_14 = M(14)` | `-2` |
| | | | **Landau function g(n): maximal order of a permutation matrix in S_n** | |
| 827 | `16706ab8` | `Row` | `g(1)` | `1` |
| 828 | `9668e573` | `Row` | `g(2)` | `2` |
| 829 | `ba6b5cb6` | `Row` | `g(3)` | `3` |
| 830 | `3a775f29` | `Row` | `g(4)` | `4` |
| 831 | `9e7a3b2c` | `Row` | `g(5)` | `6` |
| 832 | `3e72e847` | `Row` | `g(6)` | `6` |
| 833 | `2274faca` | `Row` | `g(7)` | `12` |
| 834 | `c25a202d` | `Row` | `g(8)` | `15` |
| 835 | `965c1980` | `Row` | `g(9)` | `20` |
| 836 | `480e25fe` | `Row` | `g(10)` | `30` |
| 837 | `640c137b` | `Row` | `g(11)` | `30` |
| 838 | `c4136660` | `Row` | `g(12)` | `60` |
| 839 | `7010a38d` | `Row` | `g(13)` | `60` |
| 840 | `d017f672` | `Row` | `g(14)` | `84` |
| 841 | `ec15e3ef` | `Row` | `g(15)` | `105` |
| 842 | `6c1d6934` | `Row` | `g(16)` | `140` |
| 843 | `481af1f1` | `Row` | `g(17)` | `210` |
| 844 | `6821e016` | `Row` | `g(18)` | `210` |
| 845 | `441f68d3` | `Row` | `g(19)` | `420` |
| 846 | `7d59f613` | `Row` | `g(20)` | `420` |
| 847 | `a15c6d56` | `Row` | `g(21)` | `420` |
| 848 | `095f4fa5` | `Row` | `g(22)` | `420` |
| 849 | `fd617b58` | `Row` | `g(23)` | `840` |
| 850 | `2563f8e7` | `Row` | `g(24)` | `840` |
| 851 | `8966d4ea` | `Row` | `g(25)` | `1260` |
| 852 | `a1693949` | `Row` | `g(26)` | `1260` |
| 853 | `856b4bcc` | `Row` | `g(27)` | `1540` |
| 854 | `9d46a0bb` | `Row` | `g(28)` | `2310` |
| 855 | `8148b33e` | `Row` | `g(29)` | `2520` |
| 856 | `09f17248` | `Row` | `g(30)` | `4620` |
| | | | **Pisano period pi(m) = order of Q=[[1,1],[1,0]] in GL(2,Z_m)** | |
| 857 | `5ca94c07` | `Row` | `pi(2)` | `3` |
| 858 | `40ab5e8a` | `Row` | `pi(3)` | `8` |
| 859 | `c0a3d945` | `Row` | `pi(4)` | `6` |
| 860 | `34a6ce78` | `Row` | `pi(5)` | `20` |
| 861 | `b49f4933` | `Row` | `pi(6)` | `24` |
| 862 | `d8a1c076` | `Row` | `pi(7)` | `16` |
| 863 | `389a08d1` | `Row` | `pi(8)` | `12` |
| 864 | `5c9c8014` | `Row` | `pi(9)` | `24` |
| 865 | `d3485f2a` | `Row` | `pi(10)` | `60` |
| 866 | `6f458327` | `Row` | `pi(11)` | `10` |
| 867 | `cf4cd60c` | `Row` | `pi(12)` | `24` |
| 868 | `eb4ac389` | `Row` | `pi(13)` | `28` |
| 869 | `eb3df796` | `Row` | `pi(14)` | `48` |
| 870 | `c73b8053` | `Row` | `pi(15)` | `40` |
| 871 | `47430598` | `Row` | `pi(16)` | `24` |
| 872 | `5340d9e5` | `Row` | `pi(17)` | `36` |
| 873 | `53340df2` | `Row` | `pi(18)` | `24` |
| 874 | `6f31fb6f` | `Row` | `pi(19)` | `18` |
| 875 | `08447d5f` | `Row` | `pi(20)` | `60` |
| 876 | `2c46f4a2` | `Row` | `pi(21)` | `16` |
| 877 | `a449f021` | `Row` | `pi(22)` | `30` |
| 878 | `884c02a4` | `Row` | `pi(23)` | `48` |
| 879 | `803aaceb` | `Row` | `pi(24)` | `24` |
| 880 | `a43d242e` | `Row` | `pi(25)` | `100` |
| 881 | `0c40067d` | `Row` | `pi(26)` | `84` |
| 882 | `20426490` | `Row` | `pi(27)` | `72` |
| 883 | `8858ce97` | `Row` | `pi(28)` | `48` |
| 884 | `ac5b45da` | `Row` | `pi(29)` | `14` |
| 885 | `94dbf994` | `Row` | `pi(30)` | `120` |
| | | | **Smith normal form of reduced Laplacians (critical groups)** | |
| 886 | `df4e3e5a` | `Row` | `cycle C_5` | `Z_5, order 5` |
| 887 | `d44e2d09` | `Row` | `cycle C_8` | `Z_8, order 8` |
| 888 | `38c4fb38` | `Row` | `complete K_4` | `Z_4**2, order 16` |
| 889 | `39c4fccb` | `Row` | `complete K_5` | `Z_5**3, order 125` |
| 890 | `3ac4fe5e` | `Row` | `complete K_6` | `Z_6**4, order 1296` |
| 891 | `0f94a583` | `Row` | `complete bipartite K_(3,3)` | `Z_3**2 + Z_9, order 81` |
| 892 | `743fc109` | `Row` | `hypercube Q_3` | `Z_2 + Z_8 + Z_24, order 384` |
| 893 | `b90ae256` | `Row` | `wheel W_5 (hub plus C_5)` | `Z_11**2, order 121` |
| 894 | `e5301ecf` | `Row` | `Petersen graph` | `Z_2 + Z_10**3, order 2000` |
| 895 | `ede98c4b` | `Row` | `grid 3 x 3` | `Z_8 + Z_24, order 192` |
| | | | **Lights Out: nullity of A+I over GF(2) on the n x n grid** | |
| 896 | `59e6f94f` | `Row` | `n=1` | `0` |
| 897 | `5ae6fae2` | `Row` | `n=2` | `0` |
| 898 | `5be6fc75` | `Row` | `n=3` | `0` |
| 899 | `54e6f170` | `Row` | `n=4` | `4` |
| 900 | `55e6f303` | `Row` | `n=5` | `2` |
| 901 | `56e6f496` | `Row` | `n=6` | `0` |
| 902 | `57e6f629` | `Row` | `n=7` | `0` |
| 903 | `60e70454` | `Row` | `n=8` | `0` |
| 904 | `61e705e7` | `Row` | `n=9` | `8` |
| 905 | `059ac2ed` | `Row` | `n=10` | `0` |
| 906 | `049ac15a` | `Row` | `n=11` | `6` |
| 907 | `039abfc7` | `Row` | `n=12` | `0` |
| 908 | `029abe34` | `Row` | `n=13` | `0` |
| 909 | `019abca1` | `Row` | `n=14` | `4` |
| 910 | `009abb0e` | `Row` | `n=15` | `0` |


### Part P09 — FALLBACK AND APPROXIMATION METHODS: DISCRETE LINEAR ALGEBRA  (leaves 911..1010)


#### P09.C01 Diagnosis and Method Selection  (leaves 911..922, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 911 | `7433c0e7` | `Rule` | `Decision by structure` | `test for circulant, Toeplitz, Hankel, Vandermonde, Cauchy, Kronecker, block-triangular, banded and low-displacement-rank structure before any generic method; each class has an O(n log n) to O(n**2) algorithm against O(n**3) dense` |
| 912 | `a41094bd` | `Rule` | `Decision by field and ring` | `finite field GF(p) with word-size p uses modular BLAS-style kernels (float or integer matmul with delayed reduction); GF(2) uses bit packing (M4RI); Z or Q uses modular plus CRT or p-adic lifting; tropical uses Kleene star or assignment; never mix floating-point elimination into exact answers` |
| 913 | `50e8f73f` | `Rule` | `Decision by size` | `dense exact modulo p up to n of a few 10**4 (memory n**2 words, time n**3/(fast kernel)); beyond that, only structure or sparsity helps; sparse systems with nnz about 100 n and n above 10**5 go to Wiedemann/Lanczos with O(n * nnz)` |
| 914 | `0355ba7c` | `Rule` | `Decision by what is asked` | `determinant, rank, solution, Smith form, charpoly and inverse have different best exponents (determinant and rank O(n**omega), Smith O~(n**2.7) bits, inverse needs n**2 outputs with large entries); ask for the least output (a certificate, a rank, one coordinate) because output size changes the algorithm` |
| 915 | `06340987` | `Rule` | `Decision by entry size` | `if the answer's bit length is about n log B, lifting methods (Dixon) beat CRT-with-elimination by a factor about n for linear systems; for the determinant alone, CRT with early termination or an accelerated Wiedemann-based determinant is competitive` |
| 916 | `f5b8529b` | `Rule` | `Decision by conditioning (floating-point surrogate)` | `when exact arithmetic is too costly, use floating-point LU with iterative refinement and a rigorous residual or interval verification; cost 2n**3/3 flops plus O(n**2) per refinement step` |
| 917 | `9cd7e016` | `Rule` | `Cost model statement` | `with M_p(n) the time for an n x n product mod p, dense exact solves cost O(n**3) naive and O(n**omega) asymptotically; in practice the cubic algorithm with cache-blocked BLAS (floating-point units used for mod p products with p below 2**26 or so) beats Strassen-type schemes up to n of several thousand` |
| 918 | `e4e26afa` | `Rule` | `Delayed modular reduction` | `for a prime p below about 2**26, a dot product of length k can be accumulated exactly in IEEE doubles without reduction if k (p-1)**2 < 2**53, then reduced once per output entry (FFLAS-FFPACK technique, Dumas-Giorgi-Pernet); this lets floating-point BLAS kernels do exact modular products` |
| 919 | `f9e26740` | `Rule` | `FFLAS-FFPACK order laws` | `dense matrix product mod p within about a factor 2 of floating-point BLAS peak; Strassen-Winograd levels used when n above a cutoff of 256 to 1000 depending on machine; LU/PLUQ/rank/determinant by recursive block algorithms with the same constant up to 1/3` |
| 920 | `7903d823` | `Rule` | `When a closed form is absent` | `use the generating-function approach (transfer matrix) to obtain a rational generating function from the first 2d values by Berlekamp-Massey and then verify with extra terms; false positives are possible so test on at least 2d+10 terms` |
| 921 | `acf32481` | `Rule` | `Matrix-power catalog fallback` | `for A**k with huge k use polynomial method x**k mod chi_A(x) or the minimal polynomial (O(n log n log k) per sequence entry) instead of n**3 log k; for A over Z mod m use Chinese remaindering on m` |
| 922 | `b88e4cd9` | `Rule` | `Certificates` | `attach to each result a checkable certificate: for rank over GF(p) a pivot minor and a kernel basis; for determinants a modular determinant plus Hadamard bound; for inverses a verification A X = I mod several random primes; for Smith forms the pair (U,V) or the divisors with minors` |


#### P09.C02 Modular, CRT and p-Adic Methods  (leaves 923..940, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 923 | `5dc19983` | `Rule` | `Modular determinant with CRT` | `choose primes p_1..p_s near 2**62 (or 2**26 for floating kernels), compute det mod p_i by LU, combine by CRT with symmetric residue; s = ceil((log2(2H)+1)/log2(p)) with H the Hadamard bound; cost s O(n**3) word operations; unlucky primes cause no error since det mod p is always correct` |
| 924 | `901c2259` | `Rule` | `Early-terminated CRT` | `stop when k consecutive new primes leave the recombined integer unchanged; error probability bounded by (number of primes dividing the true difference)/pool size; failure mode: a determinant much smaller than the Hadamard bound is certified quickly but a wrong stabilization is possible with probability about 2**(-62 k)` |
| 925 | `4d497962` | `Rule` | `Bit-length heuristics` | `for entries uniform in [-B,B] the typical size is sqrt(n!) (B/sqrt3)**n (since E det**2 = n! (B**2/3)**n), below the Hadamard bound (sqrt(n) B)**n by a factor about (sqrt(3e))**n = 2.86**n (about 1.5 bits per row); using the typical size needs early termination for safety` |
| 926 | `a9018fc7` | `Rule` | `Dixon lifting setup` | `pick random prime p not dividing det(A) (checked by LU mod p), compute C = A**-1 mod p once; iterate x_(i+1) from residual r_(i+1) = (r_i - A x_i)/p with x_i = C r_i mod p; after k steps x = sum x_i p**i satisfies A x = b mod p**k` |
| 927 | `61b2efb2` | `Rule` | `Dixon cost law` | `O(n**3) for the inverse mod p, O(n**2) per lifting step with about n log(nB)/log p steps, plus rational reconstruction; total O~(n**3 log(nB)) bit operations vs O~(n**4 log(nB)) for CRT-based solves` |
| 928 | `f1a74be4` | `Rule` | `Dixon failure mode` | `p divides det A (detected when C does not exist; resample p), or the solution has large denominators requiring more steps; stopping criterion either the a priori bound 2 N D < p**k with N,D from Hadamard-Cramer or early termination by verifying A x = b over Q` |
| 929 | `ff1ab8cb` | `Rule` | `Quadratic lifting (Newton-Hensel) versus linear (Dixon) lifting` | `quadratic lifting costs O(M(n) M(log precision)) per doubling and wins when matrix multiplication is fast; linear Dixon wins with classical n**3 inversion and large n (practical for n below about 2000)` |
| 930 | `ec455399` | `Rule` | `Rational reconstruction failure modes` | `unique reconstruction needs 2 N D < p**k; if the reconstructed pair changes with k the bound is not yet reached; verify by multiplying the candidate solution and comparing A x = b exactly` |
| 931 | `74650e49` | `Rule` | `Storjohann high-order lifting` | `lifts the inverse (or the system) with fast matrix multiplication to reach O~(n**omega log(nB)) bit operations for the solution of A x = b and the determinant via solving; asymptotically optimal but with a large constant` |
| 932 | `fcb38904` | `Rule` | `Determinant via solving` | `det A = product of the denominators found when solving a randomly preconditioned system (Abbott-Bronstein-Mulders / Pan): solve A x = b for random b, the denominator of x divides det and the lcm over a few b is det with high probability; cost O~(n**3 log nB)` |
| 933 | `6143e435` | `Rule` | `Smith form via valuation lifts` | `compute rank profile mod p for each prime p dividing det A and lift the p-adic valuations of invariant factors by Smith form over Z/p**k with k above the maximal exponent (Eberly-Giesbrecht-Villard, Dumas-Saunders-Villard); only primes dividing the determinant matter and the determinant need not be factored fully (use the largest invariant factor)` |
| 934 | `fd37053a` | `Rule` | `Largest invariant factor` | `solving A x = b for a few random b over Q, the lcm of the denominators equals s_n (the largest invariant factor) with good probability, at the cost of one Dixon lifting per right-hand side` |
| 935 | `71aca93f` | `Rule` | `Hermite form modulo the determinant` | `compute modulo d = det A or its multiple (Domich-Kannan-Trotter): all entries below d, cost O(n**3) operations on numbers of size log d, avoiding exponential intermediate growth; failure mode: need d exactly or a multiple of the lattice determinant of the row lattice` |
| 936 | `cc99990c` | `Rule` | `Howell form for singular input` | `use gcd of row-lattice determinant (from Hadamard or from the minors of a nonsingular submatrix) as the modulus; if no nonsingular r x r minor is known, compute rank mod several primes first` |
| 937 | `44f007c5` | `Rule` | `p-adic precision for Smith form` | `valuations are bounded by v_p(det) so working modulo p**(v_p(det)+1) suffices to capture all invariant factors at p; at p = 2 for Hadamard-type matrices the exponent is at most the exponent of 2 in n` |
| 938 | `5bc74107` | `Rule` | `Multimodular charpoly and minpoly` | `compute chi_A mod p_i by Hessenberg reduction in O(n**3) operations per prime (or Keller-Gehrig O(n**omega log n)), recombine by CRT with the coefficient bound given by Hadamard-type bounds on principal minors; check on one extra prime` |
| 939 | `f0042f88` | `Rule` | `Fraction-free versus modular` | `Bareiss is simpler but carries n bit-length growth; use it only for small n (below 30 to 50) or polynomial entries where evaluation is awkward; otherwise multimodular wins in time and memory by factors that grow with n` |
| 940 | `750900ca` | `Rule` | `Polynomial-entry matrices` | `determinant of a matrix over F_p[x] via evaluation at deg+1 points and interpolation (O(n**omega * n d + n d log**2) ), or by the Storjohann-Giorgi-Villard high-order lifting, O~(n**omega d)` |


#### P09.C03 Black-Box, Krylov and Iterative Methods over Finite Fields  (leaves 941..954, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 941 | `338bfc68` | `Rule` | `Black-box model: access to A only through x` | `A x (and perhaps A**T); the cost is the number of products times nnz plus the post-processing; the Krylov sequences u**T A**i v of length 2n determine the minimal polynomial of A (Wiedemann 1986) with probability at least 1 - 2n/q` |
| 942 | `b5c85a2a` | `Rule` | `Wiedemann solver` | `for nonsingular A, compute minimal polynomial f of the sequence via Berlekamp-Massey in O(n**2), then x = -(1/f_0)(f_1 b + f_2 A b + ...), costing 2n products for the sequence, n for the solution and O(n**2) field operations; memory O(n) vectors` |
| 943 | `1460b2cc` | `Rule` | `Wiedemann preconditioning for rank and singular systems` | `replace A by D1 T D2 A D3 (diagonal and Toeplitz preconditioners, Kaltofen-Saunders) so that the leading principal minors are nonzero and the minimal polynomial equals the rank profile polynomial with probability at least 1 - O(n**2/q)` |
| 944 | `7d4e3acf` | `Rule` | `Wiedemann failure modes in the Krylov chapter` | `(i) the projected sequence minimal polynomial is a proper factor of the matrix one with probability about n/q (small for large q); (ii) over GF(2) the chance is large and an extension field or the block variant is needed; (iii) zero constant term (singular A) must be handled by the rank-profile preconditioners` |
| 945 | `754215d3` | `Rule` | `Block Wiedemann (Coppersmith)` | `m x n block projections reduce the number of black-box products to about N/m + N/n per block sequence; the sequences are independent and parallel, and the block minimal generator is found by block Berlekamp-Massey (matrix Pade) after the sequence phase` |
| 946 | `389fdabf` | `Rule` | `Lanczos over finite fields` | `Lanczos recurrence v_(i+1) = A v_i - sum of projections using the symmetric (not Hermitian) bilinear form; terminates early if some inner product v**T A v is zero with probability about 1/q per step; block Lanczos with N=64 vectors (Montgomery) reduces this to negligible failure probability and needs about n/(N-0.76) iterations` |
| 947 | `fad7d848` | `Rule` | `Conjugate gradient fallback in characteristic zero or large prime` | `not applicable without positive-definiteness; use the normal-equation trick A**T A only over rings where the bilinear form is non-isotropic; over finite fields use Lanczos with random preconditioning` |
| 948 | `5403884e` | `Rule` | `Preconditioners for finite-field black boxes` | `Toeplitz, Hankel, butterfly (log n layers of 2 x 2 random mixes, O(n log n) application) and sparse random banded matrices produce generic rank profile with high probability (Chen-Eberly-Kaltofen-Saunders-Turner-Villard); butterfly networks have O(n log n) storage and apply cost` |
| 949 | `da9d63d0` | `Rule` | `Krylov-based charpoly` | `Wiedemann-style methods find the minimal polynomial of A on a random vector in O(n * nnz); the characteristic polynomial itself needs the Frobenius form: Giesbrecht-type Monte Carlo algorithms O(n**3) or Keller-Gehrig/Pernet-Storjohann O(n**omega) via Krylov bases` |
| 950 | `218bf267` | `Rule` | `Coppersmith-Winograd vs practice` | `for sparse matrices dimension 10**5 to 10**9 only the O(n * nnz) algorithms are viable; dense fast multiplication has no role until the matrix becomes dense after structured elimination` |
| 951 | `6ff44d1b` | `Rule` | `Structured Gaussian elimination before iterative solve` | `delete columns with a single nonzero (and their rows), merge columns of weight 2, continue until the matrix has density about 30 to 70 per row; dimension typically drops by a factor 5 to 10; the dense remainder is solved directly or by block Lanczos` |
| 952 | `6d030d4d` | `Rule` | `Sparse GF(2) systems` | `store rows as sorted column lists; products cost nnz xors; choose block width N=64 or 256 to amortize memory bandwidth; checkpoint every few thousand iterations because runs take days to months (NFS records)` |
| 953 | `c2ab2839` | `Rule` | `Krylov solver diagnostics` | `monitor that the generated sequence is not trivially zero (u**T A**i v = 0 for many i indicates a poor projection); verify the final solution by one extra black-box product A x - b; verify non-triviality of kernel vectors by checking they are not zero mod p and not in the already found space` |
| 954 | `c954c59a` | `Rule` | `Sparse LU fill estimates` | `for a matrix whose graph has nested dissection separators of size n**(1/2) (planar-like), fill is O(n log n) and elimination O(n**1.5); for 3D grids fill O(n**(4/3)) and time O(n**2) (George, Lipton-Rose-Tarjan)` |


#### P09.C04 Randomized Verification and Rank Estimation  (leaves 955..967, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 955 | `a20526d5` | `Rule` | `Freivalds' algorithm` | `to test A B = C pick random x in {0,1}**n and compare A (B x) with C x in O(n**2) time; a false claim is accepted with probability at most 1/2 per trial over any ring where the difference matrix has a nonzero row (Schwartz-Zippel with sampling set of size q gives error at most 1/q); k trials give error 2**-k` |
| 956 | `a0ab9c5b` | `Rule` | `Freivalds with sets of size S` | `choosing x_i uniformly from S in a field gives error at most 1/\|S\|; for exact integer matrices test modulo a random prime p near 2**62 with error at most the number of bad primes over the pool, practically below 10**-18 per test` |
| 957 | `526fd8eb` | `Rule` | `Verification of an inverse or LU factorization` | `check A X = I (or P A = L U) on random vectors x: compute A (X x) - x; cost 2 n**2 per trial rather than n**3; for solutions check A x = b exactly modulo several random primes` |
| 958 | `73d5ac65` | `Rule` | `Verification of a determinant` | `the claimed integer d is checked against \|d\| <= H (Hadamard bound) and against det A mod p_i for enough random primes; an unconditional certificate costs about as much as computing by CRT unless a lifting-based certificate is used` |
| 959 | `37ba861d` | `Rule` | `Verification of rank` | `a rank r claim is certified from below by an r x r nonsingular minor (check by determinant mod p or exactly) and from above by (n-r) independent kernel vectors; both are exact certificates, the second can be built from the reduced echelon form` |
| 960 | `fce67dc0` | `Rule` | `Randomized rank algorithms` | `random column compression C = A R with R n x r random over GF(q) (r above rank) and rank of the small matrix; error at most (rank)/q per attempt; Gaussian sketches, CountSketch and Hadamard-sketch preconditioners give rank in O(nnz + r**omega) expected operations over large fields` |
| 961 | `d1138455` | `Rule` | `Monte Carlo versus Las Vegas` | `Freivalds, random compression and Schwartz-Zippel give Monte Carlo (one-sided error) algorithms; adding a certificate (minor or kernel vector) turns rank and solving into Las Vegas algorithms` |
| 962 | `5bf429d5` | `Rule` | `Evaluation over GF(2)` | `a single evaluation of a nonzero polynomial of degree d over GF(2) has the vacuous Schwartz-Zippel bound d/2; evaluate in GF(2**k) with 2**k > d/delta for failure probability delta (the Tutte-matrix matching test needs this)` |
| 963 | `91cf2d5b` | `Rule` | `Randomized matrix equality via polynomial identity` | `test A = B for polynomial matrices by random evaluation at a point of a field of size above the degree bound (Schwartz-Zippel); error at most d/q` |
| 964 | `985845d4` | `Rule` | `Probabilistic singularity test for integer matrices` | `a nonzero residue det A mod p proves nonsingularity; a zero residue for a nonzero determinant occurs only if p divides det A, and at most log2(H)/61 primes of 62 bits divide it among about 2**62/43 primes of that size` |
| 965 | `2b7cdaf3` | `Rule` | `Counting-type approximations` | `permanents of nonnegative matrices (JSV 2004 FPRAS), Barvinok's approximation of permanents of matrices close to the all-ones matrix, Gurvits' deterministic e**n approximation by capacity bounds; use as fallback when Ryser O(n 2**n) is too slow (n above about 40 to 50 on one machine)` |
| 966 | `b3a8b8cd` | `Rule` | `Kasteleyn and holant fallbacks` | `planar perfect matchings by Pfaffians in O(n**omega); nonplanar graphs of bounded genus 2**(2g) Pfaffians; otherwise the permanent approximations above` |
| 967 | `0e10f0cb` | `Rule` | `Approximate matrix multiplication in the counting setting` | `Boolean product via random sampling or via sketching for sparse outputs (Pagh compressed matrix multiplication, output-sensitive O~(nnz(out)) expected for sparse output); error probabilities controlled by independent repetitions` |


#### P09.C05 Fast Multiplication Cutoffs and Structured Fast Algorithms  (leaves 968..977, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 968 | `5e658e83` | `Rule` | `Strassen-Winograd cutoff` | `recursion pays off above about n=512 for double precision on cache hierarchies, above n=64 to 128 for modular integer kernels on small primes; one level of recursion saves about 12.5 percent of the multiplications, k levels save 1-(7/8)**k` |
| 969 | `a6195f3e` | `Rule` | `Winograd variant additions and memory` | `15 additions per level, extra workspace about n**2 or less with careful scheduling (Boyer-Dumas-Pernet-Zhou); the classical Strassen needs 18 additions and more temporary storage` |
| 970 | `624dac87` | `Rule` | `Karatsuba-type 3-way and 4-way splits` | `for polynomial and Toeplitz products the Karatsuba cutoff is about degree 16 to 64; above degrees of a few hundred FFT-based products (over finite fields with roots of unity or the Schonhage-Strassen / Cantor-Kaltofen triadic method) win` |
| 971 | `fdee16bc` | `Rule` | `Polynomial matrix multiplication` | `n x n matrices of degree d over a field multiply in O~(n**omega d) via evaluation/interpolation or Kronecker substitution to integer multiplication; structured inverse via Newton iteration costs O~(n**omega d) (Storjohann), the determinant O~(n**omega d) (Storjohann, Labahn-Neiger-Zhou)` |
| 972 | `f4fe2605` | `Rule` | `Kronecker substitution of matrices` | `pack an n x n matrix over Z/p as a polynomial or big integer to use integer multiplication; works for matrix-vector with Toeplitz structure and small dimensions where the number of packed bits stays below the FFT-optimal size` |
| 973 | `80b2ace3` | `Rule` | `Fast structured solvers hierarchy` | `Toeplitz O(n log**2 n) superfast and O(n**2) Levinson-Schur; Vandermonde O(n log**2 n) via multipoint evaluation; Cauchy-like and Loewner O(n log**2 n) via displacement; use displacement rank alpha for O~(alpha**(omega-1) n) algorithms (Bostan-Jeannerod-Schost)` |
| 974 | `a1a437be` | `Rule` | `Fast matrix multiplication in practice` | `galactic algorithms (omega below 2.373) are not implemented; practical schemes are Strassen-Winograd over BLAS kernels and small-size bilinear schemes found by search (4 x 4 over GF(2) in 47 multiplications and 5 x 5 over GF(2) in 96 from AlphaTensor, later lowered by flip-graph searches; cited)` |
| 975 | `2574000c` | `Rule` | `Memory-bound regime` | `for n above about 10**4 dense double matrices exceed 800 MB; blocking, recursive layouts (Z-order) and out-of-core Strassen reduce memory traffic by factors of 2 to 10; the algorithm choice is governed by arithmetic intensity not operation count` |
| 976 | `b1d0920d` | `Rule` | `Sparse products` | `Gustavson's row-wise algorithm costs sum_k nnz(col_k(A)) nnz(row_k(B)); Yuster-Zwick: n x n matrices with m nonzeros multiply in O(m**0.7 n**1.2 + n**(2+o(1))) arithmetic operations by heavy/light splitting` |
| 977 | `5937350c` | `Rule` | `Boolean product in practice` | `bit-packed rows with 64- or 512-bit words and Four Russians lookup give O(n**3/(w log n)); for sparse graphs use BFS from each vertex O(n m) instead of Boolean multiplication unless m is dense` |


#### P09.C06 Floating-Point Surrogates and Verified Bounds  (leaves 978..988, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 978 | `4ef45188` | `Rule` | `Verified linear solve (Rump)` | `compute approximate solution x~ and approximate inverse R in floating point, then bound the residual with directed rounding or exact dot products: if \|\|I - R A\|\|_inf < 1 then A is nonsingular and \|\|A**-1 b - x~\|\|_inf <= \|\|R(b - A x~)\|\|_inf/(1-\|\|I-RA\|\|_inf); cost about 2n**3 for R plus n**3 for the check` |
| 979 | `2c0bce64` | `Rule` | `Verified determinant bounds via LU` | `a posteriori enclosure from the factorization with outward rounding; for integer matrices the enclosure is useful only when the interval width is below 1/2 and the integer determinant then follows by rounding (works for small n with entries below 2**20)` |
| 980 | `835593e8` | `Rule` | `Rump's distance to singularity` | `sigma_min(A) can be certified from below by solving with a verified R; if the interval of \|\|A**-1\|\| is finite then A is nonsingular over Q and floating rank is sound; for numerically singular integer matrices rank must be computed exactly` |
| 981 | `34d34154` | `Rule` | `Iterative refinement for integer systems` | `solve in double precision, refine with exact residuals computed in higher precision (or integers) until the error is below the reconstruction bound, then round to rationals; works if kappa(A) u < 1 and is the idea behind Dixon but with floating-point inner solves` |
| 982 | `c6b3940c` | `Rule` | `Growth-factor monitoring` | `compute the growth factor of floating-point LU (max entry of U over max entry of A); values above about 100 indicate that the backward error bound degrades; switch pivoting strategy (rook or complete) or exact arithmetic` |
| 983 | `2f3e393c` | `Rule` | `Exact rank versus numerical rank` | `a singular-value gap test fails for exactly structured matrices; the Hilbert matrices of order above about 12 are numerically singular in double precision (kappa above 10**16) although every det H_n is nonzero` |
| 984 | `79018e0e` | `Rule` | `Condition number estimates` | `the Hager-Higham 1-norm estimator needs typically 2 to 5 solves with A and A**T and gives kappa_1 within a small factor (LAPACK xGECON); use it to decide whether floating point can be trusted before an exact verification` |
| 985 | `3a99de84` | `Rule` | `Mixed precision` | `LU in half or single precision followed by iterative refinement or GMRES-IR in double precision recovers double-precision accuracy when kappa(A) u_low < 1 (Carson-Higham), with large speedups on tensor-core hardware; for integer problems follow with an exact verification step` |
| 986 | `967f2914` | `Rule` | `Interval and ball arithmetic matrices (Arb, Rump INTLAB)` | `midpoint-radius matrix products cost about 4 real products (midpoint plus two radius products) with directed rounding; certified rank bounds follow from the verified solve or from enclosing singular values` |
| 987 | `35449cc2` | `Rule` | `Condition number of Vandermonde and Hilbert for deciding precision` | `kappa grows like 2**n to e**(3.5 n); to solve H_n exactly use exact rational arithmetic or a precision of at least n log10(kappa growth) = 1.53 n decimal digits for the Hilbert matrix` |
| 988 | `4fcdc191` | `Rule` | `Cancellation guard for structured determinants` | `for circulants, Hankel-Toeplitz and Cauchy determinants prefer the closed product formulas over elimination; use extended precision (double-double, 106 bits) only when the product formula needs differences of nearby nodes` |


#### P09.C07 Sparse Elimination Ordering, Fill and Tropical Fallbacks  (leaves 989..1002, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 989 | `1014e915` | `Rule` | `Fill-in laws` | `elimination of a symmetric positive definite sparse matrix produces fill given by the elimination game on its graph; the minimum fill problem is NP-complete (Yannakakis 1981), so heuristics are mandatory` |
| 990 | `d79b2bc3` | `Rule` | `Minimum degree ordering` | `repeatedly eliminate a vertex of minimum degree; approximate minimum degree (AMD, Amestoy-Davis-Duff) runs in time close to O(nnz) and gives fill close to the best known for most problems` |
| 991 | `8587d54d` | `Rule` | `Nested dissection (George 1973)` | `recursively split the graph by small separators; for planar graphs fill O(n log n) and operation count O(n**1.5), optimal up to constants; for 3D grid graphs fill O(n**(4/3)) and flops O(n**2)` |
| 992 | `00f02da2` | `Rule` | `Markowitz criterion for unsymmetric elimination` | `choose pivot a_ij minimizing (r_i-1)(c_j-1), the number of fill candidates, subject to numerical threshold (\|a_ij\| >= u max\|a_kj\|, u about 0.1); used in exact sparse integer elimination to limit fill during structured Gaussian elimination` |
| 993 | `0318ca12` | `Rule` | `Reverse Cuthill-McKee` | `reorders to reduce bandwidth, giving profile-based banded elimination O(n b**2) where b is the bandwidth; for 2D grids gives bandwidth n**(1/2) and total O(n**2) work` |
| 994 | `b9aaeaf5` | `Rule` | `Sparse GF(2) ordering for the NFS matrix` | `process columns in order of increasing weight, pivot on weight-1 columns first (singleton elimination), then weight-2 columns by combining rows; the Markowitz-style tracking reduces density growth, with the heavy columns left to the dense or block stage` |
| 995 | `2fff0ee2` | `Rule` | `Supernodal and multifrontal methods` | `group columns with identical structure to use dense BLAS-3 kernels; the multifrontal method organizes elimination along the elimination tree, with cost depending on front sizes; fast for sparse finite-field LU (SpaSM, LinBox sparse elimination)` |
| 996 | `14bea5a1` | `Rule` | `Exact sparse rank via Gilbert-Peierls column LU` | `left-looking factorization with symbolic prediction of fill costs O(flops + nnz(L+U)); fits modular rank and determinant computations of sparse integer matrices (exact degree-of-fill statistics from the symbolic step)` |
| 997 | `5fbda374` | `Rule` | `Dulmage-Mendelsohn block triangularization first` | `a maximum matching of the bipartite graph of nonzeros and Tarjan strong components (O(n + nnz)) permute the matrix to block triangular form; det is the product of the diagonal-block determinants and each block is solved independently` |
| 998 | `6adf327c` | `Rule` | `Structural rank bound` | `the structural (generic) rank of a sparse matrix is the maximum matching size of its bipartite graph; the numeric rank over a field is at most this, with equality for random values with probability at least 1 - n/q (Schwartz-Zippel)` |
| 999 | `67b3f26a` | `Rule` | `Tropical all-pairs fallback` | `for sparse digraphs run Dijkstra with Fibonacci heap O(n m + n**2 log n) from each source instead of min-plus matrix products; Seidel/Zwick matrix methods help only for dense graphs with small weights (O~(n**omega M))` |
| 1000 | `8a930756` | `Rule` | `Tropical eigenvalue fallback` | `use Karp's O(nm) for the maximum cycle mean, Howard policy iteration (usually near-linear convergence in practice but exponential worst-case instances are known for some variants) or binary search with Bellman-Ford negative cycle detection (O(n m log W))` |
| 1001 | `c3acaf5a` | `Rule` | `Tropical determinant fallback` | `the tropical determinant is an assignment problem, O(n**3) by the Hungarian algorithm (Jonker-Volgenant for dense, O(n m + n**2 log n) for sparse); the Barvinok (factor) rank of tropical and Boolean matrices is NP-hard (Kim-Roush 2005)` |
| 1002 | `3bea078f` | `Rule` | `Boolean closure fallbacks` | `transitive closure by repeated BFS (O(n m)), or by strongly connected components condensation followed by DAG propagation with bitsets, O(n m/w); for static dense closure use Four Russians O(n**3/(w log n)) and Purdom/Munro condensation methods` |


#### P09.C08 Low-Rank, Sketching and Heuristic Approximations  (leaves 1003..1010, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1003 | `14f0ed82` | `Rule` | `Low-rank approximation over finite fields and Boolean semiring` | `exact Boolean rank is NP-hard; use greedy biclique cover, asso/Tiling heuristics, or approximate by SVD of the integer matrix then thresholding with certified residual; report the error as number of mismatched entries` |
| 1004 | `3eb33ef5` | `Rule` | `Low-rank structure test over a finite field` | `a matrix of rank r has all (r+1) x (r+1) minors zero; a random sketch S A T with S,T of size r+10 has rank r with probability 1 - q**-10 or more; use to detect low rank in O(nnz * r) before attempting elimination` |
| 1005 | `1e5996d9` | `Rule` | `CUR and skeleton decompositions over Q or finite fields` | `choose r rows and r columns spanning the row and column spaces by rank-revealing LU (exact pivoting of a nonsingular r x r block); A = C U**-1 R holds exactly when rank is r` |
| 1006 | `7dcec160` | `Rule` | `Matrix completion and minimal rank over finite fields` | `minimum-rank completion is NP-hard in general (Peeters 1996); rank-1 and rank-2 completions have polynomial algorithms; use alternating minimization only as a heuristic without guarantees` |
| 1007 | `d95b4790` | `Rule` | `Probabilistic counting of nonsingular submatrices` | `the proportion of invertible matrices over GF(q) is at least 0.2888 for any q and n; so rejection sampling of random invertible matrices needs at most about 3.5 trials over GF(2) and a trial or two for larger fields` |
| 1008 | `e77a6c91` | `Rule` | `Random invertible matrix generation` | `draw columns uniformly and reject dependent ones (about n + 1.6 draws over GF(2), n + O(1) over larger fields), O(n**3) exact; or multiply random elementary matrices as a heuristic with no exact uniformity` |
| 1009 | `dd709cca` | `Rule` | `Orbit and canonical-form heuristics for similarity classes` | `use rational canonical form via Krylov-based Frobenius algorithms rather than Jordan form over non-split fields; for finite fields classification by invariant factor lists is complete and computed in O(n**omega log n)` |
| 1010 | `d77a5a3b` | `Rule` | `Pointers` | `LLL and lattice reduction basics in number-theory; functional approximation of non-matching functions in math/functional-approx; spectra of graph matrices in graph-theory; code-related finite-field linear algebra (syndromes, MDS, BCH) in coding-crypto; Boolean function transforms in boolean-algebra` |


# 17. REGENERATION
Rebuild `.vdla` from `discrete-linear-algebra.md` whenever the embedded SHA-256 (§16.3) changes.
