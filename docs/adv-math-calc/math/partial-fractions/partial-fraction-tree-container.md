# PARTIAL FRACTION TREE CONTAINER — `PartialFractionTree` (`$std::tree::partial_fraction`) : A FROZEN, ASYNC-ACCESSIBLE RATIONAL & MEROMORPHIC DECOMPOSITION TREE OVER `partial-fractions.md`

- **NOTE**: New **sub-namespace member** `$std::tree::partial_fraction` of the **`std-graph-tree`** package (`$default` scope), shared upstream by `$std::tree::integral`, `$std::tree::inv_laplace`, `$std::tree::inv_z_transform`, and `$std::tree::fourier`.
- **NOTE**: Its leaves are **exactly the 982 entries** of [`partial-fractions.md`](./partial-fractions.md) (617 table rows + 365 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a rational, meromorphic, matrix-resolvent, or multivariate fraction `P/Q`, what is its canonical partial fraction decomposition over `R`, `C`, `F_q[x]`, `Z/Q`, `s`, `z**(-1)`, or `w`?"*

```mermaid
flowchart LR
    CAT["partial-fractions.md<br/>(982 entries)"] --> BLD["PFETreeBuilder"] --> VPFE[".vpfe (mmap, CRC32C)"] --> TREE["PartialFractionTree"] --> CONSUMERS["Integral / InvLaplace / InvZ / MatrixResolvent"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **7 Parts**, **50 Chapters**, **83 Groups**, **982 Leaves** (365 rules + 617 rows), **141 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **17156 B (~16.8 KiB)**; Cold (Tier 4) = 16N: 15712 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: PFEKind : u8 { StructuralRule = 0, DistinctLinear = 1, RepeatedLinear = 2, IrreducibleQuad = 3, ImproperDiv = 4, MittagLeffler = 5, MatrixResolvent = 6, MultivariateLeinartas = 7, FiniteFieldOrZ = 8 }
$struct: PFELeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: PFEBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: PFELeafCold { u32 expr_str_off; u32 pfe_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, HEAVISIDE/HERMITE EMISSION & `.vpfe` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`PFEEpochGuard`); `.vpfe` magic `"VPFE"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8197..E8204`)
```vetra
$struct: $state_pfetree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_pfetree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_pfetree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_pfetree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_pfetree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_pfetree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_pfetree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "pfe_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pfetree_empty;
    $transition: ($from <- &$state_pfetree_empty,          $to <- &$state_pfetree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_pfetree_ingesting; }
    $transition: ($from <- &$state_pfetree_ingesting,      $to <- &$state_pfetree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_pfetree_canonicalizing; }
    $transition: ($from <- &$state_pfetree_canonicalizing, $to <- &$state_pfetree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_pfetree_phf_building; }
    $transition: ($from <- &$state_pfetree_phf_building,   $to <- &$state_pfetree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_pfetree_frozen_ready; }
    $transition: ($from <- &$state_pfetree_empty,          $to <- &$state_pfetree_mmap_readonly,  $guard <- (vpfe_opened == true))            { $current_state <- &$state_pfetree_mmap_readonly; }
    $transition: ($from <- &$state_pfetree_mmap_readonly,  $to <- &$state_pfetree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_pfetree_corrupted; }
}
$struct: PFERuleNotFound        { u32 code <- 8197u; str error_id <- "E8197"; str head; str message; }
$struct: PFEZeroDenominator     { u32 code <- 8198u; str error_id <- "E8198"; u32 leaf; str message; }
$struct: PFECatalogCorruptError { u32 code <- 8204u; str error_id <- "E8204"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, PFEKind },
    $struct: { PFELeafHot, PFEBranchRecord, PFELeafCold,
               $state_pfetree_empty, $state_pfetree_ingesting, $state_pfetree_canonicalizing, $state_pfetree_phf_building, $state_pfetree_frozen_ready, $state_pfetree_mmap_readonly, $state_pfetree_corrupted,
               PFERuleNotFound, PFEZeroDenominator, PFECatalogCorruptError },
    $stmac:  { pfe_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`integrals.md`](../integral/integrals.md), [`inv-laplace-transforms.md`](../inv-laplacian/inv-laplace-transforms.md), [`inv-z-transforms.md`](../inv-z-transform/inv-z-transforms.md), [`partial-fractions.md`](./partial-fractions.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (Univariate over R, C, PIDs)** | 0 | 39 | 39 |
| P01.C01 | Core PFE Rules | 0 | 10 | 10 |
| P01.C02 | Partial Fraction Expansion Table | 10 | 39 | 29 |
| **P02** | **DOMAIN-SPECIFIC PARTIAL FRACTIONS (INTEGRAL, LAPLACE, Z, FOURIER)** | 39 | 50 | 11 |
| P02.C01 | Domain PFE Rules | 39 | 43 | 4 |
| P02.C02 | Domain PFE Table | 43 | 50 | 7 |
| **P03** | **MEROMORPHIC, MATRIX, MULTIVARIATE, AND NUMBER-THEORETIC PFE** | 50 | 69 | 19 |
| P03.C01 | Advanced PFE Rules | 50 | 56 | 6 |
| P03.C02 | Meromorphic, Matrix, and Discrete PFE Table | 56 | 69 | 13 |
| **P04** | **PARTIAL FRACTIONS: EXISTENCE, UNIQUENESS, AND THE FULL RULE SET** | 69 | 378 | 309 |
| P04.C01 | Foundations and Decomposition Rules | 69 | 114 | 45 |
| P04.C02 | Distinct Real Linear Factors: Parametric Families | 114 | 169 | 55 |
| P04.C03 | Repeated Linear Factors: Parametric Families | 169 | 204 | 35 |
| P04.C04 | Irreducible Quadratics over R and Complex Factors | 204 | 223 | 19 |
| P04.C05 | Worked Decompositions with Integer Data | 223 | 317 | 94 |
| P04.C06 | Roots of Unity, Cyclotomic and Binomial Denominators | 317 | 348 | 31 |
| P04.C07 | Mittag-Leffler Expansions of Meromorphic Functions | 348 | 378 | 30 |
| **P05** | **INTEGRATION OF RATIONAL FUNCTIONS** | 378 | 510 | 132 |
| P05.C01 | Integration Algorithms and Rules | 378 | 401 | 23 |
| P05.C02 | Antiderivatives of Elementary Rational Functions | 401 | 470 | 69 |
| P05.C03 | Definite Integrals of Rational Functions | 470 | 510 | 40 |
| **P06** | **PARTIAL FRACTIONS IN TRANSFORMS, GENERATING FUNCTIONS, AND RECURRENCES** | 510 | 776 | 266 |
| P06.C01 | Inverse Laplace Transform by Partial Fractions | 510 | 559 | 49 |
| P06.C02 | Inverse Z-Transform by Partial Fractions | 559 | 591 | 32 |
| P06.C03 | Generating Functions and Linear Recurrences | 591 | 655 | 64 |
| P06.C04 | Pade Approximants and Continued Fractions | 655 | 681 | 26 |
| P06.C05 | More Standard Families Decomposed by the Algorithm | 681 | 725 | 44 |
| P06.C06 | Residue and Contour Link | 725 | 736 | 11 |
| P06.C07 | Algorithms and Symbolic Computation | 736 | 749 | 13 |
| P06.C08 | Partial Fractions over Fields and Rings | 749 | 761 | 12 |
| P06.C09 | Multivariate and Parametric Partial Fractions | 761 | 776 | 15 |
| **P07** | **NUMERICAL CONDITIONING, SIGNAL PROCESSING, AND MACHINE LEARNING USES** | 776 | 982 | 206 |
| P07.C01 | Numerical Conditioning and Stable Evaluation | 776 | 789 | 13 |
| P07.C02 | Signal Processing and Control | 789 | 806 | 17 |
| P07.C03 | Rational Approximation, Resolvents, and Learning | 806 | 829 | 23 |
| P07.C04 | Diagnosis for partial fraction fallbacks | 829 | 834 | 5 |
| P07.C05 | Numerical denominator roots (simple roots) | 834 | 848 | 14 |
| P07.C06 | Clustered and multiple roots | 848 | 856 | 8 |
| P07.C07 | Residue evaluation without the factored form | 856 | 864 | 8 |
| P07.C08 | Rational and barycentric approximation (when no closed partial fraction exists) | 864 | 875 | 11 |
| P07.C09 | Structured linear solves for coefficients | 875 | 882 | 7 |
| P07.C10 | Reduction without full factoring | 882 | 892 | 10 |
| P07.C11 | Sparse and very high-degree rational functions | 892 | 896 | 4 |
| P07.C12 | Inverse Laplace and Z transforms | 896 | 905 | 9 |
| P07.C13 | Validated and certified computation | 905 | 911 | 6 |
| P07.C14 | Rational Krylov and model reduction when the denominator is huge | 911 | 915 | 4 |
| P07.C15 | Mittag-Leffler and meromorphic fallbacks | 915 | 920 | 5 |
| P07.C16 | Polynomial-part, scaling and precision control | 920 | 925 | 5 |
| P07.C17 | Partial fractions over finite fields and rings in modular fallback | 925 | 929 | 4 |
| P07.C18 | Multi-dimensional and parametric fallbacks | 929 | 934 | 5 |
| P07.C19 | Numerical stability of integration and special uses | 934 | 939 | 5 |
| P07.C20 | Fourier-Pade and rational Chebyshev tools | 939 | 944 | 5 |
| P07.C21 | Exponential-sum and sum-of-poles fits | 944 | 948 | 4 |
| P07.C22 | Eigenvalue-based decomposition of linear recurrences | 948 | 951 | 3 |
| P07.C23 | Diagnostics and comparison | 951 | 957 | 6 |
| P07.C24 | Higher-level reformulations of PF | 957 | 963 | 6 |
| P07.C25 | Additional high-performance variants and thresholds | 963 | 982 | 19 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `partial-fractions.md`, 1185 lines, SHA-256 `7e4297d7d6b31ada4d2a4ad743d2c133deac54b51a83f3af3594e1a70afc8085` |
| Table rows parsed | 617 |
| Rule lines parsed | 365 |
| **Leaves emitted below** | **982** |
| Source pipe-lines accounted for | 696 = 617 rows + 365 rule rows + 18 header rows + 18 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 982 of 982 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (Univariate over R, C, PIDs)  (leaves 0..38)


#### P01.C01 Core PFE Rules  (leaves 0..9, 10 leaves)

> Scope: Exhaustive Partial Fraction Expansion (PFE) catalog over R, C, Q, F_q[x], Z, Laplace s-domain, Z-transform, Fourier w-domain, meromorphic Mittag-Leffler series, matrix resolvents, and multivariate Leinartas decompositions: existence and uniqueness theorems, every decomposition case (distinct, repeated, irreducible quadratic, mixed, improper, complex factors), every method (equate coefficients, Heaviside, derivative/residue, limit, Lagrange/Hermite, Bezout, Horner), parametric and numeric worked families, roots-of-unity and cyclotomic denominators, Mittag-Leffler pole expansions of trigonometric, hyperbolic, Gamma and digamma functions, integration of rational functions (Hermite-Ostrogradsky, Rothstein-Trager, Lazard-Rioboo-Trager, Bronstein) with antiderivatives and definite integrals, inverse Laplace and inverse Z-transforms, generating functions and linear recurrences, Pade approximants and continued fractions, residue and contour links, symbolic algorithms, finite-field and multivariate decompositions, numerical conditioning, and signal/control/machine-learning uses (transfer functions, Foster/Cauer, AAA, Loewner, vector fitting, resolvents, state-space models).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `ecb7e47c` | `Rule` | `Euclidean Polynomial Division (Improper -> Proper): deg(P) >= deg(Q)` | `P(x)/Q(x) = S(x) + R(x)/Q(x), with deg(R) < deg(Q)` |
| 1 | `972009fa` | `Rule` | `Existence & Uniqueness (PID / UFD): Q(x) = c * prod_i Q_i(x)**m_i (coprime irreducibles)` | `unique R(x)/Q(x) = sum_i sum_(j=1..m_i) A_(ij)(x) / Q_i(x)**j, deg(A_(ij)) < deg(Q_i)` |
| 2 | `7b606213` | `Rule` | `Heaviside Cover-Up Rule (Simple Pole r)` | `A_r = R(r) / Q'(r) = lim_(x->r) (x - r) * R(x) / Q(x)` |
| 3 | `83550e69` | `Rule` | `Repeated Linear Pole Rule (order m at r)` | `A_j = (1 / (m - j)!) * d**(m-j)/dx**(m-j) [ (x - r)**m * R(x) / Q(x) ] \|_(x=r) for j = 1..m` |
| 4 | `7b56b4cd` | `Rule` | `Irreducible Quadratic Rule (over R): (x**2 + p*x + q)**m` | `sum_(j=1..m) (B_j*x + C_j) / (x**2 + p*x + q)**j, p**2 - 4*q < 0` |
| 5 | `f804773b` | `Rule` | `Complex-to-Real Pairing: A/(x - (a + i*b)) + A*/(x - (a - i*b))` | `(2*Re(A)*(x - a) - 2*Im(A)*b) / ((x - a)**2 + b**2)` |
| 6 | `73d227d3` | `Rule` | `Symmetric / Lagrange Interpolation PFE: deg(P) < n, distinct r_1..r_n` | `P(x)/prod(x - r_i) = sum_(i=1..n) (P(r_i) / prod_(j!=i)(r_i - r_j)) / (x - r_i)` |
| 7 | `28f6693e` | `Rule` | `Logarithmic Derivative PFE: Q'(x) / Q(x)` | `sum_i m_i / (x - r_i) (exact over C)` |
| 8 | `cdd417b6` | `Rule` | `Clearing Denominators (Undetermined Coefficients)` | `equate R(x) = sum A_ij(x) * (Q(x) / Q_i(x)**j) and solve linear system in coefficients` |
| 9 | `ae704739` | `Rule` | `Bezout Coprime Splitting: gcd(U, V) = 1` | `S*U + T*V = 1 -> 1/(U*V) = T/U + S/V` |


#### P01.C02 Partial Fraction Expansion Table  (leaves 10..38, 29 leaves)

| ord | key | kind | expression | partial fraction expansion |
|---:|:---|:---|:---|:---|
| | | | **Distinct linear factors** | |
| 10 | `22602083` | `Row` | `1 / ((x - a)*(x - b)) (a != b)` | `1/(a - b) * (1/(x - a) - 1/(x - b))` |
| 11 | `21ece949` | `Row` | `(p*x + q) / ((x - a)*(x - b)) (a != b)` | `((p*a + q)/(a - b))/(x - a) + ((p*b + q)/(b - a))/(x - b)` |
| 12 | `fa6a08f2` | `Row` | `1 / (x**2 - a**2)` | `(1/(2*a)) * (1/(x - a) - 1/(x + a))` |
| 13 | `25d8306d` | `Row` | `x / (x**2 - a**2)` | `(1/2) * (1/(x - a) + 1/(x + a))` |
| 14 | `8a521cbc` | `Row` | `1 / ((x - a)*(x - b)*(x - c))` | `1/((a-b)*(a-c)*(x-a)) + 1/((b-a)*(b-c)*(x-b)) + 1/((c-a)*(c-b)*(x-c))` |
| 15 | `dc2d6f17` | `Row` | `1 / (x * (x + a))` | `(1/a) * (1/x - 1/(x + a))` |
| 16 | `f1e56329` | `Row` | `1 / (x * (x**2 - a**2))` | `-1/(a**2*x) + 1/(2*a**2*(x - a)) + 1/(2*a**2*(x + a))` |
| | | | **Repeated linear factors** | |
| 17 | `6bcdec27` | `Row` | `1 / (x * (x - a)**2)` | `1/(a**2*x) - 1/(a**2*(x - a)) + 1/(a*(x - a)**2)` |
| 18 | `e2e5bbf1` | `Row` | `x / (x - a)**2` | `1/(x - a) + a/(x - a)**2` |
| 19 | `5df9eb26` | `Row` | `x**2 / (x - a)**3` | `1/(x - a) + 2*a/(x - a)**2 + a**2/(x - a)**3` |
| 20 | `29f7c79f` | `Row` | `1 / ((x - a)**2 * (x - b)**2)` | `1/(a-b)**2 * (1/(x-a)**2 + 1/(x-b)**2) - 2/(a-b)**3 * (1/(x-a) - 1/(x-b))` |
| 21 | `0d0efaff` | `Row` | `(x + c) / ((x - a)*(x - b)**2)` | `(a+c)/((a-b)**2*(x-a)) - (a+c)/((a-b)**2*(x-b)) + (b+c)/((b-a)*(x-b)**2)` |
| 22 | `1fae516e` | `Row` | `P(x) / (x - r)**m (Taylor shift)` | `sum_(k=0..deg P) (P^(k)(r) / k!) / (x - r)**(m - k)` |
| | | | **Irreducible quadratics over R and complex splitting over C** | |
| 23 | `8776ae02` | `Row` | `1 / (x**2 + a**2) (over C)` | `1/(2*i*a) * (1/(x - i*a) - 1/(x + i*a))` |
| 24 | `20d7ffe3` | `Row` | `x / (x**2 + a**2) (over C)` | `(1/2) * (1/(x - i*a) + 1/(x + i*a))` |
| 25 | `6e5ad7af` | `Row` | `1 / (x * (x**2 + a**2))` | `1/(a**2*x) - x/(a**2*(x**2 + a**2))` |
| 26 | `09b88d35` | `Row` | `1 / ((x - r)*(x**2 + a**2))` | `1/((r**2+a**2)*(x - r)) - (x + r)/((r**2+a**2)*(x**2 + a**2))` |
| 27 | `a238ff1d` | `Row` | `1 / ((x**2 + a**2)*(x**2 + b**2)) (a != b)` | `1/(b**2 - a**2) * (1/(x**2 + a**2) - 1/(x**2 + b**2))` |
| 28 | `728049d0` | `Row` | `1 / (x**4 + a**4) (Sophie Germain over R)` | `(1/(2*sqrt(2)*a**3)) * ((x + a*sqrt(2))/(x**2 + sqrt(2)*a*x + a**2) - (x - a*sqrt(2))/(x**2 - sqrt(2)*a*x + a**2))` |
| 29 | `0989518c` | `Row` | `1 / (x**3 - a**3)` | `1/(3*a**2*(x - a)) - (x + 2*a)/(3*a**2*(x**2 + a*x + a**2))` |
| 30 | `c603af22` | `Row` | `1 / (x**3 + a**3)` | `1/(3*a**2*(x + a)) - (x - 2*a)/(3*a**2*(x**2 - a*x + a**2))` |
| 31 | `c315eb3e` | `Row` | `1 / (x**4 - a**4)` | `1/(4*a**3)*(1/(x-a) - 1/(x+a)) - 1/(2*a**2*(x**2 + a**2))` |
| 32 | `9666c2ad` | `Row` | `1 / (x**n - 1) (over C, omega = e**(2*pi*i/n))` | `(1/n) * sum_(k=0..n-1) omega**k / (x - omega**k)` |
| 33 | `ddd35c44` | `Row` | `1 / (x**n + 1) (over C, zeta_k = e**(i*pi*(2k+1)/n))` | `-(1/n) * sum_(k=0..n-1) zeta_k / (x - zeta_k)` |
| | | | **Repeated irreducible quadratics & improper rationals** | |
| 34 | `c37cb293` | `Row` | `x**2 / (x**2 + a**2)**2` | `1/(x**2 + a**2) - a**2/(x**2 + a**2)**2` |
| 35 | `ad9f2d35` | `Row` | `1 / (x * (x**2 + a**2)**2)` | `1/(a**4*x) - x/(a**4*(x**2 + a**2)) - x/(a**2*(x**2 + a**2)**2)` |
| 36 | `c8a2010d` | `Row` | `(x**2 + 1) / (x - 1) (improper)` | `x + 1 + 2/(x - 1)` |
| 37 | `56daa677` | `Row` | `x**3 / (x**2 + a**2) (improper)` | `x - a**2*x / (x**2 + a**2)` |
| 38 | `86f10f4a` | `Row` | `x**n / (x - a) (improper)` | `sum_(k=0..n-1) a**k * x**(n-1-k) + a**n / (x - a)` |


### Part P02 — DOMAIN-SPECIFIC PARTIAL FRACTIONS (INTEGRAL, LAPLACE, Z, FOURIER)  (leaves 39..49)


#### P02.C01 Domain PFE Rules  (leaves 39..42, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 39 | `b2db9566` | `Rule` | `Hermite-Ostrogradsky Rational Integration: integral P(x)/Q(x) dx` | `P_1(x)/Q_1(x) + integral P_2(x)/Q_2(x) dx (Q_2 square-free, Q_1 = gcd(Q, Q'))` |
| 40 | `9e9c8bd7` | `Rule` | `Laplace s-Domain PFE: F(s) = sum A_k/(s - p_k) + sum B_kj/(s - p_k)**j + sum (C_l*s + D_l)/((s+a_l)**2 + w_l**2)` | `direct sum of exponentials & damped sinusoids` |
| 41 | `d48693e4` | `Rule` | `Z-Transform z**(-1)-Domain PFE: expand X(z)/z (or X(z) in z**(-1))` | `sum A_k/(1 - p_k*z**(-1)) + sum B_kj/(1 - p_k*z**(-1))**j` |
| 42 | `f9454cd3` | `Rule` | `Fourier / Spectral Factorization PFE: S(w) = N(w**2)/D(w**2)` | `H(i*w)*H(-i*w) with all poles of H in LHP` |


#### P02.C02 Domain PFE Table  (leaves 43..49, 7 leaves)

| ord | key | kind | expression | partial fraction / domain consequence |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 43 | `f7e8c82d` | `Row` | `integral A / (x - r) dx` | `A * ln(\|x - r\|) + C` |
| 44 | `f7e97a33` | `Row` | `integral A / (x - r)**m dx (m >= 2)` | `-A / ((m - 1) * (x - r)**(m - 1)) + C` |
| 45 | `ff8a3c06` | `Row` | `integral (B*x + C) / ((x + a)**2 + b**2) dx` | `(B/2)*ln((x+a)**2 + b**2) + ((C - B*a)/b)*atan((x+a)/b) + C_0` |
| 46 | `b92d6392` | `Row` | `L**(-1){A / (s - r)**m}` | `A * t**(m - 1) / (m - 1)! * e**(r*t) * H(t)` |
| 47 | `18dab126` | `Row` | `L**(-1){(A*s + B) / ((s + a)**2 + w**2)}` | `e**(-a*t) * (A*cos(w*t) + ((B - A*a)/w)*sin(w*t)) * H(t)` |
| 48 | `ee73e6e4` | `Row` | `Z**(-1){A / (1 - p*z**(-1))**k} (\|z\| > \|p\|)` | `A * C(n + k - 1, k - 1) * p**n * u[n]` |
| 49 | `716536cd` | `Row` | `Z**(-1){A / (1 - p*z**(-1))} (\|z\| < \|p\|)` | `-A * p**n * u[-n - 1]` |


### Part P03 — MEROMORPHIC, MATRIX, MULTIVARIATE, AND NUMBER-THEORETIC PFE  (leaves 50..68)


#### P03.C01 Advanced PFE Rules  (leaves 50..55, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 50 | `a0af535e` | `Rule` | `Mittag-Leffler Meromorphic PFE` | `f(z) = f(0) + sum_(n=1..inf) b_n * (1/(z - a_n) + 1/a_n) (simple poles a_n with residues b_n)` |
| 51 | `0b3bd759` | `Rule` | `Matrix Resolvent Spectral PFE: (s*I - A)**(-1)` | `sum_(k=1..r) sum_(j=1..m_k) (A - lambda_k*I)**(j-1) * P_k / (s - lambda_k)**j (P_k = eigenprojections)` |
| 52 | `1dd940aa` | `Rule` | `MIMO LTI Gilbert Modal PFE: H(s) = C*(s*I - A)**(-1)*B + D` | `D + sum_k R_k / (s - lambda_k) (distinct eigenvalues)` |
| 53 | `4c8fc677` | `Rule` | `Leinartas Theorem (Multivariate PFE): P(x) / prod Q_i(x)**m_i` | `sum of fractions whose denominators have algebraically independent zero sets or <= n factors` |
| 54 | `d94a409a` | `Rule` | `Integer / Telescoping PFE: 1 / (n*(n + k))` | `(1/k) * (1/n - 1/(n + k))` |
| 55 | `04dd5df2` | `Rule` | `Finite-Field PFE over F_q[x]` | `same Euclidean + Bezout + formal-derivative structure; multiplicity <= char(F_q) uses Hasse derivatives` |


#### P03.C02 Meromorphic, Matrix, and Discrete PFE Table  (leaves 56..68, 13 leaves)

| ord | key | kind | expression | partial fraction expansion |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 56 | `77332358` | `Row` | `pi * cot(pi*z)` | `1/z + sum_(n=1..inf) 2*z / (z**2 - n**2)` |
| 57 | `fbbffc81` | `Row` | `pi * tan(pi*z)` | `sum_(n=0..inf) 2*z / ((n + 1/2)**2 - z**2)` |
| 58 | `61d2c33d` | `Row` | `pi * csc(pi*z)` | `1/z + sum_(n=1..inf) (-1)**n * 2*z / (z**2 - n**2)` |
| 59 | `9cf86a43` | `Row` | `pi * sec(pi*z)` | `sum_(n=0..inf) (-1)**n * (2*n + 1) / ((n + 1/2)**2 - z**2)` |
| 60 | `86c14caf` | `Row` | `pi**2 / sin(pi*z)**2` | `sum_(n=-inf..inf) 1 / (z - n)**2` |
| 61 | `b91c3618` | `Row` | `coth(z)` | `1/z + sum_(n=1..inf) 2*z / (z**2 + n**2*pi**2)` |
| 62 | `d4944385` | `Row` | `psi(z) + gamma_E (digamma)` | `sum_(n=0..inf) (1/(n + 1) - 1/(z + n))` |
| 63 | `d1fe57df` | `Row` | `1 / (n*(n + 1)) (telescoping)` | `1/n - 1/(n + 1)` |
| 64 | `62024120` | `Row` | `1 / (n*(n + 1)*...*(n + k))` | `(1/k) * (1/(n*...*(n+k-1)) - 1/((n+1)*...*(n+k)))` |
| 65 | `220b1637` | `Row` | `a / (p*q) (coprime p, q in Z; u*q + v*p = a)` | `u/p + v/q (Egyptian / Farey splitting)` |
| 66 | `a4599dc6` | `Row` | `(s*I - A)**(-1) (diagonalizable A = V*diag(lambda)*V**(-1))` | `sum_(k=1..n) (v_k * w_k^T) / (s - lambda_k)` |
| 67 | `af5811df` | `Row` | `P(x, y) / ((x - a)*(y - b)) (bivariate)` | `already Leinartas-reduced (2 independent hyperplanes)` |
| 68 | `c26e3f8d` | `Row` | `1 / (x * y * (x + y)) (bivariate dependent)` | `requires algebraic identity or Groebner/Leinartas reduction` |


### Part P04 — PARTIAL FRACTIONS: EXISTENCE, UNIQUENESS, AND THE FULL RULE SET  (leaves 69..377)


#### P04.C01 Foundations and Decomposition Rules  (leaves 69..113, 45 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 69 | `388bec00` | `Rule` | `Partial Fraction Theorem over a Field K` | `for P, Q in K[x], Q != 0, there are unique polynomials S, A_(ij) with P/Q = S + sum_i sum_(j=1..m_i) A_(ij)/Q_i**j where Q = c*prod Q_i**m_i is the factorization into monic irreducibles over K and deg(A_(ij)) < deg(Q_i)` |
| 70 | `d8ef190e` | `Rule` | `Polynomial Part Uniqueness` | `S = quotient of P by Q (Euclidean division P = S*Q + R, deg R < deg Q); S = 0 iff deg P < deg Q (proper fraction)` |
| 71 | `9223b44a` | `Rule` | `Number of Unknowns` | `a proper P/Q has exactly deg(Q) free coefficients in its partial fraction form (sum over i of m_i*deg(Q_i) = deg Q), so equating coefficients gives a square linear system with a unique solution` |
| 72 | `9b2207ad` | `Rule` | `Existence Proof Sketch (Bezout): gcd(U, V) = 1` | `S*U + T*V = 1 -> P/(U*V) = P*T/U + P*S/V; iterate over coprime factors, then reduce each numerator mod its denominator and expand in Q_i-adic digits` |
| 73 | `45ab7014` | `Rule` | `Q_i-adic Expansion of a Numerator: for R with deg R < m*deg(Q_i): R = sum_(j=0..m-1) A_(m-j) * Q_i**j with deg(A_k) < deg(Q_i) (repeated division by Q_i)` | `R/Q_i**m = sum_(j=1..m) A_j/Q_i**j` |
| 74 | `2dabef49` | `Rule` | `Irreducibles over C` | `Q_i(x) = x - r_i only (fundamental theorem of algebra): P/Q = S + sum_i sum_(j=1..m_i) A_(ij)/(x - r_i)**j with constants A_(ij) in C` |
| 75 | `1cabd486` | `Rule` | `Irreducibles over R` | `Q_i is linear (x - r) or an irreducible quadratic x**2 + p*x + q with p**2 - 4*q < 0: numerators are constants A for linear, B*x + C for quadratic` |
| 76 | `1babd2f3` | `Rule` | `Irreducibles over Q` | `Q_i are the irreducible factors over Q (cyclotomic factors Phi_d, Eisenstein-type polynomials, etc.) and may have any degree; numerators have degree < deg Q_i` |
| 77 | `4fb50e35` | `Rule` | `Irreducibles over F_p` | `Q_i are irreducible over F_p (degrees divide structure of x**(p**k) - x); P/Q has the same shape; the formal derivative can vanish (Q' = 0 when Q is a p-th power)` |
| 78 | `3955085b` | `Rule` | `Distinct Real Linear Factors: P/((x - r_1)...(x - r_n)) with deg P < n` | `sum_i A_i/(x - r_i), A_i = P(r_i)/prod_(j!=i)(r_i - r_j)` |
| 79 | `72cf3f78` | `Rule` | `Repeated Linear Factor: P/((x - r)**m * G(x)) with G(r) != 0` | `sum_(j=1..m) A_j/(x - r)**j + (terms of G), A_(m-k) = (1/k!) * d**k/dx**k [P(x)/G(x)] at x = r, k = 0..m-1` |
| 80 | `a3e96968` | `Rule` | `Irreducible Quadratic Factor: P/((x**2 + p*x + q) * G(x))` | `(B*x + C)/(x**2 + p*x + q) + (terms of G), p**2 - 4*q < 0` |
| 81 | `3785b372` | `Rule` | `Repeated Irreducible Quadratic: P/((x**2 + p*x + q)**m * G(x))` | `sum_(j=1..m) (B_j*x + C_j)/(x**2 + p*x + q)**j + (terms of G)` |
| 82 | `74dee628` | `Rule` | `Mixed Factors` | `the decomposition is the sum of the contributions of each factor type separately; unknown coefficient count = deg Q` |
| 83 | `1e383309` | `Rule` | `Improper Fraction: deg P >= deg Q` | `first divide (long or synthetic division): P/Q = S + R/Q, then decompose R/Q; S has degree deg P - deg Q` |
| 84 | `d5e4c29c` | `Rule` | `Complex Linear Factors (conjugate pairs)` | `for real P, Q the coefficient at the conjugate pole is the complex conjugate: A_(ij)(conj r) = conj(A_(ij)(r)); real form: 2*Re(A/(x - r)**j)` |
| 85 | `ac46b66c` | `Rule` | `Real Form of a Conjugate Pair (simple)` | `A/(x - (a + i*b)) + conj(A)/(x - (a - i*b)) = (2*Re(A)*(x - a) - 2*Im(A)*b)/((x - a)**2 + b**2)` |
| 86 | `e9e4b310` | `Rule` | `Real Form of a Conjugate Pair (order j)` | `A/(x - r)**j + conj(A)/(x - conj(r))**j = 2*Re(A*(x - conj(r))**j)/((x - a)**2 + b**2)**j, r = a + i*b` |
| 87 | `e4525881` | `Rule` | `Method - Equate Coefficients: multiply by Q, expand, equate coefficients of x**k for k = 0..deg Q - 1` | `linear system in the unknowns; always solvable and unique` |
| 88 | `a230fc0d` | `Rule` | `Method - Substitution of Values` | `substitute deg Q convenient values of x (roots of Q first) into P = sum A * (Q/Q_i**j); roots of Q kill all but one group of terms` |
| 89 | `fadf9121` | `Rule` | `Method - Heaviside Cover-Up (simple pole)` | `A_r = [(x - r) * P(x)/Q(x)] at x = r = P(r)/Q'(r): cover the factor (x - r) in Q and evaluate the rest at r` |
| 90 | `3095ac5b` | `Rule` | `Method - Derivative Formula (pole of order m)` | `A_(r,m-k) = (1/k!) * d**k/dx**k [(x - r)**m * P(x)/Q(x)] at x = r, k = 0..m-1; A_(r,1) = Res(P/Q, r)` |
| 91 | `2dd89cb7` | `Rule` | `Method - Limit at Infinity` | `lim_(x->inf) x * P(x)/Q(x) = sum of simple-pole residues when deg Q = deg P + 1 (= leading coefficient ratio); use it to determine the last unknown` |
| 92 | `35994cae` | `Rule` | `Method - Large-x Comparison` | `expand both sides in 1/x and match the first few coefficients (sum of residues of P/Q equals the coefficient of 1/x at infinity)` |
| 93 | `308fd95d` | `Rule` | `Method - Residue Calculus: coefficient of 1/(x - r) in P/Q is Res_(x=r) P/Q = (1/(m-1)!) * d**(m-1)/dx**(m-1) [(x - r)**m P/Q] at r; sum of all finite residues = coefficient of 1/x at x` | `inf` |
| 94 | `75c24331` | `Rule` | `Method - Laurent Expansion at the Pole` | `expand P/Q = sum_k c_k*(x - r)**k near r; the principal part sum_(k<0) c_k*(x - r)**k is exactly the partial-fraction contribution of r` |
| 95 | `52eb6810` | `Rule` | `Method - Taylor Shift (Horner Scheme)` | `to expand P/(x - r)**m: write P(x) = sum_k c_k*(x - r)**k by repeated synthetic division by (x - r) (Ruffini-Horner), then P/(x - r)**m = sum_k c_k*(x - r)**(k - m)` |
| 96 | `f0daae96` | `Rule` | `Method - Lagrange Interpolation Form` | `deg P < n, nodes r_i distinct: P(x) = sum_i P(r_i)*prod_(j!=i)(x - r_j)/(r_i - r_j); dividing by prod(x - r_j) gives the simple-pole partial fractions` |
| 97 | `f2836bcc` | `Rule` | `Method - Hermite (Confluent) Interpolation Form` | `P/Q with multiple poles <-> Hermite interpolation of P at the roots of Q with multiplicities; the PFE coefficients are the scaled derivatives of P/G at the poles` |
| 98 | `2735f2fc` | `Rule` | `Method - Bezout / Extended Euclid` | `gcd(U, V) = 1: find S, T with S*U + T*V = 1 by the extended Euclidean algorithm; then 1/(U*V) = T/U + S/V; e.g. U = x - a, V = x - b: S = -1/(a - b), T = 1/(a - b) gives 1/((x-a)(x-b)) = (1/(a-b))*(1/(x-a) - 1/(x-b))` |
| 99 | `edf88127` | `Rule` | `Method - Differentiation Trick` | `differentiate a simple PFE with respect to a parameter or x to obtain the repeated-pole PFE: d/da [1/(x - a)] = 1/(x - a)**2` |
| 100 | `a1116c5d` | `Rule` | `Method - Coefficient from Series` | `if P/Q = sum c_n*x**n near 0 and Q has simple poles r_i, then c_n = -sum_i A_i/r_i**(n+1) when P/Q = sum A_i/(x - r_i) (proper)` |
| 101 | `66a05af6` | `Rule` | `Check - Sum of Residues` | `for proper P/Q, sum over simple poles of A_i = lim x*P/Q; for deg Q >= deg P + 2 the sum of residues is 0` |
| 102 | `a3fd260d` | `Rule` | `Check - Value at a Point` | `substitute any non-pole x into both sides; a mismatch detects an arithmetic error` |
| 103 | `31494006` | `Rule` | `Uniqueness under Degree Constraint` | `two decompositions with deg(A_(ij)) < deg(Q_i) and the same S coincide (unique factorization of denominators); without the degree bound the representation is not unique` |
| 104 | `ad9364b0` | `Rule` | `Partial Fractions in Terms of Q'` | `if Q has only simple roots r_i then P/Q = S + sum_i P(r_i)/(Q'(r_i)*(x - r_i)) for deg P < deg Q (this is Lagrange interpolation / Heaviside)` |
| 105 | `7299574f` | `Rule` | `Sum Over Roots Formula` | `sum_(Q(r)=0) P(r)/Q'(r) = 0 if deg P <= deg Q - 2; = leading coefficient ratio if deg P = deg Q - 1 (Euler-Jacobi / Lagrange identity)` |
| 106 | `54c008c1` | `Rule` | `Euler-Jacobi Identity` | `sum_(i) r_i**k / Q'(r_i) = 0 for 0 <= k <= n - 2, = 1/lc(Q) for k = n - 1 (n = deg Q, distinct roots)` |
| 107 | `940a310f` | `Rule` | `Logarithmic Derivative Form` | `Q'(x)/Q(x) = sum_i m_i/(x - r_i) (all roots over C); more generally P'/P + Q'/Q gives the PFE of (PQ)'/(PQ)` |
| 108 | `978387ee` | `Rule` | `Derivative of PFE` | `d/dx [A/(x - r)**j] = -j*A/(x - r)**(j+1): differentiating a PFE termwise stays a PFE` |
| 109 | `ac140fb1` | `Rule` | `Degree of Polynomial Part after Operations` | `deg S = deg P - deg Q for improper P/Q; product of two proper fractions is proper; sum of proper fractions is proper` |
| 110 | `a925eb8e` | `Rule` | `Parity Symmetry` | `if P/Q is even (resp. odd) then its poles come in pairs +-r with A(-r) = -A(r) (even, simple poles) or A(-r) = A(r) (odd, simple poles)` |
| 111 | `7f3df6e9` | `Rule` | `Real Coefficients Symmetry` | `for P, Q real: poles are real or in conjugate pairs and residues at conjugate poles are conjugate; the PFE over R has only real coefficients` |
| 112 | `33456e53` | `Rule` | `Rational Function Basis` | `over C the functions 1, x**k (k >= 0) and 1/(x - r)**j (j >= 1, r in C) form a basis of C(x) as a vector space (Hamel basis of the rational function field)` |
| 113 | `bd6f0ae2` | `Rule` | `Partial Fractions of 1/Q (Q simple roots)` | `1/Q(x) = sum_i 1/(Q'(r_i)*(x - r_i)); e.g. Q = x**n - 1: r_k = omega**k, Q'(r_k) = n*omega**(-k) = n*r_k**(n-1)` |


#### P04.C02 Distinct Real Linear Factors: Parametric Families  (leaves 114..168, 55 leaves)

| ord | key | kind | expression | partial fraction expansion |
|---:|:---|:---|:---|:---|
| | | | **Two distinct linear factors** | |
| 114 | `dc2d6f17` | `Row` | `1 / (x*(x + a))` | `(1/a)*(1/x - 1/(x + a))` |
| 115 | `c7e9bad5` | `Row` | `1 / (x*(a - x))` | `(1/a)*(1/x + 1/(a - x))` |
| 116 | `7588cb13` | `Row` | `1 / ((x - a)*(x - b))` | `(1/(a - b))*(1/(x - a) - 1/(x - b))` |
| 117 | `bac366b7` | `Row` | `1 / ((x + a)*(x + b))` | `(1/(b - a))*(1/(x + a) - 1/(x + b))` |
| 118 | `35ec7f9f` | `Row` | `1 / ((x - a)*(b - x))` | `(1/(b - a))*(1/(x - a) + 1/(b - x))` |
| 119 | `e60fcb40` | `Row` | `x / ((x - a)*(x - b))` | `(a/(a - b))/(x - a) + (b/(b - a))/(x - b)` |
| 120 | `3318ff55` | `Row` | `(p*x + q) / ((x - a)*(x - b))` | `((p*a + q)/(a - b))/(x - a) + ((p*b + q)/(b - a))/(x - b)` |
| 121 | `62da2de4` | `Row` | `(p*x + q) / (x**2 - a**2)` | `((p*a + q)/(2*a))/(x - a) + ((p*a - q)/(2*a))/(x + a)` |
| 122 | `fa6a08f2` | `Row` | `1 / (x**2 - a**2)` | `(1/(2*a))*(1/(x - a) - 1/(x + a))` |
| 123 | `25d8306d` | `Row` | `x / (x**2 - a**2)` | `(1/2)*(1/(x - a) + 1/(x + a))` |
| 124 | `f59d9854` | `Row` | `1 / (a**2 - x**2)` | `(1/(2*a))*(1/(a - x) + 1/(a + x))` |
| 125 | `25b948f3` | `Row` | `x / (a**2 - x**2)` | `(1/2)*(1/(a - x) - 1/(a + x))` |
| 126 | `2cf65ec8` | `Row` | `1 / (x**2 + (a + b)*x + a*b)` | `(1/(b - a))*(1/(x + a) - 1/(x + b))` |
| 127 | `891365ea` | `Row` | `1 / ((p*x + q)*(r*x + s))` | `(1/(p*s - q*r))*(p/(p*x + q) - r/(r*x + s))` |
| 128 | `72b363e5` | `Row` | `1 / (x*(1 - x))` | `1/x + 1/(1 - x)` |
| 129 | `a8c02977` | `Row` | `1 / (x*(1 + x))` | `1/x - 1/(1 + x)` |
| 130 | `6e38d29a` | `Row` | `1 / (x**2 - 1)` | `(1/2)*(1/(x - 1) - 1/(x + 1))` |
| 131 | `ec7caed9` | `Row` | `1 / (x**2 + x)` | `1/x - 1/(x + 1)` |
| | | | **Three distinct linear factors** | |
| 132 | `4d7f6f71` | `Row` | `1 / (x*(x - a)*(x - b))` | `1/(a*b*x) + 1/(a*(a - b)*(x - a)) + 1/(b*(b - a)*(x - b))` |
| 133 | `8a521cbc` | `Row` | `1 / ((x - a)*(x - b)*(x - c))` | `1/((a - b)*(a - c)*(x - a)) + 1/((b - a)*(b - c)*(x - b)) + 1/((c - a)*(c - b)*(x - c))` |
| 134 | `52a30497` | `Row` | `x / ((x - a)*(x - b)*(x - c))` | `a/((a - b)*(a - c)*(x - a)) + b/((b - a)*(b - c)*(x - b)) + c/((c - a)*(c - b)*(x - c))` |
| 135 | `06d41a8f` | `Row` | `x**2 / ((x - a)*(x - b)*(x - c))` | `a**2/((a - b)*(a - c)*(x - a)) + b**2/((b - a)*(b - c)*(x - b)) + c**2/((c - a)*(c - b)*(x - c))` |
| 136 | `f1e56329` | `Row` | `1 / (x*(x**2 - a**2))` | `-1/(a**2*x) + 1/(2*a**2*(x - a)) + 1/(2*a**2*(x + a))` |
| 137 | `7f47f766` | `Row` | `1 / (x*(x - a)*(x + a))` | `-1/(a**2*x) + 1/(2*a**2*(x - a)) + 1/(2*a**2*(x + a))` |
| | | | **Four and more distinct linear factors (Lagrange form)** | |
| 138 | `ccdf9822` | `Row` | `1 / ((x - a)*(x - b)*(x - c)*(x - d))` | `1/((a-b)*(a-c)*(a-d)*(x-a)) + 1/((b-a)*(b-c)*(b-d)*(x-b)) + 1/((c-a)*(c-b)*(c-d)*(x-c)) + 1/((d-a)*(d-b)*(d-c)*(x-d))` |
| 139 | `d92a9dfa` | `Row` | `1 / (x*(x - a)*(x - b)*(x - c))` | `-1/(a*b*c*x) + 1/(a*(a-b)*(a-c)*(x-a)) + 1/(b*(b-a)*(b-c)*(x-b)) + 1/(c*(c-a)*(c-b)*(x-c))` |
| 140 | `d20271d1` | `Row` | `1 / ((x**2 - a**2)*(x**2 - b**2))` | `1/((a**2 - b**2)*(2*a))*(1/(x - a) - 1/(x + a)) - 1/((a**2 - b**2)*(2*b))*(1/(x - b) - 1/(x + b))` |
| 141 | `6c49106e` | `Row` | `x**2 / ((x**2 - a**2)*(x**2 - b**2))` | `(1/(a**2 - b**2))*(a**2/(x**2 - a**2) - b**2/(x**2 - b**2))` |
| 142 | `a26453c7` | `Row` | `1 / (x*(x**2 - a**2)*(x**2 - b**2))` | `1/(a**2*b**2*x) + (1/(2*a**2*(a**2 - b**2)))*(1/(x - a) + 1/(x + a)) - (1/(2*b**2*(a**2 - b**2)))*(1/(x - b) + 1/(x + b))` |
| 143 | `d3350dca` | `Row` | `1 / (x**4 - (a**2 + b**2)*x**2 + a**2*b**2)` | `(1/(a**2 - b**2))*(1/(x**2 - a**2) - 1/(x**2 - b**2))` |
| | | | **Reciprocal-sum identities (telescoping in x)** | |
| 144 | `03a6dc47` | `Row` | `1 / (x*(x + 1))` | `1/x - 1/(x + 1)` |
| 145 | `8a22aa65` | `Row` | `1 / (x*(x + 1)*(x + 2))` | `(1/2)*(1/x - 2/(x + 1) + 1/(x + 2))` |
| 146 | `c2eca158` | `Row` | `1 / (x*(x + 1)*(x + 2)*(x + 3))` | `(1/6)*(1/x - 3/(x + 1) + 3/(x + 2) - 1/(x + 3))` |
| 147 | `6e598810` | `Row` | `1 / (x*(x + h))` | `(1/h)*(1/x - 1/(x + h))` |
| 148 | `e920b94c` | `Row` | `1 / (x*(x + h)*(x + 2*h))` | `(1/(2*h**2))*(1/x - 2/(x + h) + 1/(x + 2*h))` |
| 149 | `37641876` | `Row` | `1 / ((x + 1)*(x + 2)*(x + 3))` | `(1/2)*(1/(x + 1) - 2/(x + 2) + 1/(x + 3))` |
| 150 | `f4fa40d1` | `Row` | `1 / (x*(x - 1)*(x - 2))` | `(1/2)*(1/x - 2/(x - 1) + 1/(x - 2))` |
| 151 | `19666b19` | `Row` | `(2*x + 1) / (x**2*(x + 1)**2)` | `1/x**2 - 1/(x + 1)**2` |
| 152 | `e035c89b` | `Row` | `(2*x + 1) / (x*(x + 1))` | `1/x + 1/(x + 1)` |
| 153 | `622bf3c3` | `Row` | `1 / (x**2 - 4)` | `(1/4)*(1/(x - 2) - 1/(x + 2))` |
| 154 | `ee248162` | `Row` | `1 / (x**2 - 9)` | `(1/6)*(1/(x - 3) - 1/(x + 3))` |
| 155 | `0f6b1921` | `Row` | `1 / (x**2 - 3*x + 2)` | `1/(x - 2) - 1/(x - 1)` |
| 156 | `aa1eb6d3` | `Row` | `1 / (x**2 - 5*x + 6)` | `1/(x - 3) - 1/(x - 2)` |
| 157 | `04d573e3` | `Row` | `1 / (x**2 + 3*x + 2)` | `1/(x + 1) - 1/(x + 2)` |
| 158 | `a2d3aa8e` | `Row` | `x / (x**2 + 3*x + 2)` | `2/(x + 2) - 1/(x + 1)` |
| 159 | `dc7e1a4c` | `Row` | `(3*x + 5) / (x**2 + 3*x + 2)` | `2/(x + 1) + 1/(x + 2)` |
| 160 | `3b3fa3d8` | `Row` | `(x + 3) / (x**2 - x - 2)` | `(5/3)/(x - 2) - (2/3)/(x + 1)` |
| 161 | `e38ccf16` | `Row` | `(5*x - 3) / (x**2 - 2*x - 3)` | `3/(x - 3) + 2/(x + 1)` |
| 162 | `4d206f66` | `Row` | `1 / (x**3 - x)` | `-1/x + (1/2)/(x - 1) + (1/2)/(x + 1)` |
| 163 | `2098a4d4` | `Row` | `1 / (x**3 - 4*x)` | `-(1/4)/x + (1/8)/(x - 2) + (1/8)/(x + 2)` |
| 164 | `5957b3b2` | `Row` | `(x**2 + 1) / (x**3 - x)` | `-1/x + 1/(x - 1) + 1/(x + 1)` |
| 165 | `f3564489` | `Row` | `(2*x**2 - 3*x + 1) / (x*(x - 1)*(x + 2))` | `(-1/2)/x + (5/2)/(x + 2)` |
| 166 | `81eafac6` | `Row` | `1 / (x**3 - 6*x**2 + 11*x - 6)` | `(1/2)/(x - 1) - 1/(x - 2) + (1/2)/(x - 3)` |
| 167 | `c87b8023` | `Row` | `x / (x**3 - 6*x**2 + 11*x - 6)` | `(1/2)/(x - 1) - 2/(x - 2) + (3/2)/(x - 3)` |
| 168 | `400e224b` | `Row` | `(x**2 + 2) / ((x - 1)*(x - 2)*(x - 3))` | `(3/2)/(x - 1) - 6/(x - 2) + (11/2)/(x - 3)` |


#### P04.C03 Repeated Linear Factors: Parametric Families  (leaves 169..203, 35 leaves)

| ord | key | kind | expression | partial fraction expansion |
|---:|:---|:---|:---|:---|
| | | | **Single repeated pole with numerator** | |
| 169 | `e2e5bbf1` | `Row` | `x / (x - a)**2` | `1/(x - a) + a/(x - a)**2` |
| 170 | `5df9eb26` | `Row` | `x**2 / (x - a)**3` | `1/(x - a) + 2*a/(x - a)**2 + a**2/(x - a)**3` |
| 171 | `f9457916` | `Row` | `x**3 / (x - a)**4` | `1/(x - a) + 3*a/(x - a)**2 + 3*a**2/(x - a)**3 + a**3/(x - a)**4` |
| 172 | `7d27878d` | `Row` | `(x + b) / (x - a)**2` | `1/(x - a) + (a + b)/(x - a)**2` |
| 173 | `1180745e` | `Row` | `(x**2 + p*x + q) / (x - a)**3` | `1/(x - a) + (2*a + p)/(x - a)**2 + (a**2 + p*a + q)/(x - a)**3` |
| 174 | `d70ea0c8` | `Row` | `x**2 / (x + a)**3` | `1/(x + a) - 2*a/(x + a)**2 + a**2/(x + a)**3` |
| 175 | `9fc20b53` | `Row` | `x / (x + a)**2` | `1/(x + a) - a/(x + a)**2` |
| 176 | `591a2598` | `Row` | `(2*x + 3) / (x + 1)**2` | `2/(x + 1) + 1/(x + 1)**2` |
| 177 | `856ca457` | `Row` | `(x + 1) / x**2` | `1/x + 1/x**2` |
| 178 | `83b1c963` | `Row` | `(x**2 + x + 1) / x**3` | `1/x + 1/x**2 + 1/x**3` |
| | | | **Two poles, one repeated** | |
| 179 | `6bcdec27` | `Row` | `1 / (x*(x - a)**2)` | `1/(a**2*x) - 1/(a**2*(x - a)) + 1/(a*(x - a)**2)` |
| 180 | `e15467a1` | `Row` | `1 / (x**2*(x - a))` | `-1/(a**2*x) - 1/(a*x**2) + 1/(a**2*(x - a))` |
| 181 | `982b2cf1` | `Row` | `1 / ((x - a)**2*(x - b))` | `1/((a - b)*(x - a)**2) - 1/((a - b)**2*(x - a)) + 1/((a - b)**2*(x - b))` |
| 182 | `e3befb11` | `Row` | `1 / ((x - a)*(x - b)**2)` | `1/((b - a)*(x - b)**2) - 1/((a - b)**2*(x - b)) + 1/((a - b)**2*(x - a))` |
| 183 | `0d0efaff` | `Row` | `(x + c) / ((x - a)*(x - b)**2)` | `(a + c)/((a - b)**2*(x - a)) - (a + c)/((a - b)**2*(x - b)) + (b + c)/((b - a)*(x - b)**2)` |
| 184 | `ce8cd40c` | `Row` | `1 / ((x - a)**3*(x - b))` | `1/((a - b)*(x - a)**3) - 1/((a - b)**2*(x - a)**2) + 1/((a - b)**3*(x - a)) - 1/((a - b)**3*(x - b))` |
| 185 | `ec1ac13b` | `Row` | `1 / ((x - a)**4*(x - b))` | `1/((a - b)*(x - a)**4) - 1/((a - b)**2*(x - a)**3) + 1/((a - b)**3*(x - a)**2) - 1/((a - b)**4*(x - a)) + 1/((a - b)**4*(x - b))` |
| 186 | `29f7c79f` | `Row` | `1 / ((x - a)**2*(x - b)**2)` | `1/((a - b)**2*(x - a)**2) + 1/((a - b)**2*(x - b)**2) - 2/((a - b)**3*(x - a)) + 2/((a - b)**3*(x - b))` |
| 187 | `3372979f` | `Row` | `x / ((x - 1)**2*(x + 1))` | `(1/4)/(x - 1) + (1/2)/(x - 1)**2 - (1/4)/(x + 1)` |
| 188 | `64deb13d` | `Row` | `1 / (x*(x + 1)**2)` | `1/x - 1/(x + 1) - 1/(x + 1)**2` |
| 189 | `1222103f` | `Row` | `1 / (x**2*(x + 1))` | `-1/x + 1/x**2 + 1/(x + 1)` |
| 190 | `6738bc85` | `Row` | `1 / (x**2*(x + 1)**2)` | `1/x**2 + 1/(x + 1)**2 - 2/x + 2/(x + 1)` |
| 191 | `fe83158a` | `Row` | `1 / (x**3*(x + 1))` | `1/x**3 - 1/x**2 + 1/x - 1/(x + 1)` |
| 192 | `b453381a` | `Row` | `1 / (x*(x - 1)**3)` | `-1/x + 1/(x - 1) - 1/(x - 1)**2 + 1/(x - 1)**3` |
| 193 | `d68458fe` | `Row` | `1 / (x - 1)**2 / (x + 1)**2` | `(1/4)/(x - 1)**2 + (1/4)/(x + 1)**2 - (1/4)/(x - 1) + (1/4)/(x + 1)` |
| 194 | `5a7f2734` | `Row` | `1 / (x**2 - 1)**2` | `(1/4)/(x - 1)**2 + (1/4)/(x + 1)**2 - (1/4)/(x - 1) + (1/4)/(x + 1)` |
| 195 | `a0ee3c6f` | `Row` | `x / (x**2 - 1)**2` | `(1/4)/(x - 1)**2 - (1/4)/(x + 1)**2` |
| 196 | `4dfa3ee2` | `Row` | `1 / ((x - a)**2*(x - b)**3)` | `1/((a - b)**3*(x - a)**2) - 3/((a - b)**4*(x - a)) + 1/((a - b)**2*(x - b)**3) + 2/((a - b)**3*(x - b)**2) + 3/((a - b)**4*(x - b))` |
| | | | **General repeated-pole formulas** | |
| 197 | `12017db3` | `Row` | `1 / ((x - a)**m*(x - b)) (a != b, m >= 1)` | `sum_(k=1..m) (-1)**(m-k) / ((a - b)**(m-k+1) * (x - a)**k) + (-1)**m / ((a - b)**m * (x - b))` |
| 198 | `c3d3bd48` | `Row` | `1 / (x**m*(x - a)) (a != 0)` | `-sum_(k=1..m) 1/(a**(m-k+1)*x**k) + 1/(a**m*(x - a))` |
| 199 | `b23c4ce6` | `Row` | `1 / (x*(x - a)**m) (a != 0)` | `(-1)**m/(a**m*x) + sum_(k=1..m) (-1)**(m-k)/(a**(m-k+1)*(x - a)**k)` |
| 200 | `1f46ca87` | `Row` | `x**n / (x - a)**m (0 <= n < m)` | `sum_(k=0..n) C(n, k)*a**(n-k) / (x - a)**(m-k)` |
| 201 | `d275433d` | `Row` | `x**n / (x - a)**m (n >= m, improper)` | `sum_(k=m..n) C(n, k)*a**(n-k)*(x - a)**(k-m) + sum_(k=0..m-1) C(n, k)*a**(n-k)/(x - a)**(m-k)` |
| 202 | `d6316bab` | `Row` | `P(x) / (x - r)**m (P polynomial)` | `sum_(k=0..deg P) (P^(k)(r)/k!) * (x - r)**(k-m) (terms with k >= m form the polynomial part)` |
| 203 | `dd192a51` | `Row` | `1 / (x - a)**m` | `already a single partial fraction term (m >= 1)` |


#### P04.C04 Irreducible Quadratics over R and Complex Factors  (leaves 204..222, 19 leaves)

| ord | key | kind | expression | partial fraction expansion |
|---:|:---|:---|:---|:---|
| | | | **Simple quadratic denominators** | |
| 204 | `15cc42d4` | `Row` | `1 / (x**2 + a**2)` | `(1/(2*i*a))*(1/(x - i*a) - 1/(x + i*a))` |
| 205 | `dc3f3f2b` | `Row` | `x / (x**2 + a**2)` | `(1/2)*(1/(x - i*a) + 1/(x + i*a))` |
| 206 | `6e5ad7af` | `Row` | `1 / (x * (x**2 + a**2))` | `1/(a**2*x) - x/(a**2*(x**2 + a**2))` |
| 207 | `09b88d35` | `Row` | `1 / ((x - r)*(x**2 + a**2))` | `1/((r**2 + a**2)*(x - r)) - (x + r)/((r**2 + a**2)*(x**2 + a**2))` |
| 208 | `f09a9e96` | `Row` | `x / ((x - r)*(x**2 + a**2))` | `r/((r**2 + a**2)*(x - r)) + (a**2 - r*x)/((r**2 + a**2)*(x**2 + a**2))` |
| 209 | `c61f7811` | `Row` | `1 / ((x**2 + a**2)*(x**2 + b**2))` | `(1/(b**2 - a**2))*(1/(x**2 + a**2) - 1/(x**2 + b**2))` |
| 210 | `868db2de` | `Row` | `x**2 / ((x**2 + a**2)*(x**2 + b**2))` | `(1/(a**2 - b**2))*(a**2/(x**2 + a**2) - b**2/(x**2 + b**2))` |
| 211 | `1acac67b` | `Row` | `1 / ((x**2 + a**2)*(x**2 - b**2))` | `(1/(a**2 + b**2))*(1/(x**2 - b**2) - 1/(x**2 + a**2))` |
| 212 | `27dc7047` | `Row` | `1 / (x**2 * (x**2 + a**2))` | `1/(a**2*x**2) - 1/(a**2*(x**2 + a**2))` |
| 213 | `ea3aecc1` | `Row` | `1 / (x**2 * (x**2 - a**2))` | `-1/(a**2*x**2) + 1/(a**2*(x**2 - a**2))` |
| 214 | `2ac35fc5` | `Row` | `1 / (x**4 + x**2)` | `1/x**2 - 1/(x**2 + 1)` |
| 215 | `6e7dcad7` | `Row` | `1 / (x**4 - x**2)` | `1/(x**2 - 1) - 1/x**2` |
| 216 | `57b57bd9` | `Row` | `1 / (x**4 + 3*x**2 + 2)` | `1/(x**2 + 1) - 1/(x**2 + 2)` |
| 217 | `96668c3d` | `Row` | `1 / (x**4 + 5*x**2 + 4)` | `(1/3)*(1/(x**2 + 1) - 1/(x**2 + 4))` |
| 218 | `1dae7ee4` | `Row` | `1 / (x**4 - 1)` | `(1/4)/(x - 1) - (1/4)/(x + 1) - (1/2)/(x**2 + 1)` |
| 219 | `c315eb3e` | `Row` | `1 / (x**4 - a**4)` | `(1/(4*a**3))*(1/(x - a) - 1/(x + a)) - 1/(2*a**2*(x**2 + a**2))` |
| 220 | `0089265d` | `Row` | `x / (x**4 - a**4)` | `(1/(4*a**2))*(1/(x - a) + 1/(x + a)) - x/(2*a**2*(x**2 + a**2))` |
| 221 | `1245e895` | `Row` | `x**2 / (x**4 - a**4)` | `(1/(4*a))*(1/(x - a) - 1/(x + a)) + 1/(2*(x**2 + a**2))` |
| 222 | `3ddd403e` | `Row` | `x**3 / (x**4 - a**4)` | `(1/4)*(1/(x - a) + 1/(x + a)) + x/(2*(x**2 + a**2))` |


#### P04.C05 Worked Decompositions with Integer Data  (leaves 223..316, 94 leaves)

| ord | key | kind | expression | partial fraction expansion |
|---:|:---|:---|:---|:---|
| | | | **Distinct linear factors (numeric)** | |
| 223 | `f4fa40d1` | `Row` | `1 / (x*(x - 1)*(x - 2))` | `(1/2)/x - 1/(x - 1) + (1/2)/(x - 2)` |
| 224 | `f5948e4c` | `Row` | `1 / ((x - 1)*(x - 2)*(x - 3))` | `(1/2)/(x - 1) - 1/(x - 2) + (1/2)/(x - 3)` |
| 225 | `53a85ca3` | `Row` | `(x + 1) / (x*(x - 2)*(x + 1))` | `-(1/2)/x + (1/2)/(x - 2)` |
| 226 | `da5380c3` | `Row` | `5 / ((x + 1)*(x - 4))` | `-1/(x + 1) + 1/(x - 4)` |
| 227 | `5a85d987` | `Row` | `(3*x + 2) / ((x - 1)*(x + 2))` | `(5/3)/(x - 1) + (4/3)/(x + 2)` |
| 228 | `a99a8c3f` | `Row` | `x**2 / ((x - 1)*(x - 2)*(x - 3))` | `(1/2)/(x - 1) - 4/(x - 2) + (9/2)/(x - 3)` |
| 229 | `48bbf41a` | `Row` | `(x**2 + 1) / (x*(x - 1)*(x + 1))` | `-1/x + 1/(x - 1) + 1/(x + 1)` |
| 230 | `136d8cc6` | `Row` | `(-2*x + 7) / ((x - 2)*(x - 3))` | `-3/(x - 2) + 1/(x - 3)` |
| 231 | `d6a66f54` | `Row` | `(x + 1) / ((x - 1)*(x + 1))` | `1/(x - 1)` |
| 232 | `974b7e7a` | `Row` | `x / ((x - 2)*(x - 3))` | `-2/(x - 2) + 3/(x - 3)` |
| 233 | `867c1fa1` | `Row` | `(3*x**2 + x + 2) / ((x - 1)*(x - 2)*(x - 3))` | `3/(x - 1) - 16/(x - 2) + 16/(x - 3)` |
| 234 | `724fc4c8` | `Row` | `1 / ((x + 2)*(x + 1)*x*(x - 1)*(x - 2))` | `(1/24)/(x + 2) - (1/6)/(x + 1) + (1/4)/x - (1/6)/(x - 1) + (1/24)/(x - 2)` |
| 235 | `16220fca` | `Row` | `(4*x**3 + 3*x**2 + 2*x + 1) / (x*(x - 1)*(x + 1)*(x - 2))` | `(1/2)/x - 5/(x - 1) + (1/3)/(x + 1) + (49/6)/(x - 2)` |
| 236 | `2edd1e78` | `Row` | `(x + 4) / ((x + 2)*(x - 2)*(x - 1))` | `(1/6)/(x + 2) + (3/2)/(x - 2) - (5/3)/(x - 1)` |
| 237 | `e8212822` | `Row` | `1 / ((x - 1)*(x - 2)*(x - 3)*(x - 4))` | `-(1/6)/(x - 1) + (1/2)/(x - 2) - (1/2)/(x - 3) + (1/6)/(x - 4)` |
| 238 | `4014a899` | `Row` | `(-x + 6) / ((x - 1)*(x + 1)*(x - 3))` | `-(5/4)/(x - 1) + (7/8)/(x + 1) + (3/8)/(x - 3)` |
| 239 | `e55c021e` | `Row` | `(x + 1) / (x*(x - 1)*(x - 2)*(x - 3))` | `-(1/6)/x + 1/(x - 1) - (3/2)/(x - 2) + (2/3)/(x - 3)` |
| | | | **Repeated linear factors (numeric)** | |
| 240 | `9050c0d7` | `Row` | `1 / (x*(x - 1)**2)` | `1/x - 1/(x - 1) + 1/(x - 1)**2` |
| 241 | `ac9605b1` | `Row` | `1 / (x**2*(x - 1))` | `-1/x - 1/x**2 + 1/(x - 1)` |
| 242 | `4e4d25e5` | `Row` | `(x + 1) / ((x - 1)**2*(x - 2))` | `-3/(x - 1) - 2/(x - 1)**2 + 3/(x - 2)` |
| 243 | `325a8fdd` | `Row` | `x / ((x - 1)**3)` | `1/(x - 1)**2 + 1/(x - 1)**3` |
| 244 | `175387df` | `Row` | `1 / (x**2*(x - 1)**2)` | `2/x + 1/x**2 - 2/(x - 1) + 1/(x - 1)**2` |
| 245 | `69b6b1d4` | `Row` | `(2*x + 3) / ((x - 1)**2*(x + 1))` | `-(1/4)/(x - 1) + (5/2)/(x - 1)**2 + (1/4)/(x + 1)` |
| 246 | `a11a8a34` | `Row` | `1 / (x**3*(x - 1))` | `-1/x - 1/x**2 - 1/x**3 + 1/(x - 1)` |
| 247 | `9c0330c5` | `Row` | `(x**2 + x + 1) / (x*(x - 1)**3)` | `-1/x + 1/(x - 1) + 3/(x - 1)**3` |
| 248 | `31b1fbf5` | `Row` | `(-x + 2) / ((x - 2)**2*(x + 1)**2)` | `-(1/9)/(x - 2) + (1/9)/(x + 1) + (1/3)/(x + 1)**2` |
| 249 | `ad5d1c06` | `Row` | `1 / ((x - 1)**2*(x + 1)**2)` | `-(1/4)/(x - 1) + (1/4)/(x - 1)**2 + (1/4)/(x + 1) + (1/4)/(x + 1)**2` |
| 250 | `b54e9ee8` | `Row` | `x**2 / ((x - 1)**2*(x - 2)**2)` | `4/(x - 1) + 1/(x - 1)**2 - 4/(x - 2) + 4/(x - 2)**2` |
| 251 | `db2719cf` | `Row` | `(x + 5) / (x**2*(x - 3))` | `-(8/9)/x - (5/3)/x**2 + (8/9)/(x - 3)` |
| 252 | `71075d44` | `Row` | `(x**2 + 1) / ((x - 1)*(x + 1)**2)` | `(1/2)/(x - 1) + (1/2)/(x + 1) - 1/(x + 1)**2` |
| 253 | `b9d6d77f` | `Row` | `1 / (x*(x - 1)*(x - 2)**2)` | `-(1/4)/x + 1/(x - 1) - (3/4)/(x - 2) + (1/2)/(x - 2)**2` |
| 254 | `ca1c2f52` | `Row` | `(x + 1) / ((x + 1)**2*(x - 1)**2)` | `(1/4)/(x + 1) - (1/4)/(x - 1) + (1/2)/(x - 1)**2` |
| 255 | `ac778fcc` | `Row` | `1 / ((x - 2)**3*(x - 3))` | `-1/(x - 2) - 1/(x - 2)**2 - 1/(x - 2)**3 + 1/(x - 3)` |
| 256 | `e3c7aa36` | `Row` | `(2*x + 1) / (x*(x + 2)**2*(x - 2))` | `-(1/8)/x - (1/32)/(x + 2) - (3/8)/(x + 2)**2 + (5/32)/(x - 2)` |
| 257 | `657f522f` | `Row` | `1 / (x**4*(x - 1))` | `-1/x - 1/x**2 - 1/x**3 - 1/x**4 + 1/(x - 1)` |
| 258 | `9c0b9037` | `Row` | `(x + 1) / ((x - 1)**4)` | `1/(x - 1)**3 + 2/(x - 1)**4` |
| 259 | `5c6f7c0e` | `Row` | `1 / (x**2*(x - 1)*(x + 1))` | `-1/x**2 + (1/2)/(x - 1) - (1/2)/(x + 1)` |
| | | | **Irreducible quadratic factors (numeric)** | |
| 260 | `496aee46` | `Row` | `1 / ((x - 1)*(x**2 + 1))` | `(1/2)/(x - 1) - (x + 1)/(2*(x**2 + 1))` |
| 261 | `398cf1f4` | `Row` | `1 / (x*(x**2 + 4))` | `(1/4)/x - x/(4*(x**2 + 4))` |
| 262 | `d029f4e2` | `Row` | `(x + 1) / ((x - 1)*(x**2 + 1))` | `1/(x - 1) - x/(x**2 + 1)` |
| 263 | `d9e75f87` | `Row` | `x**2 / ((x - 1)*(x**2 + 1))` | `(1/2)/(x - 1) + (x + 1)/(2*(x**2 + 1))` |
| 264 | `da3a8573` | `Row` | `1 / ((x + 1)*(x**2 + x + 1))` | `1/(x + 1) - x/(x**2 + x + 1)` |
| 265 | `3d25b8cf` | `Row` | `1 / ((x - 2)*(x**2 + 2*x + 2))` | `(1/10)/(x - 2) - (x + 4)/(10*(x**2 + 2*x + 2))` |
| 266 | `f8c4579d` | `Row` | `(3*x**2 + 2*x + 1) / (x*(x**2 + 1))` | `1/x + (2*x + 2)/(x**2 + 1)` |
| 267 | `a80c03a3` | `Row` | `1 / ((x**2 + 1)*(x**2 + 4))` | `(1/3)/(x**2 + 1) - (1/3)/(x**2 + 4)` |
| 268 | `7a1fe618` | `Row` | `1 / ((x**2 + x + 1)*(x**2 - x + 1))` | `(x + 1)/(2*(x**2 + x + 1)) - (x - 1)/(2*(x**2 - x + 1))` |
| 269 | `66779fb9` | `Row` | `1 / ((x**2 + 1)*(x**2 + 2))` | `1/(x**2 + 1) - 1/(x**2 + 2)` |
| 270 | `89b5522f` | `Row` | `x / ((x**2 + x + 1)*(x**2 - x + 1))` | `-(1/2)/(x**2 + x + 1) + (1/2)/(x**2 - x + 1)` |
| 271 | `bc82bfbc` | `Row` | `(x**2 + 1) / ((x**2 + x + 1)*(x**2 - x + 1))` | `(1/2)/(x**2 + x + 1) + (1/2)/(x**2 - x + 1)` |
| 272 | `c30db99b` | `Row` | `(x + 2) / ((x - 1)*(x - 2)*(x**2 + 1))` | `-(3/2)/(x - 1) + (4/5)/(x - 2) + (7*x - 1)/(10*(x**2 + 1))` |
| 273 | `2273bf7c` | `Row` | `1 / (x*(x - 1)*(x**2 + 1))` | `-1/x + (1/2)/(x - 1) + (x - 1)/(2*(x**2 + 1))` |
| 274 | `5caffe35` | `Row` | `1 / ((x - 1)*(x**2 + x + 1))` | `(1/3)/(x - 1) - (x + 2)/(3*(x**2 + x + 1))` |
| 275 | `f280f581` | `Row` | `(x + 3) / ((x + 2)*(x**2 + 9))` | `(1/13)/(x + 2) - (x - 15)/(13*(x**2 + 9))` |
| 276 | `e535ae90` | `Row` | `1 / ((x**2 + 2*x + 5)*x)` | `-(x + 2)/(5*(x**2 + 2*x + 5)) + (1/5)/x` |
| 277 | `68613f9e` | `Row` | `4 / ((x - 1)*(x + 1)*(x**2 + 1))` | `1/(x - 1) - 1/(x + 1) - 2/(x**2 + 1)` |
| 278 | `082dc388` | `Row` | `1 / ((x**2 + 1)*(x**2 + 9))` | `(1/8)/(x**2 + 1) - (1/8)/(x**2 + 9)` |
| 279 | `1e74092a` | `Row` | `(x**2 + x + 1) / ((x - 1)*(x**2 + 4))` | `(3/5)/(x - 1) + (2*x + 7)/(5*(x**2 + 4))` |
| 280 | `6ed6754b` | `Row` | `1 / ((x**2 + 1)*(x - 1)*(x + 1))` | `-(1/2)/(x**2 + 1) + (1/4)/(x - 1) - (1/4)/(x + 1)` |
| 281 | `fb8e8576` | `Row` | `(x**3 + 1) / ((x**2 + 1)*(x**2 + 4))` | `-(x - 1)/(3*(x**2 + 1)) + (4*x - 1)/(3*(x**2 + 4))` |
| | | | **Repeated irreducible quadratic factors (numeric)** | |
| 282 | `77b5f68b` | `Row` | `1 / ((x**2 + 1)**2)` | `1/(x**2 + 1)**2` |
| 283 | `ddad6b15` | `Row` | `1 / (x*(x**2 + 1)**2)` | `1/x - x/(x**2 + 1) - x/(x**2 + 1)**2` |
| 284 | `a8055537` | `Row` | `(x + 1) / ((x**2 + 1)**2)` | `(x + 1)/(x**2 + 1)**2` |
| 285 | `c8115154` | `Row` | `x**2 / ((x**2 + 1)**2)` | `1/(x**2 + 1) - 1/(x**2 + 1)**2` |
| 286 | `c55b21c6` | `Row` | `1 / ((x - 1)*(x**2 + 1)**2)` | `(1/4)/(x - 1) - (x + 1)/(4*(x**2 + 1)) - (x + 1)/(2*(x**2 + 1)**2)` |
| 287 | `9bb86dce` | `Row` | `1 / ((x**2 + 1)**3)` | `1/(x**2 + 1)**3` |
| 288 | `dd7bafaf` | `Row` | `(4*x**3 + 3*x**2 + 2*x + 1) / ((x**2 + 1)**2)` | `(4*x + 3)/(x**2 + 1) - (2*x + 2)/(x**2 + 1)**2` |
| 289 | `7ae56239` | `Row` | `x / ((x**2 + 1)**3)` | `x/(x**2 + 1)**3` |
| 290 | `15d0b6fe` | `Row` | `1 / ((x**2 + x + 1)**2)` | `1/(x**2 + x + 1)**2` |
| 291 | `0c951f14` | `Row` | `1 / (x*(x**2 + x + 1)**2)` | `1/x - (x + 1)/(x**2 + x + 1) - (x + 1)/(x**2 + x + 1)**2` |
| 292 | `5cf1e96b` | `Row` | `(x**2 + x + 1) / ((x**2 + x + 1)**2)` | `1/(x**2 + x + 1)` |
| 293 | `129fe431` | `Row` | `1 / ((x**2 + 1)**2*(x**2 + 4))` | `-(1/9)/(x**2 + 1) + (1/3)/(x**2 + 1)**2 + (1/9)/(x**2 + 4)` |
| 294 | `0e6e24b3` | `Row` | `1 / ((x**2 + 1)**2*(x - 2))` | `-(x + 2)/(25*(x**2 + 1)) - (x + 2)/(5*(x**2 + 1)**2) + (1/25)/(x - 2)` |
| 295 | `f9ad5d09` | `Row` | `1 / ((x**2 + 1)**2*(x**2 + 2)**2)` | `-2/(x**2 + 1) + 1/(x**2 + 1)**2 + 2/(x**2 + 2) + 1/(x**2 + 2)**2` |
| 296 | `0353fab8` | `Row` | `(x**4 + 3*x**3 + x**2 + 2) / ((x**2 + x + 2)**2)` | `1 + (x - 5)/(x**2 + x + 2) - (x - 8)/(x**2 + x + 2)**2` |
| 297 | `271cd8cd` | `Row` | `1 / (x**2*(x**2 + 1)**2)` | `1/x**2 - 1/(x**2 + 1) - 1/(x**2 + 1)**2` |
| 298 | `5e0bb028` | `Row` | `(x**4 + 1) / ((x**2 + 1)**3)` | `1/(x**2 + 1) - 2/(x**2 + 1)**2 + 2/(x**2 + 1)**3` |
| 299 | `86aaab6c` | `Row` | `1 / ((x**2 + 2)**2)` | `1/(x**2 + 2)**2` |
| | | | **Improper fractions (division first)** | |
| 300 | `2d7afce6` | `Row` | `(x**2 + 1) / (x - 1)` | `x + 1 + 2/(x - 1)` |
| 301 | `ec234425` | `Row` | `x**3 / ((x**2 + 1))` | `x - x/(x**2 + 1)` |
| 302 | `bbc659da` | `Row` | `(x**3 + x**2 + x + 1) / ((x - 1)*(x - 2))` | `x + 4 - 4/(x - 1) + 15/(x - 2)` |
| 303 | `e74f95dd` | `Row` | `x**4 / ((x - 1)*(x + 1))` | `x**2 + 1 + (1/2)/(x - 1) - (1/2)/(x + 1)` |
| 304 | `b3fb56e2` | `Row` | `(x**3 + x**2 + 3*x + 2) / (x*(x - 1))` | `x + 2 - 2/x + 7/(x - 1)` |
| 305 | `ef511f5b` | `Row` | `(x**4 + 1) / (x - 2)` | `x**3 + 2*x**2 + 4*x + 8 + 17/(x - 2)` |
| 306 | `e5d32fb9` | `Row` | `x**3 / ((x - 1)**2)` | `x + 2 + 3/(x - 1) + 1/(x - 1)**2` |
| 307 | `04f2a38e` | `Row` | `x**5 / ((x - 1)*(x + 1))` | `x**3 + x + (1/2)/(x - 1) + (1/2)/(x + 1)` |
| 308 | `5e13ccc5` | `Row` | `(5*x**4 + 4*x**3 + 3*x**2 + 2*x + 1) / (x*(x**2 + 1))` | `5*x + 4 + 1/x - (3*x + 2)/(x**2 + 1)` |
| 309 | `43f538e1` | `Row` | `x**2 / (x - 1)` | `x + 1 + 1/(x - 1)` |
| 310 | `661f7433` | `Row` | `x**3 / ((x - 1)*(x - 2))` | `x + 3 - 1/(x - 1) + 8/(x - 2)` |
| 311 | `a790c6c0` | `Row` | `(x**2 + x + 1) / (x*(x - 1))` | `1 - 1/x + 3/(x - 1)` |
| 312 | `e2fbd0b6` | `Row` | `x**4 / ((x**2 + 1)**2)` | `1 - 2/(x**2 + 1) + 1/(x**2 + 1)**2` |
| 313 | `da91c841` | `Row` | `(x**3 + 1) / ((x - 1)*(x + 1))` | `x + 1/(x - 1)` |
| 314 | `12997739` | `Row` | `x**2 / (x**2)` | `1` |
| 315 | `2808d63f` | `Row` | `(x**4 + 2*x**3 + 3*x**2 + 4*x + 5) / ((x - 1)*(x**2 + 1))` | `x + 3 + (15/2)/(x - 1) - (5*x + 1)/(2*(x**2 + 1))` |
| 316 | `4a8b6d93` | `Row` | `x**6 / ((x - 1)*(x - 2)*(x - 3))` | `x**3 + 6*x**2 + 25*x + 90 + (1/2)/(x - 1) - 64/(x - 2) + (729/2)/(x - 3)` |


#### P04.C06 Roots of Unity, Cyclotomic and Binomial Denominators  (leaves 317..347, 31 leaves)

| ord | key | kind | expression | partial fraction expansion |
|---:|:---|:---|:---|:---|
| | | | **Low-degree binomials (real form)** | |
| 317 | `c86c088b` | `Row` | `1 / (x**3 - 1)` | `(1/3)/(x - 1) - (x + 2)/(3*(x**2 + x + 1))` |
| 318 | `c6d80961` | `Row` | `1 / (x**3 + 1)` | `(1/3)/(x + 1) - (x - 2)/(3*(x**2 - x + 1))` |
| 319 | `0989518c` | `Row` | `1 / (x**3 - a**3)` | `1/(3*a**2*(x - a)) - (x + 2*a)/(3*a**2*(x**2 + a*x + a**2))` |
| 320 | `c603af22` | `Row` | `1 / (x**3 + a**3)` | `1/(3*a**2*(x + a)) - (x - 2*a)/(3*a**2*(x**2 - a*x + a**2))` |
| 321 | `d09875c6` | `Row` | `x / (x**3 - 1)` | `(1/3)/(x - 1) - (x - 1)/(3*(x**2 + x + 1))` |
| 322 | `2b84dfce` | `Row` | `x**2 / (x**3 - 1)` | `(1/3)*(1/(x - 1) + (2*x + 1)/(x**2 + x + 1))` |
| 323 | `153be2c0` | `Row` | `x**2 / (x**3 + 1)` | `(1/3)*(1/(x + 1) + (2*x - 1)/(x**2 - x + 1))` |
| 324 | `da4fab18` | `Row` | `x / (x**3 + 1)` | `-(1/3)/(x + 1) + (x + 1)/(3*(x**2 - x + 1))` |
| 325 | `1add4b3a` | `Row` | `1 / (x**4 + 1)` | `(x + sqrt(2))/(2*sqrt(2)*(x**2 + sqrt(2)*x + 1)) - (x - sqrt(2))/(2*sqrt(2)*(x**2 - sqrt(2)*x + 1))` |
| 326 | `1c93196b` | `Row` | `x / (x**4 + 1)` | `(1/(2*sqrt(2)))*(1/(x**2 - sqrt(2)*x + 1) - 1/(x**2 + sqrt(2)*x + 1))` |
| 327 | `57cf02f3` | `Row` | `x**2 / (x**4 + 1)` | `(1/(2*sqrt(2)))*(x/(x**2 - sqrt(2)*x + 1) - x/(x**2 + sqrt(2)*x + 1))` |
| 328 | `f0092a3a` | `Row` | `x**3 / (x**4 + 1)` | `(1/4)*((2*x - sqrt(2))/(x**2 - sqrt(2)*x + 1) + (2*x + sqrt(2))/(x**2 + sqrt(2)*x + 1))` |
| 329 | `2860de00` | `Row` | `1 / (x**4 + a**4)` | `(1/(2*sqrt(2)*a**3))*((x + sqrt(2)*a)/(x**2 + sqrt(2)*a*x + a**2) - (x - sqrt(2)*a)/(x**2 - sqrt(2)*a*x + a**2))` |
| 330 | `38a7b1f9` | `Row` | `1 / (x**4 + x**2 + 1)` | `(1/2)*((x + 1)/(x**2 + x + 1) - (x - 1)/(x**2 - x + 1))` |
| 331 | `8ed135e3` | `Row` | `1 / (x**4 + 4)` | `(x + 2)/(8*(x**2 + 2*x + 2)) - (x - 2)/(8*(x**2 - 2*x + 2))` |
| 332 | `7b14cede` | `Row` | `1 / (x**4 + 4*a**4)` | `(x + 2*a)/(8*a**3*(x**2 + 2*a*x + 2*a**2)) - (x - 2*a)/(8*a**3*(x**2 - 2*a*x + 2*a**2))` |
| 333 | `dc727d46` | `Row` | `1 / (x**6 - 1)` | `(1/6)*(1/(x - 1) - 1/(x + 1)) - (x + 2)/(6*(x**2 + x + 1)) + (x - 2)/(6*(x**2 - x + 1))` |
| 334 | `e629b298` | `Row` | `1 / (x**6 + 1)` | `1/(3*(x**2 + 1)) + (2 - sqrt(3)*x)/(6*(x**2 - sqrt(3)*x + 1)) + (2 + sqrt(3)*x)/(6*(x**2 + sqrt(3)*x + 1))` |
| 335 | `3f4233d0` | `Row` | `1 / (x**8 - 1)` | `1/(8*(x - 1)) - 1/(8*(x + 1)) - 1/(4*(x**2 + 1)) + (x - sqrt(2))/(4*sqrt(2)*(x**2 - sqrt(2)*x + 1)) - (x + sqrt(2))/(4*sqrt(2)*(x**2 + sqrt(2)*x + 1))` |
| | | | **General n over C and real form** | |
| 336 | `9666c2ad` | `Row` | `1 / (x**n - 1) (over C, omega = e**(2*pi*i/n))` | `(1/n)*sum_(k=0..n-1) omega**k/(x - omega**k)` |
| 337 | `d628531a` | `Row` | `x**m / (x**n - 1) (0 <= m < n, over C)` | `(1/n)*sum_(k=0..n-1) omega**(k*(m+1))/(x - omega**k)` |
| 338 | `ddd35c44` | `Row` | `1 / (x**n + 1) (over C, zeta_k = e**(i*pi*(2k+1)/n))` | `-(1/n)*sum_(k=0..n-1) zeta_k/(x - zeta_k)` |
| 339 | `459df4c4` | `Row` | `x**m / (x**n + 1) (0 <= m < n, over C)` | `-(1/n)*sum_(k=0..n-1) zeta_k**(m+1)/(x - zeta_k)` |
| 340 | `0f79e953` | `Row` | `1 / (x**n - a**n) (over C, a != 0)` | `(1/(n*a**(n-1)))*sum_(k=0..n-1) omega**k/(x - a*omega**k)` |
| 341 | `99180858` | `Row` | `1 / (x**n - 1) (n odd, real form)` | `(1/n)/(x - 1) + (2/n)*sum_(k=1..(n-1)/2) (cos(2*pi*k/n)*x - 1)/(x**2 - 2*cos(2*pi*k/n)*x + 1)` |
| 342 | `ffb6573d` | `Row` | `1 / (x**n - 1) (n even, real form)` | `(1/n)/(x - 1) - (1/n)/(x + 1) + (2/n)*sum_(k=1..n/2-1) (cos(2*pi*k/n)*x - 1)/(x**2 - 2*cos(2*pi*k/n)*x + 1)` |
| 343 | `ac2c067e` | `Row` | `1 / (x**n + 1) (n odd, real form)` | `(1/n)/(x + 1) - (2/n)*sum_(k=0..(n-3)/2) (cos(pi*(2k+1)/n)*x - 1)/(x**2 - 2*cos(pi*(2k+1)/n)*x + 1)` |
| 344 | `4d765d5b` | `Row` | `1 / (x**n + 1) (n even, real form)` | `-(2/n)*sum_(k=0..n/2-1) (cos(pi*(2k+1)/n)*x - 1)/(x**2 - 2*cos(pi*(2k+1)/n)*x + 1)` |
| 345 | `087d7fb7` | `Row` | `x**n - 1 (factorization)` | `prod_(d\|n) Phi_d(x) (cyclotomic polynomials, irreducible over Q); 1/(x**n - 1) over Q has one term per divisor d of n with denominator Phi_d` |
| 346 | `8b7a2d3c` | `Row` | `n*x**(n-1) / (x**n - 1)` | `sum_(k=0..n-1) 1/(x - omega**k)` |
| 347 | `0e30c3fb` | `Row` | `1 / (x**n - 1) (coefficient at x = 1)` | `residue 1/n at x = 1 (Q'(1) = n); residue at omega**k is omega**k/n` |


#### P04.C07 Mittag-Leffler Expansions of Meromorphic Functions  (leaves 348..377, 30 leaves)

| ord | key | kind | expression | pole (partial fraction) expansion |
|---:|:---|:---|:---|:---|
| | | | **Circular functions (pi z form)** | |
| 348 | `77332358` | `Row` | `pi*cot(pi*z)` | `1/z + sum_(n=1..inf) 2*z/(z**2 - n**2) = lim_(N->inf) sum_(n=-N..N) 1/(z - n), z not in Z` |
| 349 | `61d2c33d` | `Row` | `pi*csc(pi*z)` | `1/z + sum_(n=1..inf) (-1)**n * 2*z/(z**2 - n**2) = sum_(n=-inf..inf) (-1)**n/(z - n), z not in Z` |
| 350 | `fbbffc81` | `Row` | `pi*tan(pi*z)` | `sum_(n=1..inf) 2*z/((n - 1/2)**2 - z**2), z not in Z + 1/2` |
| 351 | `9cf86a43` | `Row` | `pi*sec(pi*z)` | `sum_(n=1..inf) (-1)**(n-1)*(2*n - 1)/((n - 1/2)**2 - z**2), z not in Z + 1/2` |
| 352 | `86c14caf` | `Row` | `pi**2/sin(pi*z)**2` | `sum_(n=-inf..inf) 1/(z - n)**2 (absolutely convergent), z not in Z` |
| 353 | `55000740` | `Row` | `pi**2/cos(pi*z)**2` | `sum_(n=-inf..inf) 1/(z - n - 1/2)**2, z not in Z + 1/2` |
| 354 | `4287f254` | `Row` | `pi*cot(pi*z) (Taylor form)` | `1/z - 2*sum_(k=1..inf) zeta(2k)*z**(2k-1), 0 < \|z\| < 1` |
| 355 | `e731c801` | `Row` | `pi*csc(pi*z) (Taylor form)` | `1/z + 2*sum_(k=1..inf) (1 - 2**(1-2k))*zeta(2k)*z**(2k-1), 0 < \|z\| < 1` |
| 356 | `014c8ef5` | `Row` | `pi*tan(pi*z) (Taylor form)` | `2*sum_(k=1..inf) (2**(2k) - 1)*zeta(2k)*z**(2k-1), \|z\| < 1/2` |
| 357 | `1b2690a9` | `Row` | `1/(sin(z)*cos(z))` | `tan(z) + cot(z) = 2/sin(2*z)` |
| 358 | `c8c9fbd1` | `Row` | `1/sin(z)**2 + 1/cos(z)**2` | `1/(sin(z)**2*cos(z)**2) (sec**2 + csc**2 identity)` |
| | | | **Hyperbolic and exponential functions** | |
| 359 | `b91c3618` | `Row` | `coth(z)` | `1/z + sum_(n=1..inf) 2*z/(z**2 + n**2*pi**2), z not in i*pi*Z` |
| 360 | `318bf645` | `Row` | `csch(z)` | `1/z + sum_(n=1..inf) (-1)**n * 2*z/(z**2 + n**2*pi**2), z not in i*pi*Z` |
| 361 | `93e8b8ed` | `Row` | `tanh(z)` | `sum_(n=1..inf) 2*z/(z**2 + (n - 1/2)**2*pi**2), z not in i*pi*(Z + 1/2)` |
| 362 | `ed7c6da3` | `Row` | `sech(z)` | `pi*sum_(n=1..inf) (-1)**(n-1)*(2*n - 1)/(z**2 + (n - 1/2)**2*pi**2), z not in i*pi*(Z + 1/2)` |
| 363 | `1bfe116a` | `Row` | `1/sinh(z)**2` | `sum_(n=-inf..inf) 1/(z + i*n*pi)**2` |
| 364 | `71fe4d05` | `Row` | `1/(e**z - 1)` | `1/z - 1/2 + sum_(n=1..inf) 2*z/(z**2 + 4*n**2*pi**2), z not in 2*pi*i*Z` |
| 365 | `fbb64bd7` | `Row` | `1/(e**z + 1)` | `1/2 - sum_(n=1..inf) 2*z/(z**2 + (2*n - 1)**2*pi**2), z not in i*pi*(2Z + 1)` |
| 366 | `aa002b5d` | `Row` | `z/(e**z - 1) (Bernoulli generating function)` | `1 - z/2 + sum_(n=1..inf) 2*z**2/(z**2 + 4*n**2*pi**2), \|z\| < 2*pi` |
| | | | **Gamma, digamma and Beta** | |
| 367 | `1bde26c7` | `Row` | `Gamma(z)` | `sum_(n=0..inf) (-1)**n/(n!*(z + n)) + integral(1..inf) t**(z-1)*e**(-t) dt (entire part), poles at z = -n with residue (-1)**n/n!` |
| 368 | `24a8b7ab` | `Row` | `psi(z) (digamma)` | `-gamma_E + sum_(n=0..inf) (1/(n + 1) - 1/(z + n)), z not in {0, -1, -2, ...}` |
| 369 | `b34bb5b8` | `Row` | `psi'(z) (trigamma)` | `sum_(n=0..inf) 1/(z + n)**2, z not in {0, -1, -2, ...}` |
| 370 | `71713242` | `Row` | `psi**(m)(z) (polygamma)` | `(-1)**(m+1)*m!*sum_(n=0..inf) 1/(z + n)**(m+1), m >= 1` |
| 371 | `4caa0c08` | `Row` | `psi(1 - z) - psi(z)` | `pi*cot(pi*z) (reflection, z not in Z)` |
| 372 | `b92fb9c0` | `Row` | `Beta(x, y) (poles in x)` | `sum_(n=0..inf) (-1)**n*C(y - 1, n)/(x + n), x not in {0, -1, ...}, residue at x = -n is (-1)**n*C(y-1, n)` |
| 373 | `11e6eb44` | `Row` | `x*(x + 1)*...*(x + n) reciprocal` | `n!/(x*(x + 1)*...*(x + n)) = sum_(k=0..n) (-1)**k*C(n, k)/(x + k)` |
| 374 | `0d830163` | `Row` | `1/Gamma(z)` | `entire; no poles; Weierstrass product z*e**(gamma_E*z)*prod_(n>=1) (1 + z/n)*e**(-z/n)` |
| 375 | `b0a6cc9f` | `Row` | `Gamma(z)*Gamma(1 - z)` | `pi/sin(pi*z) = sum_(n=-inf..inf) (-1)**n/(z - n)` |
| 376 | `7c181aa8` | `Row` | `sum_(n=0..inf) 1/((n + a)*(n + b)) (a != b)` | `(psi(b) - psi(a))/(b - a) (a, b not in {0, -1, ...})` |
| 377 | `eea2d579` | `Row` | `sum_(n=0..inf) 1/(n + a)**2` | `psi'(a) (a > 0)` |


### Part P05 — INTEGRATION OF RATIONAL FUNCTIONS  (leaves 378..509)


#### P05.C01 Integration Algorithms and Rules  (leaves 378..400, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 378 | `7f6b5899` | `Rule` | `Rational Integration Theorem (Liouville form)` | `integral P/Q dx = (rational function) + sum_i c_i*ln(v_i(x)) with v_i polynomials, c_i constants (algebraic over the coefficient field): the log part comes from simple residues, the rational part from higher-order poles` |
| 379 | `1ff55f14` | `Rule` | `Step 1 (polynomial part)` | `P/Q = S + R/Q by Euclidean division; integral S dx termwise: integral x**k dx = x**(k+1)/(k+1)` |
| 380 | `1e2ecd33` | `Rule` | `Step 2 (factor and decompose)` | `partial fractions over R: A/(x - r)**j and (B*x + C)/(x**2 + p*x + q)**j` |
| 381 | `bb857973` | `Rule` | `Linear Pole Integrals` | `integral A/(x - r) dx = A*ln(\|x - r\|); integral A/(x - r)**j dx = -A/((j - 1)*(x - r)**(j-1)) for j >= 2` |
| 382 | `f0f601d1` | `Rule` | `Quadratic Term Split` | `(B*x + C)/(x**2 + p*x + q) = (B/2)*(2*x + p)/(x**2 + p*x + q) + (C - B*p/2)/(x**2 + p*x + q): log term plus arctan term` |
| 383 | `80581ce1` | `Rule` | `Completed Square` | `x**2 + p*x + q = (x + p/2)**2 + D**2 with D**2 = q - p**2/4 > 0; integral dx/((x + p/2)**2 + D**2) = (1/D)*atan((x + p/2)/D)` |
| 384 | `9288ad2f` | `Rule` | `Quadratic Reduction Formula: I_n = integral dx/(x**2 + a**2)**n` | `I_n = x/(2*a**2*(n-1)*(x**2 + a**2)**(n-1)) + (2*n - 3)/(2*a**2*(n-1)) * I_(n-1), I_1 = (1/a)*atan(x/a)` |
| 385 | `98e4c551` | `Rule` | `Odd Quadratic Power Integral` | `integral x dx/(x**2 + a**2)**n = -1/(2*(n-1)*(x**2 + a**2)**(n-1)) for n >= 2; = (1/2)*ln(x**2 + a**2) for n = 1` |
| 386 | `ab77499c` | `Rule` | `General Quadratic Reduction` | `J_n = integral dx/(a*x**2 + b*x + c)**n, D = 4*a*c - b**2: J_n = (2*a*x + b)/((n-1)*D*(a*x**2 + b*x + c)**(n-1)) + (2*(2*n - 3)*a)/((n-1)*D) * J_(n-1)` |
| 387 | `7f52d2a6` | `Rule` | `Hermite Reduction` | `with Q = Q_1*Q_2**... (squarefree factorization Q = prod_k q_k**k): integral P/Q dx = A/B + integral C/D dx with B = gcd(Q, Q'), D = Q/B squarefree, deg A < deg B, deg C < deg D; the rational part A/B is computed by linear algebra or by Hermite's iterative reduction without factoring Q` |
| 388 | `de9edc30` | `Rule` | `Horowitz-Ostrogradsky Formula` | `integral P/Q dx = A/B + integral C/D dx with B = gcd(Q, Q'), D = Q/B, deg A < deg B, deg C < deg D; differentiating gives the polynomial identity P = A'*D - A*(B'*D/B) + C*B (B'*D/B is a polynomial), a linear system for the coefficients of A and C` |
| 389 | `c573a389` | `Rule` | `Rothstein-Trager Theorem` | `for squarefree D (monic), deg C < deg D: integral C/D dx = sum_(alpha) alpha*ln(v_alpha(x)) summed over distinct roots alpha of R(z) = Res_x(D(x), C(x) - z*D'(x)), v_alpha = gcd(D(x), C(x) - alpha*D'(x)); log part is elementary with algebraic coefficients` |
| 390 | `6d9543a0` | `Rule` | `Rothstein-Trager Resultant Condition` | `the integral lies in K(x) + sum c_i ln v_i with all c_i in K iff all roots of the Rothstein-Trager resultant R(z) are in K; the minimal field extension needed is the splitting field of R` |
| 391 | `aaaa0499` | `Rule` | `Lazard-Rioboo-Trager Algorithm` | `log part without algebraic extension arithmetic: write the Rothstein-Trager resultant R(z) = prod_i R_i(z)**i (squarefree factorization) and let S_i(z, x) be the subresultant of D and C - z*D' of degree i in x; then integral C/D dx = sum_i sum_(R_i(alpha)=0) alpha*ln(S_i(alpha, x)) + (rational part is zero for squarefree D)` |
| 392 | `8e9b96a2` | `Rule` | `Bronstein Algorithm (rational part, Hermite)` | `Bronstein's treatment of Hermite reduction with Mack's linear version: reduce poles of order > 1 using Bezout relations s*D + t*D' = 1 to lower order, repeating until Q squarefree` |
| 393 | `c62a6b4f` | `Rule` | `Trager Log Part via Residues` | `log coefficients are the residues of C/D at its simple poles: C(r)/D'(r) for each root r of D; integral C/D = sum_r (C(r)/D'(r))*ln(x - r)` |
| 394 | `a01ce859` | `Rule` | `Real Form of Complex Logs` | `for a conjugate pair of simple poles r = a + i*b (b > 0) with residue c = u + i*v: c*ln(x - r) + conj(c)*ln(x - conj(r)) = u*ln((x - a)**2 + b**2) - 2*v*atan((x - a)/b) + const` |
| 395 | `f5b27729` | `Rule` | `Definite Integral via Residues` | `integral(-inf..inf) P/Q dx = 2*pi*i*sum_(Im r > 0) Res(P/Q, r) when deg Q >= deg P + 2 and Q has no real zeros` |
| 396 | `dbcba6f9` | `Rule` | `Principal Value with Real Poles` | `PV integral(-inf..inf) P/Q dx = 2*pi*i*sum_(Im r > 0) Res + pi*i*sum_(r real) Res(P/Q, r) for simple real poles, deg Q >= deg P + 2` |
| 397 | `bb14c620` | `Rule` | `Fourier Type Integral of Rational` | `integral(-inf..inf) P/Q * e**(i*k*x) dx = 2*pi*i*sum_(Im r > 0) Res(P/Q * e**(i*k*x), r) for k > 0 and deg Q >= deg P + 1 (Jordan's lemma)` |
| 398 | `bac20709` | `Rule` | `Rational Function of e**x or t = tan(x/2): integral R(sin x, cos x) dx with t = tan(x/2): sin x = 2t/(1 + t**2), cos x = (1 - t**2)/(1 + t**2), dx = 2 dt/(1 + t**2)` | `rational integral in t` |
| 399 | `6a4cb5a1` | `Rule` | `Substitution u = e**x: integral R(e**x) dx = integral R(u)/u du` | `rational integral` |
| 400 | `64f62f18` | `Rule` | `Euler Substitution and Rational Parametrization` | `integral R(x, sqrt(a*x**2 + b*x + c)) dx reduces to a rational integral by Euler substitutions sqrt(a*x**2 + b*x + c) = t - sqrt(a)*x (a > 0), = x*t + sqrt(c) (c > 0), = t*(x - x_0) (real roots)` |


#### P05.C02 Antiderivatives of Elementary Rational Functions  (leaves 401..469, 69 leaves)

| ord | key | kind | expression | antiderivative |
|---:|:---|:---|:---|:---|
| | | | **Simple poles and linear denominators** | |
| 401 | `25189ee6` | `Row` | `integral 1 / (x - a) dx` | `ln(\|x - a\|) + C` |
| 402 | `cb9649e2` | `Row` | `integral 1 / (a - x) dx` | `-ln(\|a - x\|) + C` |
| 403 | `26093142` | `Row` | `integral 1 / (p*x + q) dx` | `(1/p)*ln(\|p*x + q\|) + C` |
| 404 | `081d22f8` | `Row` | `integral 1 / (x - a)**2 dx` | `-1/(x - a) + C` |
| 405 | `7664be13` | `Row` | `integral 1 / (x - a)**3 dx` | `-1/(2*(x - a)**2) + C` |
| 406 | `482d1868` | `Row` | `integral (p*x + q) / (x - a) dx` | `p*x + (p*a + q)*ln(\|x - a\|) + C` |
| 407 | `5deeeb4d` | `Row` | `integral x / (x - a)**2 dx` | `ln(\|x - a\|) - a/(x - a) + C` |
| 408 | `e5b06c4d` | `Row` | `integral x**2 / (x - a) dx` | `x**2/2 + a*x + a**2*ln(\|x - a\|) + C` |
| 409 | `771c133b` | `Row` | `integral 1 / (x*(x + a)) dx` | `(1/a)*ln(\|x/(x + a)\|) + C` |
| 410 | `3ea6b3df` | `Row` | `integral 1 / ((x - a)*(x - b)) dx` | `(1/(a - b))*ln(\|(x - a)/(x - b)\|) + C` |
| 411 | `eda24414` | `Row` | `integral x / ((x - a)*(x - b)) dx` | `(a*ln(\|x - a\|) - b*ln(\|x - b\|))/(a - b) + C` |
| 412 | `e3fded46` | `Row` | `integral 1 / (x**2 - a**2) dx` | `(1/(2*a))*ln(\|(x - a)/(x + a)\|) + C` |
| 413 | `88b1a9b0` | `Row` | `integral 1 / (a**2 - x**2) dx` | `(1/(2*a))*ln(\|(a + x)/(a - x)\|) + C` |
| 414 | `aace9ef1` | `Row` | `integral x / (x**2 - a**2) dx` | `(1/2)*ln(\|x**2 - a**2\|) + C` |
| 415 | `736ef3fb` | `Row` | `integral 1 / (x*(x - a)**2) dx` | `(1/a**2)*ln(\|x/(x - a)\|) - 1/(a*(x - a)) + C` |
| 416 | `8446b9ed` | `Row` | `integral 1 / (x**2*(x - a)) dx` | `(1/a**2)*ln(\|(x - a)/x\|) + 1/(a*x) + C` |
| 417 | `bbbd8b7d` | `Row` | `integral 1 / (x*(x - a)*(x - b)) dx` | `ln(\|x\|)/(a*b) + ln(\|x - a\|)/(a*(a - b)) + ln(\|x - b\|)/(b*(b - a)) + C` |
| 418 | `8c4aadf2` | `Row` | `integral 1 / (x**3 - x) dx` | `(1/2)*ln(\|(x**2 - 1)/x**2\|) + C` |
| 419 | `c66a8d55` | `Row` | `integral 1 / (x*(x**2 - a**2)) dx` | `(1/(2*a**2))*ln(\|(x**2 - a**2)/x**2\|) + C` |
| 420 | `64024a83` | `Row` | `integral 1 / ((x - a)**2*(x - b)**2) dx` | `-(1/(a - b)**2)*(1/(x - a) + 1/(x - b)) - (2/(a - b)**3)*ln(\|(x - a)/(x - b)\|) + C` |
| | | | **Quadratic denominators with no real roots** | |
| 421 | `7e1a1ad0` | `Row` | `integral 1 / (x**2 + a**2) dx` | `(1/a)*atan(x/a) + C` |
| 422 | `23c8d427` | `Row` | `integral x / (x**2 + a**2) dx` | `(1/2)*ln(x**2 + a**2) + C` |
| 423 | `8136354d` | `Row` | `integral 1 / (x**2 + b*x + c) dx (b**2 < 4*c)` | `(2/sqrt(4*c - b**2))*atan((2*x + b)/sqrt(4*c - b**2)) + C` |
| 424 | `57b17feb` | `Row` | `integral (p*x + q) / (x**2 + b*x + c) dx (b**2 < 4*c)` | `(p/2)*ln(x**2 + b*x + c) + ((2*q - p*b)/sqrt(4*c - b**2))*atan((2*x + b)/sqrt(4*c - b**2)) + C` |
| 425 | `a14ef2b0` | `Row` | `integral 1 / (x**2 + 1) dx` | `atan(x) + C` |
| 426 | `9ad9b1ce` | `Row` | `integral 1 / (x**2 + 2*x + 2) dx` | `atan(x + 1) + C` |
| 427 | `a2b6fa61` | `Row` | `integral 1 / (x**2 + 4) dx` | `(1/2)*atan(x/2) + C` |
| 428 | `bac1c6c7` | `Row` | `integral 1 / (a*x**2 + 1) dx (a > 0)` | `(1/sqrt(a))*atan(sqrt(a)*x) + C` |
| 429 | `2817831b` | `Row` | `integral 1 / (x**2 - 2*x + 5) dx` | `(1/2)*atan((x - 1)/2) + C` |
| 430 | `b0cf5fc6` | `Row` | `integral (2*x + 3) / (x**2 + 3*x + 5) dx` | `ln(x**2 + 3*x + 5) + C` |
| 431 | `fcfe94a0` | `Row` | `integral x / (x**2 + x + 1) dx` | `(1/2)*ln(x**2 + x + 1) - (1/sqrt(3))*atan((2*x + 1)/sqrt(3)) + C` |
| 432 | `ef72045f` | `Row` | `integral x**2 / (x**2 + a**2) dx` | `x - a*atan(x/a) + C` |
| 433 | `829c0c83` | `Row` | `integral 1 / (x*(x**2 + a**2)) dx` | `(1/(2*a**2))*ln(x**2/(x**2 + a**2)) + C` |
| 434 | `c784fe3b` | `Row` | `integral 1 / (x**2*(x**2 + a**2)) dx` | `-1/(a**2*x) - (1/a**3)*atan(x/a) + C` |
| 435 | `206980a9` | `Row` | `integral 1 / ((x - r)*(x**2 + a**2)) dx` | `(1/(r**2 + a**2))*(ln(\|x - r\|) - (1/2)*ln(x**2 + a**2) - (r/a)*atan(x/a)) + C` |
| 436 | `21e83a1d` | `Row` | `integral 1 / ((x**2 + a**2)*(x**2 + b**2)) dx` | `(1/(b**2 - a**2))*((1/a)*atan(x/a) - (1/b)*atan(x/b)) + C` |
| 437 | `41e3e6aa` | `Row` | `integral x**2 / ((x**2 + a**2)*(x**2 + b**2)) dx` | `(1/(a**2 - b**2))*(a*atan(x/a) - b*atan(x/b)) + C` |
| 438 | `78c5e517` | `Row` | `integral 1 / (x**2 + p*x + q) dx (p**2 > 4*q)` | `(1/sqrt(p**2 - 4*q))*ln(\|(2*x + p - sqrt(p**2 - 4*q))/(2*x + p + sqrt(p**2 - 4*q))\|) + C` |
| 439 | `b138ca82` | `Row` | `integral 1 / (x**2 + p*x + q) dx (p**2 = 4*q)` | `-2/(2*x + p) + C` |
| | | | **Repeated quadratic denominators** | |
| 440 | `38ca00c2` | `Row` | `integral 1 / (x**2 + a**2)**2 dx` | `x/(2*a**2*(x**2 + a**2)) + (1/(2*a**3))*atan(x/a) + C` |
| 441 | `a7252395` | `Row` | `integral 1 / (x**2 + a**2)**3 dx` | `x/(4*a**2*(x**2 + a**2)**2) + 3*x/(8*a**4*(x**2 + a**2)) + (3/(8*a**5))*atan(x/a) + C` |
| 442 | `05591dc8` | `Row` | `integral 1 / (x**2 + a**2)**4 dx` | `x/(6*a**2*(x**2 + a**2)**3) + 5*x/(24*a**4*(x**2 + a**2)**2) + 5*x/(16*a**6*(x**2 + a**2)) + (5/(16*a**7))*atan(x/a) + C` |
| 443 | `047fa257` | `Row` | `integral x / (x**2 + a**2)**2 dx` | `-1/(2*(x**2 + a**2)) + C` |
| 444 | `9598a37c` | `Row` | `integral x / (x**2 + a**2)**3 dx` | `-1/(4*(x**2 + a**2)**2) + C` |
| 445 | `dc128edf` | `Row` | `integral x**2 / (x**2 + a**2)**2 dx` | `-x/(2*(x**2 + a**2)) + (1/(2*a))*atan(x/a) + C` |
| 446 | `6dcaf3c4` | `Row` | `integral x**2 / (x**2 + a**2)**3 dx` | `-x/(4*(x**2 + a**2)**2) + x/(8*a**2*(x**2 + a**2)) + (1/(8*a**3))*atan(x/a) + C` |
| 447 | `6d29a1d8` | `Row` | `integral 1 / (x**2 - a**2)**2 dx` | `-x/(2*a**2*(x**2 - a**2)) - (1/(4*a**3))*ln(\|(x - a)/(x + a)\|) + C` |
| 448 | `2bb100d9` | `Row` | `integral x**2 / (x**2 - a**2)**2 dx` | `-x/(2*(x**2 - a**2)) + (1/(4*a))*ln(\|(x - a)/(x + a)\|) + C` |
| 449 | `25396429` | `Row` | `integral 1 / (x*(x**2 + a**2)**2) dx` | `(1/a**4)*ln(\|x\|) - (1/(2*a**4))*ln(x**2 + a**2) + 1/(2*a**2*(x**2 + a**2)) + C` |
| 450 | `e02c20a2` | `Row` | `integral 1 / (x**2 + 1)**2 dx` | `x/(2*(x**2 + 1)) + (1/2)*atan(x) + C` |
| 451 | `51033f75` | `Row` | `integral 1 / (x**2 + 1)**3 dx` | `x/(4*(x**2 + 1)**2) + 3*x/(8*(x**2 + 1)) + (3/8)*atan(x) + C` |
| 452 | `68ab3d95` | `Row` | `integral 1 / (x**2 + b*x + c)**2 dx (b**2 < 4*c)` | `(2*x + b)/((4*c - b**2)*(x**2 + b*x + c)) + (4/(4*c - b**2)**1.5)*atan((2*x + b)/sqrt(4*c - b**2)) + C` |
| | | | **Binomial denominators x**n +- a**n** | |
| 453 | `3767e227` | `Row` | `integral 1 / (x**3 - 1) dx` | `(1/3)*ln(\|x - 1\|) - (1/6)*ln(x**2 + x + 1) - (1/sqrt(3))*atan((2*x + 1)/sqrt(3)) + C` |
| 454 | `3354ae6d` | `Row` | `integral 1 / (x**3 + 1) dx` | `(1/3)*ln(\|x + 1\|) - (1/6)*ln(x**2 - x + 1) + (1/sqrt(3))*atan((2*x - 1)/sqrt(3)) + C` |
| 455 | `73ac403c` | `Row` | `integral x / (x**3 + 1) dx` | `-(1/3)*ln(\|x + 1\|) + (1/6)*ln(x**2 - x + 1) + (1/sqrt(3))*atan((2*x - 1)/sqrt(3)) + C` |
| 456 | `79c69bd9` | `Row` | `integral x**2 / (x**3 + a**3) dx` | `(1/3)*ln(\|x**3 + a**3\|) + C` |
| 457 | `814c33c7` | `Row` | `integral x**4 / (x**5 + a**5) dx` | `(1/5)*ln(\|x**5 + a**5\|) + C` |
| 458 | `9ca279d6` | `Row` | `integral 1 / (x**3 + a**3) dx` | `(1/(6*a**2))*(2*ln(\|x + a\|) - ln(x**2 - a*x + a**2) + 2*sqrt(3)*atan((2*x - a)/(sqrt(3)*a))) + C` |
| 459 | `8e8ff938` | `Row` | `integral 1 / (x**3 - a**3) dx` | `(1/(6*a**2))*(2*ln(\|x - a\|) - ln(x**2 + a*x + a**2) - 2*sqrt(3)*atan((2*x + a)/(sqrt(3)*a))) + C` |
| 460 | `20fa853a` | `Row` | `integral 1 / (x**4 - a**4) dx` | `(1/(4*a**3))*ln(\|(x - a)/(x + a)\|) - (1/(2*a**3))*atan(x/a) + C` |
| 461 | `1193f114` | `Row` | `integral 1 / (x**4 + a**4) dx` | `(1/(4*sqrt(2)*a**3))*ln((x**2 + sqrt(2)*a*x + a**2)/(x**2 - sqrt(2)*a*x + a**2)) + (1/(2*sqrt(2)*a**3))*(atan(sqrt(2)*x/a + 1) + atan(sqrt(2)*x/a - 1)) + C` |
| 462 | `ff082f17` | `Row` | `integral x**2 / (x**4 + a**4) dx` | `(1/(4*sqrt(2)*a))*ln((x**2 - sqrt(2)*a*x + a**2)/(x**2 + sqrt(2)*a*x + a**2)) + (1/(2*sqrt(2)*a))*(atan(sqrt(2)*x/a + 1) + atan(sqrt(2)*x/a - 1)) + C` |
| 463 | `6c105c7f` | `Row` | `integral x / (x**4 + a**4) dx` | `(1/(2*a**2))*atan(x**2/a**2) + C` |
| 464 | `1f13f0b4` | `Row` | `integral x**3 / (x**4 + a**4) dx` | `(1/4)*ln(x**4 + a**4) + C` |
| 465 | `b17abf81` | `Row` | `integral x / (x**4 - a**4) dx` | `(1/(4*a**2))*ln(\|(x**2 - a**2)/(x**2 + a**2)\|) + C` |
| 466 | `9f59c15a` | `Row` | `integral x**3 / (x**4 - a**4) dx` | `(1/4)*ln(\|x**4 - a**4\|) + C` |
| 467 | `660a6045` | `Row` | `integral 1 / (x**4 + x**2 + 1) dx` | `(1/4)*ln((x**2 + x + 1)/(x**2 - x + 1)) + (1/(2*sqrt(3)))*(atan((2*x + 1)/sqrt(3)) + atan((2*x - 1)/sqrt(3))) + C` |
| 468 | `be536f2e` | `Row` | `integral 1 / (x**4 + 1) dx` | `(1/(4*sqrt(2)))*ln((x**2 + sqrt(2)*x + 1)/(x**2 - sqrt(2)*x + 1)) + (1/(2*sqrt(2)))*(atan(sqrt(2)*x + 1) + atan(sqrt(2)*x - 1)) + C` |
| 469 | `c4fedf62` | `Row` | `integral 1 / (x**6 - 1) dx` | `(1/6)*ln(\|(x - 1)/(x + 1)\|) + (1/12)*ln((x**2 - x + 1)/(x**2 + x + 1)) - (sqrt(3)/6)*(atan((2*x + 1)/sqrt(3)) + atan((2*x - 1)/sqrt(3))) + C` |


#### P05.C03 Definite Integrals of Rational Functions  (leaves 470..509, 40 leaves)

| ord | key | kind | expression | value |
|---:|:---|:---|:---|:---|
| | | | **Over the half-line and the line** | |
| 470 | `94ed6cbd` | `Row` | `integral(0..inf) dx/(x**2 + a**2) (a > 0)` | `pi/(2*a)` |
| 471 | `47d169cd` | `Row` | `integral(-inf..inf) dx/(x**2 + a**2) (a > 0)` | `pi/a` |
| 472 | `0a01f6fb` | `Row` | `integral(-inf..inf) dx/(x**2 + a**2)**n (a > 0, n >= 1)` | `pi*(2n - 2)!/(2**(2n-2)*((n - 1)!)**2*a**(2n-1))` |
| 473 | `caf26d52` | `Row` | `integral(0..inf) dx/(x**2 + 1)**3` | `3*pi/16` |
| 474 | `bdaf5971` | `Row` | `integral(0..inf) dx/(1 + x**n) (n > 1)` | `(pi/n)/sin(pi/n)` |
| 475 | `99b69eb7` | `Row` | `integral(0..inf) x**(s-1)/(1 + x**n) dx (0 < s < n)` | `pi/(n*sin(pi*s/n))` |
| 476 | `373cbd7e` | `Row` | `integral(0..inf) x**(s-1)/(1 + x) dx (0 < s < 1)` | `pi/sin(pi*s)` |
| 477 | `c672f9ac` | `Row` | `integral(0..inf) x**(s-1)/(1 - x) dx (PV, 0 < s < 1)` | `pi*cot(pi*s)` |
| 478 | `6add175d` | `Row` | `integral(0..inf) x**(s-1)/(x + c) dx (c > 0, 0 < s < 1)` | `pi*c**(s-1)/sin(pi*s)` |
| 479 | `99922743` | `Row` | `integral(0..inf) dx/(1 + x**4)` | `pi/(2*sqrt(2))` |
| 480 | `92d5924d` | `Row` | `integral(0..inf) x**2 dx/(1 + x**4)` | `pi/(2*sqrt(2))` |
| 481 | `a1a37cfc` | `Row` | `integral(0..inf) dx/(1 + x**3)` | `2*pi/(3*sqrt(3))` |
| 482 | `98e3645a` | `Row` | `integral(0..inf) x dx/(1 + x**3)` | `2*pi/(3*sqrt(3))` |
| 483 | `259780d5` | `Row` | `integral(0..inf) dx/(1 + x**6)` | `pi/3` |
| 484 | `fd950346` | `Row` | `integral(0..inf) dx/(1 + x**5)` | `(pi/5)/sin(pi/5)` |
| 485 | `e6d85520` | `Row` | `integral(0..inf) x**2 dx/(1 + x**5)` | `(pi/5)/sin(3*pi/5)` |
| 486 | `13385350` | `Row` | `integral(0..inf) dx/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0)` | `pi/(2*a*b*(a + b))` |
| 487 | `e749fbce` | `Row` | `integral(0..inf) x**2 dx/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0)` | `pi/(2*(a + b))` |
| 488 | `e929cb64` | `Row` | `integral(-inf..inf) dx/(x**2 + b*x + c) (b**2 < 4*c)` | `2*pi/sqrt(4*c - b**2)` |
| 489 | `d353a5b5` | `Row` | `integral(-inf..inf) dx/(x**4 + a**4) (a > 0)` | `pi/(sqrt(2)*a**3)` |
| 490 | `9be81d83` | `Row` | `integral(-inf..inf) x**2 dx/(x**4 + a**4) (a > 0)` | `pi/(sqrt(2)*a)` |
| 491 | `ce9fcc75` | `Row` | `integral(-inf..inf) dx/(x**2 + 1)**2` | `pi/2` |
| 492 | `54b8fd61` | `Row` | `integral(-inf..inf) dx/(x**6 + 1)` | `2*pi/3` |
| 493 | `1ffa2c60` | `Row` | `integral(-inf..inf) dx/((x - a)**2 + b**2) (b > 0)` | `pi/b` |
| 494 | `7e17567d` | `Row` | `integral(0..1) dx/(1 + x**2)` | `pi/4` |
| 495 | `39744407` | `Row` | `integral(0..1) dx/(1 + x)` | `ln(2)` |
| 496 | `25964d53` | `Row` | `integral(0..1) x dx/(1 + x**2)` | `ln(2)/2` |
| 497 | `7bb1fae8` | `Row` | `integral(0..1) dx/(x**2 + x + 1)` | `pi/(3*sqrt(3))` |
| 498 | `9219b490` | `Row` | `integral(0..1) dx/(1 + x**3)` | `ln(2)/3 + pi/(3*sqrt(3))` |
| 499 | `7a1bcd5f` | `Row` | `integral(0..1) dx/(1 + x**4)` | `(pi + 2*ln(1 + sqrt(2)))/(4*sqrt(2))` |
| 500 | `a7f6adb1` | `Row` | `integral(0..1) x**(a-1)/(1 + x) dx (a > 0)` | `(psi((a + 1)/2) - psi(a/2))/2` |
| 501 | `e9a202f9` | `Row` | `integral(0..1) (1 - x)**(a-1)*x**(b-1) dx (a, b > 0)` | `Gamma(a)*Gamma(b)/Gamma(a + b)` |
| | | | **Fourier and Cauchy type integrals** | |
| 502 | `3bffb6cf` | `Row` | `integral(-inf..inf) cos(k*x)/(x**2 + a**2) dx (a > 0, k real)` | `(pi/a)*e**(-a*\|k\|)` |
| 503 | `6d875e86` | `Row` | `integral(-inf..inf) x*sin(k*x)/(x**2 + a**2) dx (a > 0, k > 0)` | `pi*e**(-a*k)` |
| 504 | `50f6bb19` | `Row` | `integral(-inf..inf) e**(i*k*x)/(x**2 + a**2)**2 dx (a > 0, k >= 0)` | `(pi/(2*a**3))*(1 + a*k)*e**(-a*k)` |
| 505 | `a3b04c48` | `Row` | `integral(-inf..inf) cos(k*x)/((x**2 + a**2)*(x**2 + b**2)) dx (a != b, a, b > 0)` | `(pi/(b**2 - a**2))*(e**(-a*k)/a - e**(-b*k)/b), k >= 0` |
| 506 | `ea623a68` | `Row` | `integral(-inf..inf) dx/((x - z_1)*(x - z_2)) (Im z_1 > 0 > Im z_2)` | `2*pi*i/(z_1 - z_2)` |
| 507 | `95ab7b2a` | `Row` | `PV integral(-inf..inf) e**(i*k*x)/(x - a) dx (a real, k > 0)` | `i*pi*e**(i*k*a)` |
| 508 | `34b31ee7` | `Row` | `PV integral(-inf..inf) dx/(x - a) (symmetric)` | `0` |
| 509 | `338b5463` | `Row` | `integral(-inf..inf) P(x)/Q(x) dx (deg Q >= deg P + 2, Q no real zero)` | `2*pi*i*sum_(Im r > 0) Res(P/Q, r)` |


### Part P06 — PARTIAL FRACTIONS IN TRANSFORMS, GENERATING FUNCTIONS, AND RECURRENCES  (leaves 510..775)


#### P06.C01 Inverse Laplace Transform by Partial Fractions  (leaves 510..558, 49 leaves)

| ord | key | kind | expression | f(t), t >= 0 |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 510 | `08219350` | `Rule` | `Laplace Partial Fraction Program` | `F(s) = P(s)/Q(s) proper: factor Q over R, expand in partial fractions, invert term by term with the table below; each pole p of multiplicity m contributes t**(j-1)*e**(p*t)/(j-1)!, j = 1..m` |
| 511 | `779a7ee4` | `Rule` | `Heaviside Expansion Theorem (simple poles)` | `L**(-1){P/Q} = sum_k (P(p_k)/Q'(p_k)) * e**(p_k*t) * H(t) for deg P < deg Q and distinct roots p_k of Q` |
| 512 | `866571a7` | `Rule` | `Heaviside Expansion Theorem (general)` | `f(t) = sum_k Res_(s=p_k) [F(s)*e**(s*t)] = sum_k (1/(m_k-1)!) * d**(m_k-1)/ds**(m_k-1) [(s - p_k)**m_k * F(s) * e**(s*t)] at s = p_k` |
| 513 | `5954f842` | `Rule` | `Improper F(s) in Laplace` | `F(s) = S(s) + P/Q with S polynomial in s: S contributes distributions c_k*delta**(k)(t) (derivatives of the Dirac delta)` |
| 514 | `efbe8789` | `Rule` | `Pole Location and Behavior: Re(p) < 0` | `decaying e**(p*t); Re(p) = 0 simple -> bounded oscillation; Re(p) > 0 or Re(p) = 0 repeated -> growth; stability iff all poles in the open left half-plane` |
| 515 | `5008d388` | `Rule` | `Final Value via Residue at s = 0` | `if all other poles have Re(p) < 0: lim_(t->inf) f(t) = Res_(s=0) F(s) = lim_(s->0) s*F(s)` |
| | | | **Real poles** | |
| 516 | `665ffc11` | `Row` | `L**(-1){A/(s - p)}` | `(A*e**(p*t)) * H(t)` |
| 517 | `edb108fc` | `Row` | `L**(-1){1/(s + a)}` | `(e**(-a*t)) * H(t)` |
| 518 | `30d5afc2` | `Row` | `L**(-1){1/(s*(s + a))}` | `((1 - e**(-a*t))/a) * H(t)` |
| 519 | `3b0d37f4` | `Row` | `L**(-1){1/((s + a)*(s + b))}` | `((e**(-a*t) - e**(-b*t))/(b - a)) * H(t)` |
| 520 | `53ec3ff6` | `Row` | `L**(-1){s/((s + a)*(s + b))}` | `((b*e**(-b*t) - a*e**(-a*t))/(b - a)) * H(t)` |
| 521 | `194602db` | `Row` | `L**(-1){1/(s*(s + a)*(s + b))}` | `(1/(a*b) - e**(-a*t)/(a*(b - a)) - e**(-b*t)/(b*(a - b))) * H(t)` |
| 522 | `9ec9f1ef` | `Row` | `L**(-1){1/(s - p)**2}` | `(t*e**(p*t)) * H(t)` |
| 523 | `a2cc36d2` | `Row` | `L**(-1){1/(s - p)**3}` | `(t**2*e**(p*t)/2) * H(t)` |
| 524 | `4f4cdcb4` | `Row` | `L**(-1){1/(s + a)**2}` | `(t*e**(-a*t)) * H(t)` |
| 525 | `8a3a7ed6` | `Row` | `L**(-1){s/(s + a)**2}` | `((1 - a*t)*e**(-a*t)) * H(t)` |
| 526 | `0bf99730` | `Row` | `L**(-1){1/(s**2*(s + a))}` | `((a*t - 1 + e**(-a*t))/a**2) * H(t)` |
| 527 | `f199818c` | `Row` | `L**(-1){1/(s*(s + a)**2)}` | `((1 - (1 + a*t)*e**(-a*t))/a**2) * H(t)` |
| 528 | `20863034` | `Row` | `L**(-1){1/((s + a)**2*(s + b))}` | `((e**(-b*t) - (1 - (b - a)*t)*e**(-a*t))/(b - a)**2) * H(t)` |
| 529 | `08ce179d` | `Row` | `L**(-1){1/s**2}` | `(t) * H(t)` |
| 530 | `04d1e2e8` | `Row` | `L**(-1){1/s**3}` | `(t**2/2) * H(t)` |
| 531 | `685ad706` | `Row` | `L**(-1){1/(s**2 - a**2)}` | `(sinh(a*t)/a) * H(t)` |
| 532 | `eddee3ac` | `Row` | `L**(-1){s/(s**2 - a**2)}` | `(cosh(a*t)) * H(t)` |
| 533 | `3272d9c3` | `Row` | `L**(-1){1/(s**2 + (a + b)*s + a*b)}` | `((e**(-a*t) - e**(-b*t))/(b - a)) * H(t)` |
| 534 | `ebff2867` | `Row` | `L**(-1){(s + c)/((s + a)*(s + b))}` | `(((c - a)*e**(-a*t) - (c - b)*e**(-b*t))/(b - a)) * H(t)` |
| 535 | `b0d0bbec` | `Row` | `L**(-1){1/(s**3 + a*s**2)}` | `((a*t - 1 + e**(-a*t))/a**2) * H(t)` |
| | | | **Complex poles (damped sinusoids)** | |
| 536 | `d8851056` | `Row` | `L**(-1){1/(s**2 + w**2)}` | `(sin(w*t)/w) * H(t)` |
| 537 | `52eb871c` | `Row` | `L**(-1){s/(s**2 + w**2)}` | `(cos(w*t)) * H(t)` |
| 538 | `f5c97e9b` | `Row` | `L**(-1){1/((s + a)**2 + w**2)}` | `(e**(-a*t)*sin(w*t)/w) * H(t)` |
| 539 | `1e892ff6` | `Row` | `L**(-1){(s + a)/((s + a)**2 + w**2)}` | `(e**(-a*t)*cos(w*t)) * H(t)` |
| 540 | `e9bd19c0` | `Row` | `L**(-1){(p*s + q)/((s + a)**2 + w**2)}` | `(e**(-a*t)*(p*cos(w*t) + ((q - p*a)/w)*sin(w*t))) * H(t)` |
| 541 | `0f55ebec` | `Row` | `L**(-1){1/(s*(s**2 + w**2))}` | `((1 - cos(w*t))/w**2) * H(t)` |
| 542 | `41e8f0d6` | `Row` | `L**(-1){1/(s**2*(s**2 + w**2))}` | `((w*t - sin(w*t))/w**3) * H(t)` |
| 543 | `766d71bb` | `Row` | `L**(-1){1/(s*((s + a)**2 + w**2))}` | `((1/(a**2 + w**2))*(1 - e**(-a*t)*(cos(w*t) + (a/w)*sin(w*t)))) * H(t)` |
| 544 | `0f9140aa` | `Row` | `L**(-1){1/((s**2 + a**2)*(s**2 + b**2))}` | `((b*sin(a*t) - a*sin(b*t))/(a*b*(b**2 - a**2))) * H(t)` |
| 545 | `8040bc1c` | `Row` | `L**(-1){s/((s**2 + a**2)*(s**2 + b**2))}` | `((cos(a*t) - cos(b*t))/(b**2 - a**2)) * H(t)` |
| 546 | `53e80ca6` | `Row` | `L**(-1){s**2/((s**2 + a**2)*(s**2 + b**2))}` | `((b*sin(b*t) - a*sin(a*t))/(b**2 - a**2)) * H(t)` |
| 547 | `6222cf6e` | `Row` | `L**(-1){1/(s**2 + w**2)**2}` | `((sin(w*t) - w*t*cos(w*t))/(2*w**3)) * H(t)` |
| 548 | `d28bafd4` | `Row` | `L**(-1){s/(s**2 + w**2)**2}` | `(t*sin(w*t)/(2*w)) * H(t)` |
| 549 | `abb05c8a` | `Row` | `L**(-1){s**2/(s**2 + w**2)**2}` | `((sin(w*t) + w*t*cos(w*t))/(2*w)) * H(t)` |
| 550 | `1f54e3fd` | `Row` | `L**(-1){(s**2 - w**2)/(s**2 + w**2)**2}` | `(t*cos(w*t)) * H(t)` |
| 551 | `5a8b3af1` | `Row` | `L**(-1){1/((s + a)**2 + w**2)**2}` | `(e**(-a*t)*(sin(w*t) - w*t*cos(w*t))/(2*w**3)) * H(t)` |
| 552 | `fd8878b3` | `Row` | `L**(-1){1/(s**2 + 2*p*s + p**2 + w**2)}` | `(e**(-p*t)*sin(w*t)/w) * H(t)` |
| 553 | `cfba621e` | `Row` | `L**(-1){1/(s**4 + 4*a**4)}` | `((sin(a*t)*cosh(a*t) - cos(a*t)*sinh(a*t))/(4*a**3)) * H(t)` |
| 554 | `6638c6f4` | `Row` | `L**(-1){s/(s**4 + 4*a**4)}` | `(sin(a*t)*sinh(a*t)/(2*a**2)) * H(t)` |
| | | | **Second-order system forms** | |
| 555 | `4d5dea2b` | `Row` | `L**(-1){w**2/(s**2 + 2*zeta*w*s + w**2)} (0 < zeta < 1)` | `(w/sqrt(1 - zeta**2))*e**(-zeta*w*t)*sin(w*sqrt(1 - zeta**2)*t) * H(t)` |
| 556 | `085a6545` | `Row` | `L**(-1){w**2/(s*(s**2 + 2*zeta*w*s + w**2))} (0 < zeta < 1)` | `(1 - (e**(-zeta*w*t)/sqrt(1 - zeta**2))*sin(w*sqrt(1 - zeta**2)*t + acos(zeta))) * H(t)` |
| 557 | `7a3164a7` | `Row` | `L**(-1){w**2/(s**2 + 2*w*s + w**2)} (zeta = 1, critical)` | `w**2*t*e**(-w*t) * H(t)` |
| 558 | `dee980f6` | `Row` | `L**(-1){w**2/(s**2 + 2*zeta*w*s + w**2)} (zeta > 1, overdamped)` | `(w/(2*sqrt(zeta**2 - 1)))*(e**((-zeta + sqrt(zeta**2 - 1))*w*t) - e**((-zeta - sqrt(zeta**2 - 1))*w*t)) * H(t)` |


#### P06.C02 Inverse Z-Transform by Partial Fractions  (leaves 559..590, 32 leaves)

| ord | key | kind | expression | x[n], n >= 0 (causal, ROC outside the largest pole) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 559 | `1e8279ff` | `Rule` | `Z-Transform PFE Program` | `X(z) = P(z)/Q(z): expand X(z)/z (to get z/(z - p) forms) or write in z**(-1); pole p of order k with ROC \|z\| > \|p\| (causal) gives C(n + k - 1, k - 1)*p**n terms, ROC \|z\| < \|p\| (anticausal) gives the left-sided sequence` |
| 560 | `33ad0131` | `Rule` | `Z-Transform Residue Formula` | `x[n] = sum over poles inside the contour of Res_(z=p) X(z)*z**(n-1) (causal sequences, n >= 0); for order m: (1/(m-1)!) d**(m-1)/dz**(m-1) [(z - p)**m X(z) z**(n-1)] at z = p` |
| 561 | `9ea2cb82` | `Rule` | `Region of Convergence Rule: for rational X(z): ROC is a ring between poles; right-sided` | `outside the outermost pole; left-sided -> inside the innermost; two-sided -> annulus; poles on the ROC boundary only` |
| 562 | `35d0d709` | `Rule` | `Stability Criterion (discrete)` | `causal LTI system with rational H(z) is BIBO-stable iff all poles satisfy \|p\| < 1 (unit circle contained in ROC)` |
| 563 | `8edd79cf` | `Rule` | `Improper X(z) in Z` | `terms z**k (k >= 1) in the polynomial part correspond to advances delta[n + k]; terms z**(-k) are delays delta[n - k]` |
| | | | **Causal sequences** | |
| 564 | `eceeff0e` | `Row` | `Z**(-1){z/(z - p)} (\|z\| > max\|p\|)` | `(p**n) * u[n]` |
| 565 | `5f91cd1d` | `Row` | `Z**(-1){1/(1 - p/z)} (\|z\| > max\|p\|)` | `(p**n) * u[n]` |
| 566 | `17daf8b5` | `Row` | `Z**(-1){z/(z - 1)} (\|z\| > max\|p\|)` | `(1) * u[n]` |
| 567 | `a5f6b704` | `Row` | `Z**(-1){z/(z - p)**2} (\|z\| > max\|p\|)` | `(n*p**(n-1)) * u[n]` |
| 568 | `e3afe2c4` | `Row` | `Z**(-1){z**2/(z - p)**2} (\|z\| > max\|p\|)` | `((n + 1)*p**n) * u[n]` |
| 569 | `1ed73d8d` | `Row` | `Z**(-1){z/(z - 1)**2} (\|z\| > max\|p\|)` | `(n) * u[n]` |
| 570 | `53d7a583` | `Row` | `Z**(-1){z*(z + 1)/(z - 1)**3} (\|z\| > max\|p\|)` | `(n**2) * u[n]` |
| 571 | `a7bd8fad` | `Row` | `Z**(-1){z/(z - p)**3} (\|z\| > max\|p\|)` | `(n*(n - 1)/2*p**(n-2)) * u[n]` |
| 572 | `4f9cf252` | `Row` | `Z**(-1){z/((z - p)*(z - q))} (\|z\| > max\|p\|)` | `((p**n - q**n)/(p - q)) * u[n]` |
| 573 | `25668192` | `Row` | `Z**(-1){z**2/((z - p)*(z - q))} (\|z\| > max\|p\|)` | `((p**(n+1) - q**(n+1))/(p - q)) * u[n]` |
| 574 | `a3dd1536` | `Row` | `Z**(-1){z*(z - cos(w))/(z**2 - 2*z*cos(w) + 1)} (\|z\| > max\|p\|)` | `(cos(w*n)) * u[n]` |
| 575 | `efa8e76d` | `Row` | `Z**(-1){z*sin(w)/(z**2 - 2*z*cos(w) + 1)} (\|z\| > max\|p\|)` | `(sin(w*n)) * u[n]` |
| 576 | `115c337f` | `Row` | `Z**(-1){z*(z - p*cos(w))/(z**2 - 2*p*z*cos(w) + p**2)} (\|z\| > max\|p\|)` | `(p**n*cos(w*n)) * u[n]` |
| 577 | `6545a2ee` | `Row` | `Z**(-1){p*z*sin(w)/(z**2 - 2*p*z*cos(w) + p**2)} (\|z\| > max\|p\|)` | `(p**n*sin(w*n)) * u[n]` |
| 578 | `6a7f2a4a` | `Row` | `Z**(-1){z**2/(z**2 - 2*p*z*cos(w) + p**2)} (\|z\| > max\|p\|)` | `(p**n*sin((n + 1)*w)/sin(w)) * u[n]` |
| 579 | `76b11867` | `Row` | `Z**(-1){z/(z - p) - z/(z - q)} (\|z\| > max\|p\|)` | `(p**n - q**n) * u[n]` |
| 580 | `4df71d99` | `Row` | `Z**(-1){z/(z**2 - a**2)} (\|z\| > max\|p\|)` | `((a**n - (-a)**n)/(2*a)) * u[n]` |
| 581 | `3f7b51d9` | `Row` | `Z**(-1){z**2/(z**2 - a**2)} (\|z\| > max\|p\|)` | `((a**n + (-a)**n)/2) * u[n]` |
| 582 | `0614cf42` | `Row` | `Z**(-1){z**2/((z - 1)*(z - p))} (\|z\| > max\|p\|)` | `((1 - p**(n+1))/(1 - p)) * u[n]` |
| 583 | `abd44053` | `Row` | `Z**(-1){z/(z + 1)} (\|z\| > max\|p\|)` | `((-1)**n) * u[n]` |
| 584 | `49e40f24` | `Row` | `Z**(-1){z**2/(z - 1)**3} (\|z\| > max\|p\|)` | `(n*(n + 1)/2) * u[n]` |
| | | | **Anticausal and two-sided** | |
| 585 | `6d583894` | `Row` | `Z**(-1){z/(z - p)} (\|z\| < \|p\|)` | `-p**n * u[-n - 1]` |
| 586 | `586a6bbd` | `Row` | `Z**(-1){1/(1 - p*z**(-1))} (\|z\| < \|p\|)` | `-p**n * u[-n - 1]` |
| 587 | `de4d8332` | `Row` | `Z**(-1){z/(z - p)**2} (\|z\| < \|p\|)` | `-n*p**(n-1) * u[-n - 1]` |
| 588 | `a4362914` | `Row` | `Z**(-1){z/(z - p) + z/(z - q)} (\|q\| < \|z\| < \|p\|)` | `q**n*u[n] - p**n*u[-n - 1]` |
| 589 | `1d39bf9c` | `Row` | `Z**(-1){z/(z - p) + z/(z - q)} (\|p\| < \|z\| < \|q\|)` | `p**n*u[n] - q**n*u[-n - 1]` |
| 590 | `79a50205` | `Row` | `Z{a**\|n\|} (\|a\| < \|z\| < 1/\|a\|)` | `z*(1 - a**2)/((z - a)*(1 - a*z))` |


#### P06.C03 Generating Functions and Linear Recurrences  (leaves 591..654, 64 leaves)

| ord | key | kind | expression | sequence a_n (n >= 0), G(x) = sum a_n x**n |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 591 | `49947a01` | `Rule` | `Rational Generating Function Theorem` | `a sequence satisfies a linear recurrence with constant coefficients iff its ordinary generating function is rational P(x)/Q(x) with Q(0) = 1` |
| 592 | `e4022d3a` | `Rule` | `Recurrence to Generating Function` | `a_n = c_1*a_(n-1) + ... + c_d*a_(n-d) (n >= d): A(x) = P(x)/(1 - c_1*x - ... - c_d*x**d) with P(x) = sum_(k<d) (a_k - sum_(j=1..k) c_j*a_(k-j))*x**k` |
| 593 | `cb3157fa` | `Rule` | `Characteristic Polynomial Link` | `1 - c_1*x - ... - c_d*x**d = prod_i (1 - r_i*x)**m_i where r_i are the roots of z**d - c_1*z**(d-1) - ... - c_d; the poles of A are at x = 1/r_i` |
| 594 | `29634ffa` | `Rule` | `Closed Form from Partial Fractions: A(x) = sum_i sum_(j=1..m_i) alpha_(ij)/(1 - r_i*x)**j` | `a_n = sum_i sum_(j=1..m_i) alpha_(ij)*C(n + j - 1, j - 1)*r_i**n (valid for all n >= 0 when deg P < deg Q)` |
| 595 | `6f6ab62c` | `Rule` | `Coefficient of a Single Term` | `[x**n] 1/(1 - r*x)**k = C(n + k - 1, k - 1)*r**n; [x**n] 1/(x - r)**k = (-1)**k*C(n + k - 1, k - 1)/r**(n+k)` |
| 596 | `669e4bdd` | `Rule` | `Improper Generating Function` | `if deg P >= deg Q: A = S(x) + P_1/Q with S polynomial; a_n = [x**n]S + (PFE closed form), the recurrence holds only for n > deg S` |
| 597 | `1978503b` | `Rule` | `Dominant Pole Asymptotics` | `if A has a unique pole of minimal modulus 1/r of order m with A ~ c/(1 - r*x)**m: a_n ~ c*n**(m-1)*r**n/(m-1)!` |
| 598 | `95057b06` | `Rule` | `Complex Dominant Poles` | `a conjugate pair of dominant poles gives a_n ~ 2*\|alpha\|*rho**n*cos(n*theta + arg alpha) (oscillating growth/decay)` |
| 599 | `b7571fa1` | `Rule` | `Kitamasa / Companion Matrix Method` | `a_n = first component of M**n * (a_0..a_(d-1))^T with the companion matrix M of the characteristic polynomial; diagonalizing M reproduces the PFE closed form` |
| 600 | `52937a3e` | `Rule` | `Berlekamp-Massey Algorithm` | `from 2d terms of a linear recurrent sequence over a field it recovers the minimal recurrence (hence Q(x)) in O(d**2) operations; then P = A*Q mod x**d gives the PFE` |
| 601 | `349444a2` | `Rule` | `Hankel Determinant Criterion` | `a_n satisfies a minimal linear recurrence of order d iff det(a_(i+j))_(0<=i,j<d) != 0 and all Hankel determinants of larger size vanish` |
| | | | **Standard rational generating functions** | |
| 602 | `590e9886` | `Row` | `1/(1 - x)` | `sum_(n=0..inf) (1) * x**n` |
| 603 | `05d239b1` | `Row` | `1/(1 - a*x)` | `sum_(n=0..inf) (a**n) * x**n` |
| 604 | `563d64dc` | `Row` | `1/(1 + x)` | `sum_(n=0..inf) ((-1)**n) * x**n` |
| 605 | `f005daad` | `Row` | `x/(1 - x)**2` | `sum_(n=0..inf) (n) * x**n` |
| 606 | `09dc824b` | `Row` | `a*x/(1 - a*x)**2` | `sum_(n=0..inf) (n*a**n) * x**n` |
| 607 | `0c880e39` | `Row` | `1/(1 - a*x)**2` | `sum_(n=0..inf) ((n + 1)*a**n) * x**n` |
| 608 | `10febdfd` | `Row` | `x*(1 + x)/(1 - x)**3` | `sum_(n=0..inf) (n**2) * x**n` |
| 609 | `5ac8c063` | `Row` | `x*(1 + 4*x + x**2)/(1 - x)**4` | `sum_(n=0..inf) (n**3) * x**n` |
| 610 | `49f6f8db` | `Row` | `1/(1 - x)**3` | `sum_(n=0..inf) ((n + 1)*(n + 2)/2) * x**n` |
| 611 | `dabf78f7` | `Row` | `(1 + x)/(1 - x)**3` | `sum_(n=0..inf) ((n + 1)**2) * x**n` |
| 612 | `3fd8c286` | `Row` | `1/(1 - x**2)` | `sum_(n=0..inf) ((1 + (-1)**n)/2) * x**n` |
| 613 | `26a2e733` | `Row` | `x/(1 - x**2)` | `sum_(n=0..inf) ((1 - (-1)**n)/2) * x**n` |
| 614 | `4ef700ba` | `Row` | `1/(1 - x)**4` | `sum_(n=0..inf) ((n + 1)*(n + 2)*(n + 3)/6) * x**n` |
| 615 | `98507a3b` | `Row` | `1/((1 - x)*(1 - a*x))` | `sum_(n=0..inf) ((a**(n+1) - 1)/(a - 1)) * x**n` |
| 616 | `7ea912d7` | `Row` | `1/((1 - a*x)*(1 - b*x))` | `sum_(n=0..inf) ((a**(n+1) - b**(n+1))/(a - b)) * x**n` |
| 617 | `9c57b872` | `Row` | `1/(1 - 3*x + 2*x**2)` | `sum_(n=0..inf) (2**(n+1) - 1) * x**n` |
| 618 | `d4eccaf9` | `Row` | `(1 - x*cos(w))/(1 - 2*x*cos(w) + x**2)` | `sum_(n=0..inf) (cos(n*w)) * x**n` |
| 619 | `e300ed31` | `Row` | `x*sin(w)/(1 - 2*x*cos(w) + x**2)` | `sum_(n=0..inf) (sin(n*w)) * x**n` |
| 620 | `fc2536dc` | `Row` | `1/(1 - 2*x*cos(w) + x**2)` | `sum_(n=0..inf) (sin((n + 1)*w)/sin(w)) * x**n` |
| 621 | `c55bbe16` | `Row` | `1/((1 - x)*(1 - x**2)*(1 - x**3))` | `sum_(n=0..inf) (round((n + 3)**2/12)) * x**n` |
| | | | **Named linear recurrences** | |
| 622 | `23f782d0` | `Row` | `x/(1 - x - x**2) (Fibonacci F_n, Binet)` | `sum_(n=0..inf) ((((1 + sqrt(5))/2)**n - ((1 - sqrt(5))/2)**n)/sqrt(5)) * x**n` |
| 623 | `189c5452` | `Row` | `1/(1 - x - x**2) (F_(n+1))` | `sum_(n=0..inf) ((((1 + sqrt(5))/2)**(n+1) - ((1 - sqrt(5))/2)**(n+1))/sqrt(5)) * x**n` |
| 624 | `8b832550` | `Row` | `(2 - x)/(1 - x - x**2) (Lucas L_n)` | `sum_(n=0..inf) (((1 + sqrt(5))/2)**n + ((1 - sqrt(5))/2)**n) * x**n` |
| 625 | `a4a78121` | `Row` | `x/(1 - 2*x - x**2) (Pell P_n)` | `sum_(n=0..inf) (((1 + sqrt(2))**n - (1 - sqrt(2))**n)/(2*sqrt(2))) * x**n` |
| 626 | `5a6bc3fb` | `Row` | `(2 - 2*x)/(1 - 2*x - x**2) (Pell-Lucas Q_n)` | `sum_(n=0..inf) ((1 + sqrt(2))**n + (1 - sqrt(2))**n) * x**n` |
| 627 | `1c68db2d` | `Row` | `x/(1 - x - 2*x**2) (Jacobsthal J_n)` | `sum_(n=0..inf) ((2**n - (-1)**n)/3) * x**n` |
| 628 | `b40dfe5f` | `Row` | `(2 - x)/(1 - x - 2*x**2) (Jacobsthal-Lucas)` | `sum_(n=0..inf) (2**n + (-1)**n) * x**n` |
| 629 | `9bf6e3f4` | `Row` | `x/(1 - 4*x + x**2) (a_n = 4*a_(n-1) - a_(n-2))` | `sum_(n=0..inf) (((2 + sqrt(3))**n - (2 - sqrt(3))**n)/(2*sqrt(3))) * x**n` |
| 630 | `e44a1d78` | `Row` | `x*(1 - x)/((1 + x)*(1 - 3*x + x**2)) (F_n**2)` | `sum_(n=0..inf) (((((1 + sqrt(5))/2)**n - ((1 - sqrt(5))/2)**n)/sqrt(5))**2) * x**n` |
| 631 | `8f148b81` | `Row` | `x*(1 + x**2)/(1 - x - x**2)**2 (n*F_n)` | `sum_(n=0..inf) (n*(((1 + sqrt(5))/2)**n - ((1 - sqrt(5))/2)**n)/sqrt(5)) * x**n` |
| 632 | `10973cab` | `Row` | `x/(1 - x)**2 (a_n = 2*a_(n-1) - a_(n-2), a_0 = 0, a_1 = 1)` | `sum_(n=0..inf) (n) * x**n` |
| 633 | `65054205` | `Row` | `x/(1 - x - x**2 - x**3) (Tribonacci)` | `T_n = sum_(k=1..3) r_k**(n+1)/(3*r_k**2 - 2*r_k - 1), r_k the roots of z**3 = z**2 + z + 1 (T_0 = 0, T_1 = T_2 = 1, dominant root 1.8392867552...)` |
| | | | **Taylor and Laurent coefficients via partial fractions** | |
| 634 | `ab8bbfda` | `Row` | `1/((1 - x)*(1 - 2*x))` | `sum_(n=0..inf) (2**(n+1) - 1) * x**n` |
| 635 | `12b0b791` | `Row` | `x/((1 - x)*(1 - 2*x))` | `sum_(n=0..inf) (2**n - 1) * x**n` |
| 636 | `62d1afc0` | `Row` | `1/(1 - 5*x + 6*x**2)` | `sum_(n=0..inf) (3**(n+1) - 2**(n+1)) * x**n` |
| 637 | `0c69914b` | `Row` | `1/(1 + x + x**2)` | `sum_(n=0..inf) ((2/sqrt(3))*sin(2*pi*(n + 1)/3)) * x**n` |
| 638 | `3e566731` | `Row` | `1/(1 - x + x**2)` | `sum_(n=0..inf) ((2/sqrt(3))*sin(pi*(n + 1)/3)) * x**n` |
| 639 | `5c65fa6c` | `Row` | `1/(1 + x**2)` | `sum_(n=0..inf) (cos(pi*n/2)) * x**n` |
| 640 | `dbd5e683` | `Row` | `1/(1 - x**3)` | `sum_(n=0..inf) ((1 + 2*cos(2*pi*n/3))/3) * x**n` |
| 641 | `e3e73c3c` | `Row` | `1/(1 - x**4)` | `sum_(n=0..inf) ((1 + (-1)**n + 2*cos(pi*n/2))/4) * x**n` |
| 642 | `62fe912c` | `Row` | `1/((1 - x)**2*(1 - 2*x))` | `sum_(n=0..inf) (2**(n+2) - n - 3) * x**n` |
| 643 | `51cb7268` | `Row` | `1/((1 - x)*(1 - x**2))` | `sum_(n=0..inf) ((2*n + 3 + (-1)**n)/4) * x**n` |
| 644 | `fab4a162` | `Row` | `(2 + x)/(1 - x - 6*x**2)` | `sum_(n=0..inf) ((7*3**n + 3*(-2)**n)/5) * x**n` |
| 645 | `d9bf7764` | `Row` | `(1 + x)/(1 - x)**2` | `sum_(n=0..inf) (2*n + 1) * x**n` |
| 646 | `80422799` | `Row` | `(3 - 5*x)/(1 - 5*x + 6*x**2)` | `sum_(n=0..inf) (4*3**n - 2**n) * x**n` |
| 647 | `18a695e0` | `Row` | `1/(x - r)**m near x = 0 (r != 0)` | `(-1)**m*r**(-m)*sum_(n>=0) C(n + m - 1, m - 1)*(x/r)**n, \|x\| < \|r\|` |
| 648 | `a72edd04` | `Row` | `1/(x - r) for \|x\| > \|r\| (Laurent)` | `sum_(n>=0) r**n/x**(n+1)` |
| 649 | `dc66cfe7` | `Row` | `1/(x - r)**m for \|x\| > \|r\| (Laurent)` | `sum_(n>=0) C(n + m - 1, m - 1)*r**n/x**(n+m)` |
| 650 | `07db5dc7` | `Row` | `1/(x*(x - 1)) on 0 < \|x\| < 1` | `-1/x - sum_(n>=0) x**n` |
| 651 | `4aa4f10d` | `Row` | `1/(x*(x - 1)) on \|x\| > 1` | `sum_(n>=2) x**(-n)` |
| 652 | `9d2359b1` | `Row` | `1/((x - 1)*(x - 2)) on \|x\| < 1` | `sum_(n>=0) (1 - 2**(-(n+1)))*x**n` |
| 653 | `b41d64ef` | `Row` | `1/((x - 1)*(x - 2)) on 1 < \|x\| < 2` | `-sum_(n>=0) x**(-(n+1)) - sum_(n>=0) x**n/2**(n+1)` |
| 654 | `121e01b2` | `Row` | `1/((x - 1)*(x - 2)) on \|x\| > 2` | `sum_(n>=1) (2**n - 1)*x**(-(n+1))` |


#### P06.C04 Pade Approximants and Continued Fractions  (leaves 655..680, 26 leaves)

| ord | key | kind | expression | Pade approximant and partial fractions |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 655 | `9b9b18dd` | `Rule` | `Pade Approximant Definition` | `[L/M] approximant of f = sum c_k*x**k: rational R = P_L/Q_M with deg P <= L, deg Q <= M, Q(0) = 1 and f*Q - P = O(x**(L+M+1)); unique when it exists (Hankel system for Q)` |
| 656 | `efe7ec9d` | `Rule` | `Pade Table Block Structure` | `the Pade table consists of square blocks of equal entries; the [L/M] approximant exists (normal) iff the Hankel determinants H_M(c_(L-M+1..L)) != 0` |
| 657 | `f06a2a07` | `Rule` | `Pade Poles and Residues` | `partial fractions of [M-1/M] or [L/M]: R(x) = S(x) + sum_k rho_k/(x - x_k): the x_k approximate singularities of f (poles, branch cut accumulation) and rho_k approximate residues` |
| 658 | `7a3a6f2d` | `Rule` | `Stieltjes Series and Pade Convergence` | `for a Stieltjes series f(x) = integral dmu(t)/(1 + x*t) the diagonal Pade approximants [M-1/M] and [M/M] converge for x not on the negative real axis; poles are real negative and residues positive` |
| 659 | `67cf90a2` | `Rule` | `Pade-Hermite and Simultaneous Pade` | `Hermite-Pade approximants: polynomials (P_0, ..., P_r) with sum_j P_j*f_j = O(x**N); used for transcendence (Hermite proof for e) and algebraic approximants` |
| 660 | `6a49205e` | `Rule` | `Gauss Continued Fraction (2F1 ratio)` | `2F1(a, b+1; c+1; z)/2F1(a, b; c; z) = 1/(1 + k_1*z/(1 + k_2*z/(1 + ...))) with k_(2m+1) = -((a + m)*(c - b + m))/((c + 2m)*(c + 2m + 1)), k_(2m) = -((b + m)*(c - a + m))/((c + 2m - 1)*(c + 2m))` |
| 661 | `a22fa8e7` | `Rule` | `Convergents are Pade Approximants` | `the nth convergent of the S-fraction (or J-fraction) of f equals a Pade approximant [n-1/n] (or [n/n]); recurrences A_n = b_n*A_(n-1) + a_n*A_(n-2) give P and Q` |
| 662 | `8a749b3b` | `Rule` | `Rational Chebyshev / Pade-type Comparison` | `best L-infinity rational approximation (Remez-Caratheodory-Fejer) is better in the minimax sense than Pade, which is better near the expansion point; AAA gives near-best on arbitrary point sets` |
| | | | **Pade approximants of elementary functions** | |
| 663 | `bb2df12e` | `Row` | `(2 + x)/(2 - x)` | `-1 + 4/(2 - x)` |
| 664 | `34c1caa2` | `Row` | `(x**2 + 6*x + 12)/(x**2 - 6*x + 12)` | `1 + 12*x/(x**2 - 6*x + 12)` |
| 665 | `e0fd17d4` | `Row` | `2*x/(2 + x)` | `2 - 4/(2 + x)` |
| 666 | `77d9b048` | `Row` | `3*x/(3 - x**2)` | `(3/2)*(1/(sqrt(3) - x) - 1/(sqrt(3) + x))` |
| 667 | `aa038755` | `Row` | `(4 + 3*x)/(4 + x)` | `3 - 8/(4 + x)` |
| 668 | `281aa9bf` | `Row` | `e**x [1/1]` | `(2 + x)/(2 - x), error ~ x**3/12` |
| 669 | `0b3bc31b` | `Row` | `e**x [2/2]` | `(x**2 + 6*x + 12)/(x**2 - 6*x + 12) = 1 + 12*x/(x**2 - 6*x + 12), error ~ x**5/720` |
| 670 | `e4780873` | `Row` | `e**x [3/3]` | `(x**3 + 12*x**2 + 60*x + 120)/(-x**3 + 12*x**2 - 60*x + 120), error O(x**7)` |
| 671 | `68160135` | `Row` | `e**x [L/M] (general)` | `P_(LM)(x)/P_(ML)(-x) with P_(LM)(x) = sum_(k=0..L) (L + M - k)!*L!/((L + M)!*k!*(L - k)!) * x**k` |
| 672 | `3156d2b9` | `Row` | `ln(1 + x) [1/1]` | `2*x/(2 + x) = 2 - 4/(2 + x)` |
| 673 | `444b41ad` | `Row` | `ln(1 + x) [2/2]` | `(6*x + 3*x**2)/(6 + 6*x + x**2)` |
| 674 | `c9227875` | `Row` | `tan(x) [1/2]` | `3*x/(3 - x**2) = (3/2)*(1/(sqrt(3) - x) - 1/(sqrt(3) + x))` |
| 675 | `fc64f62f` | `Row` | `tan(x) [3/2]` | `(15*x - x**3)/(15 - 6*x**2)` |
| 676 | `dbbea68e` | `Row` | `sin(x) [3/2]` | `(60*x - 7*x**3)/(60 + 3*x**2)` |
| 677 | `4f30868e` | `Row` | `cos(x) [2/2]` | `(12 - 5*x**2)/(12 + x**2)` |
| 678 | `b0265e80` | `Row` | `atan(x) [3/2]` | `(15*x + 4*x**3)/(15 + 9*x**2)` |
| 679 | `4dddea89` | `Row` | `sqrt(1 + x) [1/1]` | `(4 + 3*x)/(4 + x)` |
| 680 | `54c75698` | `Row` | `1/(1 - x) [L/M]` | `1/(1 - x) exactly for M >= 1 (rational function is its own Pade approximant)` |


#### P06.C05 More Standard Families Decomposed by the Algorithm  (leaves 681..724, 44 leaves)

| ord | key | kind | expression | partial fraction expansion |
|---:|:---|:---|:---|:---|
| | | | **Powers of (x**2 - 1) and mixed (x - a)**n (x - b)**m** | |
| 681 | `f64f0e10` | `Row` | `1 / ((x - 1)*(x + 1))` | `(1/2)/(x - 1) - (1/2)/(x + 1)` |
| 682 | `ffddd5a7` | `Row` | `x / ((x - 1)*(x + 1))` | `(1/2)/(x - 1) + (1/2)/(x + 1)` |
| 683 | `ad5d1c06` | `Row` | `1 / ((x - 1)**2*(x + 1)**2)` | `-(1/4)/(x - 1) + (1/4)/(x - 1)**2 + (1/4)/(x + 1) + (1/4)/(x + 1)**2` |
| 684 | `5faab1e5` | `Row` | `x / ((x - 1)**2*(x + 1)**2)` | `(1/4)/(x - 1)**2 - (1/4)/(x + 1)**2` |
| 685 | `d6ee3a0d` | `Row` | `x**2 / ((x - 1)**2*(x + 1)**2)` | `(1/4)/(x - 1) + (1/4)/(x - 1)**2 - (1/4)/(x + 1) + (1/4)/(x + 1)**2` |
| 686 | `4bc82cec` | `Row` | `1 / ((x - 1)**3*(x + 1)**3)` | `(3/16)/(x - 1) - (3/16)/(x - 1)**2 + (1/8)/(x - 1)**3 - (3/16)/(x + 1) - (3/16)/(x + 1)**2 - (1/8)/(x + 1)**3` |
| 687 | `9ce3856f` | `Row` | `x / ((x - 1)**3*(x + 1)**3)` | `-(1/16)/(x - 1)**2 + (1/8)/(x - 1)**3 + (1/16)/(x + 1)**2 + (1/8)/(x + 1)**3` |
| 688 | `ae2af0b7` | `Row` | `x**2 / ((x - 1)**3*(x + 1)**3)` | `-(1/16)/(x - 1) + (1/16)/(x - 1)**2 + (1/8)/(x - 1)**3 + (1/16)/(x + 1) + (1/16)/(x + 1)**2 - (1/8)/(x + 1)**3` |
| 689 | `55431912` | `Row` | `1 / ((x - 1)**4*(x + 1)**4)` | `-(5/32)/(x - 1) + (5/32)/(x - 1)**2 - (1/8)/(x - 1)**3 + (1/16)/(x - 1)**4 + (5/32)/(x + 1) + (5/32)/(x + 1)**2 + (1/8)/(x + 1)**3 + (1/16)/(x + 1)**4` |
| 690 | `0ce79f4d` | `Row` | `x / ((x - 1)**4*(x + 1)**4)` | `(1/32)/(x - 1)**2 - (1/16)/(x - 1)**3 + (1/16)/(x - 1)**4 - (1/32)/(x + 1)**2 - (1/16)/(x + 1)**3 - (1/16)/(x + 1)**4` |
| 691 | `b61e6255` | `Row` | `x**2 / ((x - 1)**4*(x + 1)**4)` | `(1/32)/(x - 1) - (1/32)/(x - 1)**2 + (1/16)/(x - 1)**4 - (1/32)/(x + 1) - (1/32)/(x + 1)**2 + (1/16)/(x + 1)**4` |
| 692 | `8e4a4979` | `Row` | `1 / (x*(x - 1))` | `-1/x + 1/(x - 1)` |
| 693 | `ac9605b1` | `Row` | `1 / (x**2*(x - 1))` | `-1/x - 1/x**2 + 1/(x - 1)` |
| 694 | `9050c0d7` | `Row` | `1 / (x*(x - 1)**2)` | `1/x - 1/(x - 1) + 1/(x - 1)**2` |
| 695 | `175387df` | `Row` | `1 / (x**2*(x - 1)**2)` | `2/x + 1/x**2 - 2/(x - 1) + 1/(x - 1)**2` |
| 696 | `a11a8a34` | `Row` | `1 / (x**3*(x - 1))` | `-1/x - 1/x**2 - 1/x**3 + 1/(x - 1)` |
| 697 | `b1e31f34` | `Row` | `1 / (x**3*(x - 1)**2)` | `3/x + 2/x**2 + 1/x**3 - 3/(x - 1) + 1/(x - 1)**2` |
| 698 | `3b55ff22` | `Row` | `1 / (x**2*(x - 1)**3)` | `-3/x - 1/x**2 + 3/(x - 1) - 2/(x - 1)**2 + 1/(x - 1)**3` |
| 699 | `8de0a7f1` | `Row` | `1 / (x**3*(x - 1)**3)` | `-6/x - 3/x**2 - 1/x**3 + 6/(x - 1) - 3/(x - 1)**2 + 1/(x - 1)**3` |
| 700 | `489bde82` | `Row` | `1 / ((x - 1)**2*(x - 3))` | `-(1/4)/(x - 1) - (1/2)/(x - 1)**2 + (1/4)/(x - 3)` |
| 701 | `a46142b1` | `Row` | `1 / ((x - 1)*(x - 3)**3)` | `-(1/8)/(x - 1) + (1/8)/(x - 3) - (1/4)/(x - 3)**2 + (1/2)/(x - 3)**3` |
| 702 | `40285bda` | `Row` | `1 / ((x - 1)**2*(x - 3)**2)` | `(1/4)/(x - 1) + (1/4)/(x - 1)**2 - (1/4)/(x - 3) + (1/4)/(x - 3)**2` |
| 703 | `322f7039` | `Row` | `1 / ((x - 1)**3*(x - 3)**2)` | `(3/16)/(x - 1) + (1/4)/(x - 1)**2 + (1/4)/(x - 1)**3 - (3/16)/(x - 3) + (1/8)/(x - 3)**2` |
| | | | **Powers of x**2 + 1** | |
| 704 | `c8796b2c` | `Row` | `x / ((x**2 + 1))` | `x/(x**2 + 1)` |
| 705 | `ea8a4954` | `Row` | `x**2 / ((x**2 + 1))` | `1 - 1/(x**2 + 1)` |
| 706 | `ec234425` | `Row` | `x**3 / ((x**2 + 1))` | `x - x/(x**2 + 1)` |
| 707 | `429d4876` | `Row` | `x**4 / ((x**2 + 1))` | `x**2 - 1 + 1/(x**2 + 1)` |
| 708 | `77b5f68b` | `Row` | `1 / ((x**2 + 1)**2)` | `1/(x**2 + 1)**2` |
| 709 | `9ee7d97c` | `Row` | `x / ((x**2 + 1)**2)` | `x/(x**2 + 1)**2` |
| 710 | `c8115154` | `Row` | `x**2 / ((x**2 + 1)**2)` | `1/(x**2 + 1) - 1/(x**2 + 1)**2` |
| 711 | `7bf9d38b` | `Row` | `x**3 / ((x**2 + 1)**2)` | `x/(x**2 + 1) - x/(x**2 + 1)**2` |
| 712 | `e2fbd0b6` | `Row` | `x**4 / ((x**2 + 1)**2)` | `1 - 2/(x**2 + 1) + 1/(x**2 + 1)**2` |
| 713 | `9bb86dce` | `Row` | `1 / ((x**2 + 1)**3)` | `1/(x**2 + 1)**3` |
| 714 | `7ae56239` | `Row` | `x / ((x**2 + 1)**3)` | `x/(x**2 + 1)**3` |
| 715 | `a40eda11` | `Row` | `x**2 / ((x**2 + 1)**3)` | `1/(x**2 + 1)**2 - 1/(x**2 + 1)**3` |
| 716 | `9ffc4ace` | `Row` | `x**3 / ((x**2 + 1)**3)` | `x/(x**2 + 1)**2 - x/(x**2 + 1)**3` |
| 717 | `bef95973` | `Row` | `x**4 / ((x**2 + 1)**3)` | `1/(x**2 + 1) - 2/(x**2 + 1)**2 + 1/(x**2 + 1)**3` |
| | | | **Binomial and trinomial denominators with integer data** | |
| 718 | `5caffe35` | `Row` | `1 / ((x - 1)*(x**2 + x + 1))` | `(1/3)/(x - 1) - (x + 2)/(3*(x**2 + x + 1))` |
| 719 | `5993021d` | `Row` | `1 / ((x + 1)*(x**2 - x + 1))` | `(1/3)/(x + 1) - (x - 2)/(3*(x**2 - x + 1))` |
| 720 | `a403b40d` | `Row` | `1 / ((x - 1)*(x + 1)*(x**2 + 1)*(x**2 + 4))` | `(1/20)/(x - 1) - (1/20)/(x + 1) - (1/6)/(x**2 + 1) + (1/15)/(x**2 + 4)` |
| 721 | `e03802a1` | `Row` | `1 / ((x - 1)*(x + 1)*(x**2 + 1)*(x**2 + x + 1)*(x**2 - x + 1))` | `(1/12)/(x - 1) - (1/12)/(x + 1) - (1/2)/(x**2 + 1) - (2*x + 1)/(6*(x**2 + x + 1)) + (2*x - 1)/(6*(x**2 - x + 1))` |
| | | | **Parametric limit and confluence** | |
| 722 | `339ca5a2` | `Row` | `lim_(b->a) (1/(a - b))*(1/(x - a) - 1/(x - b))` | `1/(x - a)**2 (simple poles merge into a double pole)` |
| 723 | `db2693f6` | `Row` | `lim_(b->a) (1/(x - a) - 1/(x - b))/(a - b)` | `d/db [1/(x - b)] at b = a = 1/(x - a)**2` |
| 724 | `939bc06c` | `Row` | `coefficients of the simple-pole PFE of 1/((x - a)*(x - b)) as b -> a` | `blow up like 1/(a - b)**k and cancel in the sum: the repeated-pole PFE is the confluent limit (Hermite interpolation as a limit of Lagrange interpolation)` |


#### P06.C06 Residue and Contour Link  (leaves 725..735, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 725 | `04051761` | `Rule` | `Partial Fraction Coefficient = Residue` | `A_(r,1) (the 1/(x - r) coefficient) = Res_(x=r) P/Q; the higher coefficients A_(r,j), j >= 2 are Laurent coefficients c_(-j) of P/Q at r` |
| 726 | `6995ef9b` | `Rule` | `Cauchy Coefficient Integral` | `A_(r,j) = (1/(2*pi*i)) oint_(\|x-r\|=eps) (x - r)**(j-1) P(x)/Q(x) dx` |
| 727 | `75e014f8` | `Rule` | `Residue Theorem for Rational Functions` | `oint_C P/Q dx = 2*pi*i * sum_(r inside C) A_(r,1); the higher-order terms integrate to zero around a closed contour` |
| 728 | `d475e0b2` | `Rule` | `Sum of All Residues` | `sum over all finite poles of Res P/Q + Res_(inf) P/Q = 0, with Res_(inf) P/Q = -[coefficient of 1/x in the expansion at infinity]` |
| 729 | `4527f7df` | `Rule` | `Residue at Infinity` | `Res_(x=inf) f = -Res_(w=0) (1/w**2) f(1/w); for P/Q with deg Q >= deg P + 2 it is 0` |
| 730 | `2303ed01` | `Rule` | `Rational Function Determined by Poles and Principal Parts` | `f in C(x) is determined by its polynomial part at infinity and the principal parts at its finite poles (Mittag-Leffler for rational functions, finite version)` |
| 731 | `07dee27c` | `Rule` | `Argument Principle for Rational Functions` | `(1/(2*pi*i)) oint_C f'/f dx = (number of zeros) - (number of poles) inside C = sum_(zeros) m - sum_(poles) m; f'/f = sum_i m_i/(x - r_i) is its partial fraction expansion` |
| 732 | `d95e8225` | `Rule` | `Gauss-Lucas Theorem` | `the zeros of P' lie in the convex hull of the zeros of P; proof by P'/P = sum_i 1/(x - r_i)` |
| 733 | `3ea509b4` | `Rule` | `Gauss-Lucas Weights` | `if P'(z) = 0 and P(z) != 0 then 0 = sum_i conj(z - r_i)/\|z - r_i\|**2, hence z = sum_i w_i*r_i with w_i = \|z - r_i\|**(-2)/sum_j \|z - r_j\|**(-2) > 0` |
| 734 | `a3ad2e0e` | `Rule` | `Rational Interpolation / Cauchy Matrix` | `the matrix C_(ij) = 1/(x_i - y_j) (Cauchy matrix) has det = prod_(i<j)(x_j - x_i)(y_i - y_j)/prod_(i,j)(x_i - y_j); it is the interpolation matrix for simple-pole partial fractions` |
| 735 | `049f584c` | `Rule` | `Cauchy Matrix as Residue Operator` | `applying C = (1/(x_i - y_j)) to a vector c evaluates the sum f(x_i) = sum_j c_j/(x_i - y_j) (a rational function with simple poles y_j and residues c_j) at all x_i: the partial-fraction evaluation map, computable in O((n + m) log**2) by fast multipole or FFT-based methods` |


#### P06.C07 Algorithms and Symbolic Computation  (leaves 736..748, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 736 | `d24aeef0` | `Rule` | `Squarefree Factorization (Yun)` | `Q = prod_k q_k**k with q_k squarefree, pairwise coprime: a_0 = gcd(Q, Q'), b_1 = Q/a_0, c_1 = Q'/a_0, d_1 = c_1 - b_1'; for i >= 1: q_i = gcd(b_i, d_i), b_(i+1) = b_i/q_i, c_(i+1) = d_i/q_i, d_(i+1) = c_(i+1) - b_(i+1)' (characteristic 0)` |
| 737 | `b2fab41a` | `Rule` | `Polynomial GCD (Euclid): gcd(A, B): repeat A, B` | `B, A mod B; subresultant PRS or modular (Brown) algorithm avoids coefficient swell over Z` |
| 738 | `edca3dae` | `Rule` | `Extended Euclid / Bezout` | `computes s, t with s*A + t*B = gcd(A, B), deg s < deg B - deg gcd, deg t < deg A - deg gcd: the coprime splitting coefficients for P/(A*B)` |
| 739 | `1978fb3d` | `Rule` | `Chinese Remainder for Polynomials` | `if Q = prod Q_i coprime: the PFE numerators A_i = P*(Q/Q_i)**(-1) mod Q_i; partial fractions are the CRT decomposition of P mod Q` |
| 740 | `0366f7f5` | `Rule` | `Fast Partial Fractions (Fast Multipole/Subproduct Tree)` | `for n simple poles the residues P(r_i)/Q'(r_i) are computed in O(M(n) log n) by multipoint evaluation on a subproduct tree; inverse: summation sum A_i/(x - r_i) by divide-and-conquer` |
| 741 | `07fb2d06` | `Rule` | `Hermite Reduction (algorithmic)` | `for P/Q with squarefree factorization Q = q_1*q_2**2*...*q_m**m: reduce poles of order m by Bezout s*v + t*v' = 1 (v = q_m) to order m - 1 plus an integral of lower-order terms; yields rational part and squarefree denominator` |
| 742 | `5012d909` | `Rule` | `Mack's Linear Hermite Reduction` | `O(n**2) variant of Hermite reduction solving a linear system for the rational part's numerator (A in the Horowitz-Ostrogradsky formula)` |
| 743 | `a18e3164` | `Rule` | `Rothstein-Trager Resultant Algorithm` | `R(z) = res_x(D, C - z*D') (n x n Sylvester-type determinant in z); factor R over the base field; for each irreducible factor R_i with root alpha compute v_alpha = gcd(D, C - alpha*D') over K(alpha)` |
| 744 | `0860e825` | `Rule` | `Subresultant Remainder Sequence` | `the polynomials S_j(x, z) from the Euclidean sequence of D and C - z*D' (with coefficients as polynomials in z) are the building blocks for the Lazard-Rioboo-Trager log part, avoiding factoring over algebraic extensions` |
| 745 | `70fd06b5` | `Rule` | `Bronstein's Rational Function Integration (Risch-Norman setting)` | `symbolic integration of rational functions in K(x): (1) polynomial part, (2) Hermite reduction, (3) log part by Rothstein-Trager or LRT; no algebraic extension unless the resultant roots demand it; output is complete (an integral exists in elementary form always)` |
| 746 | `7d64a9ef` | `Rule` | `Complexity of Real/Complex Partial Fractions` | `numerical PFE over C needs all roots of Q (eigenvalue problem for the companion matrix, O(n**3)); symbolic PFE over Q without factoring uses squarefree factorization + Hermite + RT` |
| 747 | `873743e8` | `Rule` | `Numerical Root Finding for Poles` | `companion-matrix eigenvalues (QR), Aberth-Ehrlich or Durand-Kerner simultaneous iteration, Jenkins-Traub; polish by Newton; clustered roots need deflation or multiprecision` |
| 748 | `f0f8c89a` | `Rule` | `Residue Computation from Roots` | `A_i = P(r_i)/Q'(r_i) = P(r_i)/(a_n*prod_(j!=i)(r_i - r_j)); evaluate the product form for accuracy when roots are known to high relative precision` |


#### P06.C08 Partial Fractions over Fields and Rings  (leaves 749..760, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 749 | `ecf9e95a` | `Rule` | `Over Q` | `irreducible factors over Q may have degree > 1 (e.g., x**2 - 2, x**4 + 1, cyclotomic Phi_n); numerators have degree < deg of the irreducible factor; decomposition is rational and unique` |
| 750 | `d0c6eb48` | `Rule` | `Over R vs C Comparison` | `over R each non-real conjugate pair is a quadratic x**2 + p*x + q; over C all denominators are linear; both decompositions are connected by combining conjugate pairs` |
| 751 | `81b30a66` | `Rule` | `Over a Number Field K` | `Q factors into irreducibles over K; decompose with K-rational numerators; the decomposition over the splitting field of Q has only linear denominators` |
| 752 | `3431d5c4` | `Rule` | `Over F_p (finite field)` | `unique decomposition with irreducible polynomials over F_p; if p divides the multiplicity m the derivative formula fails: use Hasse derivatives D**(k) (D**(k) x**n = C(n, k) x**(n-k)) instead of d**k/dx**k/k!` |
| 753 | `5cc52c38` | `Rule` | `Hasse Derivative Formula` | `A_(r,m-k) = D**(k)[(x - r)**m P(x)/Q(x)] at x = r (valid in every characteristic)` |
| 754 | `13310900` | `Rule` | `Frobenius Example` | `over F_p: 1/(x**p - 1) = 1/(x - 1)**p; 1/(x**p - x) = -sum_(a in F_p) 1/(x - a) (since x**p - x = prod_(a in F_p)(x - a), and 1/Q = sum 1/(Q'(a)*(x - a)) with Q' = -1)` |
| 755 | `1b54f970` | `Rule` | `Over Z (integral PFE of rational numbers)` | `a/(b*c) with gcd(b, c) = 1: u*c + v*b = a gives a/(b*c) = u/b + v/c; for n = prod p**k: any a/n is a sum of terms a_p/p**k with 0 <= a_p < p**k plus an integer (unique)` |
| 756 | `dfff8364` | `Rule` | `Egyptian / Farey Splitting` | `every proper fraction a/n has a unique expansion sum_(p**k \|\| n) a_p/p**k mod 1; with a_p = a*(n/p**k)**(-1) mod p**k` |
| 757 | `591ceaaf` | `Rule` | `p-adic Partial Fractions` | `in Q_p(x): decomposition by p-adic irreducible factors (Hensel lifting of the factorization over F_p)` |
| 758 | `fd98c732` | `Rule` | `Laurent Polynomial Ring` | `over K[x, 1/x]: partial fractions only at poles other than 0, infinity; 1/(x - a) decomposition unchanged, x**k terms are the Laurent polynomial part` |
| 759 | `3dae6c58` | `Rule` | `Formal Power Series Ring` | `in K[[x]]: P/Q with Q(0) != 0 is a unit-quotient; the PFE has poles only at roots of Q (nonzero): expands to a_n by the coefficient rule` |
| 760 | `a1c8215b` | `Rule` | `Rational Functions over Function Fields` | `K(t)(x): coefficients are rational in the parameter t; decomposition exists for generic t; special t (root collisions) give non-uniform behavior (resultant vanishing)` |


#### P06.C09 Multivariate and Parametric Partial Fractions  (leaves 761..775, 15 leaves)

| ord | key | kind | expression | partial fraction expansion |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 761 | `81c33863` | `Rule` | `Leinartas Decomposition Theorem` | `every f in K(x_1, ..., x_n) is a sum of terms P_i/(q_(i1)**e_(i1)*...*q_(ik)**e_(ik)) where for each term the irreducible denominator polynomials q_ij have a common zero in the algebraic closure of K and are algebraically independent over K (hence k <= n)` |
| 762 | `0041d2a6` | `Rule` | `Leinartas Step 1 (Nullstellensatz)` | `if denominator factors q_1..q_k have no common zero, 1 = sum h_i*q_i (Hilbert Nullstellensatz) and 1/(q_1...q_k) = sum h_i/(prod_(j!=i) q_j): fewer denominator factors per term` |
| 763 | `230f0e7e` | `Rule` | `Leinartas Step 2 (Algebraic dependence)` | `if the denominator factors q_1..q_k are algebraically dependent (detected by rank of the Jacobian), a minimal annihilating polynomial F(q_1..q_k) = 0 is used to rewrite the product, producing terms with fewer denominator factors` |
| 764 | `28f51374` | `Rule` | `Gordan / Linear Relation Identity` | `if l_3 = l_1 + l_2 (linear forms): 1/(l_1*l_2) = (1/l_3)*(1/l_1 + 1/l_2); more generally a linear relation among denominator linear forms reduces the product to terms missing one form` |
| 765 | `1bf778fc` | `Rule` | `Bivariate Reduced Form` | `P(x, y)/((x - a)*(y - b)) and P/(q(x)*r(y)) are already Leinartas-reduced (denominator factors independent); P(x, y)/(x*y*(x + y)) is not` |
| 766 | `e748c4e0` | `Rule` | `Multivariate Partial Fraction Use` | `rational generating functions in several variables (MacMahon, lattice point enumeration, Barvinok): decomposition into terms with at most n denominator factors makes coefficient extraction and diagonals tractable (Raichev-Wilson)` |
| 767 | `c1c71d53` | `Rule` | `Barvinok Short Rational Function` | `generating function of lattice points in a polyhedron sum_(m in P cap Z**n) x**m = sum_i eps_i * x**(v_i)/prod_(j=1..n)(1 - x**(g_ij)) (n factors per cone, polynomial time for fixed n)` |
| 768 | `616cb8ab` | `Rule` | `Parametric Partial Fractions (generic vs special)` | `a PFE with parameters (a, b, ...) is valid on the Zariski-open set where the denominator's root multiplicity pattern is constant; at the discriminant locus the coefficients blow up and merge into higher-order terms` |
| 769 | `59ba6c69` | `Rule` | `Vector Partial Fractions / Matrix-valued Rational Functions` | `for A(x) = P(x)/Q(x) with matrix numerator: same decomposition with matrix coefficients A_(ij); equals resolvent form (xI - M)**(-1) = sum_k P_k/(x - lambda_k) + nilpotent parts (Jordan)` |
| | | | **Multivariate identities (checked numerically)** | |
| 770 | `c468cfe0` | `Row` | `1/(x*y*(x + y))` | `(1/(x + y)**2)*(1/x + 1/y)` |
| 771 | `c7098dee` | `Row` | `1/(x*y*(x - y))` | `(1/(x - y)**2)*(1/y - 1/x)` |
| 772 | `45892333` | `Row` | `1/(x*y)` | `(1/(x + y))*(1/x + 1/y)` |
| 773 | `7975cd84` | `Row` | `1/(x*(x + y)*(x + 2*y))` | `1/(2*y**2*x) - 1/(y**2*(x + y)) + 1/(2*y**2*(x + 2*y))` |
| 774 | `3af23453` | `Row` | `1/((x - y)*(x - z))` | `(1/(y - z))*(1/(x - y) - 1/(x - z))` |
| 775 | `2293335c` | `Row` | `1/((x + y)*(x - y))` | `(1/(2*y))*(1/(x - y) - 1/(x + y))` |


### Part P07 — NUMERICAL CONDITIONING, SIGNAL PROCESSING, AND MACHINE LEARNING USES  (leaves 776..981)


#### P07.C01 Numerical Conditioning and Stable Evaluation  (leaves 776..788, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 776 | `2a5e7ba5` | `Rule` | `Multiple Root Sensitivity (Wilkinson)` | `a perturbation of size eps in the coefficients moves a root of multiplicity m by O(eps**(1/m)); the PFE of a nearly repeated pole has huge, nearly cancelling coefficients` |
| 777 | `359630d9` | `Rule` | `Residue Conditioning` | `A_i = P(r_i)/Q'(r_i) with \|Q'(r_i)\| = a_n*prod_(j!=i)\|r_i - r_j\|: clustered poles give huge residues of alternating sign (catastrophic cancellation when summed)` |
| 778 | `091c2b13` | `Rule` | `Cancellation in Evaluation` | `sum_i A_i/(x - r_i) loses relative accuracy about kappa ~ sum\|A_i/(x - r_i)\|/\|f(x)\|; for clustered poles evaluate P/Q directly (Horner/Clenshaw) or in barycentric form instead` |
| 779 | `bcb47a1f` | `Rule` | `Barycentric Form of Rational Functions` | `r(x) = (sum_j w_j*f_j/(x - x_j))/(sum_j w_j/(x - x_j)): numerically stable for evaluation and a PFE-like form with poles at the zeros of the denominator sum` |
| 780 | `b2a43dcf` | `Rule` | `Stable Conversion Strategy` | `for ill-conditioned decompositions: (1) group clustered poles and keep them as one higher-degree factor (block partial fractions), (2) use a Schur/Parlett block form for matrices, (3) use multiprecision for the roots` |
| 781 | `640791eb` | `Rule` | `Roots of Unity Conditioning` | `for Q = x**n - 1: \|residue\| = 1/n at every pole, condition number of the PFE is 1 (unitary DFT structure)` |
| 782 | `d51e3827` | `Rule` | `Chebyshev Nodes Residues` | `for Q = T_n(x): \|residue\| = sin(theta_k)/n, bounded by 1/n: stable; equispaced real poles give exponentially large residues (Runge phenomenon analogue)` |
| 783 | `a90d94a3` | `Rule` | `Inverse Laplace Numerics` | `partial fractions of F(s) are a bad numerical inverse Laplace method for high-order repeated poles; use Talbot contour, Stehfest, or rational (CF, Pade) approximation of e**(-s*t)` |
| 784 | `4eb27558` | `Rule` | `Matrix Function by Rational Expansion` | `f(A) = sum_j w_j*(z_j*I - A)**(-1) for a partial-fraction rational approximation f(x) ~ sum_j w_j/(z_j - x) (Caratheodory-Fejer, Talbot); solves shifted linear systems in parallel` |
| 785 | `b65a34f3` | `Rule` | `Exponential Rational Approximation (partial fractions, CF)` | `e**(-x) ~ r_(kk)(x) = c_0 + 2*Re sum_(j=1..k/2) c_j/(x - z_j) on [0, inf): type (k, k) Caratheodory-Fejer approximation with conjugate pole pairs z_j, the error decreases geometrically in k (Trefethen-Weideman-Schmelzer)` |
| 786 | `ef422329` | `Rule` | `Chebyshev Basis vs Partial Fractions` | `polynomials are stable in the Chebyshev basis, rational functions in the barycentric / partial fraction basis if poles are well separated from the interval` |
| 787 | `df27cbf7` | `Rule` | `Sensitivity of Poles of Rational Approximants` | `poles of Pade or AAA approximants may be spurious (Froissart doublets: pole near a zero with tiny residue); detect by \|residue\| < tol and remove` |
| 788 | `29d37164` | `Rule` | `Froissart Doublets` | `pairs (pole, zero) with tiny separation and tiny residue in noisy-data rational approximation; they have no counterpart in the true function and are removed by cleanup` |


#### P07.C02 Signal Processing and Control  (leaves 789..805, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 789 | `55856f0f` | `Rule` | `Parallel (Modal) Form of a Transfer Function` | `H(s) = d + sum_k r_k/(s - p_k) (distinct poles); conjugate pairs combine into real second-order sections (b_1*s + b_0)/(s**2 + a_1*s + a_0)` |
| 790 | `8946a894` | `Rule` | `Parallel Form of an IIR Filter` | `H(z) = c + sum_k r_k/(1 - p_k*z**(-1)) (MATLAB residuez); parallel real second-order sections for conjugate pairs; the cascade (SOS) form is preferred in fixed-point arithmetic` |
| 791 | `1c132bc9` | `Rule` | `Impulse Response from Poles and Residues` | `h(t) = sum_k r_k*e**(p_k*t) (Re parts of conjugate pairs: 2\|r\|*e**(Re p * t)*cos(Im p * t + arg r)); h[n] = sum r_k*p_k**n for the discrete case` |
| 792 | `cfca72fc` | `Rule` | `Transfer Function Moments (Markov parameters)` | `H(s) = sum_(k>=0) h_k*s**(-k-1) with h_k = C*A**k*B = sum_i r_i*p_i**k: a partial fraction expansion of the sequence of Markov parameters` |
| 793 | `9441a1b0` | `Rule` | `Gilbert Realization` | `for distinct poles H(s) = sum_k R_k/(s - lambda_k) with R_k = c_k*b_k^T (rank one for SISO/rank-limited MIMO): (A, B, C) = (diag(lambda_k), b_k, c_k) is a minimal modal realization` |
| 794 | `f04e80e7` | `Rule` | `Residue Matrix Rank = Multiplicity` | `for MIMO systems rank R_k equals the number of independent modes at pole lambda_k (McMillan degree = sum_k rank R_k for simple poles)` |
| 795 | `d6ae3d5e` | `Rule` | `Foster I Form (impedance)` | `a positive-real LC/RC/RL driving-point function Z(s) = a_0/s + a_inf*s + sum_k 2*a_k*s/(s**2 + w_k**2) (LC) has positive residues; realized as a series of parallel LC tanks` |
| 796 | `5123a041` | `Rule` | `Foster II Form (admittance)` | `Y(s) = b_0/s + b_inf*s + sum_k 2*b_k*s/(s**2 + w_k**2): a parallel connection of series LC branches` |
| 797 | `4d8c7193` | `Rule` | `RC Foster Form` | `an RC impedance Z(s) = z_inf + sum_k R_k/(1 + s*R_k*C_k) with all poles on the negative real axis and positive residues (series of parallel RC); RL admittance analogously` |
| 798 | `9174e04e` | `Rule` | `Cauer Forms (continued fraction)` | `Z(s) = a_1*s + 1/(b_1*s + 1/(a_2*s + ...)) (Cauer I) from repeated division with polynomial part extraction: ladder networks` |
| 799 | `ead8b8dc` | `Rule` | `Positive-Real Function Characterization` | `Z(s) rational is positive real iff its poles in Re(s) <= 0 have simple imaginary-axis poles with positive residues and Re Z(i*w) >= 0` |
| 800 | `57f3e01f` | `Rule` | `Spectral Factorization via PFE` | `S(w) = N(w**2)/D(w**2) >= 0: factor S(w) = H(i*w)*conj(H(i*w)) with H stable (poles in LHP) and minimum phase (zeros in LHP): partial fractions of S pair each pole p with -conj(p)` |
| 801 | `08b5a42c` | `Rule` | `Wiener Filter (rational spectra)` | `for S_(xy)/S_(xx) rational, the causal part [.]_+ is the PFE terms with poles in the left half-plane; anticausal part from right-half-plane poles` |
| 802 | `e87567e4` | `Rule` | `Prony / Matrix Pencil / ESPRIT` | `fit data y_n = sum_k r_k*p_k**n: poles are roots of the linear prediction polynomial (Prony) or eigenvalues of a Hankel pencil; residues solve a Vandermonde least squares problem: a numerical inverse of the PFE` |
| 803 | `e8e1290f` | `Rule` | `Sum of Exponentials Interpolation (Pade-Laplace)` | `a time series that is a sum of K exponentials has a rational Z-transform of degree K; rank of the Hankel matrix = K` |
| 804 | `76e21678` | `Rule` | `Stability from PFE Poles` | `continuous: Re(p_k) < 0 for all k; discrete: \|p_k\| < 1 for all k; repeated poles on the stability boundary produce polynomially growing modes` |
| 805 | `5fca11d8` | `Rule` | `Final and Initial Value Theorems` | `lim_(t->0+) f(t) = lim_(s->inf) s*F(s); lim_(t->inf) f(t) = lim_(s->0) s*F(s) if all poles of s*F(s) have Re < 0; analogs: x[0] = lim_(z->inf) X(z), x[inf] = lim_(z->1) (z - 1)*X(z)` |


#### P07.C03 Rational Approximation, Resolvents, and Learning  (leaves 806..828, 23 leaves)

| ord | key | kind | expression | value |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 806 | `42e404bc` | `Rule` | `AAA Algorithm (Adaptive Antoulas-Anderson)` | `greedy barycentric rational approximation r(x) = n(x)/d(x) with support points chosen to maximize the error; weights from the smallest singular vector of a Loewner matrix; poles = eigenvalues of an arrowhead pencil, residues r_k = n(p_k)/d'(p_k)` |
| 807 | `da60ea8f` | `Rule` | `Loewner Framework` | `from sampled transfer function data (lambda_i, v_i), (mu_j, w_j) builds the Loewner matrix L_(ij) = (v_i - w_j)/(lambda_i - mu_j) whose rank equals the McMillan degree; yields a descriptor realization = rational interpolant in pole-residue form` |
| 808 | `cdfec51c` | `Rule` | `Vector Fitting (Gustavsen-Semlyen)` | `iterates a relocation of poles: fit sigma(s)*f(s) = sum_k c_k/(s - q_k) + d with sigma(s) = 1 + sum_k c~_k/(s - q_k) and move q_k to the zeros of sigma (eigenvalues of A - b*c~^T); converges to a pole-residue model` |
| 809 | `6634b938` | `Rule` | `RKFIT and Rational Krylov Fitting` | `fits f(A)b by a rational Krylov space with poles chosen to approximate transfer data; the resulting model f(A)b ~ V*r(H)*e_1 has pole-residue form via the Hessenberg eigenproblem` |
| 810 | `6bcf62d4` | `Rule` | `Resolvent Decomposition` | `(z*I - A)**(-1) = sum_k sum_(j=1..m_k) (A - lambda_k*I)**(j-1)*P_k/(z - lambda_k)**j with spectral projections P_k = (1/(2*pi*i)) oint_(\|z-lambda_k\|=eps) (z*I - A)**(-1) dz` |
| 811 | `4663f4ef` | `Rule` | `Spectral Projector Formula` | `for distinct eigenvalues P_k = prod_(j!=k)(A - lambda_j*I)/(lambda_k - lambda_j) (Lagrange interpolation in A); P_k*P_l = delta_(kl)*P_k, sum P_k = I` |
| 812 | `dc7eadef` | `Rule` | `Riesz Functional Calculus` | `f(A) = (1/(2*pi*i)) oint_Gamma f(z)*(z*I - A)**(-1) dz = sum_k sum_j f**(j-1)(lambda_k)/(j-1)! * (A - lambda_k*I)**(j-1)*P_k (Gamma encloses the spectrum)` |
| 813 | `8d6984eb` | `Rule` | `Diagonal State Space Models (S4D, S5)` | `SSM kernel K_t = C*exp(t*Lambda)*B = sum_k c_k*b_k*e**(lambda_k*t): the transfer function sum_k c_k*b_k/(s - lambda_k) is a partial-fraction sum with poles lambda_k; S4 computes the generating function by a Cauchy kernel sum_k c~_k/(z - lambda_k)` |
| 814 | `a4a7faa9` | `Rule` | `Cauchy Kernel Evaluation` | `evaluating sum_j c_j/(x_i - y_j) at many points (Cauchy matrix-vector product) costs O(n log**2 n) via fast multipole or O(n m) naive; used in S4 convolution kernel computation` |
| 815 | `e6349cb8` | `Rule` | `Rational Activation Functions` | `f(x) = P(x)/Q(x) with learnable coefficients (Pade Activation Unit, rational neural networks, RAF): the partial-fraction form shows poles; require Q > 0 (safe PAU: Q = 1 + \|b_1 x\| + ...) to avoid singularities` |
| 816 | `8588ba4a` | `Rule` | `Rational Neural Networks Approximation` | `rational layers can approximate \|x\| with error O(exp(-c*sqrt(n))) (Newman) versus O(1/n) for polynomials/ReLU: the PFE of the Zolotarev/Newman rational approximant has real negative poles clustered at 0` |
| 817 | `158b91bb` | `Rule` | `Newman Rational Approximation to \|x\|` | `r(x) = x*(p(x) - p(-x))/(p(x) + p(-x)) with p(x) = prod_(k=0..n-1)(x + xi**k), xi = e**(-1/sqrt(n)): max over -1 <= x <= 1 of abs(abs(x) - r(x)) <= 3*e**(-sqrt(n))` |
| 818 | `aac41bde` | `Rule` | `Zolotarev Rational Approximation` | `best rational approximation to sign(x) on [-b, -a] union [a, b] has error exponentially small in the degree: poles/zeros interlace on the imaginary axis (elliptic function construction)` |
| 819 | `5063bdd0` | `Rule` | `Hypoexponential and Phase-Type Distributions` | `sum of independent exponentials with distinct rates lambda_i: density f(t) = sum_i (prod_(j!=i) lambda_j/(lambda_j - lambda_i))*lambda_i*e**(-lambda_i*t), Laplace transform prod_i lambda_i/(s + lambda_i) = partial fractions with weights prod_(j!=i) lambda_j/(lambda_j - lambda_i)` |
| 820 | `2f7d6568` | `Rule` | `Erlang-k and Hyperexponential Laplace` | `Erlang: (lambda/(s + lambda))**k <-> lambda**k*t**(k-1)*e**(-lambda*t)/(k-1)!; hyperexponential: sum_i p_i*lambda_i/(s + lambda_i) <-> sum_i p_i*lambda_i*e**(-lambda_i*t)` |
| 821 | `0eb8231d` | `Rule` | `Queueing Transforms` | `M/M/1 sojourn-time and similar queueing Laplace transforms are rational in s: the dominant (rightmost) pole sets the exponential tail decay rate of the distribution` |
| 822 | `a7b0cf05` | `Rule` | `Probability Generating Function Inversion` | `G(z) = S(z) + sum_k A_k/(z_k - z) (partial fractions, poles z_k outside the unit disc): P(N = n) = sum_k A_k*z_k**(-n-1) for n > deg S; the nearest pole gives the geometric tail rate 1/\|z_1\|` |
| 823 | `2080a137` | `Rule` | `Cauchy-type Layers` | `layers computing y_i = sum_j c_j/(x_i - theta_j) (Cauchy layers) are partial fraction evaluation maps with learnable poles theta_j and residues c_j; used for efficient long-range convolution (S4) and rational interpolation` |
| 824 | `da2787ef` | `Rule` | `==== FALLBACK AND APPROXIMATION METHODS` | `PARTIAL FRACTIONS ====` |
| | | | **Hypoexponential weights (verified)** | |
| 825 | `0c62edb4` | `Row` | `L**(-1){a*b*c/((s + a)*(s + b)*(s + c))} (a, b, c distinct, > 0)` | `a*b*c*(e**(-a*t)/((b - a)*(c - a)) + e**(-b*t)/((a - b)*(c - b)) + e**(-c*t)/((a - c)*(b - c))) * H(t)` |
| 826 | `f6c3c26a` | `Row` | `L**(-1){lambda**2/(s + lambda)**2}` | `lambda**2*t*e**(-lambda*t) * H(t) (Erlang-2 density)` |
| 827 | `30d02f2e` | `Row` | `L**(-1){lambda**3/(s + lambda)**3}` | `lambda**3*t**2*e**(-lambda*t)/2 * H(t) (Erlang-3 density)` |
| 828 | `09d01c6c` | `Row` | `Z-transform PGF of Geometric(p) on {1, 2, ...}` | `G(z) = p*z/(1 - (1 - p)*z): P(N = n) = p*(1 - p)**(n-1)` |


#### P07.C04 Diagnosis for partial fraction fallbacks  (leaves 829..833, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 829 | `8257c51e` | `Rule` | `PF route choice by denominator knowledge: denominator given in factored form with small integer roots` | `exact cover-up and linear solve; denominator known only as a coefficient vector of degree n <= ~30 and well separated roots -> numerical roots plus residues; n large (10**3 to 10**6) -> never factor, use Hermite/Horowitz-Ostrogradsky reduction, structured solves or FFT-based residue formulas; numerator and denominator only available as samples -> rational approximation (AAA, Thiele, Floater-Hormann, Pade) and read poles from the fit.` |
| 830 | `b7ec3a4c` | `Rule` | `PF failure signature of full expansion` | `coefficient growth 1/prod(z_i - z_j) exceeds 1/eps when roots cluster (clustering distance delta, multiplicity m gives conditioning ~ delta**-(m-1)); residue sum check sum_k r_k = lim z*f(z) violated by more than 1e3*eps*max abs r_k signals loss of digits; recompute in higher precision or merge the cluster into one higher-order pole.` |
| 831 | `5415adda` | `Rule` | `PF exact versus numeric threshold` | `over Q with integer coefficients of b bits and degree n, exact squarefree decomposition costs O~(n*b) bit operations per modular image and is always preferred when only the squarefree or Hermite part is needed; numeric roots are needed only when linear factors over C are the deliverable.` |
| 832 | `bf31ef80` | `Rule` | `PF diagnostic of what is wanted` | `only the integral of p/q (use Hermite then Rothstein-Trager, no roots needed for the rational part); only the inverse Laplace or Z transform at few t (use Talbot contour or sum over residues of dominant poles); only the dominant poles (use Pade or Krylov, not full decomposition); only the polynomial part (one Euclidean division).` |
| 833 | `d49c4101` | `Rule` | `PF condition number of residue map` | `relative condition of residue r_k = N(z_k)/D'(z_k) with respect to coefficient perturbation of D is about sum_j abs(a_j)*abs(z_k)**j / (abs(z_k)*abs(D'(z_k))) times growth; a Wilkinson-type root set (z_k = 1..20) gives residues of size 1e17 and relative errors 1e-2 in double precision.` |


#### P07.C05 Numerical denominator roots (simple roots)  (leaves 834..847, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 834 | `0d066200` | `Rule` | `Aberth-Ehrlich iteration` | `z_k <- z_k - w_k/(1 - w_k*sum_{j!=k} 1/(z_k - z_j)) with w_k = D(z_k)/D'(z_k); cubic local convergence for simple roots (spot check on x**5-1: errors 1.8e-1, 9e-3, 4e-7, 2e-16), cost O(n**2) per sweep, O(n) with fast multipole summation for the pole sum; failure on multiple roots (drops to linear, rate (m-1)/m) and with bad start (use circles from the Newton polygon).` |
| 835 | `c8f6f9ba` | `Rule` | `Aberth starting points by Newton polygon` | `place n points on circles of radii u_i computed from the upper convex hull of (i, log abs a_i), angles 2*pi*k/n_i + offset sigma; reduces sweeps from O(n) to a small constant for badly scaled polynomials and avoids overflow by working with log-scaled evaluation.` |
| 836 | `0d78d453` | `Rule` | `Aberth stopping rule with inclusion discs` | `stop when each root has a disc of radius n*abs(D(z))/abs(D'(z)) (Gershgorin-type or Smith bound r_k = n*abs(D(z_k)/prod_{j!=k}(z_k - z_j)/a_n)) disjoint from the others; the disc is a rigorous enclosure when evaluation error bound is added.` |
| 837 | `4e1e153b` | `Rule` | `MPSolve` | `Aberth with multiprecision, adaptive precision and cluster detection; at working precision p bits needs about p >= log2(1/target accuracy) + log2 of the condition; cost for dense degree n is O(n**2) per iteration with O(log(n)+log(precision)) iterations per root; certified output as discs, handles polynomials given as black-box oracle and sparse or structured coefficients.` |
| 838 | `ec601ae0` | `Rule` | `Jenkins-Traub three-stage (RPOLY/CPOLY)` | `no-shift, fixed-shift and variable-shift stages with H-polynomial sequence; order of convergence 2.618 (golden ratio squared) for the variable shift stage with real-arithmetic variant for real coefficients; cost about 10 n**2 flops for all roots by deflation; failure: deflation instability when roots are found in increasing modulus is avoided by the stage design but errors accumulate for n above ~50 with clusters.` |
| 839 | `b6aa01a5` | `Rule` | `Companion matrix eigenvalue root finder (Edelman-Murakami, Francis QR)` | `eigenvalues of the n by n companion matrix by Hessenberg QR give all roots in O(n**3) time, O(n**2) memory; backward stable for the matrix but not for the coefficients unless balanced, with coefficient-wise backward error O(n*eps*norm of coeffs) after Edelman-Murakami scaling.` |
| 840 | `cd6188b0` | `Rule` | `Fast structured QR for companion matrices (Aurentz-Mach-Vandebril-Watkins)` | `exploit unitary-plus-rank-one structure, O(n**2) time and O(n) memory for all roots, backward stable in the coefficient norm; practical for n up to 10**4 where dense LAPACK QR is impossible.` |
| 841 | `9d19ba7d` | `Rule` | `Newton with deflation (Wilkinson)` | `find one root by Newton, divide out by synthetic division, continue; use forward deflation for smallest modulus first and backward for largest first, otherwise error grows as the product of deflation errors; always polish each root against the original polynomial (one or two Newton steps).` |
| 842 | `21e1a06f` | `Rule` | `Laguerre iteration for roots` | `z <- z - n*D/(D' +- sqrt((n-1)*((n-1)*D'**2 - n*D*D''))), cubic convergence for simple roots and practically globally convergent for real-rooted polynomials; linear convergence for multiple roots with factor (m-1)/m; one root costs O(n) per step.` |
| 843 | `f2802832` | `Rule` | `Durand-Kerner (Weierstrass) simultaneous iteration` | `z_k <- z_k - D(z_k)/(a_n*prod_{j!=k}(z_k - z_j)), quadratic local convergence, O(n**2) per sweep; Aberth is preferred (cubic) with the same cost; both converge linearly on multiple roots.` |
| 844 | `666b37e6` | `Rule` | `Root finding for real-rooted denominators by Sturm-Hermite or eigenvalues of a Jacobi (tridiagonal) matrix` | `when the denominator is an orthogonal-type polynomial, roots are the eigenvalues of the symmetric tridiagonal recurrence matrix, backward stable O(n**2) by QL, nodes with weights as in Golub-Welsch.` |
| 845 | `2bf3fa68` | `Rule` | `Newton-Raphson on rational function directly with Halley correction` | `apply to F(z) = N/D for poles search of f via 1/f (zeros of D/N with Halley, cubic) when D is only available as a black-box; preferred over differentiating D numerically.` |
| 846 | `d59acdb1` | `Rule` | `Deflation by Muller on the rational function` | `Muller's method (order 1.84) applied to f(z)*prod(z - found poles) removes known poles to find the next pole without coefficient arithmetic; used when only evaluations of f are available.` |
| 847 | `563c5dfd` | `Rule` | `Wilkinson sensitivity of root to coefficient` | `dz_k/da_j = -z_k**j/D'(z_k) so relative root sensitivity abs(a_j)*abs(z_k)**(j-1)/abs(D'(z_k)); Wilkinson polynomial with a_19 perturbed by 2**-23 moves roots 16 and 17 into a complex pair, diagnosing the need for exact or multiprecision coefficients.` |


#### P07.C06 Clustered and multiple roots  (leaves 848..855, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 848 | `88d0c30f` | `Rule` | `Numerical multiplicity structure from approximate GCD` | `gcd(D, D') of nearly common factors via SVD of the Sylvester or Bezout matrix (smallest singular value below tol marks degree of gcd), giving squarefree factor D/g with sensitivity set by the gap between sigma_k and sigma_{k+1}.` |
| 849 | `3d4116bf` | `Rule` | `Zeng multiplicity structure algorithm (MultRoot)` | `Gauss-Newton on the pejorative manifold of a multiplicity pattern (m_1,...,m_k): minimise norm of D - a_n*prod (z - z_j)**m_j over the z_j, with the multiplicities found from successive approximate gcds of D and its derivatives; recovers roots with accuracy about eps**(1) (full backward accuracy) instead of eps**(1/m) from Newton on D alone.` |
| 850 | `843b7353` | `Rule` | `Kahan pejorative manifold and Gauss-Newton` | `the set of polynomials of fixed degree with root multiplicity pattern is a smooth manifold, its codimension is n - k; a polynomial on or near the manifold has root errors of order eps relative to the manifold, unlike unstructured perturbation (eps**(1/m)); Gauss-Newton converges quadratically for small residual, linearly with rate proportional to residual otherwise.` |
| 851 | `73f2b439` | `Rule` | `Cluster treatment by contour integrals` | `the sum s_p = sum over cluster roots z_j**p by (1/(2*pi*i)) integral of z**p*D'(z)/D(z) dz on a circle enclosing the cluster, trapezoid with N points is exact to relative error r**N-type geometric decay, stable even when individual roots are ill-conditioned; the cluster centroid and the cluster polynomial coefficients then follow by Newton identities.` |
| 852 | `3e9879ad` | `Rule` | `Cluster merging rule in partial fractions` | `when roots within distance delta < tol^(1/m) of each other are detected, treat them as one pole of order m at the centroid c and expand f in powers of (z - c)**-j with j=1..m, with coefficients from Taylor coefficients of f*(z - c)**m on a contour (FFT), error O(delta/R) relative to the nearest other pole distance R.` |
| 853 | `1ebd41a0` | `Rule` | `Pade-Laurent for near-multiple poles` | `fit pole cluster by a rational function with matched local moments, giving the first m Laurent coefficients accurate while the individual poles remain unresolved; the partial fraction of the cluster is replaced by the stable block (c_1/(z - c) + ... + c_m/(z - c)**m).` |
| 854 | `3c0387d3` | `Rule` | `Root-counting by argument principle before factoring` | `number of zeros in a disc is (1/(2*pi*i)) integral D'/D dz, computed by trapezoid with N >= 8 points (integer rounding gives exact answer when the disc boundary is distance >= 0.1*r from a root); use to choose cluster discs and to certify pole counts.` |
| 855 | `4e6e1a05` | `Rule` | `Smale alpha-theory certification` | `if alpha(D,z) = max_{k>=2} abs(D(z)/D'(z))*abs(D^(k)(z)/(k!*D'(z)))**(1/(k-1)) < (13 - 3*sqrt(17))/4 = 0.1577 then Newton from z converges quadratically to a unique root; certifies simple root approximants with exact arithmetic only on a few evaluations.` |


#### P07.C07 Residue evaluation without the factored form  (leaves 856..863, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 856 | `9aa45c23` | `Rule` | `Residue at simple pole by derivative formula` | `r_k = N(z_k)/D'(z_k), cost O(n) per pole with Horner (O(n**2) total); in fast form use multipoint evaluation of N and D' at all poles in O(M(n) log n) using subproduct trees; stable when the z_k are accurate to relative eps_z because relative error of r_k is about n*eps_z*cond.` |
| 857 | `00584c00` | `Rule` | `Heaviside cover-up numerics` | `r_k = N(z_k)/prod_{j!=k}(z_k - z_j)/a_n; absolute error of order eps*abs(r_k)*(sum over j of abs(z_k)/abs(z_k - z_j)); loses digits when poles cluster or when abs(N(z_k)) is a difference of large terms; use Horner with compensated (Ogita-Rump-Oishi) evaluation to restore working-precision twice.` |
| 858 | `a5c25954` | `Rule` | `Residue by Cauchy trapezoid on a circle` | `r_k = (1/N) sum_{m=0}^{N-1} f(z_k + rho*w**m)*rho*w**m with w=e**(2*pi*i/N); error decays like (rho/d)**N where d is the distance to the nearest other pole (spot check on f=1/((z-1)(z-2)(z-3)) at 2 with rho=0.5: N=8,16,32 give errors 3.9e-3, 1.5e-5, 2.3e-10); cost N evaluations of f, requires no knowledge of D'.` |
| 859 | `a140db55` | `Rule` | `Higher-order pole coefficients by FFT of Laurent series` | `coefficients c_{-j} of the pole of order m at z0 are the DFT of f(z0 + rho*w**k) times rho**-j, the error is geometric (rho/d)**N plus aliasing from c_{-j-N}; choose N >= 2m + 16 and rho = d/2 for 1e-5 relative; ill-conditioned for large j since amplification is rho**-j.` |
| 860 | `24b60b36` | `Rule` | `Residues at all poles from one contour sample (Prony-free)` | `evaluate f on the unit circle at M points and compute moments mu_p = (1/M) sum f(z_k)*z_k**p = sum_j r_j*z_j**p for the poles inside; then Hankel eigenproblem (Beyn contour integral method, SLICOT-free) gives poles and residues; M must exceed twice the number of poles inside, error geometric in (R_inner/R_outer)**M.` |
| 861 | `49a5e704` | `Rule` | `Beyn contour method for poles of meromorphic f` | `moments A_0 = (1/(2*pi*i)) integral f(z) V dz, A_1 = (1/(2*pi*i)) integral z f(z) V dz with random probing matrix V; SVD of A_0 gives rank = number of poles inside, eigenvalues of the reduced matrix give the poles; cost = number of quadrature nodes (typically 16-64) evaluations of f, accuracy exponential in the node count.` |
| 862 | `adeaa32a` | `Rule` | `Residue by Lagrange interpolation form` | `when f is sampled on a grid, r_k = N(z_k)/D'(z_k) is replaced by the barycentric weight w_k = 1/prod_{j!=k}(x_k - x_j); for Chebyshev points of second kind w_k = (-1)**k (halved at ends) so the partial fraction of N/prod(z - x_k) is the barycentric formula with unit-size weights (stable, no cancellation).` |
| 863 | `932d7946` | `Rule` | `Sum-check and moment diagnostics` | `verify sum_k r_k = coefficient of z**(n-1) of N / a_n (degree deficiency one) and sum_k r_k z_k**p = coefficients of the expansion at infinity for p up to deficiency-2; a relative violation above 100*eps*max abs r_k means bad conditioning, not a bug, so switch to compensated or multiprecision arithmetic.` |


#### P07.C08 Rational and barycentric approximation (when no closed partial fraction exists)  (leaves 864..874, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 864 | `6498aa71` | `Rule` | `AAA algorithm (Nakatsukasa-Sete-Trefethen)` | `greedy barycentric rational r(z) = sum w_j f_j/(z - z_j) / sum w_j/(z - z_j) with support points chosen by max residual, weights by the smallest right singular vector of the Loewner matrix; cost O(M m**3) for M samples and degree m; typically converges root-exponentially or exponentially; poles come from a generalised eigenvalue problem of size m+2 and residues from the formula r_j = N(p_j)/D'(p_j).` |
| 865 | `0b5854bd` | `Rule` | `AAA failure modes and remedies` | `spurious Froissart doublets (pole-zero pairs with residue below 1e-13) are removed by cleanup (delete poles with abs(residue) < tol, refit by least squares); stalls when sample set does not resolve the singularity (add sample points near the branch point); pole accuracy about sqrt(eps) for ill-conditioned problems.` |
| 866 | `42f479a4` | `Rule` | `AAA-Lawson refinement and AAA-LS` | `after AAA, a few iterations of Lawson reweighting give near-minimax error; AAA-LS for noisy data uses a fixed pole set from AAA and solves a linear least squares problem for residues, which is stable and gives a true partial fraction form with Cauchy matrix columns 1/(z - p_j).` |
| 867 | `6ad82be3` | `Rule` | `Vector fitting and RKFIT for pole relocation` | `iterate the model r(z) = sum c_k/(z - a_k) by solving the linear problem for sigma(z)=1 + sum d_k/(z - a_k), then take zeros of sigma as new poles, converges in a few iterations for response data with well-separated poles; relaxed vector fitting avoids trivial solution; passivity violations need enforcement for circuit use.` |
| 868 | `8e8c0701` | `Rule` | `Barycentric rational interpolation with Floater-Hormann weights` | `blending d+1 local polynomials gives a rational interpolant with no real poles on the interval and weights w_k = (-1)**(k-d) sum_{i in J_k} prod_{j=i, j!=k}^{i+d} 1/abs(x_k - x_j) (closed form, no linear solve); error O(h**(d+1)) for equispaced nodes with bounded condition number (Lebesgue constant O(log n) at d fixed); use d = 3 to 8 for equispaced data.` |
| 869 | `b1714c51` | `Rule` | `Berrut interpolant` | `weights (-1)**k with no real poles, error O(h) only (d=0 case of Floater-Hormann); a baseline for equispaced nodes where polynomial interpolation fails by Runge phenomenon; cost O(n) per evaluation, O(n) setup.` |
| 870 | `684ac87d` | `Rule` | `Thiele continued fraction interpolation` | `f(x) = f0 + (x-x0)/(rho1 + (x-x1)/(rho2 + ...)) with inverse differences; cost O(n**2) setup, O(n) evaluation, unattainable points possible when an inverse difference is infinite (diagnose by pole proximity to data, then use a different ordering or the barycentric form).` |
| 871 | `d589ddd2` | `Rule` | `Pade approximant via Toeplitz solve or Pade-Hermite recursion` | `[L/M] from L+M+1 Taylor coefficients by an M by M Toeplitz solve, cost O(M**2) by Levinson or Trench, O(M log**2 M) by fast Hankel; error f - [L/M] = O(z**(L+M+1)); robust variant uses SVD of the Toeplitz matrix (Gonnet-Guettel-Trefethen) to remove degenerate or spurious defect.` |
| 872 | `8c929c82` | `Rule` | `Robust Pade by SVD truncation (Gonnet-Guettel-Trefethen)` | `choose rank by dropping singular values below tol relative to the largest, which removes Froissart doublets; accuracy is retained to about tol while the degree shrinks to the true degree of the underlying rational function.` |
| 873 | `0c8749d0` | `Rule` | `Pade-Laplace and Pade-Z diagnostics` | `for f(s) known only by series, poles of the [M-1/M] approximant converge to dominant poles with error ~ rate (\|z_dominant\|/\|z_next\|)**(2M) in the Stieltjes case (de Montessus de Ballore theorem for meromorphic f with M poles inside the disc); use as the pole finder when only the first 2M coefficients exist.` |
| 874 | `c5030bd4` | `Rule` | `Loewner framework for data-driven rational fit` | `build Loewner and shifted Loewner matrices from left and right samples, rank of Loewner matrix = McMillan degree, realisation (E, A, B, C) gives the transfer function and poles directly, exact interpolation of the data, cost O(M**3) with SVD; ideal for scattering and frequency response samples.` |


#### P07.C09 Structured linear solves for coefficients  (leaves 875..881, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 875 | `1c15f38e` | `Rule` | `Cauchy-like displacement structure` | `unknown partial fraction coefficients solve C c = f where C_{ij} = 1/(z_i - p_j) (Cauchy matrix), displacement rank 1 (Z*C - C*P = 1*1**T), solved in O(n**2) by Gohberg-Kailath-Olshevsky (GKO) Gaussian elimination with partial pivoting or O(n log**2 n) by superfast methods; the Cauchy matrix is ill-conditioned for clustered nodes but the pivoted GKO solution is componentwise accurate for many totally positive cases.` |
| 876 | `22430822` | `Rule` | `Vandermonde-type solves by Bjorck-Pereyra` | `coefficients of the Newton-form or monomial-form partial fraction when numerator is expanded as sum c_k*prod_{j!=k}(z - z_j) cost O(n**2) with componentwise forward error bounded by (n*eps)*condition of the monotone-ordered system, exact accuracy for nodes ordered monotonically on the positive axis.` |
| 877 | `c38a6e93` | `Rule` | `Fast inverse of a Cauchy matrix by Cauchy formula` | `(C**-1)_{ij} = a_i*b_j/(z_j - p_i)-form with a, b given by products prod(z_j - p_i)/prod(...) so the inverse is itself Cauchy-like and applying it costs O(n**2) or O(n log**2 n) with the fast multipole method; this is the algebraic form of the partial-fraction-to-numerator map.` |
| 878 | `8d9d5303` | `Rule` | `Fast multipole evaluation of sum r_k/(z - p_k)` | `the Rokhlin-Greengard method reduces the O(n*M) evaluation of the partial fraction at M points to O(n + M) with a tolerance-dependent constant ~ p**2 ops for p = log(1/tol) expansion terms; use for many poles (n above ~200) and for transient evaluation of inverse transforms.` |
| 879 | `14886b11` | `Rule` | `Fast conversion between partial fraction and rational form` | `numerator of sum r_k/(z - p_k) over common denominator by the divide-and-conquer subproduct tree costs O(M(n) log n); conversion back (residues from numerator and denominator) is multipoint evaluation of N and D', also O(M(n) log n); constants about 5-10 times a single multiplication M(n) per level.` |
| 880 | `fb768181` | `Rule` | `Interpolation at roots of unity for cyclotomic denominators` | `when D(z) = z**n - 1 the partial fraction coefficients of N/D are r_k = N(w**k)*w**k/n, which is the DFT of N coefficients, cost O(n log n) and unitarily stable; generalises to denominators z**n - c by scaling.` |
| 881 | `acc26b85` | `Rule` | `Displacement-rank approach to multivariate and matrix PF` | `matrix rational function (zI - A)**-1 = sum P_k/(z - lambda_k) has projectors P_k from the Schur form or from contour integrals; for non-normal A the residues P_k have norm equal to the eigenvalue condition number (up to 1e8 for Jordan-nearby), so decompose in the Schur basis block-wise.` |


#### P07.C10 Reduction without full factoring  (leaves 882..891, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 882 | `f93eb646` | `Rule` | `Hermite reduction` | `write N/D = d/dz(c/e) + a/b with b squarefree and e = gcd(D, D') using Euclid-type steps, no root finding; cost O(M(n) log n) with Mack's linear version or Horowitz-Ostrogradsky linear algebra, O(n**3) naive; deliverable is the rational part of the integral plus a squarefree remainder.` |
| 883 | `a43633f3` | `Rule` | `Horowitz-Ostrogradsky method` | `integral N/D = C/E + integral A/B where B = D/gcd(D,D'), E = gcd(D,D'), deg C < deg E, deg A < deg B; unknown coefficients solve a linear system of order deg D, O(n**3) in dense form, O(n**2) with structured solvers; coefficients stay rational so exact over Q; failure: coefficient swell about n*b bits.` |
| 884 | `308264c7` | `Rule` | `Rothstein-Trager resultant` | `log part of integral A/B (B squarefree) is sum over roots c of R(t) = resultant_z(B, A - t*B') of c*log(gcd(B, A - c*B')), so the logarithm coefficients are the roots of the resultant of degree deg B; avoids factoring B over C and gives the smallest algebraic extension; cost O~(n**2) with subresultant PRS and modular methods.` |
| 885 | `6c3724e0` | `Rule` | `Lazard-Rioboo-Trager improvement` | `obtain the gcds from the subresultant polynomial remainder sequence of B and A - t*B' directly, skipping the separate gcd computations; same output as Rothstein-Trager with 2 to 10 times less work for degree above 20.` |
| 886 | `3f1e5416` | `Rule` | `Squarefree decomposition by Yun` | `g = gcd(D, D'), then iterate b_i = gcd of successive quotients, giving D = prod b_i**i with b_i squarefree and pairwise coprime in O(M(n) log n) operations over characteristic zero; in characteristic p additional p-th root steps are needed (diagnose by D' = 0).` |
| 887 | `64627759` | `Rule` | `Bronstein-Salvy and Trager splitting` | `factor the denominator only over its splitting field when necessary; compute integral with minimal algebraic extension, the number of algebraic constants equals the number of distinct roots of the Rothstein-Trager resultant, not n.` |
| 888 | `0decb594` | `Rule` | `Partial fraction without splitting field (irreducible factor basis)` | `decompose over Q into terms a(z)/q_i(z)**j with q_i irreducible over Q and deg a < deg q_i, computed by the Chinese remainder theorem and q-adic expansion with a cost O~(n) per factor; the output stays rational and is correct whenever the roots are not individually required.` |
| 889 | `91daa3ea` | `Rule` | `Modular and p-adic lifting of partial fractions` | `compute the decomposition modulo a good prime p (squarefree denominator image), then Hensel lift coefficients quadratically to p**(2**k) until rational reconstruction recovers numerators; cost O(M(n) log n) per modular image, bit size of the result bounded by Hadamard-type bound; use when intermediate swell would otherwise dominate.` |
| 890 | `3ae6fc44` | `Rule` | `Rational reconstruction of coefficients` | `from c mod m with m > 2*N*D recover c = a/b by the half-gcd of (m, c), unique when abs(a) <= N and b <= D with 2*N*D < m; failure signalled by gcd(b, m) > 1 or size bound exceeded, then add a prime and use the CRT.` |
| 891 | `b9d25e25` | `Rule` | `Chinese-remainder reconstruction of denominators with bad primes` | `primes dividing the resultant of D and D' or the leading coefficient give a wrong degree of squarefree factorisation and are discarded by checking degrees against the majority; probability a random 63-bit prime is bad is about n*b/2**63 so one check is enough.` |


#### P07.C11 Sparse and very high-degree rational functions  (leaves 892..895, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 892 | `e2ce6261` | `Rule` | `Sparse rational function interpolation (Ben-Or-Tiwari, Zippel-style Newton-Hankel)` | `recover sparse N and D from black-box evaluations along geometric progressions, 2T evaluations for T terms for the Hankel step plus a normalisation by fixing one coefficient; failure with cancellation of common factors needs a prior gcd step.` |
| 893 | `2ba33cd6` | `Rule` | `Thiele-Newton rational reconstruction for multivariate parametric PF` | `reconstruct dependence of coefficients on a parameter by Thiele in one variable and Newton in the rest (Cuyt-Lee), with total evaluations about (d_N + d_D + 1)*prod(degrees); used when parametric symbolic expansions are too large for expression swell.` |
| 894 | `dda9af03` | `Rule` | `Evaluation of huge partial fractions by the fast summation of residues` | `for n above 10**4, truncate the sum to the K poles nearest the evaluation region exactly and cover the far poles by a low-degree multipole expansion; error bound is (R_near/R_far)**p where p is the number of expansion terms.` |
| 895 | `d538fcb7` | `Rule` | `Black-box rational function PF by modular images` | `evaluate the black-box at points mod p, reconstruct the PF denominators by the Euclidean algorithm in O(d**2) points, then lift; total cost O(d**2) black-box evaluations; limited by the degree bound d which must be known or doubled until the rational reconstruction stabilises.` |


#### P07.C12 Inverse Laplace and Z transforms  (leaves 896..904, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 896 | `a8c21640` | `Rule` | `Inverse Laplace via PF in floating point` | `f(t) = sum r_k e**(p_k t) is stable only if sum of abs(r_k) is comparable to abs(f); error is eps*sum abs(r_k*e**(p_k t)); for closely spaced poles r_k alternate in sign with size delta**-(m-1) and the sum cancels, so use cluster merging or a Talbot contour instead.` |
| 897 | `afdbad87` | `Rule` | `Talbot contour for inverse Laplace of rational F` | `f(t) = (1/(2*pi*i)) integral e**(s t)F(s) ds on s(theta) = (N/t)*(0.5017 theta*cot(0.6407 theta) - 0.6122 + 0.2645 i theta) with N-point trapezoid, error about 1e-(0.6*N) in exact arithmetic, needs working precision of about 0.6*N digits; cost N complex evaluations of F; no PF at all; fails when poles lie to the right of the contour (shift s0 first).` |
| 898 | `b8a2b344` | `Rule` | `Weideman and Trefethen parameter choice for Talbot` | `with N points the optimal contour of cotangent form gives error O(e**(-1.358 N)) (parabolic variants e**(-1.05 N)), with practical N=16 to 32 giving 1e-10 to 1e-15 in double precision when F is analytic off the negative axis.` |
| 899 | `f873f14f` | `Rule` | `Zakian and Gaver-Stehfest inversion cautions` | `Gaver-Stehfest uses weights growing like 10**(0.75 N) so N digits of working precision are needed (N=14 gives 1e-5 accuracy in double precision and fails for oscillatory f); use only with multiprecision and for monotone, non-oscillating f.` |
| 900 | `ce642db3` | `Rule` | `Z-transform inverse by PF versus recursion` | `for a rational X(z) the sequence x_n = sum r_k p_k**n grows as the largest abs(p_k)**n; for n up to 10**6 the PF terms with abs(p_k) < 1 decay and can be dropped after n > log(eps)/log(rho), while an IIR recursion costs O(deg) per step and is stable only when poles are inside the unit disc.` |
| 901 | `2ad7f9ee` | `Rule` | `Z-transform inverse by Cauchy FFT` | `x_n = (1/N) sum_k X(R*w**k)*(R*w**k)**n evaluated for n=0..N-1 as a DFT, error R**(-N) type aliasing; choose R slightly below the nearest pole modulus minus the radius of convergence margin so the aliasing is below 1e-12, no root finding at all.` |
| 902 | `d5fa8cf5` | `Rule` | `Series and recurrence use of PF` | `coefficient of z**n in N/D by the linear recurrence of D, cost O(deg D) per term, or Bostan-Mori in O(M(d) log n) for a single far coefficient n (halving n by multiplying numerator and denominator by D(-z)); PF is useful only for asymptotics.` |
| 903 | `49e3e475` | `Rule` | `Asymptotic of coefficients by dominant poles` | `[z**n] f ~ sum over dominant poles p of Res * p**(-n-1) with relative error O((abs(p_dominant)/abs(p_next))**n); when two poles tie in modulus the sequence oscillates and the error estimate must use their combination.` |
| 904 | `716ebfd6` | `Rule` | `Partial fraction in control and signal processing` | `sums of first and second order sections from conjugate pole pairs avoid complex arithmetic; parallel form of an IIR filter has noise gain lower than the direct form for narrowband poles but is badly scaled when residues are huge; prefer cascaded second-order sections for numerical stability.` |


#### P07.C13 Validated and certified computation  (leaves 905..910, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 905 | `95a5b743` | `Rule` | `Interval residue enclosure` | `compute r_k = N(z_k)/D'(z_k) with z_k replaced by a certified disc (from MPSolve or Krawczyk) and N, D' by Horner in interval arithmetic; the enclosure width is about 2*n*r_disc*max abs derivative of r over the disc, giving a rigorous but pessimistic bound (wrapping effect avoided by centred forms).` |
| 906 | `99fcf91a` | `Rule` | `Krawczyk and interval Newton for denominator roots` | `K(X) = z0 - D(z0)/D'(z0) + (1 - D'(X)/D'(z0))*(X - z0); if K(X) is a subset of the interior of X a unique root exists; certified isolation of all simple roots with O(n) interval evaluations per disc, quadratic convergence of the enclosures.` |
| 907 | `da08f22e` | `Rule` | `Arb-style ball arithmetic for PF` | `represent each coefficient and pole by a midpoint-radius ball, propagate radii by first-order rules, increase precision until the final radius is below tolerance; the overhead is about 2 to 5 times floating point, and exactness issues (zero tests) are handled by the doubling of precision with an escape to exact arithmetic.` |
| 908 | `d07ff08c` | `Rule` | `Descartes and Sturm isolation for real PF` | `Descartes rule (Vincent-Collins-Akritas, continued fractions) isolates real roots in O~(n**4 tau) bit operations (n degree, tau bit size) with tiny constants in practice, certified, and distinguishes poles that coincide numerically from those that merely cluster; choose over Sturm for sparse polynomials.` |
| 909 | `01bb1829` | `Rule` | `Residue bound a posteriori` | `f_hat(z) = sum r_hat_k/(z - p_hat_k) vs f(z) = N/D at 3 random points off the poles; relative residual above 1e3*eps*max abs terms flags failed decomposition; the residual on a circle of radius 2*max abs p is the stronger test because it controls the polynomial part.` |
| 910 | `51063157` | `Rule` | `Backward error of a numeric PF` | `a computed decomposition is backward stable if it is the exact PF of a rational function with numerator and denominator perturbed by less than c*n*eps relative; the residue map itself is not backward stable for clusters but its output reproduces f at sample points to eps*max abs terms, so test the function values, not the residues.` |


#### P07.C14 Rational Krylov and model reduction when the denominator is huge  (leaves 911..914, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 911 | `8f603e67` | `Rule` | `Rational Krylov pole selection (adaptive Druskin-Knizhnerman)` | `build f(A)b by rational Krylov with poles chosen by the Zolotarev or greedy rule, convergence rate exp(-pi**2*m/(log(4*kappa))) for the Stieltjes class with m poles; the sum-over-poles form is the partial fraction of the approximation.` |
| 912 | `2dbb8998` | `Rule` | `Zolotarev poles for the sign and inverse square root functions` | `poles and weights of the optimal rational approximant of sign(x) on [-b,-a] union [a,b] have closed form by Jacobi elliptic functions, error exp(-pi*K'(k')*m/(2*K(k')))-type decay with m the degree; the PF form 1/(x - p_k) is used to apply the matrix function by m shifted solves.` |
| 913 | `e26ffd91` | `Rule` | `Pade approximation for large state-space (PVL, Arnoldi moment matching)` | `the transfer function H(s) = c**T (sI - A)**-1 b is approximated by matching 2m moments with Lanczos in O(m*nnz(A)), poles are eigenvalues of a small tridiagonal matrix, residues from the first components of its eigenvectors; stability not guaranteed (spurious unstable poles), PRIMA restores passivity.` |
| 914 | `824a34d1` | `Rule` | `Balanced truncation as PF compressor` | `for a stable system with n poles balanced truncation keeps r poles with error <= 2*sum of discarded Hankel singular values, cost O(n**3) dense or O(n r**2) with low-rank ADI Gramians; the reduced model is then expanded into PF of order r.` |


#### P07.C15 Mittag-Leffler and meromorphic fallbacks  (leaves 915..919, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 915 | `03e5feaf` | `Rule` | `Mittag-Leffler truncation error` | `for meromorphic f with poles p_k, the truncated sum over abs(p_k) < R leaves a remainder bounded by max over circle R of abs(f) times (a/R) type factors; convergence is algebraic in the number of poles for tan or cot (error O(1/K) of the tail), so apply Euler or Richardson summation to the tail or use the Wynn epsilon.` |
| 916 | `295f2a6c` | `Rule` | `Cot and tan sums by Eisenstein-type acceleration` | `sum_{k} 1/(z - k) = pi*cot(pi z) removes the infinite pole sum exactly, then the remaining finite correction to a pole-rich meromorphic function is a rapidly convergent series; use whenever poles form arithmetic progressions.` |
| 917 | `a3cad0fb` | `Rule` | `Epsilon algorithm on partial sums of a pole expansion` | `the Wynn epsilon table applied to a slowly convergent Mittag-Leffler series with algebraic tail gives accuracy gain of 8 to 12 digits from 20 terms for sums like sum 1/k**2, cost O(K**2), diagnostic is agreement of two adjacent diagonals.` |
| 918 | `d5d78040` | `Rule` | `Sinc and rational interpolation for functions with branch cuts` | `when f has a cut instead of poles, a partial fraction with poles on a conformal pile-up along the cut (Newman-type, root-exponential rate exp(-c*sqrt(n))) approximates f; the AAA poles reveal the branch cut and give the model of the discontinuity.` |
| 919 | `cca64cec` | `Rule` | `Cauchy integral for the jump across the cut` | `replace the missing pole sum by f(z) = (1/(2*pi*i)) integral over the cut of jump(t)/(t - z) dt, discretised by Gauss-Legendre on the cut with a log-weighted rule near the endpoints; error exponential in the number of nodes while z stays distance above 0.1 times the cut length from the cut.` |


#### P07.C16 Polynomial-part, scaling and precision control  (leaves 920..924, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 920 | `4b84e9e2` | `Rule` | `Polynomial part by one division: for deg N >= deg D the quotient comes from synthetic division with relative error n*eps*cond; when D has huge leading-coefficient disparity, scale z` | `s*z with s = geometric mean of root moduli (from the Newton polygon) before dividing so the quotient coefficients are of similar size.` |
| 921 | `d59c0e9c` | `Rule` | `Variable scaling and balancing: replace D(z) by D(s*z)/s**n with s chosen so max abs coefficient ratios are within 1e4; roots then stay within a ring of modulus 0.1 to 10 and Horner evaluation has no overflow; undo the scaling on the residues by r_k` | `s**0 invariance (residues scale linearly in s).` |
| 922 | `8e1ce792` | `Rule` | `Evaluation of D and D' by compensated Horner` | `error bound \|D_hat - D\| <= u*\|D\| + gamma_{2n}**2*cond(D,z) with u = eps/2 and gamma_k = k*u/(1 - k*u), i.e. results as accurate as double-double evaluation at about 3 times the cost of plain Horner (Graillat-Langlois-Louvet); essential for residues near clusters.` |
| 923 | `e49582cb` | `Rule` | `Precision doubling rule` | `if the final residue must have t correct digits and the cluster conditioning is kappa then work with t + log10(kappa) + 3 digits; kappa estimated from pole separation as prod over cluster neighbours of (R/delta) and verified by repeating the computation at 1.5 times the precision and comparing.` |
| 924 | `d199e564` | `Rule` | `Estrin evaluation for parallel PF numerators` | `pairs of coefficients combined with z, z**2, z**4 reduce critical path from n to log2 n multiplications for vectorised evaluation of N at many poles with the same FMA count; error bound slightly larger by factor log2 n.` |


#### P07.C17 Partial fractions over finite fields and rings in modular fallback  (leaves 925..928, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 925 | `15ad1229` | `Rule` | `Distinct-degree factorisation in PF over GF(p)` | `compute x**(p**i) mod D by repeated Frobenius (modular composition, cost M(n) per power with Kedlaya-Umans or Brent-Kung in O(n**1.69) matrix steps); gcd(x**(p**i) - x, D) splits off all irreducible factors of degree i, giving a denominator factorisation without finding roots.` |
| 926 | `d98a4a16` | `Rule` | `Equal-degree splitting for PF over GF(q) (Cantor-Zassenhaus)` | `pick random a, compute gcd(a**((q**d - 1)/2) - 1, D) for odd q, success probability at least 1/2 per trial (spot check on x**3 - x over GF(7): nontrivial splits of degree 1 and 2 found within 20 trials), expected cost O(M(n) log q) per split.` |
| 927 | `740cdec2` | `Rule` | `Lifting PF from GF(p) to Z by Hensel with quadratic lift` | `given D = f*g mod p with gcd(f,g) = 1 and s*f + t*g = 1, the lifted pair satisfies D = f_k*g_k mod p**(2**k) after k steps each costing O(M(n)) multiplications of size 2**k*log p bits; the numerator coefficients of the PF lift the same way.` |
| 928 | `aa85df53` | `Rule` | `Hasse-Weil or char-p squarefree anomalies` | `if D' = 0 mod p the polynomial is a p-th power; use the p-th root and recurse; ignoring this makes Yun's method loop; diagnose by degree of gcd(D, D') equal to deg D.` |


#### P07.C18 Multi-dimensional and parametric fallbacks  (leaves 929..933, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 929 | `2573e9d6` | `Rule` | `Multivariate PF by successive univariate PF with a linear change of variables` | `for N(x,y)/D(x,y) expand in x with coefficients rational in y, then in y; cost grows with the product of degrees, expression swell controlled by evaluating at random y and interpolating the y-dependence (Newton or Thiele) from deg_y + 1 samples.` |
| 930 | `644cb09a` | `Rule` | `Leinartas decomposition for multivariate rational functions` | `write a rational function as a sum of terms whose denominators have algebraically independent factors (no common zeros, Nullstellensatz certificate by Groebner basis); gives a canonical multivariate partial fraction; Groebner cost can be doubly exponential in worst case but is mild for sparse denominators.` |
| 931 | `b5b65474` | `Rule` | `Parametric PF with symbolic poles` | `when the poles are algebraic functions of a parameter, compute the expansion at sample parameter values numerically and track poles by continuation (predictor-corrector with step control on abs(D'(z))), detect pole collisions as zeros of the discriminant in the parameter.` |
| 932 | `63635d2b` | `Rule` | `Homotopy continuation for denominators of multivariate systems` | `when the denominator zeros in two variables are required (poles of N/D(x,y)), solve D = 0 along a path with the Bezout-bound number of paths; used in analytic combinatorics (ACSV) to find critical points when exact resultants are too large.` |
| 933 | `0e27b287` | `Rule` | `Resultant-based elimination for 2D PF` | `eliminating y from D(x,y) and its derivative gives the discriminant locus of x where poles collide; its degree is about 2*deg_x*deg_y, computed by evaluation and interpolation in O~(d**3) or by subresultant methods.` |


#### P07.C19 Numerical stability of integration and special uses  (leaves 934..938, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 934 | `8fae1164` | `Rule` | `Integration of N/D without factoring D` | `compute integral by contour or by Gauss-Legendre when poles are far from the real interval (error ~ rho**-2n for Bernstein ellipse parameter rho set by the nearest pole); on intervals with a nearby pole use the double-exponential rule or split at the pole real part and map by a Moebius transformation.` |
| 935 | `e0866671` | `Rule` | `Principal value integrals of rational functions` | `PV integral over R of N/D with simple poles on the real axis equals pi*i*sum of residues on the axis plus 2*pi*i*sum of residues in the upper half plane; numerically accurate when residues are found by Cauchy trapezoid on small circles that do not enclose the other poles.` |
| 936 | `d9b586f1` | `Rule` | `Definite integrals of rational functions over R by residues` | `for deg D >= deg N + 2 and no real poles integral = 2*pi*i*sum of upper half plane residues; use argument principle counts to confirm the number of upper-plane poles before trusting numerically found poles near the real axis (imaginary part below 1e-8 requires multiprecision or exact squarefree test).` |
| 937 | `a155c718` | `Rule` | `Stability of residues near the imaginary axis` | `for Laplace inversion a pole with real part within sqrt(eps) of zero is numerically unstable in sign classification; validate by interval enclosure, then treat as marginal (sustained oscillation) rather than as decaying or growing.` |
| 938 | `28d2aa0e` | `Rule` | `Numerical Heaviside for matrices` | `residues of (zI - A)**-1 are spectral projectors P_k = prod_{j!=k}(A - lambda_j I)/(lambda_k - lambda_j), which lose accuracy for non-normal A; use the Riesz projector by contour integral P_k = (1/(2*pi*i)) integral (zI - A)**-1 dz with N-point trapezoid (error exponential in N) or the Schur-Parlett algorithm with block reordering.` |


#### P07.C20 Fourier-Pade and rational Chebyshev tools  (leaves 939..943, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 939 | `3ec3c909` | `Rule` | `Fourier-Pade (Clenshaw-Lord) approximation` | `rational trigonometric analogues of Pade for periodic functions, same Toeplitz structure, converge geometrically where the Fourier series has algebraic convergence, used to resolve Gibbs oscillation and to find poles of periodic meromorphic data.` |
| 940 | `3d239526` | `Rule` | `Chebyshev-Pade via Clenshaw-Lord` | `[L/M] with Chebyshev basis solving a Toeplitz-plus-Hankel system, O(M**2) with Levinson-type recursion; more uniform error than Taylor Pade and no bad behaviour near interval endpoints for functions analytic in an ellipse.` |
| 941 | `ae741acd` | `Rule` | `CF (Caratheodory-Fejer) near-best rational approximation` | `singular values of a Hankel matrix of Chebyshev (or Laurent) coefficients give the error of the best rational approximant to within a factor that is often 1+1e-3, so the near-minimax PF poles are the poles of the CF approximant with cost O(n**3) for the SVD.` |
| 942 | `3dcf4dfd` | `Rule` | `Remez algorithm for rational minimax` | `iterate over reference sets with linear solves for numerator and denominator coefficients, converges quadratically near the solution; fragile when the denominator vanishes near the interval (defect), AAA-Lawson is the more robust starter.` |
| 943 | `305bac3f` | `Rule` | `Best rational approximation of exp and sign (Newman, Zolotarev, Cauchy-contour)` | `degree n rational approximations of abs(x) on [-1, 1] converge as exp(-pi*sqrt(n)) versus 1/n for polynomials; their pole structure (clustered geometrically toward the origin) is the model for PF representations of functions with a kink.` |


#### P07.C21 Exponential-sum and sum-of-poles fits  (leaves 944..947, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 944 | `08238f47` | `Rule` | `Prony and matrix pencil for exponentials of f(t) = sum c_k*e**(s_k t)` | `form Hankel matrix of samples, its rank gives the number of terms, eigenvalues of the pencil give e**(s_k dt), then linear least squares for c_k; noise limits recoverable terms to those with abs(c_k) above about noise*kappa (kappa = 1e3 to 1e8 depending on separation); cost O(M**3) for SVD of M by M Hankel matrix.` |
| 945 | `189798c9` | `Rule` | `Sum-of-exponentials for kernels (Beylkin-Monzon)` | `approximate a function by sum c_k*e**(-s_k t) with tolerance eps using a number of terms O(log(1/eps)*log(range)); the Laplace transform of the result is a partial fraction with simple real poles, an alternative to Mittag-Leffler series for completely monotone kernels.` |
| 946 | `5afd8d1a` | `Rule` | `ESPRIT and subspace pole estimation` | `shift invariance of the signal subspace of the Hankel matrix gives poles without searching; requires about 2K+1 samples for K poles, covariance noise sets resolution of order 1/(SNR**(1/2)*N**1.5) in normalised frequency (Cramer-Rao scale).` |
| 947 | `ee026870` | `Rule` | `Cadzow denoising of pole data` | `alternating projections between rank-K Hankel matrices (SVD truncation) and Hankel structure (anti-diagonal averaging) converge linearly to a structured low rank approximation; run 5 to 20 iterations before extracting poles from noisy data.` |


#### P07.C22 Eigenvalue-based decomposition of linear recurrences  (leaves 948..950, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 948 | `a838c0ee` | `Rule` | `Linear recurrence solution by matrix power` | `x_{n} from companion matrix power C**n computed by repeated squaring in O(d**3 log n) or Bostan-Mori in O(M(d) log n) with no eigenvalues; numerically stable when poles are inside the unit disc, unstable for poles outside beyond growth eps*rho**n.` |
| 949 | `36f19ee2` | `Rule` | `Berlekamp-Massey for finding the recurrence from data` | `from 2d terms of a sequence over a field recover the minimal linear recurrence in O(d**2) (over Q with rational reconstruction or mod p), the characteristic polynomial then gives the PF denominator; floating point version is unstable and should be replaced by Hankel SVD.` |
| 950 | `f1b93f52` | `Rule` | `Jordan-block sensitivity in repeated-pole systems` | `a pole of order m corresponds to a Jordan block with eigenvalue sensitivity eps**(1/m); the PF terms 1/(z - p)**j with j up to m are tested for presence by the rank of the Hankel matrix of Laurent coefficients, rank deficiency measured by the gap between singular values.` |


#### P07.C23 Diagnostics and comparison  (leaves 951..956, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 951 | `39494a95` | `Rule` | `Two-method comparison for PF` | `compute residues by (a) cover-up with compensated Horner and (b) Cauchy trapezoid and require agreement to 1e-8 relative on all residues larger than 1e-6*max; disagreement identifies clusters; agreement of both with moments sum r_k z_k**p is the accepted certificate.` |
| 952 | `9d4ad858` | `Rule` | `Failure case table for PF fallbacks: Aberth with multiple roots` | `linear convergence; Jenkins-Traub with degree above 100 -> deflation error; companion QR with unbalanced coefficients -> loss of 1e-6 relative; AAA with noise -> spurious poles of small residue; Talbot with poles right of contour -> blow-up; Stehfest in double precision -> 1e-5 floor; Cauchy trapezoid with small N and near pole -> aliasing floor (rho/d)**N.` |
| 953 | `955e137c` | `Rule` | `Cost-order summary for PF fallbacks at degree n` | `Aberth O(n**2) per sweep and O(n**2 log) total, fast structured QR O(n**2), dense companion QR O(n**3), FMM evaluation O(n), contour trapezoid O(N*n) for N nodes, GKO Cauchy solve O(n**2), superfast Cauchy O(n log**2 n), Hermite reduction O(M(n) log n), Rothstein-Trager resultant O~(n**2).` |
| 954 | `55b388e2` | `Rule` | `Selection table for clustered poles by multiplicity m and relative gap delta: m=1 and delta above 1e-2` | `Aberth plus cover-up; m=1 and delta between 1e-6 and 1e-2 -> multiprecision Aberth or contour residues; clusters of size 2 to 6 with delta below 1e-4 -> merge to a higher-order pole by Zeng; delta below 1e-10 -> exact squarefree reduction.` |
| 955 | `83b54d51` | `Rule` | `Truncation error of PF by dominant poles` | `if only the K poles with abs(p_k) < R are retained, the error at z with abs(z) > R is bounded by sum of abs(r_k)/(abs(z) - abs(p_k)) over the dropped poles, controlled by a Cauchy bound; check by comparing with the contour value of f at abs(z) = 1.5*R.` |
| 956 | `6c559f7a` | `Rule` | `Test-problem checks for PF software` | `Wilkinson product with roots 1..20, the 20-th roots of unity (residues r_k = w**k/20 exactly), clustered roots 1 + k*1e-3 for k=0..4, a degree 1000 Chebyshev denominator, and 1/(z**n - 1) with n = 2**10; report relative residual at 10 random points and the sum-check.` |


#### P07.C24 Higher-level reformulations of PF  (leaves 957..962, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 957 | `8b41ab43` | `Rule` | `Resolvent form` | `replace N/D by c**T (zI - C)**-1 b with companion or controllable canonical C so that PF becomes an eigen-decomposition; conditioning of the eigenvector matrix (cond V) is the amplification, so use Schur form for non-normal systems.` |
| 958 | `e9efa328` | `Rule` | `Hankel singular value test of pole count` | `number of poles of a stable rational function equals the rank of the Hankel operator of its impulse response, finite precision rank decided by singular value drop below 1e-10 times sigma_1; use to choose the degree before running AAA or Prony.` |
| 959 | `05cce5a3` | `Rule` | `Structured low-rank (Loewner) test of degree` | `the rank of the Loewner matrix of M samples is the McMillan degree for M above 2*degree, with singular value drop of 8 to 14 orders of magnitude for exact data; replaces the guess of denominator degree needed by Pade and Thiele.` |
| 960 | `2bb312c5` | `Rule` | `Series reversion for roots of near-unit-circle denominators` | `if D(z) = z**n - epsilon*h(z) with small epsilon, roots are z_k = w**k*(epsilon*h)**(1/n)-expansion by Lagrange inversion; first order correction accurate to epsilon**2 and exposes the pole splitting pattern without any iteration.` |
| 961 | `cf32395c` | `Rule` | `Perturbation expansion of PF residues` | `for D_eps = D + eps*E, r_k(eps) = r_k + eps*(r_k*E'(z_k) - N'(z_k)*E(z_k)/D'(z_k))/D'(z_k)+..., providing first-order sensitivity to coefficient errors, usable as a condition estimate for each residue at cost O(n) per pole.` |
| 962 | `0749974a` | `Rule` | `Fast and structured summation of residues with the transposition principle: the map r` | `numerator coefficients is the transpose of multipoint evaluation, so it inherits O(M(n) log n) cost and its algorithm is obtained by transposing the evaluation circuit (Bostan-Lecerf-Schost); numerically it is stable for the same node sets as evaluation.` |


#### P07.C25 Additional high-performance variants and thresholds  (leaves 963..981, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 963 | `aa2932d8` | `Rule` | `Ehrlich-Aberth with Gauss-Seidel update` | `using the freshly updated z_j in the pole sum for j<k speeds convergence by a factor about 1.2 to 1.5 in sweeps with the same per-sweep cost, with cubic order retained (MPSolve default); parallel Jacobi form is preferred on GPUs.` |
| 964 | `19b3a786` | `Rule` | `Aberth on GPU or SIMD` | `the O(n**2) pole sum is a dense reduction, vectorisable with throughput near peak flops; for n = 10**4 one sweep is 1e8 complex operations, about 10 ms on a GPU; switch to FMM summation when n exceeds ~5e4.` |
| 965 | `c8206f0b` | `Rule` | `Root-neighbourhood Newton polish in extended precision` | `after double-precision roots, one Newton step in double-double on the original D recovers root accuracy to 1e-30 for simple roots with condition below 1e14 (quadratic convergence from 1e-16 error gives 1e-32).` |
| 966 | `7f4b2253` | `Rule` | `Eigenvalue refinement by inverse iteration for the companion form` | `when the QR roots have error above target, an inverse-iteration or Rayleigh quotient step on the companion matrix with extended precision residual corrects eigenvalues with cubic convergence for normal-ish cases.` |
| 967 | `7b254418` | `Rule` | `Bini-Fiorentino Newton-Aberth with Gershgorin discs and cluster compression` | `roots with overlapping discs are flagged as clusters and solved at higher precision only for those, so total cost follows the sum over clusters of (cluster size)*precision cost, not n*max precision.` |
| 968 | `26514106` | `Rule` | `Sasaki-Terui and Sylvester-based tests for multiple roots` | `nonzero entries of the subresultant sequence of (D, D') of index below m-1 indicate gcd of degree m-1; numerical use requires scaled subresultants and singular value gaps, exact use over Q is trivial and cheap (subresultant PRS).` |
| 969 | `2d372019` | `Rule` | `Gao and Zeng-type approximate factorisation of D` | `for a nearby polynomial with a repeated or clustered root structure find the nearest polynomial with that structure by Gauss-Newton on (u_j, m_j) pairs, residual sqrt(sum of squares) reported as the backward error and used to accept the clustering when below the data uncertainty.` |
| 970 | `13dddddf` | `Rule` | `Structured pseudozeros` | `pseudozero set of D with coefficient perturbation tolerance delta is the set {z : abs(D(z)) <= delta*sum abs(a_j z**j)}; clusters are merged when pseudozero sets overlap, diagnosing which poles are numerically indistinguishable and so should be merged in the PF.` |
| 971 | `103c1e2f` | `Rule` | `Choosing between PF and direct evaluation` | `evaluation of N/D at a point costs 2n flops, PF evaluation costs 4n; PF pays off only for the repeated operations of inversion, integration and many time points (above about 10 evaluations per pole), so use direct rational evaluation for single-shot values.` |
| 972 | `dca2f109` | `Rule` | `Rational reconstruction from a power series in floating point (Pade with error-controlled degree)` | `choose [L/M] by increasing M until the next-order error indicator abs(c_{L+M+1} - predicted) is below tol, using the Toeplitz condition and Froissart cleanup; cost O(M**3) with SVD.` |
| 973 | `27e04aae` | `Rule` | `Hermite-Pade and simultaneous PF` | `approximate several functions with the same denominator (type I/II Hermite-Pade) so that algebraic or log-containing integrals reduce to PF in the common denominator; construction by block Toeplitz linear system, cost O(M**3) with structure O(M**2).` |
| 974 | `bc373a89` | `Rule` | `Parallel reductions and tree-form evaluation of the PF sum` | `sum r_k/(z - p_k) added pairwise has error O(log n * eps * sum abs terms) versus O(n*eps) sequentially, and adding in order of increasing magnitude further reduces it; compensated summation (Neumaier) brings it to eps*abs(sum) plus a tiny term.` |
| 975 | `a58bce02` | `Rule` | `Large-degree numerators by product trees` | `expand N = sum r_k*prod_{j!=k}(z - p_j) by the subproduct tree and the fast sum of fractions in O(M(n) log n), 1e5 poles in seconds with FFT multiplication, error in coefficients grows like the polynomial coefficient growth (use complex FFT in double with scaling to avoid 1e16 dynamic range) .` |
| 976 | `e0c19f74` | `Rule` | `Inverse Laplace of delay or non-rational factors` | `if F(s) = e**(-s T)*N/D the PF applies to the rational factor and the inverse is the delayed sum, step pieces handled for t above T only; for exponential-polynomial numerators mixing e**(-sT) in the denominator use the Talbot contour with the whole F.` |
| 977 | `e25c3af7` | `Rule` | `Residue check by argument principle at pole discs` | `for each pole disc the integral of f over its boundary divided by 2*pi*i equals the residue and the integral of f*(z - p) the first-order moment; agreement with N/D' to 1e-10 certifies the pole location to the same relative accuracy in the disc radius.` |
| 978 | `a97c94f9` | `Rule` | `Rational Gauss and Szego-type quadrature when the partial fraction is the integrand` | `for integrals of sum r_k/(z - p_k) against a weight use quadrature exact for rational functions with prescribed poles (rational Gauss), with nodes from eigenvalues of a rational Lanczos matrix; error zero for all functions in the span of 2n basis functions.` |
| 979 | `0f28d849` | `Rule` | `Diagnostic of ill-posed PF on numerically given data` | `if the nearest polynomial of degree n-1 to D has coefficient perturbation below the data accuracy then the true degree is lower; compute the singular values of the Sylvester matrix of (N, D) to decide whether N and D share a numerical common factor before decomposing.` |
| 980 | `50425c93` | `Rule` | `Sparse Cauchy solves by iterative refinement` | `the Cauchy system with preconditioner from a Fourier-based circulant approximation (displacement structure preconditioning) converges in O(log(1/tol)) PCG steps when the poles form quasi-uniform sets, each step O(n log n) by FFT.` |
| 981 | `9815df74` | `Rule` | `Continuation in the pole set for homotopy PF` | `deform denominators D_t = (1-t)*D_0 + t*D with D_0 = z**n - 1 (known PF), track residues by solving the ODE dr/dt from implicit differentiation, step size controlled by the pole separation; failure when poles cross (detected by a vanishing Jacobian determinant).` |


# 17. REGENERATION
Rebuild `.vpfe` from `partial-fractions.md` whenever the embedded SHA-256 (§16.3) changes.
