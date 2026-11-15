# DISCRETE SUMMATION TREE CONTAINER — `DsumTree` (`$std::tree::dsum`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-summation.md`

- **NOTE**: New **sub-namespace member** `$std::tree::dsum` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1020 entries** of [`discrete-summation.md`](./discrete-summation.md) (263 table rows + 757 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16351..E16358` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"discrete summation: closed forms, algorithms, asymptotics and fallbacks"*

```mermaid
flowchart LR
    CAT["discrete-summation.md<br/>(1020 entries)"] --> BLD["DsumTreeBuilder"] --> V[".vdsum (mmap, CRC32C)"] --> TREE["DsumTree"] --> EMIT["DsumEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **2 Parts**, **42 Chapters**, **62 Groups**, **1020 Leaves** (757 rules + 263 rows), **107 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **17186 B (~16.8 KiB)**; Cold (Tier 4) = 16N: 16320 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DsumLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DsumBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DsumLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdsum` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DsumEpochGuard`); `.vdsum` magic `"VDSUM"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16351..E16358`)
```vetra
$struct: $state_dsumtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_dsumtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_dsumtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_dsumtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_dsumtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_dsumtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_dsumtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "dsum_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dsumtree_empty;
    $transition: ($from <- &$state_dsumtree_empty,          $to <- &$state_dsumtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_dsumtree_ingesting; }
    $transition: ($from <- &$state_dsumtree_ingesting,      $to <- &$state_dsumtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_dsumtree_canonicalizing; }
    $transition: ($from <- &$state_dsumtree_canonicalizing, $to <- &$state_dsumtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_dsumtree_phf_building; }
    $transition: ($from <- &$state_dsumtree_phf_building,   $to <- &$state_dsumtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_dsumtree_frozen_ready; }
    $transition: ($from <- &$state_dsumtree_empty,          $to <- &$state_dsumtree_mmap_readonly,  $guard <- (vdsum_opened == true))            { $current_state <- &$state_dsumtree_mmap_readonly; }
    $transition: ($from <- &$state_dsumtree_mmap_readonly,  $to <- &$state_dsumtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_dsumtree_corrupted; }
}
$struct: DsumRuleNotFound        { u32 code <- 16351u; str error_id <- "E16351"; str head; str message; }
$struct: DsumOutsideValidity     { u32 code <- 16352u; str error_id <- "E16352"; u32 leaf; str validity_note; str message; }
$struct: DsumCatalogCorruptError { u32 code <- 16358u; str error_id <- "E16358"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DsumLeafHot, DsumBranchRecord, DsumLeafCold,
               $state_dsumtree_empty, $state_dsumtree_ingesting, $state_dsumtree_canonicalizing, $state_dsumtree_phf_building, $state_dsumtree_frozen_ready, $state_dsumtree_mmap_readonly, $state_dsumtree_corrupted,
               DsumRuleNotFound, DsumOutsideValidity, DsumCatalogCorruptError },
    $stmac:  { dsum_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-summation.md`](./discrete-summation.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **ANTIDIFFERENCES, INDEFINITE AND DEFINITE SUMS: THE FUNDAMENTAL THEOREM OF DISCRETE CALCULUS** | 0 | 924 | 924 |
| P01.C01 | Definitions, Conventions and the Fundamental Theorem | 0 | 28 | 28 |
| P01.C02 | Antidifferences of Basic Functions | 28 | 44 | 16 |
| P01.C03 | Power Sums: Faulhaber and Bernoulli Polynomials | 44 | 81 | 37 |
| P01.C04 | Bernoulli, Euler, Genocchi and Tangent Numbers | 81 | 102 | 21 |
| P01.C05 | Geometric, Arithmetic-Geometric and Polynomial-Exponential Sums | 102 | 123 | 21 |
| P01.C06 | Binomial Coefficient Sums and Identities | 123 | 163 | 40 |
| P01.C07 | Binomial Convolutions, Central Binomial and Congruence Statements | 163 | 191 | 28 |
| P01.C08 | Harmonic Numbers, Hyperharmonic Numbers and Sums of Reciprocals | 191 | 228 | 37 |
| P01.C09 | Trigonometric Sums | 228 | 259 | 31 |
| P01.C10 | Roots of Unity, Gauss Sums and Finite Fourier-Type Sums | 259 | 279 | 20 |
| P01.C11 | Floor, Ceiling and Fractional-Part Sums, Dedekind Sums and Lattice Points | 279 | 315 | 36 |
| P01.C12 | Sums Over Divisors, gcd, lcm, Euler Phi, Moebius and Related Functions | 315 | 348 | 33 |
| P01.C13 | q-Sums: q-Binomial Theorem, q-Vandermonde, q-Saalschutz and q-Analogues of Power Sums | 348 | 374 | 26 |
| P01.C14 | Gosper's Algorithm: Decision Statements and Worked Examples | 374 | 414 | 40 |
| P01.C15 | Zeilberger Algorithm, Creative Telescoping and WZ Pairs | 414 | 436 | 22 |
| P01.C16 | Summation by Parts, Abel Transformation and Finite Convergence Statements | 436 | 452 | 16 |
| P01.C17 | Euler-Maclaurin, Boole and Abel-Plana Summation, Ramanujan and Zeta-Regularised Sums | 452 | 476 | 24 |
| P01.C18 | Sums of Named Sequences: Fibonacci, Lucas, Pell, Catalan, Motzkin, Bell, Stirling, Eulerian and Partition Numbers | 476 | 533 | 57 |
| P01.C19 | Hypergeometric-Term Sums, Orthogonal-Polynomial Sums and Bernstein Moments | 533 | 545 | 12 |
| P01.C20 | Multiple Sums: Exchange of Summation, Triangular Sums and Convolutions | 545 | 560 | 15 |
| P01.C21 | Newton-Girard Identities, Symmetric-Function Sums and Lagrange-Type Sums | 560 | 570 | 10 |
| P01.C22 | Discrete Quadrature Rules as Weighted Sums | 570 | 576 | 6 |
| P01.C23 | Table of Antidifferences (Indefinite Sums, up to an additive constant or periodic function) | 576 | 627 | 51 |
| P01.C24 | Sums Over Subsets, Permutations, Compositions, Digits and Residues | 627 | 650 | 23 |
| P01.C25 | Further Binomial, Bernoulli-Convolution, Trigonometric, Gaussian-Binomial and Bounding Sum Statements | 650 | 675 | 25 |
| P01.C26 | Holonomic Sums: Recurrences of Binomial Sums, Dirichlet-Convolution Identities and Special Sums | 675 | 705 | 30 |
| P01.C27 | Generated Tables of Verified Closed Forms | 705 | 763 | 58 |
| P01.C28 | Generated Tables: Polynomial Bases, Triangles, Gaussian Polynomials and Recurrences of Binomial Sums | 763 | 845 | 82 |
| P01.C29 | Well-Poised and Binomial-Type Sums, Cayley Sums, Products and Finite Inequalities | 845 | 873 | 28 |
| P01.C30 | Further Antidifferences and Tables of Named Values of Sums | 873 | 892 | 19 |
| P01.C31 | Concrete Mathematics Binomial Identities, Odd Dixon, Mean-Order Sums and Gibbs Overshoot | 892 | 907 | 15 |
| P01.C32 | Contiguous Relations, Classical Gauss-Type Evaluations, Orthogonal-Polynomial Sums and Sequence Transforms | 907 | 924 | 17 |
| **P02** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE SUMMATION** | 924 | 1020 | 96 |
| P02.C01 | Fallback Diagnosis: Choosing Between Exact, Asymptotic and Numerical Summation | 924 | 931 | 7 |
| P02.C02 | Exact-Method Extensions That Stay Symbolic | 931 | 943 | 12 |
| P02.C03 | Asymptotic Summation with Error Control | 943 | 952 | 9 |
| P02.C04 | Fast Evaluation of Huge Sums | 952 | 964 | 12 |
| P02.C05 | Convergence Acceleration of Slowly Convergent and Divergent Sums | 964 | 973 | 9 |
| P02.C06 | Numerically Stable and Exact Evaluation of Sums | 973 | 983 | 10 |
| P02.C07 | Probabilistic and Monte Carlo Estimation of Huge Sums | 983 | 992 | 9 |
| P02.C08 | Approximation by Simpler Terms and Certification | 992 | 997 | 5 |
| P02.C09 | Prefix Sums, Parallel and Exact Aggregation of Many Terms | 997 | 1005 | 8 |
| P02.C10 | Further Fallback Methods: Contour Forms, Oscillatory Sums, Scaling and Extended-Precision Accumulation | 1005 | 1020 | 15 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-summation.md`, 1424 lines, SHA-256 `04ee5f7be119846dabb985d2b574416397a76356ad4662bea79358c9af271a04` |
| Table rows parsed | 263 |
| Rule lines parsed | 757 |
| **Leaves emitted below** | **1020** |
| Source pipe-lines accounted for | 473 = 263 rows + 757 rule rows + 64 header rows + 64 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1020 of 1020 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — ANTIDIFFERENCES, INDEFINITE AND DEFINITE SUMS: THE FUNDAMENTAL THEOREM OF DISCRETE CALCULUS  (leaves 0..923)


#### P01.C01 Definitions, Conventions and the Fundamental Theorem  (leaves 0..27, 28 leaves)

> Scope: Discrete summation (discrete integration) end to end: the fundamental theorem of discrete calculus (antidifference, indefinite and definite sums, additive and periodic constants), tables of antidifferences and closed-form sums (power sums via Faulhaber and Bernoulli/Euler polynomials with p up to 12, falling and rising factorials, geometric, arithmetic-geometric and polynomial times exponential sums, binomial-coefficient identities including hockey stick, Chu-Vandermonde, Saalschutz, Dixon, Pfaff and Kummer-type finite forms, harmonic and hyperharmonic numbers, partial-fraction telescoping, trigonometric sums and Dirichlet/Fejer kernels, roots-of-unity and Gauss sums, floor/ceiling/fractional-part sums with Hermite, Beatty, Dedekind sums and lattice-point counts, gcd/lcm/divisor/phi/Moebius sums with the hyperbola method and the Dirichlet divisor and Gauss circle problems, sums over primes at identity level, q-sums with q-binomial and q-Vandermonde, hypergeometric-term and orthogonal-polynomial sums), summation by parts and Abel transformation with finite Dirichlet/Abel tests, Gosper decision statements and implemented examples, Zeilberger creative telescoping, WZ pairs, Abramov, Petkovsek Hyper, Karr and holonomic recurrences, Euler-Maclaurin, Boole, Ramanujan, zeta-regularised and Abel-Plana summation, multiple sums and exchange conditions, sums over subsets, permutations and compositions, sums of named sequences (Fibonacci, Lucas, Pell, Catalan, Motzkin, Bell, Stirling, Eulerian, Lah, derangement and partition numbers), Newton-Girard and symmetric-function sums, discrete quadrature weights as sums, generated verified tables, and a closing part of fallback and approximation methods (asymptotic summation with error control, fast evaluation of huge sums by binary splitting, hyperbola, Lucy_Hedgehog, Meissel-Lehmer, Du Jiao and powerful-number sieves, convergence acceleration, compensated and exact accumulation, Monte Carlo estimators, certification).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `edbd2df9` | `Rule` | `Forward Difference Operator` | `Delta f(k) = f(k+1) - f(k); shift operator E f(k) = f(k+1); Delta = E - 1; the backward difference is nabla f(k) = f(k) - f(k-1) = Delta f(k-1)` |
| 1 | `9c8cafc3` | `Rule` | `Antidifference (Indefinite Sum)` | `F = Delta**(-1) f means Delta F = f, i.e. F(k+1) - F(k) = f(k); written F(k) = sum f(k) delta k; on the reals F is determined only up to adding a 1-periodic function C(k) (C(k+1) = C(k))` |
| 2 | `4df22fd9` | `Rule` | `Antidifference on the Integers` | `on the domain Z (or N) the 1-periodic ambiguity reduces to an additive constant C, since a function C on Z with C(k+1) = C(k) is constant; two antidifferences on Z differ by a constant` |
| 3 | `d625f777` | `Rule` | `Fundamental Theorem of Discrete Calculus (half-open form)` | `if Delta F = f on the integers a <= k < b then sum_(k=a..b-1) f(k) = F(b) - F(a) (integers a <= b); the empty sum (b = a) is 0` |
| 4 | `58dd1073` | `Rule` | `Fundamental Theorem (closed-interval form)` | `sum_(k=a..b) f(k) = F(b+1) - F(a) with Delta F = f; with G(k) = F(k+1) (so nabla G = f) this reads sum_(k=a..b) f(k) = G(b) - G(a-1)` |
| 5 | `d9c7e650` | `Rule` | `Discrete Differentiation of a Sum` | `Delta_n sum_(k=a..n-1) f(k) = f(n) for every n >= a: the indefinite sum with fixed lower limit is an antidifference (discrete analogue of d/dx integral(a..x) f = f(x))` |
| 6 | `e20d960d` | `Rule` | `Sum Over an Empty and a Reversed Range` | `sum_(k=a..b) f(k) = 0 for b = a-1; sum_(k=a..b) f(k) = -sum_(k=b+1..a-1) f(k) for b < a-1 (the convention that keeps additivity valid for all integers)` |
| 7 | `a46a6463` | `Rule` | `Additivity of Definite Sums` | `sum_(k=a..b) f(k) + sum_(k=b+1..c) f(k) = sum_(k=a..c) f(k) for all integers a-1 <= b <= c (and for all b under the reversal convention); the analogue of integral additivity` |
| 8 | `674814dc` | `Rule` | `Linearity of Summation` | `sum_(k=a..b) (alpha*f(k) + beta*g(k)) = alpha*sum_(k=a..b) f(k) + beta*sum_(k=a..b) g(k); the operator Delta**(-1) is linear modulo periodic functions` |
| 9 | `227c2114` | `Rule` | `Index Shift and Reversal` | `sum_(k=a..b) f(k) = sum_(k=a+m..b+m) f(k-m) = sum_(k=a..b) f(a+b-k) (translation and reflection of the index)` |
| 10 | `4dd03d0c` | `Rule` | `Sum of a Constant` | `sum_(k=a..b) c = c*(b-a+1) for integers b >= a-1; Delta**(-1) c = c*k + C` |
| 11 | `ccf4b72e` | `Rule` | `Delta of a Product` | `Delta(u v)(k) = u(k) Delta v(k) + v(k+1) Delta u(k) = u(k+1) v(k+1) - u(k) v(k); symmetric form u Delta v + v Delta u + Delta u Delta v` |
| 12 | `8ced7282` | `Rule` | `Delta of a Quotient` | `Delta(u/v)(k) = (v(k) Delta u(k) - u(k) Delta v(k)) / (v(k) v(k+1)) where v(k) v(k+1) != 0` |
| 13 | `0967b0ab` | `Rule` | `Leibniz Rule for Delta` | `Delta**n f(k) = sum_(j=0..n) (-1)**(n-j) C(n,j) f(k+j); conversely f(k+n) = sum_(j=0..n) C(n,j) Delta**j f(k) (Newton forward formula)` |
| 14 | `83ab2db2` | `Rule` | `Newton Series of the Antidifference` | `if f(k) = sum_(j>=0) C(k,j) Delta**j f(0) (finite sum for polynomial f) then F(k) = sum_(j>=0) C(k,j+1) Delta**j f(0) satisfies Delta F = f and F(0) = 0; so sum_(k=0..n-1) f(k) = sum_(j>=0) C(n,j+1) Delta**j f(0)` |
| 15 | `8293a138` | `Rule` | `Antidifference of a Polynomial` | `a polynomial f of degree d has an antidifference that is a polynomial of degree d+1, unique up to a constant; consequently sum_(k=0..n-1) f(k) is a polynomial in n of degree d+1 vanishing at n = 0 (degree check by (d+2)-th difference)` |
| 16 | `fbe61765` | `Rule` | `Integral-Sum Comparison for Monotone Terms` | `for f positive nonincreasing: integral(a..b+1) f(x) dx <= sum_(k=a..b) f(k) <= f(a) + integral(a..b) f(x) dx; for H_n this gives log(n+1) <= H_n <= 1 + log(n)` |
| 17 | `e132510b` | `Rule` | `Antidifference of a Periodic Function` | `if f(k+m) = f(k) and s = sum_(k=0..m-1) f(k) then Delta**(-1) f(k) = (s/m)*k + g(k) with g m-periodic; the period sum s is the only obstruction to a periodic antidifference` |
| 18 | `a70d7d45` | `Rule` | `Antidifference by Series for Decaying Terms: if f(k)` | `0 fast enough then F(k) = -sum_(j>=0) f(k+j) is an antidifference (Delta F = f); if f(k) -> 0 as k -> -inf then F(k) = sum_(j>=1) f(k-j) is one; they differ from each other by a constant` |
| 19 | `1bf98a9c` | `Rule` | `Euler-Maclaurin Form of the Antidifference` | `formally Delta**(-1) = (e**D - 1)**(-1) = D**(-1) - 1/2 + sum_(j>=1) B_(2j)/(2j)! D**(2j-1) (asymptotic series; exact on polynomials, see Euler-Maclaurin chapter)` |
| 20 | `a6603a47` | `Rule` | `Telescoping Sum` | `sum_(k=a..b) (g(k+1) - g(k)) = g(b+1) - g(a); sum_(k=a..b) (g(k) - g(k+m)) = sum_(j=0..m-1) (g(a+j) - g(b+1+j)) for integer m >= 1` |
| 21 | `ee390a03` | `Rule` | `Product Telescoping` | `prod_(k=a..b) g(k+1)/g(k) = g(b+1)/g(a) for g nonvanishing; the multiplicative fundamental theorem` |
| 22 | `fee82d72` | `Rule` | `Cocycle Characterisation of Definite Sums` | `a two-index function S(a,b) is a definite sum sum_(k=a..b-1) f(k) of a unique f iff S(a,b) + S(b,c) = S(a,c) and S(a,a) = 0; then f(k) = S(k,k+1) and F(x) = S(0,x) is an antidifference` |
| 23 | `3da6d9ea` | `Rule` | `Falling-Factorial Notation (Concrete Mathematics)` | `sum f(x) delta x = F(x) + C; sum_a^b f(x) delta x = F(b) - F(a) = sum_(k=a..b-1) f(k); x**(m falling) = x(x-1)...(x-m+1) is the discrete power with Delta x**(m falling) = m x**((m-1) falling)` |
| 24 | `48287cce` | `Rule` | `Sum Followed by Difference` | `Delta Delta**(-1) f = f; Delta**(-1) Delta f = f + C (C constant on Z): sum and difference are inverse only up to the constant, as integral and derivative` |
| 25 | `086d7087` | `Rule` | `Cauchy Repeated Summation Formula` | `the m-fold iterated indefinite sum with zero initial values is Delta**(-m) f(n) = sum_(k=0..n-1) C(n-1-k, m-1) f(k) (n >= 0, m >= 1); generating function: sum_n Delta**(-m) f(n) x**n = (x/(1-x))**m * sum_n f(n) x**n` |
| 26 | `16738433` | `Rule` | `Abel Summation Convention for Indefinite Products` | `the multiplicative antidifference of g is P with P(k+1)/P(k) = g(k): P(k) = prod_(j=0..k-1) g(j) times a 1-periodic nonzero factor; Gamma(k+a) is the antidifference-product of k+a` |
| 27 | `bfe515b0` | `Rule` | `Difference-Sum Duality with Differentiation: Delta**(-1) corresponds to integration, Delta to differentiation, falling powers x**(m falling) to x**m, 2**x to e**x, and C(x,m) to x**m/m!; the binomial-basis dictionary turns Delta into the shift of the index m` | `m-1: Delta C(x,m) = C(x,m-1)` |


#### P01.C02 Antidifferences of Basic Functions  (leaves 28..43, 16 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Powers, factorial powers and binomials** | |
| 28 | `82ffd240` | `Row` | `Delta k**(m falling), m >= 1` | `Delta k**(m falling) = m*k**((m-1) falling); hence sum_(k=a..b-1) k**(m falling) = (b**((m+1) falling) - a**((m+1) falling))/(m+1)` |
| 29 | `51d46baf` | `Row` | `Delta k**(m rising), m >= 1` | `Delta k**(m rising) = m*(k+1)**((m-1) rising) with k**(m rising) = k(k+1)...(k+m-1); sum_(k=0..n-1) (k+1)**((m-1) rising) = n**(m rising)/m` |
| 30 | `c5a31de7` | `Row` | `Delta of negative falling power` | `k**((-m) falling) = 1/((k+1)(k+2)...(k+m)); Delta k**((-m) falling) = -m*k**((-m-1) falling); for m >= 2: sum_(k=a..b-1) 1/((k+1)...(k+m)) = (1/(m-1))*(1/((a+1)...(a+m-1)) - 1/((b+1)...(b+m-1)))` |
| 31 | `dcb9046b` | `Row` | `Delta C(k,m)` | `Delta C(k,m) = C(k,m-1) (Pascal); sum_(k=a..b-1) C(k,m-1) = C(b,m) - C(a,m) for integers a <= b, m >= 1` |
| 32 | `9a85e798` | `Row` | `Delta k**2, Delta k**3` | `Delta k**2 = 2k+1; Delta k**3 = 3k**2+3k+1; Delta k**4 = 4k**3+6k**2+4k+1; Delta k**m = sum_(j=0..m-1) C(m,j) k**j` |
| 33 | `ba465639` | `Row` | `Delta of Stirling-basis powers` | `k**m = sum_(j=0..m) S2(m,j)*k**(j falling), so sum_(k=0..n-1) k**m = sum_(j=0..m) S2(m,j)*n**((j+1) falling)/(j+1) with S2 the Stirling numbers of the second kind` |
| | | | **Exponentials and products with exponentials** | |
| 34 | `4aa9f575` | `Row` | `Delta a**k` | `Delta a**k = (a-1)*a**k, so sum_(k=a0..b-1) a**k = (a**b - a**a0)/(a-1) for a != 1` |
| 35 | `96e3df44` | `Row` | `Delta k*a**k` | `Delta (k*a**k) = a**k*((a-1)*k + a); antidifference of k*a**k is a**k*(k/(a-1) - a/(a-1)**2) for a != 1` |
| 36 | `8a19b775` | `Row` | `Delta of Gamma` | `Delta Gamma(x) = (x-1)*Gamma(x); Delta (k! ) = k*k!; sum_(k=1..n) k*k! = (n+1)! - 1` |
| 37 | `9e3e4252` | `Row` | `Delta of 2**k and 3**k times factorial base` | `Delta (k!) = k*k!; Delta (2**k) = 2**k; sum_(k=0..n-1) 2**k = 2**n - 1; sum_(k=0..n-1) k*2**k = (n-2)*2**n + 2` |
| | | | **Digamma, harmonic and logarithm** | |
| 38 | `aa9d11fe` | `Row` | `Delta psi(x)` | `Delta psi(x) = psi(x+1) - psi(x) = 1/x; so H_n = psi(n+1) + gamma and sum_(k=a..b-1) 1/(k+c) = psi(b+c) - psi(a+c) for c not a nonpositive integer` |
| 39 | `1f98d455` | `Row` | `Delta H_k` | `Delta H_k = 1/(k+1); sum_(k=1..n) H_k = (n+1)*H_n - n; sum_(k=1..n) 1/k = H_n` |
| 40 | `86b7fd92` | `Row` | `Delta log Gamma` | `Delta log Gamma(x) = log x; so sum_(k=1..n-1) log k = log Gamma(n) = log((n-1)!)` |
| 41 | `fbe1a1ae` | `Row` | `Sum of k*H_k` | `sum_(k=1..n) k*H_k = (n(n+1)/2)*H_(n+1) - n(n+1)/4 (n >= 1)` |
| | | | **Alternating and parity-dependent terms** | |
| 42 | `05419085` | `Row` | `Delta (-1)**k` | `Delta (-1)**k = -2*(-1)**k, so sum_(k=a..b-1) (-1)**k = ((-1)**a - (-1)**b)/2` |
| 43 | `819467cd` | `Row` | `Delta of floor(k/2)` | `Delta floor(k/2) = (1 - (-1)**k)/2 = [k odd]; sum_(k=0..n-1) floor(k/2) = floor((n-1)**2/4)... exact: sum_(k=0..n-1) floor(k/2) = floor(n**2/4) - floor(n/2)... standard: sum_(k=0..n) floor(k/2) = floor(n**2/4)` |


#### P01.C03 Power Sums: Faulhaber and Bernoulli Polynomials  (leaves 44..80, 37 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 44 | `e55461c3` | `Rule` | `Faulhaber Formula` | `sum_(k=1..n) k**p = (1/(p+1))*sum_(j=0..p) C(p+1,j)*B_j^+*n**(p+1-j) with B_1^+ = +1/2 and B_j^+ = B_j otherwise (p >= 0 integer, n >= 0)` |
| 45 | `9d324bb2` | `Rule` | `Bernoulli Polynomial Antidifference` | `sum_(k=a..b-1) k**p = (B_(p+1)(b) - B_(p+1)(a))/(p+1) (p >= 0, integers a <= b); equivalently Delta B_(p+1)(x) = (p+1)*x**p` |
| 46 | `c59da438` | `Rule` | `Bernoulli Polynomial Difference Equation` | `B_m(x+1) - B_m(x) = m*x**(m-1) (m >= 1), with B_m(x) = sum_(j=0..m) C(m,j) B_j x**(m-j) and B_1 = -1/2` |
| 47 | `09c56d40` | `Rule` | `Bernoulli Number Recurrence` | `sum_(j=0..m) C(m+1,j) B_j = 0 for m >= 1, B_0 = 1 (gives B_1 = -1/2); with B_1^+ = +1/2 use sum_(j=0..m-1) C(m,j) B_j = 0 for m >= 2` |
| 48 | `92e7930f` | `Rule` | `Bernoulli Generating Function` | `t/(e**t - 1) = sum_(n>=0) B_n t**n/n! (\|t\| < 2*pi); t*e**(x*t)/(e**t - 1) = sum_(n>=0) B_n(x) t**n/n!` |
| 49 | `175b9b7a` | `Rule` | `Faulhaber Polynomial in Descending Powers` | `sum_(k=1..n) k**p = n**(p+1)/(p+1) + n**p/2 + sum_(j>=1, 2j <= p) (B_(2j)/(2j)!)*p!/(p-2j+1)! * n**(p-2j+1) (p >= 1)` |
| 50 | `f47a94e0` | `Rule` | `Power Sum Parity` | `P_p(n) = sum_(k=1..n) k**p satisfies P_p(-n-1) = (-1)**(p+1) P_p(n) as polynomials (p >= 1); so P_p is even or odd about n = -1/2 according to p odd or even` |
| 51 | `d4ebe9d2` | `Rule` | `Sums of Odd Powers Factor Through n(n+1)` | `for odd p >= 3, sum_(k=1..n) k**p is a polynomial in the triangular number T = n(n+1)/2 of degree (p+1)/2, divisible by T**2 (Jacobi); for even p it equals (2n+1) times a polynomial in T, e.g. sum k**4 = (2n+1)*T*(6T-1)/15 and sum k**5 = T**2*(4T-1)/3` |
| 52 | `cf0d57e9` | `Rule` | `Nicomachus Theorem` | `sum_(k=1..n) k**3 = (sum_(k=1..n) k)**2 = (n(n+1)/2)**2` |
| 53 | `77a7bdce` | `Rule` | `Bernoulli Polynomial Symmetry and Multiplication` | `B_m(1-x) = (-1)**m B_m(x); B_m(x+1) = B_m(x) + m x**(m-1); multiplication theorem B_m(r x) = r**(m-1) sum_(j=0..r-1) B_m(x + j/r) (r >= 1)` |
| 54 | `8eb65771` | `Rule` | `Bernoulli Polynomial Derivative and Integral` | `B_m'(x) = m*B_(m-1)(x) (m >= 1); integral(0..1) B_m(x) dx = 0 for m >= 1; B_m(0) = B_m and B_m(1) = B_m for m != 1, B_1(1) = +1/2` |
| 55 | `4b5233d4` | `Rule` | `Raabe Multiplication Theorem for Power Sums` | `sum_(j=0..r-1) B_m(x + j/r) = r**(1-m)*B_m(r*x) (m >= 0, r >= 1 integer); at x = 0, m >= 2 gives sum_(j=0..r-1) B_m(j/r) = r**(1-m) B_m` |
| 56 | `15a7ecde` | `Rule` | `Faulhaber Sum from Stirling Numbers of the Second Kind` | `sum_(k=0..n) k**p = sum_(j=0..p) S2(p,j)*(n+1)**((j+1) falling)/(j+1) (p >= 0); here (n+1)**((j+1) falling) = (n+1)n...(n-j+1)` |
| 57 | `3d3b73c9` | `Rule` | `Power Sum as Binomial Combination (Eulerian)` | `sum_(k=0..n) k**p = sum_(j=0..p-1) A(p,j)*C(n+1+j, p+1) for p >= 1 where A(p,j) are Eulerian numbers (Worpitzky identity)` |
| 58 | `0f6a758c` | `Rule` | `Worpitzky Identity` | `x**m = sum_(k=0..m-1) A(m,k)*C(x+k, m) for m >= 1 (Eulerian numbers A(m,k), k=0..m-1, as polynomial identity in x)` |
| 59 | `a4360bcd` | `Rule` | `Alternating Power Sum (Euler Polynomials)` | `sum_(k=0..n-1) (-1)**k k**p = (E_p(0) - (-1)**n E_p(n))/2 with Euler polynomials E_p(x) satisfying E_p(x+1) + E_p(x) = 2 x**p (p >= 0)` |
| 60 | `8ea9e01d` | `Rule` | `Euler Polynomial Difference Equation` | `E_m(x+1) + E_m(x) = 2*x**m (m >= 0); E_m(x) = (2/(m+1))*(B_(m+1)(x) - 2**(m+1) B_(m+1)(x/2))` |
| 61 | `5a527eec` | `Rule` | `Genocchi and Tangent Number Link` | `E_m(0) = -2*(2**(m+1) - 1)*B_(m+1)/(m+1) for m >= 1 (so E_m(0) = 0 for even m >= 2); sum_(k=0..n-1) (-1)**k k**p for p >= 1 uses these constants` |
| 62 | `e40936d0` | `Rule` | `Sum of Powers of Odd Integers` | `sum_(k=1..n) (2k-1)**p = sum_(k=1..2n) k**p - 2**p sum_(k=1..n) k**p; for p=1 equals n**2, p=2 equals n(2n-1)(2n+1)/3, p=3 equals n**2(2n**2-1)` |
| 63 | `d88ac995` | `Rule` | `Sum of Powers of Even Integers` | `sum_(k=1..n) (2k)**p = 2**p*sum_(k=1..n) k**p (p >= 0)` |
| 64 | `2a18563c` | `Rule` | `Sum of Fourth Powers of Odd Integers` | `sum_(k=1..n) (2k-1)**4 = n(2n-1)(2n+1)(12n**2-7)/15` |
| 65 | `75a4973a` | `Rule` | `Sum Over Arithmetic Progression of Powers` | `sum_(k=0..n-1) (a + k*d)**p = d**p*(B_(p+1)(a/d + n) - B_(p+1)(a/d))/(p+1) (d != 0, p >= 0)` |
| 66 | `39fe202d` | `Rule` | `Sum of Reciprocal Powers Antidifference Fails` | `Delta**(-1) k**p for integer p <= -2 has no closed form in elementary terms; it equals (-1)**(-p-1)*psi^(-p-1)(k)/(-p-1)! (polygamma), e.g. sum_(k=1..n) 1/k**2 = zeta(2) - psi^(1)(n+1) = H_n^(2)` |
| 67 | `be1a9b21` | `Rule` | `Sum of Falling Powers Product` | `sum_(k=0..n-1) k**(j falling) * (n-1-k)**(m falling) = j! m!/(j+m+1)! * n**((j+m+1) falling) (discrete beta integral)` |
| 68 | `bebebcd5` | `Rule` | `Sum of Products of Consecutive Integers` | `sum_(k=1..n) k(k+1) = n(n+1)(n+2)/3; sum_(k=1..n) k(k+1)(k+2) = n(n+1)(n+2)(n+3)/4; in general sum_(k=1..n) k**(m rising) = n**((m+1) rising)/(m+1) hence sum k(k+1)...(k+m-1) = n(n+1)...(n+m)/(m+1)` |
| | | | **Explicit Faulhaber polynomials sum_(k=1..n) k**p (verified p = 1..12)** | |
| 69 | `2993d6a7` | `Row` | `Faulhaber polynomial, p = 1` | `sum_(k=1..n) k**1 = (n**2 + n)/2` |
| 70 | `2a93d83a` | `Row` | `Faulhaber polynomial, p = 2` | `sum_(k=1..n) k**2 = (2*n**3 + 3*n**2 + n)/6` |
| 71 | `2b93d9cd` | `Row` | `Faulhaber polynomial, p = 3` | `sum_(k=1..n) k**3 = (n**4 + 2*n**3 + n**2)/4` |
| 72 | `2493cec8` | `Row` | `Faulhaber polynomial, p = 4` | `sum_(k=1..n) k**4 = (6*n**5 + 15*n**4 + 10*n**3 - n)/30` |
| 73 | `2593d05b` | `Row` | `Faulhaber polynomial, p = 5` | `sum_(k=1..n) k**5 = (2*n**6 + 6*n**5 + 5*n**4 - n**2)/12` |
| 74 | `2693d1ee` | `Row` | `Faulhaber polynomial, p = 6` | `sum_(k=1..n) k**6 = (6*n**7 + 21*n**6 + 21*n**5 - 7*n**3 + n)/42` |
| 75 | `2793d381` | `Row` | `Faulhaber polynomial, p = 7` | `sum_(k=1..n) k**7 = (3*n**8 + 12*n**7 + 14*n**6 - 7*n**4 + 2*n**2)/24` |
| 76 | `2093c87c` | `Row` | `Faulhaber polynomial, p = 8` | `sum_(k=1..n) k**8 = (10*n**9 + 45*n**8 + 60*n**7 - 42*n**5 + 20*n**3 - 3*n)/90` |
| 77 | `2193ca0f` | `Row` | `Faulhaber polynomial, p = 9` | `sum_(k=1..n) k**9 = (2*n**10 + 10*n**9 + 15*n**8 - 14*n**6 + 10*n**4 - 3*n**2)/20` |
| 78 | `0abacfb5` | `Row` | `Faulhaber polynomial, p = 10` | `sum_(k=1..n) k**10 = (6*n**11 + 33*n**10 + 55*n**9 - 66*n**7 + 66*n**5 - 33*n**3 + 5*n)/66` |
| 79 | `09bace22` | `Row` | `Faulhaber polynomial, p = 11` | `sum_(k=1..n) k**11 = (2*n**12 + 12*n**11 + 22*n**10 - 33*n**8 + 44*n**6 - 33*n**4 + 10*n**2)/24` |
| 80 | `08bacc8f` | `Row` | `Faulhaber polynomial, p = 12` | `sum_(k=1..n) k**12 = (210*n**13 + 1365*n**12 + 2730*n**11 - 5005*n**9 + 8580*n**7 - 9009*n**5 + 4550*n**3 - 691*n)/2730` |


#### P01.C04 Bernoulli, Euler, Genocchi and Tangent Numbers  (leaves 81..101, 21 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Bernoulli numbers B_n (B_1 = -1/2); B_n = 0 for odd n >= 3** | |
| 81 | `8d7fc2e4` | `Row` | `B_n, n in 0, 1` | `B_0 = 1, B_1 = -1/2` |
| 82 | `9e6fbedf` | `Row` | `B_n, n in 2, 4, 6, 8` | `B_2 = 1/6, B_4 = -1/30, B_6 = 1/42, B_8 = -1/30` |
| 83 | `f4fe06ff` | `Row` | `B_n, n in 10, 12, 14, 16` | `B_10 = 5/66, B_12 = -691/2730, B_14 = 7/6, B_16 = -3617/510` |
| 84 | `59bdca0a` | `Row` | `B_n, n in 18, 20, 22` | `B_18 = 43867/798, B_20 = -174611/330, B_22 = 854513/138` |
| 85 | `0db2af54` | `Row` | `B_n, n in 24, 26, 28, 30` | `B_24 = -236364091/2730, B_26 = 8553103/6, B_28 = -23749461029/870, B_30 = 8615841276005/14322` |
| 86 | `8b3e3889` | `Row` | `B_32, B_34, B_36` | `B_32 = -7709321041217/510, B_34 = 2577687858367/6, B_36 = -26315271553053477373/1919190` |
| | | | **Rules** | |
| 87 | `0bef8893` | `Rule` | `Euler Convolution of Bernoulli Numbers` | `sum_(j=0..m) C(m,j) B_j B_(m-j) = -m*B_(m-1) - (m-1)*B_m for m >= 2 (B_1 = -1/2)` |
| 88 | `8ffd344b` | `Rule` | `Von Staudt-Clausen Theorem` | `B_(2n) + sum_(p prime, (p-1) \| 2n) 1/p is an integer (n >= 1); hence the denominator of B_(2n) is prod_(p-1 divides 2n) p, squarefree and divisible by 6` |
| 89 | `e89f4805` | `Rule` | `Bernoulli Number Sign and Growth: sign(B_(2n)) = (-1)**(n+1); \|B_(2n)\| = 2*(2n)!*zeta(2n)/(2*pi)**(2n) ~ 4*sqrt(pi*n)*(n/(pi*e))**(2n) as n` | `inf` |
| 90 | `d776fe89` | `Rule` | `Zeta Even Values via Bernoulli` | `zeta(2n) = (-1)**(n+1) * B_(2n) * (2*pi)**(2n) / (2*(2n)!) (n >= 1)` |
| 91 | `7baf1c21` | `Rule` | `Faulhaber Umbral Form: sum_(k=0..n-1) k**p = ((B + n)**(p+1) - B**(p+1))/(p+1) with the umbral rule B**j` | `B_j (B_1 = -1/2); sum_(k=1..n) k**p = ((B + n + 1)**(p+1) - B**(p+1))/(p+1)` |
| 92 | `0163eaca` | `Rule` | `Akiyama-Tanigawa Algorithm` | `start a_(0,m) = 1/(m+1); a_(j,m) = (m+1)*(a_(j-1,m) - a_(j-1,m+1)); then a_(m,0) = B_m^+ (B_1 = +1/2); exact rational arithmetic is stable, cost O(n**2) operations for B_0..B_n` |
| 93 | `50e386ba` | `Rule` | `Seidel Triangle for Bernoulli Numbers` | `the boustrophedon recurrence for Genocchi/tangent numbers; Bernoulli numbers follow from the tangent numbers T_n = \|2**(2n)*(2**(2n)-1)*B_(2n)/(2n)\| (T_1..T_5 = 1, 2, 16, 272, 7936)` |
| 94 | `1cec8201` | `Rule` | `Tangent Number Table` | `tan x = sum_(n>=1) T_n x**(2n-1)/(2n-1)! with T_n = 1, 2, 16, 272, 7936, 353792, 22368256 (n=1..7); T_n = 2**(2n)*(2**(2n)-1)*\|B_(2n)\|/(2n)` |
| 95 | `09e71927` | `Rule` | `Genocchi Numbers` | `G_n = 2*(1 - 2**n)*B_n; values G_2, G_4, G_6, G_8, G_10 = -1, 1, -3, 17, -155 (up to the sign convention \|G\| = 1, 1, 3, 17, 155); generating function 2t/(e**t + 1) = sum G_n t**n/n!` |
| 96 | `bd922798` | `Rule` | `Euler Numbers Table` | `sech t = sum E_n t**n/n!: E_0 = 1, E_2 = -1, E_4 = 5, E_6 = -61, E_8 = 1385, E_10 = -50521, E_12 = 2702765, odd-index values 0; sum_(j=0..m) C(m,j) E_j = 0 type recurrence via (E + 1)**m + (E - 1)**m = 0 (m >= 1) umbrally` |
| 97 | `ceeeb759` | `Rule` | `Euler Number Recurrence` | `sum_(k=0..n) C(2n,2k) E_(2k) = 0 for n >= 1; \|E_(2n)\| are the secant numbers 1, 1, 5, 61, 1385, 50521 counting alternating permutations of even length` |
| 98 | `c415864a` | `Rule` | `Alternating Permutations (Andre)` | `the number A_n of alternating (up-down) permutations of [n] has e.g.f. sec x + tan x = sum A_n x**n/n!; A_n = 1, 1, 1, 2, 5, 16, 61, 272, 1385 (n = 0..8)` |
| 99 | `88199207` | `Rule` | `Kummer Congruence` | `for an odd prime p and even integers m, n >= 2 not divisible by p-1 with m = n mod (p-1): B_m/m = B_n/n modulo p (both sides p-integral); example p = 7: B_8/8 = -1/240 and B_2/2 = 1/12 agree mod 7` |
| 100 | `239da8fc` | `Rule` | `Bernoulli Polynomial Fourier Expansion` | `for 0 <= x <= 1 and m >= 2: B_m(x) = -2*m!*sum_(k>=1) cos(2*pi*k*x - pi*m/2)/(2*pi*k)**m; for m = 1 valid on 0 < x < 1` |
| 101 | `24213cbc` | `Rule` | `Periodic Bernoulli Function` | `P_m(x) = B_m(x - floor(x)) is the 1-periodic extension (continuous for m >= 2); the remainder kernel of Euler-Maclaurin; P_m'(x) = m*P_(m-1)(x) for m >= 3 and for m = 2 away from integers` |


#### P01.C05 Geometric, Arithmetic-Geometric and Polynomial-Exponential Sums  (leaves 102..122, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 102 | `33436d8e` | `Rule` | `Finite Geometric Sum` | `sum_(k=0..n-1) x**k = (x**n - 1)/(x - 1) (x != 1); = n for x = 1; factorisation x**n - 1 = (x - 1)*sum_(k=0..n-1) x**k` |
| 103 | `069cf16f` | `Rule` | `Geometric Sum Between Arbitrary Limits` | `sum_(k=m..n) x**k = (x**(n+1) - x**m)/(x - 1) (x != 1, integers m <= n+1)` |
| 104 | `d25acd17` | `Rule` | `Geometric Sum with Step` | `sum_(k=0..n-1) x**(s*k) = (x**(s*n) - 1)/(x**s - 1) when x**s != 1; sum of x**(a + d*k) = x**a*(x**(d*n) - 1)/(x**d - 1)` |
| 105 | `f4751be5` | `Rule` | `Infinite Geometric Series (limit of the finite sum)` | `lim_(n->inf) sum_(k=0..n-1) x**k = 1/(1 - x) for \|x\| < 1; the finite sum equals (1 - x**n)/(1 - x) so the truncation error after n terms is x**n/(1-x)` |
| 106 | `ba458ed8` | `Rule` | `Arithmetic-Geometric Sum` | `sum_(k=0..n-1) k*x**k = x*(1 - n*x**(n-1) + (n-1)*x**n)/(1 - x)**2 (x != 1)` |
| 107 | `2dd780fe` | `Rule` | `General Arithmetic-Geometric Sum` | `sum_(k=0..n-1) (a + k*d)*x**k = (a - (a + (n-1)*d)*x**n)/(1 - x) + d*x*(1 - x**(n-1))/(1 - x)**2 (x != 1)` |
| 108 | `8d2192d7` | `Rule` | `Sum of k*2**k` | `sum_(k=0..n) k*2**k = (n-1)*2**(n+1) + 2` |
| 109 | `0e929a0f` | `Rule` | `Sum of k**2 * x**k` | `sum_(k=0..n) k**2*x**k = x*(1 + x - (n+1)**2*x**n + (2*n**2 + 2*n - 1)*x**(n+1) - n**2*x**(n+2))/(1 - x)**3 (x != 1)` |
| 110 | `a17baad2` | `Rule` | `Polynomial Times Exponential Antidifference Structure` | `if P is a polynomial of degree d and x != 1 then Delta**(-1)(P(k)*x**k) = Q(k)*x**k with Q a polynomial of degree exactly d, the unique solution of x*Q(k+1) - Q(k) = P(k); for x = 1 the antidifference is a polynomial of degree d+1` |
| 111 | `fc9a5a14` | `Rule` | `Operator Method for Polynomial Times Exponential` | `Delta**(-1)(x**k*P(k)) = x**k*(x*E - 1)**(-1) P(k) = x**k*(1/(x-1))*sum_(j>=0) (-x/(x-1))**j Delta**j P(k) (finite sum for polynomial P, x != 1)` |
| 112 | `8313ddcf` | `Rule` | `Sum of Binomial-Weighted Geometric (Binomial Theorem)` | `sum_(k=0..n) C(n,k) x**k = (1+x)**n; sum_(k=0..n) k*C(n,k) x**k = n*x*(1+x)**(n-1); sum_(k=0..n) k**2 C(n,k) x**k = n*x*(1+x)**(n-2)*(1 + n*x)` |
| 113 | `9f1fb3d2` | `Rule` | `Sum of Geometric Progression of Mixed Parity` | `sum_(k=0..2n-1) (-1)**k x**k = (1 - x**(2n))/(1 + x) (x != -1); sum_(k=0..n) x**(2k) = (x**(2n+2) - 1)/(x**2 - 1)` |
| 114 | `95594ccc` | `Rule` | `Sum of Powers of Two` | `sum_(k=0..n-1) 2**k = 2**n - 1; sum_(k=0..n-1) 4**k = (4**n - 1)/3; sum_(k=0..n-1) 2**k*k = (n-2)*2**n + 2; sum_(k=1..n) k*2**(n-k) = 2**(n+1) - n - 2` |
| 115 | `bc0496f4` | `Rule` | `Sum of Reciprocal Powers of Two` | `sum_(k=1..n) 1/2**k = 1 - 1/2**n; sum_(k=1..n) k/2**k = 2 - (n+2)/2**n; sum_(k=1..n) k**2/2**k = 6 - (n**2 + 4n + 6)/2**n` |
| 116 | `45dfc08e` | `Rule` | `Sum of k**3 over 2**k` | `sum_(k=1..n) k**3/2**k = 26 - (n**3 + 6n**2 + 18n + 26)/2**n` |
| 117 | `8d63aeb5` | `Rule` | `Fubini (Ordered Bell) Sum Link: sum_(k>=0) k**n/2**(k+1) = Fubini number a(n) = sum_(j=0..n) j! S2(n,j) (1, 1, 3, 13, 75, 541); finite truncations sum_(k=0..N) k**n/2**(k+1)` | `a(n) with error O(N**n/2**N)` |
| 118 | `97e6b156` | `Rule` | `Sum of x**k over a Residue Class` | `sum_(0 <= k < n, k = r mod m) x**k = x**r*(x**(m*t) - 1)/(x**m - 1) with t = max(0, ceil((n-r)/m)) the number of terms (0 <= r < m, x**m != 1)` |
| 119 | `164fe204` | `Rule` | `Sum of k*k!` | `sum_(k=1..n) k*k! = (n+1)! - 1; sum_(k=0..n) (k**2+1)*k! = n*(n+1)! + 1` |
| 120 | `ff89210d` | `Rule` | `Sum of k/(k+1)! (Telescoping Factorial)` | `sum_(k=1..n) k/(k+1)! = 1 - 1/(n+1)!` |
| 121 | `8f0f0c7b` | `Rule` | `Sum of Truncated Exponential Series Identity` | `sum_(k=0..n) x**k/k! is not Gosper-summable in k, but sum_(k=0..n) k*x**k/k! = x*sum_(k=0..n-1) x**k/k!; and Delta_n sum_(k=0..n) x**k/k! = x**(n+1)/(n+1)!` |
| 122 | `46d8d9fc` | `Rule` | `Double Geometric Sum` | `sum_(0 <= j <= k <= n) x**j*y**k = (1/(1-y))*((1 - (x*y)**(n+1))/(1 - x*y) - y**(n+1)*(1 - x**(n+1))/(1 - x)) for x, y, x*y not equal to 1` |


#### P01.C06 Binomial Coefficient Sums and Identities  (leaves 123..162, 40 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 123 | `6fe42ef3` | `Rule` | `Pascal Rule` | `C(n,k) = C(n-1,k) + C(n-1,k-1) for integers n >= 1; valid for all real upper index n with C(x,k) = x(x-1)...(x-k+1)/k!` |
| 124 | `e7abdc97` | `Rule` | `Symmetry and Upper Negation` | `C(n,k) = C(n,n-k) for integers 0 <= k <= n; upper negation C(-x,k) = (-1)**k*C(x+k-1,k) for integer k >= 0 and any x` |
| 125 | `ca38d5d2` | `Rule` | `Absorption Identity` | `k*C(n,k) = n*C(n-1,k-1) (k >= 1); (n-k)*C(n,k) = n*C(n-1,k); C(n,k) = (n/k)*C(n-1,k-1)` |
| 126 | `132a2bef` | `Rule` | `Trinomial Revision` | `C(n,m)*C(m,k) = C(n,k)*C(n-k,m-k) (integers n >= m >= k >= 0); the multinomial form n!/(k!(m-k)!(n-m)!)` |
| 127 | `716bb01c` | `Rule` | `Binomial Theorem` | `(x+y)**n = sum_(k=0..n) C(n,k) x**k y**(n-k) (n >= 0 integer); Newton generalised: (1+z)**a = sum_(k>=0) C(a,k) z**k for \|z\| < 1, any complex a` |
| 128 | `64c3b6ce` | `Rule` | `Row Sum` | `sum_(k=0..n) C(n,k) = 2**n` |
| 129 | `9daa5285` | `Rule` | `Alternating Row Sum` | `sum_(k=0..n) (-1)**k C(n,k) = 0 for n >= 1 (and 1 for n = 0)` |
| 130 | `f50bf247` | `Rule` | `Even-Index Row Sum` | `sum_(k even) C(n,k) = sum_(k odd) C(n,k) = 2**(n-1) for n >= 1` |
| 131 | `32bb8b6b` | `Rule` | `Row Sum Weighted by k` | `sum_(k=0..n) k*C(n,k) = n*2**(n-1) (n >= 1)` |
| 132 | `bb836eb0` | `Rule` | `Row Sum Weighted by k Squared` | `sum_(k=0..n) k**2 C(n,k) = n(n+1)*2**(n-2) (n >= 2)` |
| 133 | `279d634e` | `Rule` | `Row Sum Weighted by k Cubed` | `sum_(k=0..n) k**3 C(n,k) = n**2 (n+3) 2**(n-3) (n >= 3)` |
| 134 | `7c259efc` | `Rule` | `Row Sum Weighted by Falling Factorial` | `sum_(k=0..n) k**(m falling)*C(n,k) = n**(m falling)*2**(n-m) (integers 0 <= m <= n)` |
| 135 | `9d984704` | `Rule` | `Alternating Weighted by Polynomial` | `sum_(k=0..n) (-1)**k C(n,k) P(k) = 0 for every polynomial P of degree < n; for P(k) = k**n it equals (-1)**n n! (finite-difference identity Delta**n x**n = n!)` |
| 136 | `5904eb6d` | `Rule` | `Alternating Sum with Stirling Numbers` | `sum_(k=0..n) (-1)**k C(n,k) k**m = (-1)**n n! S2(m,n) for all m >= 0 (n >= 0)` |
| 137 | `455726f9` | `Rule` | `Alternating Sum over 1/(k+1)` | `sum_(k=0..n) (-1)**k C(n,k)/(k+1) = 1/(n+1)` |
| 138 | `d4840824` | `Rule` | `Row Sum over 1/(k+1)` | `sum_(k=0..n) C(n,k)/(k+1) = (2**(n+1) - 1)/(n+1)` |
| 139 | `60269262` | `Rule` | `Beta-Function Binomial Sum` | `sum_(k=0..n) (-1)**k C(n,k)/(x+k) = n!/(x(x+1)...(x+n)) = 1/(x*C(x+n,n)) for x not a nonpositive integer` |
| 140 | `7310a121` | `Rule` | `Sum of Reciprocals of Binomials in a Row` | `sum_(k=0..n) 1/C(n,k) = ((n+1)/2**(n+1))*sum_(j=1..n+1) 2**j/j` |
| 141 | `9c8b9b1c` | `Rule` | `Alternating Reciprocal Binomial Row Sum` | `sum_(k=0..n) (-1)**k/C(n,k) = (n+1)/(n+2)*(1 + (-1)**n)` |
| 142 | `2fc28010` | `Rule` | `Partial Alternating Row Sum` | `sum_(k=0..m) (-1)**k C(n,k) = (-1)**m C(n-1,m) (n >= 1, 0 <= m <= n)` |
| 143 | `22d4a418` | `Rule` | `Upper Summation (Hockey Stick)` | `sum_(k=0..n) C(k,m) = C(n+1,m+1) (integers n, m >= 0); equivalently sum_(k=m..n) C(k,m) = C(n+1,m+1)` |
| 144 | `c8d0a08d` | `Rule` | `Parallel Summation` | `sum_(k=0..n) C(r+k,k) = C(r+n+1,n) (integers r, n >= 0); the diagonal hockey stick` |
| 145 | `d7c3f1f7` | `Rule` | `Chu-Vandermonde Identity` | `sum_(k=0..n) C(x,k) C(y,n-k) = C(x+y,n) for integer n >= 0 and any complex x, y (polynomial identity); special case x = m, y = r integers` |
| 146 | `74bde937` | `Rule` | `Vandermonde Convolution (Integer Form)` | `sum_(k=0..r) C(m,k) C(n,r-k) = C(m+n,r) (integers m, n, r >= 0)` |
| 147 | `80496cb9` | `Rule` | `Vandermonde with Shifted Index` | `sum_k C(r,m+k) C(s,n-k) = C(r+s,m+n) (integers r, s >= 0 and m, n >= 0, sum over all integers k with nonvanishing terms)` |
| 148 | `d9f256fd` | `Rule` | `Vandermonde with Upper Offset (Negation Form)` | `sum_(k=0..n) C(m+k,k) C(r+n-k,n-k) = C(m+r+n+1,n) (integers m, r, n >= 0)` |
| 149 | `dc374de0` | `Rule` | `Chu-Vandermonde Diagonal Form` | `sum_(k=0..n) C(k,j) C(n-k,m-j) = C(n+1,m+1) (integers 0 <= j <= m <= n)` |
| 150 | `44749934` | `Rule` | `Chu-Vandermonde as 2F1` | `2F1(-n,b;c;1) = (c-b)_n/(c)_n for integer n >= 0, c not in {0,-1,...,-(n-1)}; (x)_n rising factorial` |
| 151 | `5bd5a2a0` | `Rule` | `Sum of Squares of Binomials` | `sum_(k=0..n) C(n,k)**2 = C(2n,n); sum_(k=0..n) C(n,k) C(n,k+r) = C(2n,n+r)` |
| 152 | `7cf86239` | `Rule` | `Alternating Sum of Squares of Binomials` | `sum_(k=0..n) (-1)**k C(n,k)**2 = (-1)**(n/2) C(n,n/2) for n even, 0 for n odd` |
| 153 | `0a7be0e7` | `Rule` | `Weighted Sum of Squares of Binomials` | `sum_(k=0..n) k*C(n,k)**2 = n*C(2n-1,n-1) = n*C(2n,n)/2 (n >= 1)` |
| 154 | `c8db50f2` | `Rule` | `Sum of Squares of Binomials Weighted Square` | `sum_(k=0..n) k**2*C(n,k)**2 = n**2*C(2n-2,n-1) (n >= 1)` |
| 155 | `995ac676` | `Rule` | `Product of Two Binomials Dual Sum` | `sum_(k=0..n) C(m,k) C(n,k) = C(m+n,n) (integers m, n >= 0)` |
| 156 | `579586b4` | `Rule` | `Alternating Vandermonde Variant` | `sum_(k=0..n) (-1)**k C(n,k) C(2n-k,n) = 1 (n >= 0)` |
| 157 | `ee809175` | `Rule` | `Alternating Binomial Convolution (Inclusion-Exclusion Form)` | `sum_(k=0..m) (-1)**k C(m,k) C(n-k,r) = C(n-m,n-r) (integers 0 <= m, r <= n)` |
| 158 | `11e34348` | `Rule` | `Triple Binomial Sum (Dixon, Combinatorial Form)` | `sum_k (-1)**k C(a+b,a+k) C(b+c,b+k) C(c+a,c+k) = (a+b+c)!/(a! b! c!) (integers a, b, c >= 0, sum over all integers k)` |
| 159 | `792a72b9` | `Rule` | `Pfaff-Saalschutz Identity` | `3F2(-n,a,b;c,1+a+b-c-n;1) = (c-a)_n (c-b)_n / ((c)_n (c-a-b)_n) for integer n >= 0 (balanced terminating series: c + (1+a+b-c-n) = a + b + 1 - n)` |
| 160 | `1ef6a934` | `Rule` | `Pfaff-Kummer Transformation (Terminating)` | `2F1(-n,b;c;z) = (1-z)**n * 2F1(-n,c-b;c;z/(z-1)) for integer n >= 0, z != 1 (Pfaff); polynomial identity in z` |
| 161 | `776f6448` | `Rule` | `Term Reversal of a Terminating 2F1` | `2F1(-n,b;c;z) = term reversal of the terminating series: 2F1(-n,b;c;z) = ((b)_n/(c)_n)*(-z)**n*2F1(-n,1-c-n;1-b-n;1/z) for integer n >= 0 (term reversal of the terminating series)` |
| 162 | `a6a14282` | `Rule` | `Abel Binomial Theorem` | `sum_(k=0..n) C(n,k) x (x+k z)**(k-1) (y+(n-k) z)**(n-k) = (x+y+n z)**n for x, y, z with x != 0 (the k = 0 term is (y+n z)**n); z = 0 gives the binomial theorem` |


#### P01.C07 Binomial Convolutions, Central Binomial and Congruence Statements  (leaves 163..190, 28 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 163 | `50d3eacd` | `Rule` | `Catalan Convolution` | `sum_(k=0..n) Cat_k*Cat_(n-k) = Cat_(n+1) with Cat_n = C(2n,n)/(n+1)` |
| 164 | `e8ed1e07` | `Rule` | `Central Binomial Convolution` | `sum_(k=0..n) C(2k,k)*C(2(n-k),n-k) = 4**n` |
| 165 | `212b34cb` | `Rule` | `Central Binomial Reciprocal Convolution` | `sum_(k=0..n) C(2k,k) C(2n-2k,n-k)/(1-2k) = 0 for n >= 1 (from (1-4x)**(-1/2)*(1-4x)**(1/2) = 1)` |
| 166 | `0720c640` | `Rule` | `Sum of C(n+k,2k)` | `sum_(k=0..n) C(n+k,2k) = F_(2n+1) (odd-index Fibonacci)` |
| 167 | `890f6a66` | `Rule` | `Shallow Diagonal Sum (Fibonacci)` | `sum_(k=0..floor(n/2)) C(n-k,k) = F_(n+1)` |
| 168 | `9b3a6098` | `Rule` | `Binomial Sum for Lucas Numbers` | `sum_(k=0..floor(n/2)) n/(n-k)*C(n-k,k) = L_n (n >= 1)` |
| 169 | `9e154b1b` | `Rule` | `Central Trinomial Coefficients as Binomial Sum` | `T_n = [x**n](1+x+x**2)**n = sum_(k=0..floor(n/2)) C(n,2k) C(2k,k) = sum_(k) C(n,k) C(n-k,k)` |
| 170 | `0ab6040e` | `Rule` | `Central Trinomial Coefficient Values` | `T_n = 1, 1, 3, 7, 19, 51, 141, 393, 1107 (n = 0..8); recurrence n*T_n = (2n-1)*T_(n-1) + 3*(n-1)*T_(n-2)` |
| 171 | `91c874bb` | `Rule` | `Franel Numbers Sum of Cubes` | `f_n = sum_(k=0..n) C(n,k)**3 satisfies (n+1)**2 f_(n+1) = (7n**2+7n+2) f_n + 8 n**2 f_(n-1); f_n = 1, 2, 10, 56, 346, 2252` |
| 172 | `ba5ab078` | `Rule` | `Franel Number Values` | `f_n = sum_k C(n,k)**3 = 1, 2, 10, 56, 346, 2252, 15184 (n = 0..6)` |
| 173 | `0c760f4d` | `Rule` | `Apery Number Recurrence` | `a_n = sum_(k=0..n) C(n,k)**2 C(n+k,k)**2 satisfies (n+1)**3 a_(n+1) = (34n**3+51n**2+27n+5) a_n - n**3 a_(n-1) (Apery, zeta(3))` |
| 174 | `014d2af1` | `Rule` | `Apery Number Values` | `a_n = sum_k C(n,k)**2 C(n+k,k)**2 = 1, 5, 73, 1445, 33001 (n = 0..4)` |
| 175 | `32c3cca7` | `Rule` | `Delannoy Numbers Binomial Sum` | `D(m,n) = sum_k C(m,k) C(n,k) 2**k = sum_k C(m+n-k,m) C(m,k); D(n,n) = 1, 3, 13, 63, 321` |
| 176 | `f135be10` | `Rule` | `Central Delannoy Values` | `D(n,n) = sum_k C(n,k)**2 2**k = 1, 3, 13, 63, 321, 1683 (n = 0..5); also = sum_k C(n,k) C(n+k,k)` |
| 177 | `7bd9a404` | `Rule` | `Narayana Number Row Sum` | `N(n,k) = C(n,k) C(n,k-1)/n (1 <= k <= n) satisfies sum_(k=1..n) N(n,k) = Cat_n` |
| 178 | `71402ed9` | `Rule` | `Binomial Transform Inversion` | `if a_n = sum_(k=0..n) C(n,k) b_k then b_n = sum_(k=0..n) (-1)**(n-k) C(n,k) a_k (binomial inversion; involutive up to signs)` |
| 179 | `2b696773` | `Rule` | `Binomial Matrix Inverse Pair` | `the lower-triangular Pascal matrix P with P[n][k] = C(n,k) has inverse P**(-1)[n][k] = (-1)**(n-k) C(n,k); equivalently sum_(k=j..n) C(n,k) (-1)**(k-j) C(k,j) = [n = j]` |
| 180 | `1433ab81` | `Rule` | `Rothe-Hagen Identity` | `sum_(k=0..n) x/(x+k z) C(x+k z,k) * y/(y+(n-k) z) C(y+(n-k) z,n-k) = (x+y)/(x+y+n z) C(x+y+n z,n) (generic x, y, z avoiding zero denominators)` |
| 181 | `b6316287` | `Rule` | `Multinomial Theorem and Total` | `sum_(k_1+...+k_m = n) n!/(k_1! ... k_m!) x_1**k_1 ... x_m**k_m = (x_1+...+x_m)**n; at x_i = 1 the sum of all multinomial coefficients is m**n` |
| 182 | `3e404002` | `Rule` | `Sum of Multinomial Squares` | `sum_(k_1+...+k_m = n) (n!/(k_1!...k_m!))**2 for m = 2 equals C(2n,n); for m = 3: 1, 3, 15, 93, 639 (n = 0..4; A002893)` |
| 183 | `f71bac24` | `Rule` | `Kummer Theorem on Carries` | `for a prime p the p-adic valuation v_p(C(m+n,m)) equals the number of carries when adding m and n in base p` |
| 184 | `ac8c9bb9` | `Rule` | `Lucas Theorem` | `for prime p with n = sum n_i p**i, k = sum k_i p**i in base p: C(n,k) = prod_i C(n_i,k_i) (mod p), with C(a,b) = 0 for b > a` |
| 185 | `0214f276` | `Rule` | `Legendre Formula for Factorial Valuation` | `v_p(n!) = sum_(i>=1) floor(n/p**i) = (n - s_p(n))/(p-1) with s_p the base-p digit sum` |
| 186 | `e5f15ba5` | `Rule` | `Binomial Coefficient Parity Count (Gould)` | `the number of odd entries in row n of Pascal triangle is 2**(s_2(n)) where s_2(n) is the binary digit sum of n` |
| 187 | `b2a7a5ad` | `Rule` | `Wolstenholme Congruence` | `for a prime p >= 5: C(2p-1,p-1) = 1 (mod p**3) (equivalently sum_(k=1..p-1) 1/k = 0 mod p**2 as p-adic integers)` |
| 188 | `14483a8c` | `Rule` | `Babbage Congruence` | `for a prime p >= 3: C(2p-1,p-1) = 1 (mod p**2); Jacobsthal strengthens to C(a p,b p) = C(a,b) (mod p**(3 + v_p(ab(a-b))))  for p >= 5` |
| 189 | `6e7f776e` | `Rule` | `Central Binomial Parity and Valuation` | `C(2n,n) is even for n >= 1; v_2(C(2n,n)) = s_2(n) (number of ones in binary n); C(2n,n) is divisible by n+1 giving Catalan numbers` |
| 190 | `90f1206f` | `Rule` | `Erdos Squarefree Central Binomial` | `C(2n,n) is never squarefree for n > 4 (Sarkozy/Granville-Ramare; verified here for 5 <= n <= 300; the squarefree cases are n = 1, 2, 4)` |


#### P01.C08 Harmonic Numbers, Hyperharmonic Numbers and Sums of Reciprocals  (leaves 191..227, 37 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 191 | `89e87314` | `Rule` | `Sum of Harmonic Numbers` | `sum_(k=1..n) H_k = (n+1)*H_n - n` |
| 192 | `e2e743dd` | `Rule` | `Sum of Harmonic Numbers Weighted by k` | `sum_(k=1..n) k*H_k = n(n+1)/2*H_n - n(n-1)/4` |
| 193 | `88921b15` | `Rule` | `Sum of Harmonic Numbers Weighted by Binomial` | `sum_(k=1..n) C(n,k) H_k = 2**n*(H_n - sum_(j=1..n) 1/(j*2**j))` |
| 194 | `9701d35f` | `Rule` | `Alternating Binomial Harmonic Sum` | `sum_(k=1..n) (-1)**(k-1) C(n,k) H_k = 1/n (n >= 1); inverse pair: sum_(k=1..n) (-1)**(k-1) C(n,k)/k = H_n` |
| 195 | `11f3db92` | `Rule` | `Alternating Binomial Reciprocal Sum` | `sum_(k=1..n) (-1)**(k-1) C(n,k)/k = H_n` |
| 196 | `2faf5d5f` | `Rule` | `Harmonic Number Sum of Products` | `sum_(k=1..n) H_k/k = (H_n**2 + H_n^(2))/2` |
| 197 | `99713cf1` | `Rule` | `Sum of Squares of Harmonic Numbers` | `sum_(k=1..n) H_k**2 = (n+1) H_n**2 - (2n+1) H_n + 2n` |
| 198 | `f6ac0126` | `Rule` | `Reciprocal Product Convolution` | `sum_(k=1..n) 1/(k*(n+1-k)) = 2*H_n/(n+1)` |
| 199 | `cab1c49a` | `Rule` | `Harmonic Numbers as Stirling Numbers` | `H_n = S1(n+1,2)/n! (unsigned Stirling numbers of the first kind); H_n^(2) via S1(n+1,3)` |
| 200 | `83eb1f7e` | `Rule` | `Second Harmonic from Stirling` | `S1(n+1,3)/n! = (H_n**2 - H_n^(2))/2` |
| 201 | `1a3dd63c` | `Rule` | `Harmonic Recurrence` | `H_(n+1) = H_n + 1/(n+1); H_n = sum_(k=1..n) (-1)**(k-1) C(n,k)/k; H_(2n) - H_n = sum_(k=1..2n) (-1)**(k+1)/k` |
| 202 | `52e18788` | `Rule` | `Euler Sum Finite Form` | `sum_(k=1..n) H_k/(k+1) = (H_(n+1)**2 - H_(n+1)^(2))/2` |
| 203 | `27aef010` | `Rule` | `Sum of Reciprocals of Triangular Numbers` | `sum_(k=1..n) 2/(k(k+1)) = 2*n/(n+1)` |
| 204 | `ada2fbd3` | `Rule` | `Harmonic Number Lower Bound and Gamma Asymptotics: H_n = log n + gamma + 1/(2n) - sum_(j>=1) B_(2j)/(2j n**(2j)) as n` | `inf (asymptotic); H_n - log n -> gamma = 0.5772156649...; bounds 1/(2n+1) < H_n - log n - gamma < 1/(2n)` |
| 205 | `68cbc3e2` | `Rule` | `Harmonic Number Integral Representation` | `H_n = integral(0..1) (1 - x**n)/(1 - x) dx = sum_(k=1..n) 1/k; H_x = psi(x+1) + gamma for real x > -1 (analytic continuation)` |
| 206 | `75da6bca` | `Rule` | `Wolstenholme Harmonic Congruence` | `for prime p >= 5 the numerator of H_(p-1) is divisible by p**2; the numerator of H_(p-1)^(2) is divisible by p` |
| 207 | `d28956ab` | `Rule` | `Non-Integrality of Harmonic Numbers` | `H_n is not an integer for n >= 2 (v_2(H_n) = -floor(log2 n)); its denominator is divisible by the largest prime power not exceeding n of 2` |
| 208 | `a7d37762` | `Rule` | `Hyperharmonic Number Definition` | `H_n^(0) = 1/n, H_n^(r) = sum_(k=1..n) H_k^(r-1) (r >= 1), so H_n^(1) = H_n; closed form H_n^(r) = C(n+r-1,r-1)*(H_(n+r-1) - H_(r-1))` |
| 209 | `0372a470` | `Rule` | `Hyperharmonic Recurrence` | `H_n^(r) = H_(n-1)^(r) + H_n^(r-1) (n >= 1, r >= 1); generating function sum_(n>=1) H_n^(r) x**n = -log(1-x)/(1-x)**r` |
| 210 | `da35d8ef` | `Rule` | `Generalised Harmonic Number H_n^(s)` | `H_n^(s) = sum_(k=1..n) 1/k**s; limit zeta(s) for s > 1; H_n^(2) = 1, 5/4, 49/36, 205/144 (n = 1..4)` |
| 211 | `ecbf6cd3` | `Rule` | `Sum of H_n^(2) Over n` | `sum_(k=1..n) H_k^(2) = (n+1) H_n^(2) - H_n` |
| 212 | `ca2b4fe2` | `Rule` | `Skew-Harmonic and Alternating Harmonic Numbers: A_n = sum_(k=1..n) (-1)**(k+1)/k = H_n - H_floor(n/2)` | `log 2 with \|A_n - log 2\| < 1/(n+1)` |
| 213 | `caf51a08` | `Rule` | `Odd Harmonic Number` | `O_n = sum_(k=1..n) 1/(2k-1) = H_(2n) - H_n/2` |
| 214 | `97045ccd` | `Rule` | `Alternating Binomial Harmonic Sum from k = 0` | `sum_(k=0..n) (-1)**k C(n,k) H_k = -1/n for n >= 1 (equivalent to the alternating binomial harmonic sum above)` |
| 215 | `45617d1c` | `Rule` | `Basic Reciprocal Telescoping` | `sum_(k=1..n) 1/(k(k+1)) = 1 - 1/(n+1) = n/(n+1)` |
| 216 | `09ac0489` | `Rule` | `Reciprocal of Consecutive Triple Product` | `sum_(k=1..n) 1/(k(k+1)(k+2)) = n(n+3)/(4(n+1)(n+2))` |
| 217 | `faa05352` | `Rule` | `Reciprocal of Arithmetic Progression Product` | `sum_(k=0..n-1) 1/((a+k d)(a+(k+1)d)) = n/(a(a+n d)) (a, d, a + k d nonzero)` |
| 218 | `86becc26` | `Rule` | `Reciprocal of Product of m Consecutive Integers` | `sum_(k=1..n) 1/(k(k+1)...(k+m-1)) = (1/(m-1))*(1/(m-1)! - 1/((n+1)(n+2)...(n+m-1))) (m >= 2)` |
| 219 | `7dbbc646` | `Rule` | `Sum of Differences of Inverse Squares` | `sum_(k=1..n) (2k+1)/(k**2 (k+1)**2) = 1 - 1/(n+1)**2` |
| 220 | `e6f5fb61` | `Rule` | `Sum Telescoping with Square Roots` | `sum_(k=1..n) 1/(sqrt(k) + sqrt(k+1)) = sqrt(n+1) - 1 (rationalise each term: 1/(sqrt(k)+sqrt(k+1)) = sqrt(k+1) - sqrt(k))` |
| 221 | `b73c0859` | `Rule` | `Sum of 1/(4k**2-1)` | `sum_(k=1..n) 1/(4k**2 - 1) = n/(2n+1)` |
| 222 | `222e427b` | `Rule` | `Sum of 1/(k**2 - 1)` | `sum_(k=2..n) 1/(k**2 - 1) = 3/4 - (2n+1)/(2n(n+1))` |
| 223 | `d5480136` | `Rule` | `Sum of 1/(k(k+2))` | `sum_(k=1..n) 1/(k(k+2)) = 3/4 - (2n+3)/(2(n+1)(n+2))` |
| 224 | `402e5c1d` | `Rule` | `Sum of k/((k+1)!)` | `sum_(k=1..n) k/(k+1)! = 1 - 1/(n+1)!` |
| 225 | `e5bb67e6` | `Rule` | `Fibonacci Reciprocal Telescoping` | `sum_(k=1..n) F_(k+1)/(F_k F_(k+2)) = 2 - 1/F_(n+1) - 1/F_(n+2) (since F_(k+1)/(F_k F_(k+2)) = 1/F_k - 1/F_(k+2))` |
| 226 | `498bc9d9` | `Rule` | `Partial Fraction Telescoping Principle` | `a rational term r(k) = sum_j c_j/(k+a_j) telescopes to a rational function only if the coefficients c_j sum to zero within each class of poles differing by integers (Abramov criterion); basic case sum_(k=a..b) (1/(k+1) - 1/(k+1+m)) = sum_(j=0..m-1) (1/(a+1+j) - 1/(b+2+j))` |
| 227 | `e14d8519` | `Rule` | `Sum of Cyclic Rational Shifts` | `sum_(k=1..n) (1/k - 1/(k+3)) = H_n - (H_(n+3) - H_3) = 11/6 - 1/(n+1) - 1/(n+2) - 1/(n+3)` |


#### P01.C09 Trigonometric Sums  (leaves 228..258, 31 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 228 | `c6b1bf47` | `Rule` | `Sum of Sines over an Arithmetic Progression` | `sum_(k=0..n-1) sin(a + k*d) = sin(n*d/2)/sin(d/2) * sin(a + (n-1)*d/2) (d not a multiple of 2*pi)` |
| 229 | `39f6f4bd` | `Rule` | `Sum of Cosines over an Arithmetic Progression` | `sum_(k=0..n-1) cos(a + k*d) = sin(n*d/2)/sin(d/2) * cos(a + (n-1)*d/2) (d not a multiple of 2*pi)` |
| 230 | `b476c1f2` | `Rule` | `Complex Exponential Geometric Sum` | `sum_(k=0..n-1) e**(i*k*x) = (e**(i*n*x) - 1)/(e**(i*x) - 1) = e**(i*(n-1)*x/2) sin(n*x/2)/sin(x/2) (x not a multiple of 2*pi)` |
| 231 | `8702c0f4` | `Rule` | `Dirichlet Kernel` | `D_n(x) = sum_(k=-n..n) e**(i*k*x) = 1 + 2*sum_(k=1..n) cos(k*x) = sin((n+1/2)*x)/sin(x/2) (x not a multiple of 2*pi); D_n(0) = 2n+1; integral(-pi..pi) D_n = 2*pi` |
| 232 | `e9f7a44b` | `Rule` | `Dirichlet Kernel L1 Norm Growth (Lebesgue Constants): L_n = (1/(2*pi)) integral(-pi..pi) \|D_n(x)\| dx = (4/pi**2) log n + O(1) as n` | `inf; the partial Fourier sums are not uniformly bounded on C(T)` |
| 233 | `bae301f0` | `Rule` | `Fejer Kernel` | `K_n(x) = (1/n) sum_(k=0..n-1) D_k(x) = (1/n)*(sin(n*x/2)/sin(x/2))**2 = sum_(\|k\|<n) (1 - \|k\|/n) e**(i*k*x) >= 0; integral(-pi..pi) K_n = 2*pi` |
| 234 | `420f31dc` | `Rule` | `Conjugate Dirichlet Kernel` | `sum_(k=1..n) sin(k*x) = (cos(x/2) - cos((n+1/2)*x))/(2*sin(x/2)) (x not a multiple of 2*pi)` |
| 235 | `35813689` | `Rule` | `Sum of Cosines Closed Form` | `sum_(k=1..n) cos(k*x) = sin(n*x/2)*cos((n+1)*x/2)/sin(x/2) = (sin((n+1/2)*x) - sin(x/2))/(2*sin(x/2))` |
| 236 | `ab16e2fb` | `Rule` | `Sum of Alternating Sines and Cosines` | `sum_(k=1..n) (-1)**k cos(k*x) = ((-1)**n cos((n+1/2)*x) - cos(x/2))/(2*cos(x/2)) (x not an odd multiple of pi)` |
| 237 | `6f21cbd4` | `Rule` | `Sum of Odd Sines` | `sum_(k=1..n) sin((2k-1)*x) = sin(n*x)**2/sin(x); sum_(k=1..n) cos((2k-1)*x) = sin(2n*x)/(2*sin(x)) (x not a multiple of pi)` |
| 238 | `110e0330` | `Rule` | `Weighted Sine Sum` | `sum_(k=1..n) k*sin(k*x) = ((n+1)*sin(n*x) - n*sin((n+1)*x))/(4*sin(x/2)**2) (x not a multiple of 2*pi)` |
| 239 | `b4f628c0` | `Rule` | `Weighted Cosine Sum Closed Form` | `sum_(k=1..n) k*cos(k*x) = (n*sin((n+1/2)*x))/(2*sin(x/2)) - (1 - cos(n*x))/(4*sin(x/2)**2) (x not a multiple of 2*pi)` |
| 240 | `71810e3c` | `Rule` | `Sum of Squares of Sines (Equally Spaced)` | `sum_(k=0..n-1) sin(a + k*pi/n)**2 = n/2 for n >= 2; sum_(k=0..n-1) cos(a + 2*pi*k/n)**2 = n/2 for n >= 3` |
| 241 | `dcbab59e` | `Rule` | `Sum of Sines and Cosines Over the Full Circle` | `sum_(k=0..n-1) cos(a + 2*pi*k/n) = 0 and sum_(k=0..n-1) sin(a + 2*pi*k/n) = 0 for n >= 2` |
| 242 | `e39f5ad4` | `Rule` | `Product-to-Sum Telescoping of the Dirichlet Kernel` | `2*sin(x/2)*cos(k*x) = sin((k+1/2)*x) - sin((k-1/2)*x) for all real x, k; summing over k = 1..n telescopes to sin((n+1/2)*x) - sin(x/2)` |
| 243 | `aea381cf` | `Rule` | `Tangent Doubling Telescoping` | `sum_(k=0..n-1) tan(x/2**(k+1))/2**(k+1) = 1/2**n*cot(x/2**n) - cot(x) (x not a multiple of pi, tangents finite)` |
| 244 | `384252b5` | `Rule` | `Sum of Secants Telescoping Identity` | `sum_(k=1..n) 1/(cos(k*x)*cos((k+1)*x)) = (tan((n+1)*x) - tan(x))/sin(x) (sin x != 0, cosines nonzero)` |
| 245 | `52057823` | `Rule` | `Sum of Cosecant Doubling` | `sum_(k=0..n-1) 1/sin(2**k*x) = cot(x/2) - cot(2**(n-1)*x) (all sines nonzero)` |
| 246 | `3fe61aff` | `Rule` | `Arctangent Telescoping` | `sum_(k=1..n) arctan(1/(2k**2)) = arctan(n/(n+1)); sum_(k=1..n) arctan(1/(k**2+k+1)) = arctan(n+1) - arctan(1) = arctan(n/(n+2))` |
| 247 | `630caaf1` | `Rule` | `Fibonacci Arctangent Telescoping` | `arctan(1/F_(2k)) = arctan(1/F_(2k+1)) + arctan(1/F_(2k+2)) hence sum_(k=1..n) arctan(1/F_(2k+1)) = pi/4 - arctan(1/F_(2n+2))` |
| 248 | `3e58f10d` | `Rule` | `Lagrange Trigonometric Identity (Sum of Sines)` | `sum_(k=1..n) sin(k*x) = sin(n*x/2) sin((n+1)*x/2)/sin(x/2) (Lagrange); sum_(k=1..n) cos(k*x) = sin(n*x/2) cos((n+1)*x/2)/sin(x/2)` |
| 249 | `34a26134` | `Rule` | `Lagrange Identity for Sums of Squares` | `(sum_(k=1..n) a_k**2)(sum_(k=1..n) b_k**2) - (sum_(k=1..n) a_k b_k)**2 = sum_(1<=i<j<=n) (a_i b_j - a_j b_i)**2 (exact; gives Cauchy-Schwarz)` |
| 250 | `54c48233` | `Rule` | `Binet-Cauchy Identity` | `(sum_k a_k c_k)(sum_k b_k d_k) - (sum_k a_k d_k)(sum_k b_k c_k) = sum_(i<j) (a_i b_j - a_j b_i)(c_i d_j - c_j d_i) (exact, any commutative ring)` |
| 251 | `3df75a30` | `Rule` | `Product Formula for sin(n x)` | `sin(n*x) = 2**(n-1)*prod_(k=0..n-1) sin(x + k*pi/n) (n >= 1)` |
| 252 | `01cf2d0f` | `Rule` | `Sum of Cot Squares` | `sum_(k=1..n-1) cot(k*pi/n)**2 = (n-1)(n-2)/3 and sum_(k=1..n-1) csc(k*pi/n)**2 = (n**2-1)/3 (n >= 2)` |
| 253 | `48abb542` | `Rule` | `Sum of Fourth Powers of Cosecant` | `sum_(k=1..n-1) csc(k*pi/n)**4 = (n**2-1)(n**2+11)/45 (n >= 2)` |
| 254 | `f24f1b29` | `Rule` | `Product of Sines at Rational Points` | `prod_(k=1..n-1) 2*sin(k*pi/n) = n; prod_(k=1..n-1) sin(k*pi/n) = n/2**(n-1); prod_(k=1..n) sin((2k-1)*pi/(4n)) = sqrt(2)/2**n` |
| 255 | `0bfc215f` | `Rule` | `Sum of Cosines of Multiples of 2pi/n Weighted` | `sum_(k=1..n-1) k*cos(2*pi*k/n) = -n/2 and sum_(k=1..n-1) k*sin(2*pi*k/n) = -(n/2)*cot(pi/n) (n >= 2)` |
| 256 | `cc39ea81` | `Rule` | `Sum of sin(k*pi/n) Over a Half Circle` | `sum_(k=1..n-1) sin(k*pi/n) = cot(pi/(2n)); sum_(k=1..n-1) cos(k*pi/n) = 0 (n >= 2)` |
| 257 | `bebf0a10` | `Rule` | `Sum of Cosine Squares Over Chebyshev Nodes` | `sum_(k=1..n) cos((2k-1)*pi/(2n))**2 = n/2 for n >= 2 (Chebyshev nodes x_k); more generally sum_(k=1..n) T_m(x_k) = 0 for 1 <= m < n` |
| 258 | `89af2508` | `Rule` | `Chebyshev Discrete Orthogonality` | `sum_(k=1..n) T_i(x_k) T_j(x_k) = 0 for i != j < n, n/2 for i = j in 1..n-1, n for i = j = 0, with x_k = cos((2k-1)*pi/(2n))` |


#### P01.C10 Roots of Unity, Gauss Sums and Finite Fourier-Type Sums  (leaves 259..278, 20 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 259 | `cf2cb79a` | `Rule` | `Orthogonality of Roots of Unity` | `sum_(k=0..n-1) w**(j*k) = n if n divides j, else 0 (w = e**(2*pi*i/n), integer j); the finite-field character orthogonality behind the DFT` |
| 260 | `b5fa9b95` | `Rule` | `Discrete Orthogonality of the DFT Basis` | `sum_(k=0..n-1) e**(2*pi*i*k*(j-l)/n) = n*delta_((j-l) mod n, 0); hence the DFT matrix F with F[j][k] = w**(jk) satisfies F*conj(F)**T = n*I (see the DFT catalog)` |
| 261 | `22826b96` | `Rule` | `Roots-of-Unity Filter` | `for a polynomial A(x) = sum a_j x**j: sum_(j = r mod m) a_j = (1/m) sum_(k=0..m-1) w**(-r*k) A(w**k), w = e**(2*pi*i/m)` |
| 262 | `085680b2` | `Rule` | `Multisection of Binomial Coefficients mod 3` | `sum_(k=0 mod 3) C(n,k) = (2**n + 2*cos(n*pi/3))/3; sum_(k=1 mod 3) C(n,k) = (2**n + 2*cos((n-2)*pi/3))/3; sum_(k=2 mod 3) C(n,k) = (2**n + 2*cos((n-4)*pi/3))/3` |
| 263 | `035678d3` | `Rule` | `Multisection of Binomial Coefficients mod 4` | `for n >= 1: sum_(k=0 mod 4) C(n,k) = 2**(n-2) + 2**(n/2-1)*cos(n*pi/4); sum_(k=1 mod 4) C(n,k) = 2**(n-2) + 2**(n/2-1)*sin(n*pi/4); sum_(k=2 mod 4) C(n,k) = 2**(n-2) - 2**(n/2-1)*cos(n*pi/4); sum_(k=3 mod 4) C(n,k) = 2**(n-2) - 2**(n/2-1)*sin(n*pi/4)` |
| 264 | `42aa4a2f` | `Rule` | `Sum of Binomial Coefficients with Alternating Signs Mod 4` | `sum_(k=0..n) C(n,k) cos(k*pi/2) = 2**(n/2)*cos(n*pi/4) (real part of (1+i)**n); sum_(k=0..n) C(n,k) sin(k*pi/2) = 2**(n/2) sin(n*pi/4)` |
| 265 | `a384201b` | `Rule` | `Factorisation by Roots of Unity` | `prod_(k=0..n-1) (x - w**k) = x**n - 1; prod_(k=1..n-1) (1 - w**k) = n; prod_(k=1..n-1) (x - w**k) = 1 + x + ... + x**(n-1)` |
| 266 | `691047f6` | `Rule` | `Sum of Primitive n-th Roots of Unity` | `sum_(1<=k<=n, gcd(k,n)=1) e**(2*pi*i*k/n) = mu(n) (Moebius function); product of all primitive n-th roots is 1 for n >= 3` |
| 267 | `7e68b087` | `Rule` | `Ramanujan Sum` | `c_q(m) = sum_(1<=a<=q, gcd(a,q)=1) e**(2*pi*i*a*m/q) = sum_(d \| gcd(q,m)) d*mu(q/d) = mu(q/g)*phi(q)/phi(q/g), g = gcd(q,m); integer valued` |
| 268 | `1112b972` | `Rule` | `Ramanujan Sum Orthogonality in q` | `sum_(d \| n) c_d(m) = n if n \| m else 0 (Moebius inversion of the roots-of-unity orthogonality)` |
| 269 | `ad16d9f7` | `Rule` | `Power Sums over Roots of Unity of Rational Functions` | `sum_(k=0..n-1) 1/(x - w**k) = n*x**(n-1)/(x**n - 1) (x**n != 1); sum_(k=1..n-1) 1/(1 - w**k) = (n-1)/2; sum_(k=1..n-1) 1/(1 - w**k)**2 = -(n-1)(n-5)/12` |
| 270 | `a8301546` | `Rule` | `Sum of k*w**k over a Period` | `sum_(k=0..n-1) k*w**k = n/(w - 1) for w**n = 1, w != 1` |
| 271 | `989a5ec7` | `Rule` | `Cyclotomic Divisor Identities` | `x**n - 1 = prod_(d \| n) Phi_d(x); sum_(d \| n) phi(d) = n; deg Phi_n = phi(n); Phi_n(1) = p if n is a power of the prime p, 1 if n has at least two distinct prime factors (n >= 2)` |
| 272 | `214de83b` | `Rule` | `Quadratic Gauss Sum Modulo n` | `G(n) = sum_(k=0..n-1) e**(2*pi*i*k**2/n) = (1+i)*(1 + i**(-n))*sqrt(n)/2: equals (1+i)*sqrt(n) for n = 0 mod 4, sqrt(n) for n = 1 mod 4, 0 for n = 2 mod 4, i*sqrt(n) for n = 3 mod 4` |
| 273 | `9e7d07d4` | `Rule` | `Quadratic Gauss Sum Modulo an Odd Prime` | `for an odd prime p: sum_(k=1..p-1) (k/p) e**(2*pi*i*k/p) = sum_(k=0..p-1) e**(2*pi*i*k**2/p) = sqrt(p) if p = 1 mod 4, i*sqrt(p) if p = 3 mod 4 ((k/p) the Legendre symbol)` |
| 274 | `78e2ca7b` | `Rule` | `Landsberg-Schaar Reciprocity` | `(1/sqrt(p)) sum_(n=0..p-1) e**(2*pi*i*n**2*q/p) = (e**(i*pi/4)/sqrt(2q)) sum_(n=0..2q-1) e**(-pi*i*n**2*p/(2q)) for positive integers p, q` |
| 275 | `2e78aeb2` | `Rule` | `Modulus of a General Gauss Sum` | `for an odd prime p and a not divisible by p: sum_(k=0..p-1) e**(2*pi*i*a*k**2/p) = (a/p)*G with G the sum for a = 1, so \|sum\| = sqrt(p); for a nontrivial additive character and nontrivial multiplicative character chi mod p: \|sum_(k=1..p-1) chi(k) e**(2*pi*i*k/p)\| = sqrt(p)` |
| 276 | `f11062e7` | `Rule` | `Jacobi Sum Modulus` | `for nontrivial characters chi, psi mod an odd prime p with chi*psi nontrivial, J(chi,psi) = sum_(a=0..p-1) chi(a) psi(1-a) satisfies \|J\| = sqrt(p) and J(chi,psi) = G(chi) G(psi)/G(chi*psi) (textbook statement, not machine-checked here)` |
| 277 | `7dffb78d` | `Rule` | `Kloosterman Sum Bound (Weil)` | `K(a,b;p) = sum_(x=1..p-1) e**(2*pi*i*(a*x + b*x**(-1))/p) is real with \|K\| <= 2*sqrt(p) for p prime, p not dividing ab (Weil bound); verified here for p < 60` |
| 278 | `7be01714` | `Rule` | `Gauss Sum Evaluation of Quadratic Residue Count` | `the number of solutions x of x**2 = a mod p equals 1 + (a/p); N(a x**2 + b y**2 = c mod p) = p - (-ab/p) for c != 0 (Gauss circle over finite field)` |


#### P01.C11 Floor, Ceiling and Fractional-Part Sums, Dedekind Sums and Lattice Points  (leaves 279..314, 36 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 279 | `f44dc65f` | `Rule` | `Hermite Identity` | `sum_(k=0..n-1) floor(x + k/n) = floor(n*x) for every real x and integer n >= 1; n = 2 gives floor(x) + floor(x+1/2) = floor(2x)` |
| 280 | `7b614226` | `Rule` | `Floor of Floor` | `floor(floor(x/a)/b) = floor(x/(a*b)) for real x and positive integers a, b` |
| 281 | `83ba8fd3` | `Rule` | `Ceiling as Floor of Shifted Argument` | `ceiling(x) = -floor(-x); ceiling(n/m) = floor((n+m-1)/m) = -floor(-n/m) for integers n and m >= 1` |
| 282 | `187ef00a` | `Rule` | `Fractional Part Definition` | `{x} = x - floor(x) in [0,1); {x} + {-x} = 1 for non-integer x and 0 for integer x; sawtooth ((x)) = {x} - 1/2 for non-integer x and 0 for integer x` |
| 283 | `1e18db38` | `Rule` | `Legendre Formula for Factorials` | `v_p(n!) = sum_(k>=1) floor(n/p**k) = (n - s_p(n))/(p-1) with s_p the digit sum in base p; for p = 2: sum_(k>=1) floor(n/2**k) = n - s_2(n)` |
| 284 | `05d96036` | `Rule` | `Binary Rounding Identity` | `sum_(k>=0) floor((n + 2**k)/2**(k+1)) = n for integers n >= 0 (Hermite identity with n = 2 applied to n/2**k)` |
| 285 | `a7f7b7c7` | `Rule` | `Sum of Floor Square Roots` | `sum_(k=1..n) floor(sqrt(k)) = (n+1)*m - m(m+1)(2m+1)/6 with m = floor(sqrt(n))` |
| 286 | `b4165250` | `Rule` | `Sum of Floor Binary Logarithms` | `sum_(k=1..n) floor(log2 k) = (n+1)*L - 2**(L+1) + 2 with L = floor(log2 n)` |
| 287 | `9c0c1ab6` | `Rule` | `Sum of Floor of k over m` | `sum_(k=0..n) floor(k/m) = q*(n+1) - m*q*(q+1)/2 with q = floor(n/m)` |
| 288 | `a1f4af4a` | `Rule` | `Beatty Theorem` | `if alpha, beta > 1 are irrational with 1/alpha + 1/beta = 1 then floor(k*alpha) and floor(k*beta) (k >= 1) partition the positive integers (Rayleigh); alpha = golden ratio gives the Wythoff sequences` |
| 289 | `0c52a2e2` | `Rule` | `Sum of Floors over a Full Residue System` | `for coprime positive integers a, m: sum_(k=0..m-1) floor(a*k/m) = (a-1)(m-1)/2` |
| 290 | `be1ce55f` | `Rule` | `General Sum of Floors over a Residue System` | `sum_(k=0..m-1) floor(a*k/m) = ((a-1)(m-1) + gcd(a,m) - 1)/2 for positive integers a, m` |
| 291 | `ca4833e8` | `Rule` | `Eisenstein Lattice Count Reciprocity` | `for odd coprime positive integers p, q: sum_(k=1..(p-1)/2) floor(k*q/p) + sum_(k=1..(q-1)/2) floor(k*p/q) = (p-1)(q-1)/4 (lattice points in a rectangle under its diagonal)` |
| 292 | `632fa1cc` | `Rule` | `Eisenstein Form of Gauss Lemma` | `for an odd prime p and an odd integer a not divisible by p: (a/p) = (-1)**(sum_(k=1..(p-1)/2) floor(k*a/p)); with the lattice reciprocity above this proves (p/q)(q/p) = (-1)**((p-1)(q-1)/4)` |
| 293 | `1a9183fd` | `Rule` | `Floor Sum Algorithm` | `f(n,m,a,b) = sum_(i=0..n-1) floor((a*i+b)/m): reduce a mod m and b mod m adding (n-1)n/2*floor(a/m) + n*floor(b/m), then with y = a*n+b set (n,m,a,b) <- (floor(y/m), a, m, y mod m); Euclid-like, O(log m) steps in exact integer arithmetic` |
| 294 | `00621061` | `Rule` | `Sum of Floor of n over k (Divisor Summatory Identity)` | `sum_(k=1..n) floor(n/k) = sum_(k=1..n) tau(k) = 2*sum_(k=1..floor(sqrt n)) floor(n/k) - floor(sqrt n)**2 (hyperbola method)` |
| 295 | `826b4b4f` | `Rule` | `Distinct Values of floor(n/k)` | `the set {floor(n/k): 1 <= k <= n} has exactly 2*m - [m*(m+1) > n] elements with m = floor(sqrt n); the block of k with the same quotient as k ends at n // (n // k)` |
| 296 | `b51618f2` | `Rule` | `Moebius Sum of Floors` | `sum_(k=1..n) mu(k)*floor(n/k) = 1 for n >= 1 (Moebius inversion of sum_(d \| m) 1 over m <= n)` |
| 297 | `a6f3c609` | `Rule` | `Moebius Sum of Squared Floors` | `sum_(k=1..n) mu(k)*floor(n/k)**2 = number of coprime pairs (a,b) in [1,n]**2 = 2*Phi(n) - 1 with Phi(n) = sum_(k=1..n) phi(k)` |
| 298 | `15a6c697` | `Rule` | `Sum of Fractional Parts of n over k: sum_(k=1..n) {n/k} = n*H_n - sum_(k=1..n) floor(n/k) = (1 - gamma)*n + O(sqrt(n)) as n` | `inf (Dirichlet)` |
| 299 | `8a961fdf` | `Rule` | `Dedekind Sum Definition` | `s(h,k) = sum_(i=1..k-1) ((i/k)) ((h*i/k)) with ((x)) = x - floor(x) - 1/2 for non-integer x and 0 otherwise (k >= 1, integer h); s(1,k) = (k-1)(k-2)/(12*k)` |
| 300 | `50372052` | `Rule` | `Dedekind Reciprocity` | `s(h,k) + s(k,h) = -1/4 + (1/12)*(h/k + k/h + 1/(h*k)) for coprime positive integers h, k` |
| 301 | `fd6d47bc` | `Rule` | `Dedekind Sum Periodicity and Oddness` | `s(h+k,k) = s(h,k); s(-h,k) = -s(h,k); s(h,k) = s(h', k) if h*h' = 1 (mod k)` |
| 302 | `729998e8` | `Rule` | `Dedekind Sum Integrality and Congruence` | `12*k*s(h,k) is an integer for coprime h, k and 12*k*s(h,k) = h + h' (mod k) where h*h' = 1 (mod k)` |
| 303 | `b5abc90c` | `Rule` | `Dedekind Sum Special Values and Bound` | `s(2,k) = (k-1)(k-5)/(24*k) for odd k >= 3; \|s(h,k)\| <= s(1,k) < k/12` |
| 304 | `91318c9c` | `Rule` | `Dedekind Sum via Cotangent Sum` | `s(h,k) = (1/(4k)) sum_(j=1..k-1) cot(pi*j/k) cot(pi*h*j/k) (k >= 2, gcd(h,k) = 1)` |
| 305 | `ab5daa74` | `Rule` | `Dedekind Eta Transformation Link` | `for the Dedekind eta function and (a b; c d) in SL2(Z) with c > 0: log eta((a*tau+b)/(c*tau+d)) = log eta(tau) + (1/2) log((c*tau+d)/i) + i*pi*((a+d)/(12c) - s(d,c)); the Dedekind sum is the multiplier phase (textbook statement)` |
| 306 | `323d04f2` | `Rule` | `Interior Lattice Points under a Rational Diagonal` | `for coprime h, k the triangle with vertices (0,0), (k,0), (k,h) has (h-1)(k-1)/2 interior lattice points, equal to sum_(i=1..k-1) floor(h*i/k) (Pick)` |
| 307 | `1627d388` | `Rule` | `Pick Theorem` | `for a simple lattice polygon: Area = I + B/2 - 1 with I interior and B boundary lattice points; equivalently I + B = Area + B/2 + 1 total lattice points` |
| 308 | `4f3cdf83` | `Rule` | `Ehrhart Polynomial of Lattice Polytopes` | `for a convex lattice d-polytope P the number of lattice points of tP (t = 1, 2, ...) is a polynomial L_P(t) of degree d with leading coefficient vol(P) and constant term 1; unit square (t+1)**2; unit triangle (t+1)(t+2)/2; reciprocity L_P(-t) = (-1)**d * (number of interior points of tP)` |
| 309 | `f6ec70b7` | `Rule` | `Lattice Points under a Hyperbola` | `#{(a,b) in N**2: a*b <= n} = sum_(k=1..n) floor(n/k) = n*log(n) + (2*gamma - 1)*n + Delta(n) with Delta(n) = O(n**theta), theta < 1/3 (see Dirichlet divisor problem)` |
| 310 | `72988702` | `Rule` | `Lattice Points in a Right Triangle` | `#{(x,y) in Z**2: x >= 1, y >= 1, b*x + a*y <= a*b} for positive integers a, b (hypotenuse points included) equals ((a-1)(b-1) + gcd(a,b) - 1)/2 (Pick)` |
| 311 | `ae9379b8` | `Rule` | `Gauss Circle Exact Count` | `N(r) = #{(x,y) in Z**2: x**2+y**2 <= r**2} = 1 + 4*sum_(k>=0) (floor(r**2/(4k+1)) - floor(r**2/(4k+3))) (Jacobi: r_2(n) = 4*(d_1(n) - d_3(n)))` |
| 312 | `60cc84b1` | `Rule` | `Gauss Circle Error Bounds` | `\|N(r) - pi*r**2\| <= 2*sqrt(2)*pi*r (Gauss); Sierpinski O(r**(2/3)); Hardy-Landau Omega(r**(1/2) (log r)**(1/4)); conjecture O(r**(1/2+eps)); best published exponent about 0.629 (Huxley 131/208) in the radius (textbook statements; only the elementary bound is machine-checked)` |
| 313 | `a6af657b` | `Rule` | `Sum of Two Squares Representation Count: r_2(n) = 4*sum_(d \| n) chi_4(d) with chi_4 the nonprincipal character mod 4; mean value (1/N) sum_(n<=N) r_2(n)` | `pi` |
| 314 | `e6bec453` | `Rule` | `Sum of Four Squares Count (Jacobi)` | `r_4(n) = 8*sum_(d \| n, 4 does not divide d) d for n >= 1` |


#### P01.C12 Sums Over Divisors, gcd, lcm, Euler Phi, Moebius and Related Functions  (leaves 315..347, 33 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 315 | `d7f28840` | `Rule` | `Moebius Function Divisor Sum` | `sum_(d \| n) mu(d) = 1 if n = 1 and 0 for n > 1 (mu * 1 = epsilon); Moebius inversion: g(n) = sum_(d \| n) f(d) for all n iff f(n) = sum_(d \| n) mu(n/d) g(d)` |
| 316 | `29289644` | `Rule` | `Euler Phi Divisor Sum (Gauss)` | `sum_(d \| n) phi(d) = n; hence phi(n) = sum_(d \| n) mu(d)*n/d = n*prod_(p \| n) (1 - 1/p)` |
| 317 | `8b570dc9` | `Rule` | `Divisor Function as Convolution` | `tau = 1 * 1, sigma = 1 * id, phi = mu * id, id = 1 * phi, 1 = mu * tau; sigma_a(n) = sum_(d \| n) d**a (n >= 1)` |
| 318 | `1a170dfb` | `Rule` | `Jordan Totient Divisor Sum` | `J_k(n) = n**k*prod_(p \| n) (1 - p**(-k)) satisfies sum_(d \| n) J_k(d) = n**k (J_1 = phi); J_k(n) counts k-tuples in (Z/n)**k with gcd(a_1..a_k, n) = 1` |
| 319 | `04ff1d9f` | `Rule` | `Liouville Function Divisor Sum` | `sum_(d \| n) lambda(d) = 1 if n is a perfect square and 0 otherwise, with lambda(n) = (-1)**Omega(n)` |
| 320 | `dd464cf8` | `Rule` | `Squarefree Indicator Divisor Sum` | `sum_(d \| n) mu(d)**2 = 2**omega(n) with omega(n) the number of distinct prime factors; the number of squarefree divisors` |
| 321 | `53f185d4` | `Rule` | `Squarefree Indicator as Square-Divisor Sum` | `mu(n)**2 = sum_(d**2 \| n) mu(d) (indicator of squarefree n)` |
| 322 | `05dcc18a` | `Rule` | `Sum of Cubes of Divisor Counts` | `sum_(d \| n) tau(d)**3 = (sum_(d \| n) tau(d))**2 (Liouville)` |
| 323 | `d8a3a4c3` | `Rule` | `Von Mangoldt Divisor Sum` | `sum_(d \| n) Lambda(d) = log n with Lambda(p**k) = log p and 0 otherwise; Lambda(n) = -sum_(d \| n) mu(d) log d` |
| 324 | `01cc8792` | `Rule` | `Chebyshev Identity for Floors` | `sum_(n<=x) Lambda(n)*floor(x/n) = log(floor(x)!) for real x >= 1 (Lambda-weighted Dirichlet hyperbola identity)` |
| 325 | `2d539ec1` | `Rule` | `Sum of Divisors via Pentagonal Numbers (Euler)` | `sigma(n) = sigma(n-1) + sigma(n-2) - sigma(n-5) - sigma(n-7) + sigma(n-12) + sigma(n-15) - ... over generalised pentagonal numbers k(3k-1)/2, with the term sigma(0) replaced by n` |
| 326 | `4a5f6d4d` | `Rule` | `Lambert Series Coefficients` | `sum_(n>=1) a_n x**n/(1 - x**n) = sum_(N>=1) (sum_(d \| N) a_d) x**N; a_n = 1 gives tau(N), a_n = n gives sigma(N), a_n = phi(n) gives N, a_n = mu(n) gives x` |
| 327 | `517bd465` | `Rule` | `Pillai Arithmetical Function` | `P(n) = sum_(k=1..n) gcd(k,n) = sum_(d \| n) d*phi(n/d); multiplicative with P(p**a) = (a+1)*p**a - a*p**(a-1)` |
| 328 | `61daf447` | `Rule` | `Sum of lcm with n` | `sum_(k=1..n) lcm(k,n) = (n/2)*(1 + sum_(d \| n) d*phi(d)) for n >= 1` |
| 329 | `f14e144a` | `Rule` | `Sum of Totatives` | `sum_(1<=k<=n, gcd(k,n)=1) k = n*phi(n)/2 for n >= 2; sum of squares of totatives = n**2*phi(n)/3 + (n/6)*prod_(p \| n)(1-p)` |
| 330 | `5bc17035` | `Rule` | `Double gcd Sum` | `sum_(i=1..n) sum_(j=1..n) gcd(i,j) = sum_(d=1..n) phi(d)*floor(n/d)**2; sum_(i=1..n) sum_(j=1..n) [gcd(i,j)=1] = sum_(d=1..n) mu(d)*floor(n/d)**2` |
| 331 | `dc7206aa` | `Rule` | `Product Identity gcd times lcm` | `gcd(a,b)*lcm(a,b) = a*b; sum_(i,j<=n) lcm(i,j) = sum_(i,j<=n) i*j/gcd(i,j) (definition-level identity used to reduce lcm sums to gcd sums)` |
| 332 | `67e58551` | `Rule` | `Mean Order of Euler Phi` | `sum_(k<=n) phi(k) = (1/2)*(1 + sum_(d<=n) mu(d)*floor(n/d)**2) = 3*n**2/pi**2 + O(n*log n)` |
| 333 | `c253894c` | `Rule` | `Mean Order of Sigma` | `sum_(k<=n) sigma(k) = sum_(d<=n) d*floor(n/d) = pi**2*n**2/12 + O(n*log n)` |
| 334 | `055b9f4d` | `Rule` | `Sum of Remainders` | `sum_(k=1..n) (n mod k) = n**2 - sum_(k=1..n) k*floor(n/k) = n**2 - sum_(k<=n) sigma(k) ~ (1 - pi**2/12)*n**2` |
| 335 | `3d5ddf8e` | `Rule` | `Counting Squarefree Integers` | `Q(x) = #{n <= x squarefree} = sum_(d>=1) mu(d)*floor(x/d**2) = 6*x/pi**2 + O(sqrt(x))` |
| 336 | `d0458c40` | `Rule` | `Density of Coprime Pairs: #{(a,b) in [1,n]**2: gcd(a,b) = 1}/n**2` | `6/pi**2 = 1/zeta(2) as n -> inf; exact count 2*Phi(n) - 1 with Phi(n) = sum_(k<=n) phi(k)` |
| 337 | `37867510` | `Rule` | `Dirichlet Hyperbola Method` | `for arithmetical f, g with F(x) = sum_(n<=x) f(n), G(x) = sum_(n<=x) g(n) and any 1 <= y <= x: sum_(n<=x) (f*g)(n) = sum_(a<=y) f(a)*G(x/a) + sum_(b<=x/y) g(b)*F(x/b) - F(y)*G(x/y); evaluates in O(sqrt x) operations when F, G are O(1) computable` |
| 338 | `bc307c78` | `Rule` | `Dirichlet Divisor Problem` | `D(x) = sum_(n<=x) tau(n) = x*log x + (2*gamma - 1)*x + Delta(x); Dirichlet O(sqrt x), Voronoi O(x**(1/3) log x), Huxley O(x**(131/416)); Hardy: Delta(x) = Omega(x**(1/4)) (textbook statements; the main term is machine-checked)` |
| 339 | `57160fde` | `Rule` | `Mertens Function Definition and Bounds` | `M(n) = sum_(k<=n) mu(k); the Mertens conjecture \|M(n)\| < sqrt(n) is false (Odlyzko-te Riele 1985) although no counterexample is known below 10**14 (verified here for n < 1500); M(n) = o(n) is equivalent to the prime number theorem` |
| 340 | `195f9f66` | `Rule` | `Sum of Moebius over n Reciprocals: sum_(n<=x) mu(n)/n` | `0 as x -> inf (equivalent to the prime number theorem) with \|sum_(n<=x) mu(n)/n\| <= 1 for all x >= 1` |
| 341 | `8d07ca77` | `Rule` | `Legendre Prime Counting Identity` | `pi(x) - pi(sqrt x) + 1 = sum_(d \| P) mu(d)*floor(x/d) with P the product of the primes <= sqrt(x) (inclusion-exclusion sieve; 2**(pi(sqrt x)) terms)` |
| 342 | `b5bf7345` | `Rule` | `Chebyshev Functions` | `theta(x) = sum_(p<=x) log p, psi(x) = sum_(n<=x) Lambda(n) = sum_(k>=1) theta(x**(1/k)); PNT is equivalent to psi(x) ~ x; Rosser-Schoenfeld: theta(x) < 1.01624*x for x > 0 and psi(x) < 1.03883*x` |
| 343 | `2cfc3236` | `Rule` | `Mertens Theorems` | `sum_(p<=x) log(p)/p = log x + O(1); sum_(p<=x) 1/p = log log x + M + O(1/log x) with M = 0.2614972128 (Meissel-Mertens); prod_(p<=x) (1 - 1/p)**(-1) ~ e**gamma * log x` |
| 344 | `82ad2e59` | `Rule` | `Rosser Bounds for pi(x)` | `x/log x < pi(x) for x >= 17 and pi(x) < 1.25506*x/log x for x > 1 (Rosser-Schoenfeld); checked for 17 <= x <= 20000` |
| 345 | `8a4c342a` | `Rule` | `Euler Product Truncation` | `prod_(p<=y) (1 - p**(-s))**(-1) = sum over y-smooth n of n**(-s) (exact, Re s > 1, by unique factorisation); at s = 2 the product over p <= 2000 approximates zeta(2) = pi**2/6 within 1e-3` |
| 346 | `0bea476e` | `Rule` | `Euclid Perfect Number Sum` | `if 2**p - 1 is prime then n = 2**(p-1)*(2**p - 1) satisfies sigma(n) = 2n (Euclid); every even perfect number has this form (Euler)` |
| 347 | `60668015` | `Rule` | `Sum of Primes Asymptotics` | `sum_(p<=x) p ~ x**2/(2*log x); exact small values 2+3+5+7 = 17 and sum_(p<=100) p = 1060; the Lucy-Hedgehog method computes sum_(p<=n) p**k exactly in O(n**(3/4)) time` |


#### P01.C13 q-Sums: q-Binomial Theorem, q-Vandermonde, q-Saalschutz and q-Analogues of Power Sums  (leaves 348..373, 26 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 348 | `a1f83e68` | `Rule` | `q-Integer and q-Factorial: [n]_q = (1 - q**n)/(1 - q) = 1 + q + q**2 + ... + q**(n-1); [n]_q! = prod_(j=1..n) [j]_q; limit q` | `1 gives n and n!; sum_(k=0..n-1) q**k = [n]_q` |
| 349 | `7b76f2a3` | `Rule` | `q-Binomial Coefficient` | `[n,k]_q = [n]_q!/([k]_q! [n-k]_q!) = (q;q)_n/((q;q)_k (q;q)_(n-k)) is a polynomial in q of degree k(n-k) with nonnegative integer coefficients, palindromic, with value C(n,k) at q = 1` |
| 350 | `ab599e82` | `Rule` | `q-Pascal Rules` | `[n,k]_q = [n-1,k-1]_q + q**k*[n-1,k]_q = q**(n-k)*[n-1,k-1]_q + [n-1,k]_q (n >= 1, 1 <= k <= n-1)` |
| 351 | `094cec17` | `Rule` | `Gaussian Binomial Degree Formula` | `deg [n,k]_q = k*(n-k); [n,k]_q is the generating polynomial of partitions fitting in a k x (n-k) box: [n,k]_q = sum_(lambda in box) q**(\|lambda\|); the coefficient sum is C(n,k)` |
| 352 | `13230bd8` | `Rule` | `Number of Subspaces of a Finite Vector Space` | `the number of k-dimensional subspaces of F_q**n (q a prime power) is [n,k]_q (Gaussian binomial); [4,2]_2 = 35, [4,2]_3 = 130; Galois numbers G_n(2) = sum_k [n,k]_2 = 1, 2, 5, 16, 67, 374` |
| 353 | `a13b9477` | `Rule` | `q-Lucas Theorem at Roots of Unity` | `if zeta is a primitive d-th root of unity then [n,k]_zeta = C(floor(n/d), floor(k/d)) * [n mod d, k mod d]_zeta (the Gaussian binomial is a polynomial, so the value at zeta is defined even though [d]_zeta = 0; computed by q-Pascal)` |
| 354 | `0862c0ac` | `Rule` | `q-Binomial Theorem (Gauss-Cauchy)` | `prod_(k=0..n-1) (1 + q**k*x) = sum_(k=0..n) q**(k(k-1)/2) [n,k]_q x**k; equivalently (x;q)_n = sum_(k=0..n) (-1)**k q**(k(k-1)/2) [n,k]_q x**k` |
| 355 | `b7a30ce2` | `Rule` | `Alternating q-Binomial Row Sum` | `sum_(k=0..n) (-1)**k [n,k]_q = prod_(j=1..n/2) (1 - q**(2j-1)) for even n and 0 for odd n (Gauss)` |
| 356 | `d1d3ba44` | `Rule` | `q-Hockey Stick Identities` | `sum_(k=m..n) q**(k-m)*[k,m]_q = [n+1,m+1]_q and sum_(k=m..n) q**((m+1)(n-k))*[k,m]_q = [n+1,m+1]_q` |
| 357 | `895e0166` | `Rule` | `q-Vandermonde Identity` | `[m+n,k]_q = sum_j [m,k-j]_q [n,j]_q q**(j*(m-k+j)) (sum over max(0,k-m) <= j <= min(n,k)); the q-analogue of Chu-Vandermonde` |
| 358 | `7e7127f1` | `Rule` | `q-Vandermonde Product Form` | `[m+n,n]_q = sum_(k=0..min(m,n)) [m,k]_q [n,k]_q q**((m-k)*(n-k)); the q-analogue of sum_k C(m,k)C(n,k) = C(m+n,n)` |
| 359 | `d88892fe` | `Rule` | `q-Chu-Vandermonde Sum` | `2phi1(q**(-n), b; c; q, q) = (c/b;q)_n/(c;q)_n * b**n for integer n >= 0 (terminating q-Chu-Vandermonde; second form 2phi1(q**(-n),b;c;q,c*q**n/b) = (c/b;q)_n/(c;q)_n)` |
| 360 | `4bfc6d0c` | `Rule` | `q-Pfaff-Saalschutz Sum` | `3phi2(a, b, q**(-n); c, a*b*q**(1-n)/c; q, q) = (c/a;q)_n (c/b;q)_n/((c;q)_n (c/(a*b);q)_n) for integer n >= 0 (balanced terminating series)` |
| 361 | `d8b8c411` | `Rule` | `q-Binomial Theorem as Limit of q-Chu-Vandermonde: sum_(k=0..n) [n,k]_q (-1)**k q**(k(k-1)/2) x**k = (x;q)_n is the b` | `infinity (or c -> 0) limit of the terminating q-Chu-Vandermonde sum (Cauchy binomial theorem)` |
| 362 | `3d0a9717` | `Rule` | `q-Analogue of Sum of Squares of Binomials` | `sum_(k=0..n) q**(k**2)*[n,k]_q**2 = [2n,n]_q (n >= 0)` |
| 363 | `15fb1b38` | `Rule` | `Galois Number Sum` | `G_n(q) = sum_(k=0..n) [n,k]_q (the total number of subspaces of F_q**n) has no product formula; recurrence G_(n+1)(q) = 2*G_n(q) + (q**n - 1)*G_(n-1)(q); G_n(2) = 1, 2, 5, 16, 67, 374` |
| 364 | `248f47f3` | `Rule` | `q-Analogue of the Sum of Integers: sum_(k=0..n-1) [k]_q = ([n]_q - n)/(q - 1) and sum_(k=1..n) [k]_q = ([n+1]_q - (n+1))/(q-1) (q != 1); limit q` | `1 gives n(n-1)/2` |
| 365 | `17cad496` | `Rule` | `q-Triangular Numbers as Gaussian Binomial` | `[n+1,2]_q = sum_(k=1..n) q**(k-1)*[k]_q = [n]_q*[n+1]_q/[2]_q (the q-analogue of n(n+1)/2); special case of the q-hockey stick with m = 1` |
| 366 | `3d9ab323` | `Rule` | `Gauss Sum of q**(k) [k]_q (Arithmetico-Geometric q-Sum)` | `sum_(k=0..n-1) k*q**k = (q - n*q**n + (n-1)*q**(n+1))/(1 - q)**2 (q != 1)` |
| 367 | `d339f19c` | `Rule` | `q-Derivative (Jackson): D_q f(x) = (f(q*x) - f(x))/((q-1)*x) (x != 0, q != 1); D_q x**n = [n]_q*x**(n-1); product rule D_q(f g)(x) = f(q*x) D_q g(x) + g(x) D_q f(x); limit q` | `1 is d/dx` |
| 368 | `13e97e61` | `Rule` | `Jackson q-Integral: integral_q(0..a) f(x) d_qx = (1-q)*a*sum_(k>=0) q**k*f(a*q**k) for 0 < q < 1; for f = x**m: a**(m+1)*(1-q)/(1-q**(m+1)) = a**(m+1)/[m+1]_q; q` | `1 gives a**(m+1)/(m+1)` |
| 369 | `5ba6f526` | `Rule` | `q-Fundamental Theorem (Jackson)` | `if D_q F = f then integral_q(a..b) f d_qx = F(b) - F(a); the sum (1-q)*sum_(k=0..n-1) q**k f(q**k) is the antidifference form on the geometric lattice {q**k}; for f = x**m it equals (1 - q**(n*(m+1)))/[m+1]_q` |
| 370 | `fe6e651d` | `Rule` | `q-Exponential Truncated Sum Identity` | `sum_(k=0..n) [n,k]_q q**(k(k-1)/2) x**k = (-x;q)_n-type finite product: sum_(k=0..n) q**(k(k-1)/2) [n,k]_q x**k = prod_(j=0..n-1) (1 + q**j x) (equivalent to the q-binomial theorem; Euler finite exponential)` |
| 371 | `eda55989` | `Rule` | `q-Catalan Numbers (Carlitz-Riordan)` | `C_(n+1)(q) = sum_(k=0..n) q**((k+1)(n-k)) C_k(q) C_(n-k)(q) with C_0 = 1; C_1 = 1, C_2 = 1 + q, C_3 = 1 + q + 2q**2 + q**3; C_n(1) = Cat_n` |
| 372 | `d90718a3` | `Rule` | `MacMahon q-Counting of Inversions` | `sum_(sigma in S_n) q**inv(sigma) = [n]_q! (permutation inversions); sum over multiset permutations of q**inv = q-multinomial coefficient [n; k_1..k_m]_q` |
| 373 | `785018f0` | `Rule` | `Major Index Equidistribution` | `sum_(sigma in S_n) q**maj(sigma) = [n]_q! with maj the sum of descent positions (MacMahon: maj and inv are equidistributed)` |


#### P01.C14 Gosper's Algorithm: Decision Statements and Worked Examples  (leaves 374..413, 40 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 374 | `5dff32e8` | `Rule` | `Hypergeometric Term` | `t(k) is hypergeometric if t(k+1)/t(k) = f(k)/g(k) is a rational function of k (f, g polynomials); examples: a**k, k!, C(n,k), (a)_k/(b)_k, k**m and their products and quotients` |
| 375 | `7ff18766` | `Rule` | `Gosper Problem` | `given a hypergeometric term t(k), decide whether there is a hypergeometric T with T(k+1) - T(k) = t(k) and find it; then sum_(k=a..b-1) t(k) = T(b) - T(a); necessarily T(k) = R(k)*t(k) with R rational (Gosper 1978)` |
| 376 | `bbd8724e` | `Rule` | `Gosper Normal Form` | `write t(k+1)/t(k) = (a(k)/b(k)) * (c(k+1)/c(k)) with polynomials a, b, c and gcd(a(k), b(k+j)) = 1 for every integer j >= 0; computed by repeatedly removing the common factor h = gcd(a(k), b(k+j)) for each j >= 0 for which it is nontrivial: a <- a/h, b <- b/h(k-j), c <- c * prod_(i=1..j) h(k-i); only integer j that are roots of the resultant Res_k(a(k), b(k+j)) matter` |
| 377 | `5c3e41fc` | `Rule` | `Gosper Key Equation` | `T(k) = b(k-1)*x(k)/c(k) * t(k) is an antidifference of t iff the polynomial x satisfies a(k) x(k+1) - b(k-1) x(k) = c(k); t is Gosper-summable iff this linear equation has a polynomial solution, and any rational solution is automatically a polynomial` |
| 378 | `ab7d19d9` | `Rule` | `Gosper Degree Bound` | `the degree of the polynomial solution x is bounded explicitly in terms of deg a, deg b, deg c and, when deg a = deg b and the two leading coefficients agree, one extra candidate root of an indicial equation (A=B section 5.3); so the unknown coefficients form a finite linear system solvable by exact Gaussian elimination` |
| 379 | `692843bb` | `Rule` | `Gosper Complexity` | `with exact rational arithmetic the cost is polynomial in the degrees and coefficient sizes (the dominant steps are the resultant giving the shifts j and the linear solve of size about deg x); no search over closed forms is needed, so failure is a proof of non-summability within hypergeometric terms` |
| 380 | `916e2b87` | `Rule` | `Gosper Fails Conclusion` | `if the key equation has no polynomial solution then no hypergeometric (indeed no term of the form R(k) t(k) with R rational) antidifference of t exists; e.g. sum_(k<n) C(2k,k) and sum_(k<n) 1/k! have no closed form of this kind` |
| 381 | `5eb66482` | `Rule` | `Gosper from Wilf-Zeilberger Side` | `to find G with F(n+1,k) - F(n,k) = G(n,k+1) - G(n,k) apply Gosper in k to t(k) = F(n+1,k) - F(n,k) (n as a parameter); success gives G, failure proves no hypergeometric certificate (see WZ chapter)` |
| 382 | `60e4b84b` | `Rule` | `Indefinite Versus Definite Summation` | `Gosper decides indefinite summation sum_(k<m) t(k) in closed form; a definite sum over the whole support (sum over all k) can still have a closed form when the indefinite one fails, e.g. sum_k C(n,k) = 2**n although sum_(k<m) C(n,k) is not summable; that case needs Zeilberger creative telescoping` |
| 383 | `7249a103` | `Rule` | `Gosper Fails for Fibonacci Reciprocals and Harmonic Terms` | `terms such as F_k, H_k, 1/F_k are not hypergeometric (the ratio is not rational), so Gosper does not apply; sum_(k=1..n) F_k = F_(n+2) - 1 and sum_(k<=n) H_k = (n+1)H_n - n are obtained by recurrence ansatz or by Karr algorithm instead` |
| 384 | `47ca825a` | `Rule` | `Gosper Preprocessing by Shifting` | `if t(k) = u(k+1) - u(k) with u hypergeometric then Gosper finds u (up to the additive constant); the sum of two Gosper-summable terms is Gosper-summable, but a sum of two non-summable terms can be summable (e.g. t(k) = (k+1)*k! - ... pairs), so decompose only after combining into a single hypergeometric term when possible` |
| 385 | `322bffbf` | `Rule` | `Gosper-Petkovsek Normal Form` | `every rational function r(k) = f(k)/g(k) admits a factorisation r(k) = (A(k)/B(k)) * (C(k+1)/C(k)) with polynomials A, B, C and gcd(A(k), B(k+h)) = 1 for all integers h >= 0; this normal form underlies the Gosper, Zeilberger and Hyper algorithms (Petkovsek 1992); verified here on (k+1)(2k+3)/((k+3)(2k+1))` |
| | | | **Gosper-summable terms (decision by implementation; antidifference verified by exact telescoping)** | |
| 386 | `db69bddb` | `Row` | `t(k) = 2**k` | `Gosper-summable: sum_(k<n) 2**k = 2**n - 1` |
| 387 | `24f4067e` | `Row` | `t(k) = k*2**k` | `Gosper-summable: sum_(k<n) k*2**k = (n-2)*2**n + 2` |
| 388 | `9314b606` | `Row` | `t(k) = k**2*2**k` | `Gosper-summable: sum_(k<n) k**2*2**k = (n**2 - 4n + 6)*2**n - 6` |
| 389 | `c28ea7c8` | `Row` | `t(k) = k**3/2**k` | `Gosper-summable: sum_(k<n) k**3/2**k = 26 - (n**3 + 6n**2 + 18n + 26)/2**n` |
| 390 | `ebf961e5` | `Row` | `t(k) = k*k!` | `Gosper-summable: sum_(k<n) k*k! = n! - 1` |
| 391 | `be80eb76` | `Row` | `t(k) = (k**2+1)*k!` | `Gosper-summable: sum_(k=0..n) (k**2+1) k! = n*(n+1)! + 1 (antidifference (k-1)*k! up to a constant)` |
| 392 | `839a5ef1` | `Row` | `t(k) = k**2` | `Gosper-summable: sum_(k<n) k**2 = (n-1)n(2n-1)/6` |
| 393 | `007c05a4` | `Row` | `t(k) = C(k,3)` | `Gosper-summable: sum_(k<n) C(k,3) = C(n,4)` |
| 394 | `7f85719a` | `Row` | `t(k) = 1/(k(k+1))` | `Gosper-summable: sum_(k=1..n-1) 1/(k(k+1)) = 1 - 1/n` |
| 395 | `6ece1dbd` | `Row` | `t(k) = 1/(k(k+1)(k+2))` | `Gosper-summable: antidifference -1/(2k(k+1)) up to a constant` |
| 396 | `b0a38a16` | `Row` | `t(k) = 1/(k**2 - 1)` | `Gosper-summable: sum_(k=2..n-1) 1/(k**2-1) = 3/4 - (2n-1)/(2n(n-1)) (rational antidifference)` |
| 397 | `7e0b5c52` | `Row` | `t(k) = 1/(4k**2 - 1)` | `Gosper-summable: sum_(k=1..n-1) 1/(4k**2-1) = (n-1)/(2n-1)` |
| 398 | `0cd22321` | `Row` | `t(k) = (2k+1)/(k**2 (k+1)**2)` | `Gosper-summable: antidifference -1/k**2` |
| 399 | `0eedc9d1` | `Row` | `t(k) = k/(k+1)!` | `Gosper-summable: sum_(k=1..n-1) k/(k+1)! = 1 - 1/n!` |
| 400 | `308dbca4` | `Row` | `t(k) = C(2k,k)/4**k` | `Gosper-summable: sum_(k<n) C(2k,k)/4**k = 2n*C(2n,n)/4**n` |
| 401 | `b043aab9` | `Row` | `t(k) = (-1)**k*C(6,k)` | `Gosper-summable: sum_(j<k) (-1)**j C(6,j) = (-1)**(k-1) C(5,k-1)` |
| 402 | `fc81039c` | `Row` | `t(k) = (-1)**k*C(10,k)*C(10+k,k)` | `not Gosper-summable (no hypergeometric antidifference): the partial sums of the shifted-Legendre coefficients have no hypergeometric closed form, although the full sum over k = 0..10 equals 1` |
| 403 | `eb6aa7f5` | `Row` | `t(k) = 1/k` | `not Gosper-summable (no hypergeometric antidifference): sum_(k<n) 1/k = H_(n-1) is not hypergeometric` |
| 404 | `2e3a73f5` | `Row` | `t(k) = 1/k**2` | `not Gosper-summable (no hypergeometric antidifference): sum_(k<n) 1/k**2 = H^(2)_(n-1) is not rational` |
| 405 | `391e5468` | `Row` | `t(k) = 1/(k**2+1)` | `not Gosper-summable (no hypergeometric antidifference): no rational antidifference` |
| 406 | `71a81428` | `Row` | `t(k) = k!` | `not Gosper-summable (no hypergeometric antidifference): sum_(k<n) k! has no closed form` |
| 407 | `6ce632bc` | `Row` | `t(k) = 1/k!` | `not Gosper-summable (no hypergeometric antidifference): partial sums of the exponential series` |
| 408 | `71cdc055` | `Row` | `t(k) = 2**k/k` | `not Gosper-summable (no hypergeometric antidifference): partial sums of -log(1-x) at x = 2` |
| 409 | `7703983c` | `Row` | `t(k) = C(2k,k)` | `not Gosper-summable (no hypergeometric antidifference): sum_(k<n) C(2k,k) has no hypergeometric closed form` |
| 410 | `7cfdc080` | `Row` | `t(k) = C(2k,k)/(k+1) (Catalan)` | `not Gosper-summable (no hypergeometric antidifference): sum_(k<n) Cat_k has no hypergeometric closed form` |
| 411 | `1aa6e055` | `Row` | `t(k) = C(6,k)` | `not Gosper-summable (no hypergeometric antidifference): partial row sums of Pascal triangle have no closed form` |
| 412 | `f65b79f8` | `Row` | `t(k) = k*C(6,k)` | `not Gosper-summable (no hypergeometric antidifference): partial row sums of k*C(n,k) are sums of a binomial row of size n-1 (no closed form)` |
| 413 | `c4e3f0b1` | `Row` | `t(k) = 1/C(n,k), n symbolic or large` | `Gosper fails for symbolic n; for each fixed integer n it succeeds only formally with a rational R of degree about n+1 whose poles lie at integers of [0,n] (n = 6: deg R = 7 with R undefined at the pole k = 0), so no closed form uniform in n exists and the full row sum is sum_(k) 1/C(n,k) = (n+1)/2**(n+1) * sum_(j=1..n+1) 2**j/j` |


#### P01.C15 Zeilberger Algorithm, Creative Telescoping and WZ Pairs  (leaves 414..435, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 414 | `317b88c6` | `Rule` | `Creative Telescoping Problem` | `for a proper hypergeometric F(n,k) find polynomials a_0(n),...,a_J(n) (not all zero) and a rational function R(n,k) such that sum_(j=0..J) a_j(n) F(n+j,k) = G(n,k+1) - G(n,k) with G(n,k) = R(n,k) F(n,k); summing over k gives the recurrence sum_j a_j(n) f(n+j) = boundary terms for f(n) = sum_k F(n,k) (Zeilberger 1990)` |
| 415 | `cd4c06de` | `Rule` | `Zeilberger Algorithm Procedure` | `for J = 0, 1, 2, ... run the parametrised Gosper algorithm on t(k) = sum_(j=0..J) a_j(n) F(n+j,k) with the a_j as unknowns: the Gosper normal form is taken for the hypergeometric term in k, the key equation a(k) x(k+1) - b(k-1) x(k) = c(k) * sum_j a_j P_j(k) becomes a linear system in the coefficients of x and the a_j; the first J with a nontrivial solution gives the minimal recurrence of the method` |
| 416 | `03487448` | `Rule` | `Zeilberger Existence Theorem` | `for a proper hypergeometric term F(n,k) = P(n,k)*prod (a_i n + b_i k + c_i)!**(e_i) x**k y**n ... (Wilf-Zeilberger 1992) a recurrence of some finite order J exists, with order bounded by a function of the numbers of factorials; the definite sum over k is therefore holonomic (P-recursive) in n` |
| 417 | `f16f3e29` | `Rule` | `Zeilberger Applied to Squares of Binomials` | `for F(n,k) = C(n,k)**2 creative telescoping with J = 1 gives (n+1)*f(n+1) = 2*(2n+1)*f(n), hence sum_k C(n,k)**2 = C(2n,n); the implemented parametrised Gosper returns the first-order vector (a_0, a_1) proportional to (-2(2n+1), n+1) for n = 3..8` |
| 418 | `240a69ea` | `Rule` | `Zeilberger Applied to Cubes of Binomials (Franel)` | `for F(n,k) = C(n,k)**3 the minimal order is J = 2: (n+2)**2 f(n+2) = (7(n+1)**2 + 7(n+1) + 2) f(n+1) + 8(n+1)**2 f(n) with f(n) = sum_k C(n,k)**3; the implemented parametrised Gosper returns exactly this vector (proportional) for n = 3..8` |
| 419 | `389af033` | `Rule` | `Zeilberger Order Dichotomy for Franel Sums` | `sum_k C(n,k)**3 has no closed hypergeometric form: the J = 1 creative telescoping system has only the trivial solution while J = 2 succeeds, and by Petkovsek Hyper the Franel recurrence has no hypergeometric solution` |
| 420 | `54397f7b` | `Rule` | `Certificate of Creative Telescoping` | `the certificate R(n,k) = G(n,k)/F(n,k) is a rational function; for sum_k C(n,k)**2 = C(2n,n) with F(n,k) = C(n,k)**2/C(2n,n) the WZ certificate is R(n,k) = -k**2*(3n - 2k + 3)/(2*(2n+1)*(n+1-k)**2), G = R*F, and F(n+1,k) - F(n,k) = G(n,k+1) - G(n,k)` |
| 421 | `62655322` | `Rule` | `Wilf-Zeilberger Pair: F(n,k), G(n,k) form a WZ pair if F(n+1,k) - F(n,k) = G(n,k+1) - G(n,k) and G(n,k)` | `0 as k -> +-infinity; then sum_k F(n,k) is independent of n, so evaluating at one n0 gives the closed form; G(n,k) = R(n,k) F(n,k) with R rational (WZ certificate)` |
| 422 | `dbcdcb57` | `Rule` | `WZ Pair Example (Central Binomial Identity)` | `with F(n,k) = (-1)**k C(n,k) C(2k,k) 4**(n-k)/C(2n,n) and certificate R(n,k) = (2k-1)/(2n+1): G(n,k) = R(n,k) F(n,k-1) satisfies F(n+1,k) - F(n,k) = G(n,k+1) - G(n,k), proving sum_k (-1)**k C(n,k) C(2k,k) 4**(n-k) = C(2n,n)` |
| 423 | `1f0b5922` | `Rule` | `WZ Dual Pair` | `if (F,G) is a WZ pair then (F-hat, G-hat) with F-hat(n,k) = G(k,n) and G-hat(n,k) = F(k,n) is again a WZ pair (swap the roles of n and k in F(n+1,k) - F(n,k) = G(n,k+1) - G(n,k)), giving a second identity from the same certificate` |
| 424 | `26300b2a` | `Rule` | `Summing WZ Pair over All k` | `if (F,G) is a WZ pair then sum_(k) (F(n+1,k) - F(n,k)) = lim G(n,M) - lim G(n,-M) = 0, so the constant sum is fixed by one value; for finite support the sum over k from a to b satisfies sum_(k=a..b) F(n+1,k) - F(n,k) = G(n,b+1) - G(n,a), the finite form used for boundary terms` |
| 425 | `226f457d` | `Rule` | `Zeilberger Recurrence for Sum of Binomials Squared Times Geometric Weight` | `f(n) = sum_k C(n,k)**2 x**k satisfies (n+2) f(n+2) = (2n+3)(1+x) f(n+1) - (n+1)(1-x)**2 f(n) (Legendre-type three-term recurrence)` |
| 426 | `0cd42ec4` | `Rule` | `Zeilberger Recurrence for Central Delannoy Numbers` | `f(n) = sum_k C(n,k) C(n+k,k) satisfies (n+2) f(n+2) = 3(2n+3) f(n+1) - (n+1) f(n), f = 1, 3, 13, 63, 321` |
| 427 | `fb387c40` | `Rule` | `Zeilberger Recurrence for Apery Numbers` | `a(n) = sum_k C(n,k)**2 C(n+k,k)**2 satisfies (n+2)**3 a(n+2) = (34(n+1)**3 + 51(n+1)**2 + 27(n+1) + 5) a(n+1) - (n+1)**3 a(n) (order 2, degree 3; used for the irrationality proof of zeta(3))` |
| 428 | `b63f48c7` | `Rule` | `Zeilberger Recurrence for the Even-Index Binomial Sum` | `f(n) = sum_k C(n,2k) satisfies f(n+1) = 2*f(n) for n >= 1 (f(n) = 2**(n-1)); creative telescoping with J = 1 returns a_0 = -2, a_1 = 1` |
| 429 | `828485e8` | `Rule` | `Dixon Sum of Cubes of Binomials` | `sum_k (-1)**k C(2n,k)**3 = (-1)**n*(3n)!/(n!)**3 (Dixon identity with a = b = c = n), a creative-telescoping evaluation with a first-order recurrence in n` |
| 430 | `e8808163` | `Rule` | `Abramov Rational Summation Criterion` | `a rational function r(k) has a rational antidifference iff after partial fractions r(k) = poly(k) + sum_i sum_(s>=1) c_(i,s)/(k - a_i)**s the coefficients grouped by the Z-shift equivalence class of poles and by the order s each sum to zero; Abramov reduction r = Delta(u) + v with v having no integer-shift-equivalent poles decides it; v = 0 iff summable` |
| 431 | `d2bb5574` | `Rule` | `Paule Greatest Factorial Factorisation` | `Paule (1995) finds the Gosper form of a rational term by the greatest factorial factorisation (GFF) of numerator and denominator, replacing the resultant computation of shifts by gcd computations of falling-factorial blocks; avoids factoring integers and gives the dispersion implicitly` |
| 432 | `c5f1d7d4` | `Rule` | `Petkovsek Hyper Algorithm` | `given a linear recurrence with polynomial coefficients, Hyper(n) finds all hypergeometric solutions: for sum_(i=0..d) p_i(n) y(n+i) = 0 enumerate factorisations of p_0 and p_d with the Gosper-Petkovsek normal form, solve for the polynomial part by a degree-bounded linear system; the output is a basis of hypergeometric solutions (Petkovsek 1992)` |
| 433 | `bf47d709` | `Rule` | `Hypergeometric Solution Counts` | `a recurrence of order d has at most d linearly independent hypergeometric solutions up to equivalence, and the sum of two hypergeometric terms is not hypergeometric unless they are similar (ratio rational); so a solution space with a hypergeometric basis element factors the operator` |
| 434 | `c740ebcf` | `Rule` | `Karr Algorithm Statement` | `Karr (1981) decides summation in PiSigma-fields: for a difference field (K(t_1,...,t_m), sigma) built by adjoining sums (sigma t = t + f) and products (sigma t = f*t), a term f has a PiSigma antidifference g with sigma g - g = f iff a degree-bounded linear system over the constants has a solution; harmonic numbers and nested sums are covered, and it decides when two sums are algebraically dependent` |
| 435 | `f8cfc8c3` | `Rule` | `Refined Karr Theory (Schneider)` | `Schneider extends Karr to RPiSigma*-extensions (including (-1)**k and roots of unity) with parameterised telescoping and creative telescoping algorithms; the Sigma package implements them and finds recurrences and closed forms in terms of nested harmonic-type sums` |


#### P01.C16 Summation by Parts, Abel Transformation and Finite Convergence Statements  (leaves 436..451, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 436 | `97357b2d` | `Rule` | `Summation by Parts (Forward Form)` | `sum_(k=a..b-1) u(k) Delta v(k) = u(b) v(b) - u(a) v(a) - sum_(k=a..b-1) v(k+1) Delta u(k) (discrete integration by parts)` |
| 437 | `4d13625c` | `Rule` | `Summation by Parts (Nabla Form)` | `sum_(k=a..b) f(k) (g(k) - g(k-1)) = f(b) g(b) - f(a) g(a-1) - sum_(k=a..b-1) (f(k+1) - f(k)) g(k)` |
| 438 | `7fbcaade` | `Rule` | `Abel Transformation` | `with A_k = sum_(j=1..k) a_j and A_0 = 0: sum_(k=1..n) a_k b_k = A_n b_n + sum_(k=1..n-1) A_k (b_k - b_(k+1)) = A_n b_(n+1) + sum_(k=1..n) A_k (b_k - b_(k+1)) (Abel summation by parts)` |
| 439 | `59ab30a4` | `Rule` | `Abel Lemma (Bound)` | `if b_1 >= b_2 >= ... >= b_n >= 0 and m <= A_k <= M for all partial sums A_k = a_1 + ... + a_k, with m <= 0 <= M, then m*b_1 <= sum_(k=1..n) a_k b_k <= M*b_1; in particular \|sum a_k b_k\| <= max_k \|A_k\| * b_1` |
| 440 | `cce4adf1` | `Rule` | `Dirichlet Test (Finite Tail Estimate): if the partial sums of a_k are bounded by M and b_k is monotone with b_k` | `0 then for m <= n: \|sum_(k=m..n) a_k b_k\| <= 2*M*b_m (nonincreasing b), hence sum a_k b_k converges (Cauchy criterion)` |
| 441 | `818e5e73` | `Rule` | `Abel Test (Finite Form)` | `if the tail sums of sum a_k satisfy \|a_m + ... + a_j\| <= eps for all j >= m and b_k is monotone with \|b_k\| <= B then \|sum_(k=m..n) a_k b_k\| <= eps*(\|b_n\| + \|b_m - b_n\|) <= 2*eps*B; hence sum a_k b_k converges (textbook statement)` |
| 442 | `2f5d25d6` | `Rule` | `Leibniz Alternating Series Bound` | `for b_k decreasing to 0, the partial sums s_n = sum_(k=0..n) (-1)**k b_k satisfy s_(2m+1) <= s <= s_(2m) and \|s - s_n\| <= b_(n+1); this is the Abel lemma with a_k = (-1)**k` |
| 443 | `0cba5992` | `Rule` | `Kronecker Lemma (Finite Statement): if sum_(k=1..n) x_k/b_k is bounded in n and 0 < b_1 <= b_2 <= ...` | `infinity, then (1/b_n) sum_(k=1..n) x_k -> 0; the identity behind it: sum_(k=1..n) x_k = b_n*S_n - sum_(k=1..n-1) S_k (b_(k+1) - b_k) with S_k = sum_(j<=k) x_j/b_j` |
| 444 | `051489e6` | `Rule` | `Discrete Green Identity (Lagrange Identity for Second Differences)` | `sum_(k=a..b-1) (u(k) D2v(k) - v(k) D2u(k)) = W(b-1) - W(a-1) with D2w(k) = w(k+1) - 2w(k) + w(k-1) and W(k) = u(k) v(k+1) - v(k) u(k+1) (discrete Wronskian boundary term)` |
| 445 | `1af55ebd` | `Rule` | `Abel Summation Formula (Integral Form)` | `for arithmetical a_n with A(t) = sum_(n<=t) a_n and f continuously differentiable: sum_(n<=x) a_n f(n) = A(x) f(x) - integral(1..x) A(t) f'(t) dt; with a_n = 1, f(t) = t**2 and integer x: sum_(n<=x) n**2 = x**3 - sum_(j=1..x-1) j*((j+1)**2 - j**2)` |
| 446 | `32e289aa` | `Rule` | `Abel Summation for Harmonic Sums` | `sum_(n<=x) f(n) = floor(x) f(x) - integral(1..x) floor(t) f'(t) dt; with f(t) = 1/t and integer x: H_x = 1 + sum_(j=1..x-1) j*(1/j - 1/(j+1)), and replacing floor(t) by t - {t} yields H_x = log x + gamma + O(1/x)` |
| 447 | `41655847` | `Rule` | `Summation by Parts Evaluation of sum k*2**k` | `with u(k) = k, Delta v(k) = 2**k (v = 2**k): sum_(k=0..n-1) k*2**k = n*2**n - sum_(k=0..n-1) 2**(k+1) = (n-2)*2**n + 2` |
| 448 | `c1afca1d` | `Rule` | `Summation by Parts Evaluation of sum H_k` | `with u(k) = H_k, Delta v = 1 (v = k): sum_(k=1..n) H_k = (n+1) H_n - n (equivalently (n+1)*H_(n+1) - (n+1) after reindexing)` |
| 449 | `ff60a17e` | `Rule` | `Summation by Parts Evaluation of sum k*H_k` | `with Delta v = k (v = k(k-1)/2): sum_(k=1..n) k*H_k = (n(n+1)/2) H_(n+1) - n(n+1)/4` |
| 450 | `ee7a40d8` | `Rule` | `Summation by Parts for Binomials (Weighted Row Sums)` | `sum_(k=0..n) k*C(n,k) x**k = n*x*(1+x)**(n-1); sum_(k=0..n) (k+1) C(n,k) = (n+2) 2**(n-1) for n >= 1` |
| 451 | `dfec0738` | `Rule` | `Abel Summation for Zeta Partial Sums` | `sum_(n<=N) n**(-s) = A(N) N**(-s) + s*integral(1..N) A(t) t**(-s-1) dt with A(t) = floor(t); at s = 2 and integer N the integral evaluates exactly: sum_(n<=N) 1/n**2 = 1/N + sum_(j=1..N-1) j*(1/j**2 - 1/(j+1)**2)` |


#### P01.C17 Euler-Maclaurin, Boole and Abel-Plana Summation, Ramanujan and Zeta-Regularised Sums  (leaves 452..475, 24 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 452 | `da984e99` | `Rule` | `Euler-Maclaurin Formula (Symmetric Form)` | `sum_(k=a..b) f(k) = integral(a..b) f(x) dx + (f(a)+f(b))/2 + sum_(j=1..p) B_(2j)/(2j)! (f**(2j-1)(b) - f**(2j-1)(a)) + R_p for integers a <= b, f in C**(2p)[a,b]; exact with R_p = 0 for polynomials of degree <= 2p` |
| 453 | `48b9675c` | `Rule` | `Euler-Maclaurin Formula (One-Sided Form)` | `sum_(k=a..b-1) f(k) = integral(a..b) f(x) dx + sum_(j=1..p) B_j/j! (f**(j-1)(b) - f**(j-1)(a)) + R_p with B_1 = -1/2; the same formula with B_1 = +1/2 sums k = a+1..b` |
| 454 | `a0bdcba6` | `Rule` | `Euler-Maclaurin Remainder` | `R_p = -integral(a..b) P_(2p)(x) f**(2p)(x)/(2p)! dx with P_m(x) = B_m(x - floor(x)) the periodic Bernoulli function (symmetric form with endpoint halves); equivalent integral of P_(2p+1)(x) f**(2p+1)(x)/(2p+1)! (textbook statement)` |
| 455 | `7731896e` | `Rule` | `Euler-Maclaurin Remainder Bound` | `\|R_p\| <= (2*zeta(2p)/(2*pi)**(2p)) integral(a..b) \|f**(2p)(x)\| dx; if f**(2p) and f**(2p+2) do not change sign on [a,b] the remainder has the sign of and is smaller than the first omitted term` |
| 456 | `8d240cd4` | `Rule` | `Euler-Maclaurin Asymptotic Divergence` | `for analytic f the series in p diverges in general since B_(2j) ~ 4*sqrt(pi*j)(j/(pi*e))**(2j); the best truncation is at the smallest term, p ~ pi*N for step N, with error about e**(-2*pi*N)` |
| 457 | `27e249c1` | `Rule` | `Euler-Maclaurin for log n! (Stirling Series)` | `log n! = n*log n - n + (1/2) log(2*pi*n) + sum_(j=1..p) B_(2j)/(2j(2j-1) n**(2j-1)) + O(n**(-2p-1)) ; n = 20, p = 3 error below 1e-9` |
| 458 | `c823c7d3` | `Rule` | `Euler-Maclaurin for the Harmonic Number` | `H_n = log n + gamma + 1/(2n) - sum_(j=1..p) B_(2j)/(2j n**(2j)) + R with 0 < R < next term; the Euler-Mascheroni constant gamma = 0.57721566490153286...` |
| 459 | `9ae091e2` | `Rule` | `Euler-Maclaurin for the Hurwitz Zeta Tail` | `zeta(s) = sum_(k=1..N-1) k**(-s) + N**(1-s)/(s-1) + N**(-s)/2 + sum_(j=1..p) B_(2j)/(2j)! s(s+1)...(s+2j-2) N**(-s-2j+1) + R; for s = 2, N = 10, p = 3 the error is below 1e-9` |
| 460 | `31e9cbaa` | `Rule` | `Euler-Maclaurin Trapezoid Error Expansion` | `T_h - integral(a..b) f = sum_(j=1..p) B_(2j) h**(2j)/(2j)! (f**(2j-1)(b) - f**(2j-1)(a)) + O(h**(2p+2)) for the composite trapezoid rule T_h with N = (b-a)/h panels; periodic analytic f gives geometric convergence (all boundary terms cancel), the basis of Romberg extrapolation` |
| 461 | `83c32c1d` | `Rule` | `Euler-Maclaurin Midpoint Form` | `sum_(k=a..b-1) f(k+1/2) = integral(a..b) f dx + sum_(j=1..p) (B_(2j)(1/2)/(2j)!) (f**(2j-1)(b) - f**(2j-1)(a)) + R, with B_(2j)(1/2) = -(1 - 2**(1-2j)) B_(2j); exact for polynomials of degree <= 2p` |
| 462 | `097000aa` | `Rule` | `Euler-Maclaurin Step-h Form` | `h*sum_(k=0..N) f(a+k*h) = integral(a..b) f + h*(f(a)+f(b))/2 + sum_(j=1..p) B_(2j) h**(2j)/(2j)! (f**(2j-1)(b) - f**(2j-1)(a)) + R with b = a + N*h` |
| 463 | `9d445d54` | `Rule` | `Euler-Maclaurin Tail Acceleration of Slow Series` | `sum_(k=N+1..inf) f(k) = integral(N..inf) f(x) dx - f(N)/2 - sum_(j=1..p) B_(2j)/(2j)! f**(2j-1)(N) + R; for f(k) = 1/k**2, N = 10, p = 3 this gives zeta(2) - H_10^(2) with error below 1e-9` |
| 464 | `33568318` | `Rule` | `Boole Summation Formula (Euler Polynomials)` | `sum_(k=a..b-1) (-1)**k f(k) = (1/2) sum_(i=0..p-1) (E_i(0)/i!) ((-1)**a f**(i)(a) - (-1)**b f**(i)(b)) + R_p; exact (R_p = 0) when f is a polynomial of degree < p; E_i(0): 1, -1/2, 0, 1/4, 0, -1/2, 0, 17/8, ...` |
| 465 | `c585e129` | `Rule` | `Euler Polynomial Values at Zero` | `E_n(0) = -2*(2**(n+1) - 1)*B_(n+1)/(n+1) for n >= 1 and E_0(0) = 1: 1, -1/2, 0, 1/4, 0, -1/2, 0, 17/8, 0 for n = 0..8; E_n(1/2) = E_n/2**n with the Euler numbers E_n` |
| 466 | `150a86f6` | `Rule` | `Boole Summation Remainder` | `R_p = (1/2)*integral(a..b) E_p^(per)(x) f**(p)(x)/p! dx with E_p^(per) the periodic Euler function (period 2 with E_p^(per)(x+1) = -E_p^(per)(x)); \|R_p\| is bounded by a constant (depending on p) times integral(a..b) \|f**(p)\| (Boole 1860; textbook statement)` |
| 467 | `af445cf3` | `Rule` | `Euler Transform of an Alternating Series (Finite Statement)` | `sum_(k>=0) (-1)**k a_k = sum_(n>=0) (-1)**n Delta**n a_0/2**(n+1); for a_k = 1/(k+1) the n-th term is 1/((n+1)*2**(n+1)) giving log 2; the truncation error after N terms is about 2**(-N) for analytic a_k` |
| 468 | `0a0a451b` | `Rule` | `Ramanujan Summation Constant` | `for f analytic of moderate growth the Ramanujan constant of sum_(k>=1) f(k) is C = -f(0)/2 - sum_(j>=1) B_(2j)/(2j)! f**(2j-1)(0) (the constant term of the Euler-Maclaurin remainder, dropping the integral); it assigns 1+2+3+... = -1/12, 1+1+1+... = -1/2, 1**3+2**3+... = 1/120 (not translation invariant, not a limit)` |
| 469 | `a23d724a` | `Rule` | `Ramanujan Constant of Power Sums` | `for f(x) = x**p (p >= 1): C = -B_(p+1)/(p+1) = zeta(-p); values zeta(-1) = -1/12, zeta(-3) = 1/120, zeta(-5) = -1/252, zeta(-7) = 1/240, zeta(-2n) = 0 (n >= 1)` |
| 470 | `5931262c` | `Rule` | `Zeta Values at Negative Integers` | `zeta(0) = -1/2 and zeta(-n) = -B_(n+1)/(n+1) for n >= 1 (equivalently (-1)**n B_(n+1)/(n+1) for all n >= 0 with B_1 = -1/2); zeta(-2n) = 0 (trivial zeros)` |
| 471 | `bb5df3ed` | `Rule` | `Abel Sums of Divergent Series` | `the Abel sum of sum a_k is lim_(x->1-) sum a_k x**k when it exists: sum (-1)**k = lim 1/(1+x) = 1/2 (Grandi) and sum (-1)**k*k = lim -x/(1+x)**2 = -1/4, both also Cesaro summable ((C,1) and (C,2) respectively); regular methods agree with the sum whenever the series converges` |
| 472 | `f691fce2` | `Rule` | `Zeta-Regularised Sum: for a Dirichlet-type sum sum_k lambda_k**(-s) analytically continued to s = -1: regularised sum_k lambda_k = zeta_lambda(-1); examples: 1+2+3+...` | `-1/12; sum over odd k: lambda(-1) = (1 - 2)*zeta(-1) = 1/12; alternating eta(-1) = (1-2**2)*zeta(-1) = 1/4` |
| 473 | `e4afe2f6` | `Rule` | `Dirichlet Eta at Negative Integers` | `eta(-n) = (1 - 2**(n+1))*zeta(-n) = (2**(n+1) - 1)*B_(n+1)/(n+1) for n >= 1; eta(0) = 1/2, eta(-1) = 1/4, eta(-3) = -1/8, eta(-5) = 1/4; these are the Abel sums of sum (-1)**(k-1) k**n` |
| 474 | `b409abca` | `Rule` | `Abel-Plana Formula` | `sum_(n=0..inf) f(n) = integral(0..inf) f(x) dx + f(0)/2 + i*integral(0..inf) (f(i*t) - f(-i*t))/(e**(2*pi*t) - 1) dt for f analytic in Re z >= 0 with sufficient decay; for f = e**(-x): 1/(1 - e**(-1)) = 1 + 1/2 + 2*integral sin(t)/(e**(2*pi*t) - 1) dt` |
| 475 | `97ea5700` | `Rule` | `Abel-Plana Half-Integer Form` | `sum_(n=0..inf) f(n+1/2) = integral(0..inf) f(x) dx - i*integral(0..inf) (f(i*t) - f(-i*t))/(e**(2*pi*t) + 1) dt (same hypotheses); for f = e**(-x): 1/(2*sinh(1/2)) = 1 - 2*integral(0..inf) sin(t)/(e**(2*pi*t) + 1) dt` |


#### P01.C18 Sums of Named Sequences: Fibonacci, Lucas, Pell, Catalan, Motzkin, Bell, Stirling, Eulerian and Partition Numbers  (leaves 476..532, 57 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 476 | `8c5725af` | `Rule` | `Sum of Fibonacci Numbers` | `sum_(k=1..n) F_k = F_(n+2) - 1` |
| 477 | `58bddf91` | `Rule` | `Sum of Odd-Index Fibonacci Numbers` | `sum_(k=1..n) F_(2k-1) = F_(2n)` |
| 478 | `cc7495fe` | `Rule` | `Sum of Even-Index Fibonacci Numbers` | `sum_(k=1..n) F_(2k) = F_(2n+1) - 1` |
| 479 | `a00b1839` | `Rule` | `Sum of Fibonacci Squares` | `sum_(k=1..n) F_k**2 = F_n*F_(n+1)` |
| 480 | `12a75b74` | `Rule` | `Sum of Products of Consecutive Fibonacci Numbers` | `sum_(k=1..n) F_k*F_(k+1) = F_(n+1)**2 - [n even] (Iverson bracket)` |
| 481 | `f4affdf6` | `Rule` | `Alternating Sum of Fibonacci Numbers` | `sum_(k=1..n) (-1)**(k+1) F_k = 1 + (-1)**(n+1) F_(n-1) (n >= 1)` |
| 482 | `212d8780` | `Rule` | `Weighted Sum of Fibonacci Numbers` | `sum_(k=1..n) k*F_k = n*F_(n+2) - F_(n+3) + 2` |
| 483 | `5edcc43e` | `Rule` | `Sum of Every Third Fibonacci Number` | `sum_(k=1..n) F_(3k) = (F_(3n+2) - 1)/2` |
| 484 | `b0a3759b` | `Rule` | `Fibonacci Convolution` | `sum_(k=0..n) F_k*F_(n-k) = (n*L_n - F_n)/5` |
| 485 | `40ba7ed1` | `Rule` | `Cassini Identity` | `F_(n+1)*F_(n-1) - F_n**2 = (-1)**n (n >= 1)` |
| 486 | `e9132e21` | `Rule` | `d'Ocagne Identity` | `F_m*F_(n+1) - F_(m+1)*F_n = (-1)**n * F_(m-n) for integers m >= n >= 0` |
| 487 | `915192cf` | `Rule` | `Fibonacci Addition Formula` | `F_(m+n) = F_m*F_(n+1) + F_(m-1)*F_n (m >= 1, n >= 0)` |
| 488 | `7a87e385` | `Rule` | `Fibonacci gcd Identity` | `gcd(F_m, F_n) = F_(gcd(m,n)); so F_m divides F_n iff m divides n (m >= 3)` |
| 489 | `f054b61c` | `Rule` | `Binomial Sum of Fibonacci Numbers` | `sum_(k=0..n) C(n,k)*F_k = F_(2n); sum_(k=0..n) C(n,k)*(-1)**k*F_k = -F_n` |
| 490 | `21900635` | `Rule` | `Alternating Binomial Sum of Fibonacci Numbers` | `sum_(k=0..n) (-1)**k C(n,k) F_k = -F_n` |
| 491 | `802772a1` | `Rule` | `Binomial Sum for F_(3n)` | `sum_(k=0..n) C(n,k)*2**k*F_k = F_(3n)` |
| 492 | `7ce590e8` | `Rule` | `Fibonacci Cube Formula` | `5*F_n**3 = F_(3n) - 3*(-1)**n*F_n` |
| 493 | `05deb851` | `Rule` | `Fibonacci Doubling Formula` | `F_(2n) = F_n*L_n = F_n*(2*F_(n+1) - F_n); F_(2n+1) = F_(n+1)**2 + F_n**2` |
| 494 | `552e3a23` | `Rule` | `Sum of Lucas Numbers` | `sum_(k=0..n) L_k = L_(n+2) - 1` |
| 495 | `837740ad` | `Rule` | `Sum of Lucas Squares` | `sum_(k=0..n) L_k**2 = L_n*L_(n+1) + 2` |
| 496 | `b54b00e2` | `Rule` | `Lucas Fibonacci Relations` | `L_n = F_(n-1) + F_(n+1); L_n**2 - 5*F_n**2 = 4*(-1)**n; L_(2n) = L_n**2 - 2*(-1)**n; F_(2n) = F_n*L_n` |
| 497 | `27a5e335` | `Rule` | `Lucas Binomial Sum` | `sum_(k=0..n) C(n,k)*L_k = L_(2n)` |
| 498 | `50d8f87c` | `Rule` | `Sum of Pell Numbers` | `sum_(k=1..n) P_k = (P_n + P_(n+1) - 1)/2 with P_0 = 0, P_1 = 1, P_(n+1) = 2*P_n + P_(n-1)` |
| 499 | `2ec0a788` | `Rule` | `Pell Cassini Identity` | `P_(n+1)*P_(n-1) - P_n**2 = (-1)**n` |
| 500 | `9389c607` | `Rule` | `Catalan Recurrence` | `Cat_(n+1) = 2*(2n+1)/(n+2) * Cat_n; Cat_n = C(2n,n)/(n+1) = C(2n,n) - C(2n,n+1) = 1, 1, 2, 5, 14, 42, 132, 429, 1430` |
| 501 | `b891077e` | `Rule` | `Catalan Binomial Difference and Values` | `Cat_n = C(2n,n) - C(2n,n+1) (ballot argument); Cat_n for n = 0..10: 1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862, 16796` |
| 502 | `d95e3280` | `Rule` | `Catalan as Sum of Squares of Binomials` | `Cat_n = (1/(n+1)) sum_(k=0..n) C(n,k)**2 = sum_(k=1..n) N(n,k) with Narayana N(n,k) = C(n,k) C(n,k-1)/n` |
| 503 | `b5bfce56` | `Rule` | `Catalan Binomial Transform Values` | `sum_(k=0..n) C(n,k)*Cat_k = 1, 2, 5, 15, 51, 188, 731 (n = 0..6; the number of Schroeder paths without level steps at height 0... A007317)` |
| 504 | `02828ce3` | `Rule` | `Motzkin Number Binomial-Catalan Sum` | `M_n = sum_(k=0..floor(n/2)) C(n,2k)*Cat_k = 1, 1, 2, 4, 9, 21, 51, 127, 323; recurrence (n+2) M_n = (2n+1) M_(n-1) + 3(n-1) M_(n-2)` |
| 505 | `d5c132a5` | `Rule` | `Motzkin Values` | `M_n = 1, 1, 2, 4, 9, 21, 51, 127, 323, 835 (n = 0..9)` |
| 506 | `8c27d2c7` | `Rule` | `Large Schroeder Numbers` | `S_n = sum_(k=0..n) C(n,k) C(n+k,k)/(k+1) = 1, 2, 6, 22, 90, 394, 1806; recurrence (n+1) S_n = 3(2n-1) S_(n-1) - (n-2) S_(n-2)` |
| 507 | `85501c32` | `Rule` | `Little Schroeder Numbers` | `s_n = S_n/2 for n >= 1: 1, 3, 11, 45, 197, 903 (n = 1..6)` |
| 508 | `fe74a88b` | `Rule` | `Bell Number Recurrence` | `B_(n+1) = sum_(k=0..n) C(n,k)*B_k; B_n = sum_(k=0..n) S2(n,k) = 1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147` |
| 509 | `6989795f` | `Rule` | `Bell Number Values` | `B_n for n = 0..12: 1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147, 115975, 678570, 4213597` |
| 510 | `1b00b5b0` | `Rule` | `Dobinski Formula` | `B_n = (1/e) sum_(k>=0) k**n/k! (n >= 0); finite truncation at K = 40 reproduces B_n to rounding for n <= 10` |
| 511 | `db84f042` | `Rule` | `Touchard Congruence` | `for a prime p: B_(p+n) = B_n + B_(n+1) (mod p); in particular B_p = 2 (mod p)` |
| 512 | `896b704a` | `Rule` | `Stirling Second Kind Explicit Sum` | `S2(n,k) = (1/k!) sum_(j=0..k) (-1)**(k-j) C(k,j) j**n` |
| 513 | `48a77c70` | `Rule` | `Stirling Second Kind Binomial Recurrence` | `S2(n+1,k+1) = sum_(j=0..n) C(n,j)*S2(j,k)` |
| 514 | `dec68a14` | `Rule` | `Stirling First Kind Sum Recurrence` | `c(n+1,k+1) = sum_(j=k..n) (n!/j!) c(j,k) with c(n,k) the unsigned Stirling numbers of the first kind` |
| 515 | `04de02a5` | `Rule` | `Stirling Number Rows Sums` | `sum_k c(n,k) = n! (unsigned first kind); sum_k (-1)**(n-k) c(n,k) = 0 for n >= 2 (signed row sum s(n,k) = (-1)**(n-k) c(n,k)); sum_k S2(n,k) = B_n` |
| 516 | `7e5269bf` | `Rule` | `Stirling Numbers as Polynomial Bases` | `x**(n rising) = sum_k c(n,k) x**k; x**(n falling) = sum_k (-1)**(n-k) c(n,k) x**k; x**n = sum_k S2(n,k) x**(k falling)` |
| 517 | `8ff15543` | `Rule` | `Stirling Inversion Orthogonality` | `sum_k S2(n,k)*s(k,m) = delta_(n,m) and sum_k s(n,k)*S2(k,m) = delta_(n,m) with s(n,k) = (-1)**(n-k) c(n,k) the signed first kind; the two triangular matrices are inverse` |
| 518 | `77edbcf7` | `Rule` | `Stirling Numbers Closed Forms in Small Cases` | `S2(n,2) = 2**(n-1) - 1; S2(n,n-1) = C(n,2); c(n,1) = (n-1)!; c(n,2) = (n-1)! H_(n-1); c(n,n-1) = C(n,2)` |
| 519 | `6edd65e3` | `Rule` | `Stirling Ordinary Generating Function` | `sum_(n>=k) S2(n,k) x**n = x**k/((1-x)(1-2x)...(1-kx)) (coefficient identity: S2(n,k) = h_(n-k)(1,2,...,k), the complete homogeneous symmetric polynomial); sum_(n>=0) c(n,k) x**n/n! = (-log(1-x))**k/k!` |
| 520 | `3db27cc9` | `Rule` | `Eulerian Number Recurrence and Row Sum` | `A(n,k) = (k+1) A(n-1,k) + (n-k) A(n-1,k-1); sum_(k=0..n-1) A(n,k) = n!; A(n,k) = A(n,n-1-k); rows: 1 / 1 1 / 1 4 1 / 1 11 11 1 / 1 26 66 26 1` |
| 521 | `d44fb7d8` | `Rule` | `Eulerian Number Explicit Sum and Descents` | `A(n,k) = sum_(j=0..k+1) (-1)**j C(n+1,j) (k+1-j)**n = number of permutations of [n] with k descents` |
| 522 | `7c44de34` | `Rule` | `Lah Numbers` | `L(n,k) = C(n-1,k-1) n!/k!; x**(n rising) = sum_k L(n,k) x**(k falling); sum_k L(n,k) = 1, 3, 13, 73, 501 (n = 1..5; A000262)` |
| 523 | `846d8209` | `Rule` | `Derangement Number Recurrences` | `D_n = n!*sum_(k=0..n) (-1)**k/k! = n*D_(n-1) + (-1)**n = (n-1)(D_(n-1) + D_(n-2)); D_n = round(n!/e)` |
| 524 | `a97964a3` | `Rule` | `Derangement Binomial Inversion` | `sum_(k=0..n) C(n,k)*D_k = n!; D_n = sum_(k=0..n) (-1)**(n-k) C(n,k) k!; values D_n = 1, 0, 1, 2, 9, 44, 265, 1854` |
| 525 | `2f82e302` | `Rule` | `Involution Numbers` | `I_n = sum_(k=0..floor(n/2)) n!/(2**k k! (n-2k)!) = 1, 1, 2, 4, 10, 26, 76, 232; I_n = I_(n-1) + (n-1) I_(n-2)` |
| 526 | `b2d5d670` | `Rule` | `Necklace Counting (Burnside Sum)` | `the number of k-colour necklaces of length n is N(n,k) = (1/n) sum_(d \| n) phi(d) k**(n/d); for k = 2, n = 1..8: 2, 3, 4, 6, 8, 14, 20, 36` |
| 527 | `c1ce5d7f` | `Rule` | `Partition Numbers Table` | `p(n) = 1, 1, 2, 3, 5, 7, 11, 15, 22, 30, 42, 56, 77, 101, 135, 176, 231, 297, 385, 490, 627 (n = 0..20); p(50) = 204226, p(100) = 190569292` |
| 528 | `a98b95e0` | `Rule` | `Euler Pentagonal Number Recurrence` | `p(n) = sum_(k>=1) (-1)**(k+1) (p(n - k(3k-1)/2) + p(n - k(3k+1)/2)) (p(m) = 0 for m < 0)` |
| 529 | `f37e5801` | `Rule` | `Euler Partition Identity (Distinct Equals Odd Parts)` | `the number of partitions of n into distinct parts equals the number into odd parts: q(n) = 1, 1, 1, 2, 2, 3, 4, 5, 6, 8, 10 (n = 0..10)` |
| 530 | `325bfd76` | `Rule` | `Ramanujan Partition Congruences` | `p(5n+4) = 0 (mod 5), p(7n+5) = 0 (mod 7), p(11n+6) = 0 (mod 11) for all n >= 0; no other prime-power congruences of this simple form (Ono, Ahlgren)` |
| 531 | `86ab059a` | `Rule` | `Hardy-Ramanujan Asymptotics: p(n) ~ exp(pi*sqrt(2n/3))/(4*n*sqrt(3)) as n` | `inf, with relative error O(1/sqrt(n)); at n = 100 the ratio of the estimate to p(100) is about 1.047` |
| 532 | `72478dfb` | `Rule` | `Partitions by Number of Parts` | `p(n,k) (exactly k parts) satisfies p(n,k) = p(n-1,k-1) + p(n-k,k) and sum_(k=1..n) p(n,k) = p(n); p(n,k) = p_(<=k)(n) - p_(<=k-1)(n)` |


#### P01.C19 Hypergeometric-Term Sums, Orthogonal-Polynomial Sums and Bernstein Moments  (leaves 533..544, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 533 | `88368345` | `Rule` | `Terminating Hypergeometric Series` | `pFq(-n, a_2..a_p; b_1..b_q; z) = sum_(k=0..n) (-n)_k (a_2)_k...(a_p)_k/((b_1)_k...(b_q)_k) z**k/k! is a polynomial of degree n in z (b_j not in {0,-1,...,-(n-1)}); consecutive-term ratio t(k+1)/t(k) = (k-n)(k+a_2)...(k+a_p) z/((k+b_1)...(k+b_q)(k+1)) is rational, so every such sum is a hypergeometric-term sum` |
| 534 | `aea6cc19` | `Rule` | `Gauss Second Theorem (Terminating Case n = 2m)` | `2F1(-2m, b; (1+b-2m)/2; 1/2) = (1/2 - m)_m/((b+1)/2 - m)_m for integer m >= 0 (the n = 2m case of 2F1(a,b;(a+b+1)/2;1/2) = Gamma(1/2) Gamma((a+b+1)/2)/(Gamma((a+1)/2) Gamma((b+1)/2)))` |
| 535 | `e7e2a23b` | `Rule` | `Kummer Theorem (Terminating Case n = 2m)` | `2F1(-2m, b; 1-2m-b; -1) = (-1)**m (2m)!/(m! (1-2m-b)_m) for integer m >= 0 (the n = 2m case of Kummer 2F1(a,b;1+a-b;-1) = Gamma(1+a-b) Gamma(1+a/2)/(Gamma(1+a) Gamma(1+a/2-b)))` |
| 536 | `f577714a` | `Rule` | `Kummer Theorem (Odd Terminating Case)` | `2F1(-n, b; 1-n-b; -1) = 0 for odd n (the reflection symmetry of the series about its middle term cancels it)` |
| 537 | `a96e8ffe` | `Rule` | `Legendre Polynomial Binomial Sums` | `P_n(1 + 2x) = sum_(k=0..n) C(n,k) C(n+k,k) x**k; P_n((1+x)/(1-x)) (1-x)**n = sum_(k=0..n) C(n,k)**2 x**k; P_n(1) = 1 and P_n(-1) = (-1)**n give sum_k (-1)**k C(n,k) C(n+k,k) = (-1)**n and sum_k C(n,k)**2 = C(2n,n)` |
| 538 | `70fb06c4` | `Rule` | `Chebyshev Second-Kind Explicit Sum` | `U_n(x) = sum_(k=0..floor(n/2)) (-1)**k C(n-k,k) (2x)**(n-2k) with U_n(cos t) = sin((n+1)t)/sin t; U_n(1/2) = 1, 1, 0, -1, -1, 0 periodic of period 6` |
| 539 | `fe958166` | `Rule` | `Chebyshev First-Kind Explicit Sum` | `T_n(x) = (n/2) sum_(k=0..floor(n/2)) (-1)**k (n-k-1)!/(k!(n-2k)!) (2x)**(n-2k) (n >= 1), T_n(cos t) = cos(n t)` |
| 540 | `4cec1a6a` | `Rule` | `Hermite Polynomial Explicit Sum` | `He_n(x) = sum_(k=0..floor(n/2)) (-1)**k n!/(k! (n-2k)! 2**k) x**(n-2k) (probabilists); recurrence He_(n+1) = x He_n - n He_(n-1); He_n(0) = (-1)**(n/2) (n-1)!! for even n` |
| 541 | `b4606829` | `Rule` | `Laguerre Polynomial Explicit Sum` | `L_n(x) = sum_(k=0..n) (-1)**k C(n,k) x**k/k! with (n+1) L_(n+1) = (2n+1-x) L_n - n L_(n-1); L_n(0) = 1` |
| 542 | `7630228b` | `Rule` | `Bernstein Basis Partition of Unity and Moments` | `with b_(n,k)(x) = C(n,k) x**k (1-x)**(n-k): sum_k b_(n,k) = 1; sum_k k*b_(n,k) = n*x; sum_k k**2*b_(n,k) = n*x*(1-x) + n**2*x**2; sum_k (k - n*x)**2 b_(n,k) = n*x*(1-x) (binomial variance)` |
| 543 | `93111ba9` | `Rule` | `Bernstein Operator Reproduces Linear Functions: B_n f(x) = sum_(k=0..n) f(k/n) b_(n,k)(x) satisfies B_n 1 = 1, B_n t = x, B_n t**2 = x**2 + x(1-x)/n; hence B_n f` | `f uniformly on [0,1] for continuous f (Weierstrass theorem, constructive)` |
| 544 | `d97a1c44` | `Rule` | `Hypergeometric Distribution Normalisation` | `sum_k C(K,k) C(N-K,n-k) = C(N,n) (Vandermonde); mean n*K/N: sum_k k*C(K,k) C(N-K,n-k) = K*C(N-1,n-1)` |


#### P01.C20 Multiple Sums: Exchange of Summation, Triangular Sums and Convolutions  (leaves 545..559, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 545 | `306f56af` | `Rule` | `Exchange of Finite Summation Order` | `sum_(j=1..n) sum_(k=1..j) a_(j,k) = sum_(k=1..n) sum_(j=k..n) a_(j,k) (triangular region 1 <= k <= j <= n); sum_(j=a..b) sum_(k=c..d) = sum_(k=c..d) sum_(j=a..b) for finite rectangles (no convergence condition)` |
| 546 | `d692688a` | `Rule` | `Fubini Theorem for Series` | `if sum_(j,k) \|a_(j,k)\| < inf then every iterated and unordered sum of a_(j,k) exists and they all agree; for nonnegative terms (Tonelli) iterated sums always agree, as elements of [0, inf]` |
| 547 | `50e9b956` | `Rule` | `Counterexample to Exchange of Conditionally Convergent Double Series` | `a_(j,j) = 1 and a_(j,j+1) = -1 (j >= 1), all other entries 0: every row sums to 0 so sum_j sum_k a_(j,k) = 0, but column 1 sums to 1 and every other column to 0 so sum_k sum_j a_(j,k) = 1; the double series is not absolutely convergent` |
| 548 | `7d75cfb4` | `Rule` | `Sum over Pairs i < j` | `sum_(1<=i<j<=n) a_i a_j = ((sum a_i)**2 - sum a_i**2)/2 (e_2 of the numbers a_i); sum_(1<=i<j<=n) (j - i) = n(n-1)(n+1)/6; sum_(1<=i<j<=n) i*j = n(n+1)(n-1)(3n+2)/24` |
| 549 | `562c41b8` | `Rule` | `Sum of Absolute Differences` | `sum_(i=1..n) sum_(j=1..n) \|i - j\| = n(n-1)(n+1)/3 = n(n**2-1)/3` |
| 550 | `f3673a4c` | `Rule` | `Sum of Minimum and Maximum over a Square` | `sum_(i,j=1..n) min(i,j) = n(n+1)(2n+1)/6; sum_(i,j=1..n) max(i,j) = n(n+1)(4n-1)/6; sum_(i,j,k=1..n) min(i,j,k) = n**2 (n+1)**2/4` |
| 551 | `04143675` | `Rule` | `Double Sum with Harmonic Value` | `sum_(k=1..n) sum_(j=1..k) 1/j = (n+1) H_n - n; sum_(1<=i<j<=n) 1/(i*j) = (H_n**2 - H_n^(2))/2` |
| 552 | `b9466ad1` | `Rule` | `Double Binomial Sum (Lattice Paths)` | `sum_(j=0..m) sum_(k=0..n) C(j+k,j) = C(m+n+2,m+1) - 1 (number of lattice paths to all points of an (m+1) x (n+1) grid)` |
| 553 | `cec4a603` | `Rule` | `Compositions Counting` | `the number of solutions of x_1 + ... + x_m = n in nonnegative integers is C(n+m-1,m-1); in positive integers C(n-1,m-1); sum_(x_1+...+x_m=n, x_i>=1) x_1 x_2 ... x_m = C(n+m-1,2m-1)` |
| 554 | `d671e9ce` | `Rule` | `Convolution of Powers (Beta Sum)` | `sum_(i+j+k=n, i,j,k>=0) i*j*k = C(n+2,5) and sum_(i+j=n) i*j = C(n+1,3), from the generating function (x/(1-x)**2)**m = sum_n C(n+m-1,2m-1) x**n` |
| 555 | `3ffe1ac3` | `Rule` | `Cauchy Product of Finite Sequences` | `(sum_(i=0..m) a_i x**i)(sum_(j=0..n) b_j x**j) = sum_(k=0..m+n) c_k x**k with c_k = sum_(i+j=k) a_i b_j; at x = 1: (sum a)(sum b) = sum c; the convolution of binomial rows gives Vandermonde` |
| 556 | `a2578df4` | `Rule` | `Dirichlet Product Partial Sum` | `sum_(n<=x) (f*g)(n) = sum_(a*b<=x) f(a) g(b) = sum_(a<=x) f(a) G(floor(x/a)) with G(y) = sum_(b<=y) g(b); (f*g)(n) = sum_(d \| n) f(d) g(n/d)` |
| 557 | `3b653948` | `Rule` | `Sum over Divisors of Sum over Multiples (Swap)` | `sum_(n<=x) sum_(d \| n) f(d) = sum_(d<=x) f(d) floor(x/d); sum_(n<=x) sum_(d \| n) f(n/d) g(d) likewise swaps to sum over pairs (a,b) with ab <= x` |
| 558 | `e24bd3e9` | `Rule` | `Lattice Sum over a Simplex` | `sum over i_1+...+i_m <= n (i_j >= 0) of 1 equals C(n+m,m); the same region summed against i_1 gives C(n+m,m+1)` |
| 559 | `c3ce2cd3` | `Rule` | `Multinomial Coefficient Sum over Compositions` | `sum_(k_1+...+k_m = n) multinomial(n; k_1..k_m) = m**n; sum of k_1*multinomial = n*m**(n-1); sum of multinomial squared for m = 2 is C(2n,n)` |


#### P01.C21 Newton-Girard Identities, Symmetric-Function Sums and Lagrange-Type Sums  (leaves 560..569, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 560 | `ab865599` | `Rule` | `Newton-Girard Identities (Elementary)` | `k*e_k = sum_(i=1..k) (-1)**(i-1) e_(k-i) p_i with p_i = sum x_j**i power sums and e_k elementary symmetric polynomials (e_0 = 1, e_k = 0 for k > n)` |
| 561 | `b307e693` | `Rule` | `Newton-Girard Identities (Complete Homogeneous)` | `k*h_k = sum_(i=1..k) p_i h_(k-i) with h_k the complete homogeneous symmetric polynomials; sum_i (-1)**i e_i h_(k-i) = 0 for k >= 1` |
| 562 | `7f2c9d6c` | `Rule` | `Power Sums in Terms of Elementary Symmetric Polynomials (Waring)` | `p_1 = e_1; p_2 = e_1**2 - 2 e_2; p_3 = e_1**3 - 3 e_1 e_2 + 3 e_3; p_4 = e_1**4 - 4 e_1**2 e_2 + 2 e_2**2 + 4 e_1 e_3 - 4 e_4` |
| 563 | `83f22dfb` | `Rule` | `Power Sum Recurrence for Roots of a Polynomial` | `if x_1..x_n are the roots of x**n - e_1 x**(n-1) + e_2 x**(n-2) - ... + (-1)**n e_n then p_k = e_1 p_(k-1) - e_2 p_(k-2) + ... + (-1)**(n-1) e_n p_(k-n) for k > n (Newton); for k <= n the Newton-Girard identities apply` |
| 564 | `7e40a668` | `Rule` | `Generating Functions for Symmetric Sums` | `prod_j (1 + x_j t) = sum_k e_k t**k = exp(sum_(k>=1) (-1)**(k-1) p_k t**k/k); prod_j 1/(1 - x_j t) = sum_k h_k t**k = exp(sum_(k>=1) p_k t**k/k); E(-t) H(t) = 1` |
| 565 | `41624ff6` | `Rule` | `Lagrange Interpolation Weight Sums` | `for distinct nodes x_1..x_n with L_i(x) = prod_(l != i) (x - x_l)/(x_i - x_l): sum_i L_i(x) = 1 and sum_i x_i**j L_i(x) = x**j for 0 <= j <= n-1 (interpolation exact on polynomials of degree < n)` |
| 566 | `962157ed` | `Rule` | `Divided Difference Power Sum Identity` | `sum_i x_i**j / prod_(l != i) (x_i - x_l) = 0 for 0 <= j <= n-2, = 1 for j = n-1, and = h_(j-n+1)(x_1..x_n) for j >= n (complete homogeneous symmetric polynomial)` |
| 567 | `12ece178` | `Rule` | `Partial Fraction Residue Sum` | `1/prod_i (x - x_i) = sum_i 1/((x - x_i) prod_(l != i) (x_i - x_l)) for distinct x_i; hence sum_i 1/prod_(l != i) (x_i - x_l) = 0 for n >= 2` |
| 568 | `2978ac79` | `Rule` | `Divided Difference as a Sum` | `f[x_0,...,x_n] = sum_(i=0..n) f(x_i)/prod_(l != i) (x_i - x_l); equals f**(n)(xi)/n! for some xi in the node hull, and = 1 for f(x) = x**n and 0 for degree < n (see the finite-difference catalog)` |
| 569 | `13290436` | `Rule` | `Power Sums of Roots of Unity` | `for w a primitive n-th root of unity: p_k(1, w, ..., w**(n-1)) = n if n divides k and 0 otherwise; consequently e_k = 0 for 0 < k < n and e_n = (-1)**(n-1)` |


#### P01.C22 Discrete Quadrature Rules as Weighted Sums  (leaves 570..575, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 570 | `b3e9776d` | `Rule` | `Newton-Cotes Weights (Closed, n = 1..4)` | `on [0,1] with nodes i/n: n=1 trapezoid (1/2, 1/2); n=2 Simpson (1/6, 4/6, 1/6); n=3 three-eighths (1/8, 3/8, 3/8, 1/8); n=4 Boole (7, 32, 12, 32, 7)/90; weights sum to 1 and sum_i w_i (i/n)**j = 1/(j+1) for j = 0..n` |
| 571 | `2c4d59a0` | `Rule` | `Newton-Cotes Degree of Exactness` | `the closed rule with n+1 nodes is exact for polynomials of degree <= n and, for even n (Simpson, Boole), also for degree n+1 by symmetry; Simpson integrates cubics exactly, Boole degree 5; the weights turn negative from n = 8 (closed rules become unstable)` |
| 572 | `fea3e3f9` | `Rule` | `Composite Trapezoid and Simpson Weights` | `trapezoid T_h: weights h*(1/2, 1, 1, ..., 1, 1/2); Simpson S_h with an even number of panels: weights h*(1/3, 4/3, 2/3, 4/3, ..., 4/3, 1/3); S = (4*T_(h/2) - T_h)/3 (first Romberg step); both sum to b-a` |
| 573 | `038a5fa0` | `Rule` | `Gauss-Legendre Nodes and Weights` | `n = 2: nodes +-1/sqrt(3), weights 1, 1 (exact to degree 3); n = 3: nodes 0, +-sqrt(3/5), weights 8/9, 5/9, 5/9 (degree 5); n points are exact to degree 2n-1 on [-1,1] and the weights are positive and sum to 2` |
| 574 | `8022a532` | `Rule` | `Trapezoid Rule on Periodic Functions` | `for a 2*pi-periodic analytic f the N-point trapezoid sum (2*pi/N) sum_(j<N) f(2*pi*j/N) equals the integral up to the aliasing terms 2*pi*sum_(m>=1) (c_(mN) + c_(-mN)) of the Fourier coefficients, hence converges geometrically; example integral(0..2pi) e**(cos x) dx = 2*pi*I_0(1) = 7.95492652..., N = 16 error below 1e-12` |
| 575 | `0148c811` | `Rule` | `Midpoint Rule and Rectangle Sums` | `the composite midpoint rule M_h = h*sum f(a+(k+1/2)h) has error (b-a) h**2 D**2 f(xi)/24 and the rectangle (left/right) rules have error (b-a) h D f(xi)/2; midpoint is exact for degree <= 1; M_h and T_h satisfy T_(h/2) = (T_h + M_h)/2` |


#### P01.C23 Table of Antidifferences (Indefinite Sums, up to an additive constant or periodic function)  (leaves 576..626, 51 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Polynomials and factorial powers** | |
| 576 | `32abf473` | `Row` | `Delta**(-1) 1` | `k + C` |
| 577 | `8cac8221` | `Row` | `Delta**(-1) k` | `k(k-1)/2 + C` |
| 578 | `83c1c969` | `Row` | `Delta**(-1) k**2` | `(k-1)k(2k-1)/6 + C` |
| 579 | `82c1c7d6` | `Row` | `Delta**(-1) k**3` | `(k(k-1)/2)**2 + C` |
| 580 | `85c1cc8f` | `Row` | `Delta**(-1) k**4` | `k(k-1)(2k-1)(3k**2-3k-1)/30 + C` |
| 581 | `e785fb16` | `Row` | `Delta**(-1) k**p, p >= 0` | `(B_(p+1)(k) - B_(p+1)(0))/(p+1) + C = B_(p+1)(k)/(p+1) + C with Bernoulli polynomials` |
| 582 | `3d079808` | `Row` | `Delta**(-1) k**(m falling)` | `k**((m+1) falling)/(m+1) + C (m >= 0)` |
| 583 | `1672dbeb` | `Row` | `Delta**(-1) k**(m rising)` | `(k-1)**((m+1) rising)/(m+1) + C, i.e. (k-1)k...(k+m-1)/(m+1)` |
| 584 | `c049796e` | `Row` | `Delta**(-1) C(k,m)` | `C(k,m+1) + C` |
| 585 | `8b22fa0a` | `Row` | `Delta**(-1) C(k+m,m)` | `C(k+m,m+1) + C` |
| 586 | `7b3967d8` | `Row` | `Delta**(-1) 1/((k+1)(k+2)...(k+m)), m >= 2` | `-1/((m-1)*(k+1)(k+2)...(k+m-1)) + C` |
| | | | **Exponentials, polynomials times exponentials, factorials** | |
| 587 | `6cdf75d4` | `Row` | `Delta**(-1) a**k, a != 1` | `a**k/(a-1) + C` |
| 588 | `f40d19d3` | `Row` | `Delta**(-1) k*a**k, a != 1` | `a**k*(k/(a-1) - a/(a-1)**2) + C` |
| 589 | `807f2a3b` | `Row` | `Delta**(-1) k**2*a**k, a != 1` | `a**k*(k**2/(a-1) - 2*a*k/(a-1)**2 + a*(a+1)/(a-1)**3) + C` |
| 590 | `4fa75a56` | `Row` | `Delta**(-1) (-1)**k` | `-(-1)**k/2 + C` |
| 591 | `96bfef95` | `Row` | `Delta**(-1) k*(-1)**k` | `(-1)**k*(1/4 - k/2) + C` |
| 592 | `147381ee` | `Row` | `Delta**(-1) k*2**(-k)` | `-(k+1)*2**(1-k) + C` |
| 593 | `e96a9c1e` | `Row` | `Delta**(-1) (-1)**k k**m` | `(-1)**(k+1) E_m(k)/2 + C with Euler polynomials E_m (m = 3 shown)` |
| 594 | `0c20febd` | `Row` | `Delta**(-1) k*k!` | `k! + C` |
| 595 | `afd81dae` | `Row` | `Delta**(-1) (k**2+1)*k!` | `(k-1)*k! + C` |
| 596 | `9d271099` | `Row` | `Delta**(-1) k/(k+1)!` | `-1/k! + C` |
| 597 | `aeb0f36a` | `Row` | `Delta**(-1) 2**k/((2**k+1)(2**(k+1)+1))` | `-1/(2**k+1) + C` |
| 598 | `e1c2f81c` | `Row` | `Delta**(-1) C(2k,k)/4**k` | `2*k*C(2k,k)/4**k + C (Gosper)` |
| 599 | `ed2e9817` | `Row` | `Delta**(-1) (-1)**k C(n,k)` | `(-1)**(k-1) C(n-1,k-1) + C (n >= 1, k >= 1)` |
| | | | **Rational functions** | |
| 600 | `6863d5e2` | `Row` | `Delta**(-1) 1/(k(k+1))` | `-1/k + C` |
| 601 | `196819f5` | `Row` | `Delta**(-1) 1/(k(k+1)(k+2))` | `-1/(2k(k+1)) + C` |
| 602 | `5761224e` | `Row` | `Delta**(-1) 1/(k**2-1)` | `-(1/2)(1/k + 1/(k-1)) + C` |
| 603 | `aa79547a` | `Row` | `Delta**(-1) 1/(4k**2-1)` | `-1/(2(2k-1)) + C` |
| 604 | `0309e4f9` | `Row` | `Delta**(-1) (2k+1)/(k**2 (k+1)**2)` | `-1/k**2 + C` |
| 605 | `20aea569` | `Row` | `Delta**(-1) 1/(k+a), a not a nonpositive integer` | `psi(k+a) + C (digamma; for a = 0 equals H_(k-1) + C); not rational` |
| 606 | `fe4ca95d` | `Row` | `Delta**(-1) 1/k**2` | `H^(2)_(k-1) + C = zeta(2) - psi^(1)(k) + C (not rational)` |
| | | | **Harmonic numbers, special functions and sequences** | |
| 607 | `9d3fd3ba` | `Row` | `Delta**(-1) H_k` | `k*H_k - k + C` |
| 608 | `c30a4b65` | `Row` | `Delta**(-1) k*H_k` | `k(k-1)/2*H_k - k(k-1)/4 + C` |
| 609 | `042d4fec` | `Row` | `Delta**(-1) H_k/k` | `(H_(k-1)**2 + H_(k-1)^(2))/2 + C` |
| 610 | `59c08926` | `Row` | `Delta**(-1) log(1 + 1/k)` | `log k + C (so sum_(k<n) log(1+1/k) = log n)` |
| 611 | `873bb1bb` | `Row` | `Delta**(-1) log k` | `log Gamma(k) + C` |
| 612 | `fb7cac1a` | `Row` | `Delta**(-1) arctan(1/(k**2+k+1))` | `arctan(k) + C` |
| 613 | `47913df3` | `Row` | `Delta**(-1) F_k (Fibonacci)` | `F_(k+1) + C` |
| 614 | `23519576` | `Row` | `Delta**(-1) F_k**2` | `F_(k-1)*F_k + C` |
| 615 | `0a97cfef` | `Row` | `Delta**(-1) k*F_k` | `(k-1)*F_(k+1) - F_(k+2) + C` |
| 616 | `a45da1ed` | `Row` | `Delta**(-1) L_k (Lucas)` | `L_(k+1) + C` |
| | | | **Trigonometric terms (a not a multiple of 2*pi; floating-point verification)** | |
| 617 | `f50fb521` | `Row` | `Delta**(-1) sin(a*k)` | `-cos(a*(k - 1/2))/(2*sin(a/2)) + C` |
| 618 | `057e2e92` | `Row` | `Delta**(-1) cos(a*k)` | `sin(a*(k - 1/2))/(2*sin(a/2)) + C` |
| 619 | `f48b5bcc` | `Row` | `Delta**(-1) k*sin(a*k)` | `(k*sin(a*(k-1)) - (k-1)*sin(a*k))/(4*sin(a/2)**2) + C` |
| 620 | `011291e9` | `Row` | `Delta**(-1) r**k*sin(b*k)` | `Im(z**k/(z-1)) + C with z = r*e**(i*b) (z != 1)` |
| 621 | `6237877e` | `Row` | `Delta**(-1) r**k*cos(b*k)` | `Re(z**k/(z-1)) + C with z = r*e**(i*b) (z != 1)` |
| 622 | `477aba69` | `Row` | `Delta**(-1) sin(a*k)**2` | `k/2 - sin(a*(2k-1))/(4*sin(a)) + C (a not a multiple of pi)` |
| | | | **Floor and arithmetic functions** | |
| 623 | `355ac241` | `Row` | `Delta**(-1) floor(k/2)` | `floor((k-1)**2/4) + C` |
| 624 | `6c54d43a` | `Row` | `Delta**(-1) [k odd]` | `floor(k/2) + C` |
| 625 | `b628bab6` | `Row` | `Delta**(-1) floor(k/m)` | `m*q*(q-1)/2 + q*(k - m*q) + C with q = floor(k/m) (sum of floor(j/m) over 0 <= j < k)` |
| 626 | `71b29a66` | `Row` | `Delta**(-1) k mod m` | `q*m*(m-1)/2 + r*(r-1)/2 + C with q = floor(k/m), r = k mod m (sum of j mod m over 0 <= j < k)` |


#### P01.C24 Sums Over Subsets, Permutations, Compositions, Digits and Residues  (leaves 627..649, 23 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 627 | `480afc9a` | `Rule` | `Subset Size Sums` | `sum over S subset of [n] of 1 = 2**n; of \|S\| = n*2**(n-1); of \|S\|**2 = n(n+1)*2**(n-2); of (-1)**\|S\| = 0 for n >= 1` |
| 628 | `ff5e933b` | `Rule` | `Sum of Subset Sums` | `sum over S subset of [n] of (sum of elements of S) = n(n+1)*2**(n-2) (n >= 1); each element lies in 2**(n-1) subsets` |
| 629 | `49f778c7` | `Rule` | `Sum of Subset Products` | `sum over S subset of [n] of prod_(i in S) i = prod_(i=1..n) (1+i) = (n+1)!; sum over S of prod_(i in S) 1/i = n+1; sum over nonempty S of 1/prod_(i in S) i = n` |
| 630 | `a6450544` | `Rule` | `Sum of Subset Maxima and Minima` | `sum over nonempty S subset of [n] of max(S) = (n-1)*2**n + 1; sum of min(S) = 2**(n+1) - n - 2` |
| 631 | `c7b62d03` | `Rule` | `Subsets of Z_p with Zero Sum` | `for a prime p and 0 < k < p the number of k-subsets of {0,..,p-1} with sum 0 mod p is C(p,k)/p; summing over k and adding the empty set gives (2**p + 2*(p-1))/p subsets with sum 0 mod p` |
| 632 | `16dd9471` | `Rule` | `Sum of Fixed Points over Permutations` | `sum over sigma in S_n of fix(sigma) = n! (average 1 fixed point); sum of fix(sigma)*(fix(sigma)-1) = n! (second factorial moment 1)` |
| 633 | `57b6f8e8` | `Rule` | `Sum of Inversions over Permutations` | `sum over sigma in S_n of inv(sigma) = n!*n(n-1)/4 (mean inversions n(n-1)/4); sum_sigma q**inv(sigma) = [n]_q!` |
| 634 | `598af202` | `Rule` | `Sum of Cycle Counts over Permutations` | `sum over sigma in S_n of cyc(sigma) = n!*H_n; sum_sigma x**cyc(sigma) = x(x+1)...(x+n-1) = sum_k c(n,k) x**k (unsigned Stirling numbers of the first kind)` |
| 635 | `f2f6a141` | `Rule` | `Sum of Descents over Permutations` | `sum over sigma in S_n of des(sigma) = n!*(n-1)/2 and the descent distribution is the Eulerian numbers A(n,k)` |
| 636 | `200f54b0` | `Rule` | `Sum over Permutations of Records (Left-to-Right Maxima)` | `sum over sigma in S_n of (number of left-to-right maxima) = n!*H_n (same distribution as cycles, Foata fundamental bijection)` |
| 637 | `df9a6163` | `Rule` | `Compositions of n` | `the number of compositions of n (ordered partitions into positive parts) is 2**(n-1) for n >= 1; with exactly k parts C(n-1,k-1); sum of the number of parts over all compositions = (n+1)*2**(n-2) (n >= 2)` |
| 638 | `d039b189` | `Rule` | `Digit Sum Total` | `sum_(k=0..b**m - 1) s_b(k) = m*(b-1)*b**m/2 (s_b the base-b digit sum); for b = 2: m*2**(m-1)` |
| 639 | `8fe4a90d` | `Rule` | `Thue-Morse Partial Sums` | `t_k = (-1)**s_2(k) has partial sums sum_(k<n) t_k in {0, +-1, ...} with sum_(k<2n) t_k = 0 (pairs (2j, 2j+1) cancel) and sum_(k<2**m) t_k = 0 for m >= 1` |
| 640 | `95a7973b` | `Rule` | `Gray Code and Hamming Weight Sums` | `sum_(k<2**m) popcount(k XOR (k >> 1)) = m*2**(m-1) (the reflected Gray code is a bijection of [0, 2**m)); the sum over all binary strings of Hamming weight w is C(m,w)` |
| 641 | `2e4f460a` | `Rule` | `Power Sums Modulo a Prime` | `for a prime p and integer m >= 1: sum_(k=1..p-1) k**m = -1 (mod p) if (p-1) divides m and 0 (mod p) otherwise` |
| 642 | `f5eb1f6d` | `Rule` | `Legendre Symbol Sums` | `sum_(k=1..p-1) (k/p) = 0 for an odd prime p; sum_(k=1..p-1) (k(k+1)/p) = -1 (Jacobsthal-type); sum_(k=0..p-1) (k**2 + a k + b / p) = -1 when the discriminant a**2 - 4b is nonzero mod p, p - 1 otherwise` |
| 643 | `dcfc749d` | `Rule` | `Dirichlet Class Number Formula as an Exact Sum` | `for a prime p = 3 mod 4, p > 3: h(-p) = -(1/p) sum_(k=1..p-1) (k/p) k, e.g. h(-7) = h(-11) = h(-19) = 1, h(-23) = h(-31) = 3, h(-47) = 5` |
| 644 | `12a8d692` | `Rule` | `Sun-Tauraso Congruence` | `for a prime p > 3: sum_(k=0..p-1) C(2k,k) = (p/3) (mod p**2) with (p/3) the Legendre symbol (+1 if p = 1 mod 3, -1 if p = 2 mod 3)` |
| 645 | `59613af8` | `Rule` | `Fermat Little Theorem as a Sum Identity` | `sum_(k=1..p-1) 1/k = 0 (mod p) and sum_(k=1..p-1) 1/k**2 = 0 (mod p) for prime p >= 5 (as p-adic integers; Wolstenholme strengthens the first to mod p**2)` |
| 646 | `be58bf70` | `Rule` | `Coupon Collector Expectation` | `the expected number of draws to collect all n coupons is n*H_n = sum_(k=1..n) (-1)**(k+1) C(n,k) n/k (inclusion-exclusion form); n = 10 gives 29.2897...` |
| 647 | `42a85a91` | `Rule` | `Sum of an Arithmetic Progression` | `sum_(k=0..n-1) (a + k*d) = n*a + d*n(n-1)/2 = n(2a + (n-1)d)/2; sum_(k=0..n-1) (a + k*d)**2 = n*a**2 + a*d*n(n-1) + d**2*(n-1)n(2n-1)/6` |
| 648 | `6f924793` | `Rule` | `Sums of Figurate Numbers` | `sum_(k=1..n) C(k+r-1,r) = C(n+r,r+1): triangular T_k = C(k+1,2) sum to tetrahedral n(n+1)(n+2)/6; sum_(k=1..n) T_k**2 = n(n+1)(n+2)(3n**2+6n+1)/60` |
| 649 | `8fcde6a4` | `Rule` | `Sum of Reciprocals of Binomials Along a Column: sum_(k=r..n) 1/C(k,r) = (r/(r-1))*(1 - 1/C(n,r-1)) for r >= 2 (telescoping of 1/C(k,r) = (r/(r-1))*(1/C(k-1,r-1) - 1/C(k,r-1))); limit n` | `inf gives r/(r-1)` |


#### P01.C25 Further Binomial, Bernoulli-Convolution, Trigonometric, Gaussian-Binomial and Bounding Sum Statements  (leaves 650..674, 25 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 650 | `c61285b8` | `Rule` | `Central Binomial Tail Sum` | `sum_(k=0..n) C(n+k,k)/2**k = 2**n (and equivalently sum_(k=0..n) C(n+k,k) 2**(-n-k) = 1); sum_(k=0..n) C(2n+1,k) = 4**n` |
| 651 | `f9afdf2c` | `Rule` | `Alternating Vandermonde (Product of Binomial Rows)` | `sum_k (-1)**k C(n,k) C(n,m-k) = (-1)**(m/2) C(n,m/2) for even m and 0 for odd m (coefficient of x**m in (1-x**2)**n)` |
| 652 | `c0607871` | `Rule` | `n-th Difference of x**m` | `sum_(k=0..n) (-1)**k C(n,k) (x-k)**m = 0 for m < n and = n! for m = n (any x); the finite-difference form of the alternating Stirling sum` |
| 653 | `d0ac7cfb` | `Rule` | `Arrangement Numbers` | `sum_(k=0..n) n!/k! = floor(e*n!) for n >= 1 (number of arrangements of subsets of [n]): 2, 5, 16, 65, 326, 1957` |
| 654 | `a7c97e97` | `Rule` | `Sum of Reciprocals of Factorial Pairs` | `sum_(k=0..n) 1/(k!(n-k)!) = 2**n/n!; sum_(k=0..n) (-1)**k/(k!(n-k)!) = 0 for n >= 1` |
| 655 | `415b2966` | `Rule` | `Zeilberger Recurrence for the Binomial Theorem Sum` | `for F(n,k) = C(n,k)*2**k creative telescoping with J = 1 returns (a_0, a_1) proportional to (-3, 1): 3**(n+1) = 3*3**n` |
| 656 | `097cfed5` | `Rule` | `Bernoulli Convolution (Euler)` | `sum_(k=1..n-1) C(2n,2k) B_(2k) B_(2n-2k) = -(2n+1) B_(2n) for n >= 2, equivalently sum_(k=1..n-1) zeta(2k) zeta(2n-2k) = (n + 1/2) zeta(2n)` |
| 657 | `9dcd89ce` | `Rule` | `Bernoulli Binomial Sums` | `sum_(k=0..n-1) C(n,k) B_k = 0 for n >= 2 (the defining recurrence, B_1 = -1/2); sum_(k=0..n) C(n,k) B_k = B_n for n >= 2 (the Bernoulli numbers are an Appell sequence evaluated at x = 1)` |
| 658 | `4d845c14` | `Rule` | `Worpitzky Representation of Bernoulli Numbers` | `B_n = sum_(k=0..n) (-1)**k k! S2(n,k)/(k+1) with B_1 = -1/2 (Worpitzky 1883; the S2 column sums give the same numbers as the Akiyama-Tanigawa scheme)` |
| 659 | `89b9d2a8` | `Rule` | `Sum of Even Powers of Cosine over Equally Spaced Angles` | `sum_(k=0..n-1) cos(x + k*pi/n)**(2m) = n*C(2m,m)/4**m for 0 <= m < n (all x); m = 1: n/2; m = 2: 3n/8 (n >= 3)` |
| 660 | `00718281` | `Rule` | `Sum of Tangent Squares over Odd n` | `sum_(k=0..n-1) tan(k*pi/n)**2 = n*(n-1) for odd n >= 3; sum_(k=1..(n-1)/2) cot(k*pi/n)**2 = (n-1)(n-2)/6 for odd n` |
| 661 | `4ff66b4a` | `Rule` | `Sum of Cosine Squares over Half Circle Nodes` | `sum_(k=1..n-1) cos(k*pi/n)**2 = (n-2)/2 (n >= 2)` |
| 662 | `cefdf116` | `Rule` | `Discrete Orthogonality of Cosines on N Equispaced Points` | `sum_(k=0..N-1) cos(2*pi*j*k/N) cos(2*pi*l*k/N) = N/2 * ([j = l mod N] + [j = -l mod N]) for the real DFT basis, = N for j = l = 0 (and for N even, j = l = N/2)` |
| 663 | `8a9d5488` | `Rule` | `Sum of Sine Products on Equispaced Points` | `sum_(k=1..N-1) sin(pi*j*k/N) sin(pi*l*k/N) = N/2 * delta_(j,l) for 1 <= j, l <= N-1 (discrete sine orthogonality, DST-I)` |
| 664 | `661830a2` | `Rule` | `Gaussian Binomial at q = -1` | `[n,k]_(-1) = C(floor(n/2), floor(k/2)) unless n is even and k is odd, in which case it is 0` |
| 665 | `00cf0caa` | `Rule` | `Gaussian Binomial Reciprocity` | `[n,k]_(1/q) = q**(-k(n-k)) [n,k]_q (palindromic coefficients)` |
| 666 | `9a8c5194` | `Rule` | `Gaussian Binomial Inversion` | `if f(n) = sum_k [n,k]_q g(k) for all n then g(n) = sum_k (-1)**(n-k) q**(C(n-k,2)) [n,k]_q f(k) (q-analogue of binomial inversion)` |
| 667 | `563b4a3e` | `Rule` | `q-Binomial Coefficient Generating Function in n` | `sum_(n>=k) [n,k]_q x**n = x**k/((1-x)(1-q x)...(1-q**k x)) (coefficient check up to n = 8)` |
| 668 | `9c427d17` | `Rule` | `Zeta(2) Tail Bounds` | `1/(n+1) < zeta(2) - sum_(k=1..n) 1/k**2 < 1/n for n >= 1 (telescoping comparison with 1/(k(k+1)) and 1/(k(k-1)))` |
| 669 | `532035ef` | `Rule` | `Reciprocal Square Root Partial Sums` | `2*sqrt(n+1) - 2 < sum_(k=1..n) k**(-1/2) < 2*sqrt(n) - 1 for n >= 2 (telescoping with 2*(sqrt(k+1) - sqrt(k)) < k**(-1/2) < 2*(sqrt(k) - sqrt(k-1)))` |
| 670 | `c979969c` | `Rule` | `Power Sum Integral Bounds` | `n**(p+1)/(p+1) < sum_(k=1..n) k**p < (n+1)**(p+1)/(p+1) for p > 0 and n >= 1; sharper: sum_(k=1..n) k**p = n**(p+1)/(p+1) + n**p/2 + O(n**(p-1)) (Euler-Maclaurin)` |
| 671 | `1f675f25` | `Rule` | `Stirling Bounds for the Factorial` | `sqrt(2*pi*n) (n/e)**n * e**(1/(12n+1)) < n! < sqrt(2*pi*n) (n/e)**n * e**(1/(12n)) for n >= 1 (Robbins)` |
| 672 | `c6d51519` | `Rule` | `Central Binomial Coefficient Bounds` | `4**n/(2*sqrt(n)) <= C(2n,n) <= 4**n/sqrt(3n+1) for n >= 1 and C(2n,n) ~ 4**n/sqrt(pi*n) (1 - 1/(8n) + ...)` |
| 673 | `116bff43` | `Rule` | `Binomial Coefficient Tail (Chernoff) Bound` | `sum_(k <= a*n) C(n,k) <= 2**(n*H_2(a)) for 0 < a <= 1/2 with the binary entropy H_2(a) = -a log2 a - (1-a) log2(1-a); example n = 40, a = 1/4` |
| 674 | `77d44520` | `Rule` | `Zeta Tail Integral Bounds` | `for s > 1 and n >= 1: (n+1)**(1-s)/(s-1) < zeta(s) - sum_(k=1..n) k**(-s) < n**(1-s)/(s-1) (monotone integral comparison), here checked for s = 2` |


#### P01.C26 Holonomic Sums: Recurrences of Binomial Sums, Dirichlet-Convolution Identities and Special Sums  (leaves 675..704, 30 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 675 | `d6d7c40a` | `Rule` | `Recurrence for sum_k C(n,k) C(2k,k)` | `f(n) = sum_k C(n,k) C(2k,k) = 1, 3, 11, 45, 195, 873 (A026375) satisfies (n+2) f(n+2) = (6n+9) f(n+1) - 5(n+1) f(n)` |
| 676 | `a49c6f48` | `Rule` | `Recurrence for sum_k C(n,k)**2 C(2k,k)` | `g(n) = sum_k C(n,k)**2 C(2k,k) = 1, 3, 15, 93, 639 (A002893) satisfies (n+2)**2 g(n+2) = (10n**2 + 30n + 23) g(n+1) - 9(n+1)**2 g(n)` |
| 677 | `0dedf9d8` | `Rule` | `Domb Number Recurrence` | `D(n) = sum_k C(n,k)**2 C(2k,k) C(2n-2k,n-k) = 1, 4, 28, 256, 2716 satisfies (n+2)**3 D(n+2) = 2(2n+3)(5n**2 + 15n + 12) D(n+1) - 64 (n+1)**3 D(n)` |
| 678 | `1da5e212` | `Rule` | `Apery Numbers for zeta(2)` | `b(n) = sum_k C(n,k)**2 C(n+k,k) = 1, 3, 19, 147, 1251 satisfies (n+2)**2 b(n+2) = (11n**2 + 33n + 25) b(n+1) + (n+1)**2 b(n) (Apery 1979, irrationality of zeta(2) with the companion sequence)` |
| 679 | `c7d33fce` | `Rule` | `Recurrence for Sums of Fourth Powers of Binomials` | `c(n) = sum_k C(n,k)**4 = 1, 2, 18, 164, 1810 satisfies (n+2)**3 c(n+2) = 2(2n+3)(3n**2 + 9n + 7) c(n+1) + 4(n+1)(4n+3)(4n+5) c(n)` |
| 680 | `c25b36e5` | `Rule` | `Harmonic Number Recurrence` | `H_n is P-recursive of order 2: (n+2) H_(n+2) = (2n+3) H_(n+1) - (n+1) H_n for n >= 0; H_n is not hypergeometric (the ratio H_(n+1)/H_n is not rational)` |
| 681 | `f8e036d9` | `Rule` | `Catalan and Central Binomial Recurrences` | `(n+2) Cat_(n+1) = 2(2n+1) Cat_n and (n+1) C(2n+2,n+1) = 2(2n+1) C(2n,n)*(n+1)/(n+1), i.e. C(2n+2,n+1) = 2(2n+1)/(n+1) * C(2n,n); both are hypergeometric (order 1 P-recursive)` |
| 682 | `00bb75bb` | `Rule` | `Holonomic Closure Properties` | `P-recursive sequences (and D-finite power series) are closed under addition (order <= r1 + r2), Hadamard (termwise) product (order <= r1*r2), Cauchy product, shift, and partial sums sum_(k<=n) f(k) (order + 1); hypergeometric terms are order-1 P-recursive; D-finite series are closed under sum, product, derivative, integral and Hadamard product but not under reciprocal or composition with D-finite series in general` |
| 683 | `878d8557` | `Rule` | `Non-Holonomic Sequences` | `not P-recursive: the Bell numbers, partition numbers p(n), the primes p_n and pi(n), the Bernoulli numbers B_n, the reciprocals 1/F_n and 1/n! shifted sums with log growth, and any sequence whose generating function has infinitely many singularities or a natural boundary (textbook results; Stanley 1980 for exp(exp(x)-1))` |
| 684 | `3bae4ea0` | `Rule` | `Holonomic Creative Telescoping (Chyzak)` | `for a holonomic F(n,k) (satisfying linear recurrences in n and k with polynomial coefficients) Chyzak creative telescoping computes a recurrence in n for sum_k F(n,k) with certificate in the Ore algebra; applies to non-hypergeometric terms (products of Bessel functions, orthogonal polynomials); order and degree bounds exponential in the number of variables` |
| 685 | `003b0c41` | `Rule` | `sigma = 1 * id` | `sigma(n) = sum_(d \| n) d; sigma_a = 1 * id**a; tau = 1 * 1; inverse relations: id = mu * sigma, 1 = mu * tau` |
| 686 | `446a7125` | `Rule` | `phi * 1 = id and phi = mu * id` | `sum_(d \| n) phi(d) = n and phi(n) = sum_(d \| n) mu(d) n/d` |
| 687 | `5263969e` | `Rule` | `phi * tau = sigma` | `sum_(d \| n) phi(d) tau(n/d) = sigma(n) (since phi * 1 * 1 = id * 1 = sigma)` |
| 688 | `546e59a3` | `Rule` | `phi * sigma = n*tau(n)` | `sum_(d \| n) phi(d) sigma(n/d) = n*tau(n) (phi * 1 * id = id * id)` |
| 689 | `ab26a215` | `Rule` | `id * id = n*tau(n)` | `sum_(d \| n) d*(n/d) = n*tau(n); more generally id**a * id**a = n**a tau(n)` |
| 690 | `2c00dec9` | `Rule` | `Jordan Totient Convolutions` | `J_2 = mu * id**2 and 1 * J_2 = id**2; sigma_2 = 1 * id**2 and mu * sigma_2 = id**2` |
| 691 | `7e05c231` | `Rule` | `Dirichlet Inverse of phi` | `the Dirichlet inverse of phi is phi**(-1)(n) = sum_(d \| n) d*mu(d) = prod_(p \| n) (1 - p); the inverse of id is n*mu(n); the inverse of 1 is mu` |
| 692 | `3276a5f1` | `Rule` | `Liouville and Squarefree Convolutions` | `lambda * 1 = indicator of squares and mu**2 * 1 = 2**omega (number of squarefree divisors) with Liouville lambda(n) = (-1)**Omega(n)` |
| 693 | `bf96e5d1` | `Rule` | `Moebius Pairs of Summatory Functions` | `if G(x) = sum_(n<=x) g(n) and g = f * 1 then F(x) = sum_(d<=x) mu(d) G(x/d); example g = id, f = phi: sum_(n<=x) phi(n) = sum_(d<=x) mu(d) T(floor(x/d)) with T(y) = y(y+1)/2` |
| 694 | `b8437496` | `Rule` | `Generalised Pillai Sum` | `sum_(k=1..n) gcd(k,n)**s = sum_(d \| n) d**s*phi(n/d) for integers s >= 0; at a prime n = p and s = 2 this is p**2 + p - 1` |
| 695 | `3ac1bbf5` | `Rule` | `Power Sums over Totatives` | `sum_(1<=k<=n, gcd(k,n)=1) k**m = sum_(d \| n) mu(d) d**m S_m(n/d) with S_m(N) = sum_(k=1..N) k**m; for m = 1: n*phi(n)/2 (n >= 2)` |
| 696 | `630b8f45` | `Rule` | `Polya-Vinogradov Inequality` | `for a nonprincipal Dirichlet character chi mod q: \|sum_(n=M+1..M+N) chi(n)\| <= sqrt(q) log q for all M, N (and <= (2/pi**2) sqrt(q) log q + O(sqrt q) for primitive even/odd characters); verified for the Legendre symbol mod 101` |
| 697 | `8e9cbf64` | `Rule` | `Character Sum Orthogonality` | `sum_(a mod q) chi(a) = phi(q) if chi is the principal character and 0 otherwise; sum_(chi mod q) chi(a) = phi(q) if a = 1 mod q and 0 otherwise (q prime shown here with the Legendre character for the nonprincipal quadratic case)` |
| 698 | `3e50364c` | `Rule` | `Prime Zeta Value at 2` | `P(2) = sum_p 1/p**2 = sum_(k>=1) mu(k)/k * log zeta(2k) = 0.4522474200410654985...; partial sum over p < 10**6 differs by about 1/(10**6 * log 10**6)` |
| 699 | `42418357` | `Rule` | `Prime Floor Sum Identity` | `sum_(p<=n) floor(n/p) = sum_(m=2..n) omega(m) with omega the number of distinct prime factors; with prime powers, sum_(p**k<=n) floor(n/p**k) = sum_(m=2..n) Omega(m) = sum_p v_p(n!)` |
| 700 | `6a8a0315` | `Rule` | `Sum of Prime Reciprocal Truncation Bound` | `sum_(p<=x) 1/p = log log x + M + O(1/log x) with Meissel-Mertens constant M = 0.2614972128476428 = gamma + sum_p (log(1 - 1/p) + 1/p); Brun constant B_2 = sum over twin primes of (1/p + 1/(p+2)) = 1.9021605831... (textbook value, partial sums converge extremely slowly)` |
| 701 | `0272a683` | `Rule` | `Euler Product Check for Sum of Divisors Function` | `sum_(n<=x) sigma(n)/n**2 = (pi**2/6) log x + O(1) and sum_(n=1..inf) sigma(n)/n**s = zeta(s) zeta(s-1) (Dirichlet series identity from sigma = 1 * id); truncation check at s = 3: sum_(n<=2000) sigma(n)/n**3 vs zeta(3) zeta(2)` |
| 702 | `c9cc6ec2` | `Rule` | `Sum of Gamma Ratios` | `sum_(k=0..n-1) Gamma(k+a)/Gamma(k+b) = (1/(a-b+1)) * (Gamma(n+a)/Gamma(n+b-1) - Gamma(a)/Gamma(b-1)) for a - b + 1 != 0 (Gosper-summable, Gamma poles excluded)` |
| 703 | `2dfe5c7b` | `Rule` | `Partial Sums of Rising-Factorial Ratios` | `sum_(k=0..n) (a)_k/k! = (a+1)_n/n! (hockey stick for real a); sum_(k=0..n) (a)_k/(b)_k = ((a)_(n+1)/(b)_n - (b-1))/(a-b+1) for a != b-1` |
| 704 | `becb0fdf` | `Rule` | `Eulerian Generating Function for Power Series Sums` | `sum_(k>=1) k**n x**k = x*sum_(j=0..n-1) A(n,j) x**j/(1-x)**(n+1) for \|x\| < 1 and n >= 1; at x = 1/2 this gives sum_(k>=1) k**n/2**k = 2, 6, 26, 150, 1082 for n = 1..5 (twice the Fubini numbers)` |


#### P01.C27 Generated Tables of Verified Closed Forms  (leaves 705..762, 58 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Binomial moments sum_k k**j C(n,k) = 2**(n-j) * P_j(n)** | |
| 705 | `8c6f2320` | `Row` | `Binomial moment j = 1` | `sum_(k=0..n) k**1 C(n,k) = 2**(n-1) * (n)` |
| 706 | `8f6f27d9` | `Row` | `Binomial moment j = 2` | `sum_(k=0..n) k**2 C(n,k) = 2**(n-2) * (n**2 + n)` |
| 707 | `8e6f2646` | `Row` | `Binomial moment j = 3` | `sum_(k=0..n) k**3 C(n,k) = 2**(n-3) * (n**3 + 3*n**2)` |
| 708 | `916f2aff` | `Row` | `Binomial moment j = 4` | `sum_(k=0..n) k**4 C(n,k) = 2**(n-4) * (n**4 + 6*n**3 + 3*n**2 - 2*n)` |
| 709 | `906f296c` | `Row` | `Binomial moment j = 5` | `sum_(k=0..n) k**5 C(n,k) = 2**(n-5) * (n**5 + 10*n**4 + 15*n**3 - 10*n**2)` |
| 710 | `936f2e25` | `Row` | `Binomial moment j = 6` | `sum_(k=0..n) k**6 C(n,k) = 2**(n-6) * (n**6 + 15*n**5 + 45*n**4 - 15*n**3 - 30*n**2 + 16*n)` |
| 711 | `926f2c92` | `Row` | `Binomial moment j = 7` | `sum_(k=0..n) k**7 C(n,k) = 2**(n-7) * (n**7 + 21*n**6 + 105*n**5 + 35*n**4 - 210*n**3 + 112*n**2)` |
| 712 | `956f314b` | `Row` | `Binomial moment j = 8` | `sum_(k=0..n) k**8 C(n,k) = 2**(n-8) * (n**8 + 28*n**7 + 210*n**6 + 280*n**5 - 735*n**4 + 28*n**3 + 588*n**2 - 272*n)` |
| | | | **Polynomial times geometric sums: sum_(k=0..n-1) k**j x**k = x**n Q(n) - Q(0), Delta(x**k Q(k)) = k**j x**k** | |
| 713 | `a0dd9245` | `Row` | `Geometric-polynomial sum x = 2, j = 1` | `sum_(k=0..n-1) k**1*2**k = 2**n*Q(n) - Q(0) with Q(n) = n - 2` |
| 714 | `9ddd8d8c` | `Row` | `Geometric-polynomial sum x = 2, j = 2` | `sum_(k=0..n-1) k**2*2**k = 2**n*Q(n) - Q(0) with Q(n) = n**2 - 4*n + 6` |
| 715 | `9edd8f1f` | `Row` | `Geometric-polynomial sum x = 2, j = 3` | `sum_(k=0..n-1) k**3*2**k = 2**n*Q(n) - Q(0) with Q(n) = n**3 - 6*n**2 + 18*n - 26` |
| 716 | `9bdd8a66` | `Row` | `Geometric-polynomial sum x = 2, j = 4` | `sum_(k=0..n-1) k**4*2**k = 2**n*Q(n) - Q(0) with Q(n) = n**4 - 8*n**3 + 36*n**2 - 104*n + 150` |
| 717 | `3a8da2d6` | `Row` | `Geometric-polynomial sum x = 3, j = 1` | `sum_(k=0..n-1) k**1*3**k = 3**n*Q(n) - Q(0) with Q(n) = (2*n - 3)/4` |
| 718 | `398da143` | `Row` | `Geometric-polynomial sum x = 3, j = 2` | `sum_(k=0..n-1) k**2*3**k = 3**n*Q(n) - Q(0) with Q(n) = (n**2 - 3*n + 3)/2` |
| 719 | `388d9fb0` | `Row` | `Geometric-polynomial sum x = 3, j = 3` | `sum_(k=0..n-1) k**3*3**k = 3**n*Q(n) - Q(0) with Q(n) = (4*n**3 - 18*n**2 + 36*n - 33)/8` |
| 720 | `3f8daab5` | `Row` | `Geometric-polynomial sum x = 3, j = 4` | `sum_(k=0..n-1) k**4*3**k = 3**n*Q(n) - Q(0) with Q(n) = (n**4 - 6*n**3 + 18*n**2 - 33*n + 30)/2` |
| 721 | `bf8e4cf7` | `Row` | `Geometric-polynomial sum x = -1, j = 1` | `sum_(k=0..n-1) k**1*(-1)**k = (-1)**n*Q(n) - Q(0) with Q(n) = (-2*n + 1)/4` |
| 722 | `c08e4e8a` | `Row` | `Geometric-polynomial sum x = -1, j = 2` | `sum_(k=0..n-1) k**2*(-1)**k = (-1)**n*Q(n) - Q(0) with Q(n) = (-n**2 + n)/2` |
| 723 | `c18e501d` | `Row` | `Geometric-polynomial sum x = -1, j = 3` | `sum_(k=0..n-1) k**3*(-1)**k = (-1)**n*Q(n) - Q(0) with Q(n) = (-4*n**3 + 6*n**2 - 1)/8` |
| 724 | `ba8e4518` | `Row` | `Geometric-polynomial sum x = -1, j = 4` | `sum_(k=0..n-1) k**4*(-1)**k = (-1)**n*Q(n) - Q(0) with Q(n) = (-n**4 + 2*n**3 - n)/2` |
| 725 | `bb8e46ab` | `Row` | `Geometric-polynomial sum x = -1, j = 5` | `sum_(k=0..n-1) k**5*(-1)**k = (-1)**n*Q(n) - Q(0) with Q(n) = (-2*n**5 + 5*n**4 - 5*n**2 + 1)/4` |
| 726 | `bc8e483e` | `Row` | `Geometric-polynomial sum x = -1, j = 6` | `sum_(k=0..n-1) k**6*(-1)**k = (-1)**n*Q(n) - Q(0) with Q(n) = (-n**6 + 3*n**5 - 5*n**3 + 3*n)/2` |
| 727 | `92bea719` | `Row` | `Geometric-polynomial sum x = 1/2, j = 1` | `sum_(k=0..n-1) k**1*(1/2)**k = (1/2)**n*Q(n) - Q(0) with Q(n) = -2*n - 2` |
| 728 | `8fbea260` | `Row` | `Geometric-polynomial sum x = 1/2, j = 2` | `sum_(k=0..n-1) k**2*(1/2)**k = (1/2)**n*Q(n) - Q(0) with Q(n) = -2*n**2 - 4*n - 6` |
| 729 | `90bea3f3` | `Row` | `Geometric-polynomial sum x = 1/2, j = 3` | `sum_(k=0..n-1) k**3*(1/2)**k = (1/2)**n*Q(n) - Q(0) with Q(n) = -2*n**3 - 6*n**2 - 18*n - 26` |
| 730 | `95beabd2` | `Row` | `Geometric-polynomial sum x = 1/2, j = 4` | `sum_(k=0..n-1) k**4*(1/2)**k = (1/2)**n*Q(n) - Q(0) with Q(n) = -2*n**4 - 8*n**3 - 36*n**2 - 104*n - 150` |
| | | | **Polynomial times harmonic number: sum_(k=1..n) k**j H_k = A_j(n) H_n + B_j(n)** | |
| 731 | `33ec91e2` | `Row` | `Sum of k**2 H_k` | `sum_(k=1..n) k**2 H_k = ((2*n**3 + 3*n**2 + n)/6)*H_n + ((-4*n**3 + 3*n**2 + n)/36)` |
| 732 | `e5ec4b9b` | `Row` | `Sum of k**3 H_k` | `sum_(k=1..n) k**3 H_k = ((n**4 + 2*n**3 + n**2)/4)*H_n + ((-3*n**4 + 2*n**3 + 3*n**2 - 2*n)/48)` |
| 733 | `8926ccb0` | `Row` | `Sum of k**4 H_k` | `sum_(k=1..n) k**4 H_k = ((6*n**5 + 15*n**4 + 10*n**3 - n)/30)*H_n + ((-72*n**5 + 45*n**4 + 130*n**3 - 75*n**2 - 28*n)/1800)` |
| 734 | `43269301` | `Row` | `Sum of k**5 H_k` | `sum_(k=1..n) k**5 H_k = ((2*n**6 + 6*n**5 + 5*n**4 - n**2)/12)*H_n + ((-20*n**6 + 12*n**5 + 55*n**4 - 30*n**3 - 35*n**2 + 18*n)/720)` |
| | | | **Gosper-decided hypergeometric families (antidifference S(k) = R(k) t(k) read from the implementation)** | |
| 735 | `526bde22` | `Row` | `Family k**0*3**k` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = 1/2` |
| 736 | `7ce76c73` | `Row` | `Family k**1*3**k` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = ((2*k - 3)/4)/(k)` |
| 737 | `65b2678c` | `Row` | `Family k**2*3**k` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = ((k**2 - 3*k + 3)/2)/(k**2)` |
| 738 | `cb6a0a65` | `Row` | `Family k**3*3**k` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = ((4*k**3 - 18*k**2 + 36*k - 33)/8)/(k**3)` |
| 739 | `38c77b90` | `Row` | `Family k**0*C(2k,k)/4**k` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = 2*k` |
| 740 | `882d1a49` | `Row` | `Family k**1*C(2k,k)/4**k` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = (2*k - 2)/3` |
| 741 | `018a2332` | `Row` | `Family k**2*C(2k,k)/4**k` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = ((6*k**2 - 8*k + 2)/15)/(k)` |
| 742 | `ccebf5c3` | `Row` | `Family k**3*C(2k,k)/4**k` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = ((30*k**3 - 54*k**2 + 22*k + 2)/105)/(k**2)` |
| 743 | `3894174c` | `Row` | `Family k**0*k!` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |
| 744 | `c1f7459d` | `Row` | `Family k**1*k!` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = (1)/(k)` |
| 745 | `54642642` | `Row` | `Family k**2*k!` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |
| 746 | `de520c3b` | `Row` | `Family k**3*k!` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |
| 747 | `98ce84a0` | `Row` | `Family k**4*k!` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |
| 748 | `095e76f8` | `Row` | `Family k**0/(k+1)!` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |
| 749 | `09b116f9` | `Row` | `Family k**1/(k+1)!` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = (-k - 1)/(k)` |
| 750 | `4933d9d2` | `Row` | `Family k**2/(k+1)!` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |
| 751 | `93a472cb` | `Row` | `Family k**3/(k+1)!` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |
| 752 | `15b37d8c` | `Row` | `Family C(2k,k)**2/16**k` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |
| 753 | `2bade316` | `Row` | `Family 1/(k(k+1)(k+2)(k+3))` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = (-k - 3)/3` |
| 754 | `ad4a10d8` | `Row` | `Family 1/((2k-1)(2k+1)(2k+3))` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = (-2*k - 3)/4` |
| 755 | `534ff8ef` | `Row` | `Family 1/(k**2+2k)` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = ((-2*k**2 - 5*k - 2)/2)/(k + 1)` |
| 756 | `20cc2b97` | `Row` | `Family 1/k**3` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |
| 757 | `1eb98b32` | `Row` | `Family (2k+1)/(k**3 (k+1)**3)` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |
| 758 | `3bc1eeb9` | `Row` | `Family 2**k/(k+1)` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |
| 759 | `4df3c615` | `Row` | `Family 4**k/(2k+1)C(2k,k)` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = 2*k + 1` |
| 760 | `9670b97e` | `Row` | `Family 2**k` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = 1` |
| 761 | `8b2a17ed` | `Row` | `Family C(k,2)*2**k` | `Gosper-summable with S(k) = R(k)*t(k), R(k) = (k**2 - 5*k + 8)/(k**2 - k)` |
| 762 | `4e53d64d` | `Row` | `Family 2**k/C(2k,k)` | `not Gosper-summable (no hypergeometric antidifference; Gosper key equation has no polynomial solution)` |


#### P01.C28 Generated Tables: Polynomial Bases, Triangles, Gaussian Polynomials and Recurrences of Binomial Sums  (leaves 763..844, 82 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Bernoulli polynomials B_m(x) (antidifference of m*x**(m-1)) and Euler polynomials E_m(x) (E_m(x+1) + E_m(x) = 2*x**m)** | |
| 763 | `c0c2d03f` | `Row` | `Bernoulli polynomial B_2(x)` | `B_2(x) = (6*x**2 - 6*x + 1)/6` |
| 764 | `b7d5528a` | `Row` | `Bernoulli polynomial B_3(x)` | `B_3(x) = (2*x**3 - 3*x**2 + x)/2` |
| 765 | `57e3d87d` | `Row` | `Bernoulli polynomial B_4(x)` | `B_4(x) = (30*x**4 - 60*x**3 + 30*x**2 - 1)/30` |
| 766 | `1e1f4ec8` | `Row` | `Bernoulli polynomial B_5(x)` | `B_5(x) = (6*x**5 - 15*x**4 + 10*x**3 - x)/6` |
| 767 | `be2dd4bb` | `Row` | `Bernoulli polynomial B_6(x)` | `B_6(x) = (42*x**6 - 126*x**5 + 105*x**4 - 21*x**2 + 1)/42` |
| 768 | `954024a6` | `Row` | `Bernoulli polynomial B_7(x)` | `B_7(x) = (6*x**7 - 21*x**6 + 21*x**5 - 7*x**3 + x)/6` |
| 769 | `8205ee79` | `Row` | `Bernoulli polynomial B_8(x)` | `B_8(x) = (30*x**8 - 120*x**7 + 140*x**6 - 70*x**4 + 20*x**2 - 1)/30` |
| 770 | `95a66902` | `Row` | `Euler polynomial E_1(x)` | `E_1(x) = (2*x - 1)/2` |
| 771 | `5851e899` | `Row` | `Euler polynomial E_2(x)` | `E_2(x) = x**2 - x` |
| 772 | `de852e64` | `Row` | `Euler polynomial E_3(x)` | `E_3(x) = (4*x**3 - 6*x**2 + 1)/4` |
| 773 | `be891e13` | `Row` | `Euler polynomial E_4(x)` | `E_4(x) = x**4 - 2*x**3 + x` |
| 774 | `7d2ccb9e` | `Row` | `Euler polynomial E_5(x)` | `E_5(x) = (2*x**5 - 5*x**4 + 5*x**2 - 1)/2` |
| 775 | `983f8695` | `Row` | `Euler polynomial E_6(x)` | `E_6(x) = x**6 - 3*x**5 + 5*x**3 - 3*x` |
| | | | **Alternating and odd power sums generated from Euler and Bernoulli polynomials** | |
| 776 | `9f4a0433` | `Row` | `Sum of odd integers to the power 1` | `sum_(k=1..n) (2k-1)**1 = n**2` |
| 777 | `a04a05c6` | `Row` | `Sum of odd integers to the power 2` | `sum_(k=1..n) (2k-1)**2 = (4*n**3 - n)/3` |
| 778 | `a14a0759` | `Row` | `Sum of odd integers to the power 3` | `sum_(k=1..n) (2k-1)**3 = 2*n**4 - n**2` |
| 779 | `a24a08ec` | `Row` | `Sum of odd integers to the power 4` | `sum_(k=1..n) (2k-1)**4 = (48*n**5 - 40*n**3 + 7*n)/15` |
| 780 | `a34a0a7f` | `Row` | `Sum of odd integers to the power 5` | `sum_(k=1..n) (2k-1)**5 = (16*n**6 - 20*n**4 + 7*n**2)/3` |
| 781 | `a44a0c12` | `Row` | `Sum of odd integers to the power 6` | `sum_(k=1..n) (2k-1)**6 = (192*n**7 - 336*n**5 + 196*n**3 - 31*n)/21` |
| | | | **Gaussian binomial coefficients and q-factorials as explicit polynomials in q** | |
| 782 | `88b9d470` | `Row` | `Gaussian polynomial [4,2]_q` | `[4,2]_q = 1 + q + 2*q**2 + q**3 + q**4; value at q = 1 is C(4,2) = 6` |
| 783 | `77680751` | `Row` | `Gaussian polynomial [5,2]_q` | `[5,2]_q = 1 + q + 2*q**2 + 2*q**3 + 2*q**4 + q**5 + q**6; value at q = 1 is C(5,2) = 10` |
| 784 | `da331ee2` | `Row` | `Gaussian polynomial [6,2]_q` | `[6,2]_q = 1 + q + 2*q**2 + 2*q**3 + 3*q**4 + 2*q**5 + 2*q**6 + q**7 + q**8; value at q = 1 is C(6,2) = 15` |
| 785 | `51aaf423` | `Row` | `Gaussian polynomial [6,3]_q` | `[6,3]_q = 1 + q + 2*q**2 + 3*q**3 + 3*q**4 + 3*q**5 + 3*q**6 + 2*q**7 + q**8 + q**9; value at q = 1 is C(6,3) = 20` |
| 786 | `ece33692` | `Row` | `Gaussian polynomial [7,3]_q` | `[7,3]_q = 1 + q + 2*q**2 + 3*q**3 + 4*q**4 + 4*q**5 + 5*q**6 + 4*q**7 + 4*q**8 + 3*q**9 + 2*q**10 + q**11 + q**12; value at q = 1 is C(7,3) = 35` |
| 787 | `44e7eb5a` | `Row` | `Gaussian polynomial [8,4]_q` | `[8,4]_q = 1 + q + 2*q**2 + 3*q**3 + 5*q**4 + 5*q**5 + 7*q**6 + 7*q**7 + 8*q**8 + 7*q**9 + 7*q**10 + 5*q**11 + 5*q**12 + 3*q**13 + 2*q**14 + q**15 + q**16; value at q = 1 is C(8,4) = 70` |
| 788 | `358be0e6` | `Row` | `q-factorial [3]_q!` | `[3]_q! = 1 + 2*q + 2*q**2 + q**3 (sum of coefficients 3! = 6)` |
| 789 | `6798808f` | `Row` | `q-factorial [4]_q!` | `[4]_q! = 1 + 3*q + 5*q**2 + 6*q**3 + 5*q**4 + 3*q**5 + q**6 (sum of coefficients 4! = 24)` |
| 790 | `7ed29754` | `Row` | `q-factorial [5]_q!` | `[5]_q! = 1 + 4*q + 9*q**2 + 15*q**3 + 20*q**4 + 22*q**5 + 20*q**6 + 15*q**7 + 9*q**8 + 4*q**9 + q**10 (sum of coefficients 5! = 120)` |
| | | | **Triangles of Stirling, Eulerian, Narayana and Lah numbers (row n lists k = 1..n or 0..n-1 as indicated)** | |
| 791 | `0388b717` | `Row` | `Stirling second kind row n = 1` | `S2(1,k), k = 1..1: 1; sum = Bell number 1` |
| 792 | `0488b8aa` | `Row` | `Stirling second kind row n = 2` | `S2(2,k), k = 1..2: 1, 1; sum = Bell number 2` |
| 793 | `0588ba3d` | `Row` | `Stirling second kind row n = 3` | `S2(3,k), k = 1..3: 1, 3, 1; sum = Bell number 5` |
| 794 | `fe88af38` | `Row` | `Stirling second kind row n = 4` | `S2(4,k), k = 1..4: 1, 7, 6, 1; sum = Bell number 15` |
| 795 | `ff88b0cb` | `Row` | `Stirling second kind row n = 5` | `S2(5,k), k = 1..5: 1, 15, 25, 10, 1; sum = Bell number 52` |
| 796 | `0088b25e` | `Row` | `Stirling second kind row n = 6` | `S2(6,k), k = 1..6: 1, 31, 90, 65, 15, 1; sum = Bell number 203` |
| 797 | `0188b3f1` | `Row` | `Stirling second kind row n = 7` | `S2(7,k), k = 1..7: 1, 63, 301, 350, 140, 21, 1; sum = Bell number 877` |
| 798 | `fa88a8ec` | `Row` | `Stirling second kind row n = 8` | `S2(8,k), k = 1..8: 1, 127, 966, 1701, 1050, 266, 28, 1; sum = Bell number 4140` |
| 799 | `ffe194d3` | `Row` | `Stirling first kind row n = 1` | `c(1,k) (unsigned), k = 1..1: 1; sum = 1! = 1` |
| 800 | `00e19666` | `Row` | `Stirling first kind row n = 2` | `c(2,k) (unsigned), k = 1..2: 1, 1; sum = 2! = 2` |
| 801 | `01e197f9` | `Row` | `Stirling first kind row n = 3` | `c(3,k) (unsigned), k = 1..3: 2, 3, 1; sum = 3! = 6` |
| 802 | `02e1998c` | `Row` | `Stirling first kind row n = 4` | `c(4,k) (unsigned), k = 1..4: 6, 11, 6, 1; sum = 4! = 24` |
| 803 | `03e19b1f` | `Row` | `Stirling first kind row n = 5` | `c(5,k) (unsigned), k = 1..5: 24, 50, 35, 10, 1; sum = 5! = 120` |
| 804 | `04e19cb2` | `Row` | `Stirling first kind row n = 6` | `c(6,k) (unsigned), k = 1..6: 120, 274, 225, 85, 15, 1; sum = 6! = 720` |
| 805 | `05e19e45` | `Row` | `Stirling first kind row n = 7` | `c(7,k) (unsigned), k = 1..7: 720, 1764, 1624, 735, 175, 21, 1; sum = 7! = 5040` |
| 806 | `06e19fd8` | `Row` | `Stirling first kind row n = 8` | `c(8,k) (unsigned), k = 1..8: 5040, 13068, 13132, 6769, 1960, 322, 28, 1; sum = 8! = 40320` |
| 807 | `76af631a` | `Row` | `Eulerian row n = 1` | `A(1,k), k = 0..0: 1; sum = 1! = 1` |
| 808 | `75af6187` | `Row` | `Eulerian row n = 2` | `A(2,k), k = 0..1: 1, 1; sum = 2! = 2` |
| 809 | `74af5ff4` | `Row` | `Eulerian row n = 3` | `A(3,k), k = 0..2: 1, 4, 1; sum = 3! = 6` |
| 810 | `73af5e61` | `Row` | `Eulerian row n = 4` | `A(4,k), k = 0..3: 1, 11, 11, 1; sum = 4! = 24` |
| 811 | `72af5cce` | `Row` | `Eulerian row n = 5` | `A(5,k), k = 0..4: 1, 26, 66, 26, 1; sum = 5! = 120` |
| 812 | `71af5b3b` | `Row` | `Eulerian row n = 6` | `A(6,k), k = 0..5: 1, 57, 302, 302, 57, 1; sum = 6! = 720` |
| 813 | `70af59a8` | `Row` | `Eulerian row n = 7` | `A(7,k), k = 0..6: 1, 120, 1191, 2416, 1191, 120, 1; sum = 7! = 5040` |
| 814 | `6faf5815` | `Row` | `Eulerian row n = 8` | `A(8,k), k = 0..7: 1, 247, 4293, 15619, 15619, 4293, 247, 1; sum = 8! = 40320` |
| 815 | `ca3dd396` | `Row` | `Narayana row n = 1` | `N(1,k) = C(1,k) C(1,k-1)/1, k = 1..1: 1; sum = Catalan 1` |
| 816 | `c93dd203` | `Row` | `Narayana row n = 2` | `N(2,k) = C(2,k) C(2,k-1)/2, k = 1..2: 1, 1; sum = Catalan 2` |
| 817 | `c83dd070` | `Row` | `Narayana row n = 3` | `N(3,k) = C(3,k) C(3,k-1)/3, k = 1..3: 1, 3, 1; sum = Catalan 5` |
| 818 | `cf3ddb75` | `Row` | `Narayana row n = 4` | `N(4,k) = C(4,k) C(4,k-1)/4, k = 1..4: 1, 6, 6, 1; sum = Catalan 14` |
| 819 | `ce3dd9e2` | `Row` | `Narayana row n = 5` | `N(5,k) = C(5,k) C(5,k-1)/5, k = 1..5: 1, 10, 20, 10, 1; sum = Catalan 42` |
| 820 | `cd3dd84f` | `Row` | `Narayana row n = 6` | `N(6,k) = C(6,k) C(6,k-1)/6, k = 1..6: 1, 15, 50, 50, 15, 1; sum = Catalan 132` |
| 821 | `cc3dd6bc` | `Row` | `Narayana row n = 7` | `N(7,k) = C(7,k) C(7,k-1)/7, k = 1..7: 1, 21, 105, 175, 105, 21, 1; sum = Catalan 429` |
| 822 | `40b57262` | `Row` | `Lah row n = 1` | `L(1,k) = C(0,k-1) 1!/k!, k = 1..1: 1` |
| 823 | `3fb570cf` | `Row` | `Lah row n = 2` | `L(2,k) = C(1,k-1) 2!/k!, k = 1..2: 2, 1` |
| 824 | `3eb56f3c` | `Row` | `Lah row n = 3` | `L(3,k) = C(2,k-1) 3!/k!, k = 1..3: 6, 6, 1` |
| 825 | `3db56da9` | `Row` | `Lah row n = 4` | `L(4,k) = C(3,k-1) 4!/k!, k = 1..4: 24, 36, 12, 1` |
| 826 | `3cb56c16` | `Row` | `Lah row n = 5` | `L(5,k) = C(4,k-1) 5!/k!, k = 1..5: 120, 240, 120, 20, 1` |
| 827 | `3bb56a83` | `Row` | `Lah row n = 6` | `L(6,k) = C(5,k-1) 6!/k!, k = 1..6: 720, 1800, 1200, 300, 30, 1` |
| | | | **Arithmetic-function value tables (n = 1..24)** | |
| 828 | `7be886af` | `Row` | `Euler phi values n = 1..24` | `phi(n) = 1, 1, 2, 2, 4, 2, 6, 4, 6, 4, 10, 4, 12, 6, 8, 8, 16, 6, 18, 8, 12, 10, 22, 8` |
| 829 | `ad548ea5` | `Row` | `Divisor count tau(n) values n = 1..24` | `tau(n) = 1, 2, 2, 3, 2, 4, 2, 4, 3, 4, 2, 6, 2, 4, 4, 5, 2, 6, 2, 6, 4, 4, 2, 8` |
| 830 | `d050ad7c` | `Row` | `Divisor sum sigma(n) values n = 1..24` | `sigma(n) = 1, 3, 4, 7, 6, 12, 8, 15, 13, 18, 12, 28, 14, 24, 24, 31, 18, 39, 20, 42, 32, 36, 24, 60` |
| 831 | `62fc2085` | `Row` | `Moebius mu values n = 1..24` | `mu(n) = 1, -1, -1, 0, -1, 1, -1, 0, 0, 1, -1, 0, -1, 1, 1, 0, -1, 0, -1, 0, 1, 1, -1, 0` |
| 832 | `775873bf` | `Row` | `Summatory values Phi(n), M(n) at n = 10, 100, 1000` | `Phi(n) = sum_(k<=n) phi(k) = 32, 3044, 304192; Mertens M(n) = -1, 1, 2` |
| | | | **Recurrences of binomial sums guessed from n < 46 and validated out of sample on 46 <= n < 70** | |
| 833 | `02f0e5b7` | `Row` | `Recurrence for sum_k C(n,k)**2 2**k` | `f(n) = sum_k C(n,k)**2 2**k (order 2, degree 1): (n + 1) f(n) - (6*n + 9) f(n+1) + (n + 2) f(n+2) = 0` |
| 834 | `57aa215a` | `Row` | `Recurrence for sum_k C(n,k)**2 3**k` | `f(n) = sum_k C(n,k)**2 3**k (order 2, degree 1): (4*n + 4) f(n) - (8*n + 12) f(n+1) + (n + 2) f(n+2) = 0` |
| 835 | `cffac006` | `Row` | `Recurrence for sum_k C(n,k) C(n+k,k) 2**k` | `f(n) = sum_k C(n,k) C(n+k,k) 2**k (order 2, degree 1): (n + 1) f(n) - (10*n + 15) f(n+1) + (n + 2) f(n+2) = 0` |
| 836 | `2ae9afac` | `Row` | `Recurrence for sum_k C(n,k)**3 2**k` | `f(n) = sum_k C(n,k)**3 2**k (order 3, degree 3): -(81*n**3 + 351*n**2 + 459*n + 189) f(n) - (81*n**3 + 432*n**2 + 756*n + 435) f(n+1) - (27*n**3 + 171*n**2 + 348*n + 222) f(n+2) + (3*n**3 + 22*n**2 + 51*n + 36) f(n+3) = 0` |
| 837 | `e1653950` | `Row` | `Recurrence for sum_k C(n,k) C(2k,k) (-1)**k` | `f(n) = sum_k (-1)**k C(n,k) C(2k,k) (order 2, degree 1): -(3*n + 3) f(n) + (2*n + 3) f(n+1) + (n + 2) f(n+2) = 0` |
| 838 | `eafc2c7a` | `Row` | `Recurrence for central trinomial coefficients` | `T(n) = sum_k C(n,2k) C(2k,k) (order 2, degree 1): -(3*n + 3) f(n) - (2*n + 3) f(n+1) + (n + 2) f(n+2) = 0` |
| 839 | `6005056a` | `Row` | `Recurrence for Apery numbers (guessed)` | `Apery a(n) (order 2, degree 3): (n**3 + 3*n**2 + 3*n + 1) f(n) - (34*n**3 + 153*n**2 + 231*n + 117) f(n+1) + (n**3 + 6*n**2 + 12*n + 8) f(n+2) = 0` |
| 840 | `4de201a4` | `Row` | `Recurrence for sum_k C(n,k) C(2k,k)**2` | `f(n) = sum_k C(n,k) C(2k,k)**2 (order 3, degree 2): -(17*n**2 + 51*n + 34) f(n) + (35*n**2 + 140*n + 140) f(n+1) - (19*n**2 + 95*n + 119) f(n+2) + (n**2 + 6*n + 9) f(n+3) = 0` |
| 841 | `f55047ce` | `Row` | `Recurrence for sum_k C(n,k)**2 C(2n-2k,n-k)` | `f(n) = sum_k C(n,k)**2 C(2n-2k,n-k) (order 2, degree 2): (9*n**2 + 18*n + 9) f(n) - (10*n**2 + 30*n + 23) f(n+1) + (n**2 + 4*n + 4) f(n+2) = 0` |
| 842 | `d40fdb88` | `Row` | `Recurrence for sum_k C(n,k) C(2k,k) C(2n-2k,n-k)` | `f(n) = sum_k C(n,k) C(2k,k) C(2n-2k,n-k) (order 2, degree 2): (32*n**2 + 64*n + 32) f(n) - (12*n**2 + 36*n + 28) f(n+1) + (n**2 + 4*n + 4) f(n+2) = 0` |
| 843 | `69c01cff` | `Row` | `Recurrence for Motzkin numbers (guessed)` | `Motzkin M(n) (order 2, degree 1): -(3*n + 3) f(n) - (2*n + 5) f(n+1) + (n + 4) f(n+2) = 0` |
| 844 | `74ab3a46` | `Row` | `Recurrence for sum_k k C(n,k)**3` | `f(n) = sum_k k C(n,k)**3 (order 2, degree 3): -(8*n**3 + 24*n**2 + 24*n + 8) f(n) - (7*n**3 + 21*n**2 + 16*n) f(n+1) + (n**3 + 3*n**2 + 2*n) f(n+2) = 0` |


#### P01.C29 Well-Poised and Binomial-Type Sums, Cayley Sums, Products and Finite Inequalities  (leaves 845..872, 28 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 845 | `3823af7d` | `Rule` | `Terminating Dougall 5F4 Sum` | `5F4(a, 1+a/2, b, c, -n; a/2, 1+a-b, 1+a-c, 1+a+n; 1) = (1+a)_n (1+a-b-c)_n/((1+a-b)_n (1+a-c)_n) for integer n >= 0 (very-well-poised terminating case of Dougall)` |
| 846 | `c0c75169` | `Rule` | `Terminating Dixon 3F2 Sum` | `3F2(a, b, -n; 1+a-b, 1+a+n; 1) = (1+a)_n (1+a/2-b)_n/((1+a/2)_n (1+a-b)_n) for integer n >= 0 (well-poised terminating case of Dixon)` |
| 847 | `fed886a9` | `Rule` | `Rogers-Szego Polynomials` | `H_n(x;q) = sum_k [n,k]_q x**k satisfies H_(n+1)(x) = (1+x) H_n(x) - x(1-q**n) H_(n-1)(x) (n >= 1), H_n(1;q) = Galois number G_n(q), H_n(x;1) = (1+x)**n` |
| 848 | `34b9abd3` | `Rule` | `Roots-of-Unity Multisection of Binomial Rows (General m)` | `sum_(k = r mod m) C(n,k) = (1/m) sum_(j=0..m-1) w**(-j r) (1 + w**j)**n with w = e**(2*pi*i/m) (any m >= 1, 0 <= r < m); real form for m = 5: sum_(k = r mod 5) C(n,k) = (2**n + 2 Re sum_(j=1..2) w**(-j r)(1+w**j)**n)/5` |
| 849 | `9b76d5d5` | `Rule` | `Falling and Rising Factorial Binomial Theorem` | `(x+y)**(n falling) = sum_k C(n,k) x**(k falling) y**((n-k) falling) and (x+y)**(n rising) = sum_k C(n,k) x**(k rising) y**((n-k) rising) (Chu-Vandermonde in factorial-power form; x**n = ordinary power in the continuous analogue)` |
| 850 | `30e37de4` | `Rule` | `Abel Polynomials Are of Binomial Type` | `A_n(x;a) = x (x - a n)**(n-1) satisfy A_n(x+y) = sum_k C(n,k) A_k(x) A_(n-k)(y) (A_0 = 1); a = 0 gives x**n` |
| 851 | `f3d9f81e` | `Rule` | `Touchard (Bell) Polynomials Are of Binomial Type` | `T_n(x) = sum_k S2(n,k) x**k satisfies T_n(x+y) = sum_k C(n,k) T_k(x) T_(n-k)(y); T_n(1) = B_n (Bell number); Dobinski form T_n(x) = e**(-x) sum_(j>=0) j**n x**j/j!` |
| 852 | `0ccd3cc4` | `Rule` | `Bernoulli Polynomials Are an Appell Sequence` | `B_n(x+y) = sum_k C(n,k) B_k(x) y**(n-k) (Appell property: the derivative of B_n is n B_(n-1)); Euler polynomials: E_n(x+y) = sum_k C(n,k) E_k(x) y**(n-k)` |
| 853 | `b30cafd6` | `Rule` | `Step-h Antidifference of Powers` | `for the step-h difference Delta_h f(x) = (f(x+h) - f(x))/h: Delta_h**(-1) x**m = h**m B_(m+1)(x/h)/(m+1) + C and sum_(j=0..n-1) (a + j h)**m = h**m (B_(m+1)(a/h + n) - B_(m+1)(a/h))/(m+1) (h != 0); Delta_h b**(x/h) = ((b-1)/h) b**(x/h)` |
| 854 | `03a6175d` | `Rule` | `Newton-Gregory Series Dictionary` | `f(x) = sum_(k>=0) C(x,k) Delta**k f(0) (Newton forward series; finite for polynomials) corresponds to the Taylor series f(x) = sum_k x**k D**k f(0)/k!; Delta**(-1) f(x) = sum_k C(x,k+1) Delta**k f(0) corresponds to the integral; for f = 2**x all Delta**k f(0) = 1 and sum_k C(x,k) = 2**x` |
| 855 | `3ecde312` | `Rule` | `Cayley Forest Sum` | `sum_(k=1..n-1) C(n,k) k**(k-1) (n-k)**(n-k-1) = 2(n-1) n**(n-2) (Abel-Cayley identity; counts rooted-forest splittings)` |
| 856 | `3c73884c` | `Rule` | `Cayley Tree Count by Prufer Sequences` | `the number of labelled trees on n vertices is n**(n-2) = sum over degree sequences d_1 + ... + d_n = 2n-2 (d_i >= 1) of the multinomial (n-2)!/prod (d_i - 1)!; n = 5 gives 125` |
| 857 | `94a97eda` | `Rule` | `Ballot Number Row Sums` | `sum_(k=0..n) (n-k+1)/(n+1) C(n+k,k) = Cat_(n+1) (ballot numbers count lattice paths staying weakly below the diagonal; the row of the Catalan triangle)` |
| 858 | `ce277375` | `Rule` | `Wallis Product Finite Form: prod_(k=1..n) (2k)**2/((2k-1)(2k+1)) = 2**(4n) (n!)**4/(((2n)!)**2 (2n+1))` | `pi/2; prod_(k=1..n) (2k-1)/(2k) = C(2n,n)/4**n` |
| 859 | `630cda71` | `Rule` | `Telescoping Products of Rational Factors` | `prod_(k=2..n) (1 - 1/k**2) = (n+1)/(2n); prod_(k=1..n) (1 + 1/(k(k+2))) = 2(n+1)/(n+2); prod_(k=1..n) (1 - 1/(k+1)**2) = (n+2)/(2(n+1)); prod_(k=2..n) (k**3 - 1)/(k**3 + 1) = 2(n**2 + n + 1)/(3 n (n+1))` |
| 860 | `cc4b3401` | `Rule` | `Binary Doubling Product` | `prod_(k=0..n-1) (1 + x**(2**k)) = (1 - x**(2**n))/(1 - x) = sum_(j=0..2**n-1) x**j (every integer has a unique binary expansion); the product of cosines prod_(k=1..n) cos(x/2**k) = sin(x)/(2**n sin(x/2**n))` |
| 861 | `72cdebbe` | `Rule` | `Product of a Row of Binomial Coefficients` | `prod_(k=0..n) C(n,k) = (n!)**(n+1)/(prod_(k=0..n) k!)**2 and the ratio of consecutive row products is P(n+1)/P(n) = (n+1)**n/n!` |
| 862 | `5a99cde3` | `Rule` | `Superfactorial Asymptotics` | `sf(n) = prod_(k=1..n) k! = G(n+2) (Barnes G-function), sf(n)/sf(n-1) = n!; log G(z+1) = (z**2/2) log z - 3z**2/4 + (z/2) log(2*pi) - (1/12) log z + zeta'(-1) + O(1/z**2) with zeta'(-1) = log A - 1/12 = -0.1654211437 (Glaisher-Kinkelin constant A = 1.2824271291); apply with z = n + 1` |
| 863 | `f58476ca` | `Rule` | `Cauchy-Schwarz Inequality (Sum Form)` | `(sum_i a_i b_i)**2 <= (sum a_i**2)(sum b_i**2) with equality iff the vectors are proportional; the gap is the Lagrange sum sum_(i<j) (a_i b_j - a_j b_i)**2` |
| 864 | `933de448` | `Rule` | `Chebyshev Sum Inequality` | `if a_1 <= ... <= a_n and b_1 <= ... <= b_n then (1/n) sum a_i b_i >= ((1/n) sum a_i)((1/n) sum b_i); reversed order reverses the inequality` |
| 865 | `3af5931c` | `Rule` | `Holder and Minkowski Inequalities (Sums)` | `sum_i \|a_i b_i\| <= (sum \|a_i\|**p)**(1/p) (sum \|b_i\|**q)**(1/q) for 1/p + 1/q = 1, p, q > 1; (sum \|a_i + b_i\|**p)**(1/p) <= (sum \|a_i\|**p)**(1/p) + (sum \|b_i\|**p)**(1/p) for p >= 1` |
| 866 | `1faf37f6` | `Rule` | `Finite Jensen and AM-GM Inequalities` | `for convex f and weights w_i >= 0 with sum w_i = 1: f(sum w_i x_i) <= sum w_i f(x_i); AM-GM (f = -log): (prod x_i)**(1/n) <= (1/n) sum x_i for x_i > 0, equality iff all equal; harmonic-geometric-arithmetic chain n/sum(1/x_i) <= (prod x_i)**(1/n) <= (1/n) sum x_i` |
| 867 | `1ccc830d` | `Rule` | `Variance Identity for Pairwise Differences` | `sum_(i<j) (x_i - x_j)**2 = n sum x_i**2 - (sum x_i)**2 = n**2 * (population variance); hence the all-pairs squared-distance sum is computed in O(n) from two power sums` |
| 868 | `ad4b1dbf` | `Rule` | `Rearrangement Inequality` | `for sequences a_1 <= ... <= a_n and b_1 <= ... <= b_n and any permutation sigma: sum a_i b_(n+1-i) <= sum a_i b_(sigma(i)) <= sum a_i b_i (the sorted pairing maximises the sum)` |
| 869 | `59bb1717` | `Rule` | `Power Mean Monotonicity` | `M_p(x) = ((1/n) sum x_i**p)**(1/p) (M_0 = geometric mean) is nondecreasing in p: M_(-1) <= M_0 <= M_1 <= M_2 <= M_3 for positive data, equality iff all x_i are equal` |
| 870 | `3064f289` | `Rule` | `Divisor Reciprocal Sums` | `sum_(d \| n) 1/d = sigma(n)/n and sum_(d \| n) mu(d)/d = phi(n)/n; sum_(d \| n) sigma(d) mu(n/d) = n` |
| 871 | `96bc865b` | `Rule` | `Pentagonal Number Theorem (Coefficient Form)` | `prod_(k>=1) (1 - x**k) = sum_(j in Z) (-1)**j x**(j(3j-1)/2) = 1 - x - x**2 + x**5 + x**7 - x**12 - x**15 + x**22 + x**26 - ...; coefficient extraction up to x**60 reproduces the generalised pentagonal numbers with signs` |
| 872 | `eb5b8da8` | `Rule` | `Lambert Series of the Totient Function` | `sum_(n>=1) phi(n) x**n/(1 - x**n) = x/(1 - x)**2 (coefficient of x**N is sum_(d \| N) phi(d) = N); coefficient check up to x**40` |


#### P01.C30 Further Antidifferences and Tables of Named Values of Sums  (leaves 873..891, 19 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **More antidifferences** | |
| 873 | `a9940ffc` | `Row` | `Delta**(-1) cos(a*k)**2` | `k/2 + sin(a*(2k-1))/(4*sin(a)) + C (a not a multiple of pi)` |
| 874 | `e4af26ec` | `Row` | `Delta**(-1) sin(a*k)*cos(b*k)` | `(1/2)(-cos((a+b)(k-1/2))/(2 sin((a+b)/2)) - cos((a-b)(k-1/2))/(2 sin((a-b)/2))) + C (product-to-sum; a +- b not multiples of 2*pi)` |
| 875 | `accf06f4` | `Row` | `Delta**(-1) cosh(a*k)` | `sinh(a*(k - 1/2))/(2 sinh(a/2)) + C (a != 0)` |
| 876 | `63e3e145` | `Row` | `Delta**(-1) sinh(a*k)` | `cosh(a*(k - 1/2))/(2 sinh(a/2)) + C (a != 0)` |
| 877 | `f42e154c` | `Row` | `Delta**(-1) 1/C(k,r), r >= 2` | `-r/((r-1)*C(k-1,r-1)) + C (here r = 3)` |
| 878 | `21b70503` | `Row` | `Delta**(-1) [k = 0 mod m]` | `ceiling(k/m) + C (counts multiples of m among 0..k-1; here m = 4)` |
| 879 | `99c37a58` | `Row` | `Delta**(-1) F_(2k) (even Fibonacci)` | `F_(2k-1) + C` |
| 880 | `05943dae` | `Row` | `Delta**(-1) F_(3k)` | `F_(3k-1)/2 + C` |
| 881 | `92640c00` | `Row` | `Delta**(-1) L_k**2` | `L_(k-1)*L_k + C` |
| 882 | `02d8ad37` | `Row` | `Delta**(-1) Pell P_k` | `(P_(k-1) + P_k)/2 + C (P_0 = 0, P_1 = 1)` |
| | | | **Rules** | |
| 883 | `993cc73c` | `Rule` | `Divisor Summatory Function Values` | `D(10**k) = sum_(n<=10**k) tau(n) = 27, 482, 7069, 93668, 1166750, 13970034 for k = 1..6 (compare n log n + (2*gamma-1) n)` |
| 884 | `eda249df` | `Rule` | `Prime Counting Values` | `pi(10**k) = 4, 25, 168, 1229, 9592, 78498, 664579, 5761455 for k = 1..8 (all confirmed by Lucy_Hedgehog)` |
| 885 | `23e81143` | `Rule` | `Totient Summatory Values` | `Phi(10**k) = sum_(n<=10**k) phi(n) = 32, 3044, 304192, 30397486, 3039650754, 303963552392 for k = 1..6` |
| 886 | `9f5a1795` | `Rule` | `Mertens Function Values` | `M(10**k) = sum_(n<=10**k) mu(n) = -1, 1, 2, -23, -48, 212, 1037, 1928 for k = 1..8 (\|M(n)\| < sqrt n throughout)` |
| 887 | `821c71f8` | `Rule` | `Squarefree Counts` | `Q(10**k) = #{n <= 10**k squarefree} = 7, 61, 608, 6083, 60794, 607926 for k = 1..6, close to 6*10**k/pi**2` |
| 888 | `13e26292` | `Rule` | `Gauss Circle Counts` | `N(r) = #{(x,y): x**2 + y**2 <= r**2} = 5, 13, 29, 49, 81, 113 for r = 1..6 and N(10) = 317, N(100) = 31417 (compare pi*r**2)` |
| 889 | `f2adc284` | `Rule` | `Sigma and Tau Summatory Values` | `sum_(n<=x) sigma(n) = 87, 8299, 823081, 82256014 and sum_(n<=x) tau(n) = 27, 482, 7069, 93668 for x = 10, 100, 1000, 10**4; mean orders pi**2/12 x**2 and x log x + (2 gamma - 1) x` |
| 890 | `77ca6965` | `Rule` | `Bernoulli Faulhaber Constants at Power 10 and 12` | `sum_(k=1..n) k**10 = (6n**11 + 33n**10 + 55n**9 - 66n**7 + 66n**5 - 33n**3 + 5n)/66 and k**12 involves the Bernoulli number B_12 = -691/2730: leading nonzero lower coefficient -691/2730 n` |
| 891 | `771907d6` | `Rule` | `Euler-Mascheroni and Stirling Constants from Sums` | `gamma = lim (H_n - log n) = 0.5772156649015329; the Stirling constant sqrt(2*pi) = 2.5066282746310002 = lim n!*e**n/n**(n+1/2); both are limits of exact finite sums/products (rates 1/(2n) and 1/(12n))` |


#### P01.C31 Concrete Mathematics Binomial Identities, Odd Dixon, Mean-Order Sums and Gibbs Overshoot  (leaves 892..906, 15 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 892 | `9200affc` | `Rule` | `Vandermonde with Mixed Shifts` | `sum_k C(l,m+k) C(s,n+k) = C(l+s,l-m+n) for integers l >= 0, s >= 0, m, n >= 0 with l - m + n >= 0 (sum over all integers k); the Chu-Vandermonde form with one index reflected` |
| 893 | `cd1bebbb` | `Rule` | `Vandermonde Upper-Index Convolution` | `sum_(k=0..l) C(l-k,m) C(q+k,n) = C(l+q+1,m+n+1) for integers l, m >= 0 and n >= q >= 0 (convolution of two upper-index-varying binomials)` |
| 894 | `a32470df` | `Rule` | `Triple Binomial Convolution (Knuth 5.32 Type)` | `sum_k C(m-r+s,k) C(n+r-s,n-k) C(r+k,m+n) = C(r,m) C(s,n) for integers m, n >= 0 with m-r+s >= 0 and n+r-s >= 0` |
| 895 | `97016fd9` | `Rule` | `Binomial Transform of a Binomial` | `sum_k C(n,k) C(k,r) = C(n,r) 2**(n-r) (derivative form of the binomial theorem) and sum_k (-1)**k C(n,k) C(k,r) = (-1)**n [n = r]` |
| 896 | `0f6e737c` | `Rule` | `Alternating Binomial Over Consecutive Product` | `sum_(k=0..n) (-1)**k C(n,k)/((k+1)(k+2)) = 1/(n+2) for n >= 1 and sum_(k=0..n) C(n,k)/((k+1)(k+2)) = (2**(n+2) - n - 3)/((n+1)(n+2))` |
| 897 | `cd891668` | `Rule` | `Fibonacci-Polynomial Binomial Sum` | `sum_(k=0..floor(n/2)) C(n-k,k) x**k = (a**(n+1) - b**(n+1))/(a - b) with a, b = (1 +- sqrt(1+4x))/2; x = 1 gives F_(n+1) (Binet)` |
| 898 | `6dbdd656` | `Rule` | `Dixon Cubic Sum for Odd n: sum_k (-1)**k C(n,k)**3 = 0 for odd n (reflection k` | `n-k changes the sign of (-1)**k), and for even n = 2m equals (-1)**m (3m)!/(m!)**3` |
| 899 | `a23cddc4` | `Rule` | `Mean Order of sigma(n)/n and phi(n)/n` | `sum_(n<=x) sigma(n)/n = (pi**2/6) x + O(log x) and sum_(n<=x) phi(n)/n = (6/pi**2) x + O(log x); differences at x = 10**4 are -4.4 and +0.11` |
| 900 | `96989fa8` | `Rule` | `Von Mangoldt Mean Value` | `sum_(n<=x) Lambda(n)/n = log x - gamma + o(1) (equivalent to the prime number theorem with error terms); checked at x = 10**5 to within 5e-3` |
| 901 | `9d3294ed` | `Rule` | `Mertens First Theorem Constant` | `sum_(p<=x) (log p)/p = log x - E + o(1) with E = 1.3325822757...; checked at x = 10**6 to within 5e-3` |
| 902 | `32949d4c` | `Rule` | `Moebius over n Squared` | `sum_(n>=1) mu(n)/n**2 = 6/pi**2 = 0.6079271018540267 (Euler product 1/zeta(2)); truncation error at N is below 1/N` |
| 903 | `51439921` | `Rule` | `Totient Dirichlet Series Coefficients` | `sum_(n>=1) phi(n) n**(-s) = zeta(s-1)/zeta(s) (Re s > 2) follows from phi = mu * id; numerical check at s = 4 with N = 400 terms: sum phi(n)/n**4 = zeta(3)/zeta(4)` |
| 904 | `6fc36c0e` | `Rule` | `Sum of Reciprocal Totients Growth` | `sum_(n<=x) 1/phi(n) = (zeta(2) zeta(3)/zeta(6)) log x + O(1) with the Landau constant zeta(2) zeta(3)/zeta(6) = 1.9435964368...` |
| 905 | `ead84d29` | `Rule` | `Gibbs Overshoot of Partial Sums of sum sin(kx)/k: the partial sums s_n(x) = sum_(k=1..n) sin(k x)/k of the Fourier series of (pi - x)/2 on (0, 2*pi) satisfy max_x s_n(x)` | `Si(pi) = 1.851937... as n -> inf, an overshoot above the limit pi/2 = 1.5708 at the jump of about 17.9 percent of the half-jump (the Gibbs constant); at n = 400 the maximum is 1.848` |
| 906 | `b027316d` | `Rule` | `Derivative of the Sawtooth Partial Sum` | `d/dx sum_(k=1..n) sin(k x)/k = sum_(k=1..n) cos(k x) = sin((n+1/2) x)/(2 sin(x/2)) - 1/2 (Dirichlet kernel), which locates the first maximum of s_n at x = pi/(n+1/2) and gives the Gibbs overshoot integral Si(pi)` |


#### P01.C32 Contiguous Relations, Classical Gauss-Type Evaluations, Orthogonal-Polynomial Sums and Sequence Transforms  (leaves 907..923, 17 leaves)

| ord | key | kind | expression | Result |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 907 | `4709d550` | `Rule` | `Gauss Contiguous Relation in a` | `(c-a) F(a-1) + (2a - c + (b-a) z) F(a) + a(z-1) F(a+1) = 0 for F(a) = 2F1(a,b;c;z); verified exactly for terminating b = -n` |
| 908 | `4909d876` | `Rule` | `Gauss Contiguous Relation in c` | `c(1-z) F(a,b;c) - c F(a-1,b;c) + (c-b) z F(a,b;c+1) = 0 (2F1, any a, b, c with c not a nonpositive integer); verified exactly for terminating b = -n` |
| 909 | `dd948ee7` | `Rule` | `Hypergeometric Derivative Formula` | `d/dz 2F1(a,b;c;z) = (a*b/c) 2F1(a+1,b+1;c+1;z); coefficient check for the terminating polynomial case b = -n (degree n-1 result)` |
| 910 | `c34a57ff` | `Rule` | `Gauss Summation Theorem` | `2F1(a,b;c;1) = Gamma(c) Gamma(c-a-b)/(Gamma(c-a) Gamma(c-b)) for Re(c-a-b) > 0; numerical check with a = 0.3, b = 0.5, c = 3.8: 1.05274096...` |
| 911 | `ee3a81af` | `Rule` | `Bailey Terminating Evaluation at z = 1/2` | `2F1(a, 1-a; c; 1/2) = Gamma(c/2) Gamma((c+1)/2)/(Gamma((c+a)/2) Gamma((1+c-a)/2)); with a = -n: 2F1(-n, 1+n; c; 1/2) is a polynomial identity checked below for n = 0..6, c = 13/10` |
| 912 | `b22319f5` | `Rule` | `Whipple Terminating 3F2 Evaluation` | `3F2(a, 1-a, c; e, 1+2c-e; 1) = pi 2**(1-2c) Gamma(e) Gamma(1+2c-e)/(Gamma((a+e)/2) Gamma((a+1+2c-e)/2) Gamma((1-a+e)/2) Gamma((2-a+2c-e)/2)); terminating case a = -n verified for n = 0..6 at c = 0.7, e = 1.9` |
| 913 | `e1e25fe2` | `Rule` | `Christoffel-Darboux for Legendre Polynomials` | `sum_(k=0..n) (2k+1) P_k(x) P_k(y) = (n+1) (P_(n+1)(x) P_n(y) - P_n(x) P_(n+1)(y))/(x - y) (x != y)` |
| 914 | `8d4af8b2` | `Rule` | `Christoffel-Darboux for Hermite Polynomials` | `sum_(k=0..n) He_k(x) He_k(y)/k! = (He_(n+1)(x) He_n(y) - He_n(x) He_(n+1)(y))/(n! (x - y)) (probabilists Hermite, x != y)` |
| 915 | `a67c57ee` | `Rule` | `Partial Sums of Legendre Polynomials` | `sum_(k=0..n) (2k+1) P_k(x) = P_(n+1)'(x) + P_n'(x) (from (2k+1) P_k = P_(k+1)' - P_(k-1)' telescoping); at x = 1: sum_(k=0..n) (2k+1) = (n+1)**2, and at x = -1 the alternating sum sum_(k=0..n) (-1)**k (2k+1) = (-1)**n (n+1)` |
| 916 | `3fdea3a3` | `Rule` | `Laguerre Addition Formulas` | `sum_(k=0..n) L_k(x) = L_n^(1)(x) and sum_(k=0..n) L_k(x) L_(n-k)(y) = L_n^(1)(x+y) with generalised Laguerre L_n^(a)(x) = sum_k (-1)**k C(n+a,n-k) x**k/k! (a = 0 gives L_n)` |
| 917 | `233f0e79` | `Rule` | `Generating Function of Partial Sums` | `if A(x) = sum a_n x**n then sum_n (a_0 + ... + a_n) x**n = A(x)/(1-x); the nth Cesaro-type iterated partial sum has generating function A(x)/(1-x)**m (compare the Cauchy repeated summation formula)` |
| 918 | `cef7e2b8` | `Rule` | `Binomial Transform Generating Function` | `if b_n = sum_k C(n,k) a_k then B(x) = (1/(1-x)) A(x/(1-x)); example a_k = 1: b_n = 2**n; a_k = (-1)**k: b_n = 0**n; a_k = F_k: b_n = F_(2n)` |
| 919 | `a5344fff` | `Rule` | `Stirling Transform Pair` | `b_n = sum_k S2(n,k) a_k has the inverse a_n = sum_k s(n,k) b_k with s(n,k) = (-1)**(n-k) c(n,k) the signed Stirling numbers of the first kind; exponential generating functions B(x) = A(e**x - 1) and A(x) = B(log(1+x)); a_k = 1 gives the Bell numbers` |
| 920 | `a040ed02` | `Rule` | `Partial Sums of C-Finite Sequences` | `if a_n satisfies a linear recurrence with constant coefficients with characteristic polynomial p(x) then the partial sums s_n = a_0 + ... + a_n satisfy the recurrence with characteristic polynomial (x - 1) p(x) (order + 1); Fibonacci: s_n = 2 s_(n-1) - s_(n-3) (n >= 3)` |
| 921 | `fcce778a` | `Rule` | `Discrete Leibniz Rule with Variable Upper Limit` | `Delta_n sum_(k=a..n-1) f(n,k) = f(n+1,n) + sum_(k=a..n-1) (f(n+1,k) - f(n,k)); for f independent of n this is f(n); the starting point of creative telescoping where the difference in n is converted into a telescoping difference in k` |
| 922 | `0cb2494f` | `Rule` | `Discrete Mean Value Theorem for Sums` | `if g(k) >= 0 and f is real on k = a..b then min f * sum g <= sum f(k) g(k) <= max f * sum g, hence sum f(k) g(k) = f(xi) sum g(k) at some value in [min f, max f] (intermediate value on the range of f); for g = 1 the average of f lies between its extremes` |
| 923 | `ce883ec6` | `Rule` | `Gaussian Binomial as Partition Generating Function: [m+k,k]_q = sum_t p(t; at most k parts, each part <= m) q**t (partitions fitting in a k x m box); as m` | `inf this tends to 1/((1-q)(1-q**2)...(1-q**k)), the generating function of partitions into at most k parts` |


### Part P02 — FALLBACK AND APPROXIMATION METHODS: DISCRETE SUMMATION  (leaves 924..1019)


#### P02.C01 Fallback Diagnosis: Choosing Between Exact, Asymptotic and Numerical Summation  (leaves 924..930, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 924 | `e6847567` | `Rule` | `Summation Strategy Pipeline` | `try in order of cost: (1) polynomial or polynomial-exponential term: Bernoulli/Euler polynomials or linear system on x**k*Q(k), O(d**3) exact; (2) rational term: Abramov reduction (dispersion of the denominator), exact; (3) hypergeometric term: Gosper, polynomial time, failure certifies non-summability; (4) definite proper-hypergeometric sum: Zeilberger creative telescoping then Hyper for a closed form; (5) holonomic but not hypergeometric: guess-and-prove recurrence, then asymptotics from the recurrence; (6) nested harmonic-type sums: Karr/Schneider difference-field summation; (7) otherwise asymptotic (Euler-Maclaurin, saddle point) or numerical (acceleration, compensated or exact accumulation)` |
| 925 | `7358f704` | `Rule` | `Summability Decision Table by Term Class` | `polynomial/Bernoulli: always summable in closed form; poly*x**k: summable iff x != 1 or polynomial case; rational: Abramov criterion; hypergeometric: Gosper; q-hypergeometric: q-Gosper (Paule-Riese); definite hypergeometric over all k: holonomic recurrence by Zeilberger, closed form iff Hyper finds a hypergeometric solution; nested harmonic: Karr/Schneider; non-holonomic (Bell, partitions, prime-indexed): no uniform algorithm, use asymptotics or numerics` |
| 926 | `ad237a7e` | `Rule` | `Summation Conditioning Number` | `cond(sum x_i) = sum \|x_i\|/\|sum x_i\|; a floating-point sum with unit roundoff u loses about log10(cond*u*n) digits; if cond*u >= 1 no digit is guaranteed and one needs compensated (cond*u**2 < 1) or exact accumulation` |
| 927 | `c3574e1c` | `Rule` | `Convergence-Type Diagnosis for Series` | `estimate rho = lim a_(k+1)/a_k and the Raabe exponent s = lim k*(1 - a_(k+1)/a_k) (s = 2 for a_k = 1/k**2): \|rho\| < 1 linear convergence (use Aitken, Wynn epsilon, CVZ for alternating); rho = 1 with a_k ~ k**(-s) logarithmic (use Richardson in 1/n, Levin u/t, Euler-Maclaurin tail); \|rho\| > 1 or k! growth divergent (use Borel, Pade, optimal truncation); sign pattern (-1)**k selects Euler/CVZ; oscillatory e**(i k x) selects Abel-Plana or Poisson` |
| 928 | `88fceb2e` | `Rule` | `Term-Count Threshold Rule` | `direct summation costs O(N) additions and is chosen for N <= 1e8; for N up to 1e12-1e15 use closed forms, floor_sum, hyperbola or sieve-based O(N**(2/3)) methods; for N beyond 1e18 only closed forms or asymptotics remain; the cutoffs shift with the arithmetic (exact big-integer sums multiply cost by M(bits))` |
| 929 | `dfcb0b2d` | `Rule` | `Hypergeometric Ratio Degree Test` | `for a term with ratio f(k)/g(k) of polynomials of degree d: d = 0 geometric type (ratio constant), the series converges iff \|f/g\| < 1; leading coefficient ratio lc(f)/lc(g) = rho decides the radius; when rho = 1 the subleading coefficient comparison (Gauss test: a_(k+1)/a_k = 1 - s/k + O(k**-2)) gives convergence iff s > 1` |
| 930 | `c364bf93` | `Rule` | `Gosper Failure Followed by Zeilberger` | `when Gosper reports no closed form for the indefinite sum, the definite sum over the full support may still be summable: run creative telescoping with order J = 1, 2, ... and stop at the first success; the recurrence order J found is itself a diagnostic (J = 1 means a closed hypergeometric form exists up to a constant; J = 2 means a Legendre-type or Franel-type sum)` |


#### P02.C02 Exact-Method Extensions That Stay Symbolic  (leaves 931..942, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 931 | `c73cdb97` | `Rule` | `Guess-and-Prove (Holonomic Guessing)` | `given terms f(0..N-1) find polynomials p_j(n) of degree <= D with sum_(j=0..J) p_j(n) f(n+j) = 0 by the exact nullspace of an (N-J) x ((J+1)(D+1)) rational matrix; a nonzero kernel vector is trusted when N - J exceeds (J+1)(D+1) by a safety margin; cost O(((J+1)(D+1))**3) rational operations (modular and sparse variants avoid coefficient swell); the recurrence is then proved by Zeilberger or by checking initial values plus a certificate` |
| 932 | `96129492` | `Rule` | `Sister Celine and Zeilberger Order Bounds` | `Sister Celine technique solves for a double recurrence sum_(i<=I, j<=J) a_(i,j)(n) F(n+i,k+j) = 0 by linear algebra and is the baseline for creative telescoping; Apagodu-Zeilberger gives an a priori order bound for the telescoper of a proper hypergeometric term in terms of the degrees of the factors, so the loop over J terminates` |
| 933 | `9031da90` | `Rule` | `Reduction-Based Creative Telescoping` | `Hermite-type reduction of hypergeometric (Bostan-Chen-Chyzak-Li 2010) and holonomic (Bostan-Chyzak-Lairez-Salvy 2018, Chen-Kauers-Koutschan) terms computes a certificate-free telescoper: reduce the summand modulo shifts to a canonical remainder and find a combination of n-shifts whose remainder vanishes; faster in practice than parametrised Gosper, and certificate is recovered only on demand` |
| 934 | `cefd1941` | `Rule` | `Karr-Schneider Summation in Difference Fields` | `for a term in a PiSigma*-field (nested sums such as harmonic numbers H_k, S_(2)(k), products) decide sum_k f(k) by degree-bounded parametrised telescoping; output is a closed form in nested sums of lower depth or a proof that none exists; implemented as the Sigma package; Abramov-Petkovsek-Paule rational summation is the depth-0 case; Karr 1981, Schneider 2005-2020` |
| 935 | `e192c7f5` | `Rule` | `Petkovsek Hyper Complexity and van Hoeij Variant` | `Hyper enumerates candidate leading/trailing factors from the roots of the lead and trailing coefficients and their integer-shift classes, a cost exponential in the number of shift classes in the worst case; van Hoeij (1999) uses local finite singularities and p-adic valuations to prune, giving a polynomial-time method for first-order right factors` |
| 936 | `4eac8494` | `Rule` | `WZ Acceleration of Series` | `a WZ pair (F,G) with F(n,k) a summand of a convergent series converts sum_n G(n,0) into sum_n F(n,... ) with geometrically faster convergence; Apery sum_(n>=1) (-1)**(n-1)/(n**3 C(2n,n)) = (2/5) zeta(3) gains log10(4) = 0.60 digits per term, the Amdeberhan-Zeilberger series zeta(3) = (1/4) sum_(n>=1) (-1)**(n-1) (56n**2 - 32n + 5)/((2n-1)**2 n**3 C(3n,n) C(2n,n)) gains log10(27) = 1.43 digits per term` |
| 937 | `f3f5f6cd` | `Rule` | `Chudnovsky Series Digits per Term` | `1/pi = 12 sum_(k>=0) (-1)**k (6k)! (13591409 + 545140134k)/((3k)! (k!)**3 640320**(3k+3/2)); the ratio of consecutive terms tends to -1/(640320**3/1728) = -1/151931373056000 so each term yields 14.1816 decimal digits; 4 terms give 51 correct digits` |
| 938 | `ba58b840` | `Rule` | `Poisson Summation for Smooth Slowly Decaying Sums` | `sum_(n in Z) f(n) = sum_(k in Z) f-hat(k) with f-hat(xi) = integral f(x) e**(-2*pi*i*x*xi) dx; for f(x) = e**(-pi*t*x**2): sum_n e**(-pi*t*n**2) = t**(-1/2) sum_k e**(-pi*k**2/t), the theta transformation; use the form on the side whose terms decay faster (t < 1 uses the dual side)` |
| 939 | `f53cc540` | `Rule` | `Mellin Transform Asymptotics for Harmonic Sums: for sums S(x) = sum_(k>=1) f(k*x) as x` | `0+ the Mellin transform gives S(x) ~ (1/x) integral(0..inf) f - f(0)/2 - sum_(j>=1) B_(2j)/(2j)! f**(2j-1)(0) x**(2j-1) (Euler-Maclaurin at the origin) plus contributions of non-integer poles of the Mellin transform; example f = e**(-t): sum_(k>=1) e**(-k*x) = 1/(e**x - 1) = 1/x - 1/2 + x/12 - x**3/720 + ...` |
| 940 | `513de34c` | `Rule` | `Norlund-Rice Integral for Alternating Binomial Sums` | `sum_(k=0..n) (-1)**k C(n,k) f(k) = (-1)**n/(2*pi*i) contour-integral f(s) n!/(s(s-1)...(s-n)) ds around the integers 0..n (f analytic in a half-plane); shifting the contour to the right turns the sum into an asymptotic series from the singularities of f (Flajolet-Sedgewick, Analytic Combinatorics, Appendix B.6); f(s) = 1/(s+x) reproduces sum_k (-1)**k C(n,k)/(k+x) = n!/(x(x+1)...(x+n))` |
| 941 | `7c8609d9` | `Rule` | `Navot-Type Euler-Maclaurin for Endpoint Singularities: for f(x) = x**(-s) with non-integer s the constant of the expansion is zeta(s) instead of an integral lower limit: sum_(k=1..n) k**(-s) = zeta(s) + n**(1-s)/(1-s) + n**(-s)/2 - sum_(j>=1) B_(2j)/(2j)! s(s+1)...(s+2j-2) n**(-s-2j+1) (s != 1); at s = 1/2: sum_(k=1..n) k**(-1/2) - 2*sqrt(n) - 1/(2*sqrt(n))` | `zeta(1/2) = -1.4603545088...` |
| 942 | `8927cd84` | `Rule` | `Bernoulli Numbers at Scale` | `B_0..B_n exactly by the Akiyama-Tanigawa scheme costs O(n**2) rational operations (numerators of n**2 bits cost M(n) each) while a single B_n for large n is obtained from zeta(n) by the Euler product plus von Staudt-Clausen denominators in time about O(n log**2 n) or by the multimodular algorithm of Harvey (2010) in O(n**2 log**(2+eps) n) bit complexity; the exact table up to n = 30 is in the Bernoulli chapter` |


#### P02.C03 Asymptotic Summation with Error Control  (leaves 943..951, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 943 | `ce8b39ec` | `Rule` | `Euler-Maclaurin Optimal Truncation` | `the terms B_(2j)/(2j)! f**(2j-1) of the Euler-Maclaurin series first decrease then grow; stop at the smallest term: the remainder is then bounded by that term when f**(2p) and f**(2p+2) keep a constant sign, with attainable accuracy about e**(-2*pi*N) for a function analytic in a strip of width N around the sum interval; example sum 1/k**2 tail with N = 10: correction terms shrink through p = 3 and the error after p = 3 is below 1e-9` |
| 944 | `4c06256d` | `Rule` | `Rigorous Euler-Maclaurin Enclosure` | `with R_p = -integral P_(2p)(x) f**(2p)(x)/(2p)! dx and \|P_(2p)\| <= \|B_(2p)\| one has \|R_p\| <= (\|B_(2p)\|/(2p)!) integral \|f**(2p)\|; interval-arithmetic libraries (Arb nsum, Johansson) evaluate the finite part exactly in ball arithmetic and bound the integral of \|f**(2p)\| by an analytic majorant, giving certified enclosures of infinite sums` |
| 945 | `dce24567` | `Rule` | `Laplace Method for Lattice Sums` | `for sum_k g(k) e**(-n*h(k)) with a unique interior minimum of h at k0 and width sqrt(1/(n*h second derivative at k0)) >> 1: S ~ sqrt(2*pi/(n*h second derivative at k0)) g(k0) e**(-n*h(k0)) (1 + c_1/n + ...), the lattice spacing contributes only exponentially small corrections (Poisson summation); example sum_k C(n,k)**3 = (2*8**n/(sqrt(3)*pi*n)) (1 - 1/(3n) + ...)` |
| 946 | `07d163cb` | `Rule` | `Saddle-Point Asymptotics of Binomial Sums: sum_k C(n,k)**r ~ 2**(r*n) * (2/(pi*n))**((r-1)/2)/sqrt(r) as n` | `inf for fixed r >= 2; r = 2: C(2n,n) ~ 4**n/sqrt(pi*n); r = 3: 2*8**n/(sqrt(3)*pi*n) (Laplace method on the Gaussian peak at k = n/2)` |
| 947 | `12ca5b7d` | `Rule` | `Local Limit Approximation of Binomial Terms` | `C(n,k)/2**n = sqrt(2/(pi*n)) exp(-2*(k - n/2)**2/n) (1 + O(1/n)) uniformly for \|k - n/2\| = O(sqrt n); relative error below 5e-4 for n = 1000, \|k - 500\| <= 20` |
| 948 | `1273469b` | `Rule` | `Growth Rates from Recurrence Characteristic Roots` | `for a P-recursive sequence with recurrence sum_j p_j(n) f(n+j) = 0 of leading degree d the exponential growth rates are the roots of sum_j lc_d(p_j) z**j = 0 (Birkhoff-Trjitzinsky, Poincare-Perron): Apery numbers sum_k C(n,k)**2 C(n+k,k)**2 grow like (1+sqrt 2)**(4n) = 33.97**n, central Delannoy numbers like (3+2*sqrt 2)**n = 5.83**n` |
| 949 | `e931684a` | `Rule` | `Rice-Type Contour Asymptotics of Alternating Binomial Sums` | `sum_(k=1..n) (-1)**k C(n,k) f(k) is asymptotically the sum of residues of f(s) n!/(s(s-1)...(s-n)) at the singularities of f to the left of the contour (poles of f at s = 0, -1, ...), typically n**(-a)-type terms; polynomially bounded f gives no exponential growth although individual terms reach 2**n/sqrt(n), so the sum cancels catastrophically in floating point and must be evaluated exactly or by the contour` |
| 950 | `5418ebaf` | `Rule` | `Perron and Mellin Summation Formulas` | `sum_(n<=x) a_n = (1/(2*pi*i)) integral(c-i*inf..c+i*inf) A(s) x**s/s ds for A(s) = sum a_n n**(-s) (Re s = c above abscissa of convergence; prime on the sum when x is an integer); shifting the contour past poles of A(s) x**s/s gives main terms: A = zeta**2 gives x log x + (2*gamma - 1) x for sum_(n<=x) tau(n)` |
| 951 | `d86336bc` | `Rule` | `Hurwitz-Euler-Maclaurin for Sums of Rational Functions at Large n` | `sum_(k=a..n) 1/(k+x) = psi(n+x+1) - psi(a+x) with psi(z) = log z - 1/(2z) - sum_j B_(2j)/(2j z**(2j)) (Stirling-type series valid for Re z > 0): exact asymptotics of partial fractions telescoped by hand` |


#### P02.C04 Fast Evaluation of Huge Sums  (leaves 952..963, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 952 | `0275de95` | `Rule` | `Binary Splitting for Hypergeometric Series` | `for S = sum_(k=a..b-1) prod_(j=a..k) p(j)/q(j) with integer polynomials p, q compute (P,Q,T) recursively on halves: P = P1*P2, Q = Q1*Q2, T = T1*Q2 + P1*T2, S = T/Q; for N terms of O(log N) bits each, bit cost O(M(N log N) log N) with fast multiplication M, versus O(N**2 log N)-type for naive rational summation; e to N terms: p = 1, q(j) = j gives Q = N! exactly` |
| 953 | `0d5a9faa` | `Rule` | `Binary Splitting Size Growth` | `the top-level integers P, Q, T of a binary-splitting product tree have about N*log2(N) bits for q(j) = j (log2 N! = N log2 N - 1.4427 N + O(log N)); the tree has depth ceil(log2 N) and the work per level is a constant number of multiplications of total size N log N bits, which is what gives the quasi-linear total with FFT multiplication` |
| 954 | `ac28b88b` | `Rule` | `Chudnovsky Binary Splitting Setup` | `for pi use p(k) = -(6k-5)(2k-1)(6k-1), q(k) = k**3*640320**3/24 (k >= 1) and a(k) = 13591409 + 545140134*k: with (P,Q,T) from binary splitting of sum a(k) prod p/q the value is pi = 426880*sqrt(10005)*Q/(13591409*Q + T); N = n/14.18 terms give n decimal digits and the total bit complexity is O(M(n) log**2 n)` |
| 955 | `9d53b4f9` | `Rule` | `Divisor Summatory Function by the Hyperbola Method` | `D(n) = sum_(k<=n) floor(n/k) = 2*sum_(k=1..floor(sqrt n)) floor(n/k) - floor(sqrt n)**2 uses exactly floor(sqrt n) loop steps (O(sqrt n) time, O(1) memory); Voronoi-type convex-hull lattice counting reaches O(n**(1/3) log n); D(10**6) = 13970034` |
| 956 | `9e262408` | `Rule` | `Lucy_Hedgehog Prime Counting and Prime Sums` | `S(v) = #{2 <= m <= v: m prime or not yet sieved}; for each prime p <= sqrt n and every v in V = {floor(n/i)} with v >= p**2: S(v) -= f(p)*(S(floor(v/p)) - S(p-1)) (f completely multiplicative; f = 1 counts primes, f = id sums them); O(n**(3/4)) time and O(sqrt n) memory; pi(10**5) = 9592, sum of primes <= 10**4 = 5736396; measured inner-loop count grows like n**0.70 between 10**4 and 10**7` |
| 957 | `dda7344f` | `Rule` | `Meissel-Lehmer Prime Counting` | `pi(x) = phi(x,a) + (b+a-2)(b-a+1)/2 - sum_(i=a+1..b) pi(x/p_i) with a = pi(x**(1/3)), b = pi(sqrt x) and Legendre phi(x,k) = phi(x,k-1) - phi(x/p_k,k-1); Lehmer and Lagarias-Miller-Odlyzko reduce the time to O(x**(2/3)) and Deleglise-Rivat to O(x**(2/3)/log**2 x), memory O(x**(1/3)); verified here for x = 10**5 and 10**6` |
| 958 | `9b0a3872` | `Rule` | `Du Jiao Sieve for Totient and Moebius Summatory Functions` | `Phi(n) = sum_(k<=n) phi(k) = n(n+1)/2 - sum_(d=2..n) Phi(floor(n/d)) and M(n) = 1 - sum_(d=2..n) M(floor(n/d)) evaluated over the O(sqrt n) distinct quotients with a sieve up to L = n**(2/3) for small arguments: O(n**(2/3)) time and memory; Phi(10**6) = 303963552392, M(10**6) = 212` |
| 959 | `c8f82d5e` | `Rule` | `Powerful Number Sieve` | `if f = g * h with h supported on powerful numbers (every prime exponent >= 2) and the prefix sums G(y) of g are O(1)-computable, then sum_(k<=n) f(k) = sum_(d powerful <= n) h(d) G(floor(n/d)) in O(sqrt n) time (there are O(sqrt n) powerful numbers <= n); example f = mu**2, g = 1, h(p**2) = -1, h(p**e) = 0 (e >= 3): squarefree count Q(10**5) = 60794` |
| 960 | `5be558e4` | `Rule` | `Faulhaber Sum of Huge n by Lagrange Interpolation` | `S(n) = sum_(k=0..n-1) k**p is a polynomial of degree p+1 in n; from the p+2 values S(0..p+1) (computed by one pass of powers) evaluate at any n in O(p) modular multiplications with prefix/suffix products of (n-i) and factorial inverses (no Bernoulli numbers, no division by n-i); the same trick gives sum_(k<n) k**p x**k as x**n*Q(n) - Q(0) with Q of degree p` |
| 961 | `83b17f3e` | `Rule` | `Factorial Modulo p by Baby-Step Giant-Step` | `n! mod p = prod_(j=0..m-1) g(j*B) * (tail) with g(x) = (x+1)(x+2)...(x+B), B ~ sqrt n, m = floor(n/B); g is a degree-B polynomial whose values at 0, B, 2B, ... are obtained by fast multipoint evaluation (Strassen 1976, Costa-Harvey 2014): O(sqrt n log n) arithmetic operations instead of n, and the same scheme advances any P-recursive sequence by a product of m matrices M(jB) of size r (Chudnovsky-Chudnovsky, Bostan-Gaudry-Schost); naive-evaluation check of the identity below` |
| 962 | `4c8afa05` | `Rule` | `Floor Sum Euclid Descent in Logarithmic Time` | `sum_(i=0..n-1) floor((a*i+b)/m) in O(log m) arithmetic operations by the descent (n,m,a,b) <- (floor((a*n+b)/m), a, m, (a*n+b) mod m) after reducing a, b mod m; generalised versions carry (sum i*floor, sum floor**2) and count lattice points under lines in O(log m); correctness is checked against brute force in the floor-sum chapter` |
| 963 | `b2fa066d` | `Rule` | `Fast Cauchy-Type and Kernel Sums` | `sum_i c_i/(x - x_i) at m points is a Cauchy matrix-vector product: exact evaluation by fast multipoint evaluation of N(x)/D(x) in O((n+m) log**2 (n+m)) operations, approximate (relative accuracy eps) by the Fast Multipole Method in O((n+m) log(1/eps)) operations; see Fast Multipole Method Rules and Kernel Summation Problem (functional-approx catalog)` |


#### P02.C05 Convergence Acceleration of Slowly Convergent and Divergent Sums  (leaves 964..972, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 964 | `6d90f8b0` | `Rule` | `Richardson Extrapolation for Sums in 1/n` | `if S(n) = S + c_1/n + c_2/n**2 + ..., then T_(i,j) = (2**j T_(i,j-1) - T_(i-1,j-1))/(2**j - 1) on n = 2**i eliminates one power per column using one extra partial sum per row; sum 1/k**2: n = 16 error 6.1e-2, after four columns 8e-6 from five partial sums (n = 1, 2, 4, 8, 16); fails when the expansion contains log n or n**(-1/2) terms (use the true exponents)` |
| 965 | `6d077c90` | `Rule` | `Aitken Delta-Squared Process: S'_n = S_n - (S_(n+1) - S_n)**2/(S_(n+2) - 2 S_(n+1) + S_n) is exact for S_n = S + c*r**n (r != 1) and accelerates linear convergence (\|r\| < 1) from order 1 to order > 1; it only halves the error for logarithmic convergence (sum 1/k**2, n = 40: 2.5e-2` | `1.3e-2) and can break down when the denominator vanishes` |
| 966 | `70d1dc8b` | `Rule` | `Wynn Epsilon Algorithm (Shanks Transform)` | `eps_(-1)^(n) = 0, eps_0^(n) = S_n, eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1/(eps_k^(n+1) - eps_k^(n)); the even columns eps_(2k)^(n) = e_k(S_n) are the Shanks transforms and are exact for S_n = S + sum_(j<=k) c_j r_j**n (k exponentials, r_j != 1, distinct) and equal the Pade approximants [n+k/k] of the power series with these partial sums; cost O(m**2) for m partial sums; unstable when columns have nearly equal entries (division by tiny differences)` |
| 967 | `1b62a9cb` | `Rule` | `Levin u-Transform` | `u_k^(n) = sum_(j=0..k) (-1)**j C(k,j) ((beta+n+j)/(beta+n+k))**(k-1) S_(n+j)/omega_(n+j) divided by the same sum with S replaced by 1, omega_m = (beta+m) a_m, beta > 0 (usually 1): the best general method for logarithmically convergent series without sign structure; sum_(k>=1) 1/k**2 with k = 4, 8, 12 gives errors 3e-5, 3e-8, 1e-12 from k + 1 partial sums; amplifies rounding errors roughly like the condition number of the weights (use high precision)` |
| 968 | `c9359bc4` | `Rule` | `Cohen-Villegas-Zagier Acceleration of Alternating Series` | `for sum_(k>=0) (-1)**k a_k with a_k = integral x**k dmu(x) (moment sequence of a positive measure on [0,1]): d = (3+sqrt 8)**n, d = (d + 1/d)/2, b = -1, c = -d, s = 0; for k = 0..n-1: c = b - c, s += c*a_k, b = (k+n)(k-n) b/((k+1/2)(k+1)); result s/d has error at most about 2*(3+sqrt 8)**(-n) = 2*5.828**(-n) times a_0-scale: n = 12 terms give 6.9e-12 for log 2 (a_k = 1/(k+1)); cost O(n) terms, no partial sums stored` |
| 969 | `4244c516` | `Rule` | `Euler Transform and Van Wijngaarden` | `sum (-1)**k a_k = sum_n (-1)**n Delta**n a_0/2**(n+1): averaging successive partial sums repeatedly (Euler) turns geometric rate 1 into rate 1/2 for smooth a_k; the van Wijngaarden variant applies it to the sequence of block sums of a series with sign changes after arbitrary patterns; gain about 0.3 digits per term for analytic a_k, less effective than CVZ (0.77 digits/term) for moment sequences` |
| 970 | `fff05ec6` | `Rule` | `Borel Summation and Optimal Truncation of Divergent Series` | `for sum (-1)**k k! x**k (x > 0) Borel sum B(x) = integral(0..inf) e**(-t)/(1 + x*t) dt = 0.9156333...(x = 0.1); the partial sums approach B until k ~ 1/x, the smallest term is x**(1/x)(1/x)! ~ sqrt(2*pi/x) e**(-1/x) and the error of the best truncation is bounded by that smallest term (for x = 0.1: 1.8e-4 at index 9, smallest term 3.6e-4); Borel-Pade replaces the Borel transform by a Pade approximant to continue past the singularity at t = -1/x` |
| 971 | `7a55d8a5` | `Rule` | `Kummer Transformation` | `subtract a series with known sum and the same asymptotics: sum 1/(k**2+1) = sum (1/(k**2+1) - 1/(k(k+1))) + 1 (telescoping) moves the summand from O(k**-2) to O(k**-3) and the tail after N terms from about 1/N to about 1/(2N**2); the modified series is then accelerated again; verified for N = 100 against the first-order remainder` |
| 972 | `0ceac8c1` | `Rule` | `Shanks-Wynn Versus Levin Versus Richardson Selection Rule` | `linear convergence (\|r\| < 1): Wynn epsilon / Aitken, exact for finite exponential models; alternating with moment structure: CVZ (rate 0.77 digits per term); logarithmic a_k ~ k**-s with unknown s: Levin u (works without knowing s), with known expansion exponents: Richardson on n = 2**i; divergent factorial: Borel/Pade; see Acceleration - Levin Transformations and Wynn epsilon algorithm in the series catalog for definitions` |


#### P02.C06 Numerically Stable and Exact Evaluation of Sums  (leaves 973..982, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 973 | `0c51c63a` | `Rule` | `Floating-Point Summation Error Bounds` | `recursive summation: \|fl(sum) - sum\| <= (n-1)*u*sum\|x_i\| + O(u**2); pairwise (cascade) summation: <= ceil(log2 n)*u*sum\|x_i\|; Kahan compensated: <= (2u + O(n*u**2))*sum\|x_i\|; Ogita-Rump-Oishi Sum_K (K-fold): relative error <= u + gamma_(n-1)**K * cond (result as if computed in K-fold precision); u = 2**-53 for binary64; ordering by increasing magnitude minimises the recursive bound for same-sign terms` |
| 974 | `bed99d4e` | `Rule` | `Kahan Versus Neumaier Compensation` | `Kahan (c <- (t - s) - y) assumes \|s\| >= \|y\| and fails when a term exceeds the running sum: kahan([1.0, 1e100, 1.0, -1e100]) = 0.0 while the true sum is 2.0; Neumaier/Babuska branches on \|s\| >= \|x\| and returns 2.0; Klein 2006 adds a second compensation level` |
| 975 | `928d9d7e` | `Rule` | `Error-Free Transformation TwoSum` | `TwoSum(a,b): s = a+b, bb = s-a, e = (a-(s-bb)) + (b-bb) gives s + e = a + b exactly in binary floating point with round-to-nearest, no overflow, 6 flops and no case split; FastTwoSum(a,b) (s = a+b, z = s-a, e = b-z) is exact only if \|a\| >= \|b\| (or exponent condition): FastTwoSum(1.0, 1e100) returns e = 0.0 although the exact error is 1.0` |
| 976 | `a4d39ba2` | `Rule` | `Error-Free Transformation TwoProduct` | `p = x*y, e = fma(x, y, -p) gives p + e = x*y exactly (barring underflow); without FMA Dekker/Veltkamp splitting with the constant 2**27 + 1 needs 17 flops; used by compensated dot products and Horner (Dot2, CompHorner) giving results as accurate as double-double precision` |
| 977 | `858fd6a0` | `Rule` | `Exact Rounded Summation (Shewchuk fsum)` | `math.fsum maintains a list of non-overlapping partial sums (Shewchuk adaptive expansions) and returns the correctly rounded sum of the exact real values, independent of order, in O(n) typical time; it equals float(sum of Fractions) in every tested case below, while the CPython (3.12+) built-in sum applies Neumaier compensation to floats and gives sum([0.1]*10) = 1.0 whereas naive recursive summation gives 0.9999999999999999` |
| 978 | `425a4a5b` | `Rule` | `Long Accumulator and Reproducible Summation` | `a Kulisch long accumulator holds every binary64 product exactly in about 4300 bits plus carry guard bits, giving order-independent exact sums at one shift-add per term; ReproBLAS (Demmel-Nguyen) pre-rounds to a few fixed bins (binned summation) obtaining bitwise reproducibility across orderings and processor counts with error about n*2**(-W) times the maximum term` |
| 979 | `c72ec50a` | `Rule` | `Sorting Order for Positive Terms` | `for positive terms the recursive-summation error is minimised by summing in increasing order and maximised in decreasing order: sum 1/k**2, k = 1..10**6 forward (decreasing terms) has larger error than backward summation measured against fsum` |
| 980 | `f925c0cf` | `Rule` | `Cancellation-Free Reformulations of Oscillating Sums` | `sum_(k=0..n) (-1)**k C(n,k)/(k+x) suffers terms of size 2**n/sqrt(n) against a result near n!/(x(x+1)...(x+n)): evaluate the closed form instead; sum_(k>=0) (-x)**k/k! for x = 30: evaluate 1/sum x**k/k! to avoid the 1e12-size cancellation; both verified below` |
| 981 | `37a89391` | `Rule` | `Log-Sum-Exp` | `log sum_i e**(a_i) = m + log sum_i e**(a_i - m) with m = max a_i: no overflow (all exponents <= 0) and full relative accuracy of the logarithm; the plain evaluation overflows for a_i > 709.78 in binary64 (a = (800, 800) gives inf instead of 800 + log 2 = 800.6931...)` |
| 982 | `81930aed` | `Rule` | `Backward-Error and Condition Certificate for Floating Sums` | `the computed recursive sum equals sum x_i (1 + delta_i) with \|delta_i\| <= gamma_(n-1) = (n-1)u/(1-(n-1)u): it is the exact sum of perturbed data, so the forward error is cond * gamma_(n-1); a posteriori certificate: compute with TwoSum the exact error terms and add them, giving a result with error bound u*\|s\| + gamma_(n-1)**2 * sum\|x_i\|` |


#### P02.C07 Probabilistic and Monte Carlo Estimation of Huge Sums  (leaves 983..991, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 983 | `8cf010b7` | `Rule` | `Importance Sampling Estimator of a Sum` | `for S = sum_(k in Omega) f(k) draw K with probability p(K) > 0 wherever f != 0 and use f(K)/p(K): unbiased with variance sum_k f(k)**2/p(k) - S**2; the minimiser for f >= 0 is p = f/S (zero variance, requires S); for f(k) = 1/k**2 on 1..N the choice p ~ 1/k**1.5 beats uniform sampling by the exact ratio shown by the check` |
| 984 | `607b8260` | `Rule` | `Stratified and Control-Variate Variance Reduction for Sums` | `splitting the index set into strata with n_h samples each gives variance sum_h W_h**2 sigma_h**2/n_h, minimised by Neyman allocation n_h ~ W_h sigma_h; a control variate g with known sum and correlation rho to f reduces the variance by the factor 1 - rho**2; antithetic pairing helps when f is monotone in a uniform variable` |
| 985 | `f23be07d` | `Rule` | `Randomized Truncation (Russian Roulette) for Infinite Series` | `for sum_(k>=1) a_k draw K >= 1 with survival P(K >= k) = w_k (w_1 = 1, decreasing) and use sum_(k<=K) a_k/w_k: unbiased, variance finite iff sum_k a_k**2/w_k < inf (needs a_k**2 summable against 1/w_k: geometric w_k = q**(k-1) works only if a_k decays faster than q**(k/2)); verified exactly for a finite truncation of sum 1/k**2 with q = 0.9` |
| 986 | `9cf6d8bb` | `Rule` | `AMS Second-Moment Sketch` | `for a frequency vector f with F_2 = sum f_i**2, F_4 = sum f_i**4 and independent random signs eps_i: Z = sum_i eps_i f_i has E[Z**2] = F_2 and Var[Z**2] = 2(F_2**2 - F_4) <= 2 F_2**2, so averaging O(1/eps**2) copies and median-of-means over O(log 1/delta) groups estimates F_2 within 1 +- eps with probability 1 - delta in O(log n) words (Alon-Matias-Szegedy 1996)` |
| 987 | `e1b02e2f` | `Rule` | `Hutchinson Trace Estimator` | `tr(A) = sum_i a_ii is the sum of a huge diagonal available only through products A z: with Rademacher z, E[z^T A z] = tr(A) and Var = 2 sum_(i != j) a_ij**2 for symmetric A (Gaussian z: 2 \|\|A\|\|_F**2); N probes reduce the standard deviation as 1/sqrt(N); Hutch++ (Meyer-Musco-Musco-Woodruff 2021) reaches relative error eps with O(1/eps) matrix-vector products instead of O(1/eps**2)` |
| 988 | `1ec1bb12` | `Rule` | `Horvitz-Thompson Estimator under Poisson Sampling` | `include item i independently with probability pi_i: sum_(i in S) f_i/pi_i is unbiased for sum_i f_i with variance sum_i f_i**2 (1 - pi_i)/pi_i; choosing pi_i proportional to \|f_i\| (probability-proportional-to-size, capped at 1) minimises the variance for a fixed expected sample size` |
| 989 | `f1f271c7` | `Rule` | `Karp-Luby Estimator for Unions (DNF Counting)` | `to estimate \|A_1 U ... U A_m\| with known \|A_i\| and uniform sampling and membership tests inside each A_i: pick i with probability \|A_i\|/sum\|A_j\|, a uniform x in A_i, and return sum\|A_j\| / c(x) with c(x) = #{j: x in A_j}; this is unbiased with relative variance at most m - 1 (FPRAS, Karp-Luby-Madras 1989)` |
| 990 | `034845bf` | `Rule` | `Sample Size for a Hoeffding Confidence Interval on a Mean of Bounded Terms` | `for N i.i.d. samples of a variable in [a,b] the sample mean deviates from the true mean by more than eps with probability at most 2*exp(-2 N eps**2/(b-a)**2), so N >= (b-a)**2 ln(2/delta)/(2 eps**2) suffices; scaling the mean by the number of terms converts it to an interval for the huge sum; Bernstein bounds use the variance and are tighter for small variance` |
| 991 | `ff04f0b5` | `Rule` | `Quasi-Monte Carlo and Multilevel Estimation of Sums` | `low-discrepancy points (Sobol, Halton, rank-1 lattices) estimate sums over [0,1]**s-indexed families with error O((log N)**s/N) for functions of bounded Hardy-Krause variation (Koksma-Hlawka) versus O(N**(-1/2)) for plain Monte Carlo; multilevel Monte Carlo telescopes E[P_L] = E[P_0] + sum_l E[P_l - P_(l-1)] and reduces cost from O(eps**-3) to O(eps**-2) when level variances decay faster than level costs grow (Giles 2008)` |


#### P02.C08 Approximation by Simpler Terms and Certification  (leaves 992..996, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 992 | `abacd0e9` | `Rule` | `Exponential-Sum Replacement of a Summand` | `approximate a_k on the index range by sum_j c_j r_j**k (Prony, matrix pencil or ESPRIT; see Prony Method (1795) and Exponential Sum Model in the functional-approx catalog) and sum each geometric term exactly, sum_(k=0..n-1) a_k ~ sum_j c_j (r_j**n - 1)/(r_j - 1); exact when a_k is a sum of m exponentials and 2m terms are used (checked below with m = 2)` |
| 993 | `959c72b8` | `Rule` | `Polynomial and Rational Surrogate Summands` | `replace a smooth a_k on a block by its interpolation polynomial (Chebyshev nodes; see the functional-approx rational and spline parts) and sum that polynomial exactly by Faulhaber/Bernoulli polynomials; for a rational a_k use a Pade approximant (Pade Approximant Definition) and Abramov summation; the block error is the interpolation error times the block length, and a posteriori control compares two block sizes` |
| 994 | `776c0efa` | `Rule` | `Poisson Summation as Sampling Relation` | `h*sum_(n in Z) f(n*h) = integral f exactly when f-hat vanishes outside (-1/h, 1/h) (band-limited f; see Poisson Summation Sampling Relation in the functional-approx catalog); example f = sinc**2 with h = 1/2: (1/2) sum_n sinc(n/2)**2 = integral sinc**2 = 1` |
| 995 | `f9ed279b` | `Rule` | `Two-Method Comparison Certificate` | `compute the sum by two independent methods whose error laws differ (for example Euler-Maclaurin with p and p+1 correction terms, or Richardson at n and 2n); accept when they agree to the requested tolerance and the difference is below the difference of the error bounds; for floating sums compare Kahan/pairwise against fsum` |
| 996 | `d34e1043` | `Rule` | `Interval and Certificate-Based Verification of Closed Forms` | `a claimed antidifference S(k) is verified by the finite check S(k+1) - S(k) = t(k) as an identity of rational functions (for hypergeometric terms: the key equation of Gosper), and a Zeilberger recurrence by checking the certificate equation sum_j a_j F(n+j,k) = G(n,k+1) - G(n,k) divided by F(n,k) as a rational-function identity; both are finite computations in Q(n,k) and constitute proofs, unlike numerical agreement for n < N` |


#### P02.C09 Prefix Sums, Parallel and Exact Aggregation of Many Terms  (leaves 997..1004, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 997 | `566cfaa1` | `Rule` | `Fenwick Tree (Binary Indexed Tree)` | `maintains prefix sums of a mutable array in O(log n) per point update and O(log n) per prefix query with n words (node i stores the sum over (i - lowbit(i), i]); range sum = prefix(r) - prefix(l-1); verified against recomputation after random updates` |
| 998 | `a37b2eb7` | `Rule` | `Blelloch Work-Efficient Parallel Prefix Sum` | `exclusive scan in two sweeps over a binary tree: up-sweep (reduce) a[i] += a[i-d] for d = 1, 2, 4, ..., then set the last element to 0 and down-sweep swapping and adding; work O(n) (2(n-1) additions), depth 2*log2 n, versus Hillis-Steele with work O(n log n) and depth log2 n; requires an associative operator (floating-point addition is only approximately associative: results depend on the tree shape)` |
| 999 | `8b682066` | `Rule` | `Summed-Area Table (2-D Prefix Sums)` | `S[i][j] = sum_(a<i, b<j) A[a][b] built in O(RC); any rectangle sum is S[r2][c2] - S[r1][c2] - S[r2][c1] + S[r1][c1] in O(1) (inclusion-exclusion); d-dimensional version uses 2**d terms per query; integral images in vision and 2-D range sums in databases` |
| 1000 | `356d6a73` | `Rule` | `Compensated Tree Reduction of Partial Sums` | `merge (sum, error) pairs with TwoSum instead of plain addition in a parallel reduction: each thread keeps (s, c) with s + c equal to the exact partial sum up to rounding in c, pairs are combined by TwoSum(s1, s2) with the errors added; the result is independent of the tree shape up to O(u**2 * cond) and removes the log2(p)*u*sum\|x\| dependence of plain tree reduction` |
| 1001 | `b3bfb2e1` | `Rule` | `Subset-Sum Counting by Meet in the Middle` | `the number of subsets of {a_1..a_n} with sum t costs O(n*sum a_i) time and memory by dynamic programming (pseudo-polynomial) while meet in the middle enumerates the 2**(n/2) subset sums of each half and combines them by sorting and two pointers in O(2**(n/2) n) time (Horowitz-Sahni); the coefficient [x**t] prod (1 + x**a_i) can also be extracted by FFT products in O((sum a) log(sum a))` |
| 1002 | `b0db8807` | `Rule` | `Rational Reconstruction for Huge Rational Sums` | `to obtain a sum of rationals whose numerator and denominator are huge, compute it modulo several primes (all arithmetic in a word), combine by the Chinese remainder theorem to u mod m and recover a/b by the half-extended Euclid algorithm (Wang) whenever 2*\|a\|*b < m: cost proportional to the number of primes times the number of terms, with no big-integer intermediate swell; check: H_60 reconstructed from residues modulo about 200 bits of primes` |
| 1003 | `f05d0eac` | `Rule` | `Taylor-Jet Derivatives for Euler-Maclaurin Corrections` | `the odd derivatives f**(2j-1)(N) needed for the Euler-Maclaurin tail for all j <= p come from one forward Taylor-arithmetic evaluation of f at N truncated at order 2p (cost O(p**2) per elementary operation, O(p log p) with FFT products) instead of p symbolic differentiations; for f(x) = 1/x**s the jets are closed: f**(m)(N) = (-1)**m s(s+1)...(s+m-1) N**(-s-m)` |
| 1004 | `b52afc04` | `Rule` | `Exact Rational Arithmetic Inside Extrapolation` | `Richardson and Wynn epsilon performed in exact rational arithmetic on exact partial sums have no cancellation error: the only error is the extrapolation truncation, but the size of numerators grows like the number of terms times the digits per term, so use it only with modest N (here N = 16 partial sums of sum 1/k**2); floating-point epsilon tables lose digits roughly as the table order times log10 of the condition of the transform` |


#### P02.C10 Further Fallback Methods: Contour Forms, Oscillatory Sums, Scaling and Extended-Precision Accumulation  (leaves 1005..1019, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1005 | `c91d6e33` | `Rule` | `Residue Form of Sums over Z` | `sum_(k in Z) f(k) = -sum of residues of pi*cot(pi*z) f(z) at the poles of f when the contour at infinity vanishes; example sum_(k in Z) 1/(k**2 + a**2) = (pi/a) coth(pi*a) (a > 0) turns a slowly convergent sum into an elementary closed form (Mittag-Leffler / Euler); checked at a = 1.3 against 10**5 symmetric terms` |
| 1006 | `172270bd` | `Rule` | `Geometric Tail Bound for Hypergeometric Series` | `if rho_N = sup_(k>=N) t(k+1)/t(k) < 1 for a positive term then sum_(k>N) t(k) <= t(N+1)/(1 - rho_(N+1)); for e = sum 1/k! the ratio is 1/(k+1) so the tail after N terms is <= 1/((N+1)! (1 - 1/(N+2))) = (N+2)/((N+1)(N+1)!)` |
| 1007 | `27eee02c` | `Rule` | `Wynn Rho Algorithm for Logarithmic Convergence` | `rho_(-1)^(n) = 0, rho_0^(n) = S_n, rho_(k+1)^(n) = rho_(k-1)^(n+1) + (x_(n+k+1) - x_n)/(rho_k^(n+1) - rho_k^(n)) with x_n = n (or the interpolation abscissae); accelerates S_n = S + c/n**p + ... where epsilon fails; sum 1/k**2 with 12 partial sums: even-column rho gains about 3 digits over the last partial sum` |
| 1008 | `8a00f729` | `Rule` | `Kuzmin-Landau Bound for Exponential Sums` | `for real alpha with distance \|\|alpha\|\| to the nearest integer: \|sum_(n=1..N) e**(2*pi*i*alpha*n)\| = \|sin(pi*N*alpha)/sin(pi*alpha)\| <= 1/(2\|\|alpha\|\|) (linear phase); Kuzmin-Landau extends the bound 1/(2*delta)... to monotone f' with \|\|f'\|\| >= delta, and van der Corput gives (b-a) lambda_2**(1/2) + lambda_2**(-1/2) for lambda_2 <= \|f''\| <= h*lambda_2: cancellation estimates for oscillatory sums without evaluating them` |
| 1009 | `84859485` | `Rule` | `Blue-Style Scaled Sum of Squares` | `sum x_i**2 overflows or underflows in binary64 for \|x_i\| > 1e154 or < 1e-162 although the result is representable after scaling: accumulate with a running scale s = max\|x_i\| (or three accumulators for large, medium and small magnitudes, Blue 1978) and return s*sqrt(sum (x_i/s)**2); naive hypot of [1e200, 1e200] overflows to inf, the scaled version gives 1.414213562373095e200` |
| 1010 | `e3e1799e` | `Rule` | `Compensated Horner Evaluation` | `Horner with TwoProduct and TwoSum error terms accumulated in a correction polynomial returns the result with relative error u + gamma_(2n)**2 cond(p,x) (as if computed in doubled precision) in about 11n flops (Graillat-Langlois-Louvet 2009); for (x-1)**8 expanded near x = 1.0003 plain Horner loses all digits while the compensated value agrees with the exact rational evaluation` |
| 1011 | `2b7183fd` | `Rule` | `Double-Double Accumulation` | `keep the running sum as an unevaluated pair (hi, lo) and add a double x by TwoSum(hi, x), lo += error, FastTwoSum renormalisation: a 2-word accumulator with unit roundoff about 2**-104 at 10-20 flops per term; error bound about 2*u**2*sum\|x_i\| + O(n*u**3), so n < 1e8 terms keep full double accuracy of the result even for cond up to 1e30` |
| 1012 | `fe61482d` | `Rule` | `Stable Geometric Sum Near the Singular Ratio` | `sum_(k=0..n-1) x**k = (x**n - 1)/(x - 1) suffers cancellation for x near 1: write x = 1 + d and evaluate expm1(n*log1p(d))/d (relative error O(u n)); at d = 1e-12, n = 10**6 the naive quotient has relative error about 1e-4 while the expm1 form agrees with the exact rational value to 1e-15` |
| 1013 | `57c34718` | `Rule` | `Euler Continued Fraction of a Series` | `a_0 + a_0 a_1 + a_0 a_1 a_2 + ... = a_0/(1 - a_1/(1 + a_1 - a_2/(1 + a_2 - a_3/(1 + a_3 - ...)))) (Euler): the n-th convergent equals the n-th partial sum identically, so the continued fraction is the same sequence evaluated by a different recurrence whose tails can be handled by backward evaluation; checked as an identity of the convergents for a_k = 1/k (the series for e)` |
| 1014 | `46dc85ea` | `Rule` | `Smoothed Summation with Rapidly Decaying Cutoffs` | `replacing sum_(n<=N) a_n by sum_n a_n w(n/N) with a C**infinity cutoff w (w = 1 on [0,1-eps], 0 beyond 1) removes the O(1) boundary oscillation of sharp truncation: by Poisson summation or Mellin inversion the error against the analytic continuation of the Dirichlet series is O(N**(-A)) for every A when w-hat decays rapidly (Rubinstein 2005, smoothed L-function evaluation; Gaussian weights give errors e**(-pi*delta**2) type); sharp truncation of an alternating series, by contrast, has error of order the first omitted term` |
| 1015 | `fe285adb` | `Rule` | `Levin t, u, v and Sidi d Transforms` | `Levin t uses omega_n = a_n, u uses (n+beta) a_n, v uses a_n a_(n+1)/(a_n - a_(n+1)); Sidi d(1)-transform and W-transform handle alternating or oscillatory series with unknown asymptotic behaviour of the terms; t suits alternating series, u logarithmic non-alternating, v mixed; implemented with the recursive W-algorithm in O(n) per estimate (Sidi 2003)` |
| 1016 | `f7331771` | `Rule` | `Ball-Arithmetic Accumulation Widths` | `summing n balls (midpoint, radius) with rounded-up radius arithmetic gives an enclosing ball of radius at most (n - 1) u sum\|m_i\| + sum r_i (rigorous, independent of the order of operations) and the midpoint error bound is the same; combining with an a priori tail bound (geometric or integral) yields certified enclosures of infinite series; used by Arb for nsum and hypergeometric series` |
| 1017 | `30958639` | `Rule` | `Stochastic Rounding in Long Summations` | `stochastic rounding (round up or down with probability proportional to the distance) makes the accumulated rounding error a martingale: the expected forward error of n recursive additions is zero and its standard deviation grows as O(sqrt(n) u) instead of the worst case O(n u) of round-to-nearest, with high-probability bound O(sqrt(n log(1/delta)) u) (Connolly-Higham-Mary 2021); relevant for low-precision (fp16, bf16) accumulators` |
| 1018 | `64c4387b` | `Rule` | `Miller Backward Recurrence for Minimal Solutions` | `when the terms of a sum are values of a minimal solution of a three-term recurrence (Bessel function ratios, hypergeometric contiguous families), forward recurrence amplifies errors by the dominant solution; start the backward recurrence at N >> n from arbitrary values and normalise by a known sum such as 1 = J_0 + 2 sum J_(2k) (Miller 1952, Gautschi 1967); error decays like the ratio of minimal to dominant solution` |
| 1019 | `240c24a0` | `Rule` | `Overflow-Safe Weighted Sums with Exponent Tracking` | `for terms of enormous dynamic range store each term as (mantissa, binary exponent) and add with exponent alignment (frexp/ldexp), or work in log space with log-sum-exp; the length of the exponent range, not the mantissa, bounds feasibility: binary64 holds 2098 binary orders of magnitude so sums of products of thousands of probabilities need log-space accumulation` |


# 17. REGENERATION
Rebuild `.vdsum` from `discrete-summation.md` whenever the embedded SHA-256 (§16.3) changes.
