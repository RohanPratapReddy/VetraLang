# FACTOR-EXPAND TREE CONTAINER — `FactorExpandTree` (`$std::tree::factor_expand`) : A FROZEN POLYNOMIAL & ALGEBRAIC MANIPULATION TREE OVER `factor-expand.md`

- **NOTE**: New **sub-namespace member** `$std::tree::factor_expand` of the **`std-graph-tree`** package (`$default` scope), part of the `adv-math-calc` tree suite.
- **NOTE**: Its leaves are **exactly the 1487 entries** of [`factor-expand.md`](./factor-expand.md) (1209 table rows + 278 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a polynomial or rational algebraic expression over C, R, Q, Z, F_p, or R[x_1..x_n], how does it expand, factor, normalize, divide, or reduce to canonical/Groebner form?"*

```mermaid
flowchart LR
    CAT["factor-expand.md<br/>(1487 entries)"] --> BLD["FactorExpandTreeBuilder"] --> BIN[".vfex (mmap, CRC32C)"] --> TREE["FactorExpandTree"] --> EMIT["PolyAlgebraEmitter / GroebnerNormalizer"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **7 Parts**, **47 Chapters**, **98 Groups**, **1487 Leaves** (278 rules + 1209 rows), **153 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **25006 B (~24.4 KiB)**; Cold (Tier 4) = 16N: 23792 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: FactorExpandKind : u8 { BinomialMultinomial = 0, ClassicalFactorIdentity = 1, CyclotomicSymmetric = 2, DivisionGCD = 3, FiniteFieldFactor = 4, MultivariateGroebner = 5, FastPolyFFT = 6, PadeRational = 7 }
$struct: FactorExpandLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: FactorExpandBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: FactorExpandLeafCold { u32 lhs_str_off; u32 rhs_str_off; u32 source_line; u16 flags; u8 domain_tag; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, EMISSION & `.vfex` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`FactorExpandEpochGuard`); `.vfex` magic `"VFEX"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8281..E8288`)
```vetra
$struct: $state_fextree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_fextree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_fextree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_fextree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_fextree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_fextree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_fextree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "factor_expand_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_fextree_empty;
    $transition: ($from <- &$state_fextree_empty,          $to <- &$state_fextree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_fextree_ingesting; }
    $transition: ($from <- &$state_fextree_ingesting,      $to <- &$state_fextree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_fextree_canonicalizing; }
    $transition: ($from <- &$state_fextree_canonicalizing, $to <- &$state_fextree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_fextree_phf_building; }
    $transition: ($from <- &$state_fextree_phf_building,   $to <- &$state_fextree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_fextree_frozen_ready; }
    $transition: ($from <- &$state_fextree_empty,          $to <- &$state_fextree_mmap_readonly,  $guard <- (bin_opened == true))             { $current_state <- &$state_fextree_mmap_readonly; }
    $transition: ($from <- &$state_fextree_mmap_readonly,  $to <- &$state_fextree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_fextree_corrupted; }
}
$struct: FactorExpandRuleNotFound        { u32 code <- 8281u; str error_id <- "E8281"; str head; str message; }
$struct: FactorExpandDomainViolation     { u32 code <- 8282u; str error_id <- "E8282"; u32 leaf; str detail; str message; }
$struct: FactorExpandCatalogCorruptError { u32 code <- 8288u; str error_id <- "E8288"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, FactorExpandKind },
    $struct: { FactorExpandLeafHot, FactorExpandBranchRecord, FactorExpandLeafCold,
               $state_fextree_empty, $state_fextree_ingesting, $state_fextree_canonicalizing, $state_fextree_phf_building, $state_fextree_frozen_ready, $state_fextree_mmap_readonly, $state_fextree_corrupted,
               FactorExpandRuleNotFound, FactorExpandDomainViolation, FactorExpandCatalogCorruptError },
    $stmac:  { factor_expand_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`partial-fractions.md`](../../partial-fractions/partial-fractions.md), [`solve.md`](../solve/solve.md), [`factor-expand.md`](./factor-expand.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (Expansion Theorems, Classical Factorizations, Division, GCD, Cyclotomic & Symmetric)** | 0 | 26 | 26 |
| P01.C01 | Core Algebraic Expansion & Factorization Theorems | 0 | 10 | 10 |
| P01.C02 | Factor & Expand Table | 10 | 26 | 16 |
| **P02** | **MULTIVARIATE GROEBNER BASES, LLL FACTORING, FAST FFT POLYNOMIAL ARITHMETIC & PADE** | 26 | 37 | 11 |
| P02.C01 | Advanced Symbolic & Algebraic Theorems | 26 | 31 | 5 |
| P02.C02 | Advanced Factor & Expand Table | 31 | 37 | 6 |
| **P03** | **BINOMIAL, MULTINOMIAL, CLASSICAL IDENTITIES, SYMMETRIC FUNCTIONS, VIETA & DISCRIMINANTS** | 37 | 257 | 220 |
| P03.C01 | Core Rules | 37 | 58 | 21 |
| P03.C02 | Binomial & Multinomial Expansion Table | 58 | 119 | 61 |
| P03.C03 | Classical Algebraic Identities Table | 119 | 166 | 47 |
| P03.C04 | Symmetric Polynomials, Vieta & Newton Identities Table | 166 | 216 | 50 |
| P03.C05 | Discriminants, Resultants & Inequality Identities Table | 216 | 257 | 41 |
| **P04** | **FACTORING TECHNIQUES, IRREDUCIBILITY CRITERIA, CYCLOTOMIC STRUCTURE & FACTORIZATION OVER Q, R, C, GAUSSIAN AND EISENSTEIN INTEGERS AND FINITE FIELDS** | 257 | 512 | 255 |
| P04.C01 | Core Rules | 257 | 296 | 39 |
| P04.C02 | Factoring Techniques & Irreducibility Table | 296 | 359 | 63 |
| P04.C03 | Finite Field Factorization Table | 359 | 477 | 118 |
| P04.C04 | Factorization over Q, R, C, Z[i] and Z[omega] Table | 477 | 512 | 35 |
| **P05** | **CYCLOTOMIC TABLES, POWER-SUM AND POWER-DIFFERENCE FACTORIZATIONS, SPECIAL POLYNOMIAL FAMILIES (CHEBYSHEV, DICKSON, FIBONACCI, LUCAS) & CUBIC/QUARTIC RESOLVENT FACTORIZATIONS** | 512 | 706 | 194 |
| P05.C01 | Core Rules | 512 | 521 | 9 |
| P05.C02 | Cyclotomic Polynomial Table | 521 | 627 | 106 |
| P05.C03 | Orthogonal & Recurrent Polynomial Factorization Table | 627 | 706 | 79 |
| **P06** | **TRIGONOMETRIC, HYPERBOLIC & EXPONENTIAL EXPANSIONS, MULTIPLE-ANGLE FORMULAS, SUMS/PRODUCTS, INFINITE PRODUCTS & COMPLEX EXPANSIONS** | 706 | 1035 | 329 |
| P06.C01 | Core Rules | 706 | 720 | 14 |
| P06.C02 | Trigonometric Addition, Multiple-Angle & Half-Angle Table | 720 | 864 | 144 |
| P06.C03 | Hyperbolic & Exponential Expansion Table | 864 | 947 | 83 |
| P06.C04 | Complex Number Expansion Table | 947 | 977 | 30 |
| P06.C05 | Infinite Product, Gamma Function & q-Series Factorization Table | 977 | 1035 | 58 |
| **P07** | **RADICALS, OPERATOR & MATRIX EXPANSIONS, NONCOMMUTATIVE ALGEBRA, EXPANSION ALGORITHMS, IDEALS & GROEBNER BASES, GENERATING FUNCTIONS, INTEGER FACTORING & CANONICAL FORMS** | 1035 | 1487 | 452 |
| P07.C01 | Core Rules | 1035 | 1058 | 23 |
| P07.C02 | Radical Denesting & Rationalization Table | 1058 | 1097 | 39 |
| P07.C03 | Operator, Matrix & Noncommutative Expansion Table | 1097 | 1139 | 42 |
| P07.C04 | Polynomial Multiplication, Evaluation & Interpolation Algorithm Table | 1139 | 1182 | 43 |
| P07.C05 | Ideals, Groebner Bases & Primary Decomposition Table | 1182 | 1212 | 30 |
| P07.C06 | Noncommutative & Free Algebra Expansion Table | 1212 | 1228 | 16 |
| P07.C07 | Generating Function & Series Expansion Table | 1228 | 1258 | 30 |
| P07.C08 | Integer Factoring & Number-Theoretic Algorithm Table | 1258 | 1303 | 45 |
| P07.C09 | Canonical Forms, Identity Testing & Numerical Verification Table | 1303 | 1331 | 28 |
| P07.C10 | Diagnosis for factor and expand fallbacks | 1331 | 1336 | 5 |
| P07.C11 | Univariate factoring over finite fields and Z | 1336 | 1344 | 8 |
| P07.C12 | Factoring over Z and Q | 1344 | 1355 | 11 |
| P07.C13 | Sparse and multivariate factoring | 1355 | 1367 | 12 |
| P07.C14 | Numerical factoring | 1367 | 1376 | 9 |
| P07.C15 | Fast multiplication of polynomials and integers | 1376 | 1393 | 17 |
| P07.C16 | Expansion of large products and powers | 1393 | 1407 | 14 |
| P07.C17 | Evaluation and interpolation, floating-point choices | 1407 | 1419 | 12 |
| P07.C18 | Interval, ball arithmetic and validated expansion | 1419 | 1426 | 7 |
| P07.C19 | Probabilistic identity testing and verification | 1426 | 1433 | 7 |
| P07.C20 | Black-box polynomial arithmetic | 1433 | 1437 | 4 |
| P07.C21 | Univariate polynomial arithmetic constants | 1437 | 1442 | 5 |
| P07.C22 | Ostrowski, Newton polygon and irreducibility screening | 1442 | 1452 | 10 |
| P07.C23 | Expansions in alternative representations | 1452 | 1459 | 7 |
| P07.C24 | Number-theoretic and symbolic fallbacks | 1459 | 1464 | 5 |
| P07.C25 | Diagnostics and comparison | 1464 | 1471 | 7 |
| P07.C26 | More specialised kernels and bounds | 1471 | 1487 | 16 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `factor-expand.md`, 1715 lines, SHA-256 `c7a03880969dde3d6c69c5b9e79a4f8bea381f195328c20206fea62c5ebd2463` |
| Table rows parsed | 1209 |
| Rule lines parsed | 278 |
| **Leaves emitted below** | **1487** |
| Source pipe-lines accounted for | 1326 = 1209 rows + 278 rule rows + 23 header rows + 23 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1487 of 1487 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (Expansion Theorems, Classical Factorizations, Division, GCD, Cyclotomic & Symmetric)  (leaves 0..25)


#### P01.C01 Core Algebraic Expansion & Factorization Theorems  (leaves 0..9, 10 leaves)

> Scope: Exhaustive catalog of polynomial and algebraic manipulation (factoring and expanding): binomial/multinomial theorems and coefficient tables, Pascal/Vandermonde/hockey-stick identities, classical identities (difference of squares, sums and differences of n-th powers, Sophie Germain, Lagrange/Brahmagupta/Euler four-square products, a**3 + b**3 + c**3 - 3abc), Newton-Girard identities, Vieta, symmetric-function bases and Schur functions, discriminants and resultants, Schur/Muirhead/AM-GM, Horner/Euclidean division, polynomial GCD & square-free decomposition (Yun), factorization techniques and irreducibility criteria (Gauss, Eisenstein, Perron, Cohn, Capelli, Dumas, reduction mod p, Kronecker, Hensel lifting), factorization over C, R, Q (Eisenstein), Z (Zassenhaus/LLL/van Hoeij), Z[i], Z[omega] and F_q (Berlekamp, distinct-degree, Cantor-Zassenhaus), cyclotomic polynomials Phi_n (n <= 30) and x**n - 1 = prod Phi_d, special families (Chebyshev, Dickson, Fibonacci, Lucas, cubic/quartic resolvents), trigonometric, hyperbolic and exponential expansions (multiple-angle, product-to-sum, power reduction, half-angle, De Moivre/Euler), infinite products (sine/cosine/Gamma/zeta/q-series, Jacobi triple product), logarithm and exponent laws, radical denesting and rationalization, complex-number expansions, commutator/BCH/Zassenhaus/q-binomial and operator expansions, free-algebra/shuffle/Lie expansions, Karatsuba/Toom/FFT/NTT/Schonhage-Strassen multiplication and evaluation/interpolation, multivariate Groebner bases, ideals and primary decomposition, generating-function and Lagrange-inversion expansions, integer factoring (trial division, Fermat, Pollard rho and p-1, ECM, quadratic sieve, NFS, smooth numbers), canonical forms, identity testing, Pade approximants and numerical stability of expanded forms.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `feccf8f6` | `Rule` | `Distributive & FOIL Expansion` | `(sum a_i)*(sum b_j) = sum_(i,j) a_i*b_j` |
| 1 | `716bb01c` | `Rule` | `Binomial Theorem` | `(x + y)**n = sum_(k=0..n) C(n, k) * x**(n-k) * y**k (generalizes to negative/fractional n via C(alpha, k))` |
| 2 | `cea99556` | `Rule` | `Multinomial Theorem` | `(x_1 + ... + x_m)**n = sum_(k_1+...+k_m=n) (n! / (k_1!*...*k_m!)) * prod x_i**(k_i)` |
| 3 | `01753aed` | `Rule` | `Polynomial Remainder & Factor Theorem` | `P(x) mod (x - a) = P(a); (x - a) \| P(x) <=> P(a) = 0` |
| 4 | `a8d648f2` | `Rule` | `Euclidean Polynomial Division` | `A(x) = Q(x)*B(x) + R(x) with deg(R) < deg(B) over field K` |
| 5 | `870adf9d` | `Rule` | `Unique Factorization Domain (UFD)` | `K[x] and Z[x] factor uniquely into irreducibles up to units` |
| 6 | `9cc6d599` | `Rule` | `Eisenstein's Irreducibility Criterion` | `prime p divides a_0..a_(n-1), p nmid a_n, p**2 nmid a_0 => P(x) irreducible in Q[x]` |
| 7 | `c7475b64` | `Rule` | `Factorization over C vs R` | `C[x] splits into linear factors (x - r_i); R[x] splits into linear + irreducible quadratics (x**2 + p*x + q, p**2 < 4*q)` |
| 8 | `28f8e3bc` | `Rule` | `Yun's Square-Free Factorization` | `P = prod_(k>=1) P_k**k via repeated gcd(P, P') in characteristic 0` |
| 9 | `aa3f3f13` | `Rule` | `Newton's Identities (Symmetric Polynomials)` | `k*e_k = sum_(i=1..k) (-1)**(i-1) * e_(k-i) * p_i linking elementary e_k and power sums p_i` |


#### P01.C02 Factor & Expand Table  (leaves 10..25, 16 leaves)

| ord | key | kind | expression | expanded or factored identity |
|---:|:---|:---|:---|:---|
| | | | **Classical Identities & Factorizations** | |
| 10 | `15cf9371` | `Row` | `Difference of squares a**2 - b**2` | `(a - b) * (a + b)` |
| 11 | `5eed8b05` | `Row` | `Sum & difference of cubes a**3 +- b**3` | `(a +- b) * (a**2 -+ a*b + b**2)` |
| 12 | `a55c893e` | `Row` | `Difference of n-th powers x**n - a**n` | `(x - a) * sum_(k=0..n-1) x**(n-1-k) * a**k` |
| 13 | `b93ee313` | `Row` | `Odd sum of n-th powers x**n + a**n (n odd)` | `(x + a) * sum_(k=0..n-1) (-1)**k * x**(n-1-k) * a**k` |
| 14 | `9ea32e80` | `Row` | `Sophie Germain identity a**4 + 4*b**4` | `(a**2 + 2*a*b + 2*b**2) * (a**2 - 2*a*b + 2*b**2)` |
| 15 | `777364b8` | `Row` | `Perfect square & cube trinomial/quadrinomial` | `(a +- b)**2 = a**2 +- 2*a*b + b**2; (a +- b)**3 = a**3 +- 3*a**2*b + 3*a*b**2 +- b**3` |
| 16 | `ee008c63` | `Row` | `Completing the square a*x**2 + b*x + c` | `a * (x + b/(2*a))**2 + (c - b**2/(4*a))` |
| 17 | `261e62d5` | `Row` | `Sum of three cubes identity` | `a**3 + b**3 + c**3 - 3*a*b*c = (a+b+c)*(a**2 + b**2 + c**2 - a*b - b*c - c*a)` |
| 18 | `12f5a8f8` | `Row` | `Brahmagupta-Fibonacci two-square identity` | `(a**2 + b**2)*(c**2 + d**2) = (a*c - b*d)**2 + (a*d + b*c)**2` |
| | | | **Cyclotomic, Symmetric & Radical Forms** | |
| 19 | `44d7d406` | `Row` | `Cyclotomic factorization x**n - 1` | `prod_(d \| n) Phi_d(x) (Phi_p(x) = 1 + x + ... + x**(p-1) for prime p)` |
| 20 | `0e2f54fe` | `Row` | `Quartic x**4 + 1 (irreducible over Q) over R` | `(x**2 - sqrt(2)*x + 1) * (x**2 + sqrt(2)*x + 1)` |
| 21 | `2d96967c` | `Row` | `Vandermonde determinant det(x_i**(j-1))` | `prod_(1 <= i < j <= n) (x_j - x_i)` |
| 22 | `a470ec87` | `Row` | `Radical denesting sqrt(a +- sqrt(b))` | `sqrt((a + sqrt(a**2 - b))/2) +- sqrt((a - sqrt(a**2 - b))/2) (when a**2 - b is square)` |
| 23 | `8f296375` | `Row` | `Rationalizing cube-root denominator 1/(a**(1/3) - b**(1/3))` | `(a**(2/3) + a**(1/3)*b**(1/3) + b**(2/3)) / (a - b)` |
| | | | **Evaluation & Basis Conversion** | |
| 24 | `8b456530` | `Row` | `Horner's evaluation scheme` | `a_0 + x*(a_1 + x*(a_2 + ... + x*a_n)) (n mults, n adds)` |
| 25 | `3dfa6277` | `Row` | `Taylor shift P(x + c)` | `sum_(k=0..n) (P**(k)(c) / k!) * x**k (fast O(n log n) via convolution)` |


### Part P02 — MULTIVARIATE GROEBNER BASES, LLL FACTORING, FAST FFT POLYNOMIAL ARITHMETIC & PADE  (leaves 26..36)


#### P02.C01 Advanced Symbolic & Algebraic Theorems  (leaves 26..30, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 26 | `bce7345d` | `Rule` | `Hilbert's Basis Theorem` | `every ideal in K[x_1, ..., x_n] is finitely generated (Groebner basis exists for any monomial order)` |
| 27 | `9a5f8f27` | `Rule` | `Buchberger's Criterion` | `G is a Groebner basis <=> all S-polynomials S(g_i, g_j) reduce to 0 modulo G` |
| 28 | `6212cd21` | `Rule` | `Hilbert's Nullstellensatz` | `f vanishes on V(I) in C**n <=> f**r in I; V(I) = empty <=> 1 in I (Groebner basis = {1})` |
| 29 | `087e7afb` | `Rule` | `Cantor-Zassenhaus & Berlekamp (F_p[x])` | `factor degree-n polynomial over finite field F_p in probabilistic polynomial time` |
| 30 | `02060239` | `Rule` | `Zassenhaus / LLL Factoring in Z[x]` | `factor mod p, Hensel-lift to p**k, recombine factors via LLL lattice reduction (polynomial time)` |


#### P02.C02 Advanced Factor & Expand Table  (leaves 31..36, 6 leaves)

| ord | key | kind | expression | complexity / canonical form |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 31 | `f65fba85` | `Row` | `Karatsuba polynomial multiplication` | `O(n**1.585) divide-and-conquer splitting A = A_0 + A_1*x**m` |
| 32 | `2b167a42` | `Row` | `FFT / NTT polynomial multiplication` | `O(n log n) via evaluation at roots of unity + pointwise product + IFFT` |
| 33 | `27bc884b` | `Row` | `Sparse multivariate interpolation (Ben-Or/Tiwari)` | `reconstruct t-term sparse polynomial from 2*t evaluations` |
| 34 | `3874a647` | `Row` | `Pade [L/M] rational approximant P_L(x)/Q_M(x)` | `matches the Taylor series of f(x) through x**(L+M) (error O(x**(L+M+1)))` |
| 35 | `5dd86a59` | `Row` | `Partial fraction expansion P(x)/Q(x)` | `canonical sum over irreducible factors of Q(x) (links to partial-fractions.md)` |
| 36 | `e0637633` | `Row` | `Subresultant PRS (Euclidean GCD without coefficient swell)` | `avoids rational explosion in Z[x] GCD via pseudo-division` |


### Part P03 — BINOMIAL, MULTINOMIAL, CLASSICAL IDENTITIES, SYMMETRIC FUNCTIONS, VIETA & DISCRIMINANTS  (leaves 37..256)


#### P03.C01 Core Rules  (leaves 37..57, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 37 | `b8a45251` | `Rule` | `Pascal's Rule` | `C(n, k) = C(n-1, k-1) + C(n-1, k) (n >= 1, integer k); C(n, 0) = C(n, n) = 1` |
| 38 | `57f2b589` | `Rule` | `Binomial Symmetry & Absorption` | `C(n, k) = C(n, n-k); k*C(n, k) = n*C(n-1, k-1); C(n, k)*C(k, j) = C(n, j)*C(n-j, k-j)` |
| 39 | `61cc324d` | `Rule` | `Binomial Sum Identities` | `sum_(k=0..n) C(n, k) = 2**n; sum_(k=0..n) (-1)**k * C(n, k) = 0 (n >= 1); sum_(k=0..n) k*C(n, k) = n*2**(n-1)` |
| 40 | `cd3bbdaa` | `Rule` | `Vandermonde's Identity` | `sum_(k=0..r) C(m, k)*C(n, r-k) = C(m+n, r) (m, n, r nonnegative integers; also valid for real m, n with integer r >= 0)` |
| 41 | `b6a3b559` | `Rule` | `Hockey-Stick (Upper Summation) Identity` | `sum_(j=r..n) C(j, r) = C(n+1, r+1); parallel summation sum_(k=0..n) C(m+k, k) = C(m+n+1, n)` |
| 42 | `22a5150d` | `Rule` | `Generalized Binomial Coefficient` | `C(alpha, k) = alpha*(alpha-1)*...*(alpha-k+1)/k! for any complex alpha and integer k >= 0; C(-n, k) = (-1)**k * C(n+k-1, k)` |
| 43 | `ad914dc8` | `Rule` | `Newton's Binomial Series` | `(1 + x)**alpha = sum_(k=0..inf) C(alpha, k) * x**k for abs(x) < 1 (any complex alpha); terminates iff alpha is a nonnegative integer` |
| 44 | `e8a4e6b0` | `Rule` | `Lucas' Theorem` | `C(n, k) = prod_i C(n_i, k_i) (mod p), where n_i, k_i are the base-p digits of n and k (p prime)` |
| 45 | `b173da62` | `Rule` | `Kummer's Theorem` | `the exponent of the prime p in C(m+n, m) equals the number of carries when adding m and n in base p` |
| 46 | `40c4aefa` | `Rule` | `Frobenius (Freshman's Dream)` | `(a + b)**p = a**p + b**p in any commutative ring of prime characteristic p; hence (a + b)**(p**k) = a**(p**k) + b**(p**k)` |
| 47 | `ef42aef3` | `Rule` | `Binomial Theorem for Commuting Elements` | `(A + B)**n = sum_(k=0..n) C(n, k) * A**(n-k) * B**k whenever A*B = B*A (ring elements, matrices, operators); false in general if A*B != B*A` |
| 48 | `6a72d998` | `Rule` | `Multinomial Coefficient & Term Count` | `C(n; k_1, ..., k_m) = n!/(k_1! * ... * k_m!); (x_1 + ... + x_m)**n has C(n+m-1, m-1) distinct monomials; the multinomial coefficients of order n sum to m**n` |
| 49 | `f2cc327f` | `Rule` | `Leibniz General Product Rule` | `(f*g)**(n) = sum_(k=0..n) C(n, k) * f**(k) * g**(n-k) (derivatives of order k; same shape as the binomial theorem)` |
| 50 | `89190d1b` | `Rule` | `Fundamental Theorem of Symmetric Polynomials` | `every symmetric polynomial in K[x_1..x_n] is uniquely a polynomial in the elementary symmetric polynomials e_1..e_n` |
| 51 | `ed898a3c` | `Rule` | `Vieta's Formulas (General)` | `for a_n*x**n + ... + a_0 with roots r_1..r_n, e_k(r) = (-1)**k * a_(n-k)/a_n for k = 1..n` |
| 52 | `746a47e5` | `Rule` | `Discriminant via Roots` | `Disc(f) = a_n**(2n-2) * prod_(i<j) (r_i - r_j)**2 = (-1)**(n*(n-1)/2) * Res(f, f')/a_n; Disc(f) = 0 iff f has a repeated root` |
| 53 | `bff63324` | `Rule` | `Resultant via Roots` | `Res(f, g) = a_n**m * b_m**n * prod_(i,j) (alpha_i - beta_j) = a_n**m * prod_i g(alpha_i), f of degree n with roots alpha_i, g of degree m with roots beta_j; Res(f, g) = 0 iff f and g share a root (or both leading coefficients vanish)` |
| 54 | `6de6e103` | `Rule` | `Sylvester Matrix` | `Res(f, g) = det of the (n+m) x (n+m) matrix whose first m rows are shifted copies of the coefficients of f and last n rows shifted copies of those of g` |
| 55 | `13fd5452` | `Rule` | `Lagrange Identity` | `(sum a_i**2)*(sum b_i**2) - (sum a_i*b_i)**2 = sum_(i<j) (a_i*b_j - a_j*b_i)**2 >= 0 (real a_i, b_i); gives Cauchy-Schwarz` |
| 56 | `b6396ca4` | `Rule` | `Euler Zero-Sum Rule` | `if a + b + c = 0 then a**3 + b**3 + c**3 = 3*a*b*c and a**5 + b**5 + c**5 = -5*a*b*c*(a*b + b*c + c*a)` |
| 57 | `f87dbcae` | `Rule` | `Gauss Lemma (Content)` | `the product of two primitive polynomials in Z[x] is primitive; content(f*g) = content(f)*content(g); a primitive f in Z[x] is irreducible in Z[x] iff it is irreducible in Q[x]` |


#### P03.C02 Binomial & Multinomial Expansion Table  (leaves 58..118, 61 leaves)

| ord | key | kind | expression | expanded identity |
|---:|:---|:---|:---|:---|
| | | | **Binomial expansions (a + b)**n for n = 2..10** | |
| 58 | `62474f48` | `Row` | `(a + b)**2` | `a**2 + 2*a*b + b**2` |
| 59 | `634750db` | `Row` | `(a + b)**3` | `a**3 + 3*a**2*b + 3*a*b**2 + b**3` |
| 60 | `684758ba` | `Row` | `(a + b)**4` | `a**4 + 4*a**3*b + 6*a**2*b**2 + 4*a*b**3 + b**4` |
| 61 | `69475a4d` | `Row` | `(a + b)**5` | `a**5 + 5*a**4*b + 10*a**3*b**2 + 10*a**2*b**3 + 5*a*b**4 + b**5` |
| 62 | `66475594` | `Row` | `(a + b)**6` | `a**6 + 6*a**5*b + 15*a**4*b**2 + 20*a**3*b**3 + 15*a**2*b**4 + 6*a*b**5 + b**6` |
| 63 | `67475727` | `Row` | `(a + b)**7` | `a**7 + 7*a**6*b + 21*a**5*b**2 + 35*a**4*b**3 + 35*a**3*b**4 + 21*a**2*b**5 + 7*a*b**6 + b**7` |
| 64 | `5c4745d6` | `Row` | `(a + b)**8` | `a**8 + 8*a**7*b + 28*a**6*b**2 + 56*a**5*b**3 + 70*a**4*b**4 + 56*a**3*b**5 + 28*a**2*b**6 + 8*a*b**7 + b**8` |
| 65 | `5d474769` | `Row` | `(a + b)**9` | `a**9 + 9*a**8*b + 36*a**7*b**2 + 84*a**6*b**3 + 126*a**5*b**4 + 126*a**4*b**5 + 84*a**3*b**6 + 36*a**2*b**7 + 9*a*b**8 + b**9` |
| 66 | `a0498923` | `Row` | `(a + b)**10` | `a**10 + 10*a**9*b + 45*a**8*b**2 + 120*a**7*b**3 + 210*a**6*b**4 + 252*a**5*b**5 + 210*a**4*b**6 + 120*a**3*b**7 + 45*a**2*b**8 + 10*a*b**9 + b**10` |
| | | | **Pascal rows, central binomials and Catalan numbers** | |
| 67 | `733cd2d1` | `Row` | `Pascal row n = 0, C(0, k) k=0..0` | `1` |
| 68 | `e5e49f56` | `Row` | `Pascal row n = 1, C(1, k) k=0..1` | `1, 1` |
| 69 | `0351da53` | `Row` | `Pascal row n = 2, C(2, k) k=0..2` | `1, 2, 1` |
| 70 | `dff7aa40` | `Row` | `Pascal row n = 3, C(3, k) k=0..3` | `1, 3, 3, 1` |
| 71 | `cfc18d2d` | `Row` | `Pascal row n = 4, C(4, k) k=0..4` | `1, 4, 6, 4, 1` |
| 72 | `945c74b2` | `Row` | `Pascal row n = 5, C(5, k) k=0..5` | `1, 5, 10, 10, 5, 1` |
| 73 | `e4cd680f` | `Row` | `Pascal row n = 6, C(6, k) k=0..6` | `1, 6, 15, 20, 15, 6, 1` |
| 74 | `25a5864c` | `Row` | `Pascal row n = 7, C(7, k) k=0..7` | `1, 7, 21, 35, 35, 21, 7, 1` |
| 75 | `7a258c09` | `Row` | `Pascal row n = 8, C(8, k) k=0..8` | `1, 8, 28, 56, 70, 56, 28, 8, 1` |
| 76 | `c07e1a2e` | `Row` | `Pascal row n = 9, C(9, k) k=0..9` | `1, 9, 36, 84, 126, 126, 84, 36, 9, 1` |
| 77 | `357aa43a` | `Row` | `Pascal row n = 10, C(10, k) k=0..10` | `1, 10, 45, 120, 210, 252, 210, 120, 45, 10, 1` |
| 78 | `db207c7f` | `Row` | `Pascal row n = 11, C(11, k) k=0..11` | `1, 11, 55, 165, 330, 462, 462, 330, 165, 55, 11, 1` |
| 79 | `525e763c` | `Row` | `Pascal row n = 12, C(12, k) k=0..12` | `1, 12, 66, 220, 495, 792, 924, 792, 495, 220, 66, 12, 1` |
| 80 | `c009a0e1` | `Row` | `Pascal row n = 13, C(13, k) k=0..13` | `1, 13, 78, 286, 715, 1287, 1716, 1716, 1287, 715, 286, 78, 13, 1` |
| 81 | `46b7a896` | `Row` | `Pascal row n = 14, C(14, k) k=0..14` | `1, 14, 91, 364, 1001, 2002, 3003, 3432, 3003, 2002, 1001, 364, 91, 14, 1` |
| 82 | `363f6c73` | `Row` | `Pascal row n = 15, C(15, k) k=0..15` | `1, 15, 105, 455, 1365, 3003, 5005, 6435, 6435, 5005, 3003, 1365, 455, 105, 15, 1` |
| 83 | `e1d2ada8` | `Row` | `Pascal row n = 16, C(16, k) k=0..16` | `1, 16, 120, 560, 1820, 4368, 8008, 11440, 12870, 11440, 8008, 4368, 1820, 560, 120, 16, 1` |
| 84 | `072eed45` | `Row` | `Pascal row n = 17, C(17, k) k=0..17` | `1, 17, 136, 680, 2380, 6188, 12376, 19448, 24310, 24310, 19448, 12376, 6188, 2380, 680, 136, 17, 1` |
| 85 | `19ae2d22` | `Row` | `Pascal row n = 18, C(18, k) k=0..18` | `1, 18, 153, 816, 3060, 8568, 18564, 31824, 43758, 48620, 43758, 31824, 18564, 8568, 3060, 816, 153, 18, 1` |
| 86 | `baeaa547` | `Row` | `Pascal row n = 19, C(19, k) k=0..19` | `1, 19, 171, 969, 3876, 11628, 27132, 50388, 75582, 92378, 92378, 75582, 50388, 27132, 11628, 3876, 969, 171, 19, 1` |
| 87 | `01676393` | `Row` | `Pascal row n = 20, C(20, k) k=0..20` | `1, 20, 190, 1140, 4845, 15504, 38760, 77520, 125970, 167960, 184756, 167960, 125970, 77520, 38760, 15504, 4845, 1140, 190, 20, 1` |
| 88 | `f3926fb7` | `Row` | `Central binomial coefficients C(2n, n), n = 0..12` | `1, 2, 6, 20, 70, 252, 924, 3432, 12870, 48620, 184756, 705432, 2704156` |
| 89 | `84139c38` | `Row` | `Catalan numbers C_n = C(2n, n)/(n+1), n = 0..16` | `1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862, 16796, 58786, 208012, 742900, 2674440, 9694845, 35357670` |
| | | | **Binomial coefficient identities** | |
| 90 | `b4d74ede` | `Row` | `Hockey-stick, small case sum_(j=2..n) C(j, 2)` | `C(n+1, 3)` |
| 91 | `6396007e` | `Row` | `Sum of squares of binomials sum_(k=0..n) C(n, k)**2` | `C(2*n, n) (Vandermonde with m = n, r = n)` |
| 92 | `0b36d9a2` | `Row` | `Alternating sum of squares sum_(k=0..n) (-1)**k * C(n, k)**2` | `0 for n odd; (-1)**(n/2) * C(n, n/2) for n even` |
| 93 | `8e435e48` | `Row` | `Sum k**2 * C(n, k)` | `n*(n+1)*2**(n-2) (n >= 2)` |
| 94 | `680a7f5d` | `Row` | `Sum of weighted binomials sum_(k=0..n) C(n, k)/(k+1)` | `(2**(n+1) - 1)/(n+1)` |
| 95 | `b07231e0` | `Row` | `Even-index sum sum_(k even) C(n, k)` | `2**(n-1) (n >= 1), equal to the odd-index sum` |
| 96 | `6f6803aa` | `Row` | `Chu-Vandermonde, upper-lower form sum_(k=0..n) C(k, a)*C(n-k, b)` | `C(n+1, a+b+1)` |
| 97 | `adf337a4` | `Row` | `Dixon's identity sum_(k=-n..n) (-1)**k * C(2n, n+k)**3` | `(-1)**n * (3n)! / (n!)**3` |
| 98 | `d3355bb6` | `Row` | `Binomial inversion g(n) = sum_(k=0..n) C(n, k)*f(k)` | `f(n) = sum_(k=0..n) (-1)**(n-k) * C(n, k) * g(k)` |
| 99 | `09c37f48` | `Row` | `Abel's binomial identity (x + y + n)**n` | `sum_(k=0..n) C(n, k) * x * (x + k)**(k-1) * (y + n - k)**(n-k) (x != 0 for k = 0 term interpreted as x*(x)**(-1) = 1)` |
| 100 | `4b1138f3` | `Row` | `Negative-index binomial series 1/(1 - x)**m` | `sum_(k=0..inf) C(m+k-1, k) * x**k for abs(x) < 1 (m positive integer, equals C(m+k-1, m-1))` |
| 101 | `e2a3e95d` | `Row` | `Square-root series sqrt(1 + x)` | `sum_(k=0..inf) C(1/2, k) * x**k = 1 + x/2 - x**2/8 + x**3/16 - 5*x**4/128 + 7*x**5/256 - ... (abs(x) <= 1)` |
| 102 | `d116af8f` | `Row` | `Inverse square-root series 1/sqrt(1 - 4*x)` | `sum_(k=0..inf) C(2k, k) * x**k for abs(x) < 1/4` |
| 103 | `b186e148` | `Row` | `Generalized binomial at half-integers C(-1/2, k)` | `(-1/4)**k * C(2k, k); C(1/2, k) = (-1)**(k-1) * C(2k, k) / (4**k * (2k - 1))` |
| 104 | `f9465b59` | `Row` | `Catalan generating function (1 - sqrt(1 - 4*x))/(2*x)` | `sum_(n=0..inf) C(2n, n)/(n+1) * x**n for abs(x) <= 1/4` |
| 105 | `7e0b4bdf` | `Row` | `Binomial theorem, fractional power (a + b)**p` | `a**p * sum_(k=0..inf) C(p, k) * (b/a)**k for abs(b) < abs(a) (p real or complex, principal branch for a > 0)` |
| 106 | `fff620a4` | `Row` | `Binomial mod p, small case (a + b)**3 mod 3` | `a**3 + b**3 (Frobenius; the middle coefficients 3*a**2*b + 3*a*b**2 vanish)` |
| 107 | `df4cc601` | `Row` | `Binomial coefficient mod prime C(p, k) mod p` | `0 for 0 < k < p (so x**p - y**p = (x - y)**p in F_p[x, y])` |
| | | | **Multinomial expansions** | |
| 108 | `74f7259a` | `Row` | `(a + b + c)**2` | `a**2 + 2*a*b + 2*a*c + b**2 + 2*b*c + c**2 (6 terms, coefficients n!/(i! j! k!))` |
| 109 | `75f7272d` | `Row` | `(a + b + c)**3` | `a**3 + 3*a**2*b + 3*a**2*c + 3*a*b**2 + 6*a*b*c + 3*a*c**2 + b**3 + 3*b**2*c + 3*b*c**2 + c**3 (10 terms, coefficients n!/(i! j! k!))` |
| 110 | `6ef71c28` | `Row` | `(a + b + c)**4` | `a**4 + 4*a**3*b + 4*a**3*c + 6*a**2*b**2 + 12*a**2*b*c + 6*a**2*c**2 + 4*a*b**3 + 12*a*b**2*c + 12*a*b*c**2 + 4*a*c**3 + b**4 + 4*b**3*c + 6*b**2*c**2 + 4*b*c**3 + c**4 (15 terms, coefficients n!/(i! j! k!))` |
| 111 | `6ff71dbb` | `Row` | `(a + b + c)**5` | `a**5 + 5*a**4*b + 5*a**4*c + 10*a**3*b**2 + 20*a**3*b*c + 10*a**3*c**2 + 10*a**2*b**3 + 30*a**2*b**2*c + 30*a**2*b*c**2 + 10*a**2*c**3 + 5*a*b**4 + 20*a*b**3*c + 30*a*b**2*c**2 + 20*a*b*c**3 + 5*a*c**4 + b**5 + 5*b**4*c + 10*b**3*c**2 + 10*b**2*c**3 + 5*b*c**4 + c**5 (21 terms, coefficients n!/(i! j! k!))` |
| 112 | `15039bee` | `Row` | `Trinomial coefficients, (1 + x + x**2)**n central coefficient` | `central trinomial numbers 1, 1, 3, 7, 19, 51, 141, 393, 1107, 3139 for n = 0..9` |
| 113 | `d7371442` | `Row` | `Multinomial coefficient example C(6; 2, 2, 2)` | `90` |
| 114 | `cf1470a2` | `Row` | `Sum over compositions sum_(k_1+...+k_m = n) C(n; k_1, ..., k_m)` | `m**n (set all x_i = 1)` |
| 115 | `1275841e` | `Row` | `Power of a sum, squares only (a_1 + ... + a_m)**2` | `sum a_i**2 + 2*sum_(i<j) a_i*a_j` |
| 116 | `6a1783d5` | `Row` | `Expansion of (1 + x + x**2 + x**3)**2` | `1 + 2*x + 3*x**2 + 4*x**3 + 3*x**4 + 2*x**5 + x**6` |
| 117 | `c7312933` | `Row` | `Expansion of ((1 - x**n)/(1 - x))**2` | `sum_(k=0..n-1) (k+1) x**k + sum_(k=n..2n-2) (2n-1-k) x**k (triangular coefficient profile)` |
| 118 | `c894d121` | `Row` | `Faa di Bruno pointer, d**n/dx**n f(g(x))` | `sum over set partitions: sum_(k) f**(k)(g(x)) * B_(n,k)(g', g'', ...) with Bell polynomials B_(n,k)` |


#### P03.C03 Classical Algebraic Identities Table  (leaves 119..165, 47 leaves)

| ord | key | kind | expression | expanded or factored identity |
|---:|:---|:---|:---|:---|
| | | | **Squares and cubes of sums** | |
| 119 | `3b131cb9` | `Row` | `(a + b + c)**2 in elementary form` | `a**2 + b**2 + c**2 + 2*(a*b + b*c + c*a)` |
| 120 | `df7549fd` | `Row` | `(a + b + c + d)**2` | `a**2 + b**2 + c**2 + d**2 + 2*(a*b + a*c + a*d + b*c + b*d + c*d)` |
| 121 | `5af734f0` | `Row` | `(a + b - c)**2` | `a**2 + b**2 + c**2 + 2*a*b - 2*a*c - 2*b*c` |
| 122 | `2e8545a7` | `Row` | `(a + b + c)**3 via pairwise sums` | `a**3 + b**3 + c**3 + 3*(a + b)*(b + c)*(c + a)` |
| 123 | `6a48f26d` | `Row` | `(a + b + c)**3 symmetric expansion` | `a**3 + b**3 + c**3 + 3*(a**2*b + a**2*c + b**2*a + b**2*c + c**2*a + c**2*b) + 6*a*b*c` |
| 124 | `45ed9f4a` | `Row` | `(a + b)**2 + (a - b)**2` | `2*(a**2 + b**2)` |
| 125 | `0625a920` | `Row` | `(a + b)**2 - (a - b)**2` | `4*a*b` |
| 126 | `58921188` | `Row` | `(a + b)**3 + (a - b)**3` | `2*a**3 + 6*a*b**2` |
| 127 | `94091ada` | `Row` | `(a + b)**3 - (a - b)**3` | `6*a**2*b + 2*b**3` |
| 128 | `59dfa406` | `Row` | `(a + b)**4 + (a - b)**4` | `2*a**4 + 12*a**2*b**2 + 2*b**4` |
| 129 | `7d46d844` | `Row` | `(a + b)**4 - (a - b)**4` | `8*a**3*b + 8*a*b**3` |
| 130 | `21218983` | `Row` | `(a + b)**2 + (a + c)**2 + (b + c)**2` | `2*(a**2 + b**2 + c**2) + 2*(a*b + b*c + c*a)` |
| 131 | `d396a408` | `Row` | `Parallelogram law, real or complex (a + b)**2 + (a - b)**2` | `2*a**2 + 2*b**2 (vector form \|u + v\|**2 + \|u - v\|**2 = 2*\|u\|**2 + 2*\|v\|**2)` |
| 132 | `c7ed4b27` | `Row` | `Polarization identity, real inner product <u, v>` | `(\|u + v\|**2 - \|u - v\|**2)/4` |
| | | | **Three-variable factorizations** | |
| 133 | `6e1ef802` | `Row` | `a**3 + b**3 + c**3 - 3*a*b*c` | `(a + b + c) * (a**2 + b**2 + c**2 - a*b - b*c - c*a) = (a + b + c) * ((a - b)**2 + (b - c)**2 + (c - a)**2)/2` |
| 134 | `32226809` | `Row` | `a**3 + b**3 + c**3 - 3*a*b*c over C` | `(a + b + c)*(a + w*b + w**2*c)*(a + w**2*b + w*c), w = e**(2*pi*i/3) (circulant determinant)` |
| 135 | `1aa4f192` | `Row` | `(a - b)**3 + (b - c)**3 + (c - a)**3` | `3*(a - b)*(b - c)*(c - a)` |
| 136 | `d36c09d7` | `Row` | `a**2*(b - c) + b**2*(c - a) + c**2*(a - b)` | `-(a - b)*(b - c)*(c - a)` |
| 137 | `ad77d77b` | `Row` | `a*(b**2 - c**2) + b*(c**2 - a**2) + c*(a**2 - b**2)` | `(a - b)*(b - c)*(c - a)` |
| 138 | `02e009c3` | `Row` | `a*b*(a - b) + b*c*(b - c) + c*a*(c - a)` | `-(a - b)*(b - c)*(c - a)` |
| 139 | `a9dd638e` | `Row` | `a**3*(b - c) + b**3*(c - a) + c**3*(a - b)` | `-(a - b)*(b - c)*(c - a)*(a + b + c)` |
| 140 | `45eb2ad9` | `Row` | `a**4*(b - c) + b**4*(c - a) + c**4*(a - b)` | `-(a - b)*(b - c)*(c - a)*(a**2 + b**2 + c**2 + a*b + b*c + c*a)` |
| 141 | `0e5bbd99` | `Row` | `(a + b)*(b + c)*(c + a)` | `(a + b + c)*(a*b + b*c + c*a) - a*b*c` |
| 142 | `d952ac62` | `Row` | `a**2 + b**2 + c**2 - a*b - b*c - c*a` | `((a - b)**2 + (b - c)**2 + (c - a)**2)/2` |
| 143 | `ce75b6d1` | `Row` | `a**2*b**2 + b**2*c**2 + c**2*a**2` | `(a*b + b*c + c*a)**2 - 2*a*b*c*(a + b + c)` |
| 144 | `dc9ed948` | `Row` | `a**4 + b**4 + c**4 - 2*a**2*b**2 - 2*b**2*c**2 - 2*c**2*a**2` | `-(a + b + c)*(-a + b + c)*(a - b + c)*(a + b - c) (Heron: 16*Area**2 = -this)` |
| 145 | `4b88ab03` | `Row` | `(a**2 + b**2 + c**2)*(x**2 + y**2 + z**2) - (a*x + b*y + c*z)**2` | `(a*y - b*x)**2 + (b*z - c*y)**2 + (c*x - a*z)**2 (Lagrange, n = 3)` |
| 146 | `c3201692` | `Row` | `(a**2 + b**2)*(x**2 + y**2) - (a*x + b*y)**2` | `(a*y - b*x)**2 (Lagrange, n = 2)` |
| 147 | `1878221d` | `Row` | `(a + b + c)*(1/a + 1/b + 1/c)` | `3 + (a/b + b/a) + (b/c + c/b) + (c/a + a/c)` |
| | | | **Two-square, four-square and product identities** | |
| 148 | `464056fe` | `Row` | `Brahmagupta-Fibonacci / Diophantus (sum form) (a**2 + b**2)*(c**2 + d**2)` | `(a*c - b*d)**2 + (a*d + b*c)**2 = (a*c + b*d)**2 + (a*d - b*c)**2` |
| 149 | `63c7f3f1` | `Row` | `Brahmagupta (Pell) identity (a**2 - n*b**2)*(c**2 - n*d**2)` | `(a*c + n*b*d)**2 - n*(a*d + b*c)**2 = (a*c - n*b*d)**2 - n*(a*d - b*c)**2` |
| 150 | `5e48359d` | `Row` | `Norm multiplicativity in Z[sqrt(n)] N(p + q*sqrt(n)) = p**2 - n*q**2` | `N(z_1 * z_2) = N(z_1) * N(z_2) (source of the Brahmagupta identity)` |
| 151 | `b2417469` | `Row` | `Euler four-square identity (a**2 + b**2 + c**2 + d**2)*(f**2 + g**2 + h**2 + t**2)` | `(a*f - b*g - c*h - d*t)**2 + (a*g + b*f + c*t - d*h)**2 + (a*h - b*t + c*f + d*g)**2 + (a*t + b*h - c*g + d*f)**2 (quaternion norm multiplicativity)` |
| 152 | `3e4f7d97` | `Row` | `Degen eight-square identity` | `product of two sums of 8 squares is a sum of 8 squares (octonion norm); no such bilinear identity for n other than 1, 2, 4, 8 (Hurwitz)` |
| 153 | `7b14115d` | `Row` | `Lagrange four-square theorem (consequence) n in N` | `n = a**2 + b**2 + c**2 + d**2 with integers a, b, c, d >= 0 (by Euler identity it suffices to treat primes)` |
| 154 | `bd55f93b` | `Row` | `Fermat two-square theorem prime p` | `p = a**2 + b**2 iff p = 2 or p = 1 (mod 4); representation unique up to order and signs` |
| 155 | `2f61595d` | `Row` | `Number of representations r_2(n)` | `4*(d_1(n) - d_3(n)) (divisors of n congruent to 1 and 3 mod 4)` |
| 156 | `38a4ca3e` | `Row` | `Jacobi four-square count r_4(n)` | `8*sum of divisors d of n with 4 nmid d` |
| 157 | `4ca2827b` | `Row` | `Legendre three-square theorem n` | `n = a**2 + b**2 + c**2 iff n != 4**k * (8*m + 7)` |
| 158 | `7832cc62` | `Row` | `Gaussian-integer product (a + b*i)*(c + d*i)` | `(a*c - b*d) + (a*d + b*c)*i` |
| 159 | `2c206961` | `Row` | `x**4 + 4*y**4 (Gaussian form)` | `(x + y + i*y)*(x + y - i*y)*(x - y + i*y)*(x - y - i*y) over Z[i]; = ((x + y)**2 + y**2)*((x - y)**2 + y**2)` |
| 160 | `c1f4e723` | `Row` | `x**4 + x**2*y**2 + y**4` | `(x**2 + x*y + y**2)*(x**2 - x*y + y**2)` |
| 161 | `c14f6f56` | `Row` | `Cube-root-of-unity factorization a**3 + b**3` | `(a + b)*(a + w*b)*(a + w**2*b) over Z[w], w = e**(2*pi*i/3)` |
| 162 | `b33f00b7` | `Row` | `a**2 + a*b + b**2` | `(a - w*b)*(a - w**2*b) over Z[w] (Eisenstein norm form)` |
| 163 | `0ecf532d` | `Row` | `Heron/Sophie-type trinomial a**2 + b**2 + c**2 - 2*a*b - 2*b*c - 2*c*a` | `(a - b - c)**2 - 4*b*c` |
| 164 | `bb5a8f4f` | `Row` | `Lagrange interpolation identity (nodes x_1..x_n distinct, deg f < n)` | `f(x) = sum_(i=1..n) f(x_i) * prod_(j != i) (x - x_j)/(x_i - x_j)` |
| 165 | `058df027` | `Row` | `Sum of Lagrange basis polynomials sum_i prod_(j != i) (x - x_j)/(x_i - x_j)` | `1 (interpolating the constant 1)` |


#### P03.C04 Symmetric Polynomials, Vieta & Newton Identities Table  (leaves 166..215, 50 leaves)

| ord | key | kind | expression | identity |
|---:|:---|:---|:---|:---|
| | | | **Elementary, complete and power-sum polynomials** | |
| 166 | `a64b5f0b` | `Row` | `Elementary symmetric e_k(x_1..x_n)` | `sum_(i_1<...<i_k) x_(i_1)*...*x_(i_k); generating function prod_(i) (1 + x_i*t) = sum_(k=0..n) e_k * t**k` |
| 167 | `0f7a9bd7` | `Row` | `Complete homogeneous h_k(x_1..x_n)` | `sum_(i_1<=...<=i_k) x_(i_1)*...*x_(i_k); generating function prod_(i) 1/(1 - x_i*t) = sum_(k>=0) h_k * t**k` |
| 168 | `ac72b00c` | `Row` | `Power sums p_k(x_1..x_n)` | `x_1**k + ... + x_n**k; sum_(k>=1) (-1)**(k-1) * p_k * t**k = t*E'(t)/E(t) with E(t) = sum e_k t**k` |
| 169 | `0913c08f` | `Row` | `Dual relation between e and h` | `sum_(k=0..m) (-1)**k * e_k * h_(m-k) = 0 for m >= 1` |
| 170 | `f24f8133` | `Row` | `Newton-Girard recurrence (k <= n)` | `k*e_k = sum_(i=1..k) (-1)**(i-1) * e_(k-i) * p_i` |
| 171 | `92213878` | `Row` | `Newton-Girard recurrence (k > n)` | `p_k = e_1*p_(k-1) - e_2*p_(k-2) + ... + (-1)**(n-1) * e_n * p_(k-n)` |
| 172 | `3d8311c3` | `Row` | `Newton identity for power sums p_k = (-1)**(k-1)*k*e_k + sum_(i=1..k-1) (-1)**(i-1) e_i p_(k-i)` | `p_1 = e_1; p_2 = e_1*p_1 - 2*e_2; p_3 = e_1*p_2 - e_2*p_1 + 3*e_3` |
| 173 | `1952ccb4` | `Row` | `Girard formula p_k in e` | `p_k = sum over (r_1 + 2 r_2 + ... + k r_k = k) of (-1)**(k + r_1 + ... + r_k) * k * (r_1 + ... + r_k - 1)!/(r_1! ... r_k!) * prod e_i**(r_i)` |
| | | | **Conversions between bases (valid for any number of variables >= the order shown)** | |
| 174 | `2de01424` | `Row` | `p_2 in e` | `e_1**2 - 2*e_2` |
| 175 | `6370ff6d` | `Row` | `p_3 in e` | `e_1**3 - 3*e_1*e_2 + 3*e_3` |
| 176 | `8eb471f2` | `Row` | `p_4 in e` | `e_1**4 - 4*e_1**2*e_2 + 2*e_2**2 + 4*e_1*e_3 - 4*e_4` |
| 177 | `6972ec13` | `Row` | `p_5 in e` | `e_1**5 - 5*e_1**3*e_2 + 5*e_1*e_2**2 + 5*e_1**2*e_3 - 5*e_2*e_3 - 5*e_1*e_4 + 5*e_5` |
| 178 | `c2360868` | `Row` | `p_6 in e` | `e_1**6 - 6*e_1**4*e_2 + 9*e_1**2*e_2**2 - 2*e_2**3 + 6*e_1**3*e_3 - 12*e_1*e_2*e_3 + 3*e_3**2 - 6*e_1**2*e_4 + 6*e_2*e_4 + 6*e_1*e_5 - 6*e_6` |
| 179 | `6a524da2` | `Row` | `e_2 in p` | `(p_1**2 - p_2)/2` |
| 180 | `c1b47fef` | `Row` | `e_3 in p` | `(p_1**3 - 3*p_1*p_2 + 2*p_3)/6` |
| 181 | `1167be68` | `Row` | `e_4 in p` | `(p_1**4 - 6*p_1**2*p_2 + 3*p_2**2 + 8*p_1*p_3 - 6*p_4)/24` |
| 182 | `2ddf1ff5` | `Row` | `e_5 in p` | `(p_1**5 - 10*p_1**3*p_2 + 15*p_1*p_2**2 + 20*p_1**2*p_3 - 20*p_2*p_3 - 30*p_1*p_4 + 24*p_5)/120` |
| 183 | `51d8e64c` | `Row` | `h_2 in e` | `e_1**2 - e_2` |
| 184 | `ec20b355` | `Row` | `h_3 in e` | `e_1**3 - 2*e_1*e_2 + e_3` |
| 185 | `5539d37a` | `Row` | `h_4 in e` | `e_1**4 - 3*e_1**2*e_2 + e_2**2 + 2*e_1*e_3 - e_4` |
| 186 | `5ed8fac3` | `Row` | `h_2 in p` | `(p_1**2 + p_2)/2` |
| 187 | `d7209246` | `Row` | `h_3 in p` | `(p_1**3 + 3*p_1*p_2 + 2*p_3)/6` |
| 188 | `4239b591` | `Row` | `h_4 in p` | `(p_1**4 + 6*p_1**2*p_2 + 3*p_2**2 + 8*p_1*p_3 + 6*p_4)/24` |
| 189 | `952da3f6` | `Row` | `Monomial m_(2,1) in e (3 variables)` | `e_1*e_2 - 3*e_3 (m_(2,1) = sum over i != j of x_i**2 * x_j)` |
| 190 | `1cc76adb` | `Row` | `Sum of squares times sum sum_(i != j) x_i**2 * x_j` | `p_1*p_2 - p_3` |
| 191 | `4b635cec` | `Row` | `sum_(i<j) x_i**2 * x_j**2` | `e_2**2 - 2*e_1*e_3 + 2*e_4` |
| 192 | `8d43dc23` | `Row` | `Sum of 1/x_i` | `e_(n-1)/e_n; sum of 1/x_i**2 = (e_(n-1)**2 - 2*e_n*e_(n-2))/e_n**2 (n variables, e_n != 0)` |
| | | | **Schur functions** | |
| 193 | `79a880e9` | `Row` | `Jacobi-Trudi (complete form) s_lambda` | `det(h_(lambda_i - i + j))_(1<=i,j<=l(lambda)); s_(k) = h_k` |
| 194 | `2034fc56` | `Row` | `Jacobi-Trudi (elementary form) s_lambda` | `det(e_(lambda'_i - i + j)) with lambda' the conjugate partition; s_(1**k) = e_k` |
| 195 | `324f644a` | `Row` | `Bialternant formula s_lambda(x_1..x_n)` | `det(x_i**(lambda_j + n - j)) / det(x_i**(n - j)) (ratio of alternants, Vandermonde in the denominator)` |
| 196 | `d20848de` | `Row` | `s_(2,1) in e and h` | `e_1*e_2 - e_3 = h_1*h_2 - h_3` |
| 197 | `92f7707b` | `Row` | `s_(2,2) in h and e` | `h_2**2 - h_1*h_3 = e_2**2 - e_1*e_3` |
| 198 | `a5a04b23` | `Row` | `Cauchy identity prod_(i,j) 1/(1 - x_i*y_j)` | `sum over partitions lambda of s_lambda(x)*s_lambda(y)` |
| 199 | `ca5e1fe3` | `Row` | `Pieri rule h_k * s_lambda` | `sum of s_mu over mu obtained from lambda by adding a horizontal strip of size k` |
| 200 | `9f1ae05f` | `Row` | `Hook content formula s_lambda(1, ..., 1) (n ones)` | `prod over boxes (n + content)/hook length = dimension of the GL_n irrep` |
| 201 | `a5a357c5` | `Row` | `Hook length formula f^lambda (number of standard Young tableaux)` | `n!/prod of hook lengths; sum over lambda of (f^lambda)**2 = n!` |
| 202 | `aebb850a` | `Row` | `Frobenius character formula p_mu` | `sum_lambda chi^lambda(mu) * s_lambda over partitions lambda of n` |
| | | | **Vieta formulas for low degree** | |
| 203 | `759bea1b` | `Row` | `Quadratic a*x**2 + b*x + c roots r_1, r_2` | `r_1 + r_2 = -b/a; r_1*r_2 = c/a; a*x**2 + b*x + c = a*(x - r_1)*(x - r_2)` |
| 204 | `0c77d382` | `Row` | `Quadratic root power sums` | `r_1**2 + r_2**2 = (b**2 - 2*a*c)/a**2; r_1**3 + r_2**3 = (3*a*b*c - b**3)/a**3; 1/r_1 + 1/r_2 = -b/c` |
| 205 | `64fe372e` | `Row` | `Quadratic root difference` | `abs(r_1 - r_2) = sqrt(b**2 - 4*a*c)/abs(a) (real a, b, c with b**2 >= 4*a*c)` |
| 206 | `df695776` | `Row` | `Quadratic from roots` | `x**2 - (r_1 + r_2)*x + r_1*r_2` |
| 207 | `c826b023` | `Row` | `Cubic a*x**3 + b*x**2 + c*x + d roots r_1, r_2, r_3` | `e_1 = -b/a; e_2 = c/a; e_3 = -d/a` |
| 208 | `09fd017e` | `Row` | `Cubic power sums` | `sum r_i**2 = (b**2 - 2*a*c)/a**2; sum r_i**3 = (-b**3 + 3*a*b*c - 3*a**2*d)/a**3` |
| 209 | `7b2065fb` | `Row` | `Cubic reciprocal-root sum` | `1/r_1 + 1/r_2 + 1/r_3 = -c/d (d != 0)` |
| 210 | `2ac3db88` | `Row` | `Quartic a*x**4 + b*x**3 + c*x**2 + d*x + e` | `e_1 = -b/a; e_2 = c/a; e_3 = -d/a; e_4 = e/a` |
| 211 | `caa87a3c` | `Row` | `Monic polynomial from roots prod_(i=1..n) (x - r_i)` | `sum_(k=0..n) (-1)**k * e_k(r) * x**(n-k)` |
| 212 | `7215b777` | `Row` | `Polynomial with scaled roots k*r_i` | `k**n * P(x/k)` |
| 213 | `4e845167` | `Row` | `Polynomial with shifted roots r_i + s` | `P(x - s)` |
| 214 | `be49d3be` | `Row` | `Reciprocal polynomial x**n * P(1/x)` | `coefficients reversed; roots 1/r_i (a_0 != 0)` |
| 215 | `2bf54248` | `Row` | `Squared-root polynomial (Graeffe step) Q(x**2)` | `(-1)**n * P(x)*P(-x) where Q has roots r_i**2` |


#### P03.C05 Discriminants, Resultants & Inequality Identities Table  (leaves 216..256, 41 leaves)

| ord | key | kind | expression | identity |
|---:|:---|:---|:---|:---|
| | | | **Discriminants of low-degree polynomials** | |
| 216 | `1e06105d` | `Row` | `Quadratic a*x**2 + b*x + c` | `Disc = b**2 - 4*a*c; two distinct real roots iff Disc > 0, double root iff 0, complex-conjugate pair iff < 0 (real coefficients)` |
| 217 | `c6b4a959` | `Row` | `Cubic a*x**3 + b*x**2 + c*x + d` | `Disc = b**2*c**2 - 4*a*c**3 - 4*b**3*d - 27*a**2*d**2 + 18*a*b*c*d` |
| 218 | `b3820fb2` | `Row` | `Depressed cubic t**3 + p*t + q` | `Disc = -4*p**3 - 27*q**2; three distinct real roots iff Disc > 0, one real root and two complex iff Disc < 0` |
| 219 | `026b3e74` | `Row` | `Quartic discriminant of a*x**4 + b*x**3 + c*x**2 + d*x + e` | `Disc = 256*a**3*e**3 - 192*a**2*b*d*e**2 - 128*a**2*c**2*e**2 + 144*a**2*c*d**2*e - 27*a**2*d**4 + 144*a*b**2*c*e**2 - 6*a*b**2*d**2*e - 80*a*b*c**2*d*e + 18*a*b*c*d**3 + 16*a*c**4*e - 4*a*c**3*d**2 - 27*b**4*e**2 + 18*b**3*c*d*e - 4*b**3*d**3 - 4*b**2*c**3*e + b**2*c**2*d**2` |
| 220 | `7ec0fce7` | `Row` | `Depressed quartic t**4 + p*t**2 + q*t + r` | `Disc = 16*p**4*r - 4*p**3*q**2 - 128*p**2*r**2 + 144*p*q**2*r - 27*q**4 + 256*r**3` |
| 221 | `6538d9be` | `Row` | `Binomial x**n + a` | `Disc = (-1)**(n*(n-1)/2) * n**n * a**(n-1)` |
| 222 | `3f542cd5` | `Row` | `Trinomial x**n + p*x + q` | `Disc = (-1)**(n*(n-1)/2) * (n**n * q**(n-1) + (-1)**(n-1) * (n-1)**(n-1) * p**n)` |
| 223 | `b558873b` | `Row` | `Disc of a product` | `Disc(f*g) = Disc(f) * Disc(g) * Res(f, g)**2` |
| 224 | `94120e62` | `Row` | `Disc of Phi_p, p prime` | `(-1)**((p-1)/2) * p**(p-2) (p odd); Disc(Phi_3) = -3, Disc(Phi_5) = 125, Disc(Phi_7) = -16807` |
| 225 | `bf1c73f5` | `Row` | `Disc of Phi_n` | `(-1)**(phi(n)/2) * n**phi(n) / prod_(p \| n) p**(phi(n)/(p-1)) (n >= 3); Disc(Phi_4) = -4, Disc(Phi_6) = -3, Disc(Phi_12) = 144` |
| 226 | `b5fb4bb9` | `Row` | `Disc of Chebyshev T_n` | `2**((n-1)**2) * n**n (n >= 1, T_n with leading coefficient 2**(n-1)): zeros cos((2k-1)*pi/(2n)) are real and distinct` |
| 227 | `a445550e` | `Row` | `Disc of Legendre-type orthogonal polynomials` | `nonzero real because all n zeros are real and simple (Sturm separation)` |
| | | | **Resultants** | |
| 228 | `b5a510d6` | `Row` | `Resultant of a linear factor Res(x - r, g)` | `g(r)` |
| 229 | `0555edab` | `Row` | `Resultant antisymmetry` | `Res(f, g) = (-1)**(deg f * deg g) * Res(g, f)` |
| 230 | `03b4b9f0` | `Row` | `Resultant multiplicativity` | `Res(f, g*h) = Res(f, g) * Res(f, h)` |
| 231 | `bc2c9bc1` | `Row` | `Resultant with the derivative` | `Res(f, f') = (-1)**(n*(n-1)/2) * a_n * Disc(f)` |
| 232 | `ce74fc5e` | `Row` | `Resultant of two monic quadratics x**2 + p*x + q and x**2 + r*x + s` | `(q - s)**2 + (p - r)*(p*s - q*r)` |
| 233 | `cb13772f` | `Row` | `Resultant of x**n - 1 with x - r` | `r**n - 1` |
| 234 | `05db1366` | `Row` | `Resultant of cyclotomic polynomials Res(Phi_m, Phi_n), m > n >= 1` | `p**phi(n) if m/n is a power of the prime p; 1 otherwise (Apostol)` |
| 235 | `214d8cd6` | `Row` | `Cyclotomic value Phi_n(1)` | `p if n = p**k (k >= 1); 1 if n has at least two distinct prime factors; 0 for n = 1` |
| 236 | `3550d6cf` | `Row` | `Elimination via resultant, f(x, y) = g(x, y) = 0` | `Res_x(f, g) (a polynomial in y) vanishes at the y-coordinates of every common solution (extension theorem applies when the leading coefficients do not vanish)` |
| 237 | `65280630` | `Row` | `Bezout resultant (Bezoutian) of degree n polynomials` | `determinant of the n x n symmetric Bezout matrix; equals Res(f, g) up to the sign (-1)**(n*(n-1)/2) and a power of the leading coefficient` |
| 238 | `58ff61f4` | `Row` | `Subresultant gcd criterion` | `deg gcd(f, g) = k iff the first k-1 principal subresultant coefficients vanish and the k-th does not` |
| | | | **Determinants with product formulas** | |
| 239 | `998b0963` | `Row` | `Vandermonde 3 x 3 det([[1, x, x**2], [1, y, y**2], [1, z, z**2]])` | `(y - x)*(z - x)*(z - y)` |
| 240 | `a8556992` | `Row` | `Vandermonde n x n` | `prod_(i<j) (x_j - x_i); squared equals the discriminant of prod (t - x_i)` |
| 241 | `ddfbc341` | `Row` | `Cauchy determinant det(1/(x_i + y_j))` | `prod_(i<j) (x_j - x_i)*(y_j - y_i) / prod_(i,j) (x_i + y_j)` |
| 242 | `7880c8b8` | `Row` | `Circulant 3 x 3 det([[a, b, c], [c, a, b], [b, c, a]])` | `a**3 + b**3 + c**3 - 3*a*b*c = prod_(k=0..2) (a + b*w**k + c*w**(2*k))` |
| 243 | `2d6b3d88` | `Row` | `Circulant n x n` | `prod_(k=0..n-1) (c_0 + c_1*w**k + ... + c_(n-1)*w**(k*(n-1))), w = e**(2*pi*i/n)` |
| 244 | `6f7f44f9` | `Row` | `Heron's formula in product form` | `16*Area**2 = (a + b + c)*(-a + b + c)*(a - b + c)*(a + b - c) for a triangle with sides a, b, c` |
| | | | **Schur, Muirhead, AM-GM and Newton inequalities as identities** | |
| 245 | `512d31ae` | `Row` | `Schur t = 1 (a, b, c >= 0) a*(a-b)*(a-c) + b*(b-a)*(b-c) + c*(c-a)*(c-b)` | `a**3 + b**3 + c**3 + 3*a*b*c - sum_sym a**2*b = e_1**3 - 4*e_1*e_2 + 9*e_3 >= 0` |
| 246 | `95a6e1a5` | `Row` | `Schur t = 2 a**2*(a-b)*(a-c) + b**2*(b-a)*(b-c) + c**2*(c-a)*(c-b)` | `a**4 + b**4 + c**4 + a*b*c*(a + b + c) - sum_sym a**3*b >= 0 for all real a, b, c` |
| 247 | `c638d5eb` | `Row` | `Schur general statement` | `for x, y, z >= 0 and real t > 0: x**t*(x-y)*(x-z) + y**t*(y-x)*(y-z) + z**t*(z-x)*(z-y) >= 0, equality iff x = y = z (for t = 1 also when two variables are equal and the third is 0)` |
| 248 | `736f719f` | `Row` | `Muirhead's inequality` | `if (alpha) majorizes (beta) then sum_sym x_1**alpha_1 ... x_n**alpha_n >= sum_sym x_1**beta_1 ... x_n**beta_n for x_i > 0, with equality iff all x_i equal or alpha = beta` |
| 249 | `31bb56ff` | `Row` | `AM-GM defect, n = 2 (a + b)/2 - sqrt(a*b)` | `(sqrt(a) - sqrt(b))**2/2 (a, b >= 0)` |
| 250 | `f81dbb08` | `Row` | `AM-GM for three cubes a**3 + b**3 + c**3 - 3*a*b*c` | `(a + b + c)*((a - b)**2 + (b - c)**2 + (c - a)**2)/2 >= 0 for a, b, c >= 0 (gives AM-GM for n = 3)` |
| 251 | `5aed369c` | `Row` | `Sum of squares vs products (real a, b, c) a**2 + b**2 + c**2 - a*b - b*c - c*a` | `((a - b)**2 + (b - c)**2 + (c - a)**2)/2 >= 0` |
| 252 | `0072d031` | `Row` | `Newton's inequalities (real x_i, E_k = e_k/C(n, k))` | `E_k**2 >= E_(k-1)*E_(k+1) for 1 <= k <= n-1` |
| 253 | `fab9315f` | `Row` | `Maclaurin's inequalities (x_i > 0)` | `E_1 >= E_2**(1/2) >= E_3**(1/3) >= ... >= E_n**(1/n), E_k = e_k/C(n, k); the extreme ends are AM-GM` |
| 254 | `5f18c4c1` | `Row` | `Cauchy-Schwarz in Engel form (Titu / Sedrakyan)` | `sum a_i**2/b_i >= (sum a_i)**2/(sum b_i) for b_i > 0` |
| 255 | `22a2f633` | `Row` | `Nesbitt's inequality (a, b, c > 0) a/(b + c) + b/(a + c) + c/(a + b)` | `>= 3/2, with equality iff a = b = c` |
| 256 | `84e43792` | `Row` | `Lagrange multiplier-free sum of squares a**2 + b**2 + c**2` | `>= (a + b + c)**2/3 (QM-AM / Cauchy-Schwarz)` |


### Part P04 — FACTORING TECHNIQUES, IRREDUCIBILITY CRITERIA, CYCLOTOMIC STRUCTURE & FACTORIZATION OVER Q, R, C, GAUSSIAN AND EISENSTEIN INTEGERS AND FINITE FIELDS  (leaves 257..511)


#### P04.C01 Core Rules  (leaves 257..295, 39 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 257 | `835f7fa6` | `Rule` | `Greatest Common Factor and Content` | `extract content(f) = gcd of coefficients, then f = content(f)*primitive_part(f); in Z[x] and in K[x1..xn] always factor out the GCF first` |
| 258 | `670b7936` | `Rule` | `Factoring by Grouping` | `a*x + a*y + b*x + b*y = (a + b)*(x + y); for 4 terms pair so that each pair shares a common factor` |
| 259 | `5a36c2d5` | `Rule` | `Quadratic ac-Method` | `a*x**2 + b*x + c with integers: find integers m, n with m*n = a*c and m + n = b, then split b*x = m*x + n*x and group; exists iff b**2 - 4*a*c is a perfect square` |
| 260 | `f783d1c1` | `Rule` | `Rational Root Theorem` | `integer polynomial sum a_k*x**k with a rational root p/q (gcd(p, q) = 1) has p dividing a_0 and q dividing a_n; each rational root r gives a linear factor (q*x - p)` |
| 261 | `035c0c0b` | `Rule` | `Factor Theorem & Multiplicity` | `(x - r) divides P iff P(r) = 0; r has multiplicity m iff P(r) = P'(r) = ... = P**(m-1)(r) = 0 and P**(m)(r) != 0 (characteristic 0)` |
| 262 | `27262894` | `Rule` | `Gauss's Lemma (Factorization)` | `if a primitive f in Z[x] factors as g*h in Q[x], then f = g1*h1 in Z[x] with g1, h1 rational multiples of g, h; so Z[x] and Q[x] irreducibility of primitive polynomials agree` |
| 263 | `797566a5` | `Rule` | `Z[x] is a UFD` | `Z[x], K[x1..xn] (K field), and Z[x1..xn] are unique factorization domains although not principal ideal domains beyond K[x]` |
| 264 | `a35fbc6c` | `Rule` | `Eisenstein with Shift` | `if f(x + c) satisfies Eisenstein for some prime p and integer c, then f is irreducible over Q; example Phi_p(x + 1) = sum_(k=0..p-1) C(p, k+1)*x**k has Eisenstein prime p` |
| 265 | `63a72a17` | `Rule` | `Reduction Modulo p Criterion` | `if f in Z[x] is primitive, p does not divide the leading coefficient and f mod p is irreducible over F_p, then f is irreducible over Q; the converse fails (x**4 + 1)` |
| 266 | `f4552eb3` | `Rule` | `Factor Degrees via Several Primes` | `degrees of the irreducible factors of f over Q are sums of the degree multisets of f mod p for each prime p not dividing a_n*Disc(f)` |
| 267 | `4a2cf81f` | `Rule` | `Dedekind's Theorem on Frobenius Cycle Type` | `for a prime p not dividing Disc(f), the degrees of the irreducible factors of f mod p equal the cycle lengths of a Frobenius element in Gal(f); Chebotarev gives each cycle type's density` |
| 268 | `ed12e6c0` | `Rule` | `Perron's Criterion` | `x**n + a_(n-1)*x**(n-1) + ... + a_0 in Z[x] with a_0 != 0 and abs(a_(n-1)) > 1 + abs(a_(n-2)) + ... + abs(a_0) is irreducible over Q` |
| 269 | `474c8986` | `Rule` | `Cohn's Criterion` | `if p = sum a_i*10**i is prime with digits 0 <= a_i <= 9, then sum a_i*x**i is irreducible over Q; Brillhart-Filaseta-Odlyzko extend this to any base b >= 2` |
| 270 | `adca4abd` | `Rule` | `Capelli's Theorem` | `x**n - a is irreducible over a field K iff a is not a p-th power in K for any prime p dividing n, and a is not of the form -4*b**4 for b in K when 4 divides n` |
| 271 | `eff349a8` | `Rule` | `Dumas's Criterion (Newton Polygon)` | `for prime p, if the p-adic Newton polygon of f has a single segment whose slope has denominator equal to deg f, then f is irreducible over Q; Eisenstein is the case of slope 1/n` |
| 272 | `6b76e5fb` | `Rule` | `Hilbert Irreducibility Theorem` | `if f(t, x) is irreducible over Q(t), then f(t0, x) is irreducible over Q for a Hilbert set of integer t0 (including all but a thin set), so random specializations preserve irreducibility` |
| 273 | `fec4fc46` | `Rule` | `Kronecker's Method` | `a polynomial f in Z[x] of degree n has a factor of degree d <= n/2 iff some interpolation through values g(a_i) \| f(a_i) at d+1 integers a_i (each a divisor of f(a_i)) produces an integer polynomial dividing f; finite but exponential search` |
| 274 | `201edcad` | `Rule` | `Hensel's Lemma (Linear Lifting)` | `if f = g*h mod p with g, h coprime mod p, then for every k there are g_k, h_k with f = g_k*h_k mod p**k, unique when g_k, h_k are monic and congruent to g, h mod p` |
| 275 | `c505e02e` | `Rule` | `Hensel's Lemma (Quadratic Lifting)` | `lifting f = g*h mod m to mod m**2 using s*g + t*h = 1 mod m: g' = g + t*e, h' = h + s*e with e = f - g*h; precision doubles each step` |
| 276 | `d03dd73c` | `Rule` | `Berlekamp's Algorithm: for squarefree f of degree n over F_q, the Berlekamp subalgebra {g : g**q = g mod f} has dimension equal to the number of irreducible factors; nullspace of Q - I where Q is the matrix of Frobenius g` | `g**q mod f, then gcd(f, g - s) for s in F_q splits f` |
| 277 | `c37d1979` | `Rule` | `Distinct-Degree Factorization` | `for squarefree f over F_q, gcd(f, x**(q**d) - x) is the product of all irreducible factors of f whose degree divides d; iterating d = 1, 2, ... separates factors by degree` |
| 278 | `3c584bcd` | `Rule` | `Equal-Degree Factorization (Cantor-Zassenhaus)` | `for odd q and f a product of irreducibles of degree d, for random g with deg g < deg f the polynomial gcd(f, g**((q**d - 1)/2) - 1) is a nontrivial factor with probability at least 1/2 (char 2 uses the trace polynomial)` |
| 279 | `32489355` | `Rule` | `Yun's Squarefree Factorization (Characteristic 0)` | `with a_0 = gcd(f, f'), b_1 = f/a_0, c_1 = f'/a_0, d_1 = c_1 - b_1', iterate a_i = gcd(b_i, d_i) to obtain f = prod a_i**i with each a_i squarefree and pairwise coprime in O(M(n) log n) time` |
| 280 | `9d982521` | `Rule` | `Squarefree Factorization in Characteristic p` | `if f' = 0 then f = g(x**p) = g(x)**p over a perfect field of characteristic p; otherwise gcd(f, f') removes repeated factors and the p-th-power part is handled by taking p-th roots` |
| 281 | `25606dd3` | `Rule` | `Zassenhaus Algorithm` | `factor f mod a suitable prime p, Hensel-lift to modulus p**k exceeding twice the Landau-Mignotte bound, then try all subsets of lifted factors as candidate integer factors (exponential in the number of modular factors in the worst case)` |
| 282 | `bdb8d69e` | `Rule` | `van Hoeij's Knapsack / LLL Recombination` | `replace Zassenhaus's subset search by lattice reduction of a lattice built from the p-adic logarithmic derivatives of lifted factors, giving polynomial time in practice for Swinnerton-Dyer-type inputs` |
| 283 | `7d103b53` | `Rule` | `Lenstra-Lenstra-Lovasz Factoring Theorem` | `a polynomial of degree n in Z[x] with coefficients of Euclidean norm at most B can be factored over Q deterministically in time polynomial in n and log B (the original bound is O(n**12 + n**9*(log B)**3))` |
| 284 | `c9faf6eb` | `Rule` | `LLL Reduced Basis` | `a delta-LLL-reduced basis b_1..b_n of a lattice satisfies norm(b_1) <= (4/(4*delta - 3))**((n-1)/4) * det**(1/n); for delta = 3/4 this is 2**((n-1)/4) * det**(1/n)` |
| 285 | `13a75e96` | `Rule` | `Landau-Mignotte Bound` | `for g dividing f in Z[x] with deg g = m, M(g) <= M(f) <= norm_2(f) and norm_1(g) <= 2**m * M(g); hence coefficients of any factor g are at most 2**m * norm_2(f) in absolute value` |
| 286 | `efe8e796` | `Rule` | `Number of Irreducibles over F_q` | `N_q(n) = (1/n) * sum_(d \| n) mu(d) * q**(n/d); x**(q**n) - x is the product of all monic irreducibles over F_q of degree dividing n` |
| 287 | `7ddd58d1` | `Rule` | `Existence of Irreducibles & Primitive Polynomials` | `F_q[x] has an irreducible polynomial of every degree n >= 1; the number of primitive polynomials of degree n over F_q is phi(q**n - 1)/n` |
| 288 | `927a082b` | `Rule` | `Cyclotomic Factorization of x**n - 1` | `x**n - 1 = prod_(d \| n) Phi_d(x); Phi_n(x) = prod_(d \| n) (x**d - 1)**mu(n/d) has integer coefficients, degree phi(n), is monic, irreducible over Q, and palindromic for n >= 2` |
| 289 | `2d6af0d8` | `Rule` | `Cyclotomic Recurrences` | `Phi_(2n)(x) = Phi_n(-x) for odd n >= 3; Phi_(p*n)(x) = Phi_n(x**p) if p divides n and Phi_(p*n)(x) = Phi_n(x**p)/Phi_n(x) if p does not divide n; Phi_n(x) = Phi_(rad n)(x**(n/rad n))` |
| 290 | `fa0f2506` | `Rule` | `Cyclotomic Polynomials Modulo p` | `if p does not divide n, Phi_n mod p factors into phi(n)/d distinct irreducibles of degree d = ord_n(p); if n = p**k*m with p nmid m then Phi_n = Phi_m**(phi(p**k)) mod p` |
| 291 | `6145274f` | `Rule` | `Cyclotomic Coefficients` | `all coefficients of Phi_n are in {-1, 0, 1} for n < 105 (Phi_105 has coefficient -2); for n = p*q (two odd primes) coefficients lie in {-1, 0, 1} (Migotti); coefficient heights are unbounded over all n (Erdos, Bateman)` |
| 292 | `2fb7e0ba` | `Rule` | `Gauss's Decomposition of Phi_p` | `4*Phi_p(x) = Y(x)**2 - (-1)**((p-1)/2) * p * Z(x)**2 with Y, Z integer polynomials (Gauss for odd prime p)` |
| 293 | `0b5d4b26` | `Rule` | `Aurifeuillian Factorization (Sophie Germain Case)` | `4*y**4 + 1 = (2*y**2 + 2*y + 1)*(2*y**2 - 2*y + 1); consequently 2**(4k+2) + 1 = (2**(2k+1) + 2**(k+1) + 1)*(2**(2k+1) - 2**(k+1) + 1), a factorization of Phi-type numbers beyond the algebraic one` |
| 294 | `3b51311e` | `Rule` | `Chebotarev-Factorization Dictionary` | `irreducible factorization of f modulo p reflects the splitting of p in Q(root of f); p splits completely iff f has deg f roots mod p (p nmid Disc)` |
| 295 | `fbede83b` | `Rule` | `Hadamard Bound for Mignotte-Type Estimates` | `abs(det A) <= prod_i norm_2(row_i(A)); used to bound resultant and lifting precision in modular algorithms` |


#### P04.C02 Factoring Techniques & Irreducibility Table  (leaves 296..358, 63 leaves)

| ord | key | kind | expression | factorization or criterion |
|---:|:---|:---|:---|:---|
| | | | **Elementary techniques with worked identities** | |
| 296 | `906c4d17` | `Row` | `GCF example 6*x**2*y + 9*x*y**2` | `3*x*y*(2*x + 3*y)` |
| 297 | `488b10ad` | `Row` | `Grouping example x**3 - 3*x**2 + 2*x - 6` | `(x - 3)*(x**2 + 2)` |
| 298 | `861e7f6d` | `Row` | `Grouping example a*c + a*d + b*c + b*d` | `(a + b)*(c + d)` |
| 299 | `f936f772` | `Row` | `ac-method example 6*x**2 + 11*x - 10` | `6*x**2 + 15*x - 4*x - 10 = (3*x - 2)*(2*x + 5)` |
| 300 | `220d7f17` | `Row` | `Monic quadratic x**2 + (p + q)*x + p*q` | `(x + p)*(x + q)` |
| 301 | `69dfe08c` | `Row` | `Perfect-square trinomial a**2 +- 2*a*b + b**2` | `(a +- b)**2` |
| 302 | `efa6f246` | `Row` | `Quadratic over Q a*x**2 + b*x + c` | `factors over Q iff b**2 - 4*a*c is the square of a rational; then a*(x - r_1)*(x - r_2) with r = (-b +- sqrt(b**2 - 4*a*c))/(2*a)` |
| 303 | `1208148f` | `Row` | `Difference of squares of expressions A**2 - B**2` | `(A - B)*(A + B) (A, B any commuting expressions)` |
| 304 | `54916f90` | `Row` | `Add-and-subtract a square x**4 + x**2 + 1` | `(x**2 + 1)**2 - x**2 = (x**2 + x + 1)*(x**2 - x + 1)` |
| 305 | `913d6ee8` | `Row` | `Add-and-subtract a square x**4 + 64` | `(x**2 + 8)**2 - 16*x**2 = (x**2 + 4*x + 8)*(x**2 - 4*x + 8)` |
| 306 | `623a3af4` | `Row` | `Biquadratic x**4 + p*x**2 + q (q > 0, 2*sqrt(q) >= p)` | `(x**2 + sqrt(q))**2 - (2*sqrt(q) - p)*x**2 = (x**2 + sqrt(2*sqrt(q) - p)*x + sqrt(q))*(x**2 - sqrt(2*sqrt(q) - p)*x + sqrt(q))` |
| 307 | `58000dc0` | `Row` | `Biquadratic via substitution x**4 - 5*x**2 + 4` | `(x**2 - 1)*(x**2 - 4) = (x - 1)*(x + 1)*(x - 2)*(x + 2)` |
| 308 | `45b7ce5b` | `Row` | `Substitution u = x**3, x**6 - 7*x**3 - 8` | `(x**3 - 8)*(x**3 + 1) = (x - 2)*(x**2 + 2*x + 4)*(x + 1)*(x**2 - x + 1)` |
| 309 | `3ba9868c` | `Row` | `Palindromic quartic x**4 + 3*x**3 + 4*x**2 + 3*x + 1` | `(x**2 + x + 1)*(x**2 + 2*x + 1) = (x**2 + x + 1)*(x + 1)**2 (u = x + 1/x)` |
| 310 | `314429a4` | `Row` | `Rational-root cubic 2*x**3 - 3*x**2 - 3*x + 2` | `(x + 1)*(x - 2)*(2*x - 1)` |
| 311 | `4fde8ddf` | `Row` | `Factor-theorem cubic x**3 - 6*x**2 + 11*x - 6` | `(x - 1)*(x - 2)*(x - 3)` |
| 312 | `88d366a3` | `Row` | `x**5 + x + 1 over Z` | `(x**2 + x + 1)*(x**3 - x**2 + 1)` |
| 313 | `5cb331c1` | `Row` | `x**5 + x**4 + 1 over Z` | `(x**2 + x + 1)*(x**3 - x + 1)` |
| 314 | `552908ca` | `Row` | `x**8 + x**4 + 1 over Z` | `(x**4 + x**2 + 1)*(x**4 - x**2 + 1) = (x**2 + x + 1)*(x**2 - x + 1)*(x**4 - x**2 + 1)` |
| 315 | `b696e102` | `Row` | `x**4 - 1 over Z, R, C` | `(x - 1)*(x + 1)*(x**2 + 1) over Z and R; (x - 1)*(x + 1)*(x - i)*(x + i) over C` |
| 316 | `e41f9381` | `Row` | `x**4 - 16 over Z` | `(x - 2)*(x + 2)*(x**2 + 4)` |
| 317 | `a9354053` | `Row` | `x**3 - 1 over R, C` | `(x - 1)*(x**2 + x + 1) over R; (x - 1)*(x - w)*(x - w**2) over C with w = e**(2*pi*i/3)` |
| 318 | `b198cfd4` | `Row` | `Fourth-power difference a**4 - b**4` | `(a - b)*(a + b)*(a**2 + b**2)` |
| 319 | `f54cd199` | `Row` | `a**4 + a**2*b**2 + b**4 over R` | `(a**2 + a*b + b**2)*(a**2 - a*b + b**2)` |
| 320 | `95395a7f` | `Row` | `x**2 + y**2 over Z[i] and over R` | `(x + i*y)*(x - i*y) over Z[i]; irreducible over R` |
| 321 | `5f9cc364` | `Row` | `x**2 + x*y + y**2 over Z[w]` | `(x - w*y)*(x - w**2*y), w = e**(2*pi*i/3)` |
| 322 | `1d51c84a` | `Row` | `x**2 - x*y + y**2 over Z[w]` | `(x + w*y)*(x + w**2*y), w = e**(2*pi*i/3)` |
| 323 | `42e6d00c` | `Row` | `Elementary quartic x**4 + 6*x**3 + 11*x**2 + 6*x` | `x*(x + 1)*(x + 2)*(x + 3)` |
| 324 | `ea5c682a` | `Row` | `Product of four consecutive integers plus one n*(n+1)*(n+2)*(n+3) + 1` | `(n**2 + 3*n + 1)**2` |
| | | | **Irreducibility tests applied to specific polynomials** | |
| 325 | `ff5a952b` | `Row` | `Eisenstein, p = 2: x**5 - 2` | `irreducible over Q; Capelli: also irreducible because 2 is not a p-th power for any prime p dividing 5` |
| 326 | `ecc1293e` | `Row` | `Eisenstein, p = 3: x**4 + 3*x**3 + 6*x + 3` | `coefficients 3, 0, 6, 3 divisible by 3, 9 does not divide 3: irreducible over Q` |
| 327 | `7aa66871` | `Row` | `Eisenstein after shift: x**2 + x + 1 -> (x + 1)**2 + (x + 1) + 1` | `x**2 + 3*x + 3, Eisenstein at p = 3: irreducible over Q` |
| 328 | `95d31d7e` | `Row` | `Phi_p(x + 1)` | `sum_(k=0..p-1) C(p, k+1)*x**k, Eisenstein at p: so Phi_p is irreducible over Q for every prime p` |
| 329 | `c7b409d7` | `Row` | `Reduction mod 3: x**3 - x + 1` | `no root in F_3 (values 1, 1, 1), degree 3: irreducible over F_3, hence over Q` |
| 330 | `ab14ed81` | `Row` | `Reduction mod p, x**p - x - 1` | `irreducible over F_p (Artin-Schreier) hence irreducible over Q for every prime p; x**5 - x - 1 is irreducible over Q` |
| 331 | `97268927` | `Row` | `Reduction mod p fails x**4 + 1` | `irreducible over Q (Phi_8) yet reducible modulo every prime` |
| 332 | `711b7871` | `Row` | `Reduction mod p fails x**4 - 10*x**2 + 1` | `irreducible over Q (minimal polynomial of sqrt(2) + sqrt(3)) yet reducible modulo every prime; Galois group V_4` |
| 333 | `1fc5c1be` | `Row` | `Perron example x**3 + 11*x**2 + 3*x + 2` | `abs(11) > 1 + 3 + 2: irreducible over Q` |
| 334 | `12448576` | `Row` | `Cohn example 113 = prime` | `x**2 + x + 3 is irreducible over Q (digits 1, 1, 3)` |
| 335 | `c6f559e4` | `Row` | `Cohn example 1031` | `x**3 + 3*x + 1 is irreducible over Q (digits 1, 0, 3, 1 of the prime 1031)` |
| 336 | `74aaafbe` | `Row` | `Capelli example x**4 + 4` | `reducible because 4 \| 4 and -4 = -4*1**4: x**4 + 4 = (x**2 + 2*x + 2)*(x**2 - 2*x + 2)` |
| 337 | `cf70e3d2` | `Row` | `Capelli example x**4 + 1 over Q` | `irreducible: 1 is not a square and not of the form -4*b**4 with b in Q; yet reducible over Q(sqrt(2)), Q(i), Q(sqrt(-2))` |
| 338 | `11cf9cd3` | `Row` | `Capelli example x**6 - 4 over Q` | `reducible (4 is a square): (x**3 - 2)*(x**3 + 2)` |
| 339 | `084dd518` | `Row` | `Capelli example x**3 - 2 over Q` | `irreducible; reducible over any field containing cbrt(2)` |
| 340 | `9644a522` | `Row` | `Dumas example x**3 + 4*x + 4` | `2-adic Newton polygon has the single segment from (0, 2) to (3, 0) with slope -2/3 (denominator 3 = degree): irreducible over Q_2 and over Q` |
| 341 | `72f58c32` | `Row` | `Kronecker example x**4 + 4` | `evaluating at 0, +-1 and trial divisors of 4, 5 finds the quadratic factors x**2 +- 2*x + 2` |
| 342 | `8dc69aea` | `Row` | `Hilbert irreducibility example x**2 - t over Q(t)` | `irreducible, and x**2 - t0 stays irreducible over Q for every integer t0 that is not a perfect square` |
| 343 | `34c6c593` | `Row` | `Landau-Mignotte example f = x**4 + 4 (norm_2(f) = sqrt(17))` | `any integer factor of degree 2 has coefficients at most 4*sqrt(17) in absolute value` |
| | | | **Hensel lifting, Berlekamp, Cantor-Zassenhaus and distinct-degree steps** | |
| 344 | `0a38d098` | `Row` | `Hensel step example x**2 - 2 mod 7` | `roots +-3 mod 7 lift to x = 3 + 7*t: 3**2 - 2 = 7, derivative 6 != 0 mod 7, so t = -1/6 = 1 mod 7: root 10 mod 49 (10**2 - 2 = 98 = 2*49)` |
| 345 | `8c04ef40` | `Row` | `Hensel for simple roots (Newton lifting) x_(k+1) = x_k - f(x_k)/f'(x_k)` | `if f(x_0) = 0 mod p and f'(x_0) != 0 mod p then f(x_k) = 0 mod p**(2**k) (quadratic p-adic convergence)` |
| 346 | `41b6c04d` | `Row` | `Frobenius matrix for Berlekamp` | `Q = matrix whose row i is the coefficient vector of x**(q*i) mod f; Berlekamp subalgebra = left kernel of (Q - I)` |
| 347 | `57d4e371` | `Row` | `Berlekamp count example x**4 + 1 over F_5` | `dim ker(Q - I) = 2 matching the two factors (x**2 - 2)*(x**2 + 2)` |
| 348 | `53a0d265` | `Row` | `Distinct-degree factorization example over F_2 x**7 - 1` | `gcd(x**7 - 1, x**2 - x) = x - 1 (degree 1); gcd(x**7 - 1, x**8 - x) = x**7 - 1, so after removing x - 1 the cubic factors (x**3 + x + 1)*(x**3 + x**2 + 1) remain, found at d = 3` |
| 349 | `5512abc0` | `Row` | `Equal-degree splitting over F_p (p odd, degree-d blocks)` | `split f_d by gcd(f_d, g**((p**d - 1)/2) - 1) for random g; expected O(log r) trials to separate r factors` |
| 350 | `f9ea85cb` | `Row` | `Zassenhaus recombination cost` | `at most 2**r subset tests for r modular factors; van Hoeij needs lattice dimension about r` |
| 351 | `10f7cc7b` | `Row` | `Factorization over Q complexity` | `deterministic polynomial time (Lenstra-Lenstra-Lovasz 1982); in practice Zassenhaus with van Hoeij recombination` |
| 352 | `1e41f7f9` | `Row` | `Berlekamp-Zassenhaus Swinnerton-Dyer worst case` | `f_n = prod over sign choices (x +- sqrt(2) +- sqrt(3) +- ... +- sqrt(p_n)) is irreducible over Q but has at least 2**(n-1) modular factors modulo every prime` |
| | | | **Z-factorization of special degree-4 and degree-6 forms** | |
| 353 | `9019f826` | `Row` | `x**4 - 4*x**2 + 16` | `(x**2 + 2*sqrt(3)*x + 4)*(x**2 - 2*sqrt(3)*x + 4) over R (irreducible over Q since it equals 16*Phi_12(x/2)-type scaled cyclotomic)` |
| 354 | `6bbbe5cd` | `Row` | `Hensel failure at a multiple root x**2 - p` | `the root 0 mod p has f'(0) = 0 mod p and does not lift: x**2 = p has no solution mod p**2` |
| 355 | `cbf0d0aa` | `Row` | `Cantor-Zassenhaus and Berlekamp complexity` | `both are randomized (or, for small characteristic, deterministic) algorithms polynomial in deg f and log q; Berlekamp is dominated by O(n**3) linear algebra plus about q gcds per factor, so it is practical only for small q` |
| 356 | `7cacf3e6` | `Row` | `Shoup baby-step giant-step distinct-degree step` | `replaces d successive Frobenius gcds by O(sqrt(n)) modular compositions` |
| 357 | `0dce8676` | `Row` | `Deterministic factorization over F_q` | `polynomial in n and the characteristic p (Berlekamp/Shoup); Evdokimov: quasi-polynomial n**(O(log n)) time under the generalized Riemann hypothesis` |
| 358 | `d22b6a57` | `Row` | `Multivariate factorization` | `reduce to a univariate problem by evaluating all but one variable at integers, factor, and Hensel-lift back in the evaluated variables (Wang, Kaltofen)` |


#### P04.C03 Finite Field Factorization Table  (leaves 359..476, 118 leaves)

| ord | key | kind | expression | factorization or count |
|---:|:---|:---|:---|:---|
| | | | **Counts of irreducible polynomials over small fields** | |
| 359 | `38b4d457` | `Row` | `Number of monic irreducible polynomials of degree n over F_2, n = 1..10` | `2, 1, 2, 3, 6, 9, 18, 30, 56, 99` |
| 360 | `e7a51238` | `Row` | `Number of monic irreducible polynomials of degree n over F_3, n = 1..10` | `3, 3, 8, 18, 48, 116, 312, 810, 2184, 5880` |
| 361 | `e36f9f92` | `Row` | `Number of monic irreducible polynomials of degree n over F_5, n = 1..10` | `5, 10, 40, 150, 624, 2580, 11160, 48750, 217000, 976248` |
| | | | **Standard factorizations of low-degree polynomials over F_p** | |
| 362 | `0deec958` | `Row` | `x**2 + 1 over F_2` | `(x+1)**2` |
| 363 | `0eeecaeb` | `Row` | `x**2 + 1 over F_3` | `x**2+1 (irreducible: -1 is a non-residue mod 3)` |
| 364 | `14eed45d` | `Row` | `x**2 + 1 over F_5` | `(x-2)*(x+2) (-1 is a residue mod p iff p = 1 mod 4)` |
| 365 | `c9ee7f86` | `Row` | `x**2 + 1 over F_13` | `(x-5)*(x+5) (5**2 = 25 = -1 mod 13)` |
| 366 | `67547a22` | `Row` | `x**2 + x + 1 over F_3` | `(x-1)**2` |
| 367 | `635473d6` | `Row` | `x**2 + x + 1 over F_7` | `(x-2)*(x-4) (reducible iff p = 3 or p = 1 mod 3)` |
| 368 | `615470b0` | `Row` | `x**2 + x + 1 over F_5` | `x**2+x+1 (irreducible since p = 2 mod 3)` |
| 369 | `3a069e06` | `Row` | `x**2 - 2 over F_7` | `(x-3)*(x+3) (2 is a residue mod p iff p = 1, 7 mod 8)` |
| 370 | `38069ae0` | `Row` | `x**2 - 2 over F_5` | `x**2-2 (irreducible: 2 is a non-residue mod 5)` |
| 371 | `81c93fda` | `Row` | `x**4 + 1 over F_2` | `(x+1)**4` |
| 372 | `82c9416d` | `Row` | `x**4 + 1 over F_3` | `(x**2+x+2)*(x**2+2*x+2)` |
| 373 | `7cc937fb` | `Row` | `x**4 + 1 over F_5` | `(x**2-2)*(x**2+2)` |
| 374 | `7ec93b21` | `Row` | `x**4 + 1 over F_7` | `(x**2+3*x+1)*(x**2-3*x+1)` |
| 375 | `32cd53c2` | `Row` | `x**4 + 1 over F_11` | `(x**2+3*x-1)*(x**2-3*x-1) (p = 3 mod 8: -2 is a residue, (x**2 + b*x - 1)*(x**2 - b*x - 1) with b**2 = -2)` |
| 376 | `2ccd4a50` | `Row` | `x**4 + 1 over F_17` | `(x-2)*(x+2)*(x-8)*(x+8) (p = 1 mod 8: splits completely)` |
| 377 | `4d5b1a3e` | `Row` | `x**8 + 1 over F_2` | `(x+1)**8` |
| 378 | `03f13281` | `Row` | `x**3 - 2 over F_5` | `(x-3)*(x**2+3*x+4) (one root, one irreducible quadratic)` |
| 379 | `01f12f5b` | `Row` | `x**3 - 2 over F_7` | `x**3-2 (irreducible: 2 is not a cube mod 7)` |
| 380 | `f0b75b22` | `Row` | `x**3 - 2 over F_31` | `(x-4)*(x-20)*(x-7) (2 is a cube mod 31 and 31 = 1 mod 3, so it splits completely)` |
| 381 | `56c0a6c0` | `Row` | `x**3 + x + 1 over F_2` | `x**3+x+1 (irreducible: no root in F_2)` |
| 382 | `8e1fc1f3` | `Row` | `x**4 + x + 1 over F_2` | `x**4+x+1 (irreducible and primitive: x has order 15)` |
| 383 | `9c5b890e` | `Row` | `x**5 + x**2 + 1 over F_2` | `x**5+x**2+1 (irreducible and primitive)` |
| 384 | `38864f9e` | `Row` | `x**5 + x + 1 over F_2` | `(x**2+x+1)*(x**3+x**2+1) (also Z-factorization (x**2 + x + 1)*(x**3 - x**2 + 1))` |
| 385 | `97efdb2d` | `Row` | `x**4 + x**2 + 1 over F_2` | `(x**2+x+1)**2` |
| 386 | `b7de9fa3` | `Row` | `x**4 - 10*x**2 + 1 over F_3` | `(x**2+1)**2 (minimal polynomial of sqrt(2) + sqrt(3): irreducible over Q yet reducible mod every prime)` |
| 387 | `bddea915` | `Row` | `x**4 - 10*x**2 + 1 over F_5` | `(x**2-2)*(x**2+2) (reducible mod every prime)` |
| 388 | `0a415c25` | `Row` | `x**3 - x + 1 over F_3` | `x**3-x+1 (Artin-Schreier x**p - x - a, irreducible for a != 0; hence irreducible over Q)` |
| 389 | `e62b1507` | `Row` | `x**5 - x - 1 over F_5` | `x**5-x-1 (Artin-Schreier; hence x**5 - x - 1 is irreducible over Q)` |
| 390 | `0e68fc08` | `Row` | `x**3 - 3*x + 1 over F_3` | `(x+1)**3 (cyclic cubic, discriminant 81; ramified at 3)` |
| 391 | `0f68fd9b` | `Row` | `x**3 - 3*x + 1 over F_2` | `x**3+x+1 (irreducible; x**3 - 3*x + 1 = 2*cos-type cubic)` |
| 392 | `487a2001` | `Row` | `x**8 - x over F_2` | `x*(x+1)*(x**3+x+1)*(x**3+x**2+1) (all irreducibles of degree dividing 3)` |
| 393 | `e610dfb6` | `Row` | `x**16 - x over F_2` | `x*(x+1)*(x**2+x+1)*(x**4+x+1)*(x**4+x**3+1)*(x**4+x**3+x**2+x+1) (all irreducibles of degree dividing 4)` |
| 394 | `95db4d1b` | `Row` | `x**9 - x over F_3` | `x*(x-1)*(x+1)*(x**2+1)*(x**2+x+2)*(x**2+2*x+2) (three linear and three quadratic irreducibles)` |
| 395 | `5fce6da5` | `Row` | `x**4 - x over F_2` | `x*(x+1)*(x**2+x+1) (x**4 - x has the degree-2 irreducible x**2 + x + 1 and no quartic factor)` |
| | | | **Cyclotomic polynomials over F_p (p does not divide n): explicit factorizations** | |
| 396 | `aa88b6d2` | `Row` | `Phi_3(x) over F_2` | `(x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 2, = ord_3(2))` |
| 397 | `1da7b6e0` | `Row` | `Phi_5(x) over F_2` | `(x**4 + x**3 + x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 4, = ord_5(2))` |
| 398 | `8899b976` | `Row` | `Phi_7(x) over F_2` | `(x**3 + x**2 + 1) * (x**3 + x + 1) (coefficients mod 2; 2 irreducible factor(s) of degree 3, = ord_7(2))` |
| 399 | `9a0c4224` | `Row` | `Phi_9(x) over F_2` | `(x**6 + x**3 + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 6, = ord_9(2))` |
| 400 | `92497f53` | `Row` | `Phi_11(x) over F_2` | `(x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 10, = ord_11(2))` |
| 401 | `86eaef51` | `Row` | `Phi_13(x) over F_2` | `(x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 12, = ord_13(2))` |
| 402 | `5090da97` | `Row` | `Phi_15(x) over F_2` | `(x**4 + x**3 + 1) * (x**4 + x + 1) (coefficients mod 2; 2 irreducible factor(s) of degree 4, = ord_15(2))` |
| 403 | `067d9325` | `Row` | `Phi_17(x) over F_2` | `(x**8 + x**5 + x**4 + x**3 + 1) * (x**8 + x**7 + x**6 + x**4 + x**2 + x + 1) (coefficients mod 2; 2 irreducible factor(s) of degree 8, = ord_17(2))` |
| 404 | `8ec9703b` | `Row` | `Phi_19(x) over F_2` | `(x**18 + x**17 + x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 18, = ord_19(2))` |
| 405 | `753ea1e4` | `Row` | `Phi_21(x) over F_2` | `(x**6 + x**5 + x**4 + x**2 + 1) * (x**6 + x**4 + x**2 + x + 1) (coefficients mod 2; 2 irreducible factor(s) of degree 6, = ord_21(2))` |
| 406 | `7e6f137a` | `Row` | `Phi_23(x) over F_2` | `(x**11 + x**10 + x**6 + x**5 + x**4 + x**2 + 1) * (x**11 + x**9 + x**7 + x**6 + x**5 + x + 1) (coefficients mod 2; 2 irreducible factor(s) of degree 11, = ord_23(2))` |
| 407 | `86d1b628` | `Row` | `Phi_25(x) over F_2` | `(x**20 + x**15 + x**10 + x**5 + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 20, = ord_25(2))` |
| 408 | `569fb3be` | `Row` | `Phi_27(x) over F_2` | `(x**18 + x**9 + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 18, = ord_27(2))` |
| 409 | `824db4bc` | `Row` | `Phi_29(x) over F_2` | `(x**28 + x**27 + x**26 + x**25 + x**24 + x**23 + x**22 + x**21 + x**20 + x**19 + x**18 + x**17 + x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 2; 1 irreducible factor(s) of degree 28, = ord_29(2))` |
| 410 | `29876c45` | `Row` | `Phi_31(x) over F_2` | `(x**5 + x**3 + 1) * (x**5 + x**2 + 1) * (x**5 + x**4 + x**3 + x**2 + 1) * (x**5 + x**4 + x**3 + x + 1) * (x**5 + x**4 + x**2 + x + 1) * (x**5 + x**3 + x**2 + x + 1) (coefficients mod 2; 6 irreducible factor(s) of degree 5, = ord_31(2))` |
| 411 | `fac2c78e` | `Row` | `Phi_2(x) over F_3` | `(x + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 1, = ord_2(3))` |
| 412 | `0d228314` | `Row` | `Phi_4(x) over F_3` | `(x**2 + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 2, = ord_4(3))` |
| 413 | `1ea7b873` | `Row` | `Phi_5(x) over F_3` | `(x**4 + x**3 + x**2 + x + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 4, = ord_5(3))` |
| 414 | `8999bb09` | `Row` | `Phi_7(x) over F_3` | `(x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 6, = ord_7(3))` |
| 415 | `fe720338` | `Row` | `Phi_8(x) over F_3` | `(x**2 + x + 2) * (x**2 + 2*x + 2) (coefficients mod 3; 2 irreducible factor(s) of degree 2, = ord_8(3))` |
| 416 | `164b99bf` | `Row` | `Phi_10(x) over F_3` | `(x**4 + 2*x**3 + x**2 + 2*x + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 4, = ord_10(3))` |
| 417 | `91497dc0` | `Row` | `Phi_11(x) over F_3` | `(x**5 + x**4 + 2*x**3 + x**2 + 2) * (x**5 + 2*x**3 + x**2 + 2*x + 2) (coefficients mod 3; 2 irreducible factor(s) of degree 5, = ord_11(3))` |
| 418 | `85eaedbe` | `Row` | `Phi_13(x) over F_3` | `(x**3 + x**2 + 2) * (x**3 + x**2 + x + 2) * (x**3 + 2*x + 2) * (x**3 + 2*x**2 + 2*x + 2) (coefficients mod 3; 4 irreducible factor(s) of degree 3, = ord_13(3))` |
| 419 | `1fd8a363` | `Row` | `Phi_14(x) over F_3` | `(x**6 + 2*x**5 + x**4 + 2*x**3 + x**2 + 2*x + 1) (coefficients mod 3; 1 irreducible factor(s) of degree 6, = ord_14(3))` |
| 420 | `a588aef3` | `Row` | `Phi_3(x) over F_5` | `(x**2 + x + 1) (coefficients mod 5; 1 irreducible factor(s) of degree 2, = ord_3(5))` |
| 421 | `0b227fee` | `Row` | `Phi_4(x) over F_5` | `(x + 2) * (x + 3) (coefficients mod 5; 2 irreducible factor(s) of degree 1, = ord_4(5))` |
| 422 | `6d9a2bf0` | `Row` | `Phi_6(x) over F_5` | `(x**2 + 4*x + 1) (coefficients mod 5; 1 irreducible factor(s) of degree 2, = ord_6(5))` |
| 423 | `8b99be2f` | `Row` | `Phi_7(x) over F_5` | `(x**6 + x**5 + x**4 + x**3 + x**2 + x + 1) (coefficients mod 5; 1 irreducible factor(s) of degree 6, = ord_7(5))` |
| 424 | `04720caa` | `Row` | `Phi_8(x) over F_5` | `(x**2 + 2) * (x**2 + 3) (coefficients mod 5; 2 irreducible factor(s) of degree 2, = ord_8(5))` |
| 425 | `990c4091` | `Row` | `Phi_9(x) over F_5` | `(x**6 + x**3 + 1) (coefficients mod 5; 1 irreducible factor(s) of degree 6, = ord_9(5))` |
| 426 | `ccf17ce3` | `Row` | `Phi_12(x) over F_5` | `(x**2 + 2*x + 4) * (x**2 + 3*x + 4) (coefficients mod 5; 2 irreducible factor(s) of degree 2, = ord_12(5))` |
| 427 | `a788b219` | `Row` | `Phi_3(x) over F_7` | `(x + 3) * (x + 5) (coefficients mod 7; 2 irreducible factor(s) of degree 1, = ord_3(7))` |
| 428 | `09227cc8` | `Row` | `Phi_4(x) over F_7` | `(x**2 + 1) (coefficients mod 7; 1 irreducible factor(s) of degree 2, = ord_4(7))` |
| 429 | `22a7bebf` | `Row` | `Phi_5(x) over F_7` | `(x**4 + x**3 + x**2 + x + 1) (coefficients mod 7; 1 irreducible factor(s) of degree 4, = ord_5(7))` |
| 430 | `02720984` | `Row` | `Phi_8(x) over F_7` | `(x**2 + 3*x + 1) * (x**2 + 4*x + 1) (coefficients mod 7; 2 irreducible factor(s) of degree 2, = ord_8(7))` |
| 431 | `970c3d6b` | `Row` | `Phi_9(x) over F_7` | `(x**3 + 3) * (x**3 + 5) (coefficients mod 7; 2 irreducible factor(s) of degree 3, = ord_9(7))` |
| 432 | `cef18009` | `Row` | `Phi_12(x) over F_7` | `(x**2 + 2) * (x**2 + 4) (coefficients mod 7; 2 irreducible factor(s) of degree 2, = ord_12(7))` |
| | | | **Cyclotomic polynomials over F_p when p divides n** | |
| 433 | `a8b3e4b6` | `Row` | `Phi_4(x) over F_2 (p divides n)` | `(Phi_1(x))**2 (repeated factor; reduce Phi_1 by its own factorization mod 2)` |
| 434 | `1381c164` | `Row` | `Phi_6(x) over F_2 (p divides n)` | `(Phi_3(x))**1 (repeated factor; reduce Phi_3 by its own factorization mod 2)` |
| 435 | `ae9ff74a` | `Row` | `Phi_8(x) over F_2 (p divides n)` | `(Phi_1(x))**4 (repeated factor; reduce Phi_1 by its own factorization mod 2)` |
| 436 | `59290a06` | `Row` | `Phi_9(x) over F_3 (p divides n)` | `(Phi_1(x))**6 (repeated factor; reduce Phi_1 by its own factorization mod 3)` |
| 437 | `6731b68f` | `Row` | `Phi_10(x) over F_2 (p divides n)` | `(Phi_5(x))**1 (repeated factor; reduce Phi_5 by its own factorization mod 2)` |
| 438 | `a08f175d` | `Row` | `Phi_12(x) over F_2 (p divides n)` | `(Phi_3(x))**2 (repeated factor; reduce Phi_3 by its own factorization mod 2)` |
| 439 | `a3b72744` | `Row` | `Phi_12(x) over F_3 (p divides n)` | `(Phi_4(x))**2 (repeated factor; reduce Phi_4 by its own factorization mod 3)` |
| 440 | `338356c7` | `Row` | `Phi_15(x) over F_3 (p divides n)` | `(Phi_5(x))**2 (repeated factor; reduce Phi_5 by its own factorization mod 3)` |
| 441 | `262f3de9` | `Row` | `Phi_15(x) over F_5 (p divides n)` | `(Phi_3(x))**4 (repeated factor; reduce Phi_3 by its own factorization mod 5)` |
| 442 | `9dae08b6` | `Row` | `Phi_18(x) over F_3 (p divides n)` | `(Phi_2(x))**6 (repeated factor; reduce Phi_2 by its own factorization mod 3)` |
| 443 | `99777f0a` | `Row` | `Phi_20(x) over F_2 (p divides n)` | `(Phi_5(x))**2 (repeated factor; reduce Phi_5 by its own factorization mod 2)` |
| 444 | `893c7985` | `Row` | `Phi_20(x) over F_5 (p divides n)` | `(Phi_4(x))**4 (repeated factor; reduce Phi_4 by its own factorization mod 5)` |
| 445 | `6f7e059c` | `Row` | `Phi_25(x) over F_5 (p divides n)` | `(Phi_1(x))**20 (repeated factor; reduce Phi_1 by its own factorization mod 5)` |
| 446 | `c9b99ad0` | `Row` | `Phi_27(x) over F_3 (p divides n)` | `(Phi_1(x))**18 (repeated factor; reduce Phi_1 by its own factorization mod 3)` |
| 447 | `d4b11e5e` | `Row` | `Phi_14(x) over F_7 (p divides n)` | `(Phi_2(x))**6 (repeated factor; reduce Phi_2 by its own factorization mod 7)` |
| 448 | `1946d0aa` | `Row` | `Phi_21(x) over F_7 (p divides n)` | `(Phi_3(x))**6 (repeated factor; reduce Phi_3 by its own factorization mod 7)` |
| 449 | `a6bbe06e` | `Row` | `Phi_30(x) over F_5 (p divides n)` | `(Phi_6(x))**4 (repeated factor; reduce Phi_6 by its own factorization mod 5)` |
| | | | **x**n - 1 over F_2 and F_3** | |
| 450 | `98404a33` | `Row` | `x**3 - 1 over F_2` | `(x + 1) * (x**2 + x + 1) (coefficients mod 2)` |
| 451 | `8c6c14b9` | `Row` | `x**5 - 1 over F_2` | `(x + 1) * (x**4 + x**3 + x**2 + x + 1) (coefficients mod 2)` |
| 452 | `5b97024f` | `Row` | `x**7 - 1 over F_2` | `(x + 1) * (x**3 + x**2 + 1) * (x**3 + x + 1) (coefficients mod 2)` |
| 453 | `e1337f35` | `Row` | `x**9 - 1 over F_2` | `(x + 1) * (x**2 + x + 1) * (x**6 + x**3 + 1) (coefficients mod 2)` |
| 454 | `30b9675c` | `Row` | `x**15 - 1 over F_2` | `(x + 1) * (x**2 + x + 1) * (x**4 + x**3 + 1) * (x**4 + x + 1) * (x**4 + x**3 + x**2 + x + 1) (coefficients mod 2)` |
| 455 | `c9cac27a` | `Row` | `x**17 - 1 over F_2` | `(x + 1) * (x**8 + x**5 + x**4 + x**3 + 1) * (x**8 + x**7 + x**6 + x**4 + x**2 + x + 1) (coefficients mod 2)` |
| 456 | `21c23a15` | `Row` | `x**21 - 1 over F_2` | `(x + 1) * (x**2 + x + 1) * (x**3 + x**2 + 1) * (x**3 + x + 1) * (x**6 + x**5 + x**4 + x**2 + 1) * (x**6 + x**4 + x**2 + x + 1) (coefficients mod 2)` |
| 457 | `a0fe5962` | `Row` | `x**31 - 1 over F_2` | `(x + 1) * (x**5 + x**3 + 1) * (x**5 + x**2 + 1) * (x**5 + x**4 + x**3 + x**2 + 1) * (x**5 + x**4 + x**3 + x + 1) * (x**5 + x**4 + x**2 + x + 1) * (x**5 + x**3 + x**2 + x + 1) (coefficients mod 2)` |
| 458 | `76a8e58d` | `Row` | `x**2 - 1 over F_3` | `(x + 1) * (x + 2) (coefficients mod 3)` |
| 459 | `0b35814b` | `Row` | `x**4 - 1 over F_3` | `(x + 1) * (x + 2) * (x**2 + 1) (coefficients mod 3)` |
| 460 | `8b6c1326` | `Row` | `x**5 - 1 over F_3` | `(x + 2) * (x**4 + x**3 + x**2 + x + 1) (coefficients mod 3)` |
| 461 | `0e8ccac7` | `Row` | `x**8 - 1 over F_3` | `(x + 1) * (x + 2) * (x**2 + 1) * (x**2 + x + 2) * (x**2 + 2*x + 2) (coefficients mod 3)` |
| 462 | `df8df1a6` | `Row` | `x**10 - 1 over F_3` | `(x + 1) * (x + 2) * (x**4 + x**3 + x**2 + x + 1) * (x**4 + 2*x**3 + x**2 + 2*x + 1) (coefficients mod 3)` |
| 463 | `45a8d3a9` | `Row` | `x**13 - 1 over F_3` | `(x + 2) * (x**3 + x**2 + 2) * (x**3 + x**2 + x + 2) * (x**3 + 2*x + 2) * (x**3 + 2*x**2 + 2*x + 2) (coefficients mod 3)` |
| | | | **Structure theorems for finite fields** | |
| 464 | `9390eafc` | `Row` | `x**(q**n) - x over F_q` | `product of all monic irreducible polynomials over F_q whose degree divides n` |
| 465 | `a4997525` | `Row` | `Irreducible polynomial of degree 2 over F_2` | `x**2 + x + 1 (unique); x**4 - x = x*(x + 1)*(x**2 + x + 1) over F_2` |
| 466 | `7608af7e` | `Row` | `Frobenius endomorphism a -> a**p` | `additive and multiplicative on any commutative ring of characteristic p; fixed field of x -> x**q on F_(q**n) is F_q` |
| 467 | `f4ff5db8` | `Row` | `Roots of an irreducible polynomial over F_q` | `if alpha is a root of an irreducible f of degree d then the roots are alpha, alpha**q, ..., alpha**(q**(d-1)) (conjugates under Frobenius)` |
| 468 | `83d752f3` | `Row` | `Primitive polynomial over F_2 degree 4` | `x**4 + x + 1 and x**4 + x**3 + 1 (both primitive: root has order 15); x**4 + x**3 + x**2 + x + 1 is irreducible but not primitive (order 5)` |
| 469 | `76de9454` | `Row` | `Primitive polynomials over F_2, degrees 2 to 8 (one per degree)` | `x**2 + x + 1; x**3 + x + 1; x**4 + x + 1; x**5 + x**2 + 1; x**6 + x + 1; x**7 + x + 1; x**8 + x**4 + x**3 + x**2 + 1` |
| 470 | `acd681e2` | `Row` | `AES field polynomial x**8 + x**4 + x**3 + x + 1` | `irreducible over F_2 (defines GF(2**8)), but x has order 51, not 255; x + 1 is a generator` |
| 471 | `8acfba4a` | `Row` | `Number of primitive polynomials, F_2, degrees 1..8` | `phi(2**n - 1)/n = 1, 1, 2, 2, 6, 6, 18, 16` |
| 472 | `c217309c` | `Row` | `Gauss formula for sum of degrees` | `sum_(d \| n) d*N_q(d) = q**n` |
| 473 | `c5bf7ea2` | `Row` | `Discriminant criterion mod p (Stickelberger)` | `for squarefree f of degree n over F_p with r irreducible factors, p odd: Disc(f) is a square in F_p iff n - r is even` |
| 474 | `b4ff325e` | `Row` | `Number of roots of x**n - 1 in F_q` | `gcd(n, q - 1)` |
| 475 | `d6afa7dd` | `Row` | `Number of solutions of x**2 = a in F_p (p odd, a != 0)` | `1 + (a/p) (Legendre symbol), i.e. 2 if a is a quadratic residue, 0 otherwise` |
| 476 | `fbdb8dbb` | `Row` | `Artin-Schreier polynomial x**p - x - a over F_p` | `irreducible for a != 0 (degree p extension F_(p**p)); over F_(p**n) irreducible iff the trace of a to F_p is nonzero` |


#### P04.C04 Factorization over Q, R, C, Z[i] and Z[omega] Table  (leaves 477..511, 35 leaves)

| ord | key | kind | expression | factorization |
|---:|:---|:---|:---|:---|
| | | | **Real and complex factorizations of x**n +- 1** | |
| 477 | `0d569c38` | `Row` | `x**n - 1 over C` | `prod_(k=0..n-1) (x - e**(2*pi*i*k/n))` |
| 478 | `dab47666` | `Row` | `x**n + 1 over C` | `prod_(k=0..n-1) (x - e**(i*pi*(2*k+1)/n))` |
| 479 | `b2d29278` | `Row` | `x**5 - 1 over R` | `(x - 1)*(x**2 - 2*cos(2*pi/5)*x + 1)*(x**2 - 2*cos(4*pi/5)*x + 1)` |
| 480 | `2e855be3` | `Row` | `x**6 - 1 over R` | `(x - 1)*(x + 1)*(x**2 + x + 1)*(x**2 - x + 1)` |
| 481 | `0e091c6a` | `Row` | `x**n - 1 over R, n odd` | `(x - 1) * prod_(k=1..(n-1)/2) (x**2 - 2*cos(2*pi*k/n)*x + 1)` |
| 482 | `c596902d` | `Row` | `x**n - 1 over R, n even` | `(x - 1)*(x + 1) * prod_(k=1..n/2-1) (x**2 - 2*cos(2*pi*k/n)*x + 1)` |
| 483 | `e65272bf` | `Row` | `x**n + 1 over R, n even` | `prod_(k=0..n/2-1) (x**2 - 2*cos((2*k+1)*pi/n)*x + 1)` |
| 484 | `4e4a732c` | `Row` | `x**n + 1 over R, n odd` | `(x + 1) * prod_(k=0..(n-3)/2) (x**2 - 2*cos((2*k+1)*pi/n)*x + 1)` |
| 485 | `b591ebd1` | `Row` | `x**6 + 1 over R` | `(x**2 + 1)*(x**2 - sqrt(3)*x + 1)*(x**2 + sqrt(3)*x + 1)` |
| 486 | `c5c77b1b` | `Row` | `x**8 + 1 over R` | `prod_(k=0..3) (x**2 - 2*cos((2*k+1)*pi/8)*x + 1)` |
| 487 | `472f769c` | `Row` | `x**8 + 1 over Q(sqrt(2))` | `(x**4 + sqrt(2)*x**2 + 1)*(x**4 - sqrt(2)*x**2 + 1)` |
| 488 | `c6c77cae` | `Row` | `x**8 + 1 over Q` | `irreducible (equals Phi_16(x))` |
| 489 | `91a8a3bb` | `Row` | `x**4 + 1 over R and Q(sqrt(2))` | `(x**2 + sqrt(2)*x + 1)*(x**2 - sqrt(2)*x + 1)` |
| 490 | `ff7897fc` | `Row` | `x**4 + 1 over Q(i)` | `(x**2 - i)*(x**2 + i)` |
| 491 | `d87df42d` | `Row` | `x**4 + 1 over Q(sqrt(-2))` | `(x**2 + sqrt(-2)*x - 1)*(x**2 - sqrt(-2)*x - 1)` |
| 492 | `d613e3dc` | `Row` | `x**4 + 1 over Q(zeta_8) and C` | `prod over the four primitive 8th roots zeta of (x - zeta); zeta_8 = e**(i*pi/4) = (1 + i)/sqrt(2)` |
| 493 | `ccfa0ad2` | `Row` | `x**4 + 1 over Q(omega) = Q(sqrt(-3))` | `irreducible (Q(zeta_8) and Q(sqrt(-3)) intersect in Q)` |
| 494 | `224112e4` | `Row` | `x**5 - 1 over Q(sqrt(5))` | `(x - 1)*(x**2 + ((1 + sqrt(5))/2)*x + 1)*(x**2 + ((1 - sqrt(5))/2)*x + 1)` |
| 495 | `867090f3` | `Row` | `Phi_5(x) over Q(sqrt(5))` | `(x**2 + ((1 + sqrt(5))/2)*x + 1)*(x**2 + ((1 - sqrt(5))/2)*x + 1)` |
| 496 | `d6986e94` | `Row` | `Phi_12(x) over R and Q(sqrt(3))` | `x**4 - x**2 + 1 = (x**2 - sqrt(3)*x + 1)*(x**2 + sqrt(3)*x + 1)` |
| 497 | `f78eaab0` | `Row` | `Phi_n over R (n >= 3)` | `prod over 1 <= k < n/2, gcd(k, n) = 1 of (x**2 - 2*cos(2*pi*k/n)*x + 1)` |
| 498 | `c03c4a4b` | `Row` | `Real Fundamental Theorem of Algebra` | `every real polynomial factors over R into linear and irreducible quadratic factors; non-real roots occur in conjugate pairs` |
| 499 | `a4ff48bb` | `Row` | `Conjugate Root Theorem` | `for real coefficients a + b*i is a root iff a - b*i is a root with equal multiplicity; for rational coefficients and square-free d, a + b*sqrt(d) is a root iff a - b*sqrt(d) is a root` |
| | | | **Gaussian integers Z[i] and Eisenstein integers Z[omega]** | |
| 500 | `d155fbfc` | `Row` | `Gaussian prime p = 2` | `2 = -i*(1 + i)**2 (ramified)` |
| 501 | `7ced4225` | `Row` | `Gaussian prime p = 1 mod 4` | `splits: p = (a + b*i)*(a - b*i) with a**2 + b**2 = p; 5 = (2 + i)*(2 - i); 13 = (3 + 2*i)*(3 - 2*i); 17 = (4 + i)*(4 - i)` |
| 502 | `e8dda9ab` | `Row` | `Gaussian prime p = 3 mod 4` | `inert: p stays prime in Z[i] (3, 7, 11, 19, ...)` |
| 503 | `c3fc78c8` | `Row` | `Gaussian norm` | `N(a + b*i) = a**2 + b**2; a Gaussian integer is prime iff its norm is a rational prime or it is an associate of a rational prime q = 3 mod 4` |
| 504 | `bf34c8d9` | `Row` | `Eisenstein prime p = 3` | `3 = -w**2*(1 - w)**2 (ramified), w = e**(2*pi*i/3)` |
| 505 | `9839bce6` | `Row` | `Eisenstein prime p = 1 mod 3` | `splits: 7 = (3 + w)*(3 + w**2); 13 = (4 + w)*(4 + w**2)` |
| 506 | `7e92082b` | `Row` | `Eisenstein prime p = 2 mod 3` | `inert (2, 5, 11, 17, ...)` |
| 507 | `253213ee` | `Row` | `Eisenstein norm` | `N(a + b*w) = a**2 - a*b + b**2` |
| 508 | `94b9414a` | `Row` | `Failure of unique factorization in Z[sqrt(-5)]` | `6 = 2*3 = (1 + sqrt(-5))*(1 - sqrt(-5)) with all four factors irreducible and non-associate` |
| 509 | `da4acb76` | `Row` | `Euclidean quadratic rings` | `Z[i], Z[w], Z[sqrt(-2)], Z[sqrt(2)], Z[(1 + sqrt(-7))/2] are norm-Euclidean (hence UFDs); the class-number-one imaginary quadratic fields have d = -1, -2, -3, -7, -11, -19, -43, -67, -163` |
| 510 | `10255d31` | `Row` | `Factorization of x**2 + 1` | `(x - i)*(x + i) in Z[i]; irreducible in Z[omega] and in Z[sqrt(2)]` |
| 511 | `cb0fd5d2` | `Row` | `Factorization of x**2 + x + 1` | `(x - w)*(x - w**2) in Z[omega]; irreducible over Z[i]` |


### Part P05 — CYCLOTOMIC TABLES, POWER-SUM AND POWER-DIFFERENCE FACTORIZATIONS, SPECIAL POLYNOMIAL FAMILIES (CHEBYSHEV, DICKSON, FIBONACCI, LUCAS) & CUBIC/QUARTIC RESOLVENT FACTORIZATIONS  (leaves 512..705)


#### P05.C01 Core Rules  (leaves 512..520, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 512 | `c69432bf` | `Rule` | `Zsigmondy's Theorem` | `for coprime integers a > b >= 1 and n >= 2, a**n - b**n has a prime divisor not dividing a**k - b**k for any k < n, except (a, b, n) = (2, 1, 6) and n = 2 with a + b a power of 2` |
| 513 | `17a65e60` | `Rule` | `Prime Divisors of Cyclotomic Values` | `if a prime p divides Phi_n(a) and p does not divide n, then ord_p(a) = n, so p = 1 (mod n); hence there are infinitely many primes congruent to 1 modulo n` |
| 514 | `d5f0f17f` | `Rule` | `Cyclotomic Values at Roots of Unity` | `Phi_n(1) = p if n = p**k, 1 if n has two distinct prime factors, 0 if n = 1; Phi_n(-1) = 1 for odd n >= 3, Phi_2(-1) = 0, Phi_(2**k)(-1) = 2 for k >= 2` |
| 515 | `8d75574a` | `Rule` | `Primitive Root Sums` | `the sum of the primitive n-th roots of unity is mu(n) (the x**(phi(n)-1) coefficient of Phi_n is -mu(n)); their product is 1 for n >= 3 and -1 for n = 2` |
| 516 | `d39199f8` | `Rule` | `Chebyshev Composition & Factor Structure` | `T_m(T_n(x)) = T_(m*n)(x); U_(m*n-1)(x) = U_(m-1)(T_n(x))*U_(n-1)(x); T_n has n simple real zeros in (-1, 1) at cos((2k-1)*pi/(2n))` |
| 517 | `2527d6cf` | `Rule` | `Dickson Polynomials` | `D_n(x, a) is defined by D_n(y + a/y, a) = y**n + (a/y)**n, with D_0 = 2, D_1 = x, D_n = x*D_(n-1) - a*D_(n-2); for a = 1, D_n(x, 1) = 2*T_n(x/2); D_n(x, a) permutes F_q iff gcd(n, q**2 - 1) = 1 (a != 0)` |
| 518 | `aaeac733` | `Rule` | `Fibonacci and Lucas Polynomials` | `F_n(x) = (alpha**n - beta**n)/(alpha - beta) and L_n(x) = alpha**n + beta**n with alpha, beta = (x +- sqrt(x**2 + 4))/2; F_m divides F_n iff m divides n; gcd(F_m, F_n) = F_gcd(m, n); F_(2n) = F_n*L_n` |
| 519 | `966fdce4` | `Rule` | `Cardano-Vieta Factorization Principle` | `the depressed cubic t**3 + p*t + q factors over C as (t - u - v)*(t - w*u - w**2*v)*(t - w**2*u - w*v) where 3*u*v = -p and u**3 + v**3 = -q (w = e**(2*pi*i/3)); u**3, v**3 are the roots of z**2 + q*z - p**3/27` |
| 520 | `a23b72c8` | `Rule` | `Quartic Galois Group via Resolvent Cubic` | `for an irreducible quartic over Q with resolvent cubic R: Gal = S4 if R is irreducible and Disc is not a square; A4 if R is irreducible and Disc is a square; V4 if R splits completely over Q; D4 or C4 if R has exactly one rational root (C4 iff the quartic splits over Q(sqrt(Disc)))` |


#### P05.C02 Cyclotomic Polynomial Table  (leaves 521..626, 106 leaves)

| ord | key | kind | expression | explicit form or property |
|---:|:---|:---|:---|:---|
| | | | **Phi_n(x) for n = 1..30 (integer coefficients)** | |
| 521 | `eb1d833b` | `Row` | `Phi_1(x)` | `x - 1 (degree phi(1) = 1)` |
| 522 | `4b0efd48` | `Row` | `Phi_2(x)` | `x + 1 (degree phi(2) = 1)` |
| 523 | `84d386fd` | `Row` | `Phi_3(x)` | `x**2 + x + 1 (degree phi(3) = 2)` |
| 524 | `e4c5010a` | `Row` | `Phi_4(x)` | `x**2 + 1 (degree phi(4) = 2)` |
| 525 | `edb27ebf` | `Row` | `Phi_5(x)` | `x**4 + x**3 + x**2 + x + 1 (degree phi(5) = 4)` |
| 526 | `eb19612c` | `Row` | `Phi_6(x)` | `x**2 - x + 1 (degree phi(6) = 2)` |
| 527 | `4c75e601` | `Row` | `Phi_7(x)` | `x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(7) = 6)` |
| 528 | `472a257e` | `Row` | `Phi_8(x)` | `x**4 + 1 (degree phi(8) = 4)` |
| 529 | `08874173` | `Row` | `Phi_9(x)` | `x**6 + x**3 + 1 (degree phi(9) = 6)` |
| 530 | `d16dc38b` | `Row` | `Phi_10(x)` | `x**4 - x**3 + x**2 - x + 1 (degree phi(10) = 4)` |
| 531 | `3010d9f6` | `Row` | `Phi_11(x)` | `x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(11) = 10)` |
| 532 | `ba44260d` | `Row` | `Phi_12(x)` | `x**4 - x**2 + 1 (degree phi(12) = 4)` |
| 533 | `78ef9f58` | `Row` | `Phi_13(x)` | `x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(13) = 12)` |
| 534 | `94025a4f` | `Row` | `Phi_14(x)` | `x**6 - x**5 + x**4 - x**3 + x**2 - x + 1 (degree phi(14) = 6)` |
| 535 | `52a607da` | `Row` | `Phi_15(x)` | `x**8 - x**7 + x**5 - x**4 + x**3 - x + 1 (degree phi(15) = 8)` |
| 536 | `7a568811` | `Row` | `Phi_16(x)` | `x**8 + 1 (degree phi(16) = 8)` |
| 537 | `91693cbc` | `Row` | `Phi_17(x)` | `x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(17) = 16)` |
| 538 | `f6677ec3` | `Row` | `Phi_18(x)` | `x**6 - x**3 + 1 (degree phi(18) = 6)` |
| 539 | `fa21250e` | `Row` | `Phi_19(x)` | `x**18 + x**17 + x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(19) = 18)` |
| 540 | `bb6dc7be` | `Row` | `Phi_20(x)` | `x**8 - x**6 + x**4 - x**2 + 1 (degree phi(20) = 8)` |
| 541 | `7ccae3b3` | `Row` | `Phi_21(x)` | `x**12 - x**11 + x**9 - x**8 + x**6 - x**4 + x**3 - x + 1 (degree phi(21) = 12)` |
| 542 | `7a31c620` | `Row` | `Phi_22(x)` | `x**10 - x**9 + x**8 - x**7 + x**6 - x**5 + x**4 - x**3 + x**2 - x + 1 (degree phi(22) = 10)` |
| 543 | `6326dd35` | `Row` | `Phi_23(x)` | `x**22 + x**21 + x**20 + x**19 + x**18 + x**17 + x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(23) = 22)` |
| 544 | `608dbfa2` | `Row` | `Phi_24(x)` | `x**8 - x**4 + 1 (degree phi(24) = 8)` |
| 545 | `bcd4b077` | `Row` | `Phi_25(x)` | `x**20 + x**15 + x**10 + x**5 + 1 (degree phi(25) = 20)` |
| 546 | `9cc6f404` | `Row` | `Phi_26(x)` | `x**12 - x**11 + x**10 - x**9 + x**8 - x**7 + x**6 - x**5 + x**4 - x**3 + x**2 - x + 1 (degree phi(26) = 12)` |
| 547 | `25b3a839` | `Row` | `Phi_27(x)` | `x**18 + x**9 + 1 (degree phi(27) = 18)` |
| 548 | `38edde66` | `Row` | `Phi_28(x)` | `x**12 - x**10 + x**8 - x**6 + x**4 - x**2 + 1 (degree phi(28) = 12)` |
| 549 | `61db8e7b` | `Row` | `Phi_29(x)` | `x**28 + x**27 + x**26 + x**25 + x**24 + x**23 + x**22 + x**21 + x**20 + x**19 + x**18 + x**17 + x**16 + x**15 + x**14 + x**13 + x**12 + x**11 + x**10 + x**9 + x**8 + x**7 + x**6 + x**5 + x**4 + x**3 + x**2 + x + 1 (degree phi(29) = 28)` |
| 550 | `aab9feb1` | `Row` | `Phi_30(x)` | `x**8 + x**7 - x**5 - x**4 - x**3 + x + 1 (degree phi(30) = 8)` |
| | | | **x**n - 1 = product of Phi_d over d dividing n, n = 2..30** | |
| 551 | `903266b5` | `Row` | `x**2 - 1` | `Phi_1(x) * Phi_2(x)` |
| 552 | `1bef3f56` | `Row` | `x**3 - 1` | `Phi_1(x) * Phi_3(x)` |
| 553 | `c3176da7` | `Row` | `x**4 - 1` | `Phi_1(x) * Phi_2(x) * Phi_4(x)` |
| 554 | `bdab49d0` | `Row` | `x**5 - 1` | `Phi_1(x) * Phi_5(x)` |
| 555 | `64d37821` | `Row` | `x**6 - 1` | `Phi_1(x) * Phi_2(x) * Phi_3(x) * Phi_6(x)` |
| 556 | `f09050c2` | `Row` | `x**7 - 1` | `Phi_1(x) * Phi_7(x)` |
| 557 | `4535cc63` | `Row` | `x**8 - 1` | `Phi_1(x) * Phi_2(x) * Phi_4(x) * Phi_8(x)` |
| 558 | `e10645ec` | `Row` | `x**9 - 1` | `Phi_1(x) * Phi_3(x) * Phi_9(x)` |
| 559 | `45359d50` | `Row` | `x**10 - 1` | `Phi_1(x) * Phi_2(x) * Phi_5(x) * Phi_10(x)` |
| 560 | `4aa1c127` | `Row` | `x**11 - 1` | `Phi_1(x) * Phi_11(x)` |
| 561 | `781aa442` | `Row` | `x**12 - 1` | `Phi_1(x) * Phi_2(x) * Phi_3(x) * Phi_4(x) * Phi_6(x) * Phi_12(x)` |
| 562 | `ec5dcba1` | `Row` | `x**13 - 1` | `Phi_1(x) * Phi_13(x)` |
| 563 | `918240e4` | `Row` | `x**14 - 1` | `Phi_1(x) * Phi_2(x) * Phi_7(x) * Phi_14(x)` |
| 564 | `7650619b` | `Row` | `x**15 - 1` | `Phi_1(x) * Phi_3(x) * Phi_5(x) * Phi_15(x)` |
| 565 | `a37992d6` | `Row` | `x**16 - 1` | `Phi_1(x) * Phi_2(x) * Phi_4(x) * Phi_8(x) * Phi_16(x)` |
| 566 | `17bcba35` | `Row` | `x**17 - 1` | `Phi_1(x) * Phi_17(x)` |
| 567 | `3ce1f8f8` | `Row` | `x**18 - 1` | `Phi_1(x) * Phi_2(x) * Phi_3(x) * Phi_6(x) * Phi_9(x) * Phi_18(x)` |
| 568 | `216067cf` | `Row` | `x**19 - 1` | `Phi_1(x) * Phi_19(x)` |
| 569 | `d1ce28c3` | `Row` | `x**20 - 1` | `Phi_1(x) * Phi_2(x) * Phi_4(x) * Phi_5(x) * Phi_10(x) * Phi_20(x)` |
| 570 | `6c616dcc` | `Row` | `x**21 - 1` | `Phi_1(x) * Phi_3(x) * Phi_7(x) * Phi_21(x)` |
| 571 | `13899c1d` | `Row` | `x**22 - 1` | `Phi_1(x) * Phi_2(x) * Phi_11(x) * Phi_22(x)` |
| 572 | `9f4674be` | `Row` | `x**23 - 1` | `Phi_1(x) * Phi_23(x)` |
| 573 | `a66f3a2f` | `Row` | `x**24 - 1` | `Phi_1(x) * Phi_2(x) * Phi_3(x) * Phi_4(x) * Phi_6(x) * Phi_8(x) * Phi_12(x) * Phi_24(x)` |
| 574 | `40b2cd58` | `Row` | `x**25 - 1` | `Phi_1(x) * Phi_5(x) * Phi_25(x)` |
| 575 | `c87a2d09` | `Row` | `x**26 - 1` | `Phi_1(x) * Phi_2(x) * Phi_13(x) * Phi_26(x)` |
| 576 | `7397d44a` | `Row` | `x**27 - 1` | `Phi_1(x) * Phi_3(x) * Phi_9(x) * Phi_27(x)` |
| 577 | `fa21ff7b` | `Row` | `x**28 - 1` | `Phi_1(x) * Phi_2(x) * Phi_4(x) * Phi_7(x) * Phi_14(x) * Phi_28(x)` |
| 578 | `1553dec4` | `Row` | `x**29 - 1` | `Phi_1(x) * Phi_29(x)` |
| 579 | `48a5500e` | `Row` | `x**30 - 1` | `Phi_1(x) * Phi_2(x) * Phi_3(x) * Phi_5(x) * Phi_6(x) * Phi_10(x) * Phi_15(x) * Phi_30(x)` |
| | | | **Structural identities for cyclotomic polynomials** | |
| 580 | `449eeba5` | `Row` | `Definition Phi_n(x)` | `prod over 1 <= k <= n with gcd(k, n) = 1 of (x - e**(2*pi*i*k/n))` |
| 581 | `49c9c84a` | `Row` | `Moebius form Phi_n(x)` | `prod_(d \| n) (x**d - 1)**mu(n/d)` |
| 582 | `f52c363c` | `Row` | `Prime n = p Phi_p(x)` | `1 + x + ... + x**(p-1) = (x**p - 1)/(x - 1)` |
| 583 | `c4ba28f4` | `Row` | `Prime power n = p**k Phi_(p**k)(x)` | `Phi_p(x**(p**(k-1))) = (x**(p**k) - 1)/(x**(p**(k-1)) - 1); e.g. Phi_8 = x**4 + 1, Phi_9 = x**6 + x**3 + 1, Phi_16 = x**8 + 1, Phi_27 = x**18 + x**9 + 1` |
| 584 | `763bd903` | `Row` | `n = 2**k, k >= 1 Phi_(2**k)(x)` | `x**(2**(k-1)) + 1` |
| 585 | `8a557694` | `Row` | `n = 2*m, m odd >= 3 Phi_(2*m)(x)` | `Phi_m(-x)` |
| 586 | `da07ef8f` | `Row` | `Phi_n(x) with p \| n, n = p*m Phi_(p*m)(x)` | `Phi_m(x**p)` |
| 587 | `27801a6c` | `Row` | `Phi_n(x) with p nmid n Phi_(p*n)(x)` | `Phi_n(x**p)/Phi_n(x)` |
| 588 | `ac59943e` | `Row` | `Radical form Phi_n(x)` | `Phi_(rad(n))(x**(n/rad(n)))` |
| 589 | `1a23bf63` | `Row` | `Reciprocity x**phi(n) * Phi_n(1/x)` | `Phi_n(x) for n >= 2 (palindromic coefficients)` |
| 590 | `af9509cf` | `Row` | `Degree & constant term` | `deg Phi_n = phi(n); Phi_n(0) = 1 for n >= 2; Phi_1(0) = -1` |
| 591 | `75f82988` | `Row` | `Euler totient identity sum_(d \| n) phi(d)` | `n (take degrees in x**n - 1 = prod Phi_d)` |
| 592 | `94695712` | `Row` | `Phi_n(x) at x = 1 and at x = -1` | `see the cyclotomic-value rules: Phi_n(1) is p for prime powers, 1 otherwise (n >= 2)` |
| 593 | `a685ebcc` | `Row` | `Phi_n(x**2) for odd n >= 3` | `Phi_n(x)*Phi_(2*n)(x) = Phi_n(x)*Phi_n(-x) (n >= 3 odd)` |
| 594 | `ea04f9f7` | `Row` | `Cyclotomic coefficient pattern Phi_105(x)` | `first cyclotomic polynomial with a coefficient not in {-1, 0, 1}: x**7 coefficient is -2, deg 48` |
| 595 | `626b6cfb` | `Row` | `Cyclotomic polynomial and Chebyshev polynomial Phi_n(x) for n >= 3` | `x**(phi(n)/2) * psi_n(x + 1/x) with psi_n the minimal polynomial of 2*cos(2*pi/n) (degree phi(n)/2)` |
| 596 | `4e9de24f` | `Row` | `Minimal polynomial of 2*cos(2*pi/n)` | `degree phi(n)/2; 2*cos(2*pi/5) = (sqrt(5) - 1)/2 satisfies y**2 + y - 1 = 0; 2*cos(2*pi/7) satisfies y**3 + y**2 - 2*y - 1 = 0` |
| 597 | `5b2c700b` | `Row` | `Gauss periods for p = 5` | `zeta + zeta**4 = (sqrt(5) - 1)/2 and zeta**2 + zeta**3 = -(1 + sqrt(5))/2 for zeta = e**(2*pi*i/5), the roots of y**2 + y - 1` |
| | | | **a**n - b**n and a**n + b**n as products of homogenized cyclotomic polynomials** | |
| 598 | `c74d96a9` | `Row` | `a**2 - b**2` | `(a - b) * (a + b)` |
| 599 | `187f792f` | `Row` | `a**3 - b**3` | `(a - b) * (a**2 + a*b + b**2)` |
| 600 | `15fb1aad` | `Row` | `a**4 - b**4` | `(a - b) * (a + b) * (a**2 + b**2)` |
| 601 | `d9139f5f` | `Row` | `a**5 - b**5` | `(a - b) * (a**4 + a**3*b + a**2*b**2 + a*b**3 + b**4)` |
| 602 | `18e62d89` | `Row` | `a**6 - b**6` | `(a - b) * (a + b) * (a**2 + a*b + b**2) * (a**2 - a*b + b**2)` |
| 603 | `530c7de7` | `Row` | `a**7 - b**7` | `(a - b) * (a**6 + a**5*b + a**4*b**2 + a**3*b**3 + a**2*b**4 + a*b**5 + b**6)` |
| 604 | `54d75945` | `Row` | `a**8 - b**8` | `(a - b) * (a + b) * (a**2 + b**2) * (a**4 + b**4)` |
| 605 | `86cf5f77` | `Row` | `a**9 - b**9` | `(a - b) * (a**2 + a*b + b**2) * (a**6 + a**3*b**3 + b**6)` |
| 606 | `aa8064af` | `Row` | `a**10 - b**10` | `(a - b) * (a + b) * (a**4 + a**3*b + a**2*b**2 + a*b**3 + b**4) * (a**4 - a**3*b + a**2*b**2 - a*b**3 + b**4)` |
| 607 | `d3be3d43` | `Row` | `a**11 - b**11` | `(a - b) * (a**10 + a**9*b + a**8*b**2 + a**7*b**3 + a**6*b**4 + a**5*b**5 + a**4*b**6 + a**3*b**7 + a**2*b**8 + a*b**9 + b**10)` |
| 608 | `c30e6cef` | `Row` | `a**12 - b**12` | `(a - b) * (a + b) * (a**2 + a*b + b**2) * (a**2 + b**2) * (a**2 - a*b + b**2) * (a**4 - a**2*b**2 + b**4)` |
| 609 | `f0980e4f` | `Row` | `a**2 + b**2` | `(a**2 + b**2)` |
| 610 | `359def19` | `Row` | `a**3 + b**3` | `(a + b) * (a**2 - a*b + b**2)` |
| 611 | `099dd57b` | `Row` | `a**4 + b**4` | `(a**4 + b**4)` |
| 612 | `ff0fb7a9` | `Row` | `a**5 + b**5` | `(a + b) * (a**4 - a**3*b + a**2*b**2 - a*b**3 + b**4)` |
| 613 | `95950def` | `Row` | `a**6 + b**6` | `(a**2 + b**2) * (a**4 - a**2*b**2 + b**4)` |
| 614 | `9e3611e1` | `Row` | `a**7 + b**7` | `(a + b) * (a**6 - a**5*b + a**4*b**2 - a**3*b**3 + a**2*b**4 - a*b**5 + b**6)` |
| 615 | `fa1095d3` | `Row` | `a**8 + b**8` | `(a**8 + b**8)` |
| 616 | `94ea5b91` | `Row` | `a**9 + b**9` | `(a + b) * (a**2 - a*b + b**2) * (a**6 - a**3*b**3 + b**6)` |
| 617 | `d86fe9a9` | `Row` | `a**10 + b**10` | `(a**2 + b**2) * (a**8 - a**6*b**2 + a**4*b**4 - a**2*b**6 + b**8)` |
| 618 | `4ca41c19` | `Row` | `a**11 + b**11` | `(a + b) * (a**10 - a**9*b + a**8*b**2 - a**7*b**3 + a**6*b**4 - a**5*b**5 + a**4*b**6 - a**3*b**7 + a**2*b**8 - a*b**9 + b**10)` |
| 619 | `e2909709` | `Row` | `a**12 + b**12` | `(a**4 + b**4) * (a**8 - a**4*b**4 + b**8)` |
| 620 | `256f642b` | `Row` | `a**n - b**n for n odd` | `(a - b)*(a**(n-1) + a**(n-2)*b + ... + b**(n-1)) and a**n + b**n = (a + b)*(a**(n-1) - a**(n-2)*b + ... + b**(n-1))` |
| 621 | `df11e83a` | `Row` | `a**n + b**n for n = 2**k * m (m odd)` | `a**(2**k*m) + b**(2**k*m) = prod_(d \| m) Phi_(2**(k+1)*d)(a, b)` |
| 622 | `eadc3e0f` | `Row` | `a**(2*n) - b**(2*n)` | `(a**n - b**n)*(a**n + b**n)` |
| 623 | `fcdd8123` | `Row` | `a**3 + b**3 over Z` | `(a + b)*(a**2 - a*b + b**2) (second factor irreducible over R)` |
| 624 | `f880d853` | `Row` | `a**6 - b**6 over Z` | `(a - b)*(a + b)*(a**2 + a*b + b**2)*(a**2 - a*b + b**2)` |
| 625 | `52e35dbd` | `Row` | `a**12 - b**12 over Z` | `(a - b)*(a + b)*(a**2 + b**2)*(a**2 + a*b + b**2)*(a**2 - a*b + b**2)*(a**4 - a**2*b**2 + b**4)` |
| 626 | `cbcc00b1` | `Row` | `Aurifeuillian 2**10 + 1 = 1025` | `(2**5 + 2**3 + 1)*(2**5 - 2**3 + 1) = 41*25` |


#### P05.C03 Orthogonal & Recurrent Polynomial Factorization Table  (leaves 627..705, 79 leaves)

| ord | key | kind | expression | explicit form, zeros or factorization |
|---:|:---|:---|:---|:---|
| | | | **Chebyshev polynomials of the first and second kind** | |
| 627 | `3201d52f` | `Row` | `T_0(x)` | `1 (cos(0*t) = T_0(cos t))` |
| 628 | `70a4b93a` | `Row` | `T_1(x)` | `x (cos(1*t) = T_1(cos t))` |
| 629 | `8bafa871` | `Row` | `T_2(x)` | `2*x**2 - 1 (cos(2*t) = T_2(cos t))` |
| 630 | `2f68b79c` | `Row` | `T_3(x)` | `4*x**3 - 3*x (cos(3*t) = T_3(cos t))` |
| 631 | `ef6c74eb` | `Row` | `T_4(x)` | `8*x**4 - 8*x**2 + 1 (cos(4*t) = T_4(cos t))` |
| 632 | `4e0f8b56` | `Row` | `T_5(x)` | `16*x**5 - 20*x**3 + 5*x (cos(5*t) = T_5(cos t))` |
| 633 | `c922dd6d` | `Row` | `T_6(x)` | `32*x**6 - 48*x**4 + 18*x**2 - 1 (cos(6*t) = T_6(cos t))` |
| 634 | `8a48bfb8` | `Row` | `T_7(x)` | `64*x**7 - 112*x**5 + 56*x**3 - 7*x (cos(7*t) = T_7(cos t))` |
| 635 | `8ce064a7` | `Row` | `T_8(x)` | `128*x**8 - 256*x**6 + 160*x**4 - 32*x**2 + 1 (cos(8*t) = T_8(cos t))` |
| 636 | `feeab1f2` | `Row` | `U_0(x)` | `1 (sin(1*t) = sin(t)*U_0(cos t))` |
| 637 | `e0480047` | `Row` | `U_1(x)` | `2*x (sin(2*t) = sin(t)*U_1(cos t))` |
| 638 | `f8a91894` | `Row` | `U_2(x)` | `4*x**2 - 1 (sin(3*t) = sin(t)*U_2(cos t))` |
| 639 | `bc809d89` | `Row` | `U_3(x)` | `8*x**3 - 4*x (sin(4*t) = sin(t)*U_3(cos t))` |
| 640 | `dee1178e` | `Row` | `U_4(x)` | `16*x**4 - 12*x**2 + 1 (sin(5*t) = sin(t)*U_4(cos t))` |
| 641 | `db277143` | `Row` | `U_5(x)` | `32*x**5 - 32*x**3 + 6*x (sin(6*t) = sin(t)*U_5(cos t))` |
| 642 | `d613eab0` | `Row` | `U_6(x)` | `64*x**6 - 80*x**4 + 24*x**2 - 1 (sin(7*t) = sin(t)*U_6(cos t))` |
| 643 | `0183cf85` | `Row` | `U_7(x)` | `128*x**7 - 192*x**5 + 80*x**3 - 8*x (sin(8*t) = sin(t)*U_7(cos t))` |
| 644 | `3765fa5a` | `Row` | `U_8(x)` | `256*x**8 - 448*x**6 + 240*x**4 - 40*x**2 + 1 (sin(9*t) = sin(t)*U_8(cos t))` |
| 645 | `bb013d88` | `Row` | `T_n(x) as a product over its zeros` | `2**(n-1) * prod_(k=1..n) (x - cos((2*k-1)*pi/(2*n)))` |
| 646 | `6d8409f1` | `Row` | `U_n(x) as a product over its zeros` | `2**n * prod_(k=1..n) (x - cos(k*pi/(n+1)))` |
| 647 | `a2ffe3a2` | `Row` | `Chebyshev recurrence` | `T_(n+1)(x) = 2*x*T_n(x) - T_(n-1)(x); U_(n+1)(x) = 2*x*U_n(x) - U_(n-1)(x) (T_0 = 1, T_1 = x, U_0 = 1, U_1 = 2*x)` |
| 648 | `0befedb2` | `Row` | `Pell identity for Chebyshev T_n(x)**2 - (x**2 - 1)*U_(n-1)(x)**2` | `1` |
| 649 | `3ff82bcd` | `Row` | `Product-to-sum for Chebyshev T_m*T_n` | `(T_(m+n) + T_(abs(m-n)))/2` |
| 650 | `775313d4` | `Row` | `Composition T_m(T_n(x))` | `T_(m*n)(x)` |
| 651 | `28547e81` | `Row` | `Derivative relation d/dx T_n(x)` | `n*U_(n-1)(x)` |
| 652 | `f5a153ce` | `Row` | `Chebyshev in factored form with hyperbolic argument T_n(cosh t)` | `cosh(n*t); for x > 1: T_n(x) = cosh(n*acosh(x))` |
| 653 | `779484b5` | `Row` | `Chebyshev generating functions` | `sum_(n>=0) T_n(x)*s**n = (1 - x*s)/(1 - 2*x*s + s**2); sum_(n>=0) U_n(x)*s**n = 1/(1 - 2*x*s + s**2) (abs(s) < 1, abs(x) <= 1)` |
| 654 | `694a6203` | `Row` | `Chebyshev explicit sum T_n(x)` | `(n/2) * sum_(k=0..floor(n/2)) (-1)**k * (n-k-1)!/(k! * (n-2*k)!) * (2*x)**(n-2*k) (n >= 1)` |
| 655 | `a3e868b4` | `Row` | `Chebyshev as determinants` | `U_n(x) = det of the n x n tridiagonal matrix with 2*x on the diagonal and 1 on both off-diagonals` |
| 656 | `611cd686` | `Row` | `Chebyshev in Cardano form (cubic)` | `4*x**3 - 3*x = cos(3*t) with x = cos(t); T_3(x) = 4*x**3 - 3*x` |
| | | | **Dickson polynomials** | |
| 657 | `d56daa99` | `Row` | `Dickson D_2(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n)` | `x**2 - 2*a` |
| 658 | `e9299aa0` | `Row` | `Dickson D_3(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n)` | `x**3 - 3*x*a` |
| 659 | `be79dc63` | `Row` | `Dickson D_4(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n)` | `x**4 - 4*x**2*a + 2*a**2` |
| 660 | `dcea0af2` | `Row` | `Dickson D_5(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n)` | `x**5 - 5*x**3*a + 5*x*a**2` |
| 661 | `ed0ddf7d` | `Row` | `Dickson D_6(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n)` | `x**6 - 6*x**4*a + 9*x**2*a**2 - 2*a**3` |
| 662 | `8ff232b4` | `Row` | `Dickson D_7(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n)` | `x**7 - 7*x**5*a + 14*x**3*a**2 - 7*x*a**3` |
| 663 | `59616d77` | `Row` | `Dickson D_8(x, a) (D_n(y + a/y, a) = y**n + (a/y)**n)` | `x**8 - 8*x**6*a + 20*x**4*a**2 - 16*x**2*a**3 + 2*a**4` |
| 664 | `65d60f26` | `Row` | `Dickson polynomial with a = 1 D_n(x, 1)` | `2*T_n(x/2)` |
| 665 | `d8ae407e` | `Row` | `Dickson product formula D_n(x, a)` | `prod_(k=1..n) (x - 2*sqrt(a)*cos((2*k-1)*pi/(2*n)))` |
| 666 | `7c06cae6` | `Row` | `Dickson multiplicativity D_m(D_n(x, a), a**n)` | `D_(m*n)(x, a)` |
| 667 | `036476ba` | `Row` | `Dickson factorization of x**n + y**n (a = x*y, s = x + y)` | `D_n(s, x*y)` |
| | | | **Fibonacci and Lucas polynomials** | |
| 668 | `2d1c1bbd` | `Row` | `Fibonacci polynomial F_1(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2))` | `1` |
| 669 | `db3832d0` | `Row` | `Fibonacci polynomial F_2(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2))` | `x` |
| 670 | `459a68a3` | `Row` | `Fibonacci polynomial F_3(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2))` | `x**2 + 1` |
| 671 | `9b794fde` | `Row` | `Fibonacci polynomial F_4(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2))` | `x**3 + 2*x` |
| 672 | `deccf819` | `Row` | `Fibonacci polynomial F_5(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2))` | `x**4 + 3*x**2 + 1` |
| 673 | `18a083ec` | `Row` | `Fibonacci polynomial F_6(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2))` | `x**5 + 4*x**3 + 3*x` |
| 674 | `7ee98cbf` | `Row` | `Fibonacci polynomial F_7(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2))` | `x**6 + 5*x**4 + 6*x**2 + 1` |
| 675 | `a145f57a` | `Row` | `Fibonacci polynomial F_8(x) (F_1 = 1, F_2 = x, F_n = x*F_(n-1) + F_(n-2))` | `x**7 + 6*x**5 + 10*x**3 + 4*x` |
| 676 | `c2f21a69` | `Row` | `Lucas polynomial L_2(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2))` | `x**2 + 2` |
| 677 | `2309f09e` | `Row` | `Lucas polynomial L_3(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2))` | `x**3 + 3*x` |
| 678 | `68ae3267` | `Row` | `Lucas polynomial L_4(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2))` | `x**4 + 4*x**2 + 2` |
| 679 | `f64ced4c` | `Row` | `Lucas polynomial L_5(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2))` | `x**5 + 5*x**3 + 5*x` |
| 680 | `ec0d9105` | `Row` | `Lucas polynomial L_6(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2))` | `x**6 + 6*x**4 + 9*x**2 + 2` |
| 681 | `5a2e1e8a` | `Row` | `Lucas polynomial L_7(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2))` | `x**7 + 7*x**5 + 14*x**3 + 7*x` |
| 682 | `ddd0e403` | `Row` | `Lucas polynomial L_8(x) (L_0 = 2, L_1 = x, L_n = x*L_(n-1) + L_(n-2))` | `x**8 + 8*x**6 + 20*x**4 + 16*x**2 + 2` |
| 683 | `b2e984e0` | `Row` | `Fibonacci polynomial in factored form F_n(x)` | `prod_(k=1..n-1) (x - 2*i*cos(k*pi/n))` |
| 684 | `0073b74e` | `Row` | `Lucas polynomial in factored form L_n(x)` | `prod_(k=1..n) (x - 2*i*cos((2*k-1)*pi/(2*n)))` |
| 685 | `90d2845e` | `Row` | `Binet form for F_n(x)` | `(alpha**n - beta**n)/(alpha - beta), alpha, beta = (x +- sqrt(x**2 + 4))/2` |
| 686 | `65d1cc14` | `Row` | `Binet form for L_n(x)` | `alpha**n + beta**n` |
| 687 | `349502b2` | `Row` | `Doubling identity F_(2*n)(x)` | `F_n(x)*L_n(x)` |
| 688 | `ee548e64` | `Row` | `Cassini identity F_(n+1)(x)*F_(n-1)(x) - F_n(x)**2` | `(-1)**n` |
| 689 | `731357dc` | `Row` | `Lucas-Fibonacci square identity L_n(x)**2 - (x**2 + 4)*F_n(x)**2` | `4*(-1)**n` |
| 690 | `32588ed2` | `Row` | `Fibonacci numbers F_n(1) and Lucas numbers L_n(1)` | `1, 1, 2, 3, 5, 8, 13, 21, 34, 55 and 1, 3, 4, 7, 11, 18, 29, 47, 76, 123` |
| 691 | `d8cc942f` | `Row` | `Pell numbers F_n(2) and Pell-Lucas numbers` | `0, 1, 2, 5, 12, 29, 70, 169 for F_n(2), n = 0..7; L_n(2) = 2, 2, 6, 14, 34, 82 for n = 0..5` |
| 692 | `dc3be557` | `Row` | `gcd of Fibonacci polynomials` | `gcd(F_m(x), F_n(x)) = F_gcd(m, n)(x); F_m divides F_n iff m divides n` |
| 693 | `07f6f2b3` | `Row` | `Fibonacci polynomial in terms of Chebyshev` | `F_(n+1)(x) = i**(-n) * U_n(i*x/2)` |
| 694 | `a20ac06f` | `Row` | `Lucas polynomial in terms of Chebyshev` | `L_n(x) = 2*i**(-n)*T_n(i*x/2)` |
| 695 | `47fa7dd8` | `Row` | `Fibonacci closed form with trig argument (x = 2*i*cos t)` | `F_n(2*i*cos(t)) = i**(n-1) * sin(n*t)/sin(t)` |
| | | | **Cardano, Descartes and Ferrari factorization identities** | |
| 696 | `51f4ec45` | `Row` | `Cardano-Vieta factorization of t**3 + p*t + q` | `(t - u - v)*(t - w*u - w**2*v)*(t - w**2*u - w*v) with p = -3*u*v, q = -(u**3 + v**3), w = e**(2*pi*i/3)` |
| 697 | `8be85671` | `Row` | `Cube-sum identity behind Cardano a**3 + b**3 + c**3 - 3*a*b*c` | `(a + b + c)*(a + w*b + w**2*c)*(a + w**2*b + w*c); setting a = u, b = v, c = -t recovers the factorization above` |
| 698 | `e4651370` | `Row` | `Descartes' quartic factorization t**4 + p*t**2 + q*t + r` | `(t**2 + u*t + v)*(t**2 - u*t + w) with v + w = p + u**2, w - v = q/u, v*w = r` |
| 699 | `d92f2d7e` | `Row` | `Descartes resolvent cubic for z = u**2` | `z**3 + 2*p*z**2 + (p**2 - 4*r)*z - q**2 = 0` |
| 700 | `898dd752` | `Row` | `Ferrari completion t**4 + p*t**2 + q*t + r` | `(t**2 + p/2 + m)**2 - (2*m*t**2 - q*t + m**2 + m*p + p**2/4 - r) for every m` |
| 701 | `7ab43149` | `Row` | `Ferrari resolvent cubic (the right side is a perfect square in t)` | `8*m**3 + 8*p*m**2 + (2*p**2 - 8*r)*m - q**2 = 0 (discriminant q**2 - 8*m*(m**2 + m*p + p**2/4 - r) = 0)` |
| 702 | `1df64a84` | `Row` | `Euler's quartic resolvent roots` | `for t**4 + p*t**2 + q*t + r with roots t_1..t_4 (sum 0): (t_1 + t_2)*(t_3 + t_4) etc. are minus the roots of the resolvent cubic in the variable z = (t_1 + t_2)**2: z**3 + 2*p*z**2 + (p**2 - 4*r)*z - q**2 = 0 (same cubic as Descartes with u = t_1 + t_2)` |
| 703 | `e5d8c0e3` | `Row` | `Quartic Galois group via the resolvent` | `S4 / A4 / D4 / C4 / V4 by the Kappe-Warren criterion (see the structural rule above)` |
| 704 | `f060b3b6` | `Row` | `Ferrari quadratic factors (m a root of the resolvent, m != 0)` | `t**4 + p*t**2 + q*t + r = (t**2 + sqrt(2*m)*t + p/2 + m - q/(2*sqrt(2*m)))*(t**2 - sqrt(2*m)*t + p/2 + m + q/(2*sqrt(2*m)))` |
| 705 | `c9120b04` | `Row` | `Lagrange resolvents of a cubic with roots x_1, x_2, x_3 (w = e**(2*pi*i/3))` | `L_1 = x_1 + w*x_2 + w**2*x_3, L_2 = x_1 + w**2*x_2 + w*x_3 with L_1*L_2 = e_1**2 - 3*e_2 and L_1**3 + L_2**3 = 2*e_1**3 - 9*e_1*e_2 + 27*e_3; then x_1 = (e_1 + L_1 + L_2)/3` |


### Part P06 — TRIGONOMETRIC, HYPERBOLIC & EXPONENTIAL EXPANSIONS, MULTIPLE-ANGLE FORMULAS, SUMS/PRODUCTS, INFINITE PRODUCTS & COMPLEX EXPANSIONS  (leaves 706..1034)


#### P06.C01 Core Rules  (leaves 706..719, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 706 | `04d8bfde` | `Rule` | `Euler's Formula` | `e**(i*x) = cos(x) + i*sin(x) for all complex x; cos(x) = (e**(i*x) + e**(-i*x))/2, sin(x) = (e**(i*x) - e**(-i*x))/(2*i)` |
| 707 | `4457f65a` | `Rule` | `De Moivre's Theorem` | `(cos(x) + i*sin(x))**n = cos(n*x) + i*sin(n*x) for integer n (real x); the n-th roots of z = r*e**(i*theta) are r**(1/n)*e**(i*(theta + 2*pi*k)/n), k = 0..n-1` |
| 708 | `451c77d9` | `Rule` | `Binomial Multiple-Angle Formulas` | `cos(n*x) = sum_(k=0..floor(n/2)) (-1)**k * C(n, 2k) * cos(x)**(n-2k) * sin(x)**(2k); sin(n*x) = sum_(k=0..floor((n-1)/2)) (-1)**k * C(n, 2k+1) * cos(x)**(n-2k-1) * sin(x)**(2k+1)` |
| 709 | `e225dcfc` | `Rule` | `Chebyshev Link` | `cos(n*x) = T_n(cos x); sin(n*x) = sin(x)*U_(n-1)(cos x); cosh(n*x) = T_n(cosh x); sinh(n*x) = sinh(x)*U_(n-1)(cosh x)` |
| 710 | `c4e4b69c` | `Rule` | `Osborn's Rule` | `a trigonometric identity becomes the hyperbolic identity after replacing cos by cosh, sin by sinh and every product of two sines (or implicit sine squares, e.g. in tan**2) by minus the product of the corresponding sinh factors` |
| 711 | `f98e2fc2` | `Rule` | `Power-Reduction Formula (Cosine)` | `cos(x)**n = 2**(1-n) * sum_(k=0..ceil(n/2)-1) C(n, k) * cos((n-2k)*x) + (C(n, n/2)/2**n if n even); sin(x)**(2m) = 4**(-m) * (C(2m, m) + 2*sum_(k=1..m) (-1)**k * C(2m, m-k) * cos(2*k*x))` |
| 712 | `8702c0f4` | `Rule` | `Dirichlet Kernel` | `1/2 + sum_(k=1..n) cos(k*x) = sin((n + 1/2)*x) / (2*sin(x/2)) for x not a multiple of 2*pi` |
| 713 | `394c676f` | `Rule` | `Weierstrass (Half-Angle Tangent) Substitution` | `with t = tan(x/2): sin(x) = 2*t/(1 + t**2), cos(x) = (1 - t**2)/(1 + t**2), tan(x) = 2*t/(1 - t**2), dx = 2*dt/(1 + t**2)` |
| 714 | `e2c759a2` | `Rule` | `Mittag-Leffler / Euler Partial Fractions` | `pi*cot(pi*z) = 1/z + sum_(n=1..inf) 2*z/(z**2 - n**2); pi/sin(pi*z) = 1/z + sum_(n=1..inf) (-1)**n * 2*z/(z**2 - n**2); pi**2/sin(pi*z)**2 = sum_(n in Z) 1/(z - n)**2 (z not an integer)` |
| 715 | `8046ec3c` | `Rule` | `Weierstrass Factorization Theorem` | `an entire function f with zeros a_n (multiplicity counted) and f(0) != 0 is f(z) = e**(g(z)) * prod_n E_(p_n)(z/a_n), where E_p(u) = (1 - u)*exp(u + u**2/2 + ... + u**p/p) and g is entire, with sum (r/abs(a_n))**(p_n+1) < inf for every r` |
| 716 | `e2af2c32` | `Rule` | `Hadamard Factorization` | `an entire function of finite order rho has genus at most rho and f(z) = z**m * e**(P(z)) * prod_n E_p(z/a_n) with deg P <= rho and p = floor(rho)` |
| 717 | `7b500e82` | `Rule` | `Jacobi Triple Product` | `prod_(m=1..inf) (1 - q**(2m))*(1 + z*q**(2m-1))*(1 + q**(2m-1)/z) = sum_(n in Z) z**n * q**(n**2) for abs(q) < 1, z != 0` |
| 718 | `eeb2dc98` | `Rule` | `Euler's Pentagonal Number Theorem` | `prod_(n=1..inf) (1 - q**n) = sum_(k in Z) (-1)**k * q**(k*(3*k - 1)/2) for abs(q) < 1` |
| 719 | `73d9aa3e` | `Rule` | `Euler Product for Zeta` | `zeta(s) = prod_p (1 - p**(-s))**(-1) for Re(s) > 1 (p over primes); 1/zeta(s) = prod_p (1 - p**(-s)) = sum_(n>=1) mu(n)/n**s` |


#### P06.C02 Trigonometric Addition, Multiple-Angle & Half-Angle Table  (leaves 720..863, 144 leaves)

| ord | key | kind | expression | expanded identity |
|---:|:---|:---|:---|:---|
| | | | **Addition and subtraction formulas** | |
| 720 | `b9553067` | `Row` | `sin(x +- y)` | `sin(x)*cos(y) +- cos(x)*sin(y)` |
| 721 | `12e836ce` | `Row` | `cos(x +- y)` | `cos(x)*cos(y) -+ sin(x)*sin(y)` |
| 722 | `f87fa772` | `Row` | `tan(x +- y)` | `(tan(x) +- tan(y))/(1 -+ tan(x)*tan(y)) (cos x, cos y, cos(x +- y) != 0)` |
| 723 | `93e946ab` | `Row` | `cot(x +- y)` | `(cot(x)*cot(y) -+ 1)/(cot(y) +- cot(x))` |
| 724 | `16973d87` | `Row` | `sin(x + y + z)` | `sin(x)*cos(y)*cos(z) + cos(x)*sin(y)*cos(z) + cos(x)*cos(y)*sin(z) - sin(x)*sin(y)*sin(z)` |
| 725 | `0cccacf4` | `Row` | `cos(x + y + z)` | `cos(x)*cos(y)*cos(z) - cos(x)*sin(y)*sin(z) - sin(x)*cos(y)*sin(z) - sin(x)*sin(y)*cos(z)` |
| 726 | `7eff5398` | `Row` | `tan(x + y + z)` | `(t_1 + t_2 + t_3 - t_1*t_2*t_3)/(1 - t_1*t_2 - t_2*t_3 - t_3*t_1) with t_k = tan of the k-th angle` |
| 727 | `e1ebd645` | `Row` | `sin(x)**2 - sin(y)**2` | `sin(x + y)*sin(x - y)` |
| 728 | `5ede57fc` | `Row` | `cos(x)**2 - sin(y)**2` | `cos(x + y)*cos(x - y)` |
| 729 | `3d53b3fd` | `Row` | `cos(x)**2 - cos(y)**2` | `-sin(x + y)*sin(x - y)` |
| 730 | `b76b11c4` | `Row` | `Linear combination a*sin(x) + b*cos(x)` | `R*sin(x + phi) with R = sqrt(a**2 + b**2), cos(phi) = a/R, sin(phi) = b/R (equivalently R*cos(x - psi), psi = atan2(a, b))` |
| 731 | `8771ac35` | `Row` | `Shift identities` | `sin(x + pi/2) = cos(x); cos(x + pi/2) = -sin(x); sin(x + pi) = -sin(x); cos(x + pi) = -cos(x); tan(x + pi) = tan(x); sin(pi - x) = sin(x); cos(pi - x) = -cos(x)` |
| 732 | `5afa9246` | `Row` | `Reflection identities` | `sin(-x) = -sin(x); cos(-x) = cos(x); tan(-x) = -tan(x); sin(pi/2 - x) = cos(x); cos(pi/2 - x) = sin(x); tan(pi/2 - x) = cot(x)` |
| 733 | `d6cf8ea9` | `Row` | `Pythagorean family` | `sin(x)**2 + cos(x)**2 = 1; 1 + tan(x)**2 = sec(x)**2; 1 + cot(x)**2 = csc(x)**2` |
| 734 | `07b453e1` | `Row` | `Product form of sin(x) + cos(x)` | `sqrt(2)*sin(x + pi/4) = sqrt(2)*cos(x - pi/4)` |
| 735 | `d332489b` | `Row` | `Complement of tan` | `1 - tan(x) = sqrt(2)*sin(pi/4 - x)/cos(x); 1 + tan(x) = sqrt(2)*sin(pi/4 + x)/cos(x)` |
| | | | **Double, triple and multiple angles** | |
| 736 | `f52a451c` | `Row` | `sin(2x)` | `2*sin(x)*cos(x) = 2*tan(x)/(1 + tan(x)**2)` |
| 737 | `5bc2562d` | `Row` | `cos(2x)` | `cos(x)**2 - sin(x)**2 = 2*cos(x)**2 - 1 = 1 - 2*sin(x)**2 = (1 - tan(x)**2)/(1 + tan(x)**2)` |
| 738 | `a703f389` | `Row` | `tan(2x)` | `2*tan(x)/(1 - tan(x)**2)` |
| 739 | `3d0cc5c8` | `Row` | `cot(2x)` | `(cot(x)**2 - 1)/(2*cot(x)) = (cot(x) - tan(x))/2` |
| 740 | `8892fb47` | `Row` | `sin(3x)` | `3*sin(x) - 4*sin(x)**3 = sin(x)*(3 - 4*sin(x)**2) = sin(x)*(4*cos(x)**2 - 1)` |
| 741 | `c859a002` | `Row` | `cos(3x)` | `4*cos(x)**3 - 3*cos(x) = cos(x)*(4*cos(x)**2 - 3) = cos(x)*(1 - 4*sin(x)**2)` |
| 742 | `9373646e` | `Row` | `tan(3x)` | `(3*tan(x) - tan(x)**3)/(1 - 3*tan(x)**2)` |
| 743 | `f7fb78c6` | `Row` | `sin(4x)` | `4*sin(x)*cos(x)*(2*cos(x)**2 - 1) = 4*sin(x)*cos(x) - 8*sin(x)**3*cos(x)` |
| 744 | `220ad54b` | `Row` | `cos(4x)` | `8*cos(x)**4 - 8*cos(x)**2 + 1 = 1 - 8*sin(x)**2 + 8*sin(x)**4` |
| 745 | `a91107c1` | `Row` | `sin(5x)` | `16*sin(x)**5 - 20*sin(x)**3 + 5*sin(x) = sin(x)*(16*cos(x)**4 - 12*cos(x)**2 + 1)` |
| 746 | `8ea21f20` | `Row` | `cos(5x)` | `16*cos(x)**5 - 20*cos(x)**3 + 5*cos(x)` |
| 747 | `18798540` | `Row` | `sin(6x)` | `2*sin(3x)*cos(3x) = cos(x)*sin(x)*(32*cos(x)**4 - 32*cos(x)**2 + 6) = 6*sin(x)*cos(x) - 32*sin(x)**3*cos(x) + 32*sin(x)**5*cos(x)` |
| 748 | `1f39a1a1` | `Row` | `cos(6x)` | `32*cos(x)**6 - 48*cos(x)**4 + 18*cos(x)**2 - 1 = 1 - 18*sin(x)**2 + 48*sin(x)**4 - 32*sin(x)**6` |
| 749 | `115f9cad` | `Row` | `cos(5x) by the binomial formula` | `sum_(k=0..2) (-1)**k*C(5, 2k)*cos(x)**(5-2k)*sin(x)**(2k)` |
| 750 | `938f8d50` | `Row` | `sin(5x) by the binomial formula` | `sum_(k=0..2) (-1)**k*C(5, 2k+1)*cos(x)**(4-2k)*sin(x)**(2k+1)` |
| 751 | `464ed158` | `Row` | `sin(nx) in powers of sin(x), n odd` | `polynomial in sin(x) of degree n: sin(3x) = 3 s - 4 s**3, sin(5x) = 5 s - 20 s**3 + 16 s**5, sin(7x) = 7 s - 56 s**3 + 112 s**5 - 64 s**7 (s = sin x)` |
| 752 | `ec42d3c5` | `Row` | `cos(nx) in powers of cos(x), n = 7, 8` | `cos(7x) = 64 c**7 - 112 c**5 + 56 c**3 - 7 c; cos(8x) = 128 c**8 - 256 c**6 + 160 c**4 - 32 c**2 + 1 (c = cos x)` |
| 753 | `ef8c490f` | `Row` | `Closed forms for tan(nx)` | `tan(n*x) = sum_k (-1)**k*C(n, 2k+1)*tan(x)**(2k+1) / sum_k (-1)**k*C(n, 2k)*tan(x)**(2k)` |
| | | | **tan(nx) as a rational function of t = tan(x), n = 2..8** | |
| 754 | `510106e7` | `Row` | `tan(2*x)` | `(2*t)/(-t**2 + 1), t = tan(x)` |
| 755 | `4c3534be` | `Row` | `tan(3*x)` | `(-t**3 + 3*t)/(-3*t**2 + 1), t = tan(x)` |
| 756 | `f3ee4a35` | `Row` | `tan(4*x)` | `(-4*t**3 + 4*t)/(t**4 - 6*t**2 + 1), t = tan(x)` |
| 757 | `7883ac34` | `Row` | `tan(5*x)` | `(t**5 - 10*t**3 + 5*t)/(5*t**4 - 10*t**2 + 1), t = tan(x)` |
| 758 | `b0ebc25b` | `Row` | `tan(6*x)` | `(6*t**5 - 20*t**3 + 6*t)/(-t**6 + 15*t**4 - 15*t**2 + 1), t = tan(x)` |
| 759 | `f1552ca2` | `Row` | `tan(7*x)` | `(-t**7 + 21*t**5 - 35*t**3 + 7*t)/(-7*t**6 + 35*t**4 - 21*t**2 + 1), t = tan(x)` |
| 760 | `b67b1539` | `Row` | `tan(8*x)` | `(-8*t**7 + 56*t**5 - 56*t**3 + 8*t)/(t**8 - 28*t**6 + 70*t**4 - 28*t**2 + 1), t = tan(x)` |
| | | | **Half-angle and Weierstrass formulas** | |
| 761 | `26129a17` | `Row` | `sin(x/2)` | `+-sqrt((1 - cos(x))/2) (sign by the quadrant of x/2)` |
| 762 | `c84d56e8` | `Row` | `cos(x/2)` | `+-sqrt((1 + cos(x))/2) (sign by the quadrant of x/2)` |
| 763 | `64c0c1c4` | `Row` | `tan(x/2)` | `sin(x)/(1 + cos(x)) = (1 - cos(x))/sin(x) = +-sqrt((1 - cos(x))/(1 + cos(x)))` |
| 764 | `7fbffcc3` | `Row` | `cot(x/2)` | `(1 + cos(x))/sin(x) = sin(x)/(1 - cos(x)) = csc(x) + cot(x)` |
| 765 | `5beb31b4` | `Row` | `Weierstrass sin(x), t = tan(x/2)` | `2*t/(1 + t**2)` |
| 766 | `ac9ff025` | `Row` | `Weierstrass cos(x), t = tan(x/2)` | `(1 - t**2)/(1 + t**2)` |
| 767 | `8946c0a1` | `Row` | `Weierstrass tan(x), t = tan(x/2)` | `2*t/(1 - t**2)` |
| 768 | `26d945e7` | `Row` | `Half-angle with exact values` | `sin(pi/12) = (sqrt(6) - sqrt(2))/4; cos(pi/12) = (sqrt(6) + sqrt(2))/4; tan(pi/12) = 2 - sqrt(3); sin(pi/8) = sqrt(2 - sqrt(2))/2; cos(pi/8) = sqrt(2 + sqrt(2))/2; tan(pi/8) = sqrt(2) - 1` |
| 769 | `76e2570a` | `Row` | `Exact values at multiples of pi/5` | `cos(pi/5) = (1 + sqrt(5))/4; cos(2*pi/5) = (sqrt(5) - 1)/4; sin(pi/10) = (sqrt(5) - 1)/4; sin(pi/5) = sqrt(10 - 2*sqrt(5))/4` |
| 770 | `81556c17` | `Row` | `Exact values at pi/7 and pi/9 (cubic irrationals)` | `cos(pi/7), cos(3*pi/7), cos(5*pi/7) are the roots of 8*y**3 - 4*y**2 - 4*y + 1 = 0; cos(2*pi/9), cos(4*pi/9), cos(8*pi/9) are the roots of 8*y**3 - 6*y + 1 = 0` |
| 771 | `641d6049` | `Row` | `Constructible pi/17 cosine` | `cos(2*pi/17) = (-1 + sqrt(17) + sqrt(34 - 2*sqrt(17)) + 2*sqrt(17 + 3*sqrt(17) - sqrt(34 - 2*sqrt(17)) - 2*sqrt(34 + 2*sqrt(17))))/16 (Gauss)` |
| 772 | `776d8aa7` | `Row` | `Constructibility criterion` | `the regular n-gon is constructible by ruler and compass iff n = 2**k * p_1*...*p_r with distinct Fermat primes p_i (3, 5, 17, 257, 65537)` |
| | | | **Product-to-sum (Werner) and sum-to-product (prosthaphaeresis)** | |
| 773 | `ef7fe2a1` | `Row` | `sin(x)*cos(y)` | `(sin(x + y) + sin(x - y))/2` |
| 774 | `62cae6eb` | `Row` | `cos(x)*sin(y)` | `(sin(x + y) - sin(x - y))/2` |
| 775 | `d05c8d00` | `Row` | `cos(x)*cos(y)` | `(cos(x - y) + cos(x + y))/2` |
| 776 | `5bcde9b6` | `Row` | `sin(x)*sin(y)` | `(cos(x - y) - cos(x + y))/2` |
| 777 | `271e28f8` | `Row` | `tan(x)*tan(y)` | `(cos(x - y) - cos(x + y))/(cos(x - y) + cos(x + y))` |
| 778 | `3c00dec9` | `Row` | `sin(x) + sin(y)` | `2*sin((x + y)/2)*cos((x - y)/2)` |
| 779 | `3a99a0ff` | `Row` | `sin(x) - sin(y)` | `2*cos((x + y)/2)*sin((x - y)/2)` |
| 780 | `21f9aec7` | `Row` | `cos(x) + cos(y)` | `2*cos((x + y)/2)*cos((x - y)/2)` |
| 781 | `a1a92ad5` | `Row` | `cos(x) - cos(y)` | `-2*sin((x + y)/2)*sin((x - y)/2)` |
| 782 | `b66310ec` | `Row` | `tan(x) +- tan(y)` | `sin(x +- y)/(cos(x)*cos(y))` |
| 783 | `5f384af0` | `Row` | `cot(x) +- cot(y)` | `sin(y +- x)/(sin(x)*sin(y)) (sin x, sin y != 0)` |
| 784 | `05cd8e33` | `Row` | `sin(x)*sin(y)*sin(z)` | `(sin(x + y - z) + sin(y + z - x) + sin(z + x - y) - sin(x + y + z))/4` |
| 785 | `c517e5ce` | `Row` | `cos(x)*cos(y)*cos(z)` | `(cos(x + y + z) + cos(x + y - z) + cos(y + z - x) + cos(z + x - y))/4` |
| 786 | `d284e2af` | `Row` | `1 + cos(x)` | `2*cos(x/2)**2` |
| 787 | `fcfedb89` | `Row` | `1 - cos(x)` | `2*sin(x/2)**2` |
| 788 | `c77ecd81` | `Row` | `1 +- sin(x)` | `2*sin(pi/4 +- x/2)**2 = (sin(x/2) +- cos(x/2))**2` |
| 789 | `a859e9a8` | `Row` | `1 + tan(x)*tan(y)` | `cos(x - y)/(cos(x)*cos(y))` |
| | | | **Power reduction** | |
| 790 | `670f4b36` | `Row` | `sin(x)**2` | `(1 - cos(2x))/2` |
| 791 | `96974817` | `Row` | `cos(x)**2` | `(1 + cos(2x))/2` |
| 792 | `d381f524` | `Row` | `sin(x)*cos(x)` | `sin(2x)/2` |
| 793 | `680f4cc9` | `Row` | `sin(x)**3` | `(3*sin(x) - sin(3x))/4` |
| 794 | `95974684` | `Row` | `cos(x)**3` | `(3*cos(x) + cos(3x))/4` |
| 795 | `690f4e5c` | `Row` | `sin(x)**4` | `(3 - 4*cos(2x) + cos(4x))/8` |
| 796 | `949744f1` | `Row` | `cos(x)**4` | `(3 + 4*cos(2x) + cos(4x))/8` |
| 797 | `6a0f4fef` | `Row` | `sin(x)**5` | `(10*sin(x) - 5*sin(3x) + sin(5x))/16` |
| 798 | `9397435e` | `Row` | `cos(x)**5` | `(10*cos(x) + 5*cos(3x) + cos(5x))/16` |
| 799 | `6b0f5182` | `Row` | `sin(x)**6` | `(10 - 15*cos(2x) + 6*cos(4x) - cos(6x))/32` |
| 800 | `929741cb` | `Row` | `cos(x)**6` | `(10 + 15*cos(2x) + 6*cos(4x) + cos(6x))/32` |
| 801 | `8bc3b06c` | `Row` | `sin(x)**2*cos(x)**2` | `(1 - cos(4x))/8` |
| 802 | `695e07f8` | `Row` | `sin(x)**3*cos(x)**3` | `(3*sin(2x) - sin(6x))/32` |
| 803 | `89c3ad46` | `Row` | `sin(x)**2*cos(x)**4` | `(2 + cos(2x) - 2*cos(4x) - cos(6x))/32` |
| 804 | `289cdfbe` | `Row` | `sin(x)**4*cos(x)**2` | `(2 - cos(2x) - 2*cos(4x) + cos(6x))/32` |
| 805 | `5832e08b` | `Row` | `sin(x)**3*cos(x)` | `(2*sin(2x) - sin(4x))/8` |
| 806 | `9b3605a9` | `Row` | `sin(x)*cos(x)**3` | `(2*sin(2x) + sin(4x))/8` |
| 807 | `7ed69ced` | `Row` | `General cos(x)**n` | `see the power-reduction rule: cos(x)**n = 2**(1-n)*sum_(k<n/2) C(n, k)*cos((n-2k)*x) (+ middle term for even n)` |
| 808 | `b8dec4d2` | `Row` | `General sin(x)**(2m)` | `4**(-m)*(C(2m, m) + 2*sum_(k=1..m) (-1)**k*C(2m, m-k)*cos(2*k*x))` |
| 809 | `e1dc140a` | `Row` | `General sin(x)**(2m+1)` | `4**(-m)*sum_(k=0..m) (-1)**k * C(2m+1, m-k) * sin((2*k+1)*x)` |
| 810 | `d859f4fc` | `Row` | `Integral-ready form of cos(x)**n` | `(1/2**n) * sum_(k=0..n) C(n, k) * cos((n - 2k)*x)` |
| | | | **Special-angle and triangle identities** | |
| 811 | `83de5052` | `Row` | `sin(x)*sin(pi/3 - x)*sin(pi/3 + x)` | `sin(3x)/4` |
| 812 | `ee425265` | `Row` | `cos(x)*cos(pi/3 - x)*cos(pi/3 + x)` | `cos(3x)/4` |
| 813 | `3f5a9049` | `Row` | `tan(x)*tan(pi/3 - x)*tan(pi/3 + x)` | `tan(3x)` |
| 814 | `74bfcca7` | `Row` | `Morrie's law prod_(k=0..n-1) cos(2**k*x)` | `sin(2**n*x)/(2**n*sin(x))` |
| 815 | `02689119` | `Row` | `Morrie's law at pi/9` | `cos(pi/9)*cos(2*pi/9)*cos(4*pi/9) = 1/8` |
| 816 | `2305e674` | `Row` | `Multiple-angle sine product sin(n*x)` | `2**(n-1) * prod_(k=0..n-1) sin(x + k*pi/n)` |
| 817 | `c1f1136e` | `Row` | `Sine product at rational angles prod_(k=1..n-1) sin(k*pi/n)` | `n/2**(n-1)` |
| 818 | `1f0ede32` | `Row` | `Cosine product at rational angles prod_(k=1..n) cos(k*pi/(2*n+1))` | `2**(-n)` |
| 819 | `b3105ca0` | `Row` | `Sum of cosines of equally spaced angles sum_(k=0..n-1) cos(x + 2*pi*k/n)` | `0 for n >= 2` |
| 820 | `4b1c9bea` | `Row` | `Arithmetic-progression sine sum sum_(k=0..n-1) sin(a + k*d)` | `sin(n*d/2)*sin(a + (n-1)*d/2)/sin(d/2)` |
| 821 | `d2c58187` | `Row` | `Arithmetic-progression cosine sum sum_(k=0..n-1) cos(a + k*d)` | `sin(n*d/2)*cos(a + (n-1)*d/2)/sin(d/2)` |
| 822 | `6b42e62e` | `Row` | `Dirichlet kernel 1/2 + sum_(k=1..n) cos(k*x)` | `sin((n + 1/2)*x)/(2*sin(x/2))` |
| 823 | `269d85e5` | `Row` | `Fejer kernel sum_(k=-n..n) (1 - abs(k)/(n+1))*e**(i*k*x)` | `(1/(n+1)) * (sin((n+1)*x/2)/sin(x/2))**2` |
| 824 | `446e570c` | `Row` | `Triangle A + B + C = pi: sin(A) + sin(B) + sin(C)` | `4*cos(A/2)*cos(B/2)*cos(C/2)` |
| 825 | `b84bc0b4` | `Row` | `Triangle A + B + C = pi: sin(2A) + sin(2B) + sin(2C)` | `4*sin(A)*sin(B)*sin(C)` |
| 826 | `c284aa21` | `Row` | `Triangle A + B + C = pi: cos(A) + cos(B) + cos(C)` | `1 + 4*sin(A/2)*sin(B/2)*sin(C/2)` |
| 827 | `d81da72b` | `Row` | `Triangle A + B + C = pi: cos(A)**2 + cos(B)**2 + cos(C)**2` | `1 - 2*cos(A)*cos(B)*cos(C)` |
| 828 | `13673b1e` | `Row` | `Triangle A + B + C = pi: sin(A)**2 + sin(B)**2 + sin(C)**2` | `2 + 2*cos(A)*cos(B)*cos(C)` |
| 829 | `11e8c391` | `Row` | `Triangle A + B + C = pi: tan(A) + tan(B) + tan(C)` | `tan(A)*tan(B)*tan(C) (no angle equal to pi/2)` |
| 830 | `7166ea87` | `Row` | `Triangle A + B + C = pi: cot(A)*cot(B) + cot(B)*cot(C) + cot(C)*cot(A)` | `1` |
| 831 | `e3df7a17` | `Row` | `Triangle A + B + C = pi: tan(A/2)*tan(B/2) + tan(B/2)*tan(C/2) + tan(C/2)*tan(A/2)` | `1` |
| | | | **Inverse trigonometric identities** | |
| 832 | `3e068aef` | `Row` | `arcsin(x) + arccos(x)` | `pi/2 for abs(x) <= 1` |
| 833 | `eca055f0` | `Row` | `arctan(x) + arctan(1/x)` | `pi/2 for x > 0; -pi/2 for x < 0` |
| 834 | `f38749c5` | `Row` | `arctan(x) + arctan(y)` | `arctan((x + y)/(1 - x*y)) for x*y < 1; + pi for x*y > 1, x > 0; - pi for x*y > 1, x < 0` |
| 835 | `3c6af133` | `Row` | `arctan(x) - arctan(y)` | `arctan((x - y)/(1 + x*y)) for x*y > -1` |
| 836 | `1fc97f6d` | `Row` | `2*arctan(x)` | `arctan(2*x/(1 - x**2)) for abs(x) < 1; = arcsin(2*x/(1 + x**2)) = arccos((1 - x**2)/(1 + x**2)) for x >= 0` |
| 837 | `e094cfeb` | `Row` | `Euler's arctangent split` | `pi/4 = arctan(1/2) + arctan(1/3)` |
| 838 | `4b083a39` | `Row` | `Machin's formula` | `pi/4 = 4*arctan(1/5) - arctan(1/239)` |
| 839 | `f2008719` | `Row` | `Hutton's formula` | `pi/4 = 2*arctan(1/3) + arctan(1/7)` |
| 840 | `3cc3b9f3` | `Row` | `Takano's formula` | `pi/4 = 12*arctan(1/49) + 32*arctan(1/57) - 5*arctan(1/239) + 12*arctan(1/110443)` |
| 841 | `5fbb2e89` | `Row` | `Gauss's arctangent formula` | `pi/4 = 12*arctan(1/18) + 8*arctan(1/57) - 5*arctan(1/239)` |
| 842 | `c9e0d716` | `Row` | `sin(arccos x) = cos(arcsin x)` | `sqrt(1 - x**2) for abs(x) <= 1` |
| 843 | `048556ad` | `Row` | `tan(arcsin x)` | `x/sqrt(1 - x**2) for abs(x) < 1` |
| 844 | `782721ef` | `Row` | `sin(arctan x)` | `x/sqrt(1 + x**2)` |
| 845 | `cf13dbbc` | `Row` | `cos(arctan x)` | `1/sqrt(1 + x**2)` |
| 846 | `dcfe63f4` | `Row` | `arcsin(x) as a logarithm` | `-i*ln(i*x + sqrt(1 - x**2)) (principal values)` |
| 847 | `d6a8a493` | `Row` | `arccos(x) as a logarithm` | `-i*ln(x + i*sqrt(1 - x**2)) (principal values)` |
| 848 | `77e5da6f` | `Row` | `arctan(x) as a logarithm` | `(1/(2*i))*ln((1 + i*x)/(1 - i*x)) (principal values)` |
| 849 | `0c31948f` | `Row` | `arccos(x) in terms of arctan` | `2*arctan(sqrt(1 - x**2)/(1 + x)) for -1 < x <= 1` |
| 850 | `afe85ba9` | `Row` | `Series of the arctangent` | `arctan(x) = sum_(k=0..inf) (-1)**k * x**(2k+1)/(2k+1) for abs(x) <= 1` |
| 851 | `bbab293d` | `Row` | `Series of the arcsine` | `arcsin(x) = sum_(k=0..inf) C(2k, k)*x**(2k+1)/(4**k*(2k+1)) for abs(x) <= 1` |
| | | | **Series and partial-fraction expansions of trigonometric functions** | |
| 852 | `3e55e6c4` | `Row` | `sin(x)` | `sum_(k=0..inf) (-1)**k*x**(2k+1)/(2k+1)! = x - x**3/6 + x**5/120 - x**7/5040 + ... for all x` |
| 853 | `b642425f` | `Row` | `cos(x)` | `sum_(k=0..inf) (-1)**k*x**(2k)/(2k)! = 1 - x**2/2 + x**4/24 - x**6/720 + ... for all x` |
| 854 | `b63d5643` | `Row` | `tan(x)` | `x + x**3/3 + 2*x**5/15 + 17*x**7/315 + 62*x**9/2835 + ... for abs(x) < pi/2` |
| 855 | `dea669d1` | `Row` | `sec(x)` | `1 + x**2/2 + 5*x**4/24 + 61*x**6/720 + 277*x**8/8064 + ... for abs(x) < pi/2` |
| 856 | `1d11583b` | `Row` | `csc(x)` | `1/x + x/6 + 7*x**3/360 + 31*x**5/15120 + ... for 0 < abs(x) < pi` |
| 857 | `939f8a68` | `Row` | `cot(x)` | `1/x - x/3 - x**3/45 - 2*x**5/945 - ... for 0 < abs(x) < pi` |
| 858 | `32ebfdf2` | `Row` | `Bernoulli form of tan(x)` | `sum_(n>=1) (-1)**(n-1)*2**(2n)*(2**(2n) - 1)*B_(2n)*x**(2n-1)/(2n)!` |
| 859 | `13de5dc5` | `Row` | `Bernoulli form of cot(x)` | `1/x + sum_(n>=1) (-1)**n*2**(2n)*B_(2n)*x**(2n-1)/(2n)!` |
| 860 | `e15a7b29` | `Row` | `Mittag-Leffler pi*cot(pi*z)` | `1/z + sum_(n=1..inf) 2*z/(z**2 - n**2) (z not an integer, symmetric partial sums)` |
| 861 | `a640e8a9` | `Row` | `Partial fractions of 1/sin(x)**2` | `sum_(n in Z) 1/(x - n*pi)**2` |
| 862 | `e3f0b04a` | `Row` | `Partial fractions of tan(x)` | `-sum_(n=0..inf) 2*x/(x**2 - ((2n+1)*pi/2)**2) = sum_(n=0..inf) 8*x/((2n+1)**2*pi**2 - 4*x**2)` |
| 863 | `0e9e9c50` | `Row` | `Euler sum sin(x)/x as a product of cosines` | `prod_(k=1..inf) cos(x/2**k) for x != 0 (Viete/Euler)` |


#### P06.C03 Hyperbolic & Exponential Expansion Table  (leaves 864..946, 83 leaves)

| ord | key | kind | expression | expanded identity |
|---:|:---|:---|:---|:---|
| | | | **Hyperbolic basics and addition formulas** | |
| 864 | `83f214ee` | `Row` | `Exponential definitions` | `sinh(x) = (e**x - e**(-x))/2; cosh(x) = (e**x + e**(-x))/2; tanh(x) = (e**x - e**(-x))/(e**x + e**(-x)) = (e**(2x) - 1)/(e**(2x) + 1)` |
| 865 | `6325c764` | `Row` | `Exponential from hyperbolics` | `e**x = cosh(x) + sinh(x); e**(-x) = cosh(x) - sinh(x)` |
| 866 | `f3a240f6` | `Row` | `Hyperbolic Pythagorean identities` | `cosh(x)**2 - sinh(x)**2 = 1; 1 - tanh(x)**2 = sech(x)**2; coth(x)**2 - 1 = csch(x)**2` |
| 867 | `68a6115d` | `Row` | `sinh(x +- y)` | `sinh(x)*cosh(y) +- cosh(x)*sinh(y)` |
| 868 | `3f277e4e` | `Row` | `cosh(x +- y)` | `cosh(x)*cosh(y) +- sinh(x)*sinh(y)` |
| 869 | `4f1310ea` | `Row` | `tanh(x +- y)` | `(tanh(x) +- tanh(y))/(1 +- tanh(x)*tanh(y))` |
| 870 | `85672e69` | `Row` | `coth(x +- y)` | `(1 +- coth(x)*coth(y))/(coth(x) +- coth(y))` |
| 871 | `e04ee9aa` | `Row` | `sinh(2x)` | `2*sinh(x)*cosh(x) = 2*tanh(x)/(1 - tanh(x)**2)` |
| 872 | `c5f371ad` | `Row` | `cosh(2x)` | `cosh(x)**2 + sinh(x)**2 = 2*cosh(x)**2 - 1 = 1 + 2*sinh(x)**2 = (1 + tanh(x)**2)/(1 - tanh(x)**2)` |
| 873 | `383aeb91` | `Row` | `tanh(2x)` | `2*tanh(x)/(1 + tanh(x)**2)` |
| 874 | `113c9fb5` | `Row` | `sinh(3x)` | `3*sinh(x) + 4*sinh(x)**3 = sinh(x)*(4*cosh(x)**2 - 1)` |
| 875 | `328abb82` | `Row` | `cosh(3x)` | `4*cosh(x)**3 - 3*cosh(x)` |
| 876 | `44aa8ed6` | `Row` | `tanh(3x)` | `(3*tanh(x) + tanh(x)**3)/(1 + 3*tanh(x)**2)` |
| 877 | `8c3bf0cb` | `Row` | `cosh(4x)` | `8*cosh(x)**4 - 8*cosh(x)**2 + 1` |
| 878 | `d9ff87d3` | `Row` | `sinh(5x)` | `16*sinh(x)**5 + 20*sinh(x)**3 + 5*sinh(x)` |
| 879 | `f8d33aa0` | `Row` | `cosh(5x)` | `16*cosh(x)**5 - 20*cosh(x)**3 + 5*cosh(x)` |
| 880 | `896abd21` | `Row` | `cosh(6x)` | `32*cosh(x)**6 - 48*cosh(x)**4 + 18*cosh(x)**2 - 1` |
| 881 | `2fa32be8` | `Row` | `sinh(nx) and cosh(nx) via binomial` | `cosh(n*x) = sum_(k=0..floor(n/2)) C(n, 2k)*cosh(x)**(n-2k)*sinh(x)**(2k); sinh(n*x) = sum_(k=0..floor((n-1)/2)) C(n, 2k+1)*cosh(x)**(n-2k-1)*sinh(x)**(2k+1)` |
| 882 | `1eb5dcd1` | `Row` | `De Moivre hyperbolic form` | `(cosh(x) + sinh(x))**n = cosh(n*x) + sinh(n*x) = e**(n*x)` |
| | | | **Half-angle, Weierstrass, product-to-sum and power reduction (hyperbolic)** | |
| 883 | `7687e3a5` | `Row` | `sinh(x/2)**2` | `(cosh(x) - 1)/2` |
| 884 | `a364dfa2` | `Row` | `cosh(x/2)**2` | `(cosh(x) + 1)/2` |
| 885 | `954d560c` | `Row` | `tanh(x/2)` | `sinh(x)/(1 + cosh(x)) = (cosh(x) - 1)/sinh(x)` |
| 886 | `c4d98122` | `Row` | `Weierstrass sinh(x), t = tanh(x/2)` | `2*t/(1 - t**2)` |
| 887 | `3c3c7ee3` | `Row` | `Weierstrass cosh(x), t = tanh(x/2)` | `(1 + t**2)/(1 - t**2)` |
| 888 | `3ba23d5f` | `Row` | `Weierstrass tanh(x), t = tanh(x/2)` | `2*t/(1 + t**2)` |
| 889 | `9f76e36d` | `Row` | `sinh(x)*cosh(y)` | `(sinh(x + y) + sinh(x - y))/2` |
| 890 | `97e13a6c` | `Row` | `cosh(x)*cosh(y)` | `(cosh(x + y) + cosh(x - y))/2` |
| 891 | `79903b10` | `Row` | `sinh(x)*sinh(y)` | `(cosh(x + y) - cosh(x - y))/2` |
| 892 | `351c4f19` | `Row` | `sinh(x) + sinh(y)` | `2*sinh((x + y)/2)*cosh((x - y)/2)` |
| 893 | `552ce287` | `Row` | `sinh(x) - sinh(y)` | `2*cosh((x + y)/2)*sinh((x - y)/2)` |
| 894 | `21288d59` | `Row` | `cosh(x) + cosh(y)` | `2*cosh((x + y)/2)*cosh((x - y)/2)` |
| 895 | `43d5bcf3` | `Row` | `cosh(x) - cosh(y)` | `2*sinh((x + y)/2)*sinh((x - y)/2)` |
| 896 | `56856554` | `Row` | `sinh(x)**2` | `(cosh(2x) - 1)/2` |
| 897 | `c2d68f97` | `Row` | `cosh(x)**2` | `(cosh(2x) + 1)/2` |
| 898 | `578566e7` | `Row` | `sinh(x)**3` | `(sinh(3x) - 3*sinh(x))/4` |
| 899 | `c1d68e04` | `Row` | `cosh(x)**3` | `(cosh(3x) + 3*cosh(x))/4` |
| 900 | `5485622e` | `Row` | `sinh(x)**4` | `(cosh(4x) - 4*cosh(2x) + 3)/8` |
| 901 | `c0d68c71` | `Row` | `cosh(x)**4` | `(cosh(4x) + 4*cosh(2x) + 3)/8` |
| | | | **Hyperbolic-trigonometric bridges and inverse hyperbolic functions** | |
| 902 | `49416676` | `Row` | `Imaginary arguments` | `cosh(i*x) = cos(x); sinh(i*x) = i*sin(x); tanh(i*x) = i*tan(x); cos(i*x) = cosh(x); sin(i*x) = i*sinh(x); tan(i*x) = i*tanh(x)` |
| 903 | `b5cad740` | `Row` | `cosh(x + i*y)` | `cosh(x)*cos(y) + i*sinh(x)*sin(y)` |
| 904 | `322e27b9` | `Row` | `sinh(x + i*y)` | `sinh(x)*cos(y) + i*cosh(x)*sin(y)` |
| 905 | `8e2d48c0` | `Row` | `cos(x + i*y)` | `cos(x)*cosh(y) - i*sin(x)*sinh(y)` |
| 906 | `d8946edb` | `Row` | `sin(x + i*y)` | `sin(x)*cosh(y) + i*cos(x)*sinh(y)` |
| 907 | `b08813e4` | `Row` | `tan(x + i*y)` | `(sin(2x) + i*sinh(2y))/(cos(2x) + cosh(2y))` |
| 908 | `0f3a1ee4` | `Row` | `Modulus of sine and cosine` | `abs(sin(x + i*y))**2 = sin(x)**2 + sinh(y)**2 = cosh(y)**2 - cos(x)**2; abs(cos(x + i*y))**2 = cos(x)**2 + sinh(y)**2` |
| 909 | `2d676724` | `Row` | `arcsinh(x)` | `ln(x + sqrt(x**2 + 1)) for all real x` |
| 910 | `98939725` | `Row` | `arccosh(x)` | `ln(x + sqrt(x**2 - 1)) for x >= 1` |
| 911 | `7c8ad831` | `Row` | `arctanh(x)` | `(1/2)*ln((1 + x)/(1 - x)) for abs(x) < 1` |
| 912 | `38d1df70` | `Row` | `arccoth(x)` | `(1/2)*ln((x + 1)/(x - 1)) for abs(x) > 1` |
| 913 | `1baaba6f` | `Row` | `arcsech(x)` | `ln((1 + sqrt(1 - x**2))/x) for 0 < x <= 1` |
| 914 | `6bc7dd29` | `Row` | `arccsch(x)` | `ln(1/x + sqrt(1/x**2 + 1)) for x > 0` |
| 915 | `b2382488` | `Row` | `Gudermannian gd(x)` | `arctan(sinh(x)) = 2*arctan(tanh(x/2)) = 2*arctan(e**x) - pi/2; sinh(x) = tan(gd(x)), cosh(x) = sec(gd(x)), tanh(x) = sin(gd(x))` |
| 916 | `0bbf3c7f` | `Row` | `Hyperbolic series` | `sinh(x) = sum x**(2k+1)/(2k+1)!; cosh(x) = sum x**(2k)/(2k)! (all x); tanh(x) = x - x**3/3 + 2*x**5/15 - 17*x**7/315 + 62*x**9/2835 - ... for abs(x) < pi/2` |
| 917 | `e050647d` | `Row` | `Hyperbolic secant series` | `sech(x) = 1 - x**2/2 + 5*x**4/24 - 61*x**6/720 + ... (Euler numbers) for abs(x) < pi/2` |
| 918 | `73fcc95d` | `Row` | `Hyperbolic cotangent partial fractions` | `pi*coth(pi*z) = 1/z + sum_(n=1..inf) 2*z/(z**2 + n**2) for z not a nonzero imaginary multiple of integers` |
| 919 | `3cbf345f` | `Row` | `Hyperbolic sums of angles` | `sum_(k=0..n-1) cosh(a + k*d) = sinh(n*d/2)*cosh(a + (n-1)*d/2)/sinh(d/2)` |
| 920 | `6aa8dff6` | `Row` | `Hyperbolic sine sum` | `sum_(k=0..n-1) sinh(a + k*d) = sinh(n*d/2)*sinh(a + (n-1)*d/2)/sinh(d/2)` |
| | | | **Exponent and logarithm laws (expansion rules)** | |
| 921 | `d0401d87` | `Row` | `Product of powers` | `a**(x + y) = a**x * a**y (a > 0; for complex x, y with principal a**z = e**(z*ln a))` |
| 922 | `24e47373` | `Row` | `Power of a power` | `(a**x)**y = a**(x*y) for a > 0 real x, y; for negative or complex a only up to a factor e**(2*pi*i*k*y)` |
| 923 | `2a4d84c1` | `Row` | `Power of a product` | `(a*b)**x = a**x * b**x for a, b > 0` |
| 924 | `f90eb533` | `Row` | `Quotient and reciprocal powers` | `a**x / a**y = a**(x - y); a**(-x) = 1/a**x; a**(1/n) = n-th root (principal, a >= 0)` |
| 925 | `192c78ab` | `Row` | `Logarithm of a product` | `ln(x*y) = ln(x) + ln(y) for x, y > 0 (for negative x, y: ln(abs(x*y)) = ln(abs x) + ln(abs y))` |
| 926 | `00ccbad9` | `Row` | `Logarithm of a quotient` | `ln(x/y) = ln(x) - ln(y) for x, y > 0` |
| 927 | `7a44815d` | `Row` | `Logarithm of a power` | `ln(x**p) = p*ln(x) for x > 0, real p; ln(x**(2m)) = 2m*ln(abs x) for x != 0` |
| 928 | `69d2e7d5` | `Row` | `Change of base` | `log_b(x) = ln(x)/ln(b) = log_c(x)/log_c(b) (b, c > 0, b, c != 1)` |
| 929 | `0a3136aa` | `Row` | `Reciprocal base identity` | `log_b(a)*log_a(b) = 1; log_(b**k)(x**m) = (m/k)*log_b(x)` |
| 930 | `bbfe2b3b` | `Row` | `Exponent-logarithm cancellation` | `b**(log_b(x)) = x for x > 0; log_b(b**x) = x for all real x` |
| 931 | `74c53d8c` | `Row` | `Swap identity` | `a**(log_b(c)) = c**(log_b(a)) for a, b, c > 0, b != 1` |
| 932 | `8f3b6089` | `Row` | `Exponential growth rewrite` | `a**x = e**(x*ln(a)); 2**x = e**(x*ln 2) = e**(0.693147 x)` |
| 933 | `cdc1a6ff` | `Row` | `Log of a sum (factor out the largest term)` | `ln(a + b) = ln(a) + ln(1 + b/a) for a, b > 0; ln(1 + u) = u - u**2/2 + u**3/3 - ... for abs(u) < 1 (also u = 1)` |
| 934 | `bfe47fa4` | `Row` | `Stable log-sum-exp` | `ln(sum_i e**(x_i)) = m + ln(sum_i e**(x_i - m)) with m = max_i x_i` |
| 935 | `8682e9bb` | `Row` | `Softplus identity` | `ln(1 + e**x) = max(x, 0) + ln(1 + e**(-abs(x)))` |
| 936 | `cdbe2901` | `Row` | `Logistic function identities` | `sigma(x) = 1/(1 + e**(-x)) = (1 + tanh(x/2))/2; sigma(-x) = 1 - sigma(x); sigma'(x) = sigma(x)*(1 - sigma(x))` |
| 937 | `c983adf3` | `Row` | `Softmax shift invariance` | `softmax(x)_j = e**(x_j)/sum_i e**(x_i) = e**(x_j - c)/sum_i e**(x_i - c) for any constant c` |
| 938 | `dc3e1d6d` | `Row` | `Exponential of a sum of logs` | `prod_i x_i = exp(sum_i ln(x_i)) for x_i > 0; geometric mean = exp(mean(ln x_i))` |
| 939 | `17da0005` | `Row` | `Compound growth identity` | `lim_(n->inf) (1 + x/n)**n = e**x; (1 + x/n)**n <= e**x for x > -n` |
| 940 | `6443248a` | `Row` | `Expansion of e**x` | `sum_(k=0..inf) x**k/k! for all complex x; e**(x + y) = sum_(n) (x + y)**n/n! = (sum x**j/j!)*(sum y**k/k!)` |
| 941 | `4873e2ef` | `Row` | `Expansion of e**(x*t) in t (generating function)` | `sum_(k=0..inf) x**k*t**k/k!; Taylor shift f(x + h) = e**(h*D) f(x) = sum_k h**k*f**(k)(x)/k!` |
| 942 | `39e18ee6` | `Row` | `Exponential of a quadratic` | `e**(a*x**2 + b*x + c) = e**(a*(x + b/(2a))**2 + c - b**2/(4a)) (completing the square)` |
| 943 | `30978a48` | `Row` | `Imaginary exponent and unit circle` | `e**(i*theta) = cos(theta) + i*sin(theta); abs(e**(i*theta)) = 1; e**(i*pi) = -1; e**(i*pi/2) = i` |
| 944 | `bdbe1845` | `Row` | `Imaginary power i**i` | `e**(-pi/2) = 0.2078795763... (principal value)` |
| 945 | `73d76366` | `Row` | `Complex logarithm` | `Log(z) = ln(abs(z)) + i*Arg(z) with Arg in (-pi, pi]; Log(z_1*z_2) = Log(z_1) + Log(z_2) + 2*pi*i*k with k in {-1, 0, 1}` |
| 946 | `1fd054e8` | `Row` | `Complex power` | `z**w = e**(w*Log(z)) (principal branch); (z**a)**b = z**(a*b) * e**(2*pi*i*b*k) for an integer k` |


#### P06.C04 Complex Number Expansion Table  (leaves 947..976, 30 leaves)

| ord | key | kind | expression | expanded identity |
|---:|:---|:---|:---|:---|
| | | | **Arithmetic of a + b*i** | |
| 947 | `cedf327e` | `Row` | `Product (a + b*i)*(c + d*i)` | `(a*c - b*d) + (a*d + b*c)*i` |
| 948 | `2fa15eb7` | `Row` | `Quotient (a + b*i)/(c + d*i)` | `((a*c + b*d) + (b*c - a*d)*i)/(c**2 + d**2)` |
| 949 | `4713ebf1` | `Row` | `Reciprocal 1/(a + b*i)` | `(a - b*i)/(a**2 + b**2)` |
| 950 | `7ff6b71e` | `Row` | `Modulus and conjugate z*conj(z)` | `abs(z)**2 = a**2 + b**2; conj(z + w) = conj(z) + conj(w); conj(z*w) = conj(z)*conj(w); conj(conj(z)) = z` |
| 951 | `7298227c` | `Row` | `Re and Im via conjugation` | `Re(z) = (z + conj(z))/2; Im(z) = (z - conj(z))/(2*i); abs(z)**2 = Re(z)**2 + Im(z)**2` |
| 952 | `6e0dbdfa` | `Row` | `Square (a + b*i)**2` | `(a**2 - b**2) + 2*a*b*i` |
| 953 | `436e1f17` | `Row` | `Cube (a + b*i)**3` | `(a**3 - 3*a*b**2) + (3*a**2*b - b**3)*i` |
| 954 | `4ffa4e6c` | `Row` | `Fourth power (a + b*i)**4` | `(a**4 - 6*a**2*b**2 + b**4) + (4*a**3*b - 4*a*b**3)*i` |
| 955 | `5cb33e11` | `Row` | `Real part of z**n` | `sum_(k=0..floor(n/2)) (-1)**k*C(n, 2k)*a**(n-2k)*b**(2k); Im(z**n) = sum_(k) (-1)**k*C(n, 2k+1)*a**(n-2k-1)*b**(2k+1)` |
| 956 | `7e1b48f2` | `Row` | `Square root of a + b*i` | `sqrt((abs(z) + a)/2) + i*sgn(b)*sqrt((abs(z) - a)/2) with abs(z) = sqrt(a**2 + b**2), sgn(0) = 1` |
| 957 | `01f3a2fe` | `Row` | `Modulus of sum` | `abs(z + w)**2 = abs(z)**2 + abs(w)**2 + 2*Re(z*conj(w))` |
| 958 | `d81e3ba0` | `Row` | `Parallelogram law` | `abs(z + w)**2 + abs(z - w)**2 = 2*abs(z)**2 + 2*abs(w)**2` |
| 959 | `09a131c1` | `Row` | `Product of moduli` | `abs(z*w) = abs(z)*abs(w); Arg(z*w) = Arg(z) + Arg(w) (mod 2*pi); abs(z/w) = abs(z)/abs(w)` |
| 960 | `21ecb6df` | `Row` | `Two-square identity as modulus abs((a + b*i)*(c + d*i))**2` | `(a**2 + b**2)*(c**2 + d**2) = (a*c - b*d)**2 + (a*d + b*c)**2` |
| 961 | `d2224072` | `Row` | `Triangle inequality` | `abs(abs(z) - abs(w)) <= abs(z + w) <= abs(z) + abs(w); equality on the right iff z, w are non-negative multiples of a common direction` |
| 962 | `0a201b60` | `Row` | `Cauchy-Schwarz over C` | `abs(sum a_k*conj(b_k))**2 <= (sum abs(a_k)**2)*(sum abs(b_k)**2), equality iff the vectors are linearly dependent` |
| | | | **Polar form and roots of unity** | |
| 963 | `a318acfd` | `Row` | `Polar form z = r*e**(i*theta)` | `r = abs(z), theta = Arg(z); z**n = r**n*e**(i*n*theta); z*w = r_1*r_2*e**(i*(theta_1 + theta_2))` |
| 964 | `95cf6453` | `Row` | `Sum of two unit phasors e**(i*u) + e**(i*v)` | `2*cos((u - v)/2)*e**(i*(u + v)/2)` |
| 965 | `7b64141b` | `Row` | `Difference of unit phasors e**(i*u) - e**(i*v)` | `2*i*sin((u - v)/2)*e**(i*(u + v)/2)` |
| 966 | `918dc7d8` | `Row` | `1 + e**(i*theta)` | `2*cos(theta/2)*e**(i*theta/2)` |
| 967 | `8973b672` | `Row` | `1 - e**(i*theta)` | `-2*i*sin(theta/2)*e**(i*theta/2)` |
| 968 | `e630ae2d` | `Row` | `Geometric sum of phasors sum_(k=0..n-1) e**(i*k*theta)` | `e**(i*(n-1)*theta/2) * sin(n*theta/2)/sin(theta/2)` |
| 969 | `da486ff5` | `Row` | `Geometric sum sum_(k=0..n-1) z**k` | `(1 - z**n)/(1 - z) for z != 1, n for z = 1` |
| 970 | `85c5883e` | `Row` | `Roots of unity sum sum_(k=0..n-1) zeta**(j*k)` | `n if n divides j, 0 otherwise (zeta = e**(2*pi*i/n)); orthogonality of characters` |
| 971 | `4b69644b` | `Row` | `Cube roots of unity w = e**(2*pi*i/3)` | `w**3 = 1; 1 + w + w**2 = 0; w**2 = conj(w); 1 + w = -w**2; (1 - w)*(1 - w**2) = 3` |
| 972 | `1027cced` | `Row` | `Eisenstein product (a + b*w)*(a + b*w**2)` | `a**2 - a*b + b**2` |
| 973 | `25b38f2b` | `Row` | `Fourth roots and eighth roots` | `i**2 = -1; i**3 = -i; i**4 = 1; (1 + i)**2 = 2*i; (1 + i)**n = 2**(n/2)*e**(i*n*pi/4); sqrt(i) = (1 + i)/sqrt(2)` |
| 974 | `3b8ca13b` | `Row` | `Product of nontrivial roots of unity prod_(k=1..n-1) (x - zeta**k)` | `1 + x + ... + x**(n-1); at x = 1 gives prod (1 - zeta**k) = n` |
| 975 | `57c233ee` | `Row` | `Powers of i i**n` | `1, i, -1, -i for n = 0, 1, 2, 3 (mod 4); Re(i**n) and Im(i**n) are cos(n*pi/2), sin(n*pi/2)` |
| 976 | `fe5baab2` | `Row` | `Ptolemy identity for complex numbers` | `(z_1 - z_3)*(z_2 - z_4) = (z_1 - z_2)*(z_3 - z_4) + (z_1 - z_4)*(z_2 - z_3) for all complex z_k (taking moduli gives Ptolemy's inequality)` |


#### P06.C05 Infinite Product, Gamma Function & q-Series Factorization Table  (leaves 977..1034, 58 leaves)

| ord | key | kind | expression | product, factorization or identity |
|---:|:---|:---|:---|:---|
| | | | **Product expansions of trigonometric and hyperbolic functions** | |
| 977 | `1eb61d53` | `Row` | `sin(pi*z)` | `pi*z*prod_(n=1..inf) (1 - z**2/n**2) for all complex z` |
| 978 | `9650206a` | `Row` | `cos(pi*z)` | `prod_(n=1..inf) (1 - 4*z**2/(2n - 1)**2) for all complex z` |
| 979 | `e250d8c2` | `Row` | `sin(z)` | `z*prod_(n=1..inf) (1 - z**2/(n**2*pi**2)) for all complex z` |
| 980 | `5247b521` | `Row` | `cos(z)` | `prod_(n=1..inf) (1 - 4*z**2/((2n - 1)**2*pi**2)) for all complex z` |
| 981 | `980e0b5d` | `Row` | `sinh(pi*z)` | `pi*z*prod_(n=1..inf) (1 + z**2/n**2) for all complex z` |
| 982 | `c28f67ea` | `Row` | `cosh(pi*z)` | `prod_(n=1..inf) (1 + 4*z**2/(2n - 1)**2) for all complex z` |
| 983 | `0b352959` | `Row` | `sinh(z) and cosh(z)` | `z*prod_(n=1..inf) (1 + z**2/(n**2*pi**2)); prod_(n=1..inf) (1 + 4*z**2/((2n - 1)**2*pi**2))` |
| 984 | `9419b1d2` | `Row` | `sin(x)/x via nested cosines` | `prod_(k=1..inf) cos(x/2**k) for x != 0` |
| 985 | `f4c869cc` | `Row` | `Wallis product` | `pi/2 = prod_(n=1..inf) (4*n**2)/(4*n**2 - 1) = (2/1)*(2/3)*(4/3)*(4/5)*(6/5)*(6/7)*...` |
| 986 | `5c82af92` | `Row` | `Euler sine-product consequence` | `sum_(n=1..inf) 1/n**2 = pi**2/6 (compare the z**3 coefficients of the sine product); sum 1/n**4 = pi**4/90` |
| 987 | `97a1250d` | `Row` | `Cosine-product consequence` | `sum_(n=1..inf) 1/(2n - 1)**2 = pi**2/8` |
| 988 | `8500b8d4` | `Row` | `Euler product of 1/Gamma (Weierstrass)` | `1/Gamma(z) = z*e**(gamma*z)*prod_(n=1..inf) (1 + z/n)*e**(-z/n) for all complex z (gamma = Euler-Mascheroni constant 0.5772156649...)` |
| 989 | `074ff40b` | `Row` | `Gauss/Euler product for Gamma` | `Gamma(z) = lim_(n->inf) n!*n**z/(z*(z + 1)*...*(z + n)) for z not a nonpositive integer` |
| 990 | `e2ce5bcb` | `Row` | `Gamma functional equation Gamma(z + 1)` | `z*Gamma(z); Gamma(n + 1) = n! (n a nonnegative integer)` |
| 991 | `109756a5` | `Row` | `Euler reflection Gamma(z)*Gamma(1 - z)` | `pi/sin(pi*z) for z not an integer` |
| 992 | `c79fac58` | `Row` | `Legendre duplication Gamma(z)*Gamma(z + 1/2)` | `2**(1 - 2z)*sqrt(pi)*Gamma(2z)` |
| 993 | `6ac901e8` | `Row` | `Gauss multiplication (n = 3) Gamma(z)*Gamma(z + 1/3)*Gamma(z + 2/3)` | `(2*pi)*3**(1/2 - 3z)*Gamma(3z)` |
| 994 | `c641a823` | `Row` | `Gauss multiplication (general) prod_(k=0..n-1) Gamma(z + k/n)` | `(2*pi)**((n-1)/2)*n**(1/2 - n*z)*Gamma(n*z)` |
| 995 | `7df21553` | `Row` | `Beta function B(x, y)` | `Gamma(x)*Gamma(y)/Gamma(x + y) = integral(0..1) t**(x-1)*(1 - t)**(y-1) dt (Re x, Re y > 0)` |
| 996 | `8a4c6a06` | `Row` | `Half-integer Gamma values` | `Gamma(1/2) = sqrt(pi); Gamma(n + 1/2) = (2n)!*sqrt(pi)/(4**n*n!)` |
| 997 | `3b0d8a7d` | `Row` | `Pochhammer symbol` | `(x)_n = x*(x + 1)*...*(x + n - 1) = Gamma(x + n)/Gamma(x); (x)_n = (-1)**n * (-x - n + 1)_n` |
| 998 | `4fbf1ced` | `Row` | `Binomial via Gamma` | `C(a, b) = Gamma(a + 1)/(Gamma(b + 1)*Gamma(a - b + 1))` |
| 999 | `9785a423` | `Row` | `Viete's product for pi` | `2/pi = (sqrt(2)/2)*(sqrt(2 + sqrt(2))/2)*(sqrt(2 + sqrt(2 + sqrt(2)))/2)*... (nested radicals, each factor cos(pi/2**(k+1)))` |
| | | | **Euler products and Dirichlet series identities** | |
| 1000 | `820dfcfe` | `Row` | `Euler product of zeta` | `zeta(s) = prod_p 1/(1 - p**(-s)) for Re(s) > 1` |
| 1001 | `f4f4eecf` | `Row` | `Reciprocal zeta` | `1/zeta(s) = prod_p (1 - p**(-s)) = sum_(n>=1) mu(n)*n**(-s) for Re(s) > 1` |
| 1002 | `1c9bf352` | `Row` | `Squarefree numbers` | `prod_p (1 + p**(-s)) = zeta(s)/zeta(2s) = sum_(n>=1) mu(n)**2*n**(-s) for Re(s) > 1` |
| 1003 | `af0d4ddc` | `Row` | `Euler totient Dirichlet series` | `sum_(n>=1) phi(n)*n**(-s) = zeta(s - 1)/zeta(s) for Re(s) > 2` |
| 1004 | `7e4dbc57` | `Row` | `Divisor sum Dirichlet series` | `sum d(n)*n**(-s) = zeta(s)**2; sum sigma(n)*n**(-s) = zeta(s)*zeta(s - 1) for Re(s) > 2` |
| 1005 | `3abbdfdd` | `Row` | `Liouville Dirichlet series` | `sum_(n>=1) lambda(n)*n**(-s) = zeta(2s)/zeta(s) for Re(s) > 1` |
| 1006 | `e69bea2a` | `Row` | `Dirichlet L-function Euler product` | `L(s, chi) = prod_p (1 - chi(p)*p**(-s))**(-1) for Re(s) > 1, chi a Dirichlet character` |
| 1007 | `e646079f` | `Row` | `Mertens' third theorem` | `prod_(p <= x) (1 - 1/p) ~ e**(-gamma)/ln(x) as x -> inf` |
| 1008 | `53ae6e3b` | `Row` | `Prime product constant` | `prod_p (1 - p**(-2)) = 6/pi**2; prod_p (1 + p**(-2)) = 15/pi**2` |
| 1009 | `b630f241` | `Row` | `Euler product for the Riemann xi factorization` | `xi(s) = (1/2)*s*(s - 1)*pi**(-s/2)*Gamma(s/2)*zeta(s) = xi(0)*prod_rho (1 - s/rho) over nontrivial zeros rho (Hadamard)` |
| | | | **q-Pochhammer symbols, Gaussian binomial coefficients and q-series products** | |
| 1010 | `c395667b` | `Row` | `q-Pochhammer symbol` | `(a; q)_n = prod_(k=0..n-1) (1 - a*q**k); (a; q)_inf = prod_(k=0..inf) (1 - a*q**k) for abs(q) < 1` |
| 1011 | `b58c779c` | `Row` | `q-number and q-factorial` | `[n]_q = (1 - q**n)/(1 - q) = 1 + q + ... + q**(n-1); [n]_q! = [1]_q*[2]_q*...*[n]_q` |
| 1012 | `b5c21814` | `Row` | `Gaussian binomial coefficient` | `[n, k]_q = (q; q)_n/((q; q)_k*(q; q)_(n-k)) = prod_(i=1..k) (1 - q**(n-k+i))/(1 - q**i); polynomial in q of degree k*(n - k) with nonnegative integer coefficients` |
| 1013 | `bcafef01` | `Row` | `Gaussian binomial symmetry and limit` | `[n, k]_q = [n, n-k]_q; lim_(q->1) [n, k]_q = C(n, k)` |
| 1014 | `c68e3016` | `Row` | `q-Pascal recurrence (first)` | `[n, k]_q = [n-1, k-1]_q + q**k*[n-1, k]_q` |
| 1015 | `dbfd002a` | `Row` | `q-Pascal recurrence (second)` | `[n, k]_q = q**(n-k)*[n-1, k-1]_q + [n-1, k]_q` |
| 1016 | `20d6f64d` | `Row` | `q-binomial theorem (Rothe / Gauss)` | `(z; q)_n = sum_(k=0..n) (-1)**k*q**(k*(k-1)/2)*[n, k]_q*z**k` |
| 1017 | `5177621f` | `Row` | `Noncommutative q-binomial theorem` | `if y*x = q*x*y then (x + y)**n = sum_(k=0..n) [n, k]_q * x**k * y**(n-k)` |
| 1018 | `634d9846` | `Row` | `q-Vandermonde identity` | `[m + n, k]_q = sum_(j=0..k) [m, k-j]_q*[n, j]_q*q**(j*(m - k + j))` |
| 1019 | `bb3a3ffb` | `Row` | `Counting subspaces over F_q` | `the number of k-dimensional subspaces of F_q**n is [n, k]_q; the number of invertible n x n matrices over F_q is q**(n*(n-1)/2)*prod_(i=1..n) (q**i - 1)` |
| 1020 | `0fd03f5b` | `Row` | `Euler's first q-exponential` | `sum_(n>=0) z**n/(q; q)_n = 1/(z; q)_inf for abs(z) < 1, abs(q) < 1` |
| 1021 | `8c657731` | `Row` | `Euler's second q-exponential` | `sum_(n>=0) q**(n*(n-1)/2)*z**n/(q; q)_n = (-z; q)_inf for abs(q) < 1` |
| 1022 | `70d9e1f8` | `Row` | `Euler's pentagonal number theorem` | `(q; q)_inf = sum_(k in Z) (-1)**k*q**(k*(3k - 1)/2) = 1 - q - q**2 + q**5 + q**7 - q**12 - q**15 + ...` |
| 1023 | `256de785` | `Row` | `Partition generating function` | `sum_(n>=0) p(n)*q**n = 1/(q; q)_inf = prod_(n>=1) 1/(1 - q**n); p(0..10) = 1, 1, 2, 3, 5, 7, 11, 15, 22, 30, 42` |
| 1024 | `2d9574b1` | `Row` | `Euler's partition identity (distinct = odd parts)` | `prod_(n>=1) (1 + q**n) = prod_(n>=1) 1/(1 - q**(2n - 1)) for abs(q) < 1` |
| 1025 | `63325782` | `Row` | `Jacobi triple product` | `prod_(m>=1) (1 - q**(2m))*(1 + z*q**(2m - 1))*(1 + z**(-1)*q**(2m - 1)) = sum_(n in Z) z**n*q**(n**2)` |
| 1026 | `b8d24c25` | `Row` | `Jacobi theta function theta_3` | `sum_(n in Z) q**(n**2) = prod_(m>=1) (1 - q**(2m))*(1 + q**(2m - 1))**2 (abs(q) < 1)` |
| 1027 | `65d6ce31` | `Row` | `Gauss triangular-number identity` | `sum_(n>=0) q**(n*(n+1)/2) = prod_(m>=1) (1 - q**(2m))/(1 - q**(2m - 1)) for abs(q) < 1` |
| 1028 | `6f9fa8c0` | `Row` | `Rogers-Ramanujan (first)` | `sum_(n>=0) q**(n**2)/(q; q)_n = prod_(n>=0) 1/((1 - q**(5n + 1))*(1 - q**(5n + 4))) for abs(q) < 1` |
| 1029 | `8ad9f7c4` | `Row` | `Rogers-Ramanujan (second)` | `sum_(n>=0) q**(n**2 + n)/(q; q)_n = prod_(n>=0) 1/((1 - q**(5n + 2))*(1 - q**(5n + 3))) for abs(q) < 1` |
| 1030 | `6b700d1d` | `Row` | `Dedekind eta function` | `eta(tau) = q**(1/24)*prod_(n>=1) (1 - q**n), q = e**(2*pi*i*tau), Im(tau) > 0; eta(-1/tau) = sqrt(-i*tau)*eta(tau)` |
| 1031 | `1a91d491` | `Row` | `Ramanujan discriminant function` | `Delta(tau) = eta(tau)**24 = q*prod_(n>=1) (1 - q**n)**24 = sum_(n>=1) tau(n)*q**n, tau(1) = 1, tau(2) = -24, tau(3) = 252` |
| 1032 | `067743d3` | `Row` | `Weierstrass elliptic sigma product` | `sigma(z) = z*prod over nonzero lattice points w of (1 - z/w)*exp(z/w + z**2/(2*w**2)) (genus 2)` |
| 1033 | `b4bfc8e2` | `Row` | `Weierstrass canonical product E_p` | `E_0(u) = 1 - u; E_1(u) = (1 - u)*e**u; E_p(u) = (1 - u)*exp(u + u**2/2 + ... + u**p/p)` |
| 1034 | `a4e9440f` | `Row` | `Hadamard products of order 1` | `1/Gamma has order 1 and genus 1; sin(pi*z) has order 1 genus 1 (pairs of zeros +-n make the exponential factors cancel)` |


### Part P07 — RADICALS, OPERATOR & MATRIX EXPANSIONS, NONCOMMUTATIVE ALGEBRA, EXPANSION ALGORITHMS, IDEALS & GROEBNER BASES, GENERATING FUNCTIONS, INTEGER FACTORING & CANONICAL FORMS  (leaves 1035..1486)


#### P07.C01 Core Rules  (leaves 1035..1057, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1035 | `5bfac224` | `Rule` | `Landau Denesting Criterion` | `for rational a, b with b > 0 not a perfect square, sqrt(a + sqrt(b)) denests into sqrt(x) + sqrt(y) with rational x, y iff a**2 - b is a rational square; then x, y = (a +- sqrt(a**2 - b))/2` |
| 1036 | `c935e147` | `Rule` | `Borodin-Fagin-Hopcroft-Tompa Denesting` | `whether a nested radical sqrt(a + b*sqrt(c)) over Q (and more generally of depth 2) denests is decidable in polynomial time; Zippel and Landau give algorithms for arbitrary radical expressions` |
| 1037 | `5cb4a89b` | `Rule` | `Rationalization Principle` | `a nonzero element alpha of a number field K = Q(theta) has 1/alpha = (product of the other conjugates of alpha)/N(alpha), where N(alpha) in Q; multiply numerator and denominator by the conjugates` |
| 1038 | `9d0dddb6` | `Rule` | `Norm of a Cubic-Radical Element` | `for theta**3 = m, N(a + b*theta + c*theta**2) = a**3 + m*b**3 + m**2*c**3 - 3*m*a*b*c = prod over cube roots of unity of the Galois conjugates` |
| 1039 | `9bd16a6c` | `Rule` | `Commutator Calculus` | `[A, B] = A*B - B*A is bilinear and antisymmetric with the Jacobi identity [A, [B, C]] + [B, [C, A]] + [C, [A, B]] = 0 and the Leibniz rules [A, B*C] = [A, B]*C + B*[A, C]` |
| 1040 | `6666e4f6` | `Rule` | `Baker-Campbell-Hausdorff Formula` | `e**X * e**Y = e**Z with Z = X + Y + [X, Y]/2 + ([X, [X, Y]] + [Y, [Y, X]])/12 - [Y, [X, [X, Y]]]/24 + ... (convergent for small enough X, Y; exact for nilpotent Lie algebras)` |
| 1041 | `f08e2758` | `Rule` | `Zassenhaus Formula` | `e**(t*(X + Y)) = e**(t*X) * e**(t*Y) * e**(-t**2*[X, Y]/2) * e**(t**3*(2*[Y, [X, Y]] + [X, [X, Y]])/6) * ... (an infinite product of exponentials of Lie polynomials, dual to BCH)` |
| 1042 | `eae0cb1c` | `Rule` | `Trotter-Kato Product Formula` | `e**(A + B) = lim_(n->inf) (e**(A/n) * e**(B/n))**n for matrices (and for suitable unbounded operators); Strang splitting e**(h*A/2) * e**(h*B) * e**(h*A/2) has local error O(h**3)` |
| 1043 | `780e6242` | `Rule` | `Hadamard's Lemma (Adjoint Expansion)` | `e**X * Y * e**(-X) = e**(ad_X)(Y) = Y + [X, Y] + [X, [X, Y]]/2! + [X, [X, [X, Y]]]/3! + ...` |
| 1044 | `e44aed7d` | `Rule` | `Binomial Theorem for q-Commuting Elements` | `if y*x = q*x*y then (x + y)**n = sum_(k=0..n) [n, k]_q * x**k * y**(n-k)` |
| 1045 | `5a757ed3` | `Rule` | `Poincare-Birkhoff-Witt Theorem` | `the universal enveloping algebra U(g) of a Lie algebra with ordered basis has the ordered monomials as a basis; the free associative algebra on k letters contains the free Lie algebra with Witt dimension (1/n)*sum_(d \| n) mu(d)*k**(n/d) in degree n` |
| 1046 | `8e47e5af` | `Rule` | `Hilbert's Basis Theorem & Buchberger Algorithm` | `every ideal of K[x_1..x_n] has a finite Groebner basis; Buchberger's algorithm computes it from S-polynomials S(f, g) = (lcm(LM f, LM g)/LT f)*f - (lcm(LM f, LM g)/LT g)*g` |
| 1047 | `019831e7` | `Rule` | `Reduced Groebner Basis` | `for a fixed monomial order every ideal has a unique reduced Groebner basis (monic, each element's non-leading terms not divisible by any other leading monomial); two ideals are equal iff their reduced bases agree` |
| 1048 | `5929a626` | `Rule` | `Elimination Theorem` | `if G is a Groebner basis of I for a lexicographic order with x_1 > ... > x_n, then G intersect K[x_(k+1)..x_n] is a Groebner basis of the elimination ideal I intersect K[x_(k+1)..x_n]` |
| 1049 | `01feb316` | `Rule` | `Strong Nullstellensatz` | `over an algebraically closed field, I(V(J)) = sqrt(J) (the radical of J); so radical ideals correspond to varieties` |
| 1050 | `bbe46296` | `Rule` | `Lasker-Noether Primary Decomposition` | `every ideal in a Noetherian ring is a finite intersection of primary ideals; the associated primes are uniquely determined (minimal ones are the components of the variety)` |
| 1051 | `f9cc0bef` | `Rule` | `Lagrange Inversion Theorem` | `if w = z*phi(w) with phi(0) != 0 then [z**n] H(w(z)) = (1/n)*[u**(n-1)] H'(u)*phi(u)**n for n >= 1, and [z**n] w(z)**k = (k/n)*[u**(n-k)] phi(u)**n` |
| 1052 | `b21da32e` | `Rule` | `Schwartz-Zippel Lemma` | `a nonzero polynomial of total degree d over a field, evaluated at a point drawn uniformly from S**n, vanishes with probability at most d/abs(S); the basis of randomized polynomial identity testing` |
| 1053 | `5a42ccdd` | `Rule` | `Polynomial Multiplication Complexity Ladder` | `schoolbook O(n**2); Karatsuba O(n**(log_2 3)) = O(n**1.585); Toom-k O(n**(log_k (2k-1))); FFT over roots of unity O(n log n) operations; Schonhage-Strassen O(n log n log log n) bit operations for integers; Harvey-van der Hoeven O(n log n)` |
| 1054 | `698fa40d` | `Rule` | `Fundamental Theorem of Arithmetic` | `every integer n >= 2 factors uniquely into primes; trial division up to floor(sqrt(n)) suffices to find a prime factor of a composite n` |
| 1055 | `a3036736` | `Rule` | `Dickman-de Bruijn Smooth Number Estimate: the number Psi(x, y) of y-smooth integers up to x satisfies Psi(x, x**(1/u)) ~ x*rho(u) as x` | `inf for fixed u, where rho(u) = 1 for 0 <= u <= 1 and rho(u) = 1 - ln(u) for 1 <= u <= 2 (rho' = -rho(u-1)/u)` |
| 1056 | `06fe41b4` | `Rule` | `L-Notation` | `L_n[a, c] = exp((c + o(1))*(ln n)**a*(ln ln n)**(1-a)); quadratic sieve L_n[1/2, 1], elliptic curve method L_p[1/2, sqrt(2)] (p the smallest prime factor), number field sieve L_n[1/3, (64/9)**(1/3)] = L_n[1/3, 1.923]` |
| 1057 | `c5ce3e07` | `Rule` | `Miller-Rabin Deterministic Bases` | `testing with bases {2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37} is deterministic for n < 3.18 * 10**23 (indeed for all n < 2**64); using the first 13 primes extends this to n < 3317044064679887385961981` |


#### P07.C02 Radical Denesting & Rationalization Table  (leaves 1058..1096, 39 leaves)

| ord | key | kind | expression | equivalent or denested form |
|---:|:---|:---|:---|:---|
| | | | **Denesting of sqrt(a + b*sqrt(c)) and sqrt(a +- 2*sqrt(b))** | |
| 1058 | `166282c2` | `Row` | `sqrt(a +- sqrt(b)) with a**2 - b a square` | `sqrt((a + sqrt(a**2 - b))/2) +- sqrt((a - sqrt(a**2 - b))/2) (a > 0, b >= 0, a**2 >= b)` |
| 1059 | `45137eaa` | `Row` | `sqrt(a +- 2*sqrt(b))` | `sqrt(x) +- sqrt(y) where x + y = a and x*y = b, i.e. x, y = (a +- sqrt(a**2 - 4*b))/2 (a**2 >= 4*b)` |
| 1060 | `3d6c6811` | `Row` | `sqrt(3 + 2*sqrt(2))` | `1 + sqrt(2)` |
| 1061 | `43735a57` | `Row` | `sqrt(3 - 2*sqrt(2))` | `sqrt(2) - 1` |
| 1062 | `82feee0f` | `Row` | `sqrt(5 + 2*sqrt(6))` | `sqrt(2) + sqrt(3)` |
| 1063 | `b72d7cb4` | `Row` | `sqrt(7 + 4*sqrt(3))` | `2 + sqrt(3)` |
| 1064 | `5d154992` | `Row` | `sqrt(8 + 2*sqrt(15))` | `sqrt(3) + sqrt(5)` |
| 1065 | `e1ee58b3` | `Row` | `sqrt(2 + sqrt(3))` | `(sqrt(6) + sqrt(2))/2 = (1 + sqrt(3))/sqrt(2)` |
| 1066 | `8c8772bd` | `Row` | `sqrt(2 - sqrt(3))` | `(sqrt(6) - sqrt(2))/2` |
| 1067 | `f51d2b42` | `Row` | `sqrt(6 + 4*sqrt(2))` | `2 + sqrt(2)` |
| 1068 | `26bebcfc` | `Row` | `sqrt(9 + 4*sqrt(5))` | `2 + sqrt(5)` |
| 1069 | `bc286ed6` | `Row` | `sqrt(a + b*sqrt(c)) in the field Q(sqrt(c))` | `denests iff a**2 - b**2*c is a rational square d**2; then = sqrt((a + d)/2) + sign(b)*sqrt((a - d)/2) (a > 0)` |
| 1070 | `3125c4fb` | `Row` | `Non-denestable example sqrt(2 + sqrt(2))` | `a**2 - b = 2 is not a rational square, so sqrt(2 + sqrt 2) = 2*cos(pi/8) does not denest over Q(sqrt 2)` |
| 1071 | `35469442` | `Row` | `Ramanujan denesting (cube root of a cube-root difference) cbrt(cbrt(2) - 1)` | `(1 - cbrt(2) + cbrt(4))/cbrt(9)` |
| 1072 | `e21eff2c` | `Row` | `Ramanujan denesting sqrt(cbrt(5) - cbrt(4))` | `(cbrt(2) + cbrt(20) - cbrt(25))/3` |
| 1073 | `4f9f4e26` | `Row` | `Cube root of 2 + sqrt(5)` | `cbrt(2 + sqrt(5)) = (1 + sqrt(5))/2 (the golden ratio), and cbrt(2 + sqrt(5)) + cbrt(2 - sqrt(5)) = 1 (real cube roots)` |
| 1074 | `d782204f` | `Row` | `Cardano-type denesting cbrt(7 + 5*sqrt(2))` | `1 + sqrt(2) (since (1 + sqrt 2)**3 = 7 + 5*sqrt 2)` |
| 1075 | `a8c15648` | `Row` | `Nested radical limits` | `sqrt(n + sqrt(n + sqrt(n + ...))) = (1 + sqrt(1 + 4*n))/2 for n > 0; sqrt(2 + sqrt(2 + ...)) = 2; sqrt(1 + sqrt(1 + ...)) = (1 + sqrt(5))/2` |
| 1076 | `24eb5305` | `Row` | `Ramanujan's infinite nested radical` | `sqrt(1 + 2*sqrt(1 + 3*sqrt(1 + 4*sqrt(1 + ...))) = 3, from n = sqrt(1 + (n - 1)*(n + 1)) = sqrt(1 + (n-1)*sqrt(...))` |
| 1077 | `ac826ab6` | `Row` | `Viete radical for 2 cos(pi/2**k)` | `2*cos(pi/2**(k+1)) = sqrt(2 + 2*cos(pi/2**k)); 2*cos(pi/4) = sqrt(2), 2*cos(pi/8) = sqrt(2 + sqrt(2)), 2*cos(pi/16) = sqrt(2 + sqrt(2 + sqrt(2)))` |
| 1078 | `e5ec0185` | `Row` | `Minimal polynomial of sqrt(a) + sqrt(b)` | `x**4 - 2*(a + b)*x**2 + (a - b)**2` |
| 1079 | `81fecc23` | `Row` | `Minimal polynomial of sqrt(2) + sqrt(3)` | `x**4 - 10*x**2 + 1` |
| 1080 | `3fc1835a` | `Row` | `Minimal polynomial of cbrt(2) + cbrt(3)... see resultant: Res_y(y**3 - 2, (x - y)**3 - 3)` | `x**9 - 15*x**6 - 87*x**3 - 125 (degree 9 over Q)` |
| 1081 | `eea9f599` | `Row` | `Sum of radicals minimal polynomial recipe` | `minimal polynomial of alpha + beta divides Res_y(f(y), g(x - y)); of alpha*beta divides Res_y(f(y), y**(deg g)*g(x/y)); of 1/alpha is the reversed polynomial` |
| | | | **Rationalizing denominators** | |
| 1082 | `67031446` | `Row` | `1/(a + b*sqrt(c))` | `(a - b*sqrt(c))/(a**2 - b**2*c)` |
| 1083 | `ae300b60` | `Row` | `1/(sqrt(a) + sqrt(b))` | `(sqrt(a) - sqrt(b))/(a - b) (a != b)` |
| 1084 | `aabdd3e2` | `Row` | `1/(sqrt(a) - sqrt(b))` | `(sqrt(a) + sqrt(b))/(a - b) (a != b)` |
| 1085 | `75db40fe` | `Row` | `1/(1 + sqrt(2) + sqrt(3))` | `(2 + sqrt(2) - sqrt(6))/4` |
| 1086 | `3d647c77` | `Row` | `1/(sqrt(a) + sqrt(b) + sqrt(c))` | `((sqrt(a) + sqrt(b) - sqrt(c))*(a + b - c - 2*sqrt(a*b)))/((a + b - c)**2 - 4*a*b)` |
| 1087 | `d7af4828` | `Row` | `1/(x**(1/3) + y**(1/3))` | `(x**(2/3) - x**(1/3)*y**(1/3) + y**(2/3))/(x + y)` |
| 1088 | `a67a4817` | `Row` | `1/(1 + cbrt(2) + cbrt(4))` | `cbrt(2) - 1` |
| 1089 | `aeca0cd7` | `Row` | `1/(a + b*theta + c*theta**2), theta**3 = m` | `((a**2 - m*b*c) + (m*c**2 - a*b)*theta + (b**2 - a*c)*theta**2)/(a**3 + m*b**3 + m**2*c**3 - 3*m*a*b*c)` |
| 1090 | `09b31627` | `Row` | `Norm of a + b*theta + c*theta**2, theta**3 = m` | `a**3 + m*b**3 + m**2*c**3 - 3*m*a*b*c = prod over the three conjugates` |
| 1091 | `c0ad25e5` | `Row` | `Rationalizing a difference of roots 1/(a**(1/n) - b**(1/n))` | `sum_(k=0..n-1) a**((n-1-k)/n)*b**(k/n) / (a - b) (a != b)` |
| 1092 | `1cd09058` | `Row` | `Rationalizing numerators (difference quotient of the square root)` | `(sqrt(x + h) - sqrt(x))/h = 1/(sqrt(x + h) + sqrt(x)) (h != 0)` |
| 1093 | `c9160b00` | `Row` | `Telescoping radical 1/(sqrt(k+1) + sqrt(k))` | `sqrt(k+1) - sqrt(k); sum_(k=1..n) 1/(sqrt(k+1) + sqrt(k)) = sqrt(n+1) - 1` |
| 1094 | `e33dd61b` | `Row` | `Square of a sum of radicals` | `(sqrt(a) + sqrt(b))**2 = a + b + 2*sqrt(a*b); (sqrt(a) + sqrt(b))*(sqrt(a) - sqrt(b)) = a - b` |
| 1095 | `81377407` | `Row` | `Radical identities with sign care` | `sqrt(x**2) = abs(x); sqrt(a*b) = sqrt(a)*sqrt(b) for a, b >= 0; sqrt(a/b) = sqrt(a)/sqrt(b) for a >= 0, b > 0; (a**(1/n))**n = a for a >= 0; for odd n the real n-th root of a negative number is -(abs(a))**(1/n)` |
| 1096 | `33e8e750` | `Row` | `Conjugate radical for limits` | `sqrt(x**2 + x) - x = x/(sqrt(x**2 + x) + x) -> 1/2 as x -> +inf` |


#### P07.C03 Operator, Matrix & Noncommutative Expansion Table  (leaves 1097..1138, 42 leaves)

| ord | key | kind | expression | identity |
|---:|:---|:---|:---|:---|
| | | | **Noncommutative expansions and commutators** | |
| 1097 | `ec403a1a` | `Row` | `(A + B)**2 for noncommuting A, B` | `A**2 + A*B + B*A + B**2` |
| 1098 | `cb740c69` | `Row` | `(A + B)**3 for noncommuting A, B` | `A**3 + A**2*B + A*B*A + B*A**2 + A*B**2 + B*A*B + B**2*A + B**3 (all 8 words)` |
| 1099 | `49c0e0f1` | `Row` | `(A + B)**2 with commutator` | `A**2 + 2*A*B + B**2 - [A, B] where [A, B] = A*B - B*A` |
| 1100 | `ceb36a6b` | `Row` | `(A - B)*(A + B)` | `A**2 - B**2 + [A, B]` |
| 1101 | `ac729e6f` | `Row` | `(A + B)*(A - B)` | `A**2 - B**2 - [A, B]` |
| 1102 | `31a7e4c2` | `Row` | `Words in the free algebra` | `(a + b)**n expands to the sum of all 2**n words of length n in the letters a, b; the free algebra on k letters has k**n words of length n` |
| 1103 | `a27aba2a` | `Row` | `Commutator Leibniz (right) [A, B*C]` | `[A, B]*C + B*[A, C]` |
| 1104 | `4fbd07bf` | `Row` | `Commutator Leibniz (left) [A*B, C]` | `A*[B, C] + [A, C]*B` |
| 1105 | `e4be6247` | `Row` | `Jacobi identity [A, [B, C]] + [B, [C, A]] + [C, [A, B]]` | `0` |
| 1106 | `d267d419` | `Row` | `Commutator of A with a power of B` | `[A, B**n] = sum_(k=0..n-1) B**k*[A, B]*B**(n-1-k)` |
| 1107 | `d357417f` | `Row` | `Difference of powers of noncommuting elements A**n - B**n` | `sum_(k=0..n-1) A**(n-1-k)*(A - B)*B**k` |
| 1108 | `b949013f` | `Row` | `Commutator when [A, B] commutes with both` | `[A, f(B)] = [A, B]*f'(B) (central commutator) and e**A*e**B = e**(A + B + [A, B]/2)` |
| 1109 | `0b1b41ed` | `Row` | `Heisenberg-nilpotent BCH (exact) e**X*e**Y with X = a*E_12, Y = b*E_23` | `e**(X + Y + [X, Y]/2) (since [X, Y] = a*b*E_13 is central)` |
| 1110 | `de86cc80` | `Row` | `BCH to third order (small X, Y) e**X*e**Y` | `exp(X + Y + [X, Y]/2 + ([X, [X, Y]] + [Y, [Y, X]])/12) up to O(4)-order terms` |
| 1111 | `8d44d32b` | `Row` | `Zassenhaus to third order (small X, Y) e**(X + Y)` | `e**X*e**Y*e**(-[X, Y]/2)*e**((2*[Y, [X, Y]] + [X, [X, Y]])/6) up to O(4)-order terms` |
| 1112 | `2af3e64c` | `Row` | `Hadamard adjoint series e**X*Y*e**(-X)` | `Y + [X, Y] + [X, [X, Y]]/2 + [X, [X, [X, Y]]]/6 + ...` |
| 1113 | `2920f8b5` | `Row` | `e**X for commuting X, Y` | `e**(X + Y) = e**X*e**Y iff [X, Y] = 0 is sufficient (not necessary); e**(X + Y) = e**X*e**Y*e**(-[X, Y]/2) when [X, Y] is central` |
| 1114 | `8078abb4` | `Row` | `Trotter product formula` | `e**(A + B) = lim (e**(A/n)*e**(B/n))**n, error O(1/n)` |
| 1115 | `40535a2c` | `Row` | `Strang splitting` | `e**(h*(A + B)) = e**(h*A/2)*e**(h*B)*e**(h*A/2) + O(h**3) (symmetric, second order)` |
| 1116 | `1995343c` | `Row` | `Matrix exponential of a nilpotent` | `N**k = 0 implies e**N = I + N + N**2/2! + ... + N**(k-1)/(k-1)!` |
| 1117 | `88eb74dd` | `Row` | `Matrix geometric series (I - A)**(-1)` | `I + A + A**2 + ... for spectral radius of A less than 1; (I - A)*(I + A + ... + A**(n-1)) = I - A**n` |
| 1118 | `5b3393bf` | `Row` | `Binomial theorem for commuting matrices (A + B)**n` | `sum_(k=0..n) C(n, k)*A**(n-k)*B**k (A*B = B*A); e.g. (A + c*I)**n = sum C(n, k)*c**k*A**(n-k)` |
| 1119 | `855e15ab` | `Row` | `Polynomial factoring lifts to matrices` | `if p(x) = prod (x - r_i) then p(A) = prod (A - r_i*I) (factors commute); a**2 - b**2 = (a - b)*(a + b) holds for matrices iff the elements commute` |
| | | | **Matrix identities of expansion type** | |
| 1120 | `18569ce0` | `Row` | `Cayley-Hamilton (3 x 3)` | `A**3 - tr(A)*A**2 + e_2(A)*A - det(A)*I = 0 with e_2(A) = (tr(A)**2 - tr(A**2))/2` |
| 1121 | `35a9ac98` | `Row` | `Cayley-Hamilton (2 x 2)` | `A**2 - tr(A)*A + det(A)*I = 0` |
| 1122 | `5ccc7d41` | `Row` | `Faddeev-LeVerrier recurrence` | `M_0 = 0, c_n = 1; M_k = A*M_(k-1) + c_(n-k+1)*I, c_(n-k) = -tr(A*M_k)/k; char poly = sum c_j*x**j; also c_(n-k) = (-1)**k*e_k(eigenvalues) with e_k from tr(A**j) by Newton identities` |
| 1123 | `1e15b1e3` | `Row` | `Newton identities for matrices` | `k*e_k(A) = sum_(i=1..k) (-1)**(i-1)*e_(k-i)(A)*tr(A**i), connecting char-poly coefficients and traces` |
| 1124 | `808e8ef8` | `Row` | `Sherman-Morrison formula (A + u*v^T)**(-1)` | `A**(-1) - (A**(-1)*u*v^T*A**(-1))/(1 + v^T*A**(-1)*u)` |
| 1125 | `5ab47710` | `Row` | `Woodbury identity (A + U*C*V)**(-1)` | `A**(-1) - A**(-1)*U*(C**(-1) + V*A**(-1)*U)**(-1)*V*A**(-1)` |
| 1126 | `8ea5bd02` | `Row` | `Matrix determinant lemma det(A + u*v^T)` | `det(A)*(1 + v^T*A**(-1)*u)` |
| 1127 | `8c29dcbe` | `Row` | `Sylvester determinant identity det(I + A*B)` | `det(I + B*A) (also for rectangular A, B of compatible shapes)` |
| 1128 | `42e7ca9f` | `Row` | `Push-through identity A*(I + B*A)**(-1)` | `(I + A*B)**(-1)*A` |
| 1129 | `13349551` | `Row` | `Resolvent identity (A - z*I)**(-1) - (A - w*I)**(-1)` | `(z - w)*(A - z*I)**(-1)*(A - w*I)**(-1)` |
| 1130 | `3f064b80` | `Row` | `Hua-type identity A - A*(A + B)**(-1)*A` | `B - B*(A + B)**(-1)*B = A*(A + B)**(-1)*B = B*(A + B)**(-1)*A (parallel sum)` |
| 1131 | `fd7acb07` | `Row` | `Matrix factorizations (pointers)` | `A = L*U (Gaussian elimination), A = Q*R, A = L*L^T (Cholesky), A = U*Sigma*V^T (SVD), A = Q*T*Q^H (Schur), A = P*J*P**(-1) (Jordan), A = Q*H*Q^T (Hessenberg), A = X*Lambda*X**(-1) (eigendecomposition); see the matrix and eigen catalogs` |
| 1132 | `d9cd1190` | `Row` | `Block LU / Schur complement factorization` | `[[A, B], [C, D]] = [[I, 0], [C*A**(-1), I]] * [[A, 0], [0, D - C*A**(-1)*B]] * [[I, A**(-1)*B], [0, I]]; det = det(A)*det(D - C*A**(-1)*B)` |
| 1133 | `b36cd854` | `Row` | `Kronecker product mixed-product property` | `(A (x) B)*(C (x) D) = (A*C) (x) (B*D); vec(A*X*B) = (B^T (x) A)*vec(X); det(A (x) B) = det(A)**m*det(B)**n for A n x n, B m x m` |
| 1134 | `14097618` | `Row` | `Weyl algebra [D, x] = 1` | `D*x = x*D + 1; D*x**n = x**n*D + n*x**(n-1); [D, f(x)] = f'(x); e**(a*D)*f(x) = f(x + a)` |
| 1135 | `f17de5bb` | `Row` | `Euler operator (x*D)**n` | `sum_(k=1..n) S(n, k)*x**k*D**k with S the Stirling numbers of the second kind; (x*D)**2 = x**2*D**2 + x*D; x**k*D**k = x*D*(x*D - 1)*...*(x*D - k + 1)` |
| 1136 | `421220ca` | `Row` | `Operator binomial for derivative of product` | `D**n*(f*g) = sum_(k=0..n) C(n, k)*(D**k f)*(D**(n-k) g) (Leibniz); (D - a)**n applied to e**(a*x)*p(x) = e**(a*x)*D**n p(x)` |
| 1137 | `eab7c430` | `Row` | `Shift operator and differences` | `E = e**D, Delta = E - 1; Delta**n f(x) = sum_(k=0..n) (-1)**(n-k)*C(n, k)*f(x + k); f(x + n) = sum_(k=0..n) C(n, k)*Delta**k f(x) (Newton forward formula)` |
| 1138 | `f94331ea` | `Row` | `Newton forward-difference expansion` | `f(x + t) = sum_(k>=0) C(t, k)*Delta**k f(x) (exact for polynomials f of degree < k_max); Gregory-Newton series` |


#### P07.C04 Polynomial Multiplication, Evaluation & Interpolation Algorithm Table  (leaves 1139..1181, 43 leaves)

| ord | key | kind | expression | formula or complexity |
|---:|:---|:---|:---|:---|
| | | | **Fast multiplication identities** | |
| 1139 | `b32a29fb` | `Row` | `Karatsuba split (a_0 + a_1*x)*(b_0 + b_1*x)` | `a_0*b_0 + ((a_0 + a_1)*(b_0 + b_1) - a_0*b_0 - a_1*b_1)*x + a_1*b_1*x**2 (3 multiplications instead of 4)` |
| 1140 | `c1b73ccf` | `Row` | `Karatsuba recurrence` | `T(n) = 3*T(n/2) + O(n) gives O(n**(log_2 3)) = O(n**1.585) (Karatsuba 1960)` |
| 1141 | `c9c0e4ad` | `Row` | `Toom-3 evaluation points` | `evaluate both factors at 0, 1, -1, -2, infinity (5 products of size n/3), interpolate: T(n) = 5*T(n/3) + O(n) = O(n**(log_3 5)) = O(n**1.465)` |
| 1142 | `b2b1f758` | `Row` | `Toom-k general` | `2k - 1 evaluation points, O(n**(log_k (2k - 1))) with growing constants; Toom-2 is Karatsuba` |
| 1143 | `4d0049cd` | `Row` | `Schoolbook (convolution)` | `c_k = sum_(i+j=k) a_i*b_j, O(n*m) operations for degrees n, m` |
| 1144 | `64de629a` | `Row` | `Discrete Fourier transform` | `A_k = sum_(j=0..N-1) a_j*w**(j*k) with w = e**(-2*pi*i/N); inverse a_j = (1/N)*sum_k A_k*w**(-j*k)` |
| 1145 | `cbe0b763` | `Row` | `Convolution theorem` | `DFT(a * b) = DFT(a) . DFT(b) (pointwise) for cyclic convolution of length N; zero-pad to N >= deg a + deg b + 1 for linear convolution` |
| 1146 | `2fbf2e2e` | `Row` | `Cooley-Tukey radix-2 FFT` | `A_k = E_k + w**k*O_k and A_(k + N/2) = E_k - w**k*O_k (E, O the transforms of the even- and odd-indexed halves), T(N) = 2*T(N/2) + O(N) = O(N log N)` |
| 1147 | `209ca814` | `Row` | `Bluestein chirp identity` | `j*k = (j**2 + k**2 - (k - j)**2)/2, turning a DFT of arbitrary length into a convolution (O(N log N) for any N)` |
| 1148 | `e9b3f5db` | `Row` | `Number-theoretic transform (NTT)` | `the DFT over Z/pZ with an N-th root of unity w (N divides p - 1); exact integer convolution mod p, with CRT over several primes for large coefficients` |
| 1149 | `61ff6095` | `Row` | `Schonhage-Strassen` | `multiplies n-bit integers in O(n log n log log n) via NTT over Z/(2**m + 1) with 2 as a root of unity of order 2m` |
| 1150 | `b5606cc2` | `Row` | `Harvey-van der Hoeven` | `multiplies n-bit integers in O(n log n) bit operations (2019)` |
| 1151 | `ed9b4d50` | `Row` | `Kronecker substitution` | `pack f(x, y) into one variable via y = x**D (D > 2*deg_x), multiply as univariate polynomials, unpack; integers: evaluate at x = 2**k with k larger than the coefficient size, multiply integers, read coefficients back` |
| 1152 | `99f84b8b` | `Row` | `NTT-friendly prime 998244353` | `119*2**23 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**23` |
| 1153 | `b293853b` | `Row` | `NTT-friendly prime 469762049` | `7*2**26 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**26` |
| 1154 | `699d33f8` | `Row` | `NTT-friendly prime 167772161` | `5*2**25 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**25` |
| 1155 | `b44aa302` | `Row` | `NTT-friendly prime 754974721` | `45*2**24 + 1, primitive root 11; supports transforms of every power-of-two length up to 2**24` |
| 1156 | `fd1f9401` | `Row` | `NTT-friendly prime 1004535809` | `479*2**21 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**21` |
| 1157 | `b8300a1a` | `Row` | `NTT-friendly prime 7340033` | `7*2**20 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**20` |
| 1158 | `b9cb54e0` | `Row` | `NTT-friendly prime 65537` | `1*2**16 + 1, primitive root 3; supports transforms of every power-of-two length up to 2**16` |
| 1159 | `b115422a` | `Row` | `NTT-friendly prime 12289` | `3*2**12 + 1, primitive root 11; supports transforms of every power-of-two length up to 2**12` |
| | | | **Evaluation, division and gcd** | |
| 1160 | `fe162174` | `Row` | `Horner's rule p(x)` | `a_0 + x*(a_1 + x*(a_2 + ... + x*a_n)) via b_n = a_n, b_k = a_k + x*b_(k+1); p(x) = b_0 (n multiplications, n additions)` |
| 1161 | `11472d1f` | `Row` | `Synthetic division by x - r (Ruffini)` | `b_(n-1) = a_n, b_(k-1) = a_k + r*b_k, remainder b_(-1) = P(r); example x**3 - 6*x**2 + 11*x - 6 divided by x - 1 gives x**2 - 5*x + 6 with remainder 0` |
| 1162 | `76875b2c` | `Row` | `Horner for the derivative` | `P'(r) = c_(n-1) where c is the Horner sequence of the quotient; repeated synthetic division gives all Taylor coefficients P**(k)(r)/k! (Taylor shift in O(n**2))` |
| 1163 | `a4ae8555` | `Row` | `Estrin's scheme` | `evaluate p(x) = (a_0 + a_1*x) + x**2*((a_2 + a_3*x) + x**2*(...)) to expose parallelism: depth O(log n) at the price of extra multiplications` |
| 1164 | `cf8a1f31` | `Row` | `Clenshaw recurrence (Chebyshev series)` | `sum_(k=0..n) c_k*T_k(x): b_k = c_k + 2*x*b_(k+1) - b_(k+2), b_(n+1) = b_(n+2) = 0, result = c_0 + x*b_1 - b_2` |
| 1165 | `47af7096` | `Row` | `de Casteljau algorithm (Bernstein basis)` | `b_i^(r)(t) = (1 - t)*b_i^(r-1)(t) + t*b_(i+1)^(r-1)(t); b_0^(n)(t) = sum_(i=0..n) C(n, i)*t**i*(1 - t)**(n-i)*b_i` |
| 1166 | `c08fcdb5` | `Row` | `Bernstein basis partition of unity` | `sum_(i=0..n) C(n, i)*t**i*(1 - t)**(n-i) = 1; t**k = sum_(i>=k) (C(i, k)/C(n, k))*B_(i,n)(t) (monomial to Bernstein conversion)` |
| 1167 | `be32cd59` | `Row` | `Division with remainder` | `A = Q*B + R, deg R < deg B; via Newton inversion of the reversed divisor, time O(M(n)) where M(n) is the cost of multiplication` |
| 1168 | `72769bec` | `Row` | `Newton iteration for reciprocal power series` | `g_(k+1) = g_k*(2 - f*g_k) mod x**(2**(k+1)), g_0 = 1/f(0); quadratic convergence in the x-adic sense` |
| 1169 | `8cb1d30a` | `Row` | `Euclid's algorithm in K[x]` | `gcd(A, B) = gcd(B, A mod B), O(n**2) field operations; half-gcd gives O(M(n) log n)` |
| 1170 | `ec116b3c` | `Row` | `Subresultant PRS` | `avoids coefficient growth in Z[x] gcd/Euclid by dividing pseudo-remainders by known subresultant factors` |
| 1171 | `1632b6be` | `Row` | `Multipoint evaluation` | `evaluate a degree-n polynomial at n points in O(M(n) log n) via the subproduct tree and remainder tree` |
| 1172 | `a0fa3767` | `Row` | `Fast interpolation` | `recover a degree-n polynomial from n + 1 values in O(M(n) log n); Lagrange: p(x) = sum_j y_j*prod_(k != j) (x - x_k)/(x_j - x_k)` |
| 1173 | `8b490f37` | `Row` | `Newton divided differences` | `p(x) = f[x_0] + f[x_0, x_1]*(x - x_0) + f[x_0, x_1, x_2]*(x - x_0)*(x - x_1) + ...; f[x_i, ..., x_j] = (f[x_(i+1), ..., x_j] - f[x_i, ..., x_(j-1)])/(x_j - x_i)` |
| 1174 | `660a495c` | `Row` | `Barycentric Lagrange formula` | `p(x) = (sum_j w_j*y_j/(x - x_j))/(sum_j w_j/(x - x_j)), w_j = 1/prod_(k != j) (x_j - x_k); numerically stable and O(n) per evaluation` |
| 1175 | `c8e91ba1` | `Row` | `Interpolation error formula` | `f(x) - p_n(x) = f**(n+1)(xi)*prod_(i=0..n) (x - x_i)/(n+1)! for some xi in the hull of the nodes and x` |
| 1176 | `4c18b721` | `Row` | `Chebyshev nodes` | `x_k = cos((2*k + 1)*pi/(2*n + 2)), k = 0..n minimize max abs prod (x - x_i) on [-1, 1] (equals 2**(-n) = 1/2**n)` |
| 1177 | `7d5ceab4` | `Row` | `Taylor shift via convolution` | `P(x + c) coefficients: b_j = (1/j!)*sum_(i>=j) (i!*a_i)*c**(i-j)/(i-j)! (one convolution, O(M(n)))` |
| 1178 | `e3e254d3` | `Row` | `Polynomial composition` | `f(g(x)) in O(n**((w+1)/2)) (Brent-Kung) and O(M(n) log n) (Kinoshita-Li 2024) for power series; Horner composition O(n**2 M(n))` |
| 1179 | `914dec63` | `Row` | `Chinese remainder theorem for polynomials` | `x = a_i mod m_i (m_i pairwise coprime in K[x]) has the unique solution of degree < deg prod m_i given by x = sum a_i*M_i*(M_i**(-1) mod m_i), M_i = prod_(j != i) m_j` |
| 1180 | `46cefc00` | `Row` | `Resultant computation` | `Res(f, g) via Sylvester determinant O(n**3), via subresultants O(n**2), via half-gcd O(M(n) log n)` |
| 1181 | `984a58d5` | `Row` | `Sparse polynomial multiplication` | `output-sensitive algorithms (Johnson's heap method) take about t_f*t_g*log(min(t_f, t_g)) operations for t_f, t_g terms; Ben-Or/Tiwari interpolates t terms from 2t evaluations` |


#### P07.C05 Ideals, Groebner Bases & Primary Decomposition Table  (leaves 1182..1211, 30 leaves)

| ord | key | kind | expression | result or invariant |
|---:|:---|:---|:---|:---|
| | | | **Orders, division and S-polynomials** | |
| 1182 | `fb11122f` | `Row` | `Lexicographic order` | `x**a > x**b iff the first nonzero entry of a - b is positive; elimination order for solving systems` |
| 1183 | `faf5728e` | `Row` | `Graded lexicographic order` | `total degree first, ties broken lexicographically` |
| 1184 | `0541c41e` | `Row` | `Graded reverse lexicographic (grevlex) order` | `total degree first, ties broken by the last nonzero entry of a - b being negative; typically the fastest order for Buchberger computations` |
| 1185 | `406ab496` | `Row` | `Multivariate division algorithm` | `f = q_1*f_1 + ... + q_s*f_s + r where no term of r is divisible by any LT(f_i); r is unique when {f_i} is a Groebner basis` |
| 1186 | `fb7cdd93` | `Row` | `S-polynomial definition S(f, g)` | `(lcm(LM f, LM g)/LT(f))*f - (lcm(LM f, LM g)/LT(g))*g (cancels the leading terms)` |
| 1187 | `5e7bcd3b` | `Row` | `S-polynomial example (grlex) S(x**3 - 2*x*y, x**2*y - 2*y**2 + x)` | `y*(x**3 - 2*x*y) - x*(x**2*y - 2*y**2 + x) = -x**2` |
| 1188 | `64c8da4d` | `Row` | `Buchberger's first criterion` | `if the leading monomials of f and g are coprime then S(f, g) reduces to 0 and the pair can be skipped` |
| 1189 | `80189dc3` | `Row` | `Buchberger's second (chain) criterion` | `pair (f, g) can be discarded if some h has LM(h) dividing lcm(LM f, LM g) and the pairs (f, h), (h, g) are already processed` |
| 1190 | `914b005e` | `Row` | `Faugere's F4 and F5` | `F4 batches reductions as sparse linear algebra (Macaulay matrices); F5 avoids all useless zero reductions for regular sequences using signatures` |
| 1191 | `72bc1232` | `Row` | `Groebner basis size bound` | `degrees of reduced Groebner bases can be doubly exponential in the number of variables in the worst case: 2*(d**2/2 + d)**(2**(n-1)) for generators of degree d (Dube); ideal membership is EXPSPACE-complete (Mayr-Meyer)` |
| 1192 | `15ac5c90` | `Row` | `FGLM change of order` | `converts a Groebner basis of a zero-dimensional ideal from one monomial order to another in O(n*D**3) field operations, D = dim K[x]/I` |
| | | | **Worked ideals and eliminations** | |
| 1193 | `dc2be251` | `Row` | `Circle meets a line, lex x > y: ideal <x**2 + y**2 - 1, x - y>` | `reduced Groebner basis {x - y, y**2 - 1/2}, giving points (+-sqrt(2)/2, +-sqrt(2)/2) with equal signs` |
| 1194 | `749300ee` | `Row` | `Twisted cubic ideal` | `<x**2 - y, x**3 - z> = <x**2 - y, x*y - z, y**2 - x*z> (grevlex Groebner basis, ideal of the curve (t, t**2, t**3))` |
| 1195 | `81cb2ab3` | `Row` | `Implicitization of (t**2, t**3)` | `the elimination ideal <x - t**2, y - t**3> intersect K[x, y] = <y**2 - x**3> (cuspidal cubic)` |
| 1196 | `e2e6ab23` | `Row` | `Implicitization of the unit circle (rational parametrization)` | `x = (1 - t**2)/(1 + t**2), y = 2*t/(1 + t**2) eliminates to x**2 + y**2 = 1` |
| 1197 | `de8c27c6` | `Row` | `Ideal membership` | `f in <f_1..f_s> iff the remainder of f modulo a Groebner basis of the ideal is 0; example x**3 - x*y**2 in <x**2 - y, ...>: use the division algorithm` |
| 1198 | `462bbb4f` | `Row` | `Intersection of ideals` | `I intersect J = (t*I + (1 - t)*J) intersect K[x_1..x_n] (eliminate t); for principal ideals <f> intersect <g> = <lcm(f, g)>, with gcd(f, g)*lcm(f, g) = f*g up to units` |
| 1199 | `e967ed96` | `Row` | `Sum, product and quotient of ideals` | `I + J = <f_i, g_j>; I*J = <f_i*g_j>; I : J = {h : h*J subset I} = intersection of (I : g_j); I : f**inf (saturation) = elimination of t from I + <1 - t*f>` |
| 1200 | `f110fe73` | `Row` | `Rabinowitsch trick` | `f is in the radical of I iff 1 is in the ideal <I, 1 - t*f> of K[x, t]` |
| 1201 | `2875bb5e` | `Row` | `Radical examples` | `sqrt(<x**2>) = <x>; sqrt(<x**2*y**3>) = <x*y>; sqrt(<x**2 + y**2>) = <x**2 + y**2> over R and = <x + i*y> intersect <x - i*y> over C` |
| 1202 | `f7365fc1` | `Row` | `Primary decomposition example 1` | `<x**2, x*y> = <x> intersect <x**2, y> (embedded component at the origin)` |
| 1203 | `f4365b08` | `Row` | `Primary decomposition example 2` | `<x*y> = <x> intersect <y>; <x*y, x*z, y*z> = <x, y> intersect <x, z> intersect <y, z> (three coordinate axes pairwise)` |
| 1204 | `f5365c9b` | `Row` | `Primary decomposition example 3` | `<x**2, x*y, y**2> is <x, y>-primary (the square of the maximal ideal)` |
| 1205 | `8ab4df50` | `Row` | `Chinese remainder for ideals` | `I + J = (1) implies I intersect J = I*J and R/(I*J) = R/I x R/J` |
| 1206 | `562539fa` | `Row` | `Hilbert's Nullstellensatz (weak)` | `V(I) is empty over C iff 1 is in I iff the reduced Groebner basis is {1}` |
| 1207 | `384b2614` | `Row` | `Zero-dimensional ideal solving` | `if I is zero-dimensional and G is a lex Groebner basis, the last polynomial in x_n alone has the x_n-coordinates as roots; the number of solutions (with multiplicity) is dim K[x]/I` |
| 1208 | `0cb71dbe` | `Row` | `Shape lemma` | `for a zero-dimensional radical ideal in generic coordinates the lex Groebner basis has the shape {x_1 - g_1(x_n), ..., x_(n-1) - g_(n-1)(x_n), f(x_n)}` |
| 1209 | `1adea0ae` | `Row` | `Hilbert function and dimension` | `dim V(I) = degree of the Hilbert polynomial of K[x]/I; Krull's height theorem: a minimal prime over an ideal generated by r elements has height at most r` |
| 1210 | `fbcf1ee4` | `Row` | `Bezout's theorem (projective)` | `n hypersurfaces of degrees d_1..d_n in P**n with finitely many common points meet in exactly d_1*...*d_n points over an algebraically closed field counted with multiplicity` |
| 1211 | `8398bf59` | `Row` | `Boolean ideals` | `adding the field equations x_i**2 - x_i to an ideal over F_2 makes the quotient the ring of Boolean functions; Groebner bases over F_2 solve XOR/AND (SAT-style) systems` |


#### P07.C06 Noncommutative & Free Algebra Expansion Table  (leaves 1212..1227, 16 leaves)

| ord | key | kind | expression | identity or count |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1212 | `38198dda` | `Row` | `Free algebra words` | `K<x_1..x_k> has the words as a basis; k**n words of length n; no relations among them` |
| 1213 | `1b252ca1` | `Row` | `Shuffle product of words` | `(u a) shuffle (v b) = (u shuffle v b) a + (u a shuffle v) b recursively; a shuffle b = a*b + b*a; (a*b) shuffle c = a*b*c + a*c*b + c*a*b; the product of words of lengths m, n has C(m + n, m) terms counted with multiplicity` |
| 1214 | `0417e35d` | `Row` | `Free Lie algebra dimensions (Witt formula)` | `dim L_n(k) = (1/n)*sum_(d \| n) mu(d)*k**(n/d); for k = 2: 2, 1, 2, 3, 6, 9, 18, 30 for n = 1..8 (equals the number of Lyndon words of length n)` |
| 1215 | `d330ed62` | `Row` | `Free Lie algebra low-degree basis` | `degree 1: x, y; degree 2: [x, y]; degree 3: [x, [x, y]], [y, [x, y]]; degree 4: [x, [x, [x, y]]], [y, [x, [x, y]]], [y, [y, [x, y]]]` |
| 1216 | `2dbd56c5` | `Row` | `Poincare-Birkhoff-Witt` | `U(g) has basis of ordered monomials x_1**(a_1)*...*x_n**(a_n); gr U(g) = Sym(g); the free associative algebra is U of the free Lie algebra` |
| 1217 | `e889e2d7` | `Row` | `Magnus expansion` | `solution of Y' = A(t)*Y is Y = exp(Omega(t)) with Omega = int A + (1/2) int int [A(t_1), A(t_2)] (t_2 < t_1) + ...` |
| 1218 | `7076c41a` | `Row` | `Dyson series (time-ordered exponential)` | `T exp(int_0^t A(s) ds) = I + sum_(n>=1) int_(t >= t_1 >= ... >= t_n >= 0) A(t_1)*...*A(t_n) dt_n...dt_1` |
| 1219 | `f7fa80e6` | `Row` | `Chen's iterated integrals` | `the signature of a path is the sequence of iterated integrals int dx_(i_1)...dx_(i_n); it satisfies the shuffle relations and Chen's identity (multiplicativity under concatenation)` |
| 1220 | `4dc50c0f` | `Row` | `Quaternion algebra` | `i**2 = j**2 = k**2 = i*j*k = -1, i*j = k, j*i = -k; (a + b*i + c*j + d*k)*(a - b*i - c*j - d*k) = a**2 + b**2 + c**2 + d**2` |
| 1221 | `a4d655d5` | `Row` | `Pauli matrix algebra` | `sigma_x*sigma_y = i*sigma_z (cyclic), sigma_j**2 = I, sigma_x*sigma_y + sigma_y*sigma_x = 0; (a . sigma)*(b . sigma) = (a . b)*I + i*(a x b) . sigma` |
| 1222 | `8ea4d9c9` | `Row` | `Clifford algebra relations` | `e_i*e_j + e_j*e_i = 2*g_(ij); v**2 = g(v, v); the exterior algebra is the case g = 0, with x wedge y = -y wedge x and dimension 2**n` |
| 1223 | `519f5e5b` | `Row` | `Exterior algebra expansions` | `(a_1*e_1 + ... + a_n*e_n) wedge (b_1*e_1 + ... + b_n*e_n) = sum_(i<j) (a_i*b_j - a_j*b_i)*e_i wedge e_j; dim Lambda**k(K**n) = C(n, k)` |
| 1224 | `a2a15039` | `Row` | `Amitsur-Levitzki theorem` | `the standard polynomial s_(2n)(A_1..A_(2n)) = sum over permutations sigma of sgn(sigma)*A_(sigma(1))*...*A_(sigma(2n)) vanishes for all n x n matrices (smallest polynomial identity of M_n)` |
| 1225 | `4526097a` | `Row` | `Cayley-Dickson doubling` | `R, C, H, O arise by (a, b)*(c, d) = (a*c - conj(d)*b, d*a + b*conj(c)); multiplicative norm identity holds up to octonions (Hurwitz)` |
| 1226 | `2033b538` | `Row` | `Hall-Witt identity (group commutator)` | `[[x, y**(-1)], z]**y * [[y, z**(-1)], x]**z * [[z, x**(-1)], y]**x = 1 (with [a, b] = a**(-1)*b**(-1)*a*b and a**b = b**(-1)*a*b)` |
| 1227 | `58cf9d52` | `Row` | `Group commutator expansion` | `[a*b, c] = [a, c]**b * [b, c] and [a, b*c] = [a, c]*[a, b]**c` |


#### P07.C07 Generating Function & Series Expansion Table  (leaves 1228..1257, 30 leaves)

| ord | key | kind | expression | coefficient formula |
|---:|:---|:---|:---|:---|
| | | | **Rational functions and linear recurrences** | |
| 1228 | `a54390d7` | `Row` | `Geometric series 1/(1 - a*x)` | `sum_(n>=0) a**n*x**n for abs(a*x) < 1` |
| 1229 | `26244145` | `Row` | `Repeated pole 1/(1 - x)**m` | `sum_(n>=0) C(n + m - 1, m - 1)*x**n; x/(1 - x)**2 = sum n*x**n; x*(1 + x)/(1 - x)**3 = sum n**2*x**n` |
| 1230 | `37dc6ada` | `Row` | `Two simple poles 1/((1 - a*x)*(1 - b*x))` | `sum_(n>=0) (a**(n+1) - b**(n+1))/(a - b)*x**n for a != b` |
| 1231 | `93abd77f` | `Row` | `Fibonacci generating function` | `x/(1 - x - x**2) = sum_(n>=0) F_n*x**n; F_n = (phi**n - psi**n)/sqrt(5), phi, psi = (1 +- sqrt(5))/2` |
| 1232 | `dd7fbfee` | `Row` | `Rational function coefficient via residues` | `for deg P < deg Q with simple poles r_i of Q: [x**n] P(x)/Q(x) = -sum_i P(r_i)/(Q'(r_i)*r_i**(n+1)) (n >= 0)` |
| 1233 | `7d50e968` | `Row` | `Rational function coefficient via partial fractions` | `P/Q = sum A_(ij)/(x - r_i)**j expands termwise with 1/(x - r)**j = (-1)**j/r**j * sum_n C(n + j - 1, j - 1)*(x/r)**n (see the partial-fractions catalog)` |
| 1234 | `b07f7585` | `Row` | `Linear recurrence characteristic polynomial` | `a_n = c_1*a_(n-1) + ... + c_d*a_(n-d) has gf P(x)/(1 - c_1*x - ... - c_d*x**d) with deg P < d; closed form sum of (polynomial in n)*r**n over the roots r of x**d - c_1*x**(d-1) - ... - c_d` |
| 1235 | `7dd5c600` | `Row` | `Partitions into parts 1 and 2` | `1/((1 - x)*(1 - x**2)) = sum_(n>=0) (floor(n/2) + 1)*x**n` |
| 1236 | `5812e54b` | `Row` | `Coin-change generating function` | `prod_(c in coins) 1/(1 - x**c); number of ways to make change for n with coins 1, 5, 10, 25, 50 is the coefficient of x**n` |
| 1237 | `ed895c03` | `Row` | `Rational function Pade connection` | `the [L/M] Pade approximant P_L/Q_M has the same Taylor series through order L + M (Frobenius/Hankel determinant condition)` |
| | | | **Algebraic and exponential generating functions** | |
| 1238 | `89d423ad` | `Row` | `Catalan generating function C(x)` | `(1 - sqrt(1 - 4*x))/(2*x), satisfying C = 1 + x*C**2; coefficients C(2n, n)/(n + 1) = 1, 1, 2, 5, 14, 42, 132` |
| 1239 | `274a6136` | `Row` | `Lagrange inversion for Catalan` | `with w = C - 1 = x*(1 + w)**2: [x**n] C(x) = (1/n)*C(2n, n - 1) = C(2n, n)/(n + 1) for n >= 1` |
| 1240 | `732da25d` | `Row` | `Cayley tree function T(x)` | `x*e**T = T, T(x) = sum_(n>=1) n**(n-1)*x**n/n! for abs(x) < 1/e` |
| 1241 | `1037636e` | `Row` | `Lambert W series` | `W(x) = sum_(n>=1) (-n)**(n-1)*x**n/n! for abs(x) < 1/e, solving W*e**W = x` |
| 1242 | `4c600d32` | `Row` | `Exponential generating function of Bell numbers` | `sum_(n>=0) B_n*x**n/n! = e**(e**x - 1); B_n = 1, 1, 2, 5, 15, 52, 203, 877, 4140` |
| 1243 | `c5784601` | `Row` | `Stirling numbers of the second kind` | `(e**x - 1)**k/k! = sum_(n>=k) S(n, k)*x**n/n!` |
| 1244 | `613d573d` | `Row` | `Stirling numbers of the first kind` | `ln(1 + x)**k/k! = sum_(n>=k) s(n, k)*x**n/n! with signed s; (1 + x)**t = sum_n t_(n)*x**n/n! with falling factorial t_(n); x_(n) = sum_k s(n, k)*x**k with signed s` |
| 1245 | `401f3678` | `Row` | `Bernoulli numbers x/(e**x - 1)` | `sum_(n>=0) B_n*x**n/n! = 1 - x/2 + x**2/12 - x**4/720 + x**6/30240 - ... for abs(x) < 2*pi` |
| 1246 | `1efe7c30` | `Row` | `Euler numbers 1/cosh(x)` | `sum_(n>=0) E_(2n)*x**(2n)/(2n)! with E_0, E_2, E_4, E_6 = 1, -1, 5, -61 for abs(x) < pi/2` |
| 1247 | `ab7017bc` | `Row` | `Hermite polynomials generating function` | `e**(2*x*t - t**2) = sum_(n>=0) H_n(x)*t**n/n!` |
| 1248 | `02379d00` | `Row` | `Legendre polynomials generating function` | `1/sqrt(1 - 2*x*t + t**2) = sum_(n>=0) P_n(x)*t**n for abs(t) < 1 (abs(x) <= 1)` |
| 1249 | `5d35c3a8` | `Row` | `Chebyshev T generating function` | `(1 - x*t)/(1 - 2*x*t + t**2) = sum_(n>=0) T_n(x)*t**n` |
| 1250 | `2b572ab1` | `Row` | `Binomial generating function (1 + x)**alpha` | `sum_k C(alpha, k)*x**k; central binomial 1/sqrt(1 - 4*x) = sum C(2n, n)*x**n` |
| 1251 | `843ede0b` | `Row` | `Motzkin numbers generating function` | `M(x) = (1 - x - sqrt(1 - 2*x - 3*x**2))/(2*x**2), M = 1 + x*M + x**2*M**2; coefficients 1, 1, 2, 4, 9, 21, 51, 127` |
| 1252 | `ad35c6d2` | `Row` | `Lagrange inversion statement` | `if w = x*phi(w), then [x**n] w**k = (k/n)*[u**(n-k)] phi(u)**n and [x**n] H(w) = (1/n)*[u**(n-1)] H'(u)*phi(u)**n` |
| 1253 | `4e865e59` | `Row` | `Cauchy product` | `(sum a_n*x**n)*(sum b_n*x**n) = sum_n (sum_(k=0..n) a_k*b_(n-k))*x**n; exponential gf product has binomial convolution c_n = sum_k C(n, k)*a_k*b_(n-k)` |
| 1254 | `7747941a` | `Row` | `Euler transform` | `prod_(n>=1) (1 - x**n)**(-b_n) = sum a_n x**n with n*a_n = sum_(k=1..n) c_k*a_(n-k), c_k = sum_(d \| k) d*b_d` |
| 1255 | `114b683f` | `Row` | `Series reversion (first terms)` | `if y = x + a*x**2 + b*x**3 + ... then x = y - a*y**2 + (2*a**2 - b)*y**3 + ...` |
| 1256 | `35ba2160` | `Row` | `Series of 1/(1 + x**2) and 1/(1 + x)` | `sum_(n>=0) (-1)**n*x**(2n) for abs(x) < 1; ln(1 + x) = sum_(n>=1) (-1)**(n-1)*x**n/n for -1 < x <= 1` |
| 1257 | `5d331d72` | `Row` | `Hypergeometric series 2F1` | `2F1(a, b; c; x) = sum_(n>=0) (a)_n*(b)_n/((c)_n*n!)*x**n, abs(x) < 1; (1 - x)**(-a) = 1F0(a; ; x), ln(1 + x) = x*2F1(1, 1; 2; -x), arcsin(x) = x*2F1(1/2, 1/2; 3/2; x**2)` |


#### P07.C08 Integer Factoring & Number-Theoretic Algorithm Table  (leaves 1258..1302, 45 leaves)

| ord | key | kind | expression | result or complexity |
|---:|:---|:---|:---|:---|
| | | | **Algorithms and complexity** | |
| 1258 | `ee99b6c4` | `Row` | `Trial division` | `test primes up to floor(sqrt(n)); a composite n has a prime factor at most sqrt(n); cost O(sqrt(n)) divisions (O(sqrt(n)/ln n) with a prime list)` |
| 1259 | `0df86f1f` | `Row` | `Sieve of Eratosthenes` | `lists all primes up to N in O(N log log N) time and O(N) space (segmented version O(sqrt N) space)` |
| 1260 | `a1988589` | `Row` | `Fermat's difference of squares method` | `n = a**2 - b**2 = (a - b)*(a + b): try a = ceil(sqrt(n)), ceil(sqrt(n)) + 1, ... until a**2 - n is a square; fast when n has two factors near sqrt(n)` |
| 1261 | `ab3f0935` | `Row` | `Lehman's method` | `factors n in O(n**(1/3)) time by searching for 4*k*n = a**2 - b**2 with k up to n**(1/3)` |
| 1262 | `02a78623` | `Row` | `Shanks's SQUFOF` | `finds a factor of n in about n**(1/4) steps using the continued fraction expansion of sqrt(n) and infrastructure of binary quadratic forms` |
| 1263 | `24ce701e` | `Row` | `Pollard's rho` | `iterate x -> x**2 + c mod n; with Floyd or Brent cycle detection a factor p is found after about sqrt(pi*p/2) steps (heuristic), so O(n**(1/4)) for the smallest factor p <= sqrt(n)` |
| 1264 | `50b72c1b` | `Row` | `Pollard's p - 1` | `compute a**M mod n for M a product of prime powers up to bound B; gcd(a**M - 1, n) is a factor if p - 1 is B-smooth for some prime p dividing n (stage 2 allows one larger prime)` |
| 1265 | `7486f250` | `Row` | `Williams' p + 1` | `works with Lucas sequences V_M(P) mod n; succeeds when p + 1 (for suitable P) is B-smooth` |
| 1266 | `07ee598e` | `Row` | `Lenstra's elliptic curve method (ECM)` | `random curve over Z/nZ, compute [M]P; failure of an inversion reveals a factor; expected L_p[1/2, sqrt(2)] time where p is the smallest prime factor, memory-light` |
| 1267 | `82556be8` | `Row` | `Dixon's random squares / CFRAC` | `collect relations x**2 = product of small primes (mod n), solve a linear system over F_2 for a square product, then gcd(x - y, n); L_n[1/2, sqrt(2)] (Dixon), L_n[1/2, sqrt(3/2)] heuristically for CFRAC` |
| 1268 | `9174dbbd` | `Row` | `Quadratic sieve` | `sieve values of Q(x) = (x + floor(sqrt(n)))**2 - n for B-smooth values, combine by linear algebra over F_2; heuristic L_n[1/2, 1]` |
| 1269 | `74e9af6c` | `Row` | `General number field sieve` | `sieve in two number fields Z[alpha] and Z[m]; heuristic L_n[1/3, (64/9)**(1/3)] = L_n[1/3, 1.923]; fastest known for large n (record: RSA-250, 829 bits, 2020)` |
| 1270 | `7d9ee27b` | `Row` | `Special number field sieve` | `L_n[1/3, (32/9)**(1/3)] = L_n[1/3, 1.526] for numbers of special form r**e +- s with small r, s` |
| 1271 | `a0141bf2` | `Row` | `Shor's algorithm` | `factors n in O((log n)**2 (log log n)(log log log n)) quantum gate operations using order finding; polynomial time on a quantum computer` |
| 1272 | `090e718d` | `Row` | `Smooth numbers estimate` | `Psi(x, y) ~ x*rho(u), u = ln x/ln y; the probability a random integer near x is x**(1/u)-smooth is about u**(-u)` |
| 1273 | `159454aa` | `Row` | `Miller-Rabin probabilistic test` | `n - 1 = 2**s*d; n passes base a if a**d = 1 or a**(2**r*d) = -1 mod n for some 0 <= r < s; a composite passes at most 1/4 of the bases (Rabin), so k random bases give error at most 4**(-k)` |
| 1274 | `ca9c3ac3` | `Row` | `Deterministic Miller-Rabin bases` | `n < 3,215,031,751: bases 2, 3, 5, 7; n < 3.4*10**14: bases 2, 3, 5, 7, 11, 13, 17; n < 2**64: bases 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37` |
| 1275 | `51be554d` | `Row` | `AKS primality test` | `deterministic polynomial time, O~((log n)**6) (improved versions) based on (x + a)**n = x**n + a mod (n, x**r - 1)` |
| 1276 | `f53765ed` | `Row` | `Lucas-Lehmer test` | `M_p = 2**p - 1 (p odd prime) is prime iff s_(p-2) = 0 mod M_p where s_0 = 4, s_(k+1) = s_k**2 - 2` |
| 1277 | `d17d6286` | `Row` | `Pocklington criterion` | `if n - 1 = F*R with F > sqrt(n) fully factored and for each prime q dividing F some a satisfies a**(n-1) = 1 and gcd(a**((n-1)/q) - 1, n) = 1 then n is prime` |
| 1278 | `eb87f766` | `Row` | `Fermat pseudoprimes and Carmichael numbers` | `composite n with a**(n-1) = 1 mod n for all a coprime to n are Carmichael numbers (Korselt: squarefree and p - 1 divides n - 1 for all primes p dividing n); 561 is the smallest; infinitely many exist (Alford-Granville-Pomerance)` |
| 1279 | `93ff2603` | `Row` | `Euler's totient from the factorization` | `phi(n) = n*prod_(p \| n) (1 - 1/p); sigma(n) = prod (p**(e+1) - 1)/(p - 1); d(n) = prod (e + 1)` |
| 1280 | `476fd885` | `Row` | `RSA connection` | `n = p*q, phi(n) = (p - 1)*(q - 1); knowing phi(n) or the private exponent d lets one factor n in polynomial time (with probability at least 1/2 for a random base)` |
| 1281 | `a402f3f3` | `Row` | `Number of primes up to x` | `pi(x) ~ x/ln(x) (prime number theorem); pi(10**k) = 4, 25, 168, 1229, 9592, 78498, 664579 for k = 1..7` |
| | | | **Worked factorizations (checked by exact integer arithmetic)** | |
| 1282 | `f1937c89` | `Row` | `Factorization of 91` | `7 * 13` |
| 1283 | `097468ba` | `Row` | `Factorization of 221` | `13 * 17` |
| 1284 | `b6b6685b` | `Row` | `Factorization of 561` | `3 * 11 * 17` |
| 1285 | `44fe1792` | `Row` | `Factorization of 1105` | `5 * 13 * 17` |
| 1286 | `ab64abf2` | `Row` | `Factorization of 1729` | `7 * 13 * 19` |
| 1287 | `94234848` | `Row` | `Factorization of 2465` | `5 * 17 * 29` |
| 1288 | `d4d4dedd` | `Row` | `Factorization of 8051` | `83 * 97` |
| 1289 | `5628da8d` | `Row` | `Factorization of 10001` | `73 * 137` |
| 1290 | `e3a4e4dd` | `Row` | `Factorization of 1000001` | `101 * 9901` |
| 1291 | `31921a6d` | `Row` | `Factorization of 2**11 - 1 = 2047` | `23 * 89` |
| 1292 | `d05b5523` | `Row` | `Factorization of 2**23 - 1 = 8388607` | `47 * 178481` |
| 1293 | `dbba353b` | `Row` | `Factorization of 2**29 - 1 = 536870911` | `233 * 1103 * 2089` |
| 1294 | `1faff4e1` | `Row` | `Factorization of F_5 = 2**32 + 1 = 4294967297` | `641 * 6700417` |
| 1295 | `4dfb0221` | `Row` | `Factorization of F_6 = 2**64 + 1 = 18446744073709551617` | `274177 * 67280421310721` |
| 1296 | `03498109` | `Row` | `Factorization of 3**20 - 1 = 3486784400` | `2**4 * 5**2 * 11**2 * 61 * 1181` |
| 1297 | `718e7cc6` | `Row` | `Prime check 1000003` | `prime` |
| 1298 | `71166613` | `Row` | `Factorization of 2**67 - 1 = 147573952589676412927 (Cole, 1903)` | `193707721 * 761838257287` |
| 1299 | `49f7b83c` | `Row` | `Fermat's method on 8051` | `a = ceil(sqrt(8051)) = 90, 90**2 - 8051 = 49 = 7**2, so 8051 = (90 - 7)*(90 + 7) = 83*97` |
| 1300 | `0add8cb6` | `Row` | `Fermat's method on 5959` | `5959 = 80**2 - 441 = (80 - 21)*(80 + 21) = 59*101` |
| 1301 | `aec88591` | `Row` | `Pollard rho on 8051, f(x) = x**2 + 1, x_0 = 2` | `finds the factor 97 after 3 Floyd steps (gcd(abs(x - y), n) = 97)` |
| 1302 | `65e7432f` | `Row` | `Pollard p-1 on 299 = 13*23 with a = 2, bound B = 4` | `gcd(2**(4!) - 1, 299) = 13 (13 - 1 = 12 divides 4! = 24, while 23 - 1 = 22 does not)` |


#### P07.C09 Canonical Forms, Identity Testing & Numerical Verification Table  (leaves 1303..1330, 28 leaves)

| ord | key | kind | expression | method or guarantee |
|---:|:---|:---|:---|:---|
| | | | **Canonical forms** | |
| 1303 | `48f3211d` | `Row` | `Expanded (distributed) normal form` | `sum of monomials c_alpha*x**alpha sorted by a monomial order; unique for each polynomial; can swell exponentially: (x_1 + ... + x_m)**n has C(n + m - 1, m - 1) terms` |
| 1304 | `33296b8b` | `Row` | `Recursive (Horner) normal form` | `nested univariate form a_0 + x*(a_1 + x*(...)) with coefficients in the remaining variables; minimizes multiplications for evaluation, not unique across variable orders` |
| 1305 | `544cc78f` | `Row` | `Factored squarefree normal form` | `f = c*prod g_i**i over Z[x] with g_i squarefree, pairwise coprime, primitive, positive leading coefficient; unique up to ordering` |
| 1306 | `c7f91f5a` | `Row` | `Normal form modulo an ideal` | `reduction modulo the reduced Groebner basis gives a unique representative of each residue class, so equality in K[x]/I is decidable` |
| 1307 | `366d8459` | `Row` | `Rational function canonical form` | `P/Q with gcd(P, Q) = 1, Q monic (or integer content normalized); gcd by Euclid or modular methods; zero test is P = 0` |
| 1308 | `28df6c74` | `Row` | `Chebyshev/orthogonal basis conversion` | `monomial and Chebyshev bases are related by the triangular matrices of T_n coefficients (see the Chebyshev rows); conversion is ill-conditioned for large degrees on [-1, 1]` |
| 1309 | `d2690037` | `Row` | `Canonical form of a radical expression` | `express in a basis of a number field Q(alpha) as sum c_i*alpha**i (reduced modulo the minimal polynomial); equality then reduces to coefficient comparison` |
| 1310 | `1fc06ce8` | `Row` | `Trigonometric polynomial normal form` | `rewrite in e**(i*x) (Laurent polynomial in z = e**(i*x)) or in the Chebyshev basis T_n(cos x); equal functions have equal Laurent coefficients` |
| | | | **Identity testing** | |
| 1311 | `aafb2943` | `Row` | `Polynomial identity by points` | `a polynomial of degree at most d that vanishes at d + 1 distinct points is identically zero; two univariate polynomials of degree at most d agreeing at d + 1 points are equal` |
| 1312 | `3dd21952` | `Row` | `Schwartz-Zippel testing` | `choose each variable uniformly from a set S; a nonzero polynomial of total degree d vanishes with probability at most d/abs(S); repeat k times for error (d/abs(S))**k` |
| 1313 | `35267b85` | `Row` | `Modular identity testing` | `evaluate both sides modulo a random large prime p; a nonzero integer value of size N has at most log N/log p chances to vanish` |
| 1314 | `bf033606` | `Row` | `Sparse zero test (Ben-Or/Tiwari)` | `a polynomial with at most t terms is identically zero iff it vanishes at the 2*t points (p_1**j, ..., p_n**j), j = 0..2*t - 1, for distinct primes p_i` |
| 1315 | `8c795d6b` | `Row` | `Zero-equivalence is undecidable in general` | `Richardson's theorem: for expressions built from Q, pi, ln 2, the variable x, +, *, sin, exp and abs, deciding E(x) = 0 is undecidable; for exp-log constants it follows from Schanuel's conjecture` |
| 1316 | `7a0658cd` | `Row` | `Lindemann-Weierstrass consequence` | `e**alpha is transcendental for every nonzero algebraic alpha; hence e and pi are transcendental (their joint algebraic independence is open)` |
| 1317 | `7c344cfa` | `Row` | `Gelfond-Schneider` | `a**b is transcendental for algebraic a != 0, 1 and algebraic irrational b (e.g. 2**sqrt(2), e**pi = (-1)**(-i))` |
| 1318 | `fd86fd34` | `Row` | `Identity family verification` | `to verify an identity family F(n; x) = G(n; x) numerically, test several n and several random x (include edge cases: 0, 1, negatives, large, complex) and compare relative errors against 1e-12 in double precision` |
| 1319 | `b0cd33bf` | `Row` | `Interval/exact verification` | `rational arithmetic (fractions) or integer arithmetic checks polynomial identities exactly; interval arithmetic certifies inequalities and function identities up to rounding` |
| | | | **Numerical stability of expanded forms** | |
| 1320 | `2afcdf42` | `Row` | `Difference of squares in floating point` | `a**2 - b**2 loses digits when a is close to b; (a - b)*(a + b) is accurate` |
| 1321 | `64213379` | `Row` | `Half-angle cancellation` | `1 - cos(x) for small x loses precision; use 2*sin(x/2)**2` |
| 1322 | `49a41a5e` | `Row` | `Square-root difference` | `sqrt(x + 1) - sqrt(x) for large x loses digits; use 1/(sqrt(x + 1) + sqrt(x))` |
| 1323 | `f677ee8a` | `Row` | `Quadratic formula cancellation` | `for b**2 >> 4*a*c compute q = -(b + sgn(b)*sqrt(b**2 - 4*a*c))/2, roots q/a and c/q (no cancellation)` |
| 1324 | `b9012ebf` | `Row` | `Expanded versus Horner form accuracy` | `Horner evaluation has backward error O(n*u) and, with compensation (Graillat-Langlois-Louvet), twice-working-precision accuracy; the monomial expansion of prod (x - k), k = 1..20 (Wilkinson) is extremely ill-conditioned: perturbing the x**19 coefficient by 2**(-23) turns several roots into complex pairs` |
| 1325 | `26f068e6` | `Row` | `log1p and expm1` | `log1p(x) = ln(1 + x), expm1(x) = e**x - 1 computed without cancellation for small x; softplus, logsumexp and sigmoid use these stable forms` |
| 1326 | `735040f3` | `Row` | `Kahan summation` | `compensated summation reduces the rounding error bound from O(n*u) to O(u) (plus O(n*u**2)) for sum of n terms` |
| 1327 | `32ce50d7` | `Row` | `hypot and scaling` | `hypot(a, b) = sqrt(a**2 + b**2) computed as max*sqrt(1 + (min/max)**2) avoids overflow and underflow` |
| 1328 | `41ef4b90` | `Row` | `Binomial coefficients without overflow` | `C(n, k) = prod_(i=1..k) (n - k + i)/i computed in this order stays integral at every step (each partial product is C(n - k + i, i))` |
| 1329 | `e6198ec1` | `Row` | `Large power expansion by repeated squaring` | `x**n in O(log n) multiplications; binary exponentiation also works modulo m and in any monoid (matrices, polynomials)` |
| | | | **Rules** | |
| 1330 | `da2787ef` | `Rule` | `==== FALLBACK AND APPROXIMATION METHODS` | `FACTOR AND EXPAND ====` |


#### P07.C10 Diagnosis for factor and expand fallbacks  (leaves 1331..1335, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1331 | `11c3dbce` | `Rule` | `Route choice by coefficient domain: univariate over GF(q)` | `distinct-degree plus equal-degree splitting; univariate over Z or Q -> modular factoring with Hensel lifting and recombination (Zassenhaus for few factors, van Hoeij LLL for many); multivariate dense -> evaluate to univariate, factor, lift (Wang EEZ); multivariate sparse -> sparse Hensel or Zippel-type interpolation; floating coefficients -> numerical roots or approximate factorisation; only identity testing needed -> Schwartz-Zippel.` |
| 1332 | `aecf01e0` | `Rule` | `Route choice for expansion by output size` | `if the expanded product has T terms and T is below memory, use sparse heaps (Johnson, Monagan-Pearce) with O(T log m) cost for m terms per factor; if the output is dense of degree d use FFT or NTT multiplication in O(d log d); if only a few coefficients are needed use binary splitting or Kronecker evaluation and never expand fully.` |
| 1333 | `7aa6e6da` | `Rule` | `Swell warning thresholds` | `product of k polynomials of degree d each with t terms has up to t**k terms but at most (kd+1)**v for v variables; a symbolic expansion exceeding about 1e7 terms should be replaced by a black-box evaluation scheme or a modular computation with CRT.` |
| 1334 | `68e1a18e` | `Rule` | `Factoring infeasible signature` | `Swinnerton-Dyer polynomials (degree 2**k, irreducible over Q but reducible mod every prime) force the Zassenhaus recombination to try 2**(deg/2) subsets, which the van Hoeij LLL knapsack avoids; if a factorisation seems to run forever check for modular splitting more than 30 factors.` |
| 1335 | `754208ea` | `Rule` | `Numerical versus exact decision: coefficients known to precision delta only` | `factorisation is an ill-posed problem unless a structure (multiplicity, factor degrees) is imposed; use approximate factorisation with the distance to the nearest reducible polynomial reported and accept the factors only when it is below delta.` |


#### P07.C11 Univariate factoring over finite fields and Z  (leaves 1336..1343, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1336 | `56320e44` | `Rule` | `Squarefree factorisation prelude (Yun) over Q or GF(p)` | `D = prod b_i**i by repeated gcd, O(M(n) log n), mandatory before distinct-degree factorisation; in characteristic p handle f' = 0 by p-th root; skipping it makes all later algorithms return repeated factors.` |
| 1337 | `d7251ffc` | `Rule` | `Distinct-degree factorisation (DDF) over GF(q)` | `g_i = gcd(f, x**(q**i) - x) for i = 1..n/2, x**(q**i) mod f computed by modular composition, O(n**2 log q) classical, O(n**1.815 log q) with Kaltofen-Shoup baby-step giant-step composition; the product of all irreducible factors of degree i is isolated.` |
| 1338 | `f42e05e7` | `Rule` | `Cantor-Zassenhaus equal-degree splitting` | `for odd q and factors of degree d, gcd(a**((q**d - 1)/2) - 1, f) for random a splits with probability at least 1/2 (a spot check over GF(7) on x**3 - x found nontrivial splits within 20 trials); for q = 2**k use the trace map; expected cost O(M(n) log n log q) total.` |
| 1339 | `9ca73f5d` | `Rule` | `Berlekamp algorithm` | `nullspace of (Q - I) where Q is the Frobenius matrix x**(q*i) mod f of size n by n gives the number of irreducible factors r = dim nullspace, factors from gcd(f, g - s) for s in GF(q); cost O(n**3 + r*q*n**2), good for small q (q below 100) and n below ~1000, bad for large q (use Cantor-Zassenhaus).` |
| 1340 | `624cbce2` | `Rule` | `Kaltofen-Shoup fast factoring` | `polynomial composition by the Brent-Kung algorithm with fast rectangular matrix multiplication gives O(n**1.815 log q) field operations for DDF and the first subquadratic-in-n factoring; the practical break-even over classical O(n**2) is at n around 3000; Kedlaya-Umans gives n**1.5 log**(1+o(1)) q theoretical bound.` |
| 1341 | `2619f5c5` | `Rule` | `Frobenius map by Kedlaya-Umans modular composition` | `n**(1+o(1)) bit complexity for composing mod f over GF(q) but with huge constants, no implementation beats Brent-Kung below degree 10**5; recorded as a theoretical baseline.` |
| 1342 | `6a653d4f` | `Rule` | `NTL, FLINT and Shoup factoring pipeline` | `squarefree, DDF with baby-step giant-step with gcd batching, EDF with Cantor-Zassenhaus; for n = 2**20 over GF(2**64) known records take hours, over GF(2) n = 10**6 takes minutes using bit-packed carry-less multiplication (PCLMUL).` |
| 1343 | `73705446` | `Rule` | `Irreducibility test by Rabin and Ben-Or` | `f irreducible of degree n over GF(q) iff x**(q**n) = x mod f and gcd(x**(q**(n/p)) - x, f) = 1 for each prime p dividing n; cost O(M(n) n log q) naive; Ben-Or stops early with mean cost O(M(n) log n log q) for random f since most f have a small factor.` |


#### P07.C12 Factoring over Z and Q  (leaves 1344..1354, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1344 | `557e2433` | `Rule` | `Zassenhaus algorithm` | `factor f mod a good prime p (squarefree image), Hensel lift to p**k with p**k above 2*B*lc where B is the Mignotte bound, then try all subsets of modular factors for true divisors; worst case 2**r subsets for r modular factors; practical for r below ~15; the Mignotte bound is B = 2**n*norm2(f) for factor norms.` |
| 1345 | `b164000c` | `Rule` | `Hensel lifting quadratic versus linear` | `quadratic lifting doubles the precision per step with cost M(n) at precision 2**k times log p, total O(M(n) log n) bit ops times log of the bound; linear lifting (Zassenhaus original) costs O(n) more steps but each step is cheaper, quadratic is preferred above degree 30.` |
| 1346 | `c06d0356` | `Rule` | `Mignotte factor bound and bit size` | `any factor g of f in Z[x] satisfies norm_inf(g) <= binomial(n, n/2)*norm_2(f)-type bound; the lifting modulus must exceed 2*lc*B so the symmetric residues represent true coefficients; wrong bound gives missed factors silently.` |
| 1347 | `78eb1249` | `Rule` | `van Hoeij LLL recombination` | `build a lattice from traces of the modular factors' products and reduce with LLL so true factors appear as short vectors, polynomial time and in practice solves r above 100 modular factors in seconds where Zassenhaus is exponential; cost dominated by lifting to higher precision and an LLL on a matrix of dimension about r + 20.` |
| 1348 | `cea6dd72` | `Rule` | `Belabas-van Hoeij-Kluners-Steel LLL improvements` | `use partial lifting with gradual addition of traces and early abort via the Schoenhage condition; speeds recombination by 10 to 100 times on polynomials with several hundred modular factors compared to the first van Hoeij implementation.` |
| 1349 | `112fdb06` | `Rule` | `Swinnerton-Dyer polynomials as the worst case` | `prod (x +- sqrt(p_1) +- ... +- sqrt(p_k)) of degree 2**k is irreducible over Q but splits into factors of degree 1 or 2 mod every prime; Zassenhaus tries about 2**(2**(k-1)) subsets, van Hoeij solves with one LLL call.` |
| 1350 | `5f986782` | `Rule` | `Kaltofen-Musser-Saunders and Lenstra-Lenstra-Lovasz original` | `polynomial time factoring over Q in O(n**12 + n**9 (log norm)**3) bit operations proven; practical modern implementations (NTL, FLINT) use van Hoeij and are orders faster than the proven bound; degree 2401 with large coefficients factors in seconds.` |
| 1351 | `975ca2a7` | `Rule` | `Choice of the prime for modular factoring` | `choose p with f squarefree mod p and few factors by trying 3 to 5 small primes and selecting the one with fewest modular factors; the product of factor-degree sets gives a degree-set intersection that rules out many subsets before recombination.` |
| 1352 | `cdf617fe` | `Rule` | `Degree set pruning` | `combine the degree sets of factors modulo several primes (subset-sum with the Boolean intersection) to discard impossible factor degrees; often proves irreducibility with no lifting, accuracy exact, cost negligible, success probability high for random polynomials.` |
| 1353 | `6dd6fafa` | `Rule` | `Factorisation over number fields (Trager, Lenstra, Belabas)` | `reduce f over K = Q(alpha) to a norm N(f(x - s*alpha)) = Resultant_y(m(y), f(x - s*y)) in Q[x] for a shift s with N squarefree, factor over Q, then lift gcds back; cost dominated by the resultant of degree n*[K:Q]; Belabas's lifting algorithm avoids the norm blow-up for large extension degrees.` |
| 1354 | `9f2955fb` | `Rule` | `Absolute factorisation (Gao, Cheze-Lecerf, Kaltofen)` | `factor over the algebraic closure of Q by finding a minimal number field containing coefficients of absolutely irreducible factors, using the trace of a factor or a suitable specialisation; deterministic polynomial time for bivariate case, practical to degree about 60.` |


#### P07.C13 Sparse and multivariate factoring  (leaves 1355..1366, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1355 | `e4e853a1` | `Rule` | `Kronecker substitution reduction` | `substitute x_i = x**(D**i) with D above max degree to map multivariate to univariate, factor, then invert; correct only if factors map back to monomial-valid exponents (the substitution can create spurious factors), practical for very low degree only.` |
| 1356 | `b2e47a08` | `Rule` | `Hensel lifting multivariate (Wang EEZ)` | `choose evaluation point alpha making f(x, alpha) squarefree and the leading coefficient factors distinct, factor the univariate image, then lift variable by variable with the multivariate Diophantine solver; cost O(d**v) dense; failure when the leading coefficient is non-trivial (leading coefficient problem solved by Wang's distribution or Kaltofen's method).` |
| 1357 | `3e832ecd` | `Rule` | `Wang leading coefficient correction` | `factor the leading coefficient lc(f), distribute prime factors to univariate factors by their degree-compatible values at alpha, then use the scaling lc_j/lc_j(alpha) so lifting is monic-like; fails if the evaluation point yields non-distinct factor values (diagnose by repeated gcd failure and retry another alpha).` |
| 1358 | `5f412f57` | `Rule` | `Kaltofen multivariate factoring without leading coefficient problem: use random shifts to make the polynomial monic in the main variable (shift x_1` | `x_1 + a), lifting from the origin over the power series ring with quadratic convergence; polynomial time for dense input, expected degree-cubed behaviour.` |
| 1359 | `adc5f5dd` | `Rule` | `Sparse Hensel lifting (Monagan-Tuncer)` | `lift with sparse interpolation of the factor coefficients (Zippel) in the Diophantine step, cost scaling with the number of terms of the factors rather than the dense box (d**v), good for polynomials with 100 to 10000 terms in 10 to 50 variables.` |
| 1360 | `b7ff053d` | `Rule` | `Zippel sparse interpolation` | `determine one variable at a time, with the support from the previous variable as skeleton; probabilistic, cost O(n*t*d) evaluations for n variables, t terms, degree d, error probability bounded by Schwartz-Zippel (deg/\|S\|) per test; spot check of the test (x+y)**2 vs x**2+y**2+xy on \|S\|=50 gave a false-positive rate 0.040 versus bound 0.040.` |
| 1361 | `0a64070b` | `Rule` | `Ben-Or and Tiwari sparse interpolation` | `evaluate at geometric progressions (p_1**k, ..., p_n**k) for k = 0..2t-1 and recover the monomials from the Hankel-Berlekamp-Massey step; 2t evaluations only, but needs exact arithmetic and discrete logs in the final decoding (small primes p_i give monomial values as integers).` |
| 1362 | `c2e11d8d` | `Rule` | `Javadi-Monagan parallel sparse interpolation` | `black-box evaluation in many independent points modulo a smooth prime, parallel speedup near linear in the number of cores; handles 10**6 term polynomials; failure when the black-box support exceeds the term bound (detect by an extra verification point).` |
| 1363 | `22d5dedc` | `Rule` | `Giesbrecht-Roche diversification: replace variables by x_i` | `c_i*x_i with random c_i so all coefficients are distinct, enabling sparse interpolation with 2t evaluations (the Prony-like algorithm) and a verification point; small t but large degree handled with cost polynomial in log of degree.` |
| 1364 | `02bf364e` | `Rule` | `Sparse polynomial multivariate factoring by Hensel with Newton polytope` | `factor the Newton polytope (Minkowski sum decomposition) before any algebra; a polynomial whose Newton polygon is indecomposable (Ostrowski) is irreducible, a necessary-condition test that costs O(t log t) and settles many sparse cases.` |
| 1365 | `dea495c1` | `Rule` | `Bivariate factoring by Lecerf or Bostan-Lecerf-Salvy-Schost-Wiebelt` | `lift factors with a quasi-linear complexity O(d**(w/2+1)) bit operations in total degree d for matrix exponent w, in practice O(d**3), by the Newton-Hensel method with a reduction to a linear system of size d; used for plane curves.` |
| 1366 | `80cc4d65` | `Rule` | `Resultant-based irreducibility of bivariate f` | `f(x, y) absolutely irreducible iff the Gao-Rodrigues system of partial differential equations has a one-dimensional nullspace, linear algebra of size 2*d_x*d_y, O(d**3) with the structured version O(d**2.37); gives the exact decision without factoring.` |


#### P07.C14 Numerical factoring  (leaves 1367..1375, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1367 | `534d68b8` | `Rule` | `Root finding then grouping` | `find all roots numerically with Aberth, then group roots into factor sets by multiset coefficient reconstruction; accuracy limited by root conditioning, unsuitable for clusters; the grouping into integer-coefficient factors uses LLL on approximate coefficient vectors (Lenstra-style) to recognise exactness.` |
| 1368 | `fec08297` | `Rule` | `Approximate univariate factorisation by Gauss-Newton` | `given approximate degree split f approx u*v, solve for corrections (du, dv) with du*v + u*dv = f - u*v and degree constraints, a Sylvester linear system, quadratic convergence of the iteration for coprime u, v; cost O(n**3) dense, O(n**2) structured.` |
| 1369 | `bc0fdafd` | `Rule` | `Kaltofen-May-Yang-Zhi approximate factorisation` | `given a polynomial near a product of factors of known degrees, find the nearest factorisation by Gauss-Newton on the factor coefficients, with the starting values from numerical roots and the certificate from a bound on the Sylvester matrix smallest singular value; extends to multivariate input by interpolation of the univariate pieces.` |
| 1370 | `a17aef1c` | `Rule` | `Gao-Kaltofen-May-Yang-Zhi bivariate approximate factorisation` | `absolute factorisation of bivariate f over the complex numbers using Ruppert matrix nullspace (Gao 2003) with SVD; the rank deficiency tolerance gives the number of absolute factors and the nullspace gives the logarithmic derivative; cost O(d**6) for d degree in each variable.` |
| 1371 | `05f1660a` | `Rule` | `Approximate GCD (Corless-Gianni-Trager-Watt, Zeng, Kaltofen-Yang-Zhi, Sanuki)` | `SVD of the Sylvester matrix S(f, g) with singular values below tol gives the degree of gcd, the nullspace gives cofactors; structured total least squares gives the nearest pair with exact gcd of that degree; used both for factoring and for squarefree decompositions of inexact data.` |
| 1372 | `85db460c` | `Rule` | `Pejorative manifold method for repeated factors` | `Gauss-Newton on the multiplicity pattern (as in Zeng MultRoot for roots) gives the nearest polynomial with prescribed factor multiplicities with error eps instead of eps**(1/m); the pattern selection by gcd chain with the smallest singular value gap.` |
| 1373 | `a4ccc4b5` | `Rule` | `Hankel-Euclid approximate factorisation` | `Hankel matrix of the coefficient series factored by the Euclidean algorithm provides the approximate factors for smooth data; used when the structure is rational (f/g) with unknown degrees.` |
| 1374 | `45471f16` | `Rule` | `Numerical irreducibility by Newton polygon and Eisenstein-like estimates` | `Newton polygon of f(x) with respect to a prime or to the real size (log abs a_i) gives the factor root moduli; segments with integer slope and length dividing must be absent for an irreducible polynomial; cost O(n log n), used as a necessary condition screen.` |
| 1375 | `7f4e0c0a` | `Rule` | `Floating-point factoring errors` | `eigenvalue or root condition kappa_k = sum_j abs(a_j)*abs(z_k)**j/(abs(z_k)*abs(f'(z_k))) amplifies coefficient errors in the reconstructed factors; the product of computed factors reproduces f with relative backward error about n*eps*max kappa, not eps, so always report the residual norm of f - prod u_i.` |


#### P07.C15 Fast multiplication of polynomials and integers  (leaves 1376..1392, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1376 | `e2344963` | `Rule` | `Karatsuba multiplication` | `three half-size products give O(n**1.585), break-even with schoolbook at about 16 to 32 coefficients in double and 20 to 40 limbs for integers; error-free for exact arithmetic, with floating point forward error bound O(n**0.585) times the schoolbook bound constant.` |
| 1377 | `588b6aea` | `Rule` | `Toom-Cook k-way` | `Toom-3 uses 5 evaluations at 0, 1, -1, -2, infinity giving O(n**1.465), break-even about 100 to 300 limbs; Toom-4 O(n**1.404), Toom-6.5 and Toom-8.5 in GMP cover the range between Karatsuba and FFT; division by 2, 3 exact in the interpolation step.` |
| 1378 | `94628fd0` | `Rule` | `Cook-Toom evaluation point choice` | `points 0, +-1, +-2, +-1/2, infinity minimise growth of the interpolation matrix coefficients; for floating-point polynomial use Chebyshev-like points (Winograd) to keep the conditioning of the evaluation-interpolation matrix below 1e3 for k up to 6.` |
| 1379 | `3cc37ece` | `Rule` | `FFT multiplication over C in double` | `split coefficients into b-bit pieces so that the result coefficients below 2**53 / (n * 2**(2b)); error of the FFT product about eps*log2(n)*norm(a)*norm(b), so b around 15 to 16 bits for n up to 2**20; cost O(n log n) with constant about 5 n log2 n real flops per transform.` |
| 1380 | `153cf3e8` | `Rule` | `Number theoretic transform (NTT) multiplication` | `use primes p = c*2**k + 1 with fast Montgomery reduction, three primes (e.g. 998244353, 167772161, 469762049) cover products up to 2**90 with CRT; exact, cost 3 forward + 3 inverse transforms per product, about 3 times floating FFT per bit but with no error analysis.` |
| 1381 | `b91cacee` | `Rule` | `Truncated Fourier transform and middle product` | `multiply polynomials of non-power-of-two size by the truncated FFT (van der Hoeven) saving up to a factor 2 near powers of two; the middle product for Newton iteration halves the cost of series inversion; both are exact reorganisations.` |
| 1382 | `9836ede3` | `Rule` | `Schonhage-Strassen integer multiplication` | `ring Z/(2**N + 1) with N = 2**k and FFT with powers of two as roots of unity gives O(n log n log log n), break-even above about 10**4 to 10**5 bits (GMP threshold ~ 3000 limbs); modular reduction and wrap-around negacyclic convolution are integral to the method.` |
| 1383 | `054627df` | `Rule` | `Harvey-van der Hoeven integer multiplication in O(n log n)` | `proven theoretical optimum with galactic constants (n above 2**(1729**12)); recorded as unusable in practice; the practical ceiling is Schonhage-Strassen or three-prime NTT for n up to 10**9.` |
| 1384 | `8df63a5e` | `Rule` | `Furer and De-Kurur-Saha-Saptharishi` | `O(n log n 2**(O(log* n))) algorithms of theoretical interest; no implementation is faster than Schonhage-Strassen at feasible sizes.` |
| 1385 | `969b0791` | `Rule` | `Kronecker substitution for polynomial products` | `evaluate x = 2**s with s above the bit size of the coefficient products plus log2 of the length, multiply as an integer, and read the digits back; reduces polynomial multiplication to one big integer multiplication, used in FLINT and Magma, with s = 2*b + log2(n) + 1 bits per coefficient; also a way to multiply bivariate polynomials by x_2 = x**(2*deg_1+1).` |
| 1386 | `f8c52008` | `Rule` | `Kronecker packing for multivariate` | `map monomials x**a y**b to a single exponent with strides 2*d_x + 1, giving univariate length (2d_x+1)(2d_y+1); wasteful for sparse inputs (use heaps) but ideal for dense ones; cost bounded by O(M(d**v)) with M the integer multiplication cost.` |
| 1387 | `344b5793` | `Rule` | `Bluestein and chirp for convolution lengths without power of two` | `product of polynomials of lengths m and n with m + n - 1 not a power of two is padded to the next power of two or evaluated with a split-radix of nearby size; zero padding costs at most a factor 2.` |
| 1388 | `7fa4a568` | `Rule` | `Nussbaumer convolution` | `Nussbaumer's polynomial transform multiplies polynomials with coefficients in any ring with an element 2 invertible in O(n log n log log n) ring operations, with no roots of unity needed; useful for rings where FFT is unavailable.` |
| 1389 | `643054fa` | `Rule` | `Cantor-Kaltofen multiplication over arbitrary rings` | `O(n log n log log n) ring operations for algebras without roots of unity and with no division; used for generic multiplication of polynomials over Z/mZ or matrix algebra elements.` |
| 1390 | `11d69c4c` | `Rule` | `Cache-oblivious and SIMD multiplication kernels` | `block the schoolbook product in 32 by 32 tiles with AVX2/AVX-512 integer FMA (IFMA 52-bit) to reach 2 to 4 GFLOPs-equivalent per core; for sizes below 32 coefficients a hand-written kernel beats Karatsuba by 2 times.` |
| 1391 | `6f2ee0bf` | `Rule` | `Short product and truncated multiplication` | `the low n coefficients of a product of two degree n polynomials cost about 0.7 of the full product by Mulders' algorithm for Karatsuba-range, essential in power series and Newton iteration; high half variants for division.` |
| 1392 | `6e09f7f9` | `Rule` | `Squaring specialisation` | `squaring costs about 0.66 of a product in FFT (two transforms instead of three) and 0.5 in schoolbook; use in binary powering and in expanding (a+b)**n by repeated squaring.` |


#### P07.C16 Expansion of large products and powers  (leaves 1393..1406, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1393 | `9f72688a` | `Rule` | `Binary splitting for product of linear factors` | `prod_{i=1}^{n}(x - a_i) by a balanced tree of products costs O(M(n) log n) instead of O(n**2); the same tree gives multipoint evaluation by remainder tree in O(M(n) log n) and interpolation in O(M(n) log n) with constant about 3 times the product tree.` |
| 1394 | `33254ab0` | `Rule` | `Binary splitting for hypergeometric sums` | `sum a_k with a_k/a_{k-1} = p(k)/q(k) as sum of P(0,n)/Q(0,n) with matrices of integer polynomials, cost O(M(n log n) log n) bit operations for n terms (Brent, Karatsuba, Haible-Papanikolaou); used to expand e or pi to a million digits; swell in numerators controlled by gcd cancellation at tree nodes.` |
| 1395 | `c6463c6f` | `Rule` | `Brent-Kung and Paterson-Stockmeyer for polynomial composition and matrix polynomial evaluation` | `evaluate p(A) with about 2*sqrt(d) matrix multiplications by baby-step giant-step (Paterson-Stockmeyer), polynomial composition g(h(x)) in O(sqrt(d) M(d) + d**2) with Brent-Kung O(d**(w+1)/2 )-type bound; use for p(x) = sum a_k x**k expansions with large degree.` |
| 1396 | `474d2195` | `Rule` | `Powering f**n by binary exponentiation` | `log2 n squarings and at most log2 n products, cost O(M(n d) log n) for dense; for sparse f of m terms use the multinomial theorem in O(m*n d) or the recurrence for g = f**a by differentiation g' f = a f' g in O(m * D) for D the result's length (J.C.P. Miller recurrence), exact and without any big product.` |
| 1397 | `3407d029` | `Rule` | `Miller recurrence for power series powers` | `for g = f**a with f(0) = 1, c_k = (1/k) sum_{j=1}^{k} (a*j - (k - j)) f_j c_{k-j}; cost O(N*min(N, m)) for N terms and m nonzero terms of f; exact over Q, cancellation-free over reals when all f_j have equal sign.` |
| 1398 | `dcc660a0` | `Rule` | `Multinomial coefficient expansion` | `(x_1 + ... + x_k)**n has binomial(n + k - 1, k - 1) terms with coefficients n!/(a_1!...a_k!); cost O(number of terms) with the ratio update c_{a + e_i - e_j} = c_a * a_j/(a_i + 1), no big factorials after the first.` |
| 1399 | `04e8f275` | `Rule` | `Sparse polynomial multiplication with heaps (Johnson 1974)` | `merge m products via a heap of size m indexed by the product's monomial order, O(m n log m) for polynomials with n and m terms, memory O(m); the standard in Maple and Singular; best when the output is not much larger than the work.` |
| 1400 | `44b24b93` | `Rule` | `Monagan-Pearce sparse multiplication and division` | `heap algorithms with chaining (merge equal monomials in the heap) and ordering by packed exponent words, 10 to 20 times faster than naive hash accumulation for sparse multivariate polynomials with 10**4 to 10**6 terms; parallel version (Gastineau-Laskar) near-linear speedup.` |
| 1401 | `287dbb05` | `Rule` | `Monagan-Pearce parallel multiplication via local heaps and merge` | `partition the product by the monomial interval, each thread computes a separate range with its own heap, total memory O(T + p*m) for p threads; speedup of 10 to 14 times on 16 cores recorded for 100000-term inputs.` |
| 1402 | `8cd59948` | `Rule` | `Hash-based and radix-sort sparse multiplication (Gastineau-Laskar, Tessil)` | `accumulate products in a hash table keyed by packed monomials, then sort; beats heaps when output exceeds input product count by less than 4 times and memory fits cache; chooses the method by the estimate nm versus output size from a random sample.` |
| 1403 | `03c393a0` | `Rule` | `Dense recursive representation versus distributed` | `for dense multivariate inputs use the recursive dense format with FFT or Karatsuba at the innermost level (Kronecker); the distributed sparse format with heaps is better below about 10% density (nonzero fraction of the box).` |
| 1404 | `9b46f24c` | `Rule` | `Division with remainder for sparse polynomials (Johnson heap division)` | `quotient terms are generated from a heap in O(m n log m) without intermediate dividend rewriting, avoiding exponential expression swell of the naive repeated subtraction; the exact division test costs a single pass.` |
| 1405 | `955c621c` | `Rule` | `Pseudo-division and swell control` | `pseudo-division of degree n by degree m multiplies the coefficient bit size by (n - m + 1)*lc size; use subresultant (Collins, Brown) pseudo-remainder sequences to cut growth from exponential to linear, or modular gcd (Brown) to avoid the sequence.` |
| 1406 | `1290ce08` | `Rule` | `Expression swell control by modular methods and CRT` | `compute the product or gcd modulo several word-size primes, combine by CRT, and reconstruct rational coefficients by the Wang rational reconstruction; the cost scales with output bit size rather than intermediate size, with unlucky primes detected by degree comparison.` |


#### P07.C17 Evaluation and interpolation, floating-point choices  (leaves 1407..1418, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1407 | `5f7ce870` | `Rule` | `Horner scheme error analysis` | `relative error of computed p(x) is bounded by gamma_{2n} * sum abs(a_k x**k) / abs(p(x)) with gamma_k = k eps/(1 - k eps); the condition number cond(p,x) = sum abs(a_k x**k)/abs(p(x)) can reach 1e30 near multiple roots, so near a root of multiplicity m the computed value is noise of size eps*n*cond.` |
| 1408 | `747803c7` | `Rule` | `Compensated Horner (Graillat-Louvet-Langlois)` | `error-free transformations (TwoSum and TwoProduct via FMA) accumulate the rounding error in a second Horner pass; result as accurate as twice the working precision at about 3 times the cost of Horner (11n flops versus 2n with FMA), error bound eps + gamma_{2n}**2 cond(p,x).` |
| 1409 | `f62b6103` | `Rule` | `Estrin scheme` | `group coefficients as (a_0 + a_1 x) + x**2 (a_2 + a_3 x) + ..., reducing the dependency chain to log2 n at the cost of one extra multiplication per level (n/2 + n/4 + ...) and a slightly larger error bound constant about log2 n; the basis of vectorised libm kernels.` |
| 1410 | `88223e52` | `Rule` | `Clenshaw and de Casteljau for basis-dependent polynomials` | `evaluate in Chebyshev basis by Clenshaw (n operations, error O(n*eps) for x in [-1,1]) and Bernstein form by de Casteljau (error independent of conditioning, componentwise stable); converting the monomial form to these bases first often removes the cancellation, but cost O(n**2) for the conversion.` |
| 1411 | `ae6e98d3` | `Rule` | `Second-order and Knuth schemes for degree 4 to 8` | `adapted coefficient forms evaluating p of degree 6 with 4 multiplications instead of 6 (Knuth, Eve); used in fast libm kernels when coefficients can be pre-factored, with their own error analysis (the adapted coefficients must be generated in extended precision).` |
| 1412 | `00e0170e` | `Rule` | `Multipoint evaluation by remainder tree` | `evaluate p of degree n at n points in O(M(n) log n) by reducing p modulo the subproduct tree, constant about 10 times M(n) log n, break-even above n of about 200 to 1000 compared with plain Horner at O(n**2); numerically unstable over C for general nodes (dynamic range of the tree) so use exact or modular arithmetic.` |
| 1413 | `bac776d6` | `Rule` | `Fast Fourier evaluation at roots of unity: p of degree n evaluated at all n-th roots of unity by FFT in O(n log n), exactly the DFT of the coefficients; evaluation on a circle of radius r uses scaling a_k` | `a_k r**k, safe when r is within a factor 2 of the root moduli.` |
| 1414 | `c3b3eff9` | `Rule` | `Chirp-z for evaluation on geometric sequences` | `evaluating p at q**k for k = 0..n-1 by Bluestein as a single convolution of length 2n, O(n log n) for any q, accuracy limited by the dynamic range of q**(k**2/2) so use only for abs(q) very near 1 in floating point, and exactly over modular fields.` |
| 1415 | `dcdf8b00` | `Rule` | `Interpolation at Chebyshev points` | `p from values at n Chebyshev points via the DCT in O(n log n), backward stable, and the monomial conversion later unstable (cond grows like 2.4**n); keep the Chebyshev form for evaluation and root finding by colleague matrix eigenvalues.` |
| 1416 | `699a67ca` | `Rule` | `Newton interpolation with Leja ordering` | `ordering interpolation points by the Leja rule (maximise product of distances) keeps the divided differences stable for n up to a few hundred; the Vandermonde system with bad ordering has condition about 2**n.` |
| 1417 | `e63f3cb7` | `Rule` | `Bjorck-Pereyra for Vandermonde systems` | `solve V c = f in O(n**2) with componentwise accuracy when the nodes are monotone and f has alternating signs (totally positive case), error like n*eps*cond instead of cond*eps unconditionally; useful when interpolating at positive nodes in floating point.` |
| 1418 | `18392f40` | `Rule` | `Colleague and comrade matrices` | `roots of a Chebyshev- (or orthogonal-) basis polynomial are eigenvalues of the colleague matrix, O(n**3) by QR or O(n**2) with structured QR (Aurentz-Mach-Vandebril-Watkins), backward stable in the sense of the coefficient vector in that basis; avoids conversion to monomials.` |


#### P07.C18 Interval, ball arithmetic and validated expansion  (leaves 1419..1425, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1419 | `5206c45f` | `Rule` | `Interval arithmetic for polynomial evaluation` | `naive Horner gives width O(n*w*abs(p')) with strong overestimation (dependency problem, width growth factor up to 2**n); centred forms (mean value form) give quadratic overestimation O(w**2), Taylor models of order k give O(w**(k+1)); prefer Bernstein expansion for tight range bounds on boxes.` |
| 1420 | `1e975a01` | `Rule` | `Bernstein expansion range enclosure` | `the minimum and maximum of the Bernstein coefficients of p on [0,1] bound the range, tightening quadratically when the box is subdivided; subdivision depth log2(1/tol) with cost O(n**2) per Bernstein conversion; the method for certified positivity of polynomials.` |
| 1421 | `5263d2f3` | `Rule` | `Midpoint-radius ball arithmetic (Arb)` | `store a polynomial coefficient as c +- r, products and sums propagate radii by the triangle inequality; speeds are 1.5 to 3 times floating point; automatic precision loops: double the precision until the output radius is below the demanded tolerance; zero tests fail (use exact arithmetic for equality).` |
| 1422 | `c895dfc8` | `Rule` | `Validated factorisation by interval Newton` | `certify that approximate factors u, v contain exact factors by showing the Krawczyk operator maps the box around (u, v) into itself, using the Sylvester matrix inverse; yields guaranteed enclosures of the factor coefficients with quadratic convergence.` |
| 1423 | `27abaccd` | `Rule` | `Wilkinson amplification for expanded products` | `prod_{k=1}^{20} (x - k) has coefficients up to 1.4e18 and condition of root 15 about 1.5e13; expanding in double precision then solving for roots gives lost digits that exceed the working precision, so never expand then re-root without 80-bit or multiprecision.` |
| 1424 | `a072a663` | `Rule` | `Floating-point expansion error of binomial form` | `(x - y)**n expanded in monomials loses all relative accuracy when x/y is near 1 (condition number (abs(x)+abs(y))**n/abs(x - y)**n); evaluate in the factored form, which has error n*eps; this is the standard reason factored forms are numerically preferred.` |
| 1425 | `da2dc5af` | `Rule` | `Error-free transformations for exact expansion` | `sums and products of doubles carried exactly by non-overlapping floating point expansions (Shewchuk adaptive-precision arithmetic), used in robust geometric predicates; cost grows with the number of components, 2 to 20 times double.` |


#### P07.C19 Probabilistic identity testing and verification  (leaves 1426..1432, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1426 | `57d914ce` | `Rule` | `Schwartz-Zippel lemma` | `a nonzero polynomial of total degree d over a field vanishes at a random point of S**v with probability at most d/abs(S); to verify an expansion A = B to error probability 2**-k use k*log(d)/log(abs(S)) random points; spot check above: (x+y)**2 versus x**2+y**2+xy over \|S\| = 50 had observed 0.040 versus bound 2/50 = 0.040.` |
| 1427 | `da33c812` | `Rule` | `Modular identity testing with random primes` | `evaluate an integer-valued polynomial identity modulo several random 63-bit primes and random arguments; false-positive probability at most (d/p)**t plus the chance the nonzero integer is divisible by all primes, below 2**-60 per test; cost O(size of the circuit) per modular trial.` |
| 1428 | `1e82b4e1` | `Rule` | `DeMillo-Lipton-Schwartz-Zippel for black boxes` | `for a black-box polynomial of unknown size use random evaluation at points in a set of size at least 100*d, repeat 3 times; failure only on a point set of density 1/100, with correctness one-sided (a nonzero value proves non-identity, zeros give only probability).` |
| 1429 | `c60874ac` | `Rule` | `Identity testing by univariate substitution (Kronecker)` | `replace x_i by x**(D**i) and check a single univariate identity by evaluation at a random point; false positive probability <= D**v*d/abs(S) larger than the multivariate version, so used only when v is small.` |
| 1430 | `caac9b30` | `Rule` | `Freivalds-type verification of products` | `check A*B = C for polynomials or matrices by comparing A(r)B(r) with C(r) at a random r in O(n) after the evaluations, error probability d/abs(S); for integer products compare residues modulo a random prime for a 1/prime-length false-positive rate.` |
| 1431 | `18356445` | `Rule` | `Derandomisation and hitting sets` | `explicit hitting sets of size (nd)**O(log log n) are known for depth-3 circuits, with polynomial size for sparse polynomials (Klivans-Spielman), but deterministic identity testing for general circuits remains open; in practice use random evaluation.` |
| 1432 | `3da59433` | `Rule` | `Verification by numerical evaluation of expansion identities` | `test expand(A) = B at 10 random complex points of modulus near 1 and compare to tolerance 1e3*eps*(sum of absolute term values); this is the same test as Schwartz-Zippel with an explicit rounding model.` |


#### P07.C20 Black-box polynomial arithmetic  (leaves 1433..1436, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1433 | `5000797f` | `Rule` | `Black-box factorisation (Kaltofen-Trager)` | `factor a multivariate polynomial given by an evaluation program by evaluating on a random line, factoring the resulting univariate, and lifting by Hensel on the black box; cost polynomial in degree and evaluation time, output factors also as black boxes, useful when expansion is infeasible.` |
| 1434 | `e4cfee50` | `Rule` | `Straight-line program (SLP) arithmetic` | `represent a product of k polynomials as a circuit of size O(k) and evaluate or differentiate it with automatic differentiation in O(size); degree and zero tests probabilistic; lowers memory from exponential to linear for factored forms.` |
| 1435 | `831c93d9` | `Rule` | `Gradient and determinant circuits` | `the determinant of a symbolic n by n matrix as an SLP of size O(n**3) (Gaussian elimination without division via Berkowitz O(n**4)) avoids expanding the n! terms; evaluation modulo primes gives the polynomial by interpolation if needed.` |
| 1436 | `be576639` | `Rule` | `Black-box sparse interpolation with early termination` | `stop when the recovered polynomial is stable under an extra random evaluation (Kaltofen-Lee), with the cost O(t) evaluations for t terms and error probability bounded by Schwartz-Zippel; unknown term bound handled by doubling.` |


#### P07.C21 Univariate polynomial arithmetic constants  (leaves 1437..1441, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1437 | `557e75c8` | `Rule` | `Newton division and series inversion` | `1/f mod x**n by g <- g*(2 - f*g) with precision doubling costs about 3 M(n) (2 M(n) with the middle-product trick); division with remainder costs about 5 M(n) in the naive Newton form and 3 M(n) with the fast reciprocal and TFT.` |
| 1438 | `df01500a` | `Rule` | `Half-gcd (Knuth-Schonhage-Moenck) for polynomial gcd` | `O(M(n) log n) with a large constant (about 8 to 12 M(n) log n); the break-even with Euclid O(n**2) is at degree 300 to 1000 over GF(p), the Euclidean algorithm is faster below that.` |
| 1439 | `a1516844` | `Rule` | `Subproduct tree interpolation and evaluation cost` | `product tree 0.5*M(n) log n, evaluation 1.5 M(n) log n plus tree inversion, interpolation 2.5 M(n) log n; for n = 10**5 over a 64-bit field the total is a few seconds in FLINT.` |
| 1440 | `00131cf9` | `Rule` | `Taylor shift p(x + a)` | `the shift by a constant costs O(M(n)) via one convolution (Aho-Steiglitz-Ullman) for characteristic above n or O(n**2) by Horner-like synthetic division; in floating point the convolution form is unstable if abs(a) is large relative to the root scale (factor growth abs(a)**n).` |
| 1441 | `8b87a62a` | `Rule` | `Composition p(g(x)) mod x**n` | `Brent-Kung in O(n**(w+1)/2 ) ops, Kinoshita-Li in O(M(n) log n) (2024) for power series composition over any field of large characteristic, practical for n above about 100; the fast composition is the engine of modular factoring.` |


#### P07.C22 Ostrowski, Newton polygon and irreducibility screening  (leaves 1442..1451, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1442 | `1f2668c2` | `Rule` | `Eisenstein, Perron and Cohn criteria` | `Eisenstein at prime p (p divides a_0..a_{n-1}, not a_n, p**2 does not divide a_0) proves irreducibility in O(n) operations; Perron for dominant coefficient abs(a_{n-1}) > 1 + sum of other abs values; Cohn for a prime digit expansion of f(10); any fail leaves the question open, not a proof of reducibility.` |
| 1443 | `b8eaf1d6` | `Rule` | `Descartes, Sturm and Budan for real factor counting` | `Sturm sequence gives the exact number of real roots in an interval in O(n**2) bit-size-linear operations; certifies the number of real linear factors before numeric root finding; the real-root isolation (continued fractions) costs O~(n**4 tau).` |
| 1444 | `1b1e7a4d` | `Rule` | `Cyclotomic factor detection` | `test whether f has cyclotomic factors by checking f(w) at roots of unity of order dividing phi-bounded sets (Beukers-Smyth) in O(n**2) before general factoring; for symmetric (reciprocal) polynomials the Kronecker criterion (all roots on the unit circle with integer coefficients) implies a product of cyclotomic polynomials.` |
| 1445 | `3c20dd71` | `Rule` | `Cantor-Zassenhaus failure cases` | `for q = 2**k the quadratic-character trick needs the trace polynomial T(a) = a + a**2 + ... + a**(2**(k*d-1)); for characteristic 2 using the odd q formula gives gcd 1 always (no splits), a defect that is diagnosed by observing all gcds trivial after 30 trials.` |
| 1446 | `fe1b39d2` | `Rule` | `Berlekamp failure` | `the nullspace of Q - I counts distinct irreducible factors only if f is squarefree; otherwise the count is of the radical, and the multiplicity is lost; diagnostic is gcd(f, f') of positive degree.` |
| 1447 | `be7681b3` | `Rule` | `Hensel lift failure at bad primes` | `the lift requires gcd(f_mod_p) = 1 for the modular factors (squarefree image) and lc not divisible by p; if p divides the discriminant the lift does not exist, diagnosed by a failing Bezout coefficient computation (extended Euclid returns non-unit gcd).` |
| 1448 | `e4bee214` | `Rule` | `LLL cost and parameters in recombination` | `reduce a lattice of dimension r + c with entries about 2**(precision bits) using LLL parameter delta = 0.99 and floating point Gram-Schmidt (L2 or fplll with double precision for dimension below ~160), cost O(d**4 log B) in the worst case, small in practice since the matrix is nearly reduced; precision grows until the short vectors are consistent.` |
| 1449 | `b6944633` | `Rule` | `Coppersmith and LLL-based approximate root recovery` | `use LLL to find the integer relation among powers of an approximate algebraic number (PSLQ, Ferguson-Bailey) when the minimal polynomial is wanted from floating values, requiring digits about n*log10 of the height; alternative is the algdep method with the same precision law.` |
| 1450 | `6d68bf81` | `Rule` | `PSLQ and LLL for hidden integer factors` | `recognise the exact factor coefficients from approximate numerical factors by integer relation detection; the number of digits needed is about (degree + 1) times the digits of the maximum integer coefficient; failure appears as a relation with huge coefficients (above 10**(digits/(n+1))).` |
| 1451 | `ccda5a31` | `Rule` | `Resultants and discriminants as factor tests` | `discriminant zero iff repeated factor, resultant zero iff common factor; computed by modular methods and CRT in O~(n**2) bit operations; for numerical coefficients the singular values of the Sylvester matrix replace zero tests.` |


#### P07.C23 Expansions in alternative representations  (leaves 1452..1458, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1452 | `cf3dd3ec` | `Rule` | `Newton polytope and Minkowski sum` | `the Newton polytope of a product is the Minkowski sum of the factors' polytopes, so the maximal term count and support of a product or the necessary shape of factors can be known before expansion; for v=2 the Minkowski sum costs O(m + n) via edge merging.` |
| 1453 | `07cab41d` | `Rule` | `Support prediction for expansion` | `the product of polynomials with m and n terms has between max(m, n) and mn terms; the actual count is estimated by sampling (hash a random subset of pair sums) with relative error O(1/sqrt(samples)) to choose the sparse or dense multiplication method.` |
| 1454 | `340dca24` | `Rule` | `Modular expansion with CRT for integer coefficients` | `compute the product mod several word-size primes using FFT, reconstruct each coefficient by CRT in O(M(b) log b) per coefficient; cost nearly linear in the output bit size, memory bounded by one prime image at a time.` |
| 1455 | `92e6594c` | `Rule` | `Rational function expansion by series` | `expand f = p/q as a Laurent or Taylor series by Newton iteration for 1/q in O(M(n)) and truncate at precision; asymptotic coefficient information from the dominant singularities via the root of q of smallest modulus.` |
| 1456 | `93ec34b1` | `Rule` | `Exact versus floating powers (x + y)**n` | `for large n the coefficient binomial(n, k) has size up to 2**n; floating computation overflows near n = 1030 in double so use log-gamma form or the ratio recurrence c_{k+1} = c_k*(n - k)/(k + 1) in scaled mantissas.` |
| 1457 | `50b8db8b` | `Rule` | `Expansion of products of cyclotomic and q-Pochhammer factors` | `prod (1 - q**k) expansions use Euler pentagonal recurrence in O(N**1.5) for N terms, versus O(N**2) naive; Jacobi triple product identities give sparse expansions for theta-type products.` |
| 1458 | `06555cc5` | `Rule` | `Sparse Prony-type recovery of the expansion from limited coefficient data` | `if a polynomial has only t terms, 2t samples on a geometric progression determine it exactly (Ben-Or-Tiwari), numerically conditioned like the Vandermonde matrix of the monomial values, so use nodes of modulus 1 and t up to about 30 in double precision.` |


#### P07.C24 Number-theoretic and symbolic fallbacks  (leaves 1459..1463, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1459 | `35428994` | `Rule` | `Zippel's gcd (modular sparse gcd)` | `compute gcd of multivariate polynomials by interpolating the images at random points with the sparse structure learned from the first image; expected cost linear in the number of terms of the gcd times degree; failure when evaluation points give a larger gcd (detect by degree check).` |
| 1460 | `29c19171` | `Rule` | `Brown's modular gcd and Encarnacion` | `gcd of integer polynomials via modular images, rational reconstruction for the Euclidean coefficient ratios in Q[x]; cost O(n**2 (n + b)) classical, which is much cheaper than the PRS with intermediate swell for degree above 15.` |
| 1461 | `5769e568` | `Rule` | `Heuristic gcd (GCDHEU)` | `evaluate the polynomials at a large integer point, take the integer gcd, and read the polynomial from the base-xi representation; fast when the answer has small coefficients, fails when xi is too small to avoid carries (detected by the division test) and retries with larger xi.` |
| 1462 | `9edb3b9e` | `Rule` | `Factoring integers as a subroutine of polynomial factoring` | `factoring the content or the leading coefficient requires integer factorisation (ECM, quadratic sieve, number field sieve), for numbers up to 60 digits ECM is enough and beyond 100 digits GNFS dominates with cost L_n[1/3, (64/9)**(1/3)]; polynomial factoring avoids this except in the leading coefficient problem.` |
| 1463 | `18b710a8` | `Rule` | `Radical and cyclotomic towers` | `factoring over a cyclotomic field Q(w_n) reduces to norms of degree n*phi(n); use fixed-field subfield towers and Trager's method per level; cost doubling degree each level, so for n above 50 prefer the finite field and lifting approach.` |


#### P07.C25 Diagnostics and comparison  (leaves 1464..1470, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1464 | `d51b6207` | `Rule` | `Two-method check for a factorisation` | `multiply the factors out in a different order and compare to the input at 5 random evaluation points modulo a large prime (Schwartz-Zippel) and by exact expansion if the size is moderate; an accepted factorisation also needs irreducibility proofs of each factor (Rabin or Ben-Or), which are separate certificates.` |
| 1465 | `849034ab` | `Rule` | `Failure table for factor-expand fallbacks: Zassenhaus with r above 20 modular factors` | `exponential, use van Hoeij; Berlekamp with q above 1e4 -> O(q) loop, use Cantor-Zassenhaus; FFT multiplication with 53-bit mantissas and n above 2**20 and b=20 bits -> wrong coefficients, reduce b to 15; heaps for dense input -> O(mn log m) slower than FFT; Kronecker substitution with s too small -> carries corrupt neighbours.` |
| 1466 | `e84dac66` | `Rule` | `Cost summary for the main operations at degree n` | `schoolbook n**2, Karatsuba n**1.585, Toom-3 n**1.465, FFT or NTT n log n, remainder tree evaluation M(n) log n, DDF n**1.815 log q, Berlekamp n**3, Cantor-Zassenhaus M(n) log n log q, van Hoeij factoring dominated by lifting M(n) log n times the bound and LLL of dimension r + 20.` |
| 1467 | `bf0fe697` | `Rule` | `Selection by size table` | `below 20 terms use schoolbook and generic heaps; 20 to 500 coefficients use Karatsuba or Toom; above 500 coefficients FFT or NTT; above 10**5 coefficients use three-prime NTT with cache-blocking and multi-threading; above 10**8 bits integers Schonhage-Strassen or NTT with out-of-core support.` |
| 1468 | `ba9eb219` | `Rule` | `Test problems for factor and expand software` | `Swinnerton-Dyer polynomial of degree 32, Wilkinson polynomial prod (x - k) for k up to 20, x**n - 1 for n = 1000, Chebyshev T_100, a product of 30 random sparse trivariate polynomials, and (1 + x + y + z)**200 for expansion; report time, memory, residual and irreducibility certificates.` |
| 1469 | `9e91d94b` | `Rule` | `Heuristics for stopping` | `factoring over Z stops lifting when the product of the candidate lifted factors divides f exactly (trial division, early termination) even before reaching the Mignotte bound, typically halving lifting cost for random input; failure appears as a non-exact division and triggers further lifting.` |
| 1470 | `c2d1beab` | `Rule` | `Comparison of factor and root approaches` | `factoring over Z gives exact irreducible factors in polynomial time and must be preferred for rational output; numerical roots give linear factors over C in O(n**2) but with condition limited accuracy; use root finding only for numerical output or when exact factoring is too costly (degree above 3000 with large coefficients).` |


#### P07.C26 More specialised kernels and bounds  (leaves 1471..1486, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1471 | `0da21105` | `Rule` | `Lattice bound on LLL recombination success` | `the traces of true factors give a 0-1 relation lattice of rank equal to the number of true factors; stop when the short vector count stabilises and the reduced basis vectors have norm at most sqrt(r) ; sufficient lifting precision is about r*log(p) bits above the trace bound n*B.` |
| 1472 | `04bef6a5` | `Rule` | `Zassenhaus modular factor combination with early abort` | `test subsets by size, checking first the constant term (lc * a_0 mod p**k divides lc*a_0 over Z) before the full division; reduces average trial cost by 50 to 100 times for r between 8 and 15.` |
| 1473 | `2bd1a811` | `Rule` | `Multiplicative complexity of small products` | `3x3 polynomial product needs 5 multiplications (Toom-3) and 2x2 needs 3 (Karatsuba); the Winograd bound 2n-1 multiplications for degree n-1 products over fields with at least 2n-2 elements, with the cost shifted to additions; relevant for hardware kernels.` |
| 1474 | `e3f6a94f` | `Rule` | `Karatsuba floating-point stability` | `the Karatsuba product is stable only in a normwise sense; relative error componentwise can be O(n**0.585) times larger than schoolbook when coefficients vary widely in magnitude (Higham), so scale or use schoolbook for unbalanced coefficients.` |
| 1475 | `6868e6f4` | `Rule` | `FFT-based product accuracy with unbalanced coefficients` | `the error bound is norm-wise, so coefficients with magnitudes 1e-10 relative to the maximum come out with absolute error eps*norm, not relative; to fix, split into scales (blockwise or exponent-bucketed FFT, Ozaki-like) with cost proportional to the number of scales.` |
| 1476 | `aa91c2dd` | `Rule` | `Ozaki-style error-free splitting for polynomial products` | `split each polynomial into slices with few mantissa bits such that all partial products are exact in double, compute slice products by FFT without rounding error and add the results exactly; cost O(s**2) FFTs for s slices, exact result given sufficient slices.` |
| 1477 | `6e69a24d` | `Rule` | `Polynomial interpolation of the expansion from evaluations (dense)` | `to recover a degree-d product from d + 1 evaluations at roots of unity costs O(d log d) with the FFT, the same as direct multiplication, so use the evaluation route when the factors are only available as black boxes or in factored product form.` |
| 1478 | `0983606a` | `Rule` | `Division-free determinant expansion (Berkowitz, Bareiss)` | `fraction-free elimination with exact division at each step (Bareiss) keeps entries as minors of size at most Hadamard bound, O(n**3) operations on numbers of size O(n log n) bits; the characteristic polynomial by Berkowitz in O(n**4) with no division, parallel O(log**2 n) depth.` |
| 1479 | `14f658a2` | `Rule` | `Recurrence-based expansion of orthogonal polynomial products` | `use the three-term recurrence and linearisation coefficients (Clebsch-Gordan-type) to expand products T_m T_n = (T_{m+n} + T_{abs(m-n)})/2 without a monomial conversion; cost O(mn) and exact, avoiding monomial growth 2**n.` |
| 1480 | `2734b694` | `Rule` | `Groebner-based expansion fallback for ideal membership` | `when factor and expand arise inside ideals, reduce by an F4 or F5 Groebner basis with modular computation (FGLM for change of ordering); complexity exponential in the number of variables in the worst case, with sparse modular implementations solving cases with 10 to 20 variables.` |
| 1481 | `b1ea7106` | `Rule` | `Squarefree and radical computation via Wu-Ritt triangular decomposition` | `when factoring multivariate systems into components use regular chains or characteristic sets with gcd and factoring on univariate steps; cost depends heavily on the order of variables, choose elimination order by degree and sparsity.` |
| 1482 | `de72f446` | `Rule` | `Brent-Kung and fast Frobenius on large p` | `for GF(p) with p near 2**64 compute x**p by square-and-multiply modular exponentiation in 64 steps, then iterate the Frobenius as a linear map via modular composition of x**p with itself; reduces DDF to O(sqrt(n)) compositions of cost M(n) sqrt(n) per step (Kaltofen-Shoup baby-step giant-step).` |
| 1483 | `425efe19` | `Rule` | `Modular composition by Paterson-Stockmeyer for Frobenius` | `g(h) mod f for deg n costs O(sqrt(n)) full products plus n**(w+1)/2 scalar ops with w the matrix exponent (w about 2.37 theoretical, 3 practical), giving about 5 to 10 times speedups over naive Horner composition at n = 5000.` |
| 1484 | `fd9f9419` | `Rule` | `Gao-Mateer additive FFT` | `polynomial multiplication over GF(2**m) in O(n log**1.585 n) (original) or n log n (Lin-Chung-Han, 2014) with no roots of unity, bit-packed carry-less products as base cases; the engine of fast factoring in characteristic 2.` |
| 1485 | `e2b5ab22` | `Rule` | `Cantor and von zur Gathen-Gerhard FFT over GF(2)` | `multiplication of GF(2)[x] polynomials of degree 10**7 in under a second with carry-less multiplication and Karatsuba-in-hardware (PCLMUL, 128-bit), reducing the DDF step to near memory-bandwidth speed.` |
| 1486 | `a3a46874` | `Rule` | `Wiedemann and block Lanczos in sparse linear algebra for factor and expand` | `when the Berlekamp matrix (or an NFS matrix) is sparse, use Wiedemann in O(n * nnz) with Berlekamp-Massey for the minimal polynomial; block versions over GF(2) use machine words and parallelise.` |


# 17. REGENERATION
Rebuild `.vfex` from `factor-expand.md` whenever the embedded SHA-256 (§16.3) changes.
