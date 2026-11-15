# FINITE-DIFFERENCE CALCULUS TREE CONTAINER — `FdTree` (`$std::tree::fd`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `finite-difference-calculus.md`

- **NOTE**: New **sub-namespace member** `$std::tree::fd` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1353 entries** of [`finite-difference-calculus.md`](./finite-difference-calculus.md) (1078 table rows + 275 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16341..E16348` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a grid function, an operator or a derivative approximation task, which difference operator identity, interpolation formula or stencil applies, with which exact coefficients, error constant and stability behaviour, and which robust or spectral alternative is used when plain differences are inaccurate or noisy?"*

```mermaid
flowchart LR
    CAT["finite-difference-calculus.md<br/>(1353 entries)"] --> BLD["FdTreeBuilder"] --> V[".vfd (mmap, CRC32C)"] --> TREE["FdTree"] --> EMIT["FdEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **8 Parts**, **66 Chapters**, **202 Groups**, **1353 Leaves** (275 rules + 1078 rows), **277 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **24958 B (~24.4 KiB)**; Cold (Tier 4) = 16N: 21648 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: FdLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: FdBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: FdLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vfd` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`FdEpochGuard`); `.vfd` magic `"VFD"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16341..E16348`)
```vetra
$struct: $state_fdtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_fdtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_fdtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_fdtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_fdtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_fdtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_fdtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "fd_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_fdtree_empty;
    $transition: ($from <- &$state_fdtree_empty,          $to <- &$state_fdtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_fdtree_ingesting; }
    $transition: ($from <- &$state_fdtree_ingesting,      $to <- &$state_fdtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_fdtree_canonicalizing; }
    $transition: ($from <- &$state_fdtree_canonicalizing, $to <- &$state_fdtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_fdtree_phf_building; }
    $transition: ($from <- &$state_fdtree_phf_building,   $to <- &$state_fdtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_fdtree_frozen_ready; }
    $transition: ($from <- &$state_fdtree_empty,          $to <- &$state_fdtree_mmap_readonly,  $guard <- (vfd_opened == true))            { $current_state <- &$state_fdtree_mmap_readonly; }
    $transition: ($from <- &$state_fdtree_mmap_readonly,  $to <- &$state_fdtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_fdtree_corrupted; }
}
$struct: FdRuleNotFound        { u32 code <- 16341u; str error_id <- "E16341"; str head; str message; }
$struct: FdOutsideValidity     { u32 code <- 16342u; str error_id <- "E16342"; u32 leaf; str validity_note; str message; }
$struct: FdCatalogCorruptError { u32 code <- 16348u; str error_id <- "E16348"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { FdLeafHot, FdBranchRecord, FdLeafCold,
               $state_fdtree_empty, $state_fdtree_ingesting, $state_fdtree_canonicalizing, $state_fdtree_phf_building, $state_fdtree_frozen_ready, $state_fdtree_mmap_readonly, $state_fdtree_corrupted,
               FdRuleNotFound, FdOutsideValidity, FdCatalogCorruptError },
    $stmac:  { fd_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`finite-difference-calculus.md`](./finite-difference-calculus.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **FINITE-DIFFERENCE CALCULUS: OPERATORS AND OPERATOR ALGEBRA** | 0 | 117 | 117 |
| P01.C01 | Operator Definitions and Conventions | 0 | 13 | 13 |
| P01.C02 | Relations Between E, Delta, nabla, delta, mu | 13 | 39 | 26 |
| P01.C03 | Derivative Operators as Difference Series | 39 | 82 | 43 |
| P01.C04 | Powers, Compositions and Explicit Sums of Difference Operators | 82 | 93 | 11 |
| P01.C05 | Product, Quotient and Chain Rules for Differences | 93 | 108 | 15 |
| P01.C06 | Summation by Parts and Fundamental Theorems | 108 | 117 | 9 |
| **P02** | **DIFFERENCES OF STANDARD FUNCTIONS, SEQUENCES AND FACTORIAL BASES** | 117 | 398 | 281 |
| P02.C01 | Differences of Elementary Functions | 117 | 154 | 37 |
| P02.C02 | Falling and Rising Factorial Basis | 154 | 177 | 23 |
| P02.C03 | Basis Conversion Tables | 177 | 226 | 49 |
| P02.C04 | Difference Table First Entries | 226 | 246 | 20 |
| P02.C05 | Operator Polynomial Identities | 246 | 285 | 39 |
| P02.C06 | Difference Polynomials of Powers (h = 1) | 285 | 337 | 52 |
| P02.C07 | Newton-Cotes and Open Rules from Newton Interpolation | 337 | 354 | 17 |
| P02.C08 | Linear Multistep Coefficients from Difference Operators | 354 | 377 | 23 |
| P02.C09 | Binomial, Stirling and Eulerian Identities from Differences | 377 | 388 | 11 |
| P02.C10 | Eulerian Number Triangle | 388 | 398 | 10 |
| **P03** | **INTERPOLATION FORMULAS AND DIVIDED DIFFERENCES** | 398 | 513 | 115 |
| P03.C01 | Interpolation Formulas on Equally Spaced Nodes | 398 | 413 | 15 |
| P03.C02 | Interpolation Coefficient Polynomials in p | 413 | 459 | 46 |
| P03.C03 | Divided Differences | 459 | 496 | 37 |
| P03.C04 | Condition Numbers of Interpolation Matrices (exact) | 496 | 513 | 17 |
| **P04** | **FINITE-DIFFERENCE APPROXIMATIONS OF DERIVATIVES** | 513 | 941 | 428 |
| P04.C01 | Finite-Difference Weights, Definitions and Fornberg Algorithm | 513 | 524 | 11 |
| P04.C02 | Central Difference Stencils on a Uniform Grid | 524 | 555 | 31 |
| P04.C03 | One-Sided (Forward) Difference Stencils on a Uniform Grid | 555 | 593 | 38 |
| P04.C04 | Boundary and Biased Stencils (offsets -s..N-1-s) | 593 | 628 | 35 |
| P04.C05 | Staggered-Grid Stencils (data at half-integer offsets) | 628 | 649 | 21 |
| P04.C06 | Modified Wavenumber of Central Stencils | 649 | 672 | 23 |
| P04.C07 | Compact (Pade, Lele) Schemes, Definitions | 672 | 680 | 8 |
| P04.C08 | Compact First-Derivative Schemes (verified) | 680 | 689 | 9 |
| P04.C09 | Compact Second-Derivative and Interpolation Schemes (verified) | 689 | 700 | 11 |
| P04.C10 | Dispersion-Relation-Preserving (DRP) Optimised Stencils | 700 | 702 | 2 |
| P04.C11 | Summation-by-Parts (SBP) Operators | 702 | 709 | 7 |
| P04.C12 | SBP Operator Matrices (exact, h = 1) | 709 | 721 | 12 |
| P04.C13 | Non-Uniform and Stretched Grids | 721 | 729 | 8 |
| P04.C14 | Backward Difference Stencils on a Uniform Grid | 729 | 753 | 24 |
| P04.C15 | Central Stencils for Fifth to Eighth Derivatives | 753 | 759 | 6 |
| P04.C16 | Additional Biased Stencils | 759 | 814 | 55 |
| P04.C17 | Interpolation and Derivative Weights at Fractional Points | 814 | 835 | 21 |
| P04.C18 | Error Series of Central Stencils | 835 | 843 | 8 |
| P04.C19 | Round-Off Amplification and Optimal Step of Central Stencils | 843 | 857 | 14 |
| P04.C20 | Fornberg Weight Tables c[node][derivative] at z = 0 | 857 | 879 | 22 |
| P04.C21 | Higher-Order Extensions of the Stencil Tables | 879 | 899 | 20 |
| P04.C22 | ENO and WENO Reconstruction Weights (cell averages to edge values) | 899 | 923 | 24 |
| P04.C23 | Hermite Basis Polynomials on [0,1] (value and derivative data at both ends) | 923 | 941 | 18 |
| **P05** | **SEVERAL VARIABLES, LATTICES, UMBRAL CALCULUS** | 941 | 1013 | 72 |
| P05.C01 | Finite Differences of Several Variables | 941 | 960 | 19 |
| P05.C02 | Difference Operators on Lattices and Groups | 960 | 969 | 9 |
| P05.C03 | Umbral Calculus and Delta Operators | 969 | 983 | 14 |
| P05.C04 | Umbral Polynomial Tables | 983 | 1013 | 30 |
| **P06** | **INTERPOLATION ERROR FACTORS, LEBESGUE CONSTANTS AND B-SPLINE KERNELS** | 1013 | 1167 | 154 |
| P06.C01 | Interpolation Error Node Factors | 1013 | 1045 | 32 |
| P06.C02 | Lagrange Basis Polynomials on Equispaced Nodes 0..n | 1045 | 1063 | 18 |
| P06.C03 | Barycentric Weights and Lebesgue Constants | 1063 | 1131 | 68 |
| P06.C04 | Gregory End-Correction Weights | 1131 | 1137 | 6 |
| P06.C05 | Cardinal B-Splines M_n (kernels of Delta**n) | 1137 | 1157 | 20 |
| P06.C06 | Euler-Maclaurin Bernoulli Coefficients | 1157 | 1167 | 10 |
| **P07** | **ERROR PROPAGATION, TRUNCATION AND ROUND-OFF, STABILITY** | 1167 | 1204 | 37 |
| P07.C01 | Difference Tables and Error Propagation | 1167 | 1175 | 8 |
| P07.C02 | Noise Amplification of Differences | 1175 | 1187 | 12 |
| P07.C03 | Truncation versus Round-Off and Stability | 1187 | 1204 | 17 |
| **P08** | **FALLBACK AND APPROXIMATION METHODS: FINITE DIFFERENCES** | 1204 | 1353 | 149 |
| P08.C01 | Diagnosis and Selection of a Differentiation Method | 1204 | 1208 | 4 |
| P08.C02 | Complex-Step and Hyper-Dual Differentiation | 1208 | 1215 | 7 |
| P08.C03 | Error-Controlled Differentiation (Ridders, Richardson, Order Selection) | 1215 | 1220 | 5 |
| P08.C04 | Noise-Robust and Regularised Differentiation | 1220 | 1230 | 10 |
| P08.C05 | Differentiation on Scattered Data | 1230 | 1234 | 4 |
| P08.C06 | Differentiation Matrices on Nonuniform Grids and Adjoints | 1234 | 1238 | 4 |
| P08.C07 | Jacobian Estimation and Sparse Colouring | 1238 | 1245 | 7 |
| P08.C08 | Savitzky-Golay Filters (exact coefficients, window -m..m, unit spacing) | 1245 | 1331 | 86 |
| P08.C09 | Richardson-Romberg Weights for Derivatives | 1331 | 1346 | 15 |
| P08.C10 | Spectral Differentiation Matrices | 1346 | 1353 | 7 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `finite-difference-calculus.md`, 1838 lines, SHA-256 `3826d1528331f2ab4bf0737469ae97801314c2dbd02890883cd64d7a85b42327` |
| Table rows parsed | 1078 |
| Rule lines parsed | 275 |
| **Leaves emitted below** | **1353** |
| Source pipe-lines accounted for | 1338 = 1078 rows + 275 rule rows + 43 header rows + 43 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1353 of 1353 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — FINITE-DIFFERENCE CALCULUS: OPERATORS AND OPERATOR ALGEBRA  (leaves 0..116)


#### P01.C01 Operator Definitions and Conventions  (leaves 0..12, 13 leaves)

> Scope: Finite-difference calculus, the discrete counterpart of differential calculus: the operators E, Delta, nabla, delta, mu, D and the summation and integral operators with their full algebra (exact relations, series in h*D, powers, Leibniz, product, quotient and chain rules, summation by parts), differences of standard sequences and functions, falling and rising factorials and Stirling and Lah numbers as change of basis, difference tables and error propagation, Newton, Gauss, Stirling, Bessel and Everett interpolation with coefficient polynomials and error terms, divided differences (symmetry, Leibniz, Hermite-Genocchi, confluent, Hermite interpolation), Lagrange and barycentric forms with Lebesgue constants and conditioning, finite-difference approximations of derivatives (central, forward, backward, staggered and boundary stencils to high order with error constants, modified wavenumbers, Fornberg weights on arbitrary grids, compact Pade/Lele schemes, DRP optimised stencils, non-uniform and stretched grids), summation-by-parts operators, several variables, lattices and groups, umbral calculus, truncation versus round-off analysis; the final part collects fallback and approximation methods (error-controlled step and stencil selection, complex-step and hyper-dual differences, spectral differentiation matrices, Richardson-Romberg, Savitzky-Golay and regularised differentiation, RBF-FD and moving least squares, algorithmic differentiation, Jacobian colouring). All formulas are written for a step h; for h = 1 they are identities for sequences.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `ee975c2f` | `Rule` | `Step and Grid Convention` | `Functions f(x) are sampled on x_j = x_0 + j*h (h > 0 the step); operators act on f at x, and index form uses f_j = f(x_0 + j*h); all formulas below hold for any h, and for h = 1 they read as identities for sequences (f_j) indexed by integers` |
| 1 | `5bb9acc6` | `Rule` | `Shift Operator E` | `E f(x) = f(x + h), E**p f(x) = f(x + p*h) for any real p (E**(-1) f(x) = f(x - h), E**0 = I identity operator); E is invertible on all functions on the lattice, its spectrum on exponentials is E e**(a*x) = e**(a*h)*e**(a*x)` |
| 2 | `db4f372d` | `Rule` | `Forward Difference Operator Delta` | `Delta f(x) = f(x + h) - f(x) = (E - 1) f(x); on sequences (Delta f)_j = f_(j+1) - f_j` |
| 3 | `100438b3` | `Rule` | `Backward Difference Operator nabla` | `nabla f(x) = f(x) - f(x - h) = (1 - E**(-1)) f(x); on sequences (nabla f)_j = f_j - f_(j-1)` |
| 4 | `d131d70d` | `Rule` | `Central Difference Operator delta` | `delta f(x) = f(x + h/2) - f(x - h/2) = (E**(1/2) - E**(-1/2)) f(x); uses half-step points, so delta**(2m) maps the grid x_0 + j*h to itself and delta**(2m+1) maps it to the half-step grid` |
| 5 | `9c5ecc84` | `Rule` | `Mean (Average) Operator mu` | `mu f(x) = (f(x + h/2) + f(x - h/2))/2 = (E**(1/2) + E**(-1/2))/2 f(x); mu**2 f(x) = (f(x+h) + 2*f(x) + f(x-h))/4` |
| 6 | `58e2120a` | `Rule` | `Differentiation Operator D` | `D f(x) = f'(x); acts on analytic f via Taylor series: E**p = e**(p*h*D) (Lagrange shift operator)` |
| 7 | `b0bd7e82` | `Rule` | `Summation (Antidifference) Operator` | `Sigma = Delta**(-1): Delta F = f means F(x) = Sigma f(x) = sum_(k=0..(x-a)/h - 1) f(a + k*h) + C(x) with C(x + h) = C(x) any h-periodic function (the discrete analogue of the arbitrary constant)` |
| 8 | `9234067d` | `Rule` | `Integral Operator J` | `J f(x) = integral(a..x) f(t) dt = D**(-1) f; related to the summation operator by Delta J f(x) = integral(x..x+h) f(t) dt, and Sigma = (e**(h*D) - 1)**(-1) = (h*D)**(-1) - 1/2 + sum_(k>=1) B_(2k) (h*D)**(2k - 1)/(2k)! (Euler-Maclaurin, asymptotic)` |
| 9 | `1b6baa3b` | `Rule` | `Higher Forward Differences Notation: Delta**n f_j = Delta(Delta**(n-1) f_j), Delta**0 = I; for step h the notation Delta_h**n is used when the step is not clear; Delta_h**n f(x)` | `h**n f**(n)(x) as h -> 0 for f in C**n` |
| 10 | `ba9688bd` | `Rule` | `Operator Algebra Validity` | `E, Delta, nabla, delta, mu, I commute with each other and with all polynomials and power series in them (translation-invariant operators on the lattice); they act as multiplication by e**(a*h) - 1, 1 - e**(-a*h), 2*sinh(a*h/2), cosh(a*h/2) on the eigenfunctions e**(a*x)` |
| 11 | `bbc55b0c` | `Rule` | `Symbols of the Difference Operators: On e**(i*k*x) the symbols are E` | `e**(i*k*h), Delta -> e**(i*k*h) - 1, nabla -> 1 - e**(-i*k*h), delta -> 2*i*sin(k*h/2), mu -> cos(k*h/2), D -> i*k, so that delta/h approximates i*k with modified wavenumber (2/h)*sin(k*h/2) (see the dispersion chapter)` |
| 12 | `3ab2bec1` | `Rule` | `Time-Scale Reading` | `On the time scale T = h*Z, Delta/h is the delta (forward) derivative f^Delta, nabla/h the nabla derivative f^nabla; on T = R both reduce to D (see the q-time-scale and difference-equations sibling catalogs)` |


#### P01.C02 Relations Between E, Delta, nabla, delta, mu  (leaves 13..38, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 13 | `375cdc13` | `Rule` | `Delta in Terms of E` | `Delta = E - 1; E = 1 + Delta` |
| 14 | `6b0d3a17` | `Rule` | `nabla in Terms of E` | `nabla = 1 - E**(-1) = (E - 1)/E; E**(-1) = 1 - nabla; E = (1 - nabla)**(-1)` |
| 15 | `b90fad73` | `Rule` | `delta in Terms of E` | `delta = E**(1/2) - E**(-1/2) = (E - 1)/E**(1/2); delta**2 = E - 2 + E**(-1)` |
| 16 | `9c5beaf5` | `Rule` | `mu in Terms of E` | `mu = (E**(1/2) + E**(-1/2))/2; mu*delta = (E - E**(-1))/2` |
| 17 | `301af0be` | `Rule` | `Delta-nabla Link` | `nabla = Delta*E**(-1) = E**(-1)*Delta; Delta = nabla*E = nabla/(1 - nabla); nabla = Delta/(1 + Delta)` |
| 18 | `5d9c9979` | `Rule` | `delta-Delta-nabla Link` | `delta = Delta*E**(-1/2) = nabla*E**(1/2); delta f(x) = Delta f(x - h/2) = nabla f(x + h/2)` |
| 19 | `1280df39` | `Rule` | `Second Central Difference` | `delta**2 = Delta*nabla = nabla*Delta = Delta - nabla; delta**2 f(x) = f(x + h) - 2*f(x) + f(x - h)` |
| 20 | `52a602b2` | `Rule` | `Sum of Forward and Backward` | `Delta + nabla = 2*mu*delta; (Delta + nabla) f(x) = f(x + h) - f(x - h)` |
| 21 | `90a94a06` | `Rule` | `mu Squared Identity` | `mu**2 = 1 + delta**2/4; hence mu = (1 + delta**2/4)**(1/2) = cosh(h*D/2)` |
| 22 | `dd1a8187` | `Rule` | `Half-Shift Identity` | `E**(1/2) = mu + delta/2; E**(-1/2) = mu - delta/2; E**(1/2) * E**(-1/2) = I gives mu**2 - delta**2/4 = 1` |
| 23 | `def262bd` | `Rule` | `Delta in Terms of delta and mu` | `Delta = delta**2/2 + mu*delta = delta*(delta/2 + mu) = delta*E**(1/2)` |
| 24 | `6a4517c1` | `Rule` | `nabla in Terms of delta and mu` | `nabla = -delta**2/2 + mu*delta = delta*(mu - delta/2) = delta*E**(-1/2)` |
| 25 | `e6582692` | `Rule` | `delta in Terms of Delta` | `delta = Delta*(1 + Delta)**(-1/2); delta**2 = Delta**2/(1 + Delta)` |
| 26 | `4dad48c6` | `Rule` | `delta in Terms of nabla` | `delta = nabla*(1 - nabla)**(-1/2); delta**2 = nabla**2/(1 - nabla)` |
| 27 | `15a7afa4` | `Rule` | `mu in Terms of Delta` | `mu = (1 + Delta/2)*(1 + Delta)**(-1/2) = (2 + Delta)/(2*sqrt(1 + Delta))` |
| 28 | `9b009980` | `Rule` | `mu in Terms of nabla` | `mu = (1 - nabla/2)*(1 - nabla)**(-1/2)` |
| 29 | `6eda5d23` | `Rule` | `E in Terms of delta` | `E = 1 + delta**2/2 + delta*sqrt(1 + delta**2/4); E**(1/2) = delta/2 + sqrt(1 + delta**2/4)` |
| 30 | `4407c159` | `Rule` | `Hyperbolic Forms` | `delta = 2*sinh(h*D/2); mu = cosh(h*D/2); mu*delta = sinh(h*D); delta**2 = 2*(cosh(h*D) - 1); Delta = e**(h*D) - 1; nabla = 1 - e**(-h*D)` |
| 31 | `540a9a6a` | `Rule` | `Logarithmic Forms of hD` | `h*D = ln E = ln(1 + Delta) = -ln(1 - nabla) = 2*arcsinh(delta/2) = arcsinh(mu*delta) = 2*ln(delta/2 + sqrt(1 + delta**2/4))` |
| 32 | `40028b72` | `Rule` | `Shift by Real Power (Newton Series)` | `E**p = (1 + Delta)**p = sum_(k=0..inf) C(p, k) Delta**k, so f(x + p*h) = sum_(k>=0) C(p, k) Delta**k f(x) (Newton forward series; terminates for polynomial f or integer p >= 0)` |
| 33 | `516689cd` | `Rule` | `Backward Shift Series` | `E**p = (1 - nabla)**(-p) = sum_(k=0..inf) C(p + k - 1, k) nabla**k, so f(x + p*h) = sum_(k>=0) p*(p+1)*...*(p+k-1)/k! * nabla**k f(x)` |
| 34 | `0e4f087b` | `Rule` | `Central Shift Series` | `E**p = (mu + delta/2)**(2p) expanded in delta gives Gauss, Stirling and Everett-type series (see interpolation part)` |
| 35 | `f93d8c60` | `Rule` | `Binomial Theorem for Operators` | `(E - 1)**n = sum_(k=0..n) (-1)**(n-k) C(n,k) E**k; (1 - E**(-1))**n = sum_(k=0..n) (-1)**k C(n,k) E**(-k); (E**(1/2) - E**(-1/2))**n = sum_(k=0..n) (-1)**k C(n,k) E**(n/2 - k)` |
| 36 | `9d911a56` | `Rule` | `Operator Inverse Delta**(-1): Delta**(-1) = (E - 1)**(-1) = -(1 - E)**(-1) = -sum_(k>=0) E**k (formal, when the sum converges) or = sum_(k>=1) E**(-k) = E**(-1)*(1 - E**(-1))**(-1) = nabla**(-1) E**(-1) (when f` | `0 fast at -inf)` |
| 37 | `aa45adb9` | `Rule` | `Annihilators` | `Delta**n annihilates exactly the polynomials of degree < n (on Z or R); (E - a) annihilates a**x; (E - a)**n annihilates x**k * a**x for k < n; delta**(2n) annihilates even-lattice polynomials of degree < 2n` |
| 38 | `eefe82fa` | `Rule` | `Order Relation Delta to D` | `Delta = h*D + (h*D)**2/2 + (h*D)**3/6 + ... = h*D*(1 + h*D/2 + (h*D)**2/6 + ...); nabla = h*D - (h*D)**2/2 + (h*D)**3/6 - ...; delta = h*D + (h*D)**3/24 + (h*D)**5/1920 + ...; mu = 1 + (h*D)**2/8 + (h*D)**4/384 + ...` |


#### P01.C03 Derivative Operators as Difference Series  (leaves 39..81, 43 leaves)

| ord | key | kind | expression | series (valid on analytic f within the convergence radius) |
|---:|:---|:---|:---|:---|
| | | | **h**n*D**n in powers of forward Delta** | |
| 39 | `c56de939` | `Row` | `h*D` | `Delta - (1/2)*Delta**2 + (1/3)*Delta**3 - (1/4)*Delta**4 + (1/5)*Delta**5 - (1/6)*Delta**6 + (1/7)*Delta**7 + ...` |
| 40 | `6a76ea99` | `Row` | `h**2*D**2` | `Delta**2 - Delta**3 + (11/12)*Delta**4 - (5/6)*Delta**5 + (137/180)*Delta**6 - (7/10)*Delta**7 + (363/560)*Delta**8 + ...` |
| 41 | `953e093f` | `Row` | `h**3*D**3` | `Delta**3 - (3/2)*Delta**4 + (7/4)*Delta**5 - (15/8)*Delta**6 + (29/15)*Delta**7 - (469/240)*Delta**8 + (29531/15120)*Delta**9 + ...` |
| 42 | `0e2a82b9` | `Row` | `h**4*D**4` | `Delta**4 - 2*Delta**5 + (17/6)*Delta**6 - (7/2)*Delta**7 + (967/240)*Delta**8 - (89/20)*Delta**9 + (4523/945)*Delta**10 + ...` |
| 43 | `f708e94b` | `Row` | `h**5*D**5` | `Delta**5 - (5/2)*Delta**6 + (25/6)*Delta**7 - (35/6)*Delta**8 + (1069/144)*Delta**9 - (285/32)*Delta**10 + (31063/3024)*Delta**11 + ...` |
| 44 | `728a4471` | `Row` | `h**6*D**6` | `Delta**6 - 3*Delta**7 + (23/4)*Delta**8 - 9*Delta**9 + (3013/240)*Delta**10 - (781/48)*Delta**11 + (242537/12096)*Delta**12 + ...` |
| | | | **h**n*D**n in powers of backward nabla** | |
| 45 | `c56de939` | `Row` | `h*D` | `nabla + (1/2)*nabla**2 + (1/3)*nabla**3 + (1/4)*nabla**4 + (1/5)*nabla**5 + (1/6)*nabla**6 + (1/7)*nabla**7 + ...` |
| 46 | `6a76ea99` | `Row` | `h**2*D**2` | `nabla**2 + nabla**3 + (11/12)*nabla**4 + (5/6)*nabla**5 + (137/180)*nabla**6 + (7/10)*nabla**7 + (363/560)*nabla**8 + ...` |
| 47 | `953e093f` | `Row` | `h**3*D**3` | `nabla**3 + (3/2)*nabla**4 + (7/4)*nabla**5 + (15/8)*nabla**6 + (29/15)*nabla**7 + (469/240)*nabla**8 + (29531/15120)*nabla**9 + ...` |
| 48 | `0e2a82b9` | `Row` | `h**4*D**4` | `nabla**4 + 2*nabla**5 + (17/6)*nabla**6 + (7/2)*nabla**7 + (967/240)*nabla**8 + (89/20)*nabla**9 + (4523/945)*nabla**10 + ...` |
| 49 | `f708e94b` | `Row` | `h**5*D**5` | `nabla**5 + (5/2)*nabla**6 + (25/6)*nabla**7 + (35/6)*nabla**8 + (1069/144)*nabla**9 + (285/32)*nabla**10 + (31063/3024)*nabla**11 + ...` |
| 50 | `728a4471` | `Row` | `h**6*D**6` | `nabla**6 + 3*nabla**7 + (23/4)*nabla**8 + 9*nabla**9 + (3013/240)*nabla**10 + (781/48)*nabla**11 + (242537/12096)*nabla**12 + ...` |
| | | | **h**n*D**n in powers of central delta (even n)** | |
| 51 | `6a76ea99` | `Row` | `h**2*D**2` | `delta**2 - (1/12)*delta**4 + (1/90)*delta**6 - (1/560)*delta**8 + (1/3150)*delta**10 - (1/16632)*delta**12 + (1/84084)*delta**14 + ...` |
| 52 | `0e2a82b9` | `Row` | `h**4*D**4` | `delta**4 - (1/6)*delta**6 + (7/240)*delta**8 - (41/7560)*delta**10 + (479/453600)*delta**12 - (59/277200)*delta**14 + (266681/6054048000)*delta**16 + ...` |
| 53 | `728a4471` | `Row` | `h**6*D**6` | `delta**6 - (1/4)*delta**8 + (13/240)*delta**10 - (139/12096)*delta**12 + (37/15120)*delta**14 - (4201/7983360)*delta**16 + (3739217/32691859200)*delta**18 + ...` |
| 54 | `a2d70a31` | `Row` | `h**8*D**8` | `delta**8 - (1/3)*delta**10 + (31/360)*delta**12 - (311/15120)*delta**14 + (2473/518400)*delta**16 - (4679/4276800)*delta**18 + (5839219/23351328000)*delta**20 + ...` |
| | | | **h**n*D**n in central delta and mu (odd n)** | |
| 55 | `c56de939` | `Row` | `h*D` | `mu*(delta - (1/6)*delta**3 + (1/30)*delta**5 - (1/140)*delta**7 + (1/630)*delta**9 - (1/2772)*delta**11 + ...)` |
| 56 | `953e093f` | `Row` | `h**3*D**3` | `mu*(delta**3 - (1/4)*delta**5 + (7/120)*delta**7 - (41/3024)*delta**9 + (479/151200)*delta**11 - (59/79200)*delta**13 + ...)` |
| 57 | `f708e94b` | `Row` | `h**5*D**5` | `mu*(delta**5 - (1/3)*delta**7 + (13/144)*delta**9 - (139/6048)*delta**11 + (37/6480)*delta**13 - (4201/2993760)*delta**15 + ...)` |
| 58 | `628d19df` | `Row` | `h**7*D**7` | `mu*(delta**7 - (5/12)*delta**9 + (31/240)*delta**11 - (311/8640)*delta**13 + (2473/259200)*delta**15 - (4679/1900800)*delta**17 + ...)` |
| | | | **h**n*D**n in odd central delta without mu (staggered grid)** | |
| 59 | `c56de939` | `Row` | `h*D` | `delta - (1/24)*delta**3 + (3/640)*delta**5 - (5/7168)*delta**7 + (35/294912)*delta**9 - (63/2883584)*delta**11 + ...` |
| 60 | `953e093f` | `Row` | `h**3*D**3` | `delta**3 - (1/8)*delta**5 + (37/1920)*delta**7 - (3229/967680)*delta**9 + (10679/17203200)*delta**11 - (550499/4541644800)*delta**13 + ...` |
| | | | **Difference powers in h*D** | |
| 61 | `3cfbfec1` | `Row` | `Delta` | `(h*D) + (1/2)*(h*D)**2 + (1/6)*(h*D)**3 + (1/24)*(h*D)**4 + (1/120)*(h*D)**5 + (1/720)*(h*D)**6 + ...` |
| 62 | `effdc989` | `Row` | `Delta**2` | `(h*D)**2 + (h*D)**3 + (7/12)*(h*D)**4 + (1/4)*(h*D)**5 + (31/360)*(h*D)**6 + (1/40)*(h*D)**7 + ...` |
| 63 | `eefdc7f6` | `Row` | `Delta**3` | `(h*D)**3 + (3/2)*(h*D)**4 + (5/4)*(h*D)**5 + (3/4)*(h*D)**6 + (43/120)*(h*D)**7 + (23/160)*(h*D)**8 + ...` |
| 64 | `f1fdccaf` | `Row` | `Delta**4` | `(h*D)**4 + 2*(h*D)**5 + (13/6)*(h*D)**6 + (5/3)*(h*D)**7 + (81/80)*(h*D)**8 + (37/72)*(h*D)**9 + ...` |
| 65 | `f0fdcb1c` | `Row` | `Delta**5` | `(h*D)**5 + (5/2)*(h*D)**6 + (10/3)*(h*D)**7 + (25/8)*(h*D)**8 + (331/144)*(h*D)**9 + (45/32)*(h*D)**10 + ...` |
| 66 | `f3fdcfd5` | `Row` | `Delta**6` | `(h*D)**6 + 3*(h*D)**7 + (19/4)*(h*D)**8 + (21/4)*(h*D)**9 + (1087/240)*(h*D)**10 + (259/80)*(h*D)**11 + ...` |
| 67 | `f6a6ad2d` | `Row` | `nabla**2` | `(h*D)**2 - (h*D)**3 + (7/12)*(h*D)**4 - (1/4)*(h*D)**5 + (31/360)*(h*D)**6 + ...` |
| 68 | `f5a6ab9a` | `Row` | `nabla**3` | `(h*D)**3 - (3/2)*(h*D)**4 + (5/4)*(h*D)**5 - (3/4)*(h*D)**6 + (43/120)*(h*D)**7 + ...` |
| 69 | `f0a6a3bb` | `Row` | `nabla**4` | `(h*D)**4 - 2*(h*D)**5 + (13/6)*(h*D)**6 - (5/3)*(h*D)**7 + (81/80)*(h*D)**8 + ...` |
| 70 | `ad750769` | `Row` | `delta**2` | `(h*D)**2 + (1/12)*(h*D)**4 + (1/360)*(h*D)**6 + (1/20160)*(h*D)**8 + (1/1814400)*(h*D)**10 + ...` |
| 71 | `ac7505d6` | `Row` | `delta**3` | `(h*D)**3 + (1/8)*(h*D)**5 + (13/1920)*(h*D)**7 + (41/193536)*(h*D)**9 + (671/154828800)*(h*D)**11 + ...` |
| 72 | `af750a8f` | `Row` | `delta**4` | `(h*D)**4 + (1/6)*(h*D)**6 + (1/80)*(h*D)**8 + (17/30240)*(h*D)**10 + (31/1814400)*(h*D)**12 + ...` |
| 73 | `b1750db5` | `Row` | `delta**6` | `(h*D)**6 + (1/4)*(h*D)**8 + (7/240)*(h*D)**10 + (2/945)*(h*D)**12 + (13/120960)*(h*D)**14 + ...` |
| | | | **Stirling-number form of the series** | |
| 74 | `459cd95d` | `Row` | `(e**t - 1)**n / n!` | `sum_(m>=n) S(m, n) t**m / m! (S = Stirling numbers of the second kind), so Delta**n = n! * sum_(m>=n) S(m, n) (h*D)**m / m!` |
| 75 | `9db01439` | `Row` | `(ln(1 + x))**n / n!` | `sum_(m>=n) s(m, n) x**m / m! (s = signed Stirling numbers of the first kind), so h**n*D**n = n! * sum_(m>=n) s(m, n) Delta**m / m!` |
| 76 | `ead7cd6e` | `Row` | `(-ln(1 - x))**n / n!` | `sum_(m>=n) \|s(m, n)\| x**m / m!, so h**n*D**n = n! * sum_(m>=n) \|s(m, n)\| nabla**m / m!` |
| | | | **Gregory, Adams and BDF coefficients from the series** | |
| 77 | `0eecff76` | `Row` | `Gregory coefficients: Delta/ln(1 + Delta) = (e**(h*D) - 1)/(h*D) inverse` | `1 + (1/2)*Delta - (1/12)*Delta**2 + (1/24)*Delta**3 - (19/720)*Delta**4 + (3/160)*Delta**5 - (863/60480)*Delta**6 + (275/24192)*Delta**7 + ... ; hence integral(x..x+h) f(t) dt = h*sum_k G_k Delta**k f(x) with G_k = 1, 1/2, -1/12, 1/24, -19/720, 3/160, -863/60480, 275/24192 (Gregory quadrature coefficients)` |
| 78 | `c1a10891` | `Row` | `Adams-Moulton coefficients gamma*_k: nabla/(-ln(1 - nabla))` | `y(x+h) - y(x) = h*sum_k gamma*_k nabla**k f(x+h), gamma*_k = 1, -1/2, -1/12, -1/24, -19/720, -3/160, -863/60480 (for ODE y' = f)` |
| 79 | `4293cfc2` | `Row` | `Adams-Bashforth coefficients gamma_k: nabla/((1 - nabla)*(-ln(1 - nabla)))` | `y(x+h) - y(x) = h*sum_k gamma_k nabla**k f(x), gamma_k = 1, 1/2, 5/12, 3/8, 251/720, 95/288, 19087/60480` |
| 80 | `841bd6a6` | `Row` | `BDF from nabla series` | `sum_(j=1..k) nabla**j y_(n+1)/j = h*f_(n+1) (k-step backward differentiation formula, order k, from h*D = -ln(1 - nabla)); k = 1 backward Euler, k = 2: (3/2)*y_(n+1) - 2*y_n + (1/2)*y_(n-1) = h*f_(n+1)` |
| 81 | `b24f1695` | `Row` | `Midpoint (cell-average) series: delta/(2*arcsinh(delta/2))` | `integral(x-h/2..x+h/2) f(t) dt = h*(f + delta**2 f/24 - 17*delta**4 f/5760 + 367*delta**6 f/967680 - ...)  (since delta/D = h*delta/(h*D))` |


#### P01.C04 Powers, Compositions and Explicit Sums of Difference Operators  (leaves 82..92, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 82 | `d19a48c5` | `Rule` | `Explicit Forward Difference` | `Delta**n f(x) = sum_(k=0..n) (-1)**(n-k) C(n,k) f(x + k*h); Delta**n f(x) = 0 for all x iff f is a polynomial of degree < n on the lattice (n = 1: constants)` |
| 83 | `3e4eb03b` | `Rule` | `Explicit Backward Difference` | `nabla**n f(x) = sum_(k=0..n) (-1)**k C(n,k) f(x - k*h)` |
| 84 | `0974dc95` | `Rule` | `Explicit Central Difference` | `delta**n f(x) = sum_(k=0..n) (-1)**k C(n,k) f(x + (n/2 - k)*h) (grid points x + j*h for even n, half-integer offsets for odd n)` |
| 85 | `c1d0df21` | `Rule` | `Shift as Sum of Differences` | `f(x + n*h) = sum_(k=0..n) C(n,k) Delta**k f(x); f(x - n*h) = sum_(k=0..n) (-1)**k C(n,k) nabla**k f(x)` |
| 86 | `c1585ca8` | `Rule` | `Relabelling of Forward and Backward Differences` | `nabla**n f(x) = Delta**n f(x - n*h) = Delta**n E**(-n) f(x); delta**n f(x) = Delta**n f(x - n*h/2)` |
| 87 | `6bdb9ba7` | `Rule` | `Composition Law` | `Delta**m Delta**n = Delta**(m+n); the same for nabla, delta; Delta**m nabla**n = nabla**n Delta**m; Delta**n = E**n nabla**n; delta**(2n) = Delta**n nabla**n` |
| 88 | `e05a8dba` | `Rule` | `Mean Value Theorem for Differences` | `f in C**n[x, x + n*h]: Delta**n f(x) = h**n f**(n)(xi) for some xi in (x, x + n*h); also Delta**n f(x) = h**n integral(0..n) M_n(t) f**(n)(x + t*h) dt with M_n the cardinal B-spline of order n (M_n >= 0, integral M_n = 1)` |
| 89 | `56c9014e` | `Rule` | `Peano Kernel Representation` | `Delta**n f(x) = integral f**(n)(t) K(t) dt, K(t) = h**(n-1)*M_n((t - x)/h), supported on [x, x + n*h]; hence \|Delta**n f(x)\| <= h**n * max \|f**(n)\| on [x, x + n*h]` |
| 90 | `96ac85bc` | `Rule` | `Differences of Polynomials Lose Degree` | `if p has degree m and leading coefficient a_m then Delta p has degree m - 1 with leading coefficient m*h*a_m; Delta**m p = m! * h**m * a_m (constant) and Delta**(m+1) p = 0` |
| 91 | `2ddadb69` | `Rule` | `Differences of Constants and Linear` | `Delta c = 0; Delta (a*x + b) = a*h; Delta**n (a*x + b) = 0 for n >= 2` |
| 92 | `5dd6efd5` | `Rule` | `Difference Operator Linearity` | `Delta(a*f + b*g) = a*Delta f + b*Delta g; the same for nabla, delta, mu, E (all linear, shift-invariant)` |


#### P01.C05 Product, Quotient and Chain Rules for Differences  (leaves 93..107, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 93 | `69f247a3` | `Rule` | `Product Rule (forward, two forms)` | `Delta(f*g)(x) = f(x)*Delta g(x) + g(x+h)*Delta f(x) = f(x)*Delta g(x) + g(x)*Delta f(x) + Delta f(x)*Delta g(x)` |
| 94 | `c987c296` | `Rule` | `Product Rule (backward)` | `nabla(f*g)(x) = f(x)*nabla g(x) + g(x-h)*nabla f(x) = f*nabla g + g*nabla f - nabla f * nabla g` |
| 95 | `99eb03a2` | `Rule` | `Product Rule (central)` | `delta(f*g)(x) = mu f(x)*delta g(x) + mu g(x)*delta f(x); mu(f*g)(x) = mu f(x)*mu g(x) + delta f(x)*delta g(x)/4` |
| 96 | `d20f3d4f` | `Rule` | `Leibniz Rule for Delta**n` | `Delta**n (f*g)(x) = sum_(k=0..n) C(n,k) Delta**k f(x) * Delta**(n-k) g(x + k*h)` |
| 97 | `986fba1b` | `Rule` | `Leibniz Rule for nabla**n` | `nabla**n (f*g)(x) = sum_(k=0..n) C(n,k) nabla**k f(x) * nabla**(n-k) g(x - k*h)` |
| 98 | `a4fd1e7c` | `Rule` | `Leibniz in Operator Form: Delta**n (f*g) = sum_(k=0..n) C(n,k) (Delta**k f) * (E**k Delta**(n-k) g); the extra shift E**k (absent in the differential Leibniz rule) vanishes as h` | `0` |
| 99 | `a74b7d72` | `Rule` | `Quotient Rule (forward)` | `Delta(f/g)(x) = (g(x)*Delta f(x) - f(x)*Delta g(x)) / (g(x)*g(x+h)) when g(x) != 0 and g(x+h) != 0` |
| 100 | `1f1538a2` | `Rule` | `Quotient Rule (backward)` | `nabla(f/g)(x) = (g(x)*nabla f(x) - f(x)*nabla g(x)) / (g(x)*g(x-h))` |
| 101 | `ca038fd6` | `Rule` | `Quotient Rule (central)` | `delta(f/g)(x) = (mu g(x)*delta f(x) - mu f(x)*delta g(x)) / (g(x + h/2)*g(x - h/2))` |
| 102 | `6eb59c83` | `Rule` | `Reciprocal Rule` | `Delta(1/g)(x) = -Delta g(x) / (g(x)*g(x+h)); nabla(1/g)(x) = -nabla g(x)/(g(x)*g(x-h))` |
| 103 | `b7264363` | `Rule` | `Chain Rule for Integer Inner Step` | `if G(n+1) - G(n) = m (positive integer) then Delta[f(G(n))] = sum_(k=1..m) C(m,k) Delta**k f (G(n)) (Newton series with unit step in f, exact)` |
| 104 | `7ba2e81c` | `Rule` | `Chain Rule for Affine Inner Function` | `Delta_h [f(a*x + b)] = (Delta_(a*h) f)(a*x + b); in general Delta_h**n [f(a*x+b)] = (Delta_(a*h)**n f)(a*x + b)` |
| 105 | `20f8e55e` | `Rule` | `Chain Rule General Form` | `Delta [f(g(x))] = f(g(x) + Delta g(x)) - f(g(x)) = sum_(k>=1) f**(k)(g(x)) (Delta g(x))**k / k! (f analytic with convergent Taylor series); for a first-order estimate Delta[f o g] = f'(xi)*Delta g(x) with xi between g(x) and g(x+h) (mean value theorem)` |
| 106 | `d4552c29` | `Rule` | `Exponential Twist Rule` | `Delta**n (a**x f(x)) = a**x (a*E - 1)**n f(x) for step h = 1 and n >= 0; in particular Delta(a**x f(x)) = a**x (a*f(x+1) - f(x))` |
| 107 | `4d49cca2` | `Rule` | `Multiplication by x` | `Delta(x*f(x)) = x*Delta f(x) + f(x + h)*h; Delta**n (x*f(x)) = x*Delta**n f(x) + n*h*Delta**(n-1) f(x + h)` |


#### P01.C06 Summation by Parts and Fundamental Theorems  (leaves 108..116, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 108 | `7141a430` | `Rule` | `Fundamental Theorem of Summation Calculus` | `sum_(k=a..b-1) Delta F(k) = F(b) - F(a) (h = 1, integer a < b); sum_(k=a+1..b) nabla F(k) = F(b) - F(a); sum_(k=a..b-1) f(k) = F(b) - F(a) where Delta F = f` |
| 109 | `cc178ffb` | `Rule` | `Summation by Parts (forward)` | `sum_(k=a..b-1) f(k)*Delta g(k) = f(b)*g(b) - f(a)*g(a) - sum_(k=a..b-1) g(k+1)*Delta f(k)` |
| 110 | `1e7284a5` | `Rule` | `Summation by Parts (backward)` | `sum_(k=a+1..b) f(k)*nabla g(k) = f(b)*g(b) - f(a)*g(a) - sum_(k=a+1..b) g(k-1)*nabla f(k)` |
| 111 | `7fbcaade` | `Rule` | `Abel Transformation` | `with A_k = sum_(j=0..k) a_j: sum_(k=0..n) a_k*b_k = A_n*b_n - sum_(k=0..n-1) A_k*(b_(k+1) - b_k)` |
| 112 | `660e3f7c` | `Rule` | `Abel-Dirichlet Test: sum a_k*b_k converges if the partial sums A_n of (a_k) are bounded and (b_k) is monotone with b_k` | `0 (Dirichlet), or if sum a_k converges and (b_k) monotone bounded (Abel); follows from the Abel transformation` |
| 113 | `a3bdee45` | `Rule` | `Discrete Green Identity (second difference)` | `sum_(k=1..n-1) (f_k*(g_(k+1) - 2*g_k + g_(k-1)) - g_k*(f_(k+1) - 2*f_k + f_(k-1))) = (f_(n-1)*g_n - g_(n-1)*f_n) - (f_0*g_1 - g_0*f_1) (Lagrange identity for the second difference)` |
| 114 | `6b879fdd` | `Rule` | `Telescoping Square Identity` | `sum_(k=0..n-1) (f_(k+1) - f_k)*(f_(k+1) + f_k) = f_n**2 - f_0**2 (telescoping of Delta(f**2) = Delta f * (f + E f), the discrete analogue of the integral of 2 f f')` |
| 115 | `27d40a43` | `Rule` | `Delta of Square` | `Delta(f**2) = (Delta f)*(f + E f) = 2*f*Delta f + (Delta f)**2; Delta(f*g) with g = f gives the discrete analogue of d(f**2) = 2 f df` |
| 116 | `e83f63d7` | `Rule` | `Sum of Squares of Differences (Dirichlet energy)` | `sum_(k=0..n-1) (Delta f_k)**2 = -sum_(k=1..n-1) f_k*delta**2 f_k + f_n*(f_n - f_(n-1)) - f_0*(f_1 - f_0) (discrete integration by parts for the energy)` |


### Part P02 — DIFFERENCES OF STANDARD FUNCTIONS, SEQUENCES AND FACTORIAL BASES  (leaves 117..397)


#### P02.C01 Differences of Elementary Functions  (leaves 117..153, 37 leaves)

| ord | key | kind | expression | difference (n >= 0 unless stated; checked numerically) |
|---:|:---|:---|:---|:---|
| | | | **Exponentials** | |
| 117 | `a0dc9db8` | `Row` | `Delta**n a**x` | `(a**h - 1)**n * a**x (a > 0); eigenfunction of Delta with eigenvalue a**h - 1` |
| 118 | `58be0c14` | `Row` | `nabla**n a**x` | `(1 - a**(-h))**n * a**x` |
| 119 | `94e8e418` | `Row` | `delta**n a**x` | `(a**(h/2) - a**(-h/2))**n * a**x = (2*sinh(h*ln(a)/2))**n * a**x` |
| 120 | `91ddeb4a` | `Row` | `mu a**x` | `((a**(h/2) + a**(-h/2))/2) * a**x = cosh(h*ln(a)/2) * a**x` |
| 121 | `f10a6ab4` | `Row` | `Delta**n e**(a*x)` | `(e**(a*h) - 1)**n * e**(a*x) (any complex a)` |
| 122 | `9a30fc14` | `Row` | `delta**n e**(a*x)` | `(2*sinh(a*h/2))**n * e**(a*x)` |
| 123 | `1f77d456` | `Row` | `Delta**n (-1)**j (sequence)` | `(-2)**n * (-1)**j (alternating sequence, eigenvalue -2)` |
| 124 | `1c53522a` | `Row` | `Delta**n (e**(a*x) sin(b*x))` | `Im[(e**((a + i*b)*h) - 1)**n * e**((a + i*b)*x)] (damped/growing sinusoid; real a, b)` |
| | | | **Circular functions** | |
| 125 | `f9e95090` | `Row` | `Delta**n sin(a*x + b)` | `(2*sin(a*h/2))**n * sin(a*x + b + n*(a*h + pi)/2)` |
| 126 | `427abdc3` | `Row` | `Delta**n cos(a*x + b)` | `(2*sin(a*h/2))**n * cos(a*x + b + n*(a*h + pi)/2)` |
| 127 | `e9b8e484` | `Row` | `nabla**n sin(a*x + b)` | `(2*sin(a*h/2))**n * sin(a*x + b + n*(pi - a*h)/2)` |
| 128 | `6a98cb27` | `Row` | `nabla**n cos(a*x + b)` | `(2*sin(a*h/2))**n * cos(a*x + b + n*(pi - a*h)/2)` |
| 129 | `61acd970` | `Row` | `delta**n sin(a*x + b)` | `(2*sin(a*h/2))**n * sin(a*x + b + n*pi/2) (the n-th central difference rotates the phase by pi/2 per step; delta sin = 2*sin(a*h/2) cos(a*x+b))` |
| 130 | `1890e123` | `Row` | `delta**n cos(a*x + b)` | `(2*sin(a*h/2))**n * cos(a*x + b + n*pi/2)` |
| 131 | `ed8cc532` | `Row` | `mu sin(a*x + b), mu cos(a*x + b)` | `cos(a*h/2) sin(a*x + b), cos(a*h/2) cos(a*x + b) (mu**n multiplies by cos(a*h/2)**n)` |
| 132 | `92590ae3` | `Row` | `Delta**n cosh(a*x + b)` | `((e**(a*h) - 1)**n * e**(a*x+b) + (e**(-a*h) - 1)**n * e**(-a*x-b))/2` |
| 133 | `71df0f12` | `Row` | `delta**n sinh(a*x + b)` | `(2*sinh(a*h/2))**n * sinh(a*x + b) (n even), (2*sinh(a*h/2))**n * cosh(a*x + b) (n odd)` |
| 134 | `53815fc3` | `Row` | `delta**n cosh(a*x + b)` | `(2*sinh(a*h/2))**n * cosh(a*x + b) (n even), (2*sinh(a*h/2))**n * sinh(a*x + b) (n odd)` |
| | | | **Powers and falling or rising factorial functions** | |
| 135 | `c22154e3` | `Row` | `Delta x**2, Delta**2 x**2` | `2*x*h + h**2, 2*h**2 (Delta**n x**2 = 0 for n >= 3)` |
| 136 | `7138cc61` | `Row` | `Delta x**3, Delta**2 x**3, Delta**3 x**3` | `3*h*x**2 + 3*h**2*x + h**3, 6*h**2*x + 6*h**3, 6*h**3` |
| 137 | `20a47973` | `Row` | `Delta x**4 .. Delta**4 x**4` | `4*h*x**3 + 6*h**2*x**2 + 4*h**3*x + h**4; 12*h**2*x**2 + 24*h**3*x + 14*h**4; 24*h**3*x + 36*h**4; 24*h**4` |
| 138 | `363aa619` | `Row` | `Delta**n x^falling(m) (x^falling(m) = x(x-1)...(x-m+1))` | `m!/(m-n)! * x^falling(m-n) for n <= m, 0 for n > m; with step h: Delta_h x^falling_h(m) = m*h*x^falling_h(m-1), x^falling_h(m) = x(x-h)...(x-(m-1)h)` |
| 139 | `2d5ad361` | `Row` | `Delta**n x^rising(m) (x^rising(m) = x(x+1)...(x+m-1))` | `m!/(m-n)! * (x+n)^rising(m-n) for n <= m, 0 for n > m; in particular Delta x^rising(m) = m*(x+1)^rising(m-1)` |
| 140 | `58a06955` | `Row` | `nabla**n x^rising(m)` | `m!/(m-n)! * x^rising(m-n) for n <= m (nabla x^rising(m) = m*x^rising(m-1)); nabla**n x^falling(m) = m!/(m-n)! * (x-n)^falling(m-n)` |
| 141 | `7b05a466` | `Row` | `Delta x^falling(-m), x^falling(-m) = 1/((x+1)(x+2)...(x+m)), m >= 1` | `-m * x^falling(-m-1) (the falling-factorial rule Delta x^falling(m) = m x^falling(m-1) extends to negative integer m); Delta**n x^falling(-m) = (-1)**n * m^rising(n) / ((x+1)...(x+m+n))` |
| | | | **Binomial coefficients, reciprocals and harmonic numbers** | |
| 142 | `3903bc16` | `Row` | `Delta**n C(x, k)` | `C(x, k - n) (Pascal rule Delta C(x,k) = C(x, k-1), h = 1; zero for n > k); with real x via C(x,k) = x^falling(k)/k!` |
| 143 | `e45a48aa` | `Row` | `nabla**n C(x, k)` | `C(x - n, k - n) (nabla C(x,k) = C(x-1, k-1))` |
| 144 | `ec39ca02` | `Row` | `Delta**n (1/x), h = 1` | `(-1)**n n! / (x(x+1)...(x+n)) = (-1)**n n!/x^rising(n+1)` |
| 145 | `af4911d5` | `Row` | `Delta_h**n (1/x), step h` | `(-1)**n n! h**n / (x(x+h)(x+2h)...(x+n*h))` |
| 146 | `40910652` | `Row` | `Delta**n ln(x)` | `sum_(k=0..n) (-1)**(n-k) C(n,k) ln(x + k*h) = ln prod_k (x + k*h)**((-1)**(n-k) C(n,k)); Delta ln x = ln(1 + h/x); asymptotically (-1)**(n-1) (n-1)! h**n / x**n (x -> inf)` |
| 147 | `8aa4bbec` | `Row` | `Delta ln Gamma(x), Delta Gamma(x), Delta psi(x)` | `ln x; (x - 1)*Gamma(x); 1/x (h = 1; psi = digamma); hence Delta**n psi(x) = Delta**(n-1) (1/x) and Delta psi**(k)(x) = (-1)**k k! / x**(k+1)` |
| 148 | `281c9483` | `Row` | `Delta [Gamma(x + a)/Gamma(x + b)]` | `(a - b) * Gamma(x + a)/Gamma(x + b + 1) (h = 1; a, b not poles); gives the n-th difference Delta**n [Gamma(x+a)/Gamma(x+b)] = (a-b)^falling(n) Gamma(x+a)/Gamma(x+b+n)` |
| 149 | `81a19ec3` | `Row` | `Delta H_x, Delta**n H_x` | `Delta H_x = 1/(x+1) (H_x = psi(x+1) + gamma, h = 1); Delta**n H_x = (-1)**(n-1) (n-1)!/((x+1)(x+2)...(x+n)) for n >= 1; at x = 0: Delta**n H_0 = (-1)**(n-1)/n` |
| 150 | `c397dcf6` | `Row` | `Delta H_x**(2), Delta(x*H_x), sum of harmonic numbers` | `Delta H_x**(2) = 1/(x+1)**2; Delta(x H_x) = H_x + 1; sum_(k=0..n-1) H_k = n*H_n - n (check: n = 3: 0 + 1 + 3/2 = 5/2 = 3*(11/6) - 3 ... = 5/2)` |
| | | | **Geometric and polynomial times exponential** | |
| 151 | `119eb4b4` | `Row` | `Delta(x*r**x), h = 1` | `r**x * ((r - 1)*x + r); Delta**n (x*r**x) = r**x*(r-1)**(n-1)*((r-1)*x + n*r)` |
| 152 | `4397a1b8` | `Row` | `Sigma r**x (indefinite sum, r != 1, h = 1)` | `r**x/(r - 1) + C; sum_(k=a..b-1) r**k = (r**b - r**a)/(r - 1)` |
| 153 | `afa9d280` | `Row` | `Sigma x*r**x (r != 1, h = 1)` | `r**x*(x/(r - 1) - r/(r - 1)**2) + C; for r = 1: Sigma x = x*(x-1)/2 = C(x,2)` |


#### P02.C02 Falling and Rising Factorial Basis  (leaves 154..176, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 154 | `eae670b6` | `Rule` | `Falling Factorial Definition` | `x^falling(n) = x(x-1)(x-2)...(x-n+1) (n factors, x^falling(0) = 1), also written x_(n) or (x)_n; x^falling(n) = n!*C(x,n); with step h: x^falling_h(n) = x(x-h)...(x-(n-1)h)` |
| 155 | `5e3aed2b` | `Rule` | `Rising Factorial Definition` | `x^rising(n) = x(x+1)...(x+n-1) = (x)^(n) = Gamma(x+n)/Gamma(x) (Pochhammer symbol (x)_n in the special-function literature); x^rising(n) = (-1)**n (-x)^falling(n) = (x+n-1)^falling(n)` |
| 156 | `ed278c25` | `Rule` | `Falling Factorial Differences` | `Delta x^falling(n) = n*x^falling(n-1), nabla x^falling(n) = n*(x-1)^falling(n-1); Delta**k x^falling(n) = n^falling(k) x^falling(n-k)` |
| 157 | `13a7ca2a` | `Rule` | `Antidifference of Falling Factorials` | `Sigma x^falling(n) = x^falling(n+1)/(n+1) + C (n != -1); sum_(k=a..b-1) k^falling(n) = (b^falling(n+1) - a^falling(n+1))/(n+1); n = -1: Sigma 1/(x+1) = psi(x+1) = H_x + const` |
| 158 | `7a218015` | `Rule` | `Newton Series (forward)` | `f(x) = sum_(k>=0) Delta**k f(0) * C(x,k) (h = 1; exact for polynomials of degree d with k <= d, and for any f on x = 0, 1, 2, ... as a finite sum f(n) = sum_(k=0..n) C(n,k) Delta**k f(0)); the finite-difference analogue of the Maclaurin series` |
| 159 | `9edae65b` | `Rule` | `Newton Series Uniqueness` | `a function on the nonnegative integers has exactly one expansion f(n) = sum_(k=0..n) a_k*C(n,k), with a_k = Delta**k f(0) = sum_(j=0..k) (-1)**(k-j) C(k,j) f(j) (binomial transform pair; the inverse is f(n) = sum C(n,k) a_k)` |
| 160 | `5895f33c` | `Rule` | `Binomial Transform Involution: if b_n = sum_(k=0..n) (-1)**k C(n,k) a_k then a_n = sum_(k=0..n) (-1)**k C(n,k) b_k (the signed binomial transform is an involution; a_n` | `(-1)**n Delta**n a_0 pair)` |
| 161 | `14967fdc` | `Rule` | `Stirling Number Definition (second kind)` | `S(n,k) = number of partitions of an n-set into k nonempty blocks = (1/k!) sum_(j=0..k) (-1)**(k-j) C(k,j) j**n = Delta**k [x**n] at x = 0 divided by k!` |
| 162 | `4492cfb6` | `Rule` | `Stirling Basis Change (powers to falling)` | `x**n = sum_(k=0..n) S(n,k) x^falling(k); equivalently Delta**k x**n at x = 0 equals k! S(n,k) (Newton series of x**n)` |
| 163 | `c38808bc` | `Rule` | `Stirling Basis Change (falling to powers)` | `x^falling(n) = sum_(k=0..n) s(n,k) x**k with s(n,k) = (-1)**(n-k) c(n,k), c(n,k) = unsigned Stirling numbers of the first kind (permutations of n with k cycles)` |
| 164 | `333df8f9` | `Rule` | `Rising Factorial to Powers` | `x^rising(n) = sum_(k=0..n) c(n,k) x**k (unsigned first-kind numbers, all terms positive); generating polynomial of cycles: x^rising(n) = sum over permutations of x**cycles` |
| 165 | `da51de98` | `Rule` | `Powers to Rising Factorials` | `x**n = sum_(k=0..n) (-1)**(n-k) S(n,k) x^rising(k)` |
| 166 | `29e3c581` | `Rule` | `Lah Numbers (rising to falling)` | `x^rising(n) = sum_(k=1..n) L(n,k) x^falling(k) with L(n,k) = C(n-1,k-1) n!/k! (unsigned Lah numbers); L(n,k) counts partitions of an n-set into k nonempty ordered lists` |
| 167 | `8ff15543` | `Rule` | `Stirling Inversion Orthogonality` | `sum_(k) S(n,k) s(k,m) = sum_(k) s(n,k) S(k,m) = delta_(n,m) (the matrices of Stirling numbers of the first (signed) and second kind are mutually inverse lower triangular matrices)` |
| 168 | `01f050c1` | `Rule` | `Stirling Recurrences (both kinds)` | `S(n,k) = k*S(n-1,k) + S(n-1,k-1); c(n,k) = (n-1)*c(n-1,k) + c(n-1,k-1); s(n,k) = -(n-1)*s(n-1,k) + s(n-1,k-1); boundary values S(0,0) = c(0,0) = 1, S(n,0) = c(n,0) = 0 for n >= 1` |
| 169 | `ce28877c` | `Rule` | `Stirling Row Sum Identities` | `sum_k S(n,k) = B_n (Bell number); sum_k c(n,k) = n!; sum_k s(n,k) = 0 for n >= 2 (x^falling(n) at x = 1); sum_k s(n,k)*(-1)**k = (-1)**n n! (x^falling(n) at x = -1)` |
| 170 | `821d3822` | `Rule` | `Stirling Generating Functions` | `sum_(n>=k) S(n,k) t**n/n! = (e**t - 1)**k/k!; sum_(n>=k) s(n,k) t**n/n! = (ln(1+t))**k/k!; sum_(n>=k) c(n,k) t**n/n! = (-ln(1-t))**k/k!; sum_n S(n,k) t**n = t**k / ((1-t)(1-2t)...(1-k*t))` |
| 171 | `c21f6b6d` | `Rule` | `Stirling Numbers via Differences` | `k! S(n,k) = Delta**k x**n at x = 0 = sum_(j=0..k) (-1)**(k-j) C(k,j) j**n; Dobinski: B_n = (1/e) sum_(k>=0) k**n/k!` |
| 172 | `59f6823a` | `Rule` | `Binomial Difference Sum (Euler)` | `sum_(k=0..n) (-1)**k C(n,k) k**m = 0 for 0 <= m < n, = (-1)**n n! for m = n, = (-1)**n n! S(m,n) for m >= n (x**m through the falling basis); also sum (-1)**k C(n,k) = 0 (n >= 1)` |
| 173 | `bca825f0` | `Rule` | `Reciprocal Binomial Alternating Sum` | `sum_(k=0..n) (-1)**k C(n,k)/(x + k) = n!/(x(x+1)...(x+n)) (x not in {0, -1, ..., -n}; partial fractions of Delta**n of 1/x); sum_(k=0..n) (-1)**k C(n,k)/(k+1) = 1/(n+1)` |
| 174 | `4891022e` | `Rule` | `Harmonic Binomial Sum` | `sum_(k=1..n) (-1)**k C(n,k) H_k = -1/n (n >= 1), equivalent to Delta**n H_0 = (-1)**(n-1)/n; its binomial inverse: sum_(k=1..n) (-1)**(k-1) C(n,k)/k = H_n` |
| 175 | `802e2b12` | `Rule` | `Rao Uppuluri-Carpenter Numbers` | `sum_(k=0..n) (-1)**(n-k) C(n,k) B_k = Delta**n B at 0 = number of partitions of an n-set with no singleton block: 1, 0, 1, 1, 4, 11, 41, 162 (n = 0..7); inverse binomial transform of the Bell numbers` |
| 176 | `6214dcf9` | `Rule` | `Derangement Numbers as Differences` | `Delta**n x! at x = 0 = sum_(k=0..n) (-1)**(n-k) C(n,k) k! = D_n (derangements of n objects: 1, 0, 1, 2, 9, 44, 265, ...)` |


#### P02.C03 Basis Conversion Tables  (leaves 177..225, 49 leaves)

| ord | key | kind | expression | expansion (exact; checked by polynomial arithmetic) |
|---:|:---|:---|:---|:---|
| | | | **x**n in falling factorials (coefficients S(n,k))** | |
| 177 | `f3d10f42` | `Row` | `x**1` | `x^falling(1)` |
| 178 | `f2d10daf` | `Row` | `x**2` | `x^falling(1) + x^falling(2)` |
| 179 | `f1d10c1c` | `Row` | `x**3` | `x^falling(1) + 3*x^falling(2) + x^falling(3)` |
| 180 | `f0d10a89` | `Row` | `x**4` | `x^falling(1) + 7*x^falling(2) + 6*x^falling(3) + x^falling(4)` |
| 181 | `efd108f6` | `Row` | `x**5` | `x^falling(1) + 15*x^falling(2) + 25*x^falling(3) + 10*x^falling(4) + x^falling(5)` |
| 182 | `eed10763` | `Row` | `x**6` | `x^falling(1) + 31*x^falling(2) + 90*x^falling(3) + 65*x^falling(4) + 15*x^falling(5) + x^falling(6)` |
| 183 | `edd105d0` | `Row` | `x**7` | `x^falling(1) + 63*x^falling(2) + 301*x^falling(3) + 350*x^falling(4) + 140*x^falling(5) + 21*x^falling(6) + x^falling(7)` |
| 184 | `fcd11d6d` | `Row` | `x**8` | `x^falling(1) + 127*x^falling(2) + 966*x^falling(3) + 1701*x^falling(4) + 1050*x^falling(5) + 266*x^falling(6) + 28*x^falling(7) + x^falling(8)` |
| 185 | `fbd11bda` | `Row` | `x**9` | `x^falling(1) + 255*x^falling(2) + 3025*x^falling(3) + 7770*x^falling(4) + 6951*x^falling(5) + 2646*x^falling(6) + 462*x^falling(7) + 36*x^falling(8) + x^falling(9)` |
| 186 | `441b5076` | `Row` | `x**10` | `x^falling(1) + 511*x^falling(2) + 9330*x^falling(3) + 34105*x^falling(4) + 42525*x^falling(5) + 22827*x^falling(6) + 5880*x^falling(7) + 750*x^falling(8) + 45*x^falling(9) + x^falling(10)` |
| 187 | `451b5209` | `Row` | `x**11` | `x^falling(1) + 1023*x^falling(2) + 28501*x^falling(3) + 145750*x^falling(4) + 246730*x^falling(5) + 179487*x^falling(6) + 63987*x^falling(7) + 11880*x^falling(8) + 1155*x^falling(9) + 55*x^falling(10) + x^falling(11)` |
| 188 | `421b4d50` | `Row` | `x**12` | `x^falling(1) + 2047*x^falling(2) + 86526*x^falling(3) + 611501*x^falling(4) + 1379400*x^falling(5) + 1323652*x^falling(6) + 627396*x^falling(7) + 159027*x^falling(8) + 22275*x^falling(9) + 1705*x^falling(10) + 66*x^falling(11) + x^falling(12)` |
| | | | **x^falling(n) in powers (signed Stirling numbers of the first kind)** | |
| 189 | `50a9ebfb` | `Row` | `x^falling(2)` | `x**2 - x` |
| 190 | `34abfe7e` | `Row` | `x^falling(3)` | `x**3 - 3*x**2 + 2*x` |
| 191 | `34b8ca71` | `Row` | `x^falling(4)` | `x**4 - 6*x**3 + 11*x**2 - 6*x` |
| 192 | `58bb41b4` | `Row` | `x^falling(5)` | `x**5 - 10*x**4 + 35*x**3 - 50*x**2 + 24*x` |
| 193 | `d8b3bc6f` | `Row` | `x^falling(6)` | `x**6 - 15*x**5 + 85*x**4 - 225*x**3 + 274*x**2 - 120*x` |
| 194 | `bcb5cef2` | `Row` | `x^falling(7)` | `x**7 - 21*x**6 + 175*x**5 - 735*x**4 + 1624*x**3 - 1764*x**2 + 720*x` |
| 195 | `bcc29ae5` | `Row` | `x^falling(8)` | `x**8 - 28*x**7 + 322*x**6 - 1960*x**5 + 6769*x**4 - 13132*x**3 + 13068*x**2 - 5040*x` |
| 196 | `b0c4c698` | `Row` | `x^falling(9)` | `x**9 - 36*x**8 + 546*x**7 - 4536*x**6 + 22449*x**5 - 67284*x**4 + 118124*x**3 - 109584*x**2 + 40320*x` |
| 197 | `9443ae56` | `Row` | `x^falling(10)` | `x**10 - 45*x**9 + 870*x**8 - 9450*x**7 + 63273*x**6 - 269325*x**5 + 723680*x**4 - 1172700*x**3 + 1026576*x**2 - 362880*x` |
| | | | **x^rising(n) in powers (unsigned Stirling numbers of the first kind)** | |
| 198 | `383940ce` | `Row` | `x^rising(2)` | `x**2 + x` |
| 199 | `1436c98b` | `Row` | `x^rising(3)` | `x**3 + 3*x**2 + 2*x` |
| 200 | `1c481f44` | `Row` | `x^rising(4)` | `x**4 + 6*x**3 + 11*x**2 + 6*x` |
| 201 | `b8454341` | `Row` | `x^rising(5)` | `x**5 + 10*x**4 + 35*x**3 + 50*x**2 + 24*x` |
| 202 | `c0431142` | `Row` | `x^rising(6)` | `x**6 + 15*x**5 + 85*x**4 + 225*x**3 + 274*x**2 + 120*x` |
| 203 | `9c4099ff` | `Row` | `x^rising(7)` | `x**7 + 21*x**6 + 175*x**5 + 735*x**4 + 1624*x**3 + 1764*x**2 + 720*x` |
| 204 | `b45208e8` | `Row` | `x^rising(8)` | `x**8 + 28*x**7 + 322*x**6 + 1960*x**5 + 6769*x**4 + 13132*x**3 + 13068*x**2 + 5040*x` |
| | | | **x**n in rising factorials** | |
| 205 | `f2d10daf` | `Row` | `x**2` | `-x^rising(1) + x^rising(2)` |
| 206 | `f1d10c1c` | `Row` | `x**3` | `x^rising(1) - 3*x^rising(2) + x^rising(3)` |
| 207 | `f0d10a89` | `Row` | `x**4` | `-x^rising(1) + 7*x^rising(2) - 6*x^rising(3) + x^rising(4)` |
| 208 | `efd108f6` | `Row` | `x**5` | `x^rising(1) - 15*x^rising(2) + 25*x^rising(3) - 10*x^rising(4) + x^rising(5)` |
| 209 | `eed10763` | `Row` | `x**6` | `-x^rising(1) + 31*x^rising(2) - 90*x^rising(3) + 65*x^rising(4) - 15*x^rising(5) + x^rising(6)` |
| 210 | `edd105d0` | `Row` | `x**7` | `x^rising(1) - 63*x^rising(2) + 301*x^rising(3) - 350*x^rising(4) + 140*x^rising(5) - 21*x^rising(6) + x^rising(7)` |
| 211 | `fcd11d6d` | `Row` | `x**8` | `-x^rising(1) + 127*x^rising(2) - 966*x^rising(3) + 1701*x^rising(4) - 1050*x^rising(5) + 266*x^rising(6) - 28*x^rising(7) + x^rising(8)` |
| | | | **x^rising(n) in falling factorials (Lah numbers)** | |
| 212 | `383940ce` | `Row` | `x^rising(2)` | `2*x^falling(1) + 1*x^falling(2)` |
| 213 | `1436c98b` | `Row` | `x^rising(3)` | `6*x^falling(1) + 6*x^falling(2) + 1*x^falling(3)` |
| 214 | `1c481f44` | `Row` | `x^rising(4)` | `24*x^falling(1) + 36*x^falling(2) + 12*x^falling(3) + 1*x^falling(4)` |
| 215 | `b8454341` | `Row` | `x^rising(5)` | `120*x^falling(1) + 240*x^falling(2) + 120*x^falling(3) + 20*x^falling(4) + 1*x^falling(5)` |
| 216 | `c0431142` | `Row` | `x^rising(6)` | `720*x^falling(1) + 1800*x^falling(2) + 1200*x^falling(3) + 300*x^falling(4) + 30*x^falling(5) + 1*x^falling(6)` |
| 217 | `9c4099ff` | `Row` | `x^rising(7)` | `5040*x^falling(1) + 15120*x^falling(2) + 12600*x^falling(3) + 4200*x^falling(4) + 630*x^falling(5) + 42*x^falling(6) + 1*x^falling(7)` |
| 218 | `b45208e8` | `Row` | `x^rising(8)` | `40320*x^falling(1) + 141120*x^falling(2) + 141120*x^falling(3) + 58800*x^falling(4) + 11760*x^falling(5) + 1176*x^falling(6) + 56*x^falling(7) + 1*x^falling(8)` |
| | | | **Special values of Stirling numbers** | |
| 219 | `ac98aed7` | `Row` | `S(n,1), S(n,2), S(n,3)` | `1; 2**(n-1) - 1; (3**n - 3*2**n + 3)/6` |
| 220 | `c6110fc4` | `Row` | `S(n,n-1), S(n,n-2), S(n,n-3)` | `C(n,2); C(n,3) + 3*C(n,4); C(n,4) + 10*C(n,5) + 15*C(n,6)` |
| 221 | `2892ca16` | `Row` | `c(n,1), c(n,2)` | `(n-1)!; (n-1)! * H_(n-1) (H = harmonic number)` |
| 222 | `7ecaed34` | `Row` | `c(n,n-1), c(n,n-2), c(n,n-3)` | `C(n,2); (3n-1)*C(n,3)/4; C(n,2)*C(n,4)` |
| | | | **Bell numbers B_n = sum_k S(n,k)** | |
| 223 | `751272be` | `Row` | `B_0 .. B_12` | `1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147, 115975, 678570, 4213597` |
| | | | **Binomial transform pairs** | |
| 224 | `61e185ab` | `Row` | `Delta**n at 0 of 2**k, 3**k, r**k` | `1; 2**n; (r - 1)**n` |
| 225 | `35d9e566` | `Row` | `Newton series of k, k**2, k**3 (Delta**n at 0 as coefficients of C(k,n))` | `k = C(k,1); k**2 = C(k,1) + 2*C(k,2); k**3 = C(k,1) + 6*C(k,2) + 6*C(k,3)` |


#### P02.C04 Difference Table First Entries  (leaves 226..245, 20 leaves)

| ord | key | kind | expression | Delta**n a_0 for n = 0, 1, 2, ... (exact) |
|---:|:---|:---|:---|:---|
| | | | **Polynomial and combinatorial sequences** | |
| 226 | `102b0b84` | `Row` | `k**2` | `0, 1, 2, then 0` |
| 227 | `112b0d17` | `Row` | `k**3` | `0, 1, 6, 6, then 0` |
| 228 | `0e2b085e` | `Row` | `k**4` | `0, 1, 14, 36, 24, then 0` |
| 229 | `0f2b09f1` | `Row` | `k**5` | `0, 1, 30, 150, 240, 120, then 0` |
| 230 | `34c33bbf` | `Row` | `k(k+1)/2 (triangular)` | `0, 1, 1, then 0` |
| 231 | `3c9dfd1d` | `Row` | `C(k+2,3) (tetrahedral)` | `0, 1, 2, 1, then 0` |
| 232 | `7ceade51` | `Row` | `Fibonacci F_k` | `0, 1, -1, 2, -3, 5, -8, 13, -21, 34, -55, ...` |
| 233 | `b5dbd073` | `Row` | `Lucas L_k` | `2, -1, 3, -4, 7, -11, 18, -29, 47, -76, 123, ...` |
| 234 | `883d6791` | `Row` | `k!` | `1, 0, 1, 2, 9, 44, 265, 1854, 14833, 133496, 1334961, ...` |
| 235 | `388dc833` | `Row` | `Catalan C_k = C(2k,k)/(k+1) (differences are the Riordan numbers)` | `1, 0, 1, 1, 3, 6, 15, 36, 91, 232, 603, ...` |
| 236 | `918ff3d8` | `Row` | `Bell B_k` | `1, 0, 1, 1, 4, 11, 41, 162, 715, 3425, 17722, ...` |
| 237 | `7f810053` | `Row` | `central binomial C(2k,k) (differences are the central trinomial coefficients)` | `1, 1, 3, 7, 19, 51, 141, 393, 1107, 3139, 8953, ...` |
| 238 | `e0404706` | `Row` | `derangements D_k` | `1, -1, 2, -2, 8, 8, 112, 656, 5504, 49024, 491264, ...` |
| 239 | `cf11d19c` | `Row` | `2**k - 1` | `0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, ...` |
| 240 | `94ea6aa3` | `Row` | `k*2**k` | `0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, ...` |
| 241 | `9250daa6` | `Row` | `(-1)**k*k` | `0, -1, 4, -12, 32, -80, 192, -448, 1024, -2304, 5120, ...` |
| 242 | `ee2bdff1` | `Row` | `Motzkin M_k (differences are the Catalan numbers at even n, 0 at odd n)` | `1, 0, 1, 0, 2, 0, 5, 0, 14, 0, 42, ...` |
| 243 | `791d8503` | `Row` | `1/(k+1)` | `1, -1/2, 1/3, -1/4, 1/5, -1/6, 1/7, -1/8, 1/9, -1/10, 1/11, ...` |
| 244 | `54e59b07` | `Row` | `H_k (harmonic)` | `0, 1, -1/2, 1/3, -1/4, 1/5, -1/6, 1/7, -1/8, 1/9, -1/10, ...` |
| 245 | `c03dba2b` | `Row` | `Fibonacci and Lucas closed forms` | `Delta**n F_k = F_(k-n), Delta**n L_k = L_(k-n) (extended to negative index by F_(-m) = (-1)**(m+1) F_m, L_(-m) = (-1)**m L_m); hence Delta**n F_0 = (-1)**(n+1) F_n, Delta**n L_0 = (-1)**n L_n` |


#### P02.C05 Operator Polynomial Identities  (leaves 246..284, 39 leaves)

| ord | key | kind | expression | identity (exact, checked as formal series in h*D) |
|---:|:---|:---|:---|:---|
| | | | **Change of step: Delta_(m*h) in terms of Delta_h** | |
| 246 | `51a79c05` | `Row` | `Delta_(2*h)` | `Delta**2 + 2*Delta (= (1 + Delta)**2 - 1)` |
| 247 | `d372e324` | `Row` | `Delta_(3*h)` | `Delta**3 + 3*Delta**2 + 3*Delta (= (1 + Delta)**3 - 1)` |
| 248 | `2e6b7057` | `Row` | `Delta_(4*h)` | `Delta**4 + 4*Delta**3 + 6*Delta**2 + 4*Delta (= (1 + Delta)**4 - 1)` |
| 249 | `e99f396e` | `Row` | `Delta_(5*h)` | `Delta**5 + 5*Delta**4 + 10*Delta**3 + 10*Delta**2 + 5*Delta (= (1 + Delta)**5 - 1)` |
| 250 | `af3a4711` | `Row` | `Delta_(6*h)` | `Delta**6 + 6*Delta**5 + 15*Delta**4 + 20*Delta**3 + 15*Delta**2 + 6*Delta (= (1 + Delta)**6 - 1)` |
| 251 | `b12d6720` | `Row` | `Delta_(7*h)` | `Delta**7 + 7*Delta**6 + 21*Delta**5 + 35*Delta**4 + 35*Delta**3 + 21*Delta**2 + 7*Delta (= (1 + Delta)**7 - 1)` |
| | | | **Change of step for central differences** | |
| 252 | `c4a2f4a5` | `Row` | `delta_(2*h)` | `mu_h*delta_h*(2) (z = delta_h**2)` |
| 253 | `466e3bc4` | `Row` | `delta_(3*h)` | `delta_h*(z + 3) (z = delta_h**2)` |
| 254 | `ae0c59f7` | `Row` | `delta_(4*h)` | `mu_h*delta_h*(2*z + 4) (z = delta_h**2)` |
| 255 | `e940ec8e` | `Row` | `delta_(5*h)` | `delta_h*(z**2 + 5*z + 5) (z = delta_h**2)` |
| 256 | `22359fb1` | `Row` | `delta_(6*h)` | `mu_h*delta_h*(2*z**2 + 8*z + 6) (z = delta_h**2)` |
| 257 | `a427f640` | `Row` | `delta_(7*h)` | `delta_h*(z**3 + 7*z**2 + 14*z + 7) (z = delta_h**2)` |
| | | | **Chebyshev relations between shifts and delta**2** | |
| 258 | `2810c204` | `Row` | `E**2 + E**(-2)` | `z**2 + 4*z + 2 with z = delta**2 (= 2 T_2(1 + z/2))` |
| 259 | `aadad0da` | `Row` | `E**3 + E**(-3)` | `z**3 + 6*z**2 + 9*z + 2 with z = delta**2 (= 2 T_3(1 + z/2))` |
| 260 | `15887218` | `Row` | `E**4 + E**(-4)` | `z**4 + 8*z**3 + 20*z**2 + 16*z + 2 with z = delta**2 (= 2 T_4(1 + z/2))` |
| 261 | `d181bbea` | `Row` | `E**5 + E**(-5)` | `z**5 + 10*z**4 + 35*z**3 + 50*z**2 + 25*z + 2 with z = delta**2 (= 2 T_5(1 + z/2))` |
| 262 | `ff376d0c` | `Row` | `E**6 + E**(-6)` | `z**6 + 12*z**5 + 54*z**4 + 112*z**3 + 105*z**2 + 36*z + 2 with z = delta**2 (= 2 T_6(1 + z/2))` |
| 263 | `c9aaadb2` | `Row` | `E**7 + E**(-7)` | `z**7 + 14*z**6 + 77*z**5 + 210*z**4 + 294*z**3 + 196*z**2 + 49*z + 2 with z = delta**2 (= 2 T_7(1 + z/2))` |
| 264 | `1143b9e7` | `Row` | `(E**2 - E**(-2))/(E - E**(-1))` | `z + 2 with z = delta**2 (= U_1(1 + z/2), Chebyshev polynomial of the second kind)` |
| 265 | `145f1171` | `Row` | `(E**3 - E**(-3))/(E - E**(-1))` | `z**2 + 4*z + 3 with z = delta**2 (= U_2(1 + z/2), Chebyshev polynomial of the second kind)` |
| 266 | `e7c4dbc3` | `Row` | `(E**4 - E**(-4))/(E - E**(-1))` | `z**3 + 6*z**2 + 10*z + 4 with z = delta**2 (= U_3(1 + z/2), Chebyshev polynomial of the second kind)` |
| 267 | `d9d8e2e1` | `Row` | `(E**5 - E**(-5))/(E - E**(-1))` | `z**4 + 8*z**3 + 21*z**2 + 20*z + 5 with z = delta**2 (= U_4(1 + z/2), Chebyshev polynomial of the second kind)` |
| 268 | `12b71677` | `Row` | `(E**6 - E**(-6))/(E - E**(-1))` | `z**5 + 10*z**4 + 36*z**3 + 56*z**2 + 35*z + 6 with z = delta**2 (= U_5(1 + z/2), Chebyshev polynomial of the second kind)` |
| | | | **Fractional shifts and central operators as series in Delta and nabla** | |
| 269 | `415a7db8` | `Row` | `E**(1/2) in Delta` | `(1 + Delta)**(1/2) = 1 + (1/2)*Delta - (1/8)*Delta**2 + (1/16)*Delta**3 - (5/128)*Delta**4 + (7/256)*Delta**5 - (21/1024)*Delta**6 + ...` |
| 270 | `260841bd` | `Row` | `E**(-1/2) in Delta` | `(1 + Delta)**(-1/2) = 1 - (1/2)*Delta + (3/8)*Delta**2 - (5/16)*Delta**3 + (35/128)*Delta**4 - (63/256)*Delta**5 + (231/1024)*Delta**6 + ...` |
| 271 | `8f4e2a72` | `Row` | `E**(3/2) in Delta` | `(1 + Delta)**(3/2) = 1 + (3/2)*Delta + (3/8)*Delta**2 - (1/16)*Delta**3 + (3/128)*Delta**4 - (3/256)*Delta**5 + (7/1024)*Delta**6 + ...` |
| 272 | `dab1fd43` | `Row` | `E**(-3/2) in Delta` | `(1 + Delta)**(-3/2) = 1 - (3/2)*Delta + (15/8)*Delta**2 - (35/16)*Delta**3 + (315/128)*Delta**4 - (693/256)*Delta**5 + (3003/1024)*Delta**6 + ...` |
| 273 | `d36e6e3f` | `Row` | `E**(1/3) in Delta` | `(1 + Delta)**(1/3) = 1 + (1/3)*Delta - (1/9)*Delta**2 + (5/81)*Delta**3 - (10/243)*Delta**4 + (22/729)*Delta**5 - (154/6561)*Delta**6 + ...` |
| 274 | `cb4f2264` | `Row` | `E**(1/2) in nabla` | `(1 - nabla)**(-1/2) = 1 + (1/2)*nabla + (3/8)*nabla**2 + (5/16)*nabla**3 + (35/128)*nabla**4 + (63/256)*nabla**5 + (231/1024)*nabla**6 + ...` |
| 275 | `f5227ba9` | `Row` | `E**(-1/2) in nabla` | `(1 - nabla)**(1/2) = 1 - (1/2)*nabla - (1/8)*nabla**2 - (1/16)*nabla**3 - (5/128)*nabla**4 - (7/256)*nabla**5 - (21/1024)*nabla**6 + ...` |
| 276 | `95bfa466` | `Row` | `E**(3/2) in nabla` | `(1 - nabla)**(-3/2) = 1 + (3/2)*nabla + (15/8)*nabla**2 + (35/16)*nabla**3 + (315/128)*nabla**4 + (693/256)*nabla**5 + (3003/1024)*nabla**6 + ...` |
| 277 | `aa19e714` | `Row` | `delta in Delta` | `delta = Delta*(1 + Delta)**(-1/2) = Delta - (1/2)*Delta**2 + (3/8)*Delta**3 - (5/16)*Delta**4 + (35/128)*Delta**5 - (63/256)*Delta**6 + (231/1024)*Delta**7 + ...` |
| 278 | `37b45fca` | `Row` | `mu in Delta` | `mu = (1 + Delta/2)*(1 + Delta)**(-1/2) = 1 + (1/8)*Delta**2 - (1/8)*Delta**3 + (15/128)*Delta**4 - (7/64)*Delta**5 + (105/1024)*Delta**6 - (99/1024)*Delta**7 + ...` |
| 279 | `18ac9150` | `Row` | `delta in nabla` | `delta = nabla*(1 - nabla)**(-1/2) = nabla + (1/2)*nabla**2 + (3/8)*nabla**3 + (5/16)*nabla**4 + (35/128)*nabla**5 + (63/256)*nabla**6 + (231/1024)*nabla**7 + ...` |
| 280 | `209d637c` | `Row` | `Delta in nabla and nabla in Delta` | `Delta = nabla/(1 - nabla) = nabla + nabla**2 + nabla**3 + ...; nabla = Delta/(1 + Delta) = Delta - Delta**2 + Delta**3 - ...` |
| 281 | `6fb005e8` | `Row` | `Delta**2 in nabla` | `nabla**2 (1 - nabla)**(-2) = nabla**2 + 2*nabla**3 + 3*nabla**4 + 4*nabla**5 + 5*nabla**6 + 6*nabla**7 + ...` |
| 282 | `7ad33099` | `Row` | `Delta**3 in nabla` | `nabla**3 (1 - nabla)**(-3) = nabla**3 + 3*nabla**4 + 6*nabla**5 + 10*nabla**6 + 15*nabla**7 + 21*nabla**8 + ...` |
| 283 | `30cb37d6` | `Row` | `Delta**4 in nabla` | `nabla**4 (1 - nabla)**(-4) = nabla**4 + 4*nabla**5 + 10*nabla**6 + 20*nabla**7 + 35*nabla**8 + 56*nabla**9 + ...` |
| 284 | `fd67e38f` | `Row` | `Delta**5 in nabla` | `nabla**5 (1 - nabla)**(-5) = nabla**5 + 5*nabla**6 + 15*nabla**7 + 35*nabla**8 + 70*nabla**9 + 126*nabla**10 + ...` |


#### P02.C06 Difference Polynomials of Powers (h = 1)  (leaves 285..336, 52 leaves)

| ord | key | kind | expression | polynomial (for step h replace x by x/h and multiply by h**k) |
|---:|:---|:---|:---|:---|
| | | | **Forward difference Delta x**k** | |
| 285 | `28bc7afb` | `Row` | `Delta x**2` | `2*x + 1` |
| 286 | `27bc7968` | `Row` | `Delta x**3` | `3*x**2 + 3*x + 1` |
| 287 | `2ebc846d` | `Row` | `Delta x**4` | `4*x**3 + 6*x**2 + 4*x + 1` |
| 288 | `2dbc82da` | `Row` | `Delta x**5` | `5*x**4 + 10*x**3 + 10*x**2 + 5*x + 1` |
| 289 | `2cbc8147` | `Row` | `Delta x**6` | `6*x**5 + 15*x**4 + 20*x**3 + 15*x**2 + 6*x + 1` |
| 290 | `2bbc7fb4` | `Row` | `Delta x**7` | `7*x**6 + 21*x**5 + 35*x**4 + 35*x**3 + 21*x**2 + 7*x + 1` |
| 291 | `22bc7189` | `Row` | `Delta x**8` | `8*x**7 + 28*x**6 + 56*x**5 + 70*x**4 + 56*x**3 + 28*x**2 + 8*x + 1` |
| 292 | `21bc6ff6` | `Row` | `Delta x**9` | `9*x**8 + 36*x**7 + 84*x**6 + 126*x**5 + 126*x**4 + 84*x**3 + 36*x**2 + 9*x + 1` |
| 293 | `71b85f1a` | `Row` | `Delta x**10` | `10*x**9 + 45*x**8 + 120*x**7 + 210*x**6 + 252*x**5 + 210*x**4 + 120*x**3 + 45*x**2 + 10*x + 1` |
| | | | **Backward difference nabla x**k** | |
| 294 | `fbf95397` | `Row` | `nabla x**2` | `2*x - 1` |
| 295 | `faf95204` | `Row` | `nabla x**3` | `3*x**2 - 3*x + 1` |
| 296 | `f9f95071` | `Row` | `nabla x**4` | `4*x**3 - 6*x**2 + 4*x - 1` |
| 297 | `f8f94ede` | `Row` | `nabla x**5` | `5*x**4 - 10*x**3 + 10*x**2 - 5*x + 1` |
| 298 | `f7f94d4b` | `Row` | `nabla x**6` | `6*x**5 - 15*x**4 + 20*x**3 - 15*x**2 + 6*x - 1` |
| 299 | `f6f94bb8` | `Row` | `nabla x**7` | `7*x**6 - 21*x**5 + 35*x**4 - 35*x**3 + 21*x**2 - 7*x + 1` |
| 300 | `f5f94a25` | `Row` | `nabla x**8` | `8*x**7 - 28*x**6 + 56*x**5 - 70*x**4 + 56*x**3 - 28*x**2 + 8*x - 1` |
| | | | **Second central difference delta**2 x**k** | |
| 301 | `40e37a93` | `Row` | `delta**2 x**2` | `2` |
| 302 | `3fe37900` | `Row` | `delta**2 x**3` | `6*x` |
| 303 | `46e38405` | `Row` | `delta**2 x**4` | `12*x**2 + 2` |
| 304 | `45e38272` | `Row` | `delta**2 x**5` | `20*x**3 + 10*x` |
| 305 | `44e380df` | `Row` | `delta**2 x**6` | `30*x**4 + 30*x**2 + 2` |
| 306 | `43e37f4c` | `Row` | `delta**2 x**7` | `42*x**5 + 70*x**3 + 14*x` |
| 307 | `4ae38a51` | `Row` | `delta**2 x**8` | `56*x**6 + 140*x**4 + 56*x**2 + 2` |
| 308 | `49e388be` | `Row` | `delta**2 x**9` | `72*x**7 + 252*x**5 + 168*x**3 + 18*x` |
| 309 | `cf1c56a2` | `Row` | `delta**2 x**10` | `90*x**8 + 420*x**6 + 420*x**4 + 90*x**2 + 2` |
| | | | **Third central difference delta**3 x**k** | |
| 310 | `93a1f517` | `Row` | `delta**3 x**3` | `6` |
| 311 | `90a1f05e` | `Row` | `delta**3 x**4` | `24*x` |
| 312 | `91a1f1f1` | `Row` | `delta**3 x**5` | `60*x**2 + 15` |
| 313 | `8ea1ed38` | `Row` | `delta**3 x**6` | `120*x**3 + 90*x` |
| 314 | `8fa1eecb` | `Row` | `delta**3 x**7` | `210*x**4 + 315*x**2 + 273/8` |
| 315 | `8ca1ea12` | `Row` | `delta**3 x**8` | `336*x**5 + 840*x**3 + 273*x` |
| | | | **Fourth central difference delta**4 x**k** | |
| 316 | `60680763` | `Row` | `delta**4 x**4` | `24` |
| 317 | `5f6805d0` | `Row` | `delta**4 x**5` | `120*x` |
| 318 | `62680a89` | `Row` | `delta**4 x**6` | `360*x**2 + 120` |
| 319 | `616808f6` | `Row` | `delta**4 x**7` | `840*x**3 + 840*x` |
| 320 | `6c681a47` | `Row` | `delta**4 x**8` | `1680*x**4 + 3360*x**2 + 504` |
| 321 | `6b6818b4` | `Row` | `delta**4 x**9` | `3024*x**5 + 10080*x**3 + 4536*x` |
| 322 | `a8cb2944` | `Row` | `delta**4 x**10` | `5040*x**6 + 25200*x**4 + 22680*x**2 + 2040` |
| | | | **Average mu x**k** | |
| 323 | `61ac07cd` | `Row` | `mu x**2` | `x**2 + 1/4` |
| 324 | `60ac063a` | `Row` | `mu x**3` | `x**3 + (3/4)*x` |
| 325 | `5babfe5b` | `Row` | `mu x**4` | `x**4 + (3/2)*x**2 + 1/16` |
| 326 | `5aabfcc8` | `Row` | `mu x**5` | `x**5 + (5/2)*x**3 + (5/16)*x` |
| 327 | `5dac0181` | `Row` | `mu x**6` | `x**6 + (15/4)*x**4 + (15/16)*x**2 + 1/64` |
| 328 | `5cabffee` | `Row` | `mu x**7` | `x**7 + (21/4)*x**5 + (35/16)*x**3 + (7/64)*x` |
| 329 | `57abf80f` | `Row` | `mu x**8` | `x**8 + 7*x**6 + (35/8)*x**4 + (7/16)*x**2 + 1/256` |
| | | | **Odd central combination mu*delta x**k = (f(x+1) - f(x-1))/2** | |
| 330 | `168fb835` | `Row` | `mu*delta x**2` | `2*x` |
| 331 | `158fb6a2` | `Row` | `mu*delta x**3` | `3*x**2 + 1` |
| 332 | `108faec3` | `Row` | `mu*delta x**4` | `4*x**3 + 4*x` |
| 333 | `0f8fad30` | `Row` | `mu*delta x**5` | `5*x**4 + 10*x**2 + 1` |
| 334 | `128fb1e9` | `Row` | `mu*delta x**6` | `6*x**5 + 20*x**3 + 6*x` |
| 335 | `118fb056` | `Row` | `mu*delta x**7` | `7*x**6 + 35*x**4 + 21*x**2 + 1` |
| 336 | `1c8fc1a7` | `Row` | `mu*delta x**8` | `8*x**7 + 56*x**5 + 56*x**3 + 8*x` |


#### P02.C07 Newton-Cotes and Open Rules from Newton Interpolation  (leaves 337..353, 17 leaves)

| ord | key | kind | expression | weights, exactness and error (h = node spacing) |
|---:|:---|:---|:---|:---|
| | | | **Closed Newton-Cotes rules (n intervals, integral(x_0..x_n) f = h sum_j w_j f_j + E)** | |
| 337 | `177f6a4f` | `Row` | `closed n = 1` | `w = (1/2)*[1, 1]; exact for degree <= 1; E = -1/12 * h**3 * f**(2)(xi)` |
| 338 | `187f6be2` | `Row` | `closed n = 2` | `w = (1/3)*[1, 4, 1]; exact for degree <= 3; E = -1/90 * h**5 * f**(4)(xi)` |
| 339 | `197f6d75` | `Row` | `closed n = 3` | `w = (1/8)*[3, 9, 9, 3]; exact for degree <= 3; E = -3/80 * h**5 * f**(4)(xi)` |
| 340 | `127f6270` | `Row` | `closed n = 4` | `w = (1/45)*[14, 64, 24, 64, 14]; exact for degree <= 5; E = -8/945 * h**7 * f**(6)(xi)` |
| 341 | `137f6403` | `Row` | `closed n = 5` | `w = (1/288)*[95, 375, 250, 250, 375, 95]; exact for degree <= 5; E = -275/12096 * h**7 * f**(6)(xi)` |
| 342 | `147f6596` | `Row` | `closed n = 6` | `w = (1/140)*[41, 216, 27, 272, 27, 216, 41]; exact for degree <= 7; E = -9/1400 * h**9 * f**(8)(xi)` |
| 343 | `157f6729` | `Row` | `closed n = 7` | `w = (1/17280)*[5257, 25039, 9261, 20923, 20923, 9261, 25039, 5257]; exact for degree <= 7; E = -8183/518400 * h**9 * f**(8)(xi)` |
| 344 | `1e7f7554` | `Row` | `closed n = 8` | `w = (1/14175)*[3956, 23552, -3712, 41984, -18160, 41984, -3712, 23552, 3956]; exact for degree <= 9; E = -2368/467775 * h**11 * f**(10)(xi)` |
| 345 | `1f7f76e7` | `Row` | `closed n = 9` | `w = (1/89600)*[25713, 141669, 9720, 174096, 52002, 52002, 174096, 9720, 141669, 25713]; exact for degree <= 9; E = -4671/394240 * h**11 * f**(10)(xi)` |
| 346 | `7c94a5ed` | `Row` | `closed n = 10` | `w = (1/299376)*[80335, 531500, -242625, 1362000, -1302750, 2136840, -1302750, 1362000, -242625, 531500, 80335]; exact for degree <= 11; E = -673175/163459296 * h**13 * f**(12)(xi)` |
| | | | **Open Newton-Cotes rules (interior nodes x_1..x_(n-1) of n intervals)** | |
| 347 | `17581b2d` | `Row` | `open n = 2 (1 nodes)` | `w = (1/1)*[2]; exact for degree <= 1; E = 1/3 * h**3 * f**(2)(xi)` |
| 348 | `e089b3b3` | `Row` | `open n = 3 (2 nodes)` | `w = (1/2)*[3, 3]; exact for degree <= 1; E = 3/4 * h**3 * f**(2)(xi)` |
| 349 | `bdbc4269` | `Row` | `open n = 4 (3 nodes)` | `w = (1/3)*[8, -4, 8]; exact for degree <= 3; E = 14/45 * h**5 * f**(4)(xi)` |
| 350 | `ad4dc723` | `Row` | `open n = 5 (4 nodes)` | `w = (1/24)*[55, 5, 5, 55]; exact for degree <= 3; E = 95/144 * h**5 * f**(4)(xi)` |
| 351 | `7122e74d` | `Row` | `open n = 6 (5 nodes)` | `w = (1/10)*[33, -42, 78, -42, 33]; exact for degree <= 5; E = 41/140 * h**7 * f**(6)(xi)` |
| 352 | `1fd67303` | `Row` | `open n = 7 (6 nodes)` | `w = (1/1440)*[4277, -3171, 3934, 3934, -3171, 4277]; exact for degree <= 5; E = 5257/8640 * h**7 * f**(6)(xi)` |
| 353 | `263633e1` | `Row` | `open n = 8 (7 nodes)` | `w = (1/945)*[3680, -7632, 17568, -19672, 17568, -7632, 3680]; exact for degree <= 7; E = 3956/14175 * h**9 * f**(8)(xi)` |


#### P02.C08 Linear Multistep Coefficients from Difference Operators  (leaves 354..376, 23 leaves)

| ord | key | kind | expression | coefficients (y_(n+1) in terms of past values; h step) and local error constant |
|---:|:---|:---|:---|:---|
| | | | **Adams-Bashforth (explicit): y_(n+1) = y_n + h sum_(j=0..p-1) b_j f_(n-j)** | |
| 354 | `b4371be7` | `Row` | `AB1 (order 1)` | `b = [1] (b_0 multiplies f_n); local truncation error (exact minus method) 1/2*h**2*y**(2)` |
| 355 | `3c285815` | `Row` | `AB2 (order 2)` | `b = [3/2, -1/2] (b_0 multiplies f_n); local truncation error (exact minus method) 5/12*h**3*y**(3)` |
| 356 | `36ef5983` | `Row` | `AB3 (order 3)` | `b = [23/12, -4/3, 5/12] (b_0 multiplies f_n); local truncation error (exact minus method) 3/8*h**4*y**(4)` |
| 357 | `031a5ee5` | `Row` | `AB4 (order 4)` | `b = [55/24, -59/24, 37/24, -3/8] (b_0 multiplies f_n); local truncation error (exact minus method) 251/720*h**5*y**(5)` |
| 358 | `72a603ff` | `Row` | `AB5 (order 5)` | `b = [1901/720, -1387/360, 109/30, -637/360, 251/720] (b_0 multiplies f_n); local truncation error (exact minus method) 95/288*h**6*y**(6)` |
| 359 | `3f04eec5` | `Row` | `AB6 (order 6)` | `b = [4277/1440, -2641/480, 4991/720, -3649/720, 959/480, -95/288] (b_0 multiplies f_n); local truncation error (exact minus method) 19087/60480*h**7*y**(7)` |
| 360 | `ac0cbcb3` | `Row` | `AB7 (order 7)` | `b = [198721/60480, -18637/2520, 235183/20160, -10754/945, 135713/20160, -5603/2520, 19087/60480] (b_0 multiplies f_n); local truncation error (exact minus method) 5257/17280*h**8*y**(8)` |
| 361 | `0a0f2cf5` | `Row` | `AB8 (order 8)` | `b = [16083/4480, -1152169/120960, 242653/13440, -296053/13440, 2102243/120960, -115747/13440, 32863/13440, -5257/17280] (b_0 multiplies f_n); local truncation error (exact minus method) 1070017/3628800*h**9*y**(9)` |
| | | | **Adams-Moulton (implicit): y_(n+1) = y_n + h sum_(j=0..p-1) b_j f_(n+1-j)** | |
| 362 | `a5b63ea0` | `Row` | `AM1 (order 1)` | `b = [1] (b_0 multiplies f_(n+1)); local truncation error (exact minus method) -1/2*h**2*y**(2)` |
| 363 | `c46a312e` | `Row` | `AM2 (order 2)` | `b = [1/2, 1/2] (b_0 multiplies f_(n+1)); local truncation error (exact minus method) -1/12*h**3*y**(3)` |
| 364 | `bb13f450` | `Row` | `AM3 (order 3)` | `b = [5/12, 2/3, -1/12] (b_0 multiplies f_(n+1)); local truncation error (exact minus method) -1/24*h**4*y**(4)` |
| 365 | `79e1dfca` | `Row` | `AM4 (order 4)` | `b = [3/8, 19/24, -5/24, 1/24] (b_0 multiplies f_(n+1)); local truncation error (exact minus method) -19/720*h**5*y**(5)` |
| 366 | `32c99020` | `Row` | `AM5 (order 5)` | `b = [251/720, 323/360, -11/30, 53/360, -19/720] (b_0 multiplies f_(n+1)); local truncation error (exact minus method) -3/160*h**6*y**(6)` |
| 367 | `ab3e161e` | `Row` | `AM6 (order 6)` | `b = [95/288, 1427/1440, -133/240, 241/720, -173/1440, 3/160] (b_0 multiplies f_(n+1)); local truncation error (exact minus method) -863/60480*h**7*y**(7)` |
| 368 | `15df5f60` | `Row` | `AM7 (order 7)` | `b = [19087/60480, 2713/2520, -15487/20160, 586/945, -6737/20160, 263/2520, -863/60480] (b_0 multiplies f_(n+1)); local truncation error (exact minus method) -275/24192*h**8*y**(8)` |
| 369 | `df426162` | `Row` | `AM8 (order 8)` | `b = [5257/17280, 139849/120960, -4511/4480, 123133/120960, -88547/120960, 1537/4480, -11351/120960, 275/24192] (b_0 multiplies f_(n+1)); local truncation error (exact minus method) -33953/3628800*h**9*y**(9)` |
| | | | **Backward differentiation formulas: sum_(j=0..k) a_j y_(n+1-j) = h f_(n+1)** | |
| 370 | `7f45f60c` | `Row` | `BDF1 (order 1)` | `a = [1, -1] (a_0 multiplies y_(n+1)); derivative error (approximation minus exact y'(t_(n+1))) -1/2*h**2*y**(2); A(alpha)-stability angle (computed) 90 degrees (A-stable)` |
| 371 | `38386d0a` | `Row` | `BDF2 (order 2)` | `a = [3/2, -2, 1/2] (a_0 multiplies y_(n+1)); derivative error (approximation minus exact y'(t_(n+1))) -1/3*h**3*y**(3); A(alpha)-stability angle (computed) 90 degrees (A-stable)` |
| 372 | `3b314f6c` | `Row` | `BDF3 (order 3)` | `a = [11/6, -3, 3/2, -1/3] (a_0 multiplies y_(n+1)); derivative error (approximation minus exact y'(t_(n+1))) -1/4*h**4*y**(4); A(alpha)-stability angle (computed) 86.03 degrees` |
| 373 | `304f2b56` | `Row` | `BDF4 (order 4)` | `a = [25/12, -4, 3, -4/3, 1/4] (a_0 multiplies y_(n+1)); derivative error (approximation minus exact y'(t_(n+1))) -1/5*h**5*y**(5); A(alpha)-stability angle (computed) 73.35 degrees` |
| 374 | `39e2f42c` | `Row` | `BDF5 (order 5)` | `a = [137/60, -5, 5, -10/3, 5/4, -1/5] (a_0 multiplies y_(n+1)); derivative error (approximation minus exact y'(t_(n+1))) -1/6*h**6*y**(6); A(alpha)-stability angle (computed) 51.84 degrees` |
| 375 | `431bd35a` | `Row` | `BDF6 (order 6)` | `a = [49/20, -6, 15/2, -20/3, 15/4, -6/5, 1/6] (a_0 multiplies y_(n+1)); derivative error (approximation minus exact y'(t_(n+1))) -1/7*h**7*y**(7); A(alpha)-stability angle (computed) 17.84 degrees` |
| 376 | `b853ef3c` | `Row` | `BDF7 (order 7)` | `a = [363/140, -7, 21/2, -35/3, 35/4, -21/5, 7/6, -1/7]; derivative error -1/8*h**8*y**(8); zero-unstable (not convergent) for k >= 7` |


#### P02.C09 Binomial, Stirling and Eulerian Identities from Differences  (leaves 377..387, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 377 | `9c3f69ba` | `Rule` | `Fubini Numbers` | `a(n) = sum_k k! S(n,k) = 1, 1, 3, 13, 75, 541, 4683, 47293 (ordered set partitions, n = 0..7); a(n) = sum_(k) Delta**k x**n at 0 (sum of all Newton coefficients of x**n)` |
| 378 | `6d92b06a` | `Rule` | `Alternating Fubini Sum` | `sum_(k=0..n) (-1)**k k! S(n,k) = (-1)**n (evaluates the Newton series of x**n at x = -1)` |
| 379 | `ae078468` | `Rule` | `Stirling Convolution Recurrences` | `S(n+1,k+1) = sum_(j=0..n) C(n,j) S(j,k); c(n+1,k+1) = sum_(j=0..n) (n!/j!) c(j,k) (unsigned first kind)` |
| 380 | `1b6069e6` | `Rule` | `Bell Recurrence` | `B_(n+1) = sum_(k=0..n) C(n,k) B_k (the binomial transform of the Bell sequence is the shifted Bell sequence)` |
| 381 | `87d85d5f` | `Rule` | `Spivey Formula` | `B_(n+m) = sum_(k=0..n) sum_(j=0..m) j**(n-k) S(m,j) C(n,k) B_k` |
| 382 | `db84f042` | `Rule` | `Touchard Congruence` | `B_(p+n) = B_n + B_(n+1) (mod p) for prime p, n >= 0 (a congruence of the shift form (E**p - E - 1) B = 0 mod p)` |
| 383 | `754d1123` | `Rule` | `Hockey Stick (Antidifference of Binomials)` | `sum_(k=m..n) C(k,m) = C(n+1,m+1), i.e. Sigma C(x,m) = C(x,m+1); iterated: Delta**(-j) C(x,m) = C(x,m+j)` |
| 384 | `525d1298` | `Rule` | `Alternating Sum of nth Powers` | `sum_(k=0..n) (-1)**k C(n,k) (x + k)**n = (-1)**n n! for every x (Delta**n x**n = n!); sum_(k=0..n) (-1)**k C(n,k) (x + k)**m = 0 for m < n` |
| 385 | `c07996ac` | `Rule` | `Eulerian Numbers` | `A(n,k) = sum_(j=0..k+1) (-1)**j C(n+1,j) (k+1-j)**n counts permutations of n with k descents (0 <= k <= n-1); A(n,k) = A(n,n-1-k); sum_k A(n,k) = n!; recurrence A(n,k) = (k+1) A(n-1,k) + (n-k) A(n-1,k-1)` |
| 386 | `0f6a758c` | `Rule` | `Worpitzky Identity` | `x**n = sum_(k=0..n-1) A(n,k) C(x + k, n) for n >= 1 (expansion of x**n in the basis of shifted binomials; coefficients are the Eulerian numbers)` |
| 387 | `2831bf8a` | `Rule` | `Eulerian Generating Function` | `sum_(m>=0) (m+1)**n t**m = sum_(k=0..n-1) A(n,k) t**k/(1 - t)**(n+1) (\|t\| < 1, n >= 1)` |


#### P02.C10 Eulerian Number Triangle  (leaves 388..397, 10 leaves)

| ord | key | kind | expression | A(n,0), A(n,1), ..., A(n,n-1) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 388 | `340ca71c` | `Row` | `1` | `1` |
| 389 | `370cabd5` | `Row` | `2` | `1, 1` |
| 390 | `360caa42` | `Row` | `3` | `1, 4, 1` |
| 391 | `310ca263` | `Row` | `4` | `1, 11, 11, 1` |
| 392 | `300ca0d0` | `Row` | `5` | `1, 26, 66, 26, 1` |
| 393 | `330ca589` | `Row` | `6` | `1, 57, 302, 302, 57, 1` |
| 394 | `320ca3f6` | `Row` | `7` | `1, 120, 1191, 2416, 1191, 120, 1` |
| 395 | `3d0cb547` | `Row` | `8` | `1, 247, 4293, 15619, 15619, 4293, 247, 1` |
| 396 | `3c0cb3b4` | `Row` | `9` | `1, 502, 14608, 88234, 156190, 88234, 14608, 502, 1` |
| 397 | `1beb2a44` | `Row` | `10` | `1, 1013, 47840, 455192, 1310354, 1310354, 455192, 47840, 1013, 1` |


### Part P03 — INTERPOLATION FORMULAS AND DIVIDED DIFFERENCES  (leaves 398..512)


#### P03.C01 Interpolation Formulas on Equally Spaced Nodes  (leaves 398..412, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 398 | `d3be4466` | `Rule` | `Setting and Notation` | `nodes x_j = x_0 + j*h, f_j = f(x_j), interpolation point x = x_0 + p*h (p real, the fractional index); Delta**k f_j, nabla**k f_j, delta**k f_j denote tabulated differences; every formula below is the unique interpolation polynomial through its stated node set (so a formula truncated after term k reproduces polynomials of degree <= number of nodes - 1 exactly)` |
| 399 | `34b70007` | `Rule` | `Newton Forward Formula` | `f(x_0 + p*h) = sum_(k=0..n) C(p,k) Delta**k f_0 + R_n, R_n = h**(n+1) * p(p-1)...(p-n)/(n+1)! * f**(n+1)(xi) (xi in the hull of x_0..x_n and x); nodes x_0..x_n` |
| 400 | `9935c307` | `Rule` | `Newton Backward Formula` | `f(x_n + p*h) = sum_(k=0..n) C(p+k-1,k) nabla**k f_n + R_n, C(p+k-1,k) = p(p+1)...(p+k-1)/k!, R_n = h**(n+1) * p(p+1)...(p+n)/(n+1)! * f**(n+1)(xi); nodes x_0..x_n (usually p <= 0 near the end of the table)` |
| 401 | `78c7ceb3` | `Rule` | `Gauss Forward Formula` | `f_p = f_0 + C(p,1) Delta f_0 + C(p,2) Delta**2 f_(-1) + C(p+1,3) Delta**3 f_(-1) + C(p+1,4) Delta**4 f_(-2) + C(p+2,5) Delta**5 f_(-2) + ... (general term C(p + floor((k-1)/2), k) Delta**k f_(-floor(k/2))); nodes added in the order 0, 1, -1, 2, -2, ...` |
| 402 | `7974a59b` | `Rule` | `Gauss Backward Formula` | `f_p = f_0 + C(p,1) Delta f_(-1) + C(p+1,2) Delta**2 f_(-1) + C(p+1,3) Delta**3 f_(-2) + C(p+2,4) Delta**4 f_(-2) + C(p+2,5) Delta**5 f_(-3) + ... (general term C(p + floor(k/2), k) Delta**k f_(-ceil(k/2))); nodes added in the order 0, -1, 1, -2, 2, ...` |
| 403 | `0214aec1` | `Rule` | `Stirling Formula` | `f_p = f_0 + p*mu*delta f_0 + (p**2/2!)*delta**2 f_0 + (p(p**2-1)/3!)*mu*delta**3 f_0 + (p**2(p**2-1)/4!)*delta**4 f_0 + (p(p**2-1)(p**2-4)/5!)*mu*delta**5 f_0 + ...; arithmetic mean of Gauss forward and backward; truncated after delta**(2m) it interpolates the 2m+1 nodes x_(-m)..x_m; best for \|p\| <= 1/4 (coefficients smallest)` |
| 404 | `59752957` | `Rule` | `Bessel Formula` | `f_p = mu f_(1/2) + (p - 1/2) delta f_(1/2) + (p(p-1)/2!) mu*delta**2 f_(1/2) + ((p-1/2)p(p-1)/3!) delta**3 f_(1/2) + ((p+1)p(p-1)(p-2)/4!) mu*delta**4 f_(1/2) + ((p-1/2)(p+1)p(p-1)(p-2)/5!) delta**5 f_(1/2) + ...; here mu f_(1/2) = (f_0 + f_1)/2; truncated after delta**(2m+1) it interpolates x_(-m)..x_(m+1); best for 1/4 <= p <= 3/4; at p = 1/2 all odd-difference terms vanish, giving the midpoint formula f_(1/2) = mu f_(1/2) - (1/8) mu*delta**2 f_(1/2) + (3/128) mu*delta**4 f_(1/2) - ...` |
| 405 | `8c100262` | `Rule` | `Everett Formula` | `f_p = q f_0 + p f_1 + C(q+1,3) delta**2 f_0 + C(p+1,3) delta**2 f_1 + C(q+2,5) delta**4 f_0 + C(p+2,5) delta**4 f_1 + ... with q = 1 - p; general term E_(2m)(q) delta**(2m) f_0 + F_(2m)(p) delta**(2m) f_1, E_(2m)(q) = C(q+m,2m+1), F_(2m)(p) = C(p+m,2m+1); uses only even differences (Bessel with odd terms eliminated); truncated after delta**(2m) it interpolates x_(-m)..x_(m+1)` |
| 406 | `a84dfaa3` | `Rule` | `Laplace-Everett Formula` | `name for the Everett formula in the Laplace form f_p = q f_0 + p f_1 + sum_(m>=1) [C(q+m,2m+1) delta**(2m) f_0 + C(p+m,2m+1) delta**(2m) f_1]; it is the two-point (linear) interpolation in p corrected by even central differences, and is used in tables that tabulate only delta**2, delta**4 (Comrie throwback uses a modified second difference to absorb delta**4)` |
| 407 | `9281d036` | `Rule` | `Everett from Bessel` | `Everett is obtained from Bessel by substituting delta**(2m+1) f_(1/2) = delta**(2m) f_1 - delta**(2m) f_0 and collecting even differences at each end; the two formulas agree identically (same nodes, same polynomial)` |
| 408 | `c7b57fe2` | `Rule` | `Interpolation Error for Central Formulas` | `if the formula is exact on node set S = {x_j}, error = f**(\|S\|)(xi)/\|S\|! * prod_(j in S) (x - x_j); for p fixed the product is smallest at the centre of S, which is why Stirling is used near p = 0, Bessel near p = 1/2` |
| 409 | `4853e53e` | `Rule` | `Which Formula Where (selection rule)` | `Newton forward for x near the start of the table (p small and positive, needs differences at x_0); Newton backward for x near the end; Gauss forward/backward and Stirling for x in the middle with -1/4 <= p <= 1/4; Bessel for 1/4 <= p <= 3/4; Everett when only even differences are tabulated; always at the cost of needing 2m or 2m+1 neighbouring nodes` |
| 410 | `c2147cd6` | `Rule` | `Derivative from Stirling and Bessel Series` | `f'(x_0) = (1/h)*(mu*delta f_0 - (1/6) mu*delta**3 f_0 + (1/30) mu*delta**5 f_0 - ...); f'(x_(1/2)) = (1/h)*(delta f_(1/2) - (1/24) delta**3 f_(1/2) + (3/640) delta**5 f_(1/2) - ...) (the central derivative series of the operator chapter, obtained by differentiating the Stirling and Bessel formulas at p = 0 and p = 1/2)` |
| 411 | `30d721b3` | `Rule` | `Inverse Interpolation` | `given y = f(x) between tabulated values, solve for p from a truncated Newton/Everett formula by fixed-point iteration p_(m+1) = (y - f_0 - sum_(k>=2) C(p_m,k) Delta**k f_0)/Delta f_0 (converges when \|Delta**2 f / Delta f\| is small), or interpolate x as a function of y by Lagrange/divided differences on the pairs (f_j, x_j) when f is monotone` |
| 412 | `abf7044c` | `Rule` | `Aitken-Neville Scheme` | `P_(i..i+k)(x) = ((x - x_i) P_(i+1..i+k)(x) - (x - x_(i+k)) P_(i..i+k-1)(x))/(x_(i+k) - x_i); builds the value of the interpolating polynomial at a single x in O(n**2) flops without forming coefficients; Neville is the same recursion tabulated by rows` |


#### P03.C02 Interpolation Coefficient Polynomials in p  (leaves 413..458, 46 leaves)

| ord | key | kind | expression | expanded polynomial in p (multiplying the stated difference) |
|---:|:---|:---|:---|:---|
| | | | **Newton forward coefficients C(p,k)** | |
| 413 | `334ea41b` | `Row` | `C(p,2)` | `(1/2)*p**2 - (1/2)*p` |
| 414 | `9751801e` | `Row` | `C(p,3)` | `(1/6)*p**3 - (1/2)*p**2 + (1/3)*p` |
| 415 | `175d8291` | `Row` | `C(p,4)` | `(1/24)*p**4 - (1/4)*p**3 + (11/24)*p**2 - (1/4)*p` |
| 416 | `3b5ff9d4` | `Row` | `C(p,5)` | `(1/120)*p**5 - (1/12)*p**4 + (7/24)*p**3 - (5/12)*p**2 + (1/5)*p` |
| 417 | `bb58748f` | `Row` | `C(p,6)` | `(1/720)*p**6 - (1/48)*p**5 + (17/144)*p**4 - (5/16)*p**3 + (137/360)*p**2 - (1/6)*p` |
| 418 | `1f5b5092` | `Row` | `C(p,7)` | `(1/5040)*p**7 - (1/240)*p**6 + (5/144)*p**5 - (7/48)*p**4 + (29/90)*p**3 - (7/20)*p**2 + (1/7)*p` |
| | | | **Newton backward coefficients C(p+k-1,k)** | |
| 419 | `0bf5ee47` | `Row` | `C(p+1,2)` | `(1/2)*p**2 + (1/2)*p` |
| 420 | `955587f9` | `Row` | `C(p+2,3)` | `(1/6)*p**3 + (1/2)*p**2 + (1/3)*p` |
| 421 | `102b9b4b` | `Row` | `C(p+3,4)` | `(1/24)*p**4 + (1/4)*p**3 + (11/24)*p**2 + (1/4)*p` |
| 422 | `443cfa19` | `Row` | `C(p+4,5)` | `(1/120)*p**5 + (1/12)*p**4 + (7/24)*p**3 + (5/12)*p**2 + (1/5)*p` |
| 423 | `95934147` | `Row` | `C(p+5,6)` | `(1/720)*p**6 + (1/48)*p**5 + (17/144)*p**4 + (5/16)*p**3 + (137/360)*p**2 + (1/6)*p` |
| 424 | `47d16959` | `Row` | `C(p+6,7)` | `(1/5040)*p**7 + (1/240)*p**6 + (5/144)*p**5 + (7/48)*p**4 + (29/90)*p**3 + (7/20)*p**2 + (1/7)*p` |
| | | | **Gauss forward coefficients C(p+floor((k-1)/2),k)** | |
| 425 | `0b0a18c3` | `Row` | `k = 2: multiplies Delta**2 f_(-1)` | `(1/2)*x**2 - (1/2)*x` |
| 426 | `468fc5a5` | `Row` | `k = 3: multiplies Delta**3 f_(-1)` | `(1/6)*x**3 - (1/6)*x` |
| 427 | `49b23d48` | `Row` | `k = 4: multiplies Delta**4 f_(-2)` | `(1/24)*x**4 - (1/12)*x**3 - (1/24)*x**2 + (1/12)*x` |
| 428 | `00dccd9a` | `Row` | `k = 5: multiplies Delta**5 f_(-2)` | `(1/120)*x**5 - (1/24)*x**3 + (1/30)*x` |
| 429 | `acbd697d` | `Row` | `k = 6: multiplies Delta**6 f_(-3)` | `(1/720)*x**6 - (1/240)*x**5 - (1/144)*x**4 + (1/48)*x**3 + (1/180)*x**2 - (1/60)*x` |
| 430 | `c3391f7b` | `Row` | `k = 7: multiplies Delta**7 f_(-3)` | `(1/5040)*x**7 - (1/360)*x**5 + (7/720)*x**3 - (1/140)*x` |
| 431 | `66a93b22` | `Row` | `k = 8: multiplies Delta**8 f_(-4)` | `(1/40320)*x**8 - (1/10080)*x**7 - (1/2880)*x**6 + (1/720)*x**5 + (7/5760)*x**4 - (7/1440)*x**3 - (1/1120)*x**2 + (1/280)*x` |
| | | | **Gauss backward coefficients C(p+floor(k/2),k)** | |
| 432 | `0b0a18c3` | `Row` | `k = 2: multiplies Delta**2 f_(-1)` | `(1/2)*p**2 + (1/2)*p` |
| 433 | `de8ce356` | `Row` | `k = 3: multiplies Delta**3 f_(-2)` | `(1/6)*p**3 - (1/6)*p` |
| 434 | `49b23d48` | `Row` | `k = 4: multiplies Delta**4 f_(-2)` | `(1/24)*p**4 + (1/12)*p**3 - (1/24)*p**2 - (1/12)*p` |
| 435 | `dcda5657` | `Row` | `k = 5: multiplies Delta**5 f_(-3)` | `(1/120)*p**5 - (1/24)*p**3 + (1/30)*p` |
| 436 | `acbd697d` | `Row` | `k = 6: multiplies Delta**6 f_(-3)` | `(1/720)*p**6 + (1/240)*p**5 - (1/144)*p**4 - (1/48)*p**3 + (1/180)*p**2 + (1/60)*p` |
| 437 | `cb4a7534` | `Row` | `k = 7: multiplies Delta**7 f_(-4)` | `(1/5040)*p**7 - (1/360)*p**5 + (7/720)*p**3 - (1/140)*p` |
| 438 | `66a93b22` | `Row` | `k = 8: multiplies Delta**8 f_(-4)` | `(1/40320)*p**8 + (1/10080)*p**7 - (1/2880)*p**6 - (1/720)*p**5 + (7/5760)*p**4 + (7/1440)*p**3 - (1/1120)*p**2 - (1/280)*p` |
| | | | **Stirling coefficients** | |
| 439 | `9bc9d666` | `Row` | `k = 2: multiplies delta**2 f_0` | `(1/2)*p**2` |
| 440 | `1e70d5c0` | `Row` | `k = 3: multiplies mu*delta**3 f_0` | `(1/6)*p**3 - (1/6)*p` |
| 441 | `7d02f8a6` | `Row` | `k = 4: multiplies delta**4 f_0` | `(1/24)*p**4 - (1/24)*p**2` |
| 442 | `8258e49c` | `Row` | `k = 5: multiplies mu*delta**5 f_0` | `(1/120)*p**5 - (1/24)*p**3 + (1/30)*p` |
| 443 | `0d67678e` | `Row` | `k = 6: multiplies delta**6 f_0` | `(1/720)*p**6 - (1/144)*p**4 + (1/180)*p**2` |
| 444 | `b1651388` | `Row` | `k = 7: multiplies mu*delta**7 f_0` | `(1/5040)*p**7 - (1/360)*p**5 + (7/720)*p**3 - (1/140)*p` |
| 445 | `41bf070e` | `Row` | `k = 8: multiplies delta**8 f_0` | `(1/40320)*p**8 - (1/2880)*p**6 + (7/5760)*p**4 - (1/1120)*p**2` |
| | | | **Bessel coefficients** | |
| 446 | `c9c08e39` | `Row` | `k = 1: multiplies delta**1 f_(1/2)` | `p - 1/2` |
| 447 | `290a2471` | `Row` | `k = 2: multiplies mu*delta**2 f_(1/2)` | `(1/2)*p**2 - (1/2)*p` |
| 448 | `3f59e02d` | `Row` | `k = 3: multiplies delta**3 f_(1/2)` | `(1/6)*p**3 - (1/4)*p**2 + (1/12)*p` |
| 449 | `c20dad65` | `Row` | `k = 4: multiplies mu*delta**4 f_(1/2)` | `(1/24)*p**4 - (1/12)*p**3 - (1/24)*p**2 + (1/12)*p` |
| 450 | `7c818919` | `Row` | `k = 5: multiplies delta**5 f_(1/2)` | `(1/120)*p**5 - (1/48)*p**4 + (1/48)*p**2 - (1/120)*p` |
| 451 | `70d71ea9` | `Row` | `k = 6: multiplies mu*delta**6 f_(1/2)` | `(1/720)*p**6 - (1/240)*p**5 - (1/144)*p**4 + (1/48)*p**3 + (1/180)*p**2 - (1/60)*p` |
| 452 | `6fb79705` | `Row` | `k = 7: multiplies delta**7 f_(1/2)` | `(1/5040)*p**7 - (1/1440)*p**6 - (1/1440)*p**5 + (1/288)*p**4 - (1/1440)*p**3 - (1/360)*p**2 + (1/840)*p` |
| 453 | `8ccc62e5` | `Row` | `k = 8: multiplies mu*delta**8 f_(1/2)` | `(1/40320)*p**8 - (1/10080)*p**7 - (1/2880)*p**6 + (1/720)*p**5 + (7/5760)*p**4 - (7/1440)*p**3 - (1/1120)*p**2 + (1/280)*p` |
| | | | **Everett coefficients E_(2m)(q) = C(q+m,2m+1), F_(2m)(p) = C(p+m,2m+1)** | |
| 454 | `75a4d825` | `Row` | `m = 1: C(t+1,3), t = q or p, multiplies delta**2 f_0 (t = q) and delta**2 f_1 (t = p)` | `(1/6)*t**3 - (1/6)*t` |
| 455 | `7c2a23d3` | `Row` | `m = 2: C(t+2,5), t = q or p, multiplies delta**4 f_0 (t = q) and delta**4 f_1 (t = p)` | `(1/120)*t**5 - (1/24)*t**3 + (1/30)*t` |
| 456 | `f6ee35e5` | `Row` | `m = 3: C(t+3,7), t = q or p, multiplies delta**6 f_0 (t = q) and delta**6 f_1 (t = p)` | `(1/5040)*t**7 - (1/360)*t**5 + (7/720)*t**3 - (1/140)*t` |
| 457 | `13cbba9b` | `Row` | `m = 4: C(t+4,9), t = q or p, multiplies delta**8 f_0 (t = q) and delta**8 f_1 (t = p)` | `(1/362880)*t**9 - (1/12096)*t**7 + (13/17280)*t**5 - (41/18144)*t**3 + (1/630)*t` |
| 458 | `b71d9516` | `Row` | `m = 5: C(t+5,11), t = q or p, multiplies delta**10 f_0 (t = q) and delta**10 f_1 (t = p)` | `(1/39916800)*t**11 - (1/725760)*t**9 + (31/1209600)*t**7 - (139/725760)*t**5 + (479/907200)*t**3 - (1/2772)*t` |


#### P03.C03 Divided Differences  (leaves 459..495, 37 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 459 | `5970b0ca` | `Rule` | `Divided Difference Definition` | `f[x_0] = f(x_0); f[x_0,...,x_k] = (f[x_1,...,x_k] - f[x_0,...,x_(k-1)])/(x_k - x_0) for distinct nodes (the order of nodes is arbitrary by symmetry)` |
| 460 | `867a370e` | `Rule` | `Explicit Sum Formula` | `f[x_0,...,x_k] = sum_(j=0..k) f(x_j) / prod_(i != j) (x_j - x_i) = sum_j f(x_j)/omega'(x_j), omega(x) = prod_(i=0..k)(x - x_i); also the leading coefficient of the degree-k interpolating polynomial` |
| 461 | `1b2f8433` | `Rule` | `Symmetry` | `f[x_0,...,x_k] is a symmetric function of its k+1 arguments; it is also linear in f; f[x_0..x_k] = 0 for all nodes iff the k+1 values lie on a polynomial of degree < k` |
| 462 | `a7e19c4a` | `Rule` | `Newton Form of the Interpolating Polynomial` | `p_n(x) = sum_(k=0..n) f[x_0,...,x_k] prod_(i=0..k-1) (x - x_i); adding a node x_(n+1) adds only the term f[x_0..x_(n+1)] prod_(i<=n)(x - x_i) (incremental construction in O(n) work per node)` |
| 463 | `c46791a7` | `Rule` | `Interpolation Error in Divided Differences` | `f(x) - p_n(x) = f[x_0,...,x_n,x] prod_(i=0..n) (x - x_i) = f**(n+1)(xi)/(n+1)! prod_(i=0..n)(x - x_i), xi in the hull of x_0..x_n and x (f in C**(n+1))` |
| 464 | `5d06104b` | `Rule` | `Mean Value Theorem for Divided Differences` | `f[x_0,...,x_k] = f**(k)(xi)/k! for some xi in (min x_i, max x_i) when f in C**k; consequently f[x,...,x] (k+1 equal nodes) = f**(k)(x)/k! (confluent case, defines divided differences with repeated nodes)` |
| 465 | `46bfe670` | `Rule` | `Hermite-Genocchi Formula` | `f[x_0,...,x_k] = integral over the standard simplex {t_i >= 0, t_1 + ... + t_k <= 1} of f**(k)(t_0 x_0 + t_1 x_1 + ... + t_k x_k) dt_1...dt_k with t_0 = 1 - sum_(i>=1) t_i (f in C**k; valid also with repeated nodes; volume of the simplex 1/k!)` |
| 466 | `433ae354` | `Rule` | `Peano-Curry-Schoenberg Representation` | `f[x_0,...,x_k] = (1/k!) integral M(t \| x_0,...,x_k) f**(k)(t) dt with M the B-spline of order k (degree k-1) on the knots x_0..x_k, M >= 0, integral M = 1` |
| 467 | `003e311e` | `Rule` | `Leibniz Rule for Divided Differences` | `(f*g)[x_0,...,x_k] = sum_(j=0..k) f[x_0,...,x_j] * g[x_j,...,x_k] (Steffensen; the discrete analogue of the product rule)` |
| 468 | `ce841c76` | `Rule` | `Divided Differences of Monomials` | `x**n [x_0,...,x_k] = h_(n-k)(x_0,...,x_k) (complete homogeneous symmetric polynomial of degree n-k in the k+1 nodes) for n >= k, and 0 for n < k; in particular x**k [x_0..x_k] = 1` |
| 469 | `9932d9d1` | `Rule` | `Divided Difference of the Reciprocal` | `(1/x)[x_0,...,x_k] = (-1)**k / (x_0 x_1 ... x_k); more generally (1/(z - x))[x_0,...,x_k] = 1/prod_(i=0..k)(z - x_i) (the Cauchy kernel; basis of partial-fraction and Pade interpolation)` |
| 470 | `c843a749` | `Rule` | `Divided Differences of Exponentials` | `e**(a x) [x_0,...,x_k] = a**k e**(a x_0) * integral over the simplex of e**(a sum t_i (x_i - x_0)) dt (Hermite-Genocchi); for equispaced nodes x_j = x_0 + j*h: e**(a x)[x_0..x_k] = ((e**(a h) - 1)/h)**k e**(a x_0)/k!` |
| 471 | `30f7617a` | `Rule` | `Divided Differences and Equally Spaced Differences` | `for x_j = x_0 + j*h: f[x_0,...,x_k] = Delta**k f_0/(k! h**k) = nabla**k f_k/(k! h**k) = delta**k f_(k/2)/(k! h**k)` |
| 472 | `336f2878` | `Rule` | `Derivative Weights from Divided Differences` | `the unique weights w_j with sum_j w_j f(x_j) = f**(n-1)(x) for all polynomials of degree <= n-1 on n nodes are w_j = (n-1)!/prod_(i != j)(x_j - x_i), i.e. (n-1)! f[x_0..x_(n-1)] written out; the highest derivative available from n nodes (the weights chapter shows the same numbers from Fornberg's algorithm)` |
| 473 | `57c1bc7b` | `Rule` | `Divided Difference as Derivative of Interpolant` | `differentiating the Newton form: p_n'(x) = sum_(k=1..n) f[x_0..x_k] d/dx prod_(i<k)(x - x_i); in general p_n**(k)(x) = k! * p_n[x,...,x] with k+1 copies of x (confluent divided difference of the interpolating polynomial)` |
| 474 | `68fb9cd1` | `Rule` | `Partial Derivative Rule` | `partial/partial x_0 of f[x_0,...,x_k] = f[x_0,x_0,x_1,...,x_k] (differentiation with respect to a node adds that node once more)` |
| 475 | `4a6b3a8e` | `Rule` | `Divided Difference Table Algorithm` | `tabulate columns f[x_i], f[x_i,x_(i+1)], ..., in n(n+1)/2 divisions and n(n+1) subtractions; evaluation of the Newton form by nested (Horner-like) multiplication in n multiplications; Leja or increasing-distance ordering of the nodes stabilises the evaluation` |
| 476 | `755216b5` | `Rule` | `Divided Differences and Derivatives of Order k` | `k! f[x_0,...,x_k] approximates f**(k) with f**(k)(xi) = k! f[x_0..x_k] exactly for some xi in the hull, hence O(h) error for general nodes and O(h**2) error at the centroid of the nodes (e.g. symmetric three-point f''(x) ~ 2 f[x-h,x,x+h])` |
| 477 | `59e30d01` | `Rule` | `Hermite Interpolation (confluent Newton form)` | `for nodes z_0 <= z_1 <= ... with repetition equal to (m_i) the polynomial H(x) = sum_k f[z_0..z_k] prod_(i<k)(x - z_i) satisfies H**(r)(x_i) = f**(r)(x_i), r < m_i; with n distinct nodes each doubled: error f(x) - H(x) = f**(2n)(xi)/(2n)! prod_(i=1..n) (x - x_i)**2` |
| 478 | `37f1c201` | `Rule` | `Cubic Hermite Basis` | `on [x_0,x_1], h = x_1 - x_0, t = (x - x_0)/h: H(x) = h_00(t) f_0 + h*h_10(t) f_0' + h_01(t) f_1 + h*h_11(t) f_1' with h_00 = (1 + 2t)(1 - t)**2, h_10 = t(1 - t)**2, h_01 = t**2 (3 - 2t), h_11 = t**2 (t - 1); error f**(4)(xi)/4! (x - x_0)**2 (x - x_1)**2` |
| 479 | `2dd1ab59` | `Rule` | `Taylor Polynomial as Confluent Limit` | `all nodes equal to a: Newton form becomes sum_k f**(k)(a)/k! (x - a)**k (Taylor polynomial); with remainder f[a,...,a,x](x - a)**(n+1) = Taylor remainder in divided-difference form` |
| 480 | `bf22a209` | `Rule` | `Lagrange Basis Polynomials` | `l_j(x) = prod_(k != j) (x - x_k)/(x_j - x_k) = omega(x)/((x - x_j) omega'(x_j)); l_j(x_i) = delta_ij; interpolation p(x) = sum_j f_j l_j(x)` |
| 481 | `b7a6a560` | `Rule` | `Lagrange Basis Identities` | `sum_j l_j(x) = 1; sum_j l_j(x) x_j**m = x**m (m <= n); sum_j l_j(x) (x_j - x)**m = 0 for 1 <= m <= n (all Lagrange sums reproduce polynomials of degree <= n)` |
| 482 | `201a00b8` | `Rule` | `Barycentric Weights` | `w_j = 1/prod_(k != j)(x_j - x_k) = 1/omega'(x_j); first form p(x) = omega(x) sum_j (w_j/(x - x_j)) f_j; second form p(x) = (sum_j w_j f_j/(x - x_j)) / (sum_j w_j/(x - x_j)) (needs sum_j l_j = 1; O(n) per evaluation after O(n**2) setup; Higham: forward stable for nodes with small Lebesgue constant)` |
| 483 | `62e0e856` | `Rule` | `Barycentric Weights for Equispaced Nodes` | `x_j = x_0 + j*h (n+1 nodes): w_j proportional to (-1)**j C(n,j) (exact weights (-1)**(n-j) C(n,j)/(n! h**n)); weights vary by a factor ~2**n, which makes the barycentric formula ill-conditioned for large n on equispaced grids` |
| 484 | `a352fc75` | `Rule` | `Barycentric Weights for Chebyshev Points` | `first kind x_j = cos((2j+1)*pi/(2n+2)): w_j = (-1)**j sin((2j+1)*pi/(2n+2)); second kind (Chebyshev-Lobatto) x_j = cos(j*pi/n): w_j = (-1)**j * (1/2 for j = 0, n; 1 otherwise) up to a common factor` |
| 485 | `f829a6bb` | `Rule` | `Berrut Rational Interpolant` | `barycentric formula with w_j = (-1)**j has no real poles for any real node set and interpolates; rate O(h) for equispaced nodes (first Berrut interpolant)` |
| 486 | `f3cc350c` | `Rule` | `Floater-Hormann Weights (equispaced)` | `blended rational interpolant of degree d (0 <= d <= n): w_k = (-1)**(k-d) sum_(i=max(k-d,0)..min(k,n-d)) C(d, k-i); d = 0 gives (-1)**k (Berrut), d = n gives the polynomial weights (-1)**(k-n) C(n,k); no real poles, error O(h**(d+1)), stable on equispaced nodes` |
| 487 | `bc45d621` | `Rule` | `Vandermonde Determinant` | `det[x_i**j]_(i,j=0..n) = prod_(0 <= i < j <= n) (x_j - x_i) (nonzero iff nodes distinct)` |
| 488 | `99b6d8c2` | `Rule` | `Vandermonde Matrix Cost` | `solving V a = f (monomial coefficients) costs O(n**2) (Bjorck-Pereyra) versus O(n**3) for generic LU; Newton coefficients are the stable intermediate; the condition number of V for equispaced nodes grows exponentially in n` |
| 489 | `937b2fdb` | `Rule` | `Hilbert Matrix Determinant` | `det H_n = c_n**4 / c_(2n) with H_n = [1/(i+j-1)], c_n = prod_(i=1..n-1) i! (e.g. det H_3 = 1/2160, det H_4 = 1/6048000); the Gram matrix of monomials 1..x**(n-1) on [0,1], inverse has integer entries` |
| 490 | `1fee8030` | `Rule` | `Hilbert Matrix Condition Number` | `kappa_2(H_n) ~ (1 + sqrt(2))**(4n + 4)/(2**(15/4) sqrt(pi n)) = O(e**(3.5255 n)) (Szego, Todd); exact kappa_1(H_n) = 748, 28375, 943656, 29070279 for n = 3, 4, 5, 6` |
| 491 | `c1e49e1b` | `Rule` | `Runge Phenomenon: for f(x) = 1/(1 + 25 x**2) on [-1,1] polynomial interpolation at equispaced nodes diverges as n` | `inf for \|x\| > 0.7266... (Runge); max errors 0.433, 1.92, 2.11, 59.8 (n = 5, 10, 15, 20: computed)` |
| 492 | `41aad212` | `Rule` | `Lebesgue Constant (equispaced)` | `Lambda_n = max_x sum_j \|l_j(x)\| ~ 2**(n+1)/(e n ln n) for n+1 equispaced nodes on [-1,1] (Trefethen-Weideman); computed Lambda_n = 3.106, 29.9, 512.3, 1.099e+04 for n = 5, 10, 15, 20` |
| 493 | `2ed7db1f` | `Rule` | `Lebesgue Constant (Chebyshev)` | `Lambda_n <= (2/pi) ln(n+1) + 1 for the n+1 Chebyshev points of the first kind (and close to the minimal possible value (2/pi) ln n + O(1) of Erdos); computed Lambda_n = 2.104, 2.489, 2.901, 3.327 for n = 5, 10, 20, 40` |
| 494 | `a4287bc7` | `Rule` | `Interpolation Error Bound via Lebesgue Constant` | `\|f - p_n\| <= (1 + Lambda_n) * E_n(f) where E_n(f) = best uniform approximation error by polynomials of degree <= n; p_n is within a factor 1 + Lambda_n of the best approximation` |
| 495 | `53c1e042` | `Rule` | `Chebyshev Node Optimality` | `among n+1 nodes in [-1,1] the zeros of T_(n+1) minimise max_x \|prod (x - x_i)\|, equal to 2**(-n); error \|f - p_n\| <= max\|f**(n+1)\|/(2**n (n+1)!)` |


#### P03.C04 Condition Numbers of Interpolation Matrices (exact)  (leaves 496..512, 17 leaves)

| ord | key | kind | expression | condition number (exact rational computation) |
|---:|:---|:---|:---|:---|
| | | | **Hilbert matrices kappa_1 = kappa_inf** | |
| 496 | `3bb9c273` | `Row` | `H_3 = [1/(i+j-1)]` | `748` |
| 497 | `0e374ae6` | `Row` | `H_4 = [1/(i+j-1)]` | `28375` |
| 498 | `fbb01921` | `Row` | `H_5 = [1/(i+j-1)]` | `943656` |
| 499 | `1a08d11c` | `Row` | `H_6 = [1/(i+j-1)]` | `29070279` |
| 500 | `cd5b7b4f` | `Row` | `H_7 = [1/(i+j-1)]` | `1970389773/2` |
| 501 | `957c34a2` | `Row` | `H_8 = [1/(i+j-1)]` | `33872791095` |
| | | | **Vandermonde matrices V = [x_i**j] on equispaced nodes in [0,1], kappa_inf** | |
| 502 | `cda78bd0` | `Row` | `n = 3 nodes i/2` | `24 (approx 24)` |
| 503 | `14f539ce` | `Row` | `n = 4 nodes i/3` | `216 (approx 216)` |
| 504 | `010b7fa8` | `Row` | `n = 5 nodes i/4` | `5120/3 (approx 1707)` |
| 505 | `98b8d8a2` | `Row` | `n = 6 nodes i/5` | `12500 (approx 1.25e+04)` |
| 506 | `a0ca94ce` | `Row` | `n = 8 nodes i/7` | `36572032/45 (approx 8.127e+05)` |
| | | | **Determinants of Hilbert matrices** | |
| 507 | `207801c6` | `Row` | `det H_1` | `1` |
| 508 | `1f780033` | `Row` | `det H_2` | `1/12` |
| 509 | `1e77fea0` | `Row` | `det H_3` | `1/2160` |
| 510 | `257809a5` | `Row` | `det H_4` | `1/6048000` |
| 511 | `24780812` | `Row` | `det H_5` | `1/266716800000` |
| 512 | `2378067f` | `Row` | `det H_6` | `1/186313420339200000` |


### Part P04 — FINITE-DIFFERENCE APPROXIMATIONS OF DERIVATIVES  (leaves 513..940)


#### P04.C01 Finite-Difference Weights, Definitions and Fornberg Algorithm  (leaves 513..523, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 513 | `47ef38a9` | `Rule` | `Finite-Difference Approximation` | `h**(-d) sum_j w_j f(x + o_j*h) approximates f**(d)(x); the weights w_j are chosen so the formula is exact for polynomials up to degree n-1 on n nodes; the formal order p is the smallest p with error C*h**p*f**(d+p)(x) + ... (C the leading error constant)` |
| 514 | `6403770f` | `Rule` | `Moment Conditions` | `weights satisfy sum_j w_j o_j**k = d! delta_(k,d) for k = 0..n-1 (Vandermonde system with right-hand side d!*e_d); the error constant is C = (1/(d+p)!) sum_j w_j o_j**(d+p) where d+p is the first index k > d with a nonzero moment` |
| 515 | `b49960a2` | `Rule` | `Weights via Lagrange Derivative` | `w_j = l_j^(d)(0) h**d for the Lagrange basis on the offsets; equivalently the d-th derivative of the interpolating polynomial through the stencil nodes; for d = n-1 (highest derivative) w_j = (n-1)!/prod_(i != j)(o_j - o_i)` |
| 516 | `0ab8a0f6` | `Rule` | `Order of Accuracy of Central Stencils` | `a symmetric stencil on offsets -m..m (2m+1 points) approximates f**(d) with order 2m for d = 1 (and generally order 2m - d + 1 for d odd, 2m - d + 2 for d even): the symmetry kills the next odd error term` |
| 517 | `452b9545` | `Rule` | `Fornberg Algorithm` | `computes the weights c[i][k] of the k-th derivative at point z on nodes x_0..x_n for k = 0..m in O(n**2 m) operations and numerically stably (no Vandermonde solve): for each new node i, c1_i = prod_(j<i)(x_i - x_j) bookkeeping, c[i][k] = (c1/c2)(k c[i-1][k-1] - (x_(i-1) - z) c[i-1][k]) and c[j][k] = ((x_i - z) c[j][k] - k c[j][k-1])/(x_i - x_j) for j < i; all derivative orders up to m come from one sweep (Fornberg 1988; Math. Comp. 51)` |
| 518 | `0a7afae5` | `Rule` | `Fornberg Recurrence (exact statement)` | `with weights c_(i,j)^(k) on the first i+1 nodes: c_(i,i)^(k) = (prod_(j<i)(x_(i-1) - x_j)/prod_(j<i)(x_i - x_j)) * (k c_(i-1,i-1)^(k-1) - (x_(i-1) - z) c_(i-1,i-1)^(k)); c_(i,j)^(k) = ((x_i - z) c_(i-1,j)^(k) - k c_(i-1,j)^(k-1))/(x_i - x_j), j < i` |
| 519 | `b9628609` | `Rule` | `Fornberg Cost and Use` | `one call gives all weights for the derivative orders 0..m at one evaluation point; a full differentiation matrix with stencil size s on N points costs O(N s**2 m); the weights for z = nodes of a staggered grid, one-sided boundary stencils and nonuniform grids all use the same routine; interpolation weights are the k = 0 column` |
| 520 | `42dc4663` | `Rule` | `Weights are Exact Rational on Rational Grids` | `on integer offsets the weights are rational with denominators dividing lcm of the first n factorial-type numbers (e.g. 5-point first derivative denominators 12, 7-point 60, 9-point 840, 11-point 2520); the verified tables below are computed in exact rational arithmetic and cross-checked by solving the Vandermonde system` |
| 521 | `6822efae` | `Rule` | `Backward and Reflected Stencils` | `if w_j are weights on offsets o_j for derivative order d, then the reflected stencil on offsets -o_j has weights (-1)**d w_j; so every backward stencil is the reflected forward stencil with sign (-1)**d (backward first-derivative weights are the negatives of the reversed forward weights)` |
| 522 | `b304a223` | `Rule` | `Stencil Composition` | `composing a first-difference stencil with itself gives a wide second-derivative stencil (e.g. D_0 D_0 f = (f_(i+2) - 2 f_i + f_(i-2))/(4 h**2)) with an extra null space (the odd-even decoupled sawtooth mode); narrow second-derivative stencils avoid it` |
| 523 | `7e52b5e5` | `Rule` | `Richardson Combination of Central Differences` | `with D_h = (f(x+h) - f(x-h))/(2h): (4 D_h - D_(2h))/3 = (-f(x+2h) + 8 f(x+h) - 8 f(x-h) + f(x-2h))/(12 h) (4th order, the 5-point stencil); generally D^(1)_h = D_h, D^(m+1)_h = (4**m D^(m)_h - D^(m)_(2h))/(4**m - 1)` |


#### P04.C02 Central Difference Stencils on a Uniform Grid  (leaves 524..554, 31 leaves)

| ord | key | kind | expression | weights w_(-m..m) in h**(-d) sum_j w_j f(x + j*h) ; leading error constant: approximation - exact = C*h**p*f**(d+p)(x) + O(h**(p+2)) |
|---:|:---|:---|:---|:---|
| | | | **Central stencils for f**(1)** | |
| 524 | `ea25ba63` | `Row` | `d = 1, p = 2 (3 points)` | `w = [-1/2, 0, 1/2]; C = 1/6` |
| 525 | `7c145c23` | `Row` | `d = 1, p = 4 (5 points)` | `w = [1/12, -2/3, 0, 2/3, -1/12]; C = -1/30` |
| 526 | `01534d83` | `Row` | `d = 1, p = 6 (7 points)` | `w = [-1/60, 3/20, -3/4, 0, 3/4, -3/20, 1/60]; C = 1/140` |
| 527 | `5269ab33` | `Row` | `d = 1, p = 8 (9 points)` | `w = [1/280, -4/105, 1/5, -4/5, 0, 4/5, -1/5, 4/105, -1/280]; C = -1/630` |
| 528 | `56235e05` | `Row` | `d = 1, p = 10 (11 points)` | `w = [-1/1260, 5/504, -5/84, 5/21, -5/6, 0, 5/6, -5/21, 5/84, -5/504, 1/1260]; C = 1/2772` |
| 529 | `74128ae9` | `Row` | `d = 1, p = 12 (13 points)` | `w = [1/5544, -1/385, 1/56, -5/63, 15/56, -6/7, 0, 6/7, -15/56, 5/63, -1/56, 1/385, -1/5544]; C = -1/12012` |
| 530 | `0708d705` | `Row` | `d = 1, p = 14 (15 points)` | `w = [-1/24024, 7/10296, -7/1320, 7/264, -7/72, 7/24, -7/8, 0, 7/8, -7/24, 7/72, -7/264, 7/1320, -7/10296, 1/24024]; C = 1/51480` |
| | | | **Central stencils for f**(2)** | |
| 531 | `4f33cd40` | `Row` | `d = 2, p = 2 (3 points)` | `w = [1, -2, 1]; C = 1/12` |
| 532 | `10238cb0` | `Row` | `d = 2, p = 4 (5 points)` | `w = [-1/12, 4/3, -5/2, 4/3, -1/12]; C = -1/90` |
| 533 | `59a79550` | `Row` | `d = 2, p = 6 (7 points)` | `w = [1/90, -3/20, 3/2, -49/18, 3/2, -3/20, 1/90]; C = 1/560` |
| 534 | `54896a10` | `Row` | `d = 2, p = 8 (9 points)` | `w = [-1/560, 8/315, -1/5, 8/5, -205/72, 8/5, -1/5, 8/315, -1/560]; C = -1/3150` |
| 535 | `e668f8ce` | `Row` | `d = 2, p = 10 (11 points)` | `w = [1/3150, -5/1008, 5/126, -5/21, 5/3, -5269/1800, 5/3, -5/21, 5/126, -5/1008, 1/3150]; C = 1/16632` |
| 536 | `099ad546` | `Row` | `d = 2, p = 12 (13 points)` | `w = [-1/16632, 2/1925, -1/112, 10/189, -15/56, 12/7, -5369/1800, 12/7, -15/56, 10/189, -1/112, 2/1925, -1/16632]; C = -1/84084` |
| | | | **Central stencils for f**(3)** | |
| 537 | `8a971a4b` | `Row` | `d = 3, p = 2 (5 points)` | `w = [-1/2, 1, 0, -1, 1/2]; C = 1/4` |
| 538 | `5aa2c6a7` | `Row` | `d = 3, p = 4 (7 points)` | `w = [1/8, -1, 13/8, 0, -13/8, 1, -1/8]; C = -7/120` |
| 539 | `b6f7bcd3` | `Row` | `d = 3, p = 6 (9 points)` | `w = [-7/240, 3/10, -169/120, 61/30, 0, -61/30, 169/120, -3/10, 7/240]; C = 41/3024` |
| 540 | `ae8e282e` | `Row` | `d = 3, p = 8 (11 points)` | `w = [41/6048, -1261/15120, 541/1120, -4369/2520, 1669/720, 0, -1669/720, 4369/2520, -541/1120, 1261/15120, -41/6048]; C = -479/151200` |
| 541 | `9799f8f5` | `Row` | `d = 3, p = 10 (13 points)` | `w = [-479/302400, 19/840, -643/4200, 4969/7560, -4469/2240, 1769/700, 0, -1769/700, 4469/2240, -4969/7560, 643/4200, -19/840, 479/302400]; C = 59/79200` |
| | | | **Central stencils for f**(4)** | |
| 542 | `4e4f0f64` | `Row` | `d = 4, p = 2 (5 points)` | `w = [1, -4, 6, -4, 1]; C = 1/6` |
| 543 | `bcbf2208` | `Row` | `d = 4, p = 4 (7 points)` | `w = [-1/6, 2, -13/2, 28/3, -13/2, 2, -1/6]; C = -7/240` |
| 544 | `9bfeef7c` | `Row` | `d = 4, p = 6 (9 points)` | `w = [7/240, -2/5, 169/60, -122/15, 91/8, -122/15, 169/60, -2/5, 7/240]; C = 41/7560` |
| 545 | `f951922b` | `Row` | `d = 4, p = 8 (11 points)` | `w = [-41/7560, 1261/15120, -541/840, 4369/1260, -1669/180, 1529/120, -1669/180, 4369/1260, -541/840, 1261/15120, -41/7560]; C = -479/453600` |
| 546 | `ea33156a` | `Row` | `d = 4, p = 10 (13 points)` | `w = [479/453600, -19/1050, 643/4200, -4969/5670, 4469/1120, -1769/175, 37037/2700, -1769/175, 4469/1120, -4969/5670, 643/4200, -19/1050, 479/453600]; C = 59/277200` |
| | | | **Central stencils for f**(5)** | |
| 547 | `ae895a03` | `Row` | `d = 5, p = 2 (7 points)` | `w = [-1/2, 2, -5/2, 0, 5/2, -2, 1/2]; C = 1/3` |
| 548 | `d262555b` | `Row` | `d = 5, p = 4 (9 points)` | `w = [1/6, -3/2, 13/3, -29/6, 0, 29/6, -13/3, 3/2, -1/6]; C = -13/144` |
| 549 | `786ebdaa` | `Row` | `d = 5, p = 6 (11 points)` | `w = [-13/288, 19/36, -87/32, 13/2, -323/48, 0, 323/48, -13/2, 87/32, -19/36, 13/288]; C = 139/6048` |
| 550 | `85cf58de` | `Row` | `d = 5, p = 8 (13 points)` | `w = [139/12096, -121/756, 3125/3024, -3011/756, 33853/4032, -1039/126, 0, 1039/126, -33853/4032, 3011/756, -3125/3024, 121/756, -139/12096]; C = -37/6480` |
| | | | **Central stencils for f**(6)** | |
| 551 | `e3047630` | `Row` | `d = 6, p = 2 (7 points)` | `w = [1, -6, 15, -20, 15, -6, 1]; C = 1/4` |
| 552 | `b450c1b8` | `Row` | `d = 6, p = 4 (9 points)` | `w = [-1/4, 3, -13, 29, -75/2, 29, -13, 3, -1/4]; C = -13/240` |
| 553 | `d4ed98bb` | `Row` | `d = 6, p = 6 (11 points)` | `w = [13/240, -19/24, 87/16, -39/2, 323/8, -1023/20, 323/8, -39/2, 87/16, -19/24, 13/240]; C = 139/12096` |
| 554 | `a40555f3` | `Row` | `d = 6, p = 8 (13 points)` | `w = [-139/12096, 121/630, -3125/2016, 3011/378, -33853/1344, 1039/21, -44473/720, 1039/21, -33853/1344, 3011/378, -3125/2016, 121/630, -139/12096]; C = -37/15120` |


#### P04.C03 One-Sided (Forward) Difference Stencils on a Uniform Grid  (leaves 555..592, 38 leaves)

| ord | key | kind | expression | weights w_(0..d+p-1) in h**(-d) sum_j w_j f(x + j*h) ; leading error constant C (approximation - exact = C*h**p*f**(d+p)(x) + ...) |
|---:|:---|:---|:---|:---|
| | | | **Forward stencils for f**(1)** | |
| 555 | `bff36179` | `Row` | `d = 1, p = 1 (2 points)` | `w = [-1, 1]; C = 1/2` |
| 556 | `ea25ba63` | `Row` | `d = 1, p = 2 (3 points)` | `w = [-3/2, 2, -1/2]; C = -1/3` |
| 557 | `e8635f75` | `Row` | `d = 1, p = 3 (4 points)` | `w = [-11/6, 3, -3/2, 1/3]; C = 1/4` |
| 558 | `7c145c23` | `Row` | `d = 1, p = 4 (5 points)` | `w = [-25/12, 4, -3, 4/3, -1/4]; C = -1/5` |
| 559 | `2dc9f4c9` | `Row` | `d = 1, p = 5 (6 points)` | `w = [-137/60, 5, -5, 10/3, -5/4, 1/5]; C = 1/6` |
| 560 | `01534d83` | `Row` | `d = 1, p = 6 (7 points)` | `w = [-49/20, 6, -15/2, 20/3, -15/4, 6/5, -1/6]; C = -1/7` |
| 561 | `ace4773d` | `Row` | `d = 1, p = 7 (8 points)` | `w = [-363/140, 7, -21/2, 35/3, -35/4, 21/5, -7/6, 1/7]; C = 1/8` |
| 562 | `5269ab33` | `Row` | `d = 1, p = 8 (9 points)` | `w = [-761/280, 8, -14, 56/3, -35/2, 56/5, -14/3, 8/7, -1/8]; C = -1/9` |
| | | | **Forward stencils for f**(2)** | |
| 563 | `4bd40063` | `Row` | `d = 2, p = 1 (3 points)` | `w = [1, -2, 1]; C = 1` |
| 564 | `3526f4f7` | `Row` | `d = 2, p = 2 (4 points)` | `w = [2, -5, 4, -1]; C = -11/12` |
| 565 | `71222bef` | `Row` | `d = 2, p = 3 (5 points)` | `w = [35/12, -26/3, 19/2, -14/3, 11/12]; C = 5/6` |
| 566 | `d5f29eeb` | `Row` | `d = 2, p = 4 (6 points)` | `w = [15/4, -77/6, 107/6, -13, 61/12, -5/6]; C = -137/180` |
| 567 | `63019383` | `Row` | `d = 2, p = 5 (7 points)` | `w = [203/45, -87/5, 117/4, -254/9, 33/2, -27/5, 137/180]; C = 7/10` |
| 568 | `89961f5f` | `Row` | `d = 2, p = 6 (8 points)` | `w = [469/90, -223/10, 879/20, -949/18, 41, -201/10, 1019/180, -7/10]; C = -363/560` |
| 569 | `4475b4a7` | `Row` | `d = 2, p = 7 (9 points)` | `w = [29531/5040, -962/35, 621/10, -4006/45, 691/8, -282/5, 2143/90, -206/35, 363/560]; C = 761/1260` |
| 570 | `908f3e44` | `Row` | `d = 2, p = 8 (10 points)` | `w = [6515/1008, -4609/140, 5869/70, -6289/45, 6499/40, -265/2, 6709/90, -967/35, 3407/560, -761/1260]; C = -7129/12600` |
| | | | **Forward stencils for f**(3)** | |
| 571 | `d7562db1` | `Row` | `d = 3, p = 1 (4 points)` | `w = [-1, 3, -3, 1]; C = 3/2` |
| 572 | `8a971a4b` | `Row` | `d = 3, p = 2 (5 points)` | `w = [-5/2, 9, -12, 7, -3/2]; C = -7/4` |
| 573 | `460289f1` | `Row` | `d = 3, p = 3 (6 points)` | `w = [-17/4, 71/4, -59/2, 49/2, -41/4, 7/4]; C = 15/8` |
| 574 | `5aa2c6a7` | `Row` | `d = 3, p = 4 (7 points)` | `w = [-49/8, 29, -461/8, 62, -307/8, 13, -15/8]; C = -29/15` |
| 575 | `8d39db29` | `Row` | `d = 3, p = 5 (8 points)` | `w = [-967/120, 638/15, -3929/40, 389/3, -2545/24, 268/5, -1849/120, 29/15]; C = 469/240` |
| 576 | `b6f7bcd3` | `Row` | `d = 3, p = 6 (9 points)` | `w = [-801/80, 349/6, -18353/120, 2391/10, -1457/6, 4891/30, -561/8, 527/30, -469/240]; C = -29531/15120` |
| 577 | `b4c0ee32` | `Row` | `d = 3, p = 7 (10 points)` | `w = [-4523/378, 42417/560, -62511/280, 72569/180, -19557/40, 3273/8, -84307/360, 12303/140, -5469/280, 29531/15120]; C = 1303/672` |
| 578 | `ae8e282e` | `Row` | `d = 3, p = 8 (11 points)` | `w = [-84095/6048, 79913/840, -347769/1120, 400579/630, -71689/80, 3591/4, -461789/720, 22439/70, -119601/1120, 161353/7560, -1303/672]; C = -16103/8400` |
| | | | **Forward stencils for f**(4)** | |
| 579 | `5354cd47` | `Row` | `d = 4, p = 1 (5 points)` | `w = [1, -4, 6, -4, 1]; C = 2` |
| 580 | `6b25942f` | `Row` | `d = 4, p = 2 (6 points)` | `w = [3, -14, 26, -24, 11, -2]; C = -17/6` |
| 581 | `12696517` | `Row` | `d = 4, p = 3 (7 points)` | `w = [35/6, -31, 137/2, -242/3, 107/2, -19, 17/6]; C = 7/2` |
| 582 | `ac8a7b27` | `Row` | `d = 4, p = 4 (8 points)` | `w = [28/3, -111/2, 142, -1219/6, 176, -185/2, 82/3, -7/2]; C = -967/240` |
| 583 | `cead854f` | `Row` | `d = 4, p = 5 (9 points)` | `w = [1069/80, -1316/15, 15289/60, -2144/5, 10993/24, -4772/15, 2803/20, -536/15, 967/240]; C = 89/20` |
| 584 | `c560a7c8` | `Row` | `d = 4, p = 6 (10 points)` | `w = [285/16, -7667/60, 24901/60, -4013/5, 122249/120, -5273/6, 10279/20, -2939/15, 10579/240, -89/20]; C = -4523/945` |
| 585 | `57e45e16` | `Row` | `d = 4, p = 7 (11 points)` | `w = [341693/15120, -663941/3780, 264767/420, -433739/315, 728587/360, -62549/30, 273431/180, -242639/315, 435893/1680, -197741/3780, 4523/945]; C = 7645/1512` |
| | | | **Forward stencils for f**(5)** | |
| 586 | `db000149` | `Row` | `d = 5, p = 1 (6 points)` | `w = [-1, 5, -10, 10, -5, 1]; C = 5/2` |
| 587 | `ae895a03` | `Row` | `d = 5, p = 2 (7 points)` | `w = [-7/2, 20, -95/2, 60, -85/2, 16, -5/2]; C = -25/6` |
| 588 | `5a1a83bd` | `Row` | `d = 5, p = 3 (8 points)` | `w = [-23/3, 295/6, -135, 1235/6, -565/3, 207/2, -95/3, 25/6]; C = 35/6` |
| 589 | `d262555b` | `Row` | `d = 5, p = 4 (9 points)` | `w = [-27/2, 575/6, -895/3, 1065/2, -1790/3, 2581/6, -195, 305/6, -35/6]; C = -1069/144` |
| 590 | `4b3e29da` | `Row` | `d = 5, p = 5 (10 points)` | `w = [-3013/144, 7807/48, -6787/12, 13873/12, -36769/24, 32773/24, -9823/12, 3817/12, -3487/48, 1069/144]; C = 285/32` |
| 591 | `786ebdaa` | `Row` | `d = 5, p = 6 (11 points)` | `w = [-8591/288, 6041/24, -92771/96, 13349/6, -163313/48, 43319/12, -129067/48, 8321/6, -45449/96, 6947/72, -285/32]; C = -31063/3024` |
| 592 | `dcc470f6` | `Row` | `d = 5, p = 7 (12 points)` | `w = [-242537/6048, 1102859/3024, -9261503/6048, 3951097/1008, -6846503/1008, 601607/72, -1070587/144, 2407429/504, -4371359/2016, 2000239/3024, -737251/6048, 31063/3024]; C = 139381/12096` |


#### P04.C04 Boundary and Biased Stencils (offsets -s..N-1-s)  (leaves 593..627, 35 leaves)

| ord | key | kind | expression | weights w_(-s..N-1-s) ; leading error constant C and order p |
|---:|:---|:---|:---|:---|
| | | | **Biased stencils for f**(1)** | |
| 593 | `0552a3dc` | `Row` | `d = 1, N = 3, s = 1` | `w = [-1/2, 0, 1/2]; p = 2, C = 1/6` |
| 594 | `aa8712a9` | `Row` | `d = 1, N = 4, s = 1` | `w = [-1/3, -1/2, 1, -1/6]; p = 3, C = -1/12` |
| 595 | `aa3dac9a` | `Row` | `d = 1, N = 5, s = 1` | `w = [-1/4, -5/6, 3/2, -1/2, 1/12]; p = 4, C = 1/20` |
| 596 | `a93dab07` | `Row` | `d = 1, N = 5, s = 2` | `w = [1/12, -2/3, 0, 2/3, -1/12]; p = 4, C = -1/30` |
| 597 | `e939bc77` | `Row` | `d = 1, N = 6, s = 1` | `w = [-1/5, -13/12, 2, -1, 1/3, -1/20]; p = 5, C = -1/30` |
| 598 | `ea39be0a` | `Row` | `d = 1, N = 6, s = 2` | `w = [1/20, -1/2, -1/3, 1, -1/4, 1/30]; p = 5, C = 1/60` |
| 599 | `6650c028` | `Row` | `d = 1, N = 7, s = 1` | `w = [-1/6, -77/60, 5/2, -5/3, 5/6, -1/4, 1/30]; p = 6, C = 1/42` |
| 600 | `6950c4e1` | `Row` | `d = 1, N = 7, s = 2` | `w = [1/30, -2/5, -7/12, 4/3, -1/2, 2/15, -1/60]; p = 6, C = -1/105` |
| 601 | `6850c34e` | `Row` | `d = 1, N = 7, s = 3` | `w = [-1/60, 3/20, -3/4, 0, 3/4, -3/20, 1/60]; p = 6, C = 1/140` |
| | | | **Biased stencils for f**(2)** | |
| 602 | `3f63b358` | `Row` | `d = 2, N = 4, s = 1` | `w = [1, -2, 1, 0]; p = 2, C = 1/12` |
| 603 | `c1f41767` | `Row` | `d = 2, N = 5, s = 1` | `w = [11/12, -5/3, 1/2, 1/3, -1/12]; p = 3, C = -1/12` |
| 604 | `c2f418fa` | `Row` | `d = 2, N = 5, s = 2` | `w = [-1/12, 4/3, -5/2, 4/3, -1/12]; p = 4, C = -1/90` |
| 605 | `1c43f30a` | `Row` | `d = 2, N = 6, s = 1` | `w = [5/6, -5/4, -1/3, 7/6, -1/2, 1/12]; p = 4, C = 13/180` |
| 606 | `1b43f177` | `Row` | `d = 2, N = 6, s = 2` | `w = [-1/12, 4/3, -5/2, 4/3, -1/12, 0]; p = 4, C = -1/90` |
| 607 | `1af78c59` | `Row` | `d = 2, N = 7, s = 1` | `w = [137/180, -49/60, -17/12, 47/18, -19/12, 31/60, -13/180]; p = 5, C = -11/180` |
| 608 | `17f787a0` | `Row` | `d = 2, N = 7, s = 2` | `w = [-13/180, 19/15, -7/3, 10/9, 1/12, -1/15, 1/90]; p = 5, C = 1/90` |
| 609 | `18f78933` | `Row` | `d = 2, N = 7, s = 3` | `w = [1/90, -3/20, 3/2, -49/18, 3/2, -3/20, 1/90]; p = 6, C = 1/560` |
| 610 | `38450404` | `Row` | `d = 2, N = 8, s = 1` | `w = [7/10, -7/18, -27/10, 19/4, -67/18, 9/5, -1/2, 11/180]; p = 6, C = 29/560` |
| 611 | `3b4508bd` | `Row` | `d = 2, N = 8, s = 2` | `w = [-11/180, 107/90, -21/10, 13/18, 17/36, -3/10, 4/45, -1/90]; p = 6, C = -47/5040` |
| 612 | `3a45072a` | `Row` | `d = 2, N = 8, s = 3` | `w = [1/90, -3/20, 3/2, -49/18, 3/2, -3/20, 1/90, 0]; p = 6, C = 1/560` |
| | | | **Biased stencils for f**(3)** | |
| 613 | `1cc78d8b` | `Row` | `d = 3, N = 4, s = 1` | `w = [-1, 3, -3, 1]; p = 1, C = 1/2` |
| 614 | `19ddc7bc` | `Row` | `d = 3, N = 5, s = 1` | `w = [-3/2, 5, -6, 3, -1/2]; p = 2, C = -1/4` |
| 615 | `1cddcc75` | `Row` | `d = 3, N = 5, s = 2` | `w = [-1/2, 1, 0, -1, 1/2]; p = 2, C = 1/4` |
| 616 | `959e1f3d` | `Row` | `d = 3, N = 6, s = 1` | `w = [-7/4, 25/4, -17/2, 11/2, -7/4, 1/4]; p = 3, C = 1/8` |
| 617 | `929e1a84` | `Row` | `d = 3, N = 6, s = 2` | `w = [-1/4, -1/4, 5/2, -7/2, 7/4, -1/4]; p = 3, C = -1/8` |
| 618 | `dd9e680e` | `Row` | `d = 3, N = 7, s = 1` | `w = [-15/8, 7, -83/8, 8, -29/8, 1, -1/8]; p = 4, C = -7/120` |
| 619 | `dc9e667b` | `Row` | `d = 3, N = 7, s = 2` | `w = [-1/8, -1, 35/8, -6, 29/8, -1, 1/8]; p = 4, C = 1/15` |
| 620 | `db9e64e8` | `Row` | `d = 3, N = 7, s = 3` | `w = [1/8, -1, 13/8, 0, -13/8, 1, -1/8]; p = 4, C = -7/120` |
| | | | **Biased stencils for f**(4)** | |
| 621 | `1a466e01` | `Row` | `d = 4, N = 5, s = 1` | `w = [1, -4, 6, -4, 1]; p = 1, C = 1` |
| 622 | `17466948` | `Row` | `d = 4, N = 5, s = 2` | `w = [1, -4, 6, -4, 1]; p = 2, C = 1/6` |
| 623 | `b4a59f00` | `Row` | `d = 4, N = 6, s = 1` | `w = [2, -9, 16, -14, 6, -1]; p = 2, C = -5/6` |
| 624 | `b7a5a3b9` | `Row` | `d = 4, N = 6, s = 2` | `w = [1, -4, 6, -4, 1, 0]; p = 2, C = 1/6` |
| 625 | `5504cd2f` | `Row` | `d = 4, N = 7, s = 1` | `w = [17/6, -14, 57/2, -92/3, 37/2, -6, 5/6]; p = 3, C = 2/3` |
| 626 | `5604cec2` | `Row` | `d = 4, N = 7, s = 2` | `w = [5/6, -3, 7/2, -2/3, -3/2, 1, -1/6]; p = 3, C = -1/6` |
| 627 | `5704d055` | `Row` | `d = 4, N = 7, s = 3` | `w = [-1/6, 2, -13/2, 28/3, -13/2, 2, -1/6]; p = 4, C = -7/240` |


#### P04.C05 Staggered-Grid Stencils (data at half-integer offsets)  (leaves 628..648, 21 leaves)

| ord | key | kind | expression | weights on offsets -(2m-1)/2..(2m-1)/2 ; error constant |
|---:|:---|:---|:---|:---|
| | | | **Staggered stencils for f**(0) (midpoint interpolation)** | |
| 628 | `2f732de7` | `Row` | `d = 0, p = 2 (2 points)` | `w = [1/2, 1/2]; offsets -1/2,1/2; C = 1/8` |
| 629 | `d5901b37` | `Row` | `d = 0, p = 4 (4 points)` | `w = [-1/16, 9/16, 9/16, -1/16]; offsets -3/2,-1/2,1/2,3/2; C = -3/128` |
| 630 | `e068e937` | `Row` | `d = 0, p = 6 (6 points)` | `w = [3/256, -25/256, 75/128, 75/128, -25/256, 3/256]; offsets -5/2,-3/2,-1/2,1/2,3/2,5/2; C = 5/1024` |
| 631 | `06ae9217` | `Row` | `d = 0, p = 8 (8 points)` | `w = [-5/2048, 49/2048, -245/2048, 1225/2048, 1225/2048, -245/2048, 49/2048, -5/2048]; offsets -7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2; C = -35/32768` |
| 632 | `fdae6bcd` | `Row` | `d = 0, p = 10 (10 points)` | `w = [35/65536, -405/65536, 567/16384, -2205/16384, 19845/32768, 19845/32768, -2205/16384, 567/16384, -405/65536, 35/65536]; offsets -9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2; C = 63/262144` |
| 633 | `4666eed5` | `Row` | `d = 0, p = 12 (12 points)` | `w = [-63/524288, 847/524288, -5445/524288, 22869/524288, -38115/262144, 160083/262144, 160083/262144, -38115/262144, 22869/524288, -5445/524288, 847/524288, -63/524288]; offsets -11/2,-9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2,11/2; C = -231/4194304` |
| | | | **Staggered stencils for f**(1)** | |
| 634 | `1af4c282` | `Row` | `d = 1, p = 2 (2 points)` | `w = [-1, 1]; offsets -1/2,1/2; C = 1/24` |
| 635 | `80a45342` | `Row` | `d = 1, p = 4 (4 points)` | `w = [1/24, -9/8, 9/8, -1/24]; offsets -3/2,-1/2,1/2,3/2; C = -3/640` |
| 636 | `05e344a2` | `Row` | `d = 1, p = 6 (6 points)` | `w = [-3/640, 25/384, -75/64, 75/64, -25/384, 3/640]; offsets -5/2,-3/2,-1/2,1/2,3/2,5/2; C = 5/7168` |
| 637 | `9734b892` | `Row` | `d = 1, p = 8 (8 points)` | `w = [5/7168, -49/5120, 245/3072, -1225/1024, 1225/1024, -245/3072, 49/5120, -5/7168]; offsets -7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2; C = -35/294912` |
| 638 | `4578e39c` | `Row` | `d = 1, p = 10 (10 points)` | `w = [-35/294912, 405/229376, -567/40960, 735/8192, -19845/16384, 19845/16384, -735/8192, 567/40960, -405/229376, 35/294912]; offsets -9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2; C = 63/2883584` |
| 639 | `b046d770` | `Row` | `d = 1, p = 12 (12 points)` | `w = [63/2883584, -847/2359296, 5445/1835008, -22869/1310720, 12705/131072, -160083/131072, 160083/131072, -12705/131072, 22869/1310720, -5445/1835008, 847/2359296, -63/2883584]; offsets -11/2,-9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2,11/2; C = -231/54525952` |
| | | | **Staggered stencils for f**(2)** | |
| 640 | `3526f4f7` | `Row` | `d = 2, p = 2 (4 points)` | `w = [1/2, -1/2, -1/2, 1/2]; offsets -3/2,-1/2,1/2,3/2; C = 5/24` |
| 641 | `d5f29eeb` | `Row` | `d = 2, p = 4 (6 points)` | `w = [-5/48, 13/16, -17/24, -17/24, 13/16, -5/48]; offsets -5/2,-3/2,-1/2,1/2,3/2,5/2; C = -259/5760` |
| 642 | `89961f5f` | `Row` | `d = 2, p = 6 (8 points)` | `w = [259/11520, -499/2304, 1299/1280, -1891/2304, -1891/2304, 1299/1280, -499/2304, 259/11520]; offsets -7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2; C = 3229/322560` |
| 643 | `908f3e44` | `Row` | `d = 2, p = 8 (10 points)` | `w = [-3229/645120, 589/10240, -1135/3584, 26611/23040, -4561/5120, -4561/5120, 26611/23040, -1135/3584, 589/10240, -3229/645120]; offsets -9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2; C = -117469/51609600` |
| 644 | `7dd39f2d` | `Row` | `d = 2, p = 10 (12 points)` | `w = [117469/103219200, -1573861/103219200, 287101/2949120, -553309/1376256, 12978949/10321920, -2306749/2457600, -2306749/2457600, 12978949/10321920, -553309/1376256, 287101/2949120, -1573861/103219200, 117469/103219200]; offsets -11/2,-9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2,11/2; C = 7156487/13624934400` |
| | | | **Staggered stencils for f**(3)** | |
| 645 | `57c0e34a` | `Row` | `d = 3, p = 2 (4 points)` | `w = [-1, 3, -3, 1]; offsets -3/2,-1/2,1/2,3/2; C = 1/8` |
| 646 | `140fdee6` | `Row` | `d = 3, p = 4 (6 points)` | `w = [1/8, -13/8, 17/4, -17/4, 13/8, -1/8]; offsets -5/2,-3/2,-1/2,1/2,3/2,5/2; C = -37/1920` |
| 647 | `e356ee32` | `Row` | `d = 3, p = 6 (8 points)` | `w = [-37/1920, 499/1920, -1299/640, 1891/384, -1891/384, 1299/640, -499/1920, 37/1920]; offsets -7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2; C = 3229/967680` |
| 648 | `77f9af0f` | `Row` | `d = 3, p = 8 (10 points)` | `w = [3229/967680, -1767/35840, 681/1792, -26611/11520, 13683/2560, -13683/2560, 26611/11520, -681/1792, 1767/35840, -3229/967680]; offsets -9/2,-7/2,-5/2,-3/2,-1/2,1/2,3/2,5/2,7/2,9/2; C = -10679/17203200` |


#### P04.C06 Modified Wavenumber of Central Stencils  (leaves 649..671, 23 leaves)

| ord | key | kind | expression | modified wavenumber kappa'(kappa) (kappa = k*h); series and resolving limit kappa_r (\|kappa' - kappa\| <= 0.01, computed) |
|---:|:---|:---|:---|:---|
| | | | **First derivative kappa' = sum_(j>0) 2*a_j*sin(j*kappa)** | |
| 649 | `a4d560af` | `Row` | `central d = 1, p = 2` | `kappa' = kappa - (1/6)*kappa**3 + (1/120)*kappa**5 + ...; kappa_r = 0.392 (16.0 points per wavelength)` |
| 650 | `a2d55d89` | `Row` | `central d = 1, p = 4` | `kappa' = kappa - (1/30)*kappa**5 + (1/252)*kappa**7 + ...; kappa_r = 0.798 (7.9 points per wavelength)` |
| 651 | `a0d55a63` | `Row` | `central d = 1, p = 6` | `kappa' = kappa - (1/140)*kappa**7 + (1/720)*kappa**9 + ...; kappa_r = 1.084 (5.8 points per wavelength)` |
| 652 | `aed5706d` | `Row` | `central d = 1, p = 8` | `kappa' = kappa - (1/630)*kappa**9 + (1/2310)*kappa**11 + ...; kappa_r = 1.291 (4.9 points per wavelength)` |
| 653 | `80e9f976` | `Row` | `central d = 1, p = 10` | `kappa' = kappa - (1/2772)*kappa**11 + (5/39312)*kappa**13 + ...; kappa_r = 1.447 (4.3 points per wavelength)` |
| 654 | `7ee9f650` | `Row` | `central d = 1, p = 12` | `kappa' = kappa - (1/12012)*kappa**13 + (1/27720)*kappa**15 + ...; kappa_r = 1.570 (4.0 points per wavelength)` |
| | | | **Second derivative (kappa'')**2 = -(w_0 + 2*sum_(j>0) w_j*cos(j*kappa))** | |
| 655 | `6c48c122` | `Row` | `central d = 2, p = 2` | `(kappa'')**2 = kappa**2 - (1/12)*kappa**4 + (1/360)*kappa**6 + ...; kappa_r = 0.622` |
| 656 | `6648b7b0` | `Row` | `central d = 2, p = 4` | `(kappa'')**2 = kappa**2 - (1/90)*kappa**6 + (1/1008)*kappa**8 + ...; kappa_r = 1.150` |
| 657 | `6848bad6` | `Row` | `central d = 2, p = 6` | `(kappa'')**2 = kappa**2 - (1/560)*kappa**8 + (1/3600)*kappa**10 + ...; kappa_r = 1.482` |
| 658 | `7248ca94` | `Row` | `central d = 2, p = 8` | `(kappa'')**2 = kappa**2 - (1/3150)*kappa**10 + (1/13860)*kappa**12 + ...; kappa_r = 1.704` |
| 659 | `a285d9ad` | `Row` | `central d = 2, p = 10` | `(kappa'')**2 = kappa**2 - (1/16632)*kappa**12 + (5/275184)*kappa**14 + ...; kappa_r = 1.864` |
| 660 | `a085d687` | `Row` | `central d = 2, p = 12` | `(kappa'')**2 = kappa**2 - (1/84084)*kappa**14 + ...; kappa_r = 1.985` |
| | | | **Staggered first derivative kappa' = 2*sum a_j*sin((j-1/2)*kappa)** | |
| 661 | `50063b56` | `Row` | `staggered d = 1, p = 2` | `kappa' = kappa - (1/24)*kappa**3 + (1/1920)*kappa**5 + ...; kappa_r = 0.622` |
| 662 | `52063e7c` | `Row` | `staggered d = 1, p = 4` | `kappa' = kappa - (3/640)*kappa**5 + (1/3584)*kappa**7 + ...; kappa_r = 1.183` |
| 663 | `540641a2` | `Row` | `staggered d = 1, p = 6` | `kappa' = kappa - (5/7168)*kappa**7 + (25/294912)*kappa**9 + ...; kappa_r = 1.523` |
| 664 | `560644c8` | `Row` | `staggered d = 1, p = 8` | `kappa' = kappa - (35/294912)*kappa**9 + (49/2162688)*kappa**11 + ...; kappa_r = 1.745` |
| 665 | `59cd3989` | `Row` | `staggered d = 1, p = 10` | `kappa' = kappa - (63/2883584)*kappa**11 + (315/54525952)*kappa**13 + ...; kappa_r = 1.903` |
| 666 | `57cd3663` | `Row` | `staggered d = 1, p = 12` | `kappa' = kappa - (231/54525952)*kappa**13 + (121/83886080)*kappa**15 + ...; kappa_r = 2.022` |
| | | | **Modified wavenumber facts** | |
| 667 | `8a9f65c0` | `Row` | `Second-order central first derivative` | `kappa' = sin(kappa) (max 1 at kappa = pi/2, zero at kappa = pi: the 2h sawtooth is invisible to the stencil); kappa'' squared = 2 - 2 cos(kappa) = 4 sin(kappa/2)**2` |
| 668 | `d0a8f91a` | `Row` | `Spectral limit of central schemes` | `as the stencil half-width m -> inf the central first-derivative weights tend to a_j = (-1)**(j+1)/j and kappa' -> kappa on \|kappa\| < pi (the sinc/Fourier pseudo-spectral derivative on a periodic grid)` |
| 669 | `1054d3a3` | `Row` | `Phase and group velocity error` | `for u_t + c u_x = 0 with semi-discrete central scheme: phase speed c*kappa'/kappa, group speed c*d(kappa')/d(kappa); second-order central gives group speed c*cos(kappa) (negative for kappa > pi/2: wave packets travel backwards)` |
| 670 | `13f39a36` | `Row` | `Points per wavelength rule` | `a p-th order central scheme needs about 2*pi/kappa_r points per wavelength for 1 percent error; kappa_r grows with p (computed kappa_r: 0.39 for p = 2 up to 1.57 for p = 12, see the table)` |
| 671 | `a6048147` | `Row` | `Dispersion error of one-sided upwind schemes` | `one-sided first-order stencils have complex kappa': forward difference kappa' = sin(kappa) + i*(1 - cos(kappa)), backward difference kappa' = sin(kappa) - i*(1 - cos(kappa)); the imaginary part 2*sin(kappa/2)**2 is numerical dissipation (for u_t + c u_x = 0 with c > 0 the backward stencil damps, the forward stencil amplifies)` |


#### P04.C07 Compact (Pade, Lele) Schemes, Definitions  (leaves 672..679, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 672 | `5fcb0e3e` | `Rule` | `Compact First-Derivative Family (Lele 1992)` | `beta f'_(i-2) + alpha f'_(i-1) + f'_i + alpha f'_(i+1) + beta f'_(i+2) = a (f_(i+1) - f_(i-1))/(2h) + b (f_(i+2) - f_(i-2))/(4h) + c (f_(i+3) - f_(i-3))/(6h); implicit: a banded linear system for the f' values (tridiagonal when beta = 0, solved by the Thomas algorithm in O(N), pentadiagonal otherwise, cyclic variants for periodic grids)` |
| 673 | `4a85ee0b` | `Rule` | `Modified Wavenumber of the Compact Family` | `kappa'(kappa) = (a sin(kappa) + (b/2) sin(2 kappa) + (c/3) sin(3 kappa)) / (1 + 2 alpha cos(kappa) + 2 beta cos(2 kappa)) with kappa = k*h (substitute f = e**(i k x)); a rational function, hence the spectral-like resolution at fixed stencil width` |
| 674 | `122ac7f5` | `Rule` | `Lele Order Conditions (first derivative)` | `Taylor matching gives a + b + c = 1 + 2 alpha + 2 beta (2nd order), a + 4 b + 9 c = 6 (alpha + 4 beta) (4th), a + 16 b + 81 c = 10 (alpha + 16 beta) (6th), a + 64 b + 729 c = 14 (alpha + 64 beta) (8th), a + 256 b + 6561 c = 18 (alpha + 256 beta) (10th); with beta = c = 0 the 4th-order family is a = 2 (alpha + 2)/3, b = (4 alpha - 1)/3 and 6th order is reached exactly at alpha = 1/3` |
| 675 | `657f1175` | `Rule` | `Lele Second-Derivative Family` | `alpha f''_(i-1) + f''_i + alpha f''_(i+1) = a (f_(i+1) - 2 f_i + f_(i-1))/h**2 + b (f_(i+2) - 2 f_i + f_(i-2))/(4 h**2) + c (f_(i+3) - 2 f_i + f_(i-3))/(9 h**2), with (kappa'')**2 = (2a (1 - cos kappa) + (b/2)(1 - cos 2 kappa) + (2c/9)(1 - cos 3 kappa))/(1 + 2 alpha cos kappa + 2 beta cos 2 kappa)` |
| 676 | `487e62f8` | `Rule` | `Compact Midpoint Interpolation Family` | `alpha f_(i-1/2) + f_(i+1/2) + alpha f_(i+3/2) = a (f_i + f_(i+1))/2 + b (f_(i-1) + f_(i+2))/2 (+ c (f_(i-2) + f_(i+3))/2) with symbol 1 + 2 alpha cos(kappa) = a cos(kappa/2) + b cos(3 kappa/2) + c cos(5 kappa/2); used for staggered-to-collocated transfer and for compact filters` |
| 677 | `aa07004b` | `Rule` | `Compact Schemes Are Global` | `the derivative at one node depends on all f_j through the inverse of the banded matrix (decay rate ~ lambda**\|i-j\| with \|lambda\| = 2 - sqrt(3) = 0.268 for the Pade alpha = 1/4 matrix); truncation errors computed with periodic or boundary-closed systems; parallel solvers use domain decomposition with a Schur complement or the parallel-cyclic reduction algorithm` |
| 678 | `5ff095b7` | `Rule` | `Diagonal Dominance and Invertibility` | `the tridiagonal matrix tridiag(alpha, 1, alpha) is strictly diagonally dominant for \|alpha\| < 1/2, so the Thomas algorithm is stable; at alpha = 1/2 it is singular on odd-even modes; Lele schemes with alpha near 1/2 (e.g. the pentadiagonal 10th order, alpha = 1/2) rely on the beta terms for invertibility` |
| 679 | `9a2f5dc8` | `Rule` | `Compact Filters (Lele 1992, Gaitonde-Visbal)` | `low-pass filter alpha_f f^_(i-1) + f^_i + alpha_f f^_(i+1) = sum_(n=0..N) (a_n/2)(f_(i+n) + f_(i-n)) with transfer function T(kappa) = (sum a_n cos(n kappa))/(1 + 2 alpha_f cos kappa), a_0 = (11 + 10 alpha_f)/16, a_1 = (15 + 34 alpha_f)/32, a_2 = (-3 + 6 alpha_f)/16, a_3 = (1 - 2 alpha_f)/32 (6th order, -1/2 < alpha_f < 1/2, T(pi) = 0)` |


#### P04.C08 Compact First-Derivative Schemes (verified)  (leaves 680..688, 9 leaves)

| ord | key | kind | expression | coefficients; accuracy; modified wavenumber series; resolution kappa_r (\|kappa' - kappa\| <= 0.01, computed) |
|---:|:---|:---|:---|:---|
| | | | **Lele first-derivative family** | |
| 680 | `9faa24ae` | `Row` | `explicit 2nd order (alpha = beta = 0)` | `alpha = 0, beta = 0, a = 1, b = 0, c = 0; order 2, error C = 1/6 (approx - exact = C*h**2*f**(3)); kappa' = kappa - (1/6)*kappa**3 + (1/120)*kappa**5 + ...; kappa_r = 0.392` |
| 681 | `f259fa86` | `Row` | `explicit 4th order (alpha = beta = 0)` | `alpha = 0, beta = 0, a = 4/3, b = -1/3, c = 0; order 4, error C = -1/30 (approx - exact = C*h**4*f**(5)); kappa' = kappa - (1/30)*kappa**5 + (1/252)*kappa**7 + ...; kappa_r = 0.798` |
| 682 | `7f6bbe88` | `Row` | `explicit 6th order (alpha = beta = 0)` | `alpha = 0, beta = 0, a = 3/2, b = -3/5, c = 1/10; order 6, error C = 1/140 (approx - exact = C*h**6*f**(7)); kappa' = kappa - (1/140)*kappa**7 + (1/720)*kappa**9 + ...; kappa_r = 1.084` |
| 683 | `9c77ee77` | `Row` | `Pade tridiagonal 4th order (alpha = 1/4)` | `alpha = 1/4, beta = 0, a = 3/2, b = 0, c = 0; order 4, error C = -1/180 (approx - exact = C*h**4*f**(5)); kappa' = kappa - (1/180)*kappa**5 - (1/1512)*kappa**7 + ...; kappa_r = 1.093` |
| 684 | `e4b2e015` | `Row` | `tridiagonal 4th order (alpha = 2/5, one-parameter member a = 2(alpha+2)/3, b = (4 alpha - 1)/3)` | `alpha = 2/5, beta = 0, a = 8/5, b = 1/5, c = 0; order 4, error C = 1/270 (approx - exact = C*h**4*f**(5)); kappa' = kappa + (1/270)*kappa**5 - (1/6804)*kappa**7 + ...; kappa_r = 1.242` |
| 685 | `62048442` | `Row` | `tridiagonal 6th order (alpha = 1/3)` | `alpha = 1/3, beta = 0, a = 14/9, b = 1/9, c = 0; order 6, error C = 1/2100 (approx - exact = C*h**6*f**(7)); kappa' = kappa - (1/2100)*kappa**7 - (1/18000)*kappa**9 + ...; kappa_r = 1.486` |
| 686 | `71d9df00` | `Row` | `tridiagonal 8th order with c (alpha = 3/8)` | `alpha = 3/8, beta = 0, a = 25/16, b = 1/5, c = -1/80; order 8, error C = -1/17640 (approx - exact = C*h**8*f**(9)); kappa' = kappa - (1/17640)*kappa**9 - (1/226380)*kappa**11 + ...; kappa_r = 1.723` |
| 687 | `33bc0d40` | `Row` | `pentadiagonal 8th order (alpha = 4/9, beta = 1/36)` | `alpha = 4/9, beta = 1/36, a = 40/27, b = 25/54, c = 0; order 8, error C = -1/44100 (approx - exact = C*h**8*f**(9)); kappa' = kappa - (1/44100)*kappa**9 - (1/226380)*kappa**11 + ...; kappa_r = 1.824` |
| 688 | `121f31da` | `Row` | `pentadiagonal 10th order (alpha = 1/2, beta = 1/20)` | `alpha = 1/2, beta = 1/20, a = 17/12, b = 101/150, c = 1/100; order 10, error C = 1/582120 (approx - exact = C*h**10*f**(11)); kappa' = kappa - (1/582120)*kappa**11 - (1/2751840)*kappa**13 + ...; kappa_r = 2.021` |


#### P04.C09 Compact Second-Derivative and Interpolation Schemes (verified)  (leaves 689..699, 11 leaves)

| ord | key | kind | expression | coefficients; accuracy; modified wavenumber; resolution |
|---:|:---|:---|:---|:---|
| | | | **Lele second-derivative family** | |
| 689 | `a6070ebd` | `Row` | `explicit 2nd order` | `alpha = 0, beta = 0, a = 1, b = 0, c = 0; order 2; (kappa'')**2 = kappa**2 - (1/12)*kappa**4 + (1/360)*kappa**6 + ...; kappa_r = 0.622` |
| 690 | `68fd96e0` | `Row` | `tridiagonal 4th order (alpha = 1/10)` | `alpha = 1/10, beta = 0, a = 6/5, b = 0, c = 0; order 4; (kappa'')**2 = kappa**2 - (1/240)*kappa**6 - (1/6048)*kappa**8 + ...; kappa_r = 1.351` |
| 691 | `8f81ec1e` | `Row` | `tridiagonal 6th order (alpha = 2/11)` | `alpha = 2/11, beta = 0, a = 12/11, b = 3/11, c = 0; order 6; (kappa'')**2 = kappa**2 - (23/75600)*kappa**8 - (1/54000)*kappa**10 + ...; kappa_r = 1.777` |
| 692 | `976e3287` | `Row` | `pentadiagonal 8th order (alpha = 344/1179, beta = 23/2358)` | `alpha = 344/1179, beta = 23/2358, a = 320/393, b = 310/393, c = 0; order 8; (kappa'')**2 = kappa**2 - (79/4762800)*kappa**10 - (2633/1320248160)*kappa**12 + ...; kappa_r = 2.092` |
| | | | **Compact midpoint interpolation (staggered to collocated)** | |
| 693 | `989fd695` | `Row` | `4th order (alpha = 1/6)` | `alpha = 1/6, a = 4/3, b = 0 (weights a/2 on f_i, f_(i+1) and b/2 on f_(i-1), f_(i+2)); ratio of symbols = 1 - 1/128*kappa**4 + ... (order 4)` |
| 694 | `054f62ec` | `Row` | `6th order (alpha = 3/10)` | `alpha = 3/10, a = 3/2, b = 1/10 (weights a/2 on f_i, f_(i+1) and b/2 on f_(i-1), f_(i+2)); ratio of symbols = 1 - 1/2048*kappa**6 + ... (order 6)` |
| | | | **Boundary closures (one-sided compact)** | |
| 695 | `cd934d3a` | `Row` | `first-derivative boundary closure, alpha = 0: f'_0 = (f_1 - f_0)/h` | `coefficients (a, b, ...) = [-1, 1]; exact for polynomials of degree <= 1 (order 1)` |
| 696 | `3e8f9fbd` | `Row` | `first-derivative boundary closure, alpha = 0: f'_0 explicit 3-point` | `coefficients (a, b, ...) = [-3/2, 2, -1/2]; exact for polynomials of degree <= 2 (order 2)` |
| 697 | `fc77d0ba` | `Row` | `first-derivative boundary closure, alpha = 2: f'_0 + 2 f'_1 = (a f_0 + b f_1 + c f_2)/h` | `coefficients (a, b, ...) = [-5/2, 2, 1/2]; exact for polynomials of degree <= 3 (order 3)` |
| 698 | `8ac93dcf` | `Row` | `first-derivative boundary closure, alpha = 3: f'_0 + 3 f'_1 = (a f_0 + b f_1 + c f_2 + d f_3)/h` | `coefficients (a, b, ...) = [-17/6, 3/2, 3/2, -1/6]; exact for polynomials of degree <= 4 (order 4)` |
| 699 | `450a3aa4` | `Row` | `second-derivative boundary closure f''_0 + 11 f''_1 = (a f_0 + b f_1 + c f_2 + d f_3)/h**2` | `a = 13, b = -27, c = 15, d = -1; exact for polynomials of degree <= 4 (checked), third-order accurate truncation` |


#### P04.C10 Dispersion-Relation-Preserving (DRP) Optimised Stencils  (leaves 700..701, 2 leaves)

| ord | key | kind | expression | coefficients a_j (f'_i ~ (1/h) sum_j a_j f_(i+j), a_(-j) = -a_j, a_0 = 0); accuracy; resolution |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 700 | `e1c4a16f` | `Row` | `Tam-Webb 7-point DRP (4th order conditions imposed, remaining freedom optimised over kappa)` | `a_1..a_3 = 0.770882380518, -0.166705904415, 0.020843142770 (fractions of 10**12 as quoted); sum_j j a_j reproduces 1 to 1e-9; kappa_r(0.01) = 1.247, kappa_r(0.001) = 1.059; compare central 6th order (7 points): 1.084` |
| 701 | `c4052781` | `Row` | `Bogey-Bailly 11-point DRP (4th order, optimised)` | `a_1..a_5 = 0.872756993962, -0.286511173973, 0.090320001280, -0.020779405824, 0.002484594688 (fractions of 10**12 as quoted); sum_j j a_j reproduces 1 to 1e-9; kappa_r(0.01) = 1.742, kappa_r(0.001) = 1.573; compare central 6th order (7 points): 1.084` |


#### P04.C11 Summation-by-Parts (SBP) Operators  (leaves 702..708, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 702 | `faeab1c0` | `Rule` | `SBP Definition (Kreiss-Scherer)` | `a matrix D approximating d/dx on the grid x_0..x_(N-1) is an SBP operator if D = H**(-1) Q with H symmetric positive definite (the norm, defines (u,v)_H = u^T H v) and Q + Q^T = B = diag(-1, 0, ..., 0, 1); equivalently (D u, v)_H + (u, D v)_H = u_(N-1) v_(N-1) - u_0 v_0, the discrete integration by parts` |
| 703 | `ca816af2` | `Rule` | `SBP Energy Estimate` | `for u_t + D u = (boundary penalty terms) the identity d/dt \|\|u\|\|_H**2 = -(u_(N-1)**2 - u_0**2) + penalty terms gives a semidiscrete energy estimate without any assumption on the interior stencil; simultaneous approximation terms (SAT) impose boundary and interface conditions weakly while preserving the estimate` |
| 704 | `3f5657e1` | `Rule` | `Accuracy Pairs (diagonal norm)` | `diagonal-norm SBP first-derivative operators with interior order 2p have boundary-closure order p: (2,1), (4,2), (6,3), (8,4) (Kreiss-Scherer 1974, Strand 1994); block-norm (non-diagonal H) operators reach boundary order 2p-1 (Strand 1994), with the cost of non-diagonal quadrature; global convergence rate is p+1 for diagonal norms` |
| 705 | `5d073dba` | `Rule` | `SBP Norm as Quadrature` | `H = h*diag(h_i) acts as a quadrature rule: sum_i H_ii f(x_i) approximates integral f; exactness degree = 1 for the 2nd-order trapezoidal norm and 3 for the 4th-order diagonal norm (computed on a 16-point grid); 1^T H D u = u_(N-1) - u_0 holds for all u (exact telescoping)` |
| 706 | `baa65e62` | `Rule` | `SBP Second Derivative (Mattsson-Nordstrom)` | `D_2 = H**(-1) (-M + B S) with M = D_1^T H D_1 + R symmetric positive semidefinite (narrow-stencil variants give M = D^T H C D for a positive diagonal C) and S a boundary first-derivative stencil; (u, D_2 v)_H = -u^T M v + u_(N-1) (S v)_(N-1) - u_0 (S v)_0 (discrete Green identity)` |
| 707 | `900c6a60` | `Rule` | `SBP Properties of the Operators Below: both operators are exact for constants and linear functions in all rows (D 1 = 0, D x = 1), the 4th-order operator is exact for polynomials of degree 2 in the boundary rows and degree 4 in interior rows; the SBP identity H D + D^T H = diag(-1,0,...,0,1) was checked exactly on 12 and 16 point grids; h scaling: D` | `D/h, H -> h H` |
| 708 | `ee2b9ee7` | `Rule` | `SBP Operators on Curvilinear Grids` | `with metric J (volume), H_J = J H and D_x = J**(-1) (D)(metric terms): the SBP property is preserved when the metric terms satisfy discrete geometric conservation laws (freestream preservation); skew-symmetric splitting of variable-coefficient convective terms mimics integration by parts: (1/2)(D(a u) + a D u) is energy stable` |


#### P04.C12 SBP Operator Matrices (exact, h = 1)  (leaves 709..720, 12 leaves)

| ord | key | kind | expression | content |
|---:|:---|:---|:---|:---|
| | | | **Second-order SBP first derivative (N >= 3)** | |
| 709 | `f949c3e4` | `Row` | `norm H (times h)` | `diag(1/2, 1, 1, ..., 1, 1/2) (trapezoidal rule)` |
| 710 | `97d05326` | `Row` | `rows of D (times 1/h)` | `row 0: [-1, 1, 0, ...]; interior row i: [-1/2, 0, 1/2] on columns i-1..i+1; row N-1: [..., 0, -1, 1]` |
| 711 | `6768349f` | `Row` | `Q = H D` | `Q = (1/2) times the antisymmetric central difference matrix, plus -1/2 at (0,0) and +1/2 at (N-1,N-1); Q + Q^T = diag(-1,0,...,0,1)` |
| | | | **Fourth-order SBP first derivative (N >= 8)** | |
| 712 | `f949c3e4` | `Row` | `norm H (times h)` | `diag(17/48, 59/48, 43/48, 49/48, 1, ..., 1, 49/48, 43/48, 59/48, 17/48)` |
| 713 | `17a0fb8a` | `Row` | `row 0 of D (times 1/h) on columns 0..3` | `[-24/17, 59/34, -4/17, -3/34]` |
| 714 | `dd14444a` | `Row` | `row 1 of D (times 1/h) on columns 0..2` | `[-1/2, 0, 1/2]` |
| 715 | `22d6b9a5` | `Row` | `row 2 of D (times 1/h) on columns 0..4` | `[4/43, -59/86, 0, 59/86, -4/43]` |
| 716 | `e06556fd` | `Row` | `row 3 of D (times 1/h) on columns 0..5` | `[3/98, 0, -59/98, 0, 32/49, -4/49]` |
| 717 | `ed5eae07` | `Row` | `row 4 of D (times 1/h) on columns 2..6` | `[1/12, -2/3, 0, 2/3, -1/12]` |
| 718 | `32f41806` | `Row` | `row 5 of D (times 1/h) on columns 3..7` | `[1/12, -2/3, 0, 2/3, -1/12]` |
| 719 | `3f2a6d4e` | `Row` | `rows 4 .. N-5 of D (times 1/h)` | `interior fourth-order central stencil [1/12, -2/3, 0, 2/3, -1/12] on columns i-2..i+2 (rows 4 and 5 are already interior, the antisymmetry of Q fixes their entries); the last 4 rows are the mirror image with sign change: D[N-1-i][N-1-j] = -D[i][j]` |
| 720 | `9493a675` | `Row` | `Accuracy of the 4th-order operator` | `exact for degree <= 4 in interior rows (central), degree <= 2 in rows 0..3 (and 12..15 for N = 16); boundary truncation error O(h**2) in rows 0..3, global rate O(h**3) for energy-stable problems (diagonal norm)` |


#### P04.C13 Non-Uniform and Stretched Grids  (leaves 721..728, 8 leaves)

| ord | key | kind | expression | weights and error |
|---:|:---|:---|:---|:---|
| | | | **Three-point formulas, h1 = x_i - x_(i-1), h2 = x_(i+1) - x_i** | |
| 721 | `9c06de02` | `Row` | `first derivative, 3 points` | `f'(x_i) ~ -h2/(h1 (h1 + h2)) f_(i-1) + (h2 - h1)/(h1 h2) f_i + h1/(h2 (h1 + h2)) f_(i+1); error +(h1 h2/6) f'''(x_i) + O(h**3) (second order for any smooth grid)` |
| 722 | `c5efd24e` | `Row` | `second derivative, 3 points` | `f''(x_i) ~ 2/(h1 (h1 + h2)) f_(i-1) - 2/(h1 h2) f_i + 2/(h2 (h1 + h2)) f_(i+1); error ((h2 - h1)/3) f'''(x_i) + ((h1**2 - h1 h2 + h2**2)/12) f''''(x_i) + ...; the leading term is first order unless h2 = h1` |
| 723 | `74786e24` | `Row` | `second derivative on smoothly varying grid` | `if h2 - h1 = O(h**2) (a smooth map x(xi) with uniform xi-spacing: h2 - h1 = x'' dxi**2 + ...) the first-order error term is O(h**2) (supraconvergence, Kreiss-Manteuffel-Swartz-Wendroff-White: second-order global convergence despite first-order truncation)` |
| 724 | `d7a6ec7a` | `Row` | `First-derivative weights on an arbitrary grid (any number of points)` | `w_j = l_j'(x_i) = prod_(m != j, i)(x_i - x_m) / prod_(m != j)(x_j - x_m) for j != i, and w_i = sum_(k != i) 1/(x_i - x_k) (differentiation matrix entries from the Lagrange basis); order n-1 for n points, order n for symmetric placement` |
| 725 | `45899832` | `Row` | `stretched-grid derivative by coordinate map` | `x = x(xi), f_x = f_xi / x_xi, f_xx = (f_xixi - (x_xixi/x_xi) f_xi)/x_xi**2; central differences in xi (uniform step) of both factors give second-order schemes in x (metric terms from analytic x(xi) or from the same differences)` |
| 726 | `9d15887d` | `Row` | `Geometric stretching grid x_(i+1) - x_i = r (x_i - x_(i-1))` | `with ratio r = h2/h1: first-derivative weights (-r/(1+r), (r-1)/r, 1/(r(1+r)))/h1; second-derivative weights (2/(1+r), -2/r, 2/(r(1+r)))/h1**2; error constant for f'': (r - 1) h1/3 (first order in h1 unless r - 1 = O(h1))` |
| 727 | `b6b88d04` | `Row` | `Second-derivative stencil with weights summing to zero and exactness of quadratics` | `any non-uniform second-derivative stencil on n points has order n-2 in general (n-1 for symmetric spacing, since the odd error term vanishes); at the boundary one-sided non-uniform stencils lose one order relative to the interior` |
| 728 | `d4001270` | `Row` | `Lagrange differentiation matrix D_ij on arbitrary nodes` | `D_ij = (w_j/w_i)/(x_i - x_j) for i != j, D_ii = -sum_(j != i) D_ij (barycentric weights w); D_ij f_j gives the derivative of the interpolating polynomial (rows sum to zero); second derivative D^(2) = D**2 (or Fornberg weights for local stencils)` |


#### P04.C14 Backward Difference Stencils on a Uniform Grid  (leaves 729..752, 24 leaves)

| ord | key | kind | expression | weights w_(-(d+p-1)..0) in h**(-d) sum_j w_j f(x + j*h) ; error constant C (approximation - exact = C*h**p*f**(d+p)(x) + ...) |
|---:|:---|:---|:---|:---|
| | | | **Backward stencils for f**(1)** | |
| 729 | `bff36179` | `Row` | `d = 1, p = 1 (2 points)` | `w = [-1, 1]; C = -1/2` |
| 730 | `ea25ba63` | `Row` | `d = 1, p = 2 (3 points)` | `w = [1/2, -2, 3/2]; C = -1/3` |
| 731 | `e8635f75` | `Row` | `d = 1, p = 3 (4 points)` | `w = [-1/3, 3/2, -3, 11/6]; C = -1/4` |
| 732 | `7c145c23` | `Row` | `d = 1, p = 4 (5 points)` | `w = [1/4, -4/3, 3, -4, 25/12]; C = -1/5` |
| 733 | `2dc9f4c9` | `Row` | `d = 1, p = 5 (6 points)` | `w = [-1/5, 5/4, -10/3, 5, -5, 137/60]; C = -1/6` |
| 734 | `01534d83` | `Row` | `d = 1, p = 6 (7 points)` | `w = [1/6, -6/5, 15/4, -20/3, 15/2, -6, 49/20]; C = -1/7` |
| | | | **Backward stencils for f**(2)** | |
| 735 | `4bd40063` | `Row` | `d = 2, p = 1 (3 points)` | `w = [1, -2, 1]; C = -1` |
| 736 | `3526f4f7` | `Row` | `d = 2, p = 2 (4 points)` | `w = [-1, 4, -5, 2]; C = -11/12` |
| 737 | `71222bef` | `Row` | `d = 2, p = 3 (5 points)` | `w = [11/12, -14/3, 19/2, -26/3, 35/12]; C = -5/6` |
| 738 | `d5f29eeb` | `Row` | `d = 2, p = 4 (6 points)` | `w = [-5/6, 61/12, -13, 107/6, -77/6, 15/4]; C = -137/180` |
| 739 | `63019383` | `Row` | `d = 2, p = 5 (7 points)` | `w = [137/180, -27/5, 33/2, -254/9, 117/4, -87/5, 203/45]; C = -7/10` |
| 740 | `89961f5f` | `Row` | `d = 2, p = 6 (8 points)` | `w = [-7/10, 1019/180, -201/10, 41, -949/18, 879/20, -223/10, 469/90]; C = -363/560` |
| | | | **Backward stencils for f**(3)** | |
| 741 | `d7562db1` | `Row` | `d = 3, p = 1 (4 points)` | `w = [-1, 3, -3, 1]; C = -3/2` |
| 742 | `8a971a4b` | `Row` | `d = 3, p = 2 (5 points)` | `w = [3/2, -7, 12, -9, 5/2]; C = -7/4` |
| 743 | `460289f1` | `Row` | `d = 3, p = 3 (6 points)` | `w = [-7/4, 41/4, -49/2, 59/2, -71/4, 17/4]; C = -15/8` |
| 744 | `5aa2c6a7` | `Row` | `d = 3, p = 4 (7 points)` | `w = [15/8, -13, 307/8, -62, 461/8, -29, 49/8]; C = -29/15` |
| 745 | `8d39db29` | `Row` | `d = 3, p = 5 (8 points)` | `w = [-29/15, 1849/120, -268/5, 2545/24, -389/3, 3929/40, -638/15, 967/120]; C = -469/240` |
| 746 | `b6f7bcd3` | `Row` | `d = 3, p = 6 (9 points)` | `w = [469/240, -527/30, 561/8, -4891/30, 1457/6, -2391/10, 18353/120, -349/6, 801/80]; C = -29531/15120` |
| | | | **Backward stencils for f**(4)** | |
| 747 | `5354cd47` | `Row` | `d = 4, p = 1 (5 points)` | `w = [1, -4, 6, -4, 1]; C = -2` |
| 748 | `6b25942f` | `Row` | `d = 4, p = 2 (6 points)` | `w = [-2, 11, -24, 26, -14, 3]; C = -17/6` |
| 749 | `12696517` | `Row` | `d = 4, p = 3 (7 points)` | `w = [17/6, -19, 107/2, -242/3, 137/2, -31, 35/6]; C = -7/2` |
| 750 | `ac8a7b27` | `Row` | `d = 4, p = 4 (8 points)` | `w = [-7/2, 82/3, -185/2, 176, -1219/6, 142, -111/2, 28/3]; C = -967/240` |
| 751 | `cead854f` | `Row` | `d = 4, p = 5 (9 points)` | `w = [967/240, -536/15, 2803/20, -4772/15, 10993/24, -2144/5, 15289/60, -1316/15, 1069/80]; C = -89/20` |
| 752 | `c560a7c8` | `Row` | `d = 4, p = 6 (10 points)` | `w = [-89/20, 10579/240, -2939/15, 10279/20, -5273/6, 122249/120, -4013/5, 24901/60, -7667/60, 285/16]; C = -4523/945` |


#### P04.C15 Central Stencils for Fifth to Eighth Derivatives  (leaves 753..758, 6 leaves)

| ord | key | kind | expression | weights w_(-m..m) ; error constant C |
|---:|:---|:---|:---|:---|
| | | | **Central stencils for f**(7)** | |
| 753 | `8848b99b` | `Row` | `d = 7, p = 2 (9 points)` | `w = [-1/2, 3, -7, 7, 0, -7, 7, -3, 1/2]; C = 5/12` |
| 754 | `1cce12ce` | `Row` | `d = 7, p = 4 (11 points)` | `w = [5/24, -13/6, 69/8, -17, 63/4, 0, -63/4, 17, -69/8, 13/6, -5/24]; C = -31/240` |
| 755 | `3fffef46` | `Row` | `d = 7, p = 6 (13 points)` | `w = [-31/480, 41/48, -601/120, 755/48, -885/32, 971/40, 0, -971/40, 885/32, -755/48, 601/120, -41/48, 31/480]; C = 311/8640` |
| | | | **Central stencils for f**(8)** | |
| 756 | `88da824c` | `Row` | `d = 8, p = 2 (9 points)` | `w = [1, -8, 28, -56, 70, -56, 28, -8, 1]; C = 1/3` |
| 757 | `21a44153` | `Row` | `d = 8, p = 4 (11 points)` | `w = [-1/3, 13/3, -23, 68, -126, 154, -126, 68, -23, 13/3, -1/3]; C = -31/360` |
| 758 | `684789af` | `Row` | `d = 8, p = 6 (13 points)` | `w = [31/360, -41/30, 601/60, -755/18, 885/8, -971/5, 7007/30, -971/5, 885/8, -755/18, 601/60, -41/30, 31/360]; C = 311/15120` |


#### P04.C16 Additional Biased Stencils  (leaves 759..813, 55 leaves)

| ord | key | kind | expression | weights w_(-s..N-1-s) ; order p, constant C |
|---:|:---|:---|:---|:---|
| | | | **Left-biased stencils (s > N/2 - 1 mirrors of the earlier table) for f**(1)** | |
| 759 | `a7870df0` | `Row` | `d = 1, N = 4, s = 2` | `w = [1/6, -1, 1/2, 1/3]; p = 3, C = 1/12` |
| 760 | `a83da974` | `Row` | `d = 1, N = 5, s = 3` | `w = [-1/12, 1/2, -3/2, 5/6, 1/4]; p = 4, C = 1/20` |
| 761 | `eb39bf9d` | `Row` | `d = 1, N = 6, s = 3` | `w = [-1/30, 1/4, -1, 1/3, 1/2, -1/20]; p = 5, C = -1/60` |
| 762 | `e439b498` | `Row` | `d = 1, N = 6, s = 4` | `w = [1/20, -1/3, 1, -2, 13/12, 1/5]; p = 5, C = 1/30` |
| 763 | `6b50c807` | `Row` | `d = 1, N = 7, s = 4` | `w = [1/60, -2/15, 1/2, -4/3, 7/12, 2/5, -1/30]; p = 6, C = -1/105` |
| 764 | `6a50c674` | `Row` | `d = 1, N = 7, s = 5` | `w = [-1/30, 1/4, -5/6, 5/3, -5/2, 77/60, 1/6]; p = 6, C = 1/42` |
| 765 | `0547f296` | `Row` | `d = 1, N = 8, s = 4` | `w = [1/140, -1/15, 3/10, -1, 1/4, 3/5, -1/10, 1/105]; p = 7, C = 1/280` |
| 766 | `0647f429` | `Row` | `d = 1, N = 8, s = 5` | `w = [-1/105, 1/12, -1/3, 5/6, -5/3, 47/60, 1/3, -1/42]; p = 7, C = -1/168` |
| 767 | `0347ef70` | `Row` | `d = 1, N = 8, s = 6` | `w = [1/42, -1/5, 3/4, -5/3, 5/2, -3, 29/20, 1/7]; p = 7, C = 1/56` |
| 768 | `edd152b2` | `Row` | `d = 1, N = 9, s = 5` | `w = [-1/280, 1/28, -1/6, 1/2, -5/4, 9/20, 1/2, -1/14, 1/168]; p = 8, C = 1/504` |
| 769 | `ecd1511f` | `Row` | `d = 1, N = 9, s = 6` | `w = [1/168, -2/35, 1/4, -2/3, 5/4, -2, 19/20, 2/7, -1/56]; p = 8, C = -1/252` |
| 770 | `ebd14f8c` | `Row` | `d = 1, N = 9, s = 7` | `w = [-1/56, 1/6, -7/10, 7/4, -35/12, 7/2, -7/2, 223/140, 1/8]; p = 8, C = 1/72` |
| | | | **Left-biased stencils (s > N/2 - 1 mirrors of the earlier table) for f**(2)** | |
| 771 | `4263b811` | `Row` | `d = 2, N = 4, s = 2` | `w = [0, 1, -2, 1]; p = 2, C = 1/12` |
| 772 | `c3f41a8d` | `Row` | `d = 2, N = 5, s = 3` | `w = [-1/12, 1/3, 1/2, -5/3, 11/12]; p = 3, C = 1/12` |
| 773 | `1a43efe4` | `Row` | `d = 2, N = 6, s = 3` | `w = [0, -1/12, 4/3, -5/2, 4/3, -1/12]; p = 4, C = -1/90` |
| 774 | `1943ee51` | `Row` | `d = 2, N = 6, s = 4` | `w = [1/12, -1/2, 7/6, -1/3, -5/4, 5/6]; p = 4, C = 13/180` |
| 775 | `1df79112` | `Row` | `d = 2, N = 7, s = 4` | `w = [1/90, -1/15, 1/12, 10/9, -7/3, 19/15, -13/180]; p = 5, C = -1/90` |
| 776 | `1ef792a5` | `Row` | `d = 2, N = 7, s = 5` | `w = [-13/180, 31/60, -19/12, 47/18, -17/12, -49/60, 137/180]; p = 5, C = 11/180` |
| 777 | `3544ff4b` | `Row` | `d = 2, N = 8, s = 4` | `w = [0, 1/90, -3/20, 3/2, -49/18, 3/2, -3/20, 1/90]; p = 6, C = 1/560` |
| 778 | `3444fdb8` | `Row` | `d = 2, N = 8, s = 5` | `w = [-1/90, 4/45, -3/10, 17/36, 13/18, -21/10, 107/90, -11/180]; p = 6, C = -47/5040` |
| 779 | `37450271` | `Row` | `d = 2, N = 8, s = 6` | `w = [11/180, -1/2, 9/5, -67/18, 19/4, -27/10, -7/18, 7/10]; p = 6, C = 29/560` |
| 780 | `2356879f` | `Row` | `d = 2, N = 9, s = 5` | `w = [-1/560, 1/70, -7/180, -1/20, 11/8, -118/45, 29/20, -19/140, 47/5040]; p = 7, C = 1/560` |
| 781 | `24568932` | `Row` | `d = 2, N = 9, s = 6` | `w = [47/5040, -3/35, 7/20, -37/45, 9/8, 1/5, -331/180, 39/35, -29/560]; p = 7, C = -19/2520` |
| 782 | `25568ac5` | `Row` | `d = 2, N = 9, s = 7` | `w = [-29/560, 599/1260, -39/20, 47/10, -529/72, 153/20, -83/20, 8/315, 363/560]; p = 7, C = 223/5040` |
| | | | **Left-biased stencils (s > N/2 - 1 mirrors of the earlier table) for f**(3)** | |
| 783 | `1bddcae2` | `Row` | `d = 3, N = 5, s = 3` | `w = [1/2, -3, 6, -5, 3/2]; p = 2, C = -1/4` |
| 784 | `16ddc303` | `Row` | `d = 3, N = 5, s = 4` | `w = [3/2, -7, 12, -9, 5/2]; p = 2, C = -7/4` |
| 785 | `939e1c17` | `Row` | `d = 3, N = 6, s = 3` | `w = [1/4, -7/4, 7/2, -5/2, 1/4, 1/4]; p = 3, C = 1/8` |
| 786 | `909e175e` | `Row` | `d = 3, N = 6, s = 4` | `w = [-1/4, 7/4, -11/2, 17/2, -25/4, 7/4]; p = 3, C = -1/8` |
| 787 | `919e18f1` | `Row` | `d = 3, N = 6, s = 5` | `w = [-7/4, 41/4, -49/2, 59/2, -71/4, 17/4]; p = 3, C = -15/8` |
| 788 | `e29e6fed` | `Row` | `d = 3, N = 7, s = 4` | `w = [-1/8, 1, -29/8, 6, -35/8, 1, 1/8]; p = 4, C = 1/15` |
| 789 | `e19e6e5a` | `Row` | `d = 3, N = 7, s = 5` | `w = [1/8, -1, 29/8, -8, 83/8, -7, 15/8]; p = 4, C = -7/120` |
| 790 | `e09e6cc7` | `Row` | `d = 3, N = 7, s = 6` | `w = [15/8, -13, 307/8, -62, 461/8, -29, 49/8]; p = 4, C = -29/15` |
| 791 | `e528e510` | `Row` | `d = 3, N = 8, s = 4` | `w = [-7/120, 8/15, -89/40, 11/3, -49/24, -2/5, 71/120, -1/15]; p = 5, C = -7/240` |
| 792 | `e628e6a3` | `Row` | `d = 3, N = 8, s = 5` | `w = [1/15, -71/120, 12/5, -143/24, 25/3, -231/40, 22/15, 7/120]; p = 5, C = 3/80` |
| 793 | `e728e836` | `Row` | `d = 3, N = 8, s = 6` | `w = [-7/120, 8/15, -89/40, 17/3, -241/24, 58/5, -889/120, 29/15]; p = 5, C = -1/48` |
| 794 | `e828e9c9` | `Row` | `d = 3, N = 8, s = 7` | `w = [-29/15, 1849/120, -268/5, 2545/24, -389/3, 3929/40, -638/15, 967/120]; p = 5, C = -469/240` |
| | | | **Left-biased stencils (s > N/2 - 1 mirrors of the earlier table) for f**(4)** | |
| 795 | `b6a5a226` | `Row` | `d = 4, N = 6, s = 3` | `w = [0, 1, -4, 6, -4, 1]; p = 2, C = 1/6` |
| 796 | `b9a5a6df` | `Row` | `d = 4, N = 6, s = 4` | `w = [-1, 6, -14, 16, -9, 2]; p = 2, C = -5/6` |
| 797 | `b8a5a54c` | `Row` | `d = 4, N = 6, s = 5` | `w = [-2, 11, -24, 26, -14, 3]; p = 2, C = -17/6` |
| 798 | `5004c550` | `Row` | `d = 4, N = 7, s = 4` | `w = [-1/6, 1, -3/2, -2/3, 7/2, -3, 5/6]; p = 3, C = 1/6` |
| 799 | `5104c6e3` | `Row` | `d = 4, N = 7, s = 5` | `w = [5/6, -6, 37/2, -92/3, 57/2, -14, 17/6]; p = 3, C = -2/3` |
| 800 | `5204c876` | `Row` | `d = 4, N = 7, s = 6` | `w = [17/6, -19, 107/2, -242/3, 137/2, -31, 35/6]; p = 3, C = -7/2` |
| 801 | `66c7052d` | `Row` | `d = 4, N = 8, s = 4` | `w = [0, -1/6, 2, -13/2, 28/3, -13/2, 2, -1/6]; p = 4, C = -7/240` |
| 802 | `65c7039a` | `Row` | `d = 4, N = 8, s = 5` | `w = [1/6, -4/3, 9/2, -22/3, 31/6, 0, -11/6, 2/3]; p = 4, C = 11/80` |
| 803 | `64c70207` | `Row` | `d = 4, N = 8, s = 6` | `w = [-2/3, 11/2, -20, 251/6, -54, 85/2, -56/3, 7/2]; p = 4, C = -127/240` |
| 804 | `63c70074` | `Row` | `d = 4, N = 8, s = 7` | `w = [-7/2, 82/3, -185/2, 176, -1219/6, 142, -111/2, 28/3]; p = 4, C = -967/240` |
| 805 | `fc79f931` | `Row` | `d = 4, N = 9, s = 5` | `w = [7/240, -7/30, 13/20, 11/30, -107/24, 77/10, -341/60, 53/30, -11/80]; p = 5, C = -7/240` |
| 806 | `f979f478` | `Row` | `d = 4, N = 9, s = 6` | `w = [-11/80, 19/15, -311/60, 61/5, -407/24, 193/15, -77/20, -11/15, 127/240]; p = 5, C = 13/120` |
| 807 | `fa79f60b` | `Row` | `d = 4, N = 9, s = 7` | `w = [127/240, -49/10, 1219/60, -1489/30, 631/8, -2509/30, 3439/60, -229/10, 967/240]; p = 5, C = -101/240` |
| 808 | `f779f152` | `Row` | `d = 4, N = 9, s = 8` | `w = [967/240, -536/15, 2803/20, -4772/15, 10993/24, -2144/5, 15289/60, -1316/15, 1069/80]; p = 5, C = -89/20` |
| | | | **Upwind-biased first-derivative stencils (wave propagation to the right, flow from the left)** | |
| 809 | `554e6256` | `Row` | `N = 3 points on offsets -1..1` | `w = [-1/2, 0, 1/2]; p = 2, C = 1/6` |
| 810 | `936abd44` | `Row` | `N = 4 points on offsets -2..1` | `w = [1/6, -1, 1/2, 1/3]; p = 3, C = 1/12` |
| 811 | `03dbdc3a` | `Row` | `N = 5 points on offsets -3..1` | `w = [-1/12, 1/2, -3/2, 5/6, 1/4]; p = 4, C = 1/20` |
| 812 | `9a04adb4` | `Row` | `N = 6 points on offsets -4..1` | `w = [1/20, -1/3, 1, -2, 13/12, 1/5]; p = 5, C = 1/30` |
| 813 | `1b9d14ae` | `Row` | `N = 7 points on offsets -5..1` | `w = [-1/30, 1/4, -5/6, 5/3, -5/2, 77/60, 1/6]; p = 6, C = 1/42` |


#### P04.C17 Interpolation and Derivative Weights at Fractional Points  (leaves 814..834, 21 leaves)

| ord | key | kind | expression | weights (index order of the node list) |
|---:|:---|:---|:---|:---|
| | | | **nodes -1,0,1,2 at p = 1/4** | |
| 814 | `1f63c3df` | `Row` | `f**(0)(x_0 + p h) h**0` | `[-7/128, 105/128, 35/128, -5/128]` |
| 815 | `740a7ef5` | `Row` | `f**(1)(x_0 + p h) h**1` | `[-11/96, -29/32, 37/32, -13/96]` |
| 816 | `35d22a2f` | `Row` | `f**(2)(x_0 + p h) h**2` | `[3/4, -5/4, 1/4, 1/4]` |
| | | | **nodes -1,0,1,2 at p = 1/3** | |
| 817 | `1f63c3df` | `Row` | `f**(0)(x_0 + p h) h**0` | `[-5/81, 20/27, 10/27, -4/81]` |
| 818 | `740a7ef5` | `Row` | `f**(1)(x_0 + p h) h**1` | `[-1/18, -1, 7/6, -1/9]` |
| 819 | `35d22a2f` | `Row` | `f**(2)(x_0 + p h) h**2` | `[2/3, -1, 0, 1/3]` |
| | | | **nodes -1,0,1,2 at p = 1/2** | |
| 820 | `1f63c3df` | `Row` | `f**(0)(x_0 + p h) h**0` | `[-1/16, 9/16, 9/16, -1/16]` |
| 821 | `740a7ef5` | `Row` | `f**(1)(x_0 + p h) h**1` | `[1/24, -9/8, 9/8, -1/24]` |
| 822 | `35d22a2f` | `Row` | `f**(2)(x_0 + p h) h**2` | `[1/2, -1/2, -1/2, 1/2]` |
| | | | **nodes -1,0,1,2 at p = 2/3** | |
| 823 | `1f63c3df` | `Row` | `f**(0)(x_0 + p h) h**0` | `[-4/81, 10/27, 20/27, -5/81]` |
| 824 | `740a7ef5` | `Row` | `f**(1)(x_0 + p h) h**1` | `[1/9, -7/6, 1, 1/18]` |
| 825 | `35d22a2f` | `Row` | `f**(2)(x_0 + p h) h**2` | `[1/3, 0, -1, 2/3]` |
| | | | **nodes -1,0,1,2 at p = 3/4** | |
| 826 | `1f63c3df` | `Row` | `f**(0)(x_0 + p h) h**0` | `[-5/128, 35/128, 105/128, -7/128]` |
| 827 | `740a7ef5` | `Row` | `f**(1)(x_0 + p h) h**1` | `[13/96, -37/32, 29/32, 11/96]` |
| 828 | `35d22a2f` | `Row` | `f**(2)(x_0 + p h) h**2` | `[1/4, 1/4, -5/4, 3/4]` |
| | | | **nodes -2..3 at p = 1/4** | |
| 829 | `1f63c3df` | `Row` | `f**(0)(x_0 + p h) h**0` | `[77/8192, -693/8192, 3465/4096, 1155/4096, -495/8192, 63/8192]` |
| 830 | `740a7ef5` | `Row` | `f**(1)(x_0 + p h) h**1` | `[731/30720, -377/2048, -887/1024, 3733/3072, -439/2048, 263/10240]` |
| | | | **nodes -2..3 at p = 1/2** | |
| 831 | `1f63c3df` | `Row` | `f**(0)(x_0 + p h) h**0` | `[3/256, -25/256, 75/128, 75/128, -25/256, 3/256]` |
| 832 | `740a7ef5` | `Row` | `f**(1)(x_0 + p h) h**1` | `[-3/640, 25/384, -75/64, 75/64, -25/384, 3/640]` |
| | | | **nodes -2..3 at p = 3/4** | |
| 833 | `1f63c3df` | `Row` | `f**(0)(x_0 + p h) h**0` | `[63/8192, -495/8192, 1155/4096, 3465/4096, -693/8192, 77/8192]` |
| 834 | `740a7ef5` | `Row` | `f**(1)(x_0 + p h) h**1` | `[-263/10240, 439/2048, -3733/3072, 887/1024, 377/2048, -731/30720]` |


#### P04.C18 Error Series of Central Stencils  (leaves 835..842, 8 leaves)

| ord | key | kind | expression | error expansion: approximation - exact = sum_k C_k h**k f**(d+k)(x) |
|---:|:---|:---|:---|:---|
| | | | **Error series for central f**(1)** | |
| 835 | `b3dc3cee` | `Row` | `d = 1, p = 2` | `(1/6)*h**2*f**(3) + (1/120)*h**4*f**(5) + (1/5040)*h**6*f**(7) + ...` |
| 836 | `b5dc4014` | `Row` | `d = 1, p = 4` | `(-1/30)*h**4*f**(5) + (-1/252)*h**6*f**(7) + (-1/4320)*h**8*f**(9) + ...` |
| 837 | `b7dc433a` | `Row` | `d = 1, p = 6` | `(1/140)*h**6*f**(7) + (1/720)*h**8*f**(9) + (7/52800)*h**10*f**(11) + ...` |
| 838 | `a9dc2d30` | `Row` | `d = 1, p = 8` | `(-1/630)*h**8*f**(9) + (-1/2310)*h**10*f**(11) + (-19/327600)*h**12*f**(13) + ...` |
| | | | **Error series for central f**(2)** | |
| 839 | `ee165d5b` | `Row` | `d = 2, p = 2` | `(1/12)*h**2*f**(4) + (1/360)*h**4*f**(6) + (1/20160)*h**6*f**(8) + ...` |
| 840 | `f41666cd` | `Row` | `d = 2, p = 4` | `(-1/90)*h**4*f**(6) + (-1/1008)*h**6*f**(8) + (-1/21600)*h**8*f**(10) + ...` |
| 841 | `f21663a7` | `Row` | `d = 2, p = 6` | `(1/560)*h**6*f**(8) + (1/3600)*h**8*f**(10) + (7/316800)*h**10*f**(12) + ...` |
| 842 | `e81653e9` | `Row` | `d = 2, p = 8` | `(-1/3150)*h**8*f**(10) + (-1/13860)*h**10*f**(12) + (-19/2293200)*h**12*f**(14) + ...` |


#### P04.C19 Round-Off Amplification and Optimal Step of Central Stencils  (leaves 843..856, 14 leaves)

| ord | key | kind | expression | S = sum_j abs(w_j) (noise gain) and optimal step for f = exp at x = 1 in IEEE double |
|---:|:---|:---|:---|:---|
| | | | **Noise gain and optimal step for central f**(1)** | |
| 843 | `b3dc3cee` | `Row` | `d = 1, p = 2` | `S = 1 (approx 1); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 6.93e-06; predicted error at h* ~ 6.5e-11; measured maximum error over h in [h*/2, 2h*] = 9.1e-11 (u = 2**-53)` |
| 844 | `b5dc4014` | `Row` | `d = 1, p = 4` | `S = 3/2 (approx 1.5); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 1.05e-03; predicted error at h* ~ 5.4e-13; measured maximum error over h in [h*/2, 2h*] = 1.7e-12 (u = 2**-53)` |
| 845 | `b7dc433a` | `Row` | `d = 1, p = 6` | `S = 11/6 (approx 1.833); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 8.99e-03; predicted error at h* ~ 7.2e-14; measured maximum error over h in [h*/2, 2h*] = 6.7e-13 (u = 2**-53)` |
| 846 | `a9dc2d30` | `Row` | `d = 1, p = 8` | `S = 25/12 (approx 2.083); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 2.97e-02; predicted error at h* ~ 2.4e-14; measured maximum error over h in [h*/2, 2h*] = 6.8e-13 (u = 2**-53)` |
| | | | **Noise gain and optimal step for central f**(2)** | |
| 847 | `ee165d5b` | `Row` | `d = 2, p = 2` | `S = 4 (approx 4); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 2.70e-04; predicted error at h* ~ 3.3e-08; measured maximum error over h in [h*/2, 2h*] = 6.7e-08 (u = 2**-53)` |
| 848 | `f41666cd` | `Row` | `d = 2, p = 4` | `S = 16/3 (approx 5.333); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 5.47e-03; predicted error at h* ~ 8.1e-11; measured maximum error over h in [h*/2, 2h*] = 4.3e-10 (u = 2**-53)` |
| 849 | `f21663a7` | `Row` | `d = 2, p = 6` | `S = 272/45 (approx 6.044); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 2.44e-02; predicted error at h* ~ 4.1e-12; measured maximum error over h in [h*/2, 2h*] = 6.6e-11 (u = 2**-53)` |
| 850 | `e81653e9` | `Row` | `d = 2, p = 8` | `S = 2048/315 (approx 6.502); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 5.96e-02; predicted error at h* ~ 6.9e-13; measured maximum error over h in [h*/2, 2h*] = 3.5e-11 (u = 2**-53)` |
| | | | **Noise gain and optimal step for central f**(3)** | |
| 851 | `3f53271c` | `Row` | `d = 3, p = 2` | `S = 3 (approx 3); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 1.15e-03; predicted error at h* ~ 1.5e-06; measured maximum error over h in [h*/2, 2h*] = 3.6e-06 (u = 2**-53)` |
| 852 | `3d5323f6` | `Row` | `d = 3, p = 4` | `S = 11/2 (approx 5.5); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 9.66e-03; predicted error at h* ~ 3.2e-09; measured maximum error over h in [h*/2, 2h*] = 2.2e-08 (u = 2**-53)` |
| 853 | `3b5320d0` | `Row` | `d = 3, p = 6` | `S = 181/24 (approx 7.542); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 3.15e-02; predicted error at h* ~ 1.1e-10; measured maximum error over h in [h*/2, 2h*] = 2.3e-09 (u = 2**-53)` |
| | | | **Noise gain and optimal step for central f**(4)** | |
| 854 | `51b86359` | `Row` | `d = 4, p = 2` | `S = 16 (approx 16); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 5.27e-03; predicted error at h* ~ 1.9e-05; measured maximum error over h in [h*/2, 2h*] = 5.0e-05 (u = 2**-53)` |
| 855 | `53b8667f` | `Row` | `d = 4, p = 4` | `S = 80/3 (approx 26.67); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 2.38e-02; predicted error at h* ~ 5.1e-08; measured maximum error over h in [h*/2, 2h*] = 4.1e-07 (u = 2**-53)` |
| 856 | `55b869a5` | `Row` | `d = 4, p = 6` | `S = 512/15 (approx 34.13); h* ~ (d*u*S/(p*C))**(1/(d+p)) = 5.85e-02; predicted error at h* ~ 1.5e-09; measured maximum error over h in [h*/2, 2h*] = 3.8e-08 (u = 2**-53)` |


#### P04.C20 Fornberg Weight Tables c[node][derivative] at z = 0  (leaves 857..878, 22 leaves)

| ord | key | kind | expression | weights on the window in order (derivative 0 gives the interpolation weights 0,...,0,1,0,...) |
|---:|:---|:---|:---|:---|
| | | | **window -1,0,1** | |
| 857 | `23e45b8e` | `Row` | `d = 0` | `[0, 1, 0]` |
| 858 | `24e45d21` | `Row` | `d = 1` | `[-1/2, 0, 1/2]` |
| 859 | `21e45868` | `Row` | `d = 2` | `[1, -2, 1]` |
| | | | **window -1,0,1,2** | |
| 860 | `23e45b8e` | `Row` | `d = 0` | `[0, 1, 0, 0]` |
| 861 | `24e45d21` | `Row` | `d = 1` | `[-1/3, -1/2, 1, -1/6]` |
| 862 | `21e45868` | `Row` | `d = 2` | `[1, -2, 1, 0]` |
| 863 | `22e459fb` | `Row` | `d = 3` | `[-1, 3, -3, 1]` |
| | | | **window -2,-1,0,1,2** | |
| 864 | `23e45b8e` | `Row` | `d = 0` | `[0, 0, 1, 0, 0]` |
| 865 | `24e45d21` | `Row` | `d = 1` | `[1/12, -2/3, 0, 2/3, -1/12]` |
| 866 | `21e45868` | `Row` | `d = 2` | `[-1/12, 4/3, -5/2, 4/3, -1/12]` |
| 867 | `22e459fb` | `Row` | `d = 3` | `[-1/2, 1, 0, -1, 1/2]` |
| 868 | `27e461da` | `Row` | `d = 4` | `[1, -4, 6, -4, 1]` |
| | | | **window 0,1,2,3,4** | |
| 869 | `23e45b8e` | `Row` | `d = 0` | `[1, 0, 0, 0, 0]` |
| 870 | `24e45d21` | `Row` | `d = 1` | `[-25/12, 4, -3, 4/3, -1/4]` |
| 871 | `21e45868` | `Row` | `d = 2` | `[35/12, -26/3, 19/2, -14/3, 11/12]` |
| 872 | `22e459fb` | `Row` | `d = 3` | `[-5/2, 9, -12, 7, -3/2]` |
| 873 | `27e461da` | `Row` | `d = 4` | `[1, -4, 6, -4, 1]` |
| | | | **window -3,-2,-1,0,1,2,3** | |
| 874 | `23e45b8e` | `Row` | `d = 0` | `[0, 0, 0, 1, 0, 0, 0]` |
| 875 | `24e45d21` | `Row` | `d = 1` | `[-1/60, 3/20, -3/4, 0, 3/4, -3/20, 1/60]` |
| 876 | `21e45868` | `Row` | `d = 2` | `[1/90, -3/20, 3/2, -49/18, 3/2, -3/20, 1/90]` |
| 877 | `22e459fb` | `Row` | `d = 3` | `[1/8, -1, 13/8, 0, -13/8, 1, -1/8]` |
| 878 | `27e461da` | `Row` | `d = 4` | `[-1/6, 2, -13/2, 28/3, -13/2, 2, -1/6]` |


#### P04.C21 Higher-Order Extensions of the Stencil Tables  (leaves 879..898, 20 leaves)

| ord | key | kind | expression | weights ; error constant C |
|---:|:---|:---|:---|:---|
| | | | **central stencils for f**(3), orders 12 and 14** | |
| 879 | `23486c7d` | `Row` | `d = 3, p = 12 (15 points)` | `w = [59/158400, -20137/3326400, 2077/44352, -31957/138600, 247081/302400, -222581/100800, 90281/33600, 0, -90281/33600, 222581/100800, -247081/302400, 31957/138600, -2077/44352, 20137/3326400, -59/158400]; C = -266681/1513512000` |
| 880 | `a1eb925d` | `Row` | `d = 3, p = 14 (17 points)` | `w = [-266681/3027024000, 21701/13513500, -1058149/75675600, 41981/540540, -1033649/3326400, 999349/1039500, -901349/378000, 372149/132300, 0, -372149/132300, 901349/378000, -999349/1039500, 1033649/3326400, -41981/540540, 1058149/75675600, -21701/13513500, 266681/3027024000]; C = 63397/1513512000` |
| | | | **central stencils for f**(4), orders 12 and 14** | |
| 881 | `9dbab5de` | `Row` | `d = 4, p = 12 (15 points)` | `w = [-59/277200, 20137/4989600, -2077/55440, 31957/138600, -247081/226800, 222581/50400, -90281/8400, 54613/3780, -90281/8400, 222581/50400, -247081/226800, 31957/138600, -2077/55440, 20137/4989600, -59/277200]; C = -266681/6054048000` |
| 882 | `fdc18bc2` | `Row` | `d = 4, p = 14 (17 points)` | `w = [266681/6054048000, -21701/23648625, 1058149/113513400, -41981/675675, 1033649/3326400, -999349/779625, 901349/189000, -372149/33075, 63566689/4233600, -372149/33075, 901349/189000, -999349/779625, 1033649/3326400, -41981/675675, 1058149/113513400, -21701/23648625, 266681/6054048000]; C = 63397/6810804000` |
| | | | **central stencils for f**(5), orders 10 and 12** | |
| 883 | `0d4806ed` | `Row` | `d = 5, p = 10 (15 points)` | `w = [-37/12960, 2767/60480, -6271/18144, 73811/45360, -157477/30240, 1819681/181440, -286397/30240, 0, 286397/30240, -1819681/181440, 157477/30240, -73811/45360, 6271/18144, -2767/60480, 37/12960]; C = 4201/2993760` |
| 884 | `33a89be9` | `Row` | `d = 5, p = 12 (17 points)` | `w = [4201/5987520, -2711/213840, 24149/221760, -176989/299376, 6782981/2993760, -352423/55440, 1244725/108864, -203617/19440, 0, 203617/19440, -1244725/108864, 352423/55440, -6782981/2993760, 176989/299376, -24149/221760, 2711/213840, -4201/5987520]; C = -3739217/10897286400` |
| | | | **central stencils for f**(6), orders 10 and 12** | |
| 885 | `4f1467f6` | `Row` | `d = 6, p = 10 (15 points)` | `w = [37/15120, -2767/60480, 6271/15120, -73811/30240, 157477/15120, -1819681/60480, 286397/5040, -353639/5040, 286397/5040, -1819681/60480, 157477/15120, -73811/30240, 6271/15120, -2767/60480, 37/15120]; C = 4201/7983360` |
| 886 | `3f19d73e` | `Row` | `d = 6, p = 12 (17 points)` | `w = [-4201/7983360, 2711/249480, -24149/221760, 176989/249480, -6782981/1995840, 352423/27720, -1244725/36288, 203617/3240, -1034059/13440, 203617/3240, -1244725/36288, 352423/27720, -6782981/1995840, 176989/249480, -24149/221760, 2711/249480, -4201/7983360]; C = -3739217/32691859200` |
| | | | **forward stencils for f**(1), orders 9 and 10** | |
| 887 | `5f567b12` | `Row` | `d = 1, p = 9 (10 points)` | `w = [-7129/2520, 9, -18, 28, -63/2, 126/5, -14, 36/7, -9/8, 1/9]; C = 1/10` |
| 888 | `56235e05` | `Row` | `d = 1, p = 10 (11 points)` | `w = [-7381/2520, 10, -45/2, 40, -105/2, 252/5, -35, 120/7, -45/8, 10/9, -1/10]; C = -1/11` |
| | | | **forward stencils for f**(2), orders 9 and 10** | |
| 889 | `3e1cf142` | `Row` | `d = 2, p = 9 (11 points)` | `w = [177133/25200, -4861/126, 6121/56, -13082/63, 6751/24, -6877/25, 6961/36, -2006/21, 3533/112, -263/42, 7129/12600]; C = 671/1260` |
| 890 | `7dd39f2d` | `Row` | `d = 2, p = 10 (12 points)` | `w = [190553/25200, -55991/1260, 69851/504, -74471/252, 76781/168, -78167/150, 79091/180, -11393/42, 40123/336, -8959/252, 80939/12600, -671/1260]; C = -83711/166320` |
| | | | **forward stencils for f**(3), orders 9 and 10** | |
| 891 | `13b6421a` | `Row` | `d = 3, p = 9 (12 points)` | `w = [-341747/21600, 325421/2800, -1397573/3360, 685547/720, -856089/560, 356683/200, -5497339/3600, 38127/40, -473867/1120, 1916903/15120, -18421/800, 16103/8400]; C = 190553/100800` |
| 892 | `9799f8f5` | `Row` | `d = 3, p = 10 (13 points)` | `w = [-5356117/302400, 10418/75, -2270987/4200, 143644/105, -5520439/2240, 574108/175, -2946397/900, 428816/175, -434831/320, 512822/945, -620731/4200, 12916/525, -190553/100800]; C = -128977/69300` |
| | | | **forward stencils for f**(4), orders 9 and 10** | |
| 893 | `0a3aa8e2` | `Row` | `d = 4, p = 9 (13 points)` | `w = [14936519/453600, -1855669/6300, 31665443/25200, -5461793/1620, 4235597/672, -1289677/150, 47131699/5400, -6946529/1050, 12446459/3360, -3380809/2268, 1470529/3600, -430559/6300, 341747/64800]; C = 412009/75600` |
| 894 | `9c2d65e5` | `Row` | `d = 4, p = 10 (14 points)` | `w = [2486939/64800, -5524829/15120, 42377677/25200, -559077371/113400, 308436439/30240, -131139199/8400, 136685123/7560, -14370923/900, 180066869/16800, -244368041/45360, 148715683/75600, -1243447/2520, 34528931/453600, -412009/75600]; C = -9301169/1663200` |
| | | | **backward stencils for f**(1), orders 7 and 8** | |
| 895 | `ace4773d` | `Row` | `d = 1, p = 7 (8 points)` | `w = [-1/7, 7/6, -21/5, 35/4, -35/3, 21/2, -7, 363/140]; C = -1/8` |
| 896 | `5269ab33` | `Row` | `d = 1, p = 8 (9 points)` | `w = [1/8, -8/7, 14/3, -56/5, 35/2, -56/3, 14, -8, 761/280]; C = -1/9` |
| | | | **backward stencils for f**(2), orders 7 and 8** | |
| 897 | `4475b4a7` | `Row` | `d = 2, p = 7 (9 points)` | `w = [363/560, -206/35, 2143/90, -282/5, 691/8, -4006/45, 621/10, -962/35, 29531/5040]; C = -761/1260` |
| 898 | `908f3e44` | `Row` | `d = 2, p = 8 (10 points)` | `w = [-761/1260, 3407/560, -967/35, 6709/90, -265/2, 6499/40, -6289/45, 5869/70, -4609/140, 6515/1008]; C = -7129/12600` |


#### P04.C22 ENO and WENO Reconstruction Weights (cell averages to edge values)  (leaves 899..922, 24 leaves)

| ord | key | kind | expression | weights; exactness and order |
|---:|:---|:---|:---|:---|
| | | | **ENO order k = 1: v(x_(i+1/2)) from cell averages v_(i-r), ..., v_(i-r+k-1), r = shift to the left** | |
| 899 | `2d102fc7` | `Row` | `k = 1, r = -1 (cells i+1..i+1)` | `c = [1]; exact for polynomials of degree <= 0 (order 1)` |
| 900 | `c7183ab1` | `Row` | `k = 1, r = 0 (cells i+0..i+0)` | `c = [1]; exact for polynomials of degree <= 0 (order 1)` |
| | | | **ENO order k = 2: v(x_(i+1/2)) from cell averages v_(i-r), ..., v_(i-r+k-1), r = shift to the left** | |
| 901 | `81d36eb1` | `Row` | `k = 2, r = -1 (cells i+1..i+2)` | `c = [3/2, -1/2]; exact for polynomials of degree <= 1 (order 2)` |
| 902 | `79f767af` | `Row` | `k = 2, r = 0 (cells i+0..i+1)` | `c = [1/2, 1/2]; exact for polynomials of degree <= 1 (order 2)` |
| 903 | `e889b66a` | `Row` | `k = 2, r = 1 (cells i-1..i+0)` | `c = [-1/2, 3/2]; exact for polynomials of degree <= 1 (order 2)` |
| | | | **ENO order k = 3: v(x_(i+1/2)) from cell averages v_(i-r), ..., v_(i-r+k-1), r = shift to the left** | |
| 904 | `ef1ae2c7` | `Row` | `k = 3, r = -1 (cells i+1..i+3)` | `c = [11/6, -7/6, 1/3]; exact for polynomials of degree <= 2 (order 3)` |
| 905 | `731b3e49` | `Row` | `k = 3, r = 0 (cells i+0..i+2)` | `c = [1/3, 5/6, -1/6]; exact for polynomials of degree <= 2 (order 3)` |
| 906 | `51f0d1a6` | `Row` | `k = 3, r = 1 (cells i-1..i+1)` | `c = [-1/6, 5/6, 1/3]; exact for polynomials of degree <= 2 (order 3)` |
| 907 | `74180e0d` | `Row` | `k = 3, r = 2 (cells i-2..i+0)` | `c = [1/3, -7/6, 11/6]; exact for polynomials of degree <= 2 (order 3)` |
| | | | **ENO order k = 4: v(x_(i+1/2)) from cell averages v_(i-r), ..., v_(i-r+k-1), r = shift to the left** | |
| 908 | `32e4a0dd` | `Row` | `k = 4, r = -1 (cells i+1..i+4)` | `c = [25/12, -23/12, 13/12, -1/4]; exact for polynomials of degree <= 3 (order 4)` |
| 909 | `c483dd13` | `Row` | `k = 4, r = 0 (cells i+0..i+3)` | `c = [1/4, 13/12, -5/12, 1/12]; exact for polynomials of degree <= 3 (order 4)` |
| 910 | `9c23795a` | `Row` | `k = 4, r = 1 (cells i-1..i+2)` | `c = [-1/12, 7/12, 7/12, -1/12]; exact for polynomials of degree <= 3 (order 4)` |
| 911 | `cf11a133` | `Row` | `k = 4, r = 2 (cells i-2..i+1)` | `c = [1/12, -5/12, 13/12, 1/4]; exact for polynomials of degree <= 3 (order 4)` |
| 912 | `910538b8` | `Row` | `k = 4, r = 3 (cells i-3..i+0)` | `c = [-1/4, 13/12, -23/12, 25/12]; exact for polynomials of degree <= 3 (order 4)` |
| | | | **ENO order k = 5: v(x_(i+1/2)) from cell averages v_(i-r), ..., v_(i-r+k-1), r = shift to the left** | |
| 913 | `3d580b5f` | `Row` | `k = 5, r = -1 (cells i+1..i+5)` | `c = [137/60, -163/60, 137/60, -21/20, 1/5]; exact for polynomials of degree <= 4 (order 5)` |
| 914 | `053e2219` | `Row` | `k = 5, r = 0 (cells i+0..i+4)` | `c = [1/5, 77/60, -43/60, 17/60, -1/20]; exact for polynomials of degree <= 4 (order 5)` |
| 915 | `ac7ad86e` | `Row` | `k = 5, r = 1 (cells i-1..i+3)` | `c = [-1/20, 9/20, 47/60, -13/60, 1/30]; exact for polynomials of degree <= 4 (order 5)` |
| 916 | `646ab509` | `Row` | `k = 5, r = 2 (cells i-2..i+2)` | `c = [1/30, -13/60, 47/60, 9/20, -1/20]; exact for polynomials of degree <= 4 (order 5)` |
| 917 | `937a79c8` | `Row` | `k = 5, r = 3 (cells i-3..i+1)` | `c = [-1/20, 17/60, -43/60, 77/60, 1/5]; exact for polynomials of degree <= 4 (order 5)` |
| 918 | `60f5a433` | `Row` | `k = 5, r = 4 (cells i-4..i+0)` | `c = [1/5, -21/20, 137/60, -163/60, 137/60]; exact for polynomials of degree <= 4 (order 5)` |
| | | | **WENO5 linear weights and smoothness indicators** | |
| 919 | `3d1ab7d5` | `Row` | `5th-order edge value from the three 3-cell ENO stencils` | `v_(i+1/2) = (1/10) q_0 + (3/5) q_1 + (3/10) q_2 with q_0 = (1/3) v_(i-2) - (7/6) v_(i-1) + (11/6) v_i, q_1 = -(1/6) v_(i-1) + (5/6) v_i + (1/3) v_(i+1), q_2 = (1/3) v_i + (5/6) v_(i+1) - (1/6) v_(i+2); linear weights gamma = (1/10, 6/10, 3/10)` |
| 920 | `8a430a96` | `Row` | `Resulting 5-cell stencil` | `v_(i+1/2) = (1/60)(2 v_(i-2) - 13 v_(i-1) + 47 v_i + 27 v_(i+1) - 3 v_(i+2)) (linear 5th-order upwind-biased reconstruction)` |
| 921 | `d519335c` | `Row` | `Jiang-Shu smoothness indicators` | `beta_0 = (13/12)(v_(i-2) - 2 v_(i-1) + v_i)**2 + (1/4)(v_(i-2) - 4 v_(i-1) + 3 v_i)**2; beta_1 = (13/12)(v_(i-1) - 2 v_i + v_(i+1))**2 + (1/4)(v_(i-1) - v_(i+1))**2; beta_2 = (13/12)(v_i - 2 v_(i+1) + v_(i+2))**2 + (1/4)(3 v_i - 4 v_(i+1) + v_(i+2))**2; each equals sum_(l=1..2) integral(x_(i-1/2)..x_(i+1/2)) h**(2l-1) (p**(l))**2 dx of the stencil polynomial (checked exactly)` |
| 922 | `9073a6ed` | `Row` | `WENO nonlinear weights` | `alpha_k = gamma_k/(eps + beta_k)**2, omega_k = alpha_k/sum_j alpha_j (eps ~ 1e-6 to 1e-40 avoids zero division); omega_k = gamma_k + O(h**2) in smooth regions for fifth order only if beta_k are equal to O(h**2) of each other (WENO-JS drops order at critical points; WENO-M and WENO-Z restore it)` |


#### P04.C23 Hermite Basis Polynomials on [0,1] (value and derivative data at both ends)  (leaves 923..940, 18 leaves)

| ord | key | kind | expression | basis polynomials (t in [0,1]); H(t) = sum of basis * data |
|---:|:---|:---|:---|:---|
| | | | **Order 1 Hermite (matches f, ..., f**(1) at t = 0 and t = 1; degree 3)** | |
| 923 | `c6162a79` | `Row` | `basis for f**(0) at t = 0` | `2*t**3 - 3*t**2 + 1` |
| 924 | `0162d3ce` | `Row` | `basis for f**(1) at t = 0` | `t**3 - 2*t**2 + t` |
| 925 | `c51628e6` | `Row` | `basis for f**(0) at t = 1` | `-2*t**3 + 3*t**2` |
| 926 | `0262d561` | `Row` | `basis for f**(1) at t = 1` | `t**3 - t**2` |
| | | | **Order 2 Hermite (matches f, ..., f**(2) at t = 0 and t = 1; degree 5)** | |
| 927 | `c6162a79` | `Row` | `basis for f**(0) at t = 0` | `-6*t**5 + 15*t**4 - 10*t**3 + 1` |
| 928 | `0162d3ce` | `Row` | `basis for f**(1) at t = 0` | `-3*t**5 + 8*t**4 - 6*t**3 + t` |
| 929 | `8cb3770b` | `Row` | `basis for f**(2) at t = 0` | `-(1/2)*t**5 + (3/2)*t**4 - (3/2)*t**3 + (1/2)*t**2` |
| 930 | `c51628e6` | `Row` | `basis for f**(0) at t = 1` | `6*t**5 - 15*t**4 + 10*t**3` |
| 931 | `0262d561` | `Row` | `basis for f**(1) at t = 1` | `-3*t**5 + 7*t**4 - 4*t**3` |
| 932 | `8bb37578` | `Row` | `basis for f**(2) at t = 1` | `(1/2)*t**5 - t**4 + (1/2)*t**3` |
| | | | **Order 3 Hermite (matches f, ..., f**(3) at t = 0 and t = 1; degree 7)** | |
| 933 | `c6162a79` | `Row` | `basis for f**(0) at t = 0` | `20*t**7 - 70*t**6 + 84*t**5 - 35*t**4 + 1` |
| 934 | `0162d3ce` | `Row` | `basis for f**(1) at t = 0` | `10*t**7 - 36*t**6 + 45*t**5 - 20*t**4 + t` |
| 935 | `8cb3770b` | `Row` | `basis for f**(2) at t = 0` | `2*t**7 - (15/2)*t**6 + 10*t**5 - 5*t**4 + (1/2)*t**2` |
| 936 | `2ce91a20` | `Row` | `basis for f**(3) at t = 0` | `(1/6)*t**7 - (2/3)*t**6 + t**5 - (2/3)*t**4 + (1/6)*t**3` |
| 937 | `c51628e6` | `Row` | `basis for f**(0) at t = 1` | `-20*t**7 + 70*t**6 - 84*t**5 + 35*t**4` |
| 938 | `0262d561` | `Row` | `basis for f**(1) at t = 1` | `10*t**7 - 34*t**6 + 39*t**5 - 15*t**4` |
| 939 | `8bb37578` | `Row` | `basis for f**(2) at t = 1` | `-2*t**7 + (13/2)*t**6 - 7*t**5 + (5/2)*t**4` |
| 940 | `2de91bb3` | `Row` | `basis for f**(3) at t = 1` | `(1/6)*t**7 - (1/2)*t**6 + (1/2)*t**5 - (1/6)*t**4` |


### Part P05 — SEVERAL VARIABLES, LATTICES, UMBRAL CALCULUS  (leaves 941..1012)


#### P05.C01 Finite Differences of Several Variables  (leaves 941..959, 19 leaves)

| ord | key | kind | expression | weights and error |
|---:|:---|:---|:---|:---|
| | | | **Mixed and Laplacian stencils in 2D** | |
| 941 | `c0fa86a9` | `Row` | `mixed second derivative f_xy (4 points)` | `(f(x+h,y+k) - f(x+h,y-k) - f(x-h,y+k) + f(x-h,y-k))/(4 h k) = (mu_x delta_x)(mu_y delta_y) f/(h k), error (h**2 f_xxxy + k**2 f_xyyy)/6 + O(h**4) (moment check exact: weights +-1/4 at the corners)` |
| 942 | `c02282dc` | `Row` | `5-point Laplacian` | `(f(x+h,y) + f(x-h,y) + f(x,y+h) + f(x,y-h) - 4 f(x,y))/h**2 = Delta f + (h**2/12)(f_xxxx + f_yyyy) + O(h**4); stencil [[0,1,0],[1,-4,1],[0,1,0]]/h**2; symbol -4 (sin**2(kx h/2) + sin**2(ky h/2))/h**2` |
| 943 | `e486a7e8` | `Row` | `9-point Laplacian (compact, isotropic error)` | `(1/(6h**2)) [4 (E + W + N + S) + (NE + NW + SE + SW) - 20 f_c] = Delta f + (h**2/12) Delta**2 f + O(h**4) (error is a multiple of the biharmonic, so rotationally symmetric); stencil weights 4/6 edges, 1/6 corners, -20/6 centre` |
| 944 | `f8fd3784` | `Row` | `Mehrstellen (Collatz) 4th-order Poisson` | `(1/(6h**2)) [4 (E+W+N+S) + (NE+NW+SE+SW) - 20 u_c] = (1/12)(8 f_c + f_E + f_W + f_N + f_S) for Delta u = f: error O(h**4) because the h**2 Delta**2 u/12 term equals h**2 Delta f/12 = (1/12)(f_E + f_W + f_N + f_S - 4 f_c) up to O(h**4)` |
| 945 | `5ed2fc00` | `Row` | `13-point biharmonic Delta**2` | `(20 u_c - 8 (E+W+N+S) + 2 (NE+NW+SE+SW) + (EE + WW + NN + SS))/h**4 = Delta**2 u + O(h**2) (moment check exact: weights sum to 0, fourth moments x**4 -> 24, x**2 y**2 -> 8 as required for u_xxxx + 2 u_xxyy + u_yyyy)` |
| 946 | `5766d62d` | `Row` | `Rotated (diagonal) 5-point Laplacian` | `(f(x+h,y+h) + f(x+h,y-h) + f(x-h,y+h) + f(x-h,y-h) - 4 f)/(2 h**2) = Delta f + (h**2/12)(f_xxxx + 6 f_xxyy + f_yyyy) + O(h**4); the 9-point stencil is 2/3 of the 5-point plus 1/3 of the rotated 5-point (weights 4/6, 1/6, -20/6)` |
| | | | **3D Laplacian stencils** | |
| 947 | `5ac44bfe` | `Row` | `7-point Laplacian` | `(sum of the 6 face neighbours - 6 f)/h**2 = Delta f + (h**2/12)(f_xxxx + f_yyyy + f_zzzz) + ...; second order` |
| 948 | `06b7b0ed` | `Row` | `19-point Laplacian` | `(1/(6h**2)) [2 (6 faces) + (12 edges) - 24 f_c]: weights 2/6 faces, 1/6 edges, -24/6 centre; error (h**2/12) Delta**2 f (isotropic, moment checked)` |
| 949 | `5afc358e` | `Row` | `27-point Laplacian` | `(1/(30 h**2)) [14 (6 faces) + 3 (12 edges) + (8 corners) - 128 f_c]: error (h**2/12) Delta**2 f (isotropic, moment checked)` |
| | | | **Gradient, Hessian, Jacobian by differences** | |
| 950 | `352a3203` | `Row` | `Gradient by central differences` | `df/dx_i ~ (f(x + h e_i) - f(x - h e_i))/(2h), O(h**2), 2n function evaluations; forward version n evaluations (+1 shared) O(h)` |
| 951 | `46e8bc5a` | `Row` | `Hessian by central differences` | `H_ii ~ (f(x+h e_i) - 2 f(x) + f(x - h e_i))/h**2, H_ij ~ (f(x+h e_i+h e_j) - f(x+h e_i - h e_j) - f(x - h e_i + h e_j) + f(x - h e_i - h e_j))/(4 h**2) (O(h**2)); total 2 n**2 + 1 evaluations including f(x)` |
| 952 | `6ee77f5a` | `Row` | `Hessian by forward differences` | `H_ij ~ (f(x+h e_i+h e_j) - f(x+h e_i) - f(x+h e_j) + f(x))/h**2 (O(h)); evaluations (n+1)(n+2)/2 after exploiting symmetry (and f(x+2h e_i) for the diagonal)` |
| 953 | `967750de` | `Row` | `Directional derivative` | `D_v f(x) ~ (f(x + h v) - f(x - h v))/(2 h) = grad f . v + O(h**2) for any direction v (one pair of evaluations regardless of dimension; the basis of Jacobian-vector products by differences)` |
| 954 | `87fd520e` | `Row` | `Jacobian-vector product by differences` | `J(x) v ~ (F(x + h v) - F(x - h v))/(2 h) (central, O(h**2), 2 evaluations) or (F(x + h v) - F(x))/h with h ~ sqrt(eps)(1 + \|x\|)/\|v\| (forward, 1 extra evaluation); the cost of a full dense Jacobian is n evaluations (forward) before colouring` |
| 955 | `7771d785` | `Row` | `Taylor expansion in several variables` | `f(x + h) = sum_(k>=0) (h . grad)**k f(x)/k! = exp(h . grad) f(x): the multivariate shift operator E_h = exp(sum_i h_i D_i) = product of the 1D shifts E_i**(h_i/step_i)` |
| 956 | `a0f70bd6` | `Row` | `Tensor-product difference operators` | `D_x (x) I and I (x) D_y act on a vectorised grid u = vec(U) as Kronecker products; Delta_h = D_xx (x) I + I (x) D_yy; eigenvectors are products of 1D eigenvectors and eigenvalues add (Kronecker sum)` |
| 957 | `85d493ed` | `Row` | `Eigenvalues of the 1D Dirichlet second-difference matrix` | `tridiag(1,-2,1)/h**2 of size N has eigenvalues -(4/h**2) sin**2(j*pi/(2(N+1))) with eigenvectors sin(i j pi/(N+1)), j = 1..N; condition number cot**2(pi/(2(N+1))) ~ 4 (N+1)**2/pi**2` |
| 958 | `0c14a135` | `Row` | `Eigenvalues of the 2D five-point Dirichlet Laplacian` | `lambda_(jk) = -(4/h**2)(sin**2(j pi/(2(N+1))) + sin**2(k pi/(2(N+1)))), j,k = 1..N (sum of 1D eigenvalues); condition number of the discrete Poisson matrix cot**2(pi/(2(N+1))) again (same extreme ratio)` |
| 959 | `cae7366b` | `Row` | `Fast Poisson solver by DST` | `because the eigenvectors are sines, the 5-point Poisson problem on an N x N grid is solved exactly by a 2D DST-I, a division by lambda_(jk) and the inverse DST in O(N**2 log N) operations (see the real trigonometric transforms catalog)` |


#### P05.C02 Difference Operators on Lattices and Groups  (leaves 960..968, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 960 | `d9f16494` | `Rule` | `Difference Operators on Z**d` | `(Delta_i f)(n) = f(n + e_i) - f(n), (nabla_i f)(n) = f(n) - f(n - e_i); Delta_i and Delta_j commute; the discrete gradient is (Delta_1,...,Delta_d), the discrete Laplacian Delta_h = sum_i nabla_i Delta_i = sum_i (E_i + E_i**(-1) - 2) with symbol -4 sum_i sin**2(k_i/2)` |
| 961 | `526d85f2` | `Rule` | `Symbol on the Torus (Z/NZ)**d` | `on functions on Z_N the shift E is the circulant permutation matrix with eigenvalues e**(2 pi i j/N) and DFT eigenvectors; Delta has eigenvalues e**(2 pi i j/N) - 1, delta**2 has eigenvalues -4 sin**2(pi j/N), j = 0..N-1 (periodic discrete Laplacian, zero mode j = 0)` |
| 962 | `7cd35251` | `Rule` | `Cycle and Path Graph Laplacians` | `cycle C_N: Laplacian eigenvalues 2 - 2 cos(2 pi j/N), j = 0..N-1; path P_N (Neumann ends): 2 - 2 cos(pi j/N), j = 0..N-1; path with Dirichlet ends: 2 - 2 cos(pi j/(N+1)), j = 1..N; all are the second-difference matrix with corresponding boundary rows` |
| 963 | `eb94dfaf` | `Rule` | `Graph Laplacian as Difference Operator` | `L = D - A = sum_(edges {u,v}) (e_u - e_v)(e_u - e_v)^T = B B^T with B the oriented incidence matrix (discrete gradient), so (L f)(u) = sum_(v ~ u)(f(u) - f(v)) = -(discrete divergence of the discrete gradient); on Z**d with edge weights 1 it is minus the sum of second central differences (see the discrete vector calculus sibling)` |
| 964 | `db5324c9` | `Rule` | `Hypercube Laplacian` | `on {0,1}**n with Delta_i f(x) = f(x + e_i) - f(x) (addition mod 2): Delta_i**2 = -2 Delta_i, Walsh functions chi_S(x) = (-1)**(S.x) are eigenfunctions: Delta_i chi_S = -2 chi_S for i in S, 0 otherwise; the graph Laplacian eigenvalues are 2\|S\| with multiplicity C(n,\|S\|)` |
| 965 | `2a1e3dba` | `Rule` | `Cayley Graph and Group Difference Operators` | `for a finite abelian group G with generating set S = S^(-1), (Delta_S f)(g) = sum_(s in S) (f(g + s) - f(g)) is diagonalised by the characters chi of G with eigenvalues sum_(s in S)(chi(s) - 1) (real parts <= 0); for non-abelian G use irreducible representations (block diagonalisation)` |
| 966 | `80cd5461` | `Rule` | `Discrete Fourier Diagonalisation of Constant-Coefficient Difference Operators` | `any shift-invariant difference operator P(E) acts on a function on Z_N as the DFT multiplier P(e**(2 pi i j/N)); P(E) f = g is solved in O(N log N) by dividing DFT coefficients when P does not vanish at a root of unity (see the discrete Fourier catalog)` |
| 967 | `44f9b719` | `Rule` | `Lattice Summation Operators: on Z: Sigma = Delta**(-1) acts by f` | `partial sums; its symbol 1/(e**(i k) - 1) is singular at k = 0 (the antidifference defined up to constants); on Z_N it exists only on mean-zero functions (sum_(m) Delta f(m) = 0 on a periodic grid)` |
| 968 | `05f1bba6` | `Rule` | `Periodic Summation-by-Parts Identity` | `on Z_N: sum_m f(m) (Delta g)(m) = -sum_m (nabla f)(m) g(m) (no boundary terms); equivalently Delta^T = -nabla for the circulant matrices, and sum_m f delta**2 g = sum_m g delta**2 f` |


#### P05.C03 Umbral Calculus and Delta Operators  (leaves 969..982, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 969 | `19de35ce` | `Rule` | `Delta Operator (Rota)` | `a shift-invariant operator Q on polynomials (commuting with E**a) with Q x = nonzero constant and Q(1) = 0; examples D, Delta, nabla, delta; every delta operator is Q = f(D) with f(0) = 0, f'(0) != 0` |
| 970 | `863c66a6` | `Rule` | `Basic Sequence of a Delta Operator` | `the unique polynomial sequence p_n (deg p_n = n) with p_0 = 1, p_n(0) = 0 (n >= 1), Q p_n = n p_(n-1); for Q = D: x**n; for Delta: x^falling(n); for nabla: x^rising(n); for delta: central factorials x^[n] = x (x + n/2 - 1)^falling(n-1); each satisfies the binomial type identity p_n(x + y) = sum_k C(n,k) p_k(x) p_(n-k)(y)` |
| 971 | `c99c144b` | `Rule` | `Binomial-Type Identity (Vandermonde)` | `(x + y)^falling(n) = sum_(k=0..n) C(n,k) x^falling(k) y^falling(n-k) (Chu-Vandermonde); also (x+y)^rising(n) = sum_k C(n,k) x^rising(k) y^rising(n-k); equivalent to C(x+y,n) = sum_k C(x,k) C(y,n-k)` |
| 972 | `b608f6a3` | `Rule` | `Central Factorial Powers` | `x^[n] = x (x + n/2 - 1)(x + n/2 - 2)...(x - n/2 + 1) (n factors, h = 1); delta x^[n] = n x^[n-1], x^[2m] = x**2 (x**2 - 1)(x**2 - 4)...(x**2 - (m-1)**2), x^[2m+1] = x (x**2 - 1/4)(x**2 - 9/4)...(x**2 - (m - 1/2)**2) (m >= 1)` |
| 973 | `cb4a615b` | `Rule` | `Appell Sequences` | `A_n with A_n' = n A_(n-1) (basic operator D); the Bernoulli polynomials are the Appell sequence B_n(x) = (D/(e**D - 1)) x**n, equivalently Delta B_n = n x**(n-1) (the Delta-image of the Appell property)` |
| 974 | `b57f5eb4` | `Rule` | `Bernoulli Polynomials via Delta` | `B_n(x + 1) - B_n(x) = n x**(n-1), B_n(x) = sum_k C(n,k) B_k x**(n-k); thus Delta B_n = n x**(n-1) and Sigma x**(n-1) = B_n(x)/n (antidifference of a power); generating function t e**(x t)/(e**t - 1) = sum_n B_n(x) t**n/n!; B_1 = -1/2 convention` |
| 975 | `e55461c3` | `Rule` | `Faulhaber Formula` | `sum_(k=0..n-1) k**m = (B_(m+1)(n) - B_(m+1)(0))/(m+1) = (1/(m+1)) sum_(j=0..m) C(m+1,j) B_j n**(m+1-j) (B_1 = -1/2); the discrete antiderivative of x**m evaluated through the Bernoulli polynomial (see the discrete sums sibling for the full table)` |
| 976 | `41d2d1ee` | `Rule` | `Euler Polynomials via Sum Operator` | `E_n(x + 1) + E_n(x) = 2 x**n, so E_n(x) = (2/(e**D + 1)) x**n; alternating sums: sum_(k=0..n-1) (-1)**k k**m = (E_m(0) - (-1)**n E_m(n))/2 (Boole summation)` |
| 977 | `284618d3` | `Rule` | `Gregory Coefficients as Integrals` | `G_n = integral(0..1) C(x,n) dx: G_0..G_7 = 1, 1/2, -1/12, 1/24, -19/720, 3/160, -863/60480, 275/24192 (Bernoulli numbers of the second kind); integral(x..x+h) f = h sum_n G_n Delta**n f(x) is the Gregory (Newton-Cotes) forward quadrature` |
| 978 | `9a92cd36` | `Rule` | `Euler-Maclaurin Formula (operator form)` | `sum_(k=a..b-1) f(k) = integral(a..b) f - (f(b) - f(a))/2 + sum_(j=1..m) B_(2j)/(2j)! (f**(2j-1)(b) - f**(2j-1)(a)) + R_m, from Delta**(-1) = 1/(e**D - 1) = D**(-1) - 1/2 + sum_j B_(2j) D**(2j-1)/(2j)!; exact (finite sum) when f is a polynomial of degree <= 2m` |
| 979 | `badd0076` | `Rule` | `Mullin-Rota Transfer Principle: the umbral map x**n` | `p_n(x) turns identities for powers into identities for the basic sequence of Q; e.g. (D x**n = n x**(n-1)) -> (Delta x^falling(n) = n x^falling(n-1)); Taylor f(x+a) = sum a**n D**n f/n! -> Newton f(x + a) = sum a^falling(n) Delta**n f/n! (a integer or general in the Newton series)` |
| 980 | `e017d4b0` | `Rule` | `Sheffer Sequences and Binomial Type` | `a polynomial sequence is of binomial type iff its generating function is e**(x g(t)) with g a delta series; basic sequences of the delta operators Delta (falling), nabla (rising), D (monomials) and the Abel polynomials x (x - a n)**(n-1) (basic for the operator E**a D... with Q = D e**(-a D)) are the standard examples` |
| 981 | `91a61aaa` | `Rule` | `Abel Polynomials` | `A_n(x; a) = x (x - a n)**(n-1) is the basic sequence of the delta operator Q = D e**(a D); binomial type: A_n(x + y; a) = sum_k C(n,k) A_k(x;a) A_(n-k)(y;a); Abel identity (x + y)**n = sum_k C(n,k) x (x - k a)**(k-1) (y + k a)**(n-k)` |
| 982 | `810df051` | `Rule` | `Lagrange-Buermann Link to Delta Operators` | `if Q = f(D) is a delta operator with compositional inverse f^(-1) = g then its basic sequence has generating function sum p_n(x) t**n/n! = e**(x g(t)) (Rota-Roman); for Delta: g(t) = ln(1 + t), recovering x^falling(n) (generating function (1 + t)**x)` |


#### P05.C04 Umbral Polynomial Tables  (leaves 983..1012, 30 leaves)

| ord | key | kind | expression | expansion (exact; checked) |
|---:|:---|:---|:---|:---|
| | | | **Bernoulli numbers B_n (B_1 = -1/2)** | |
| 983 | `e519ded3` | `Row` | `B_0 .. B_20` | `1, -1/2, 1/6, 0, -1/30, 0, 1/42, 0, -1/30, 0, 5/66, 0, -691/2730, 0, 7/6, 0, -3617/510, 0, 43867/798, 0, -174611/330` |
| | | | **Bernoulli polynomials B_n(x)** | |
| 984 | `811e02b7` | `Row` | `B_2(x)` | `x**2 - x + 1/6` |
| 985 | `27517ae2` | `Row` | `B_3(x)` | `x**3 - (3/2)*x**2 + (1/2)*x` |
| 986 | `29ea9875` | `Row` | `B_4(x)` | `x**4 - 2*x**3 + x**2 - 1/30` |
| 987 | `40f58160` | `Row` | `B_5(x)` | `x**5 - (5/2)*x**4 + (5/3)*x**3 - (1/6)*x` |
| 988 | `438e9ef3` | `Row` | `B_6(x)` | `x**6 - 3*x**5 + (5/2)*x**4 - (1/2)*x**2 + 1/42` |
| 989 | `823182fe` | `Row` | `B_7(x)` | `x**7 - (7/2)*x**6 + (7/2)*x**5 - (7/6)*x**3 + (1/6)*x` |
| 990 | `877d4381` | `Row` | `B_8(x)` | `x**8 - 4*x**7 + (14/3)*x**6 - (7/3)*x**4 + (2/3)*x**2 - 1/30` |
| | | | **Euler polynomials E_n(x)** | |
| 991 | `bf7b3817` | `Row` | `E_1(x)` | `x - 1/2` |
| 992 | `1f6cb224` | `Row` | `E_2(x)` | `x**2 - x` |
| 993 | `9bb3d559` | `Row` | `E_3(x)` | `x**3 - (3/2)*x**2 + 1/4` |
| 994 | `be144f5e` | `Row` | `E_4(x)` | `x**4 - 2*x**3 + x` |
| 995 | `01eb0ad3` | `Row` | `E_5(x)` | `x**5 - (5/2)*x**4 + (5/2)*x**2 - 1/2` |
| 996 | `fcd78440` | `Row` | `E_6(x)` | `x**6 - 3*x**5 + 5*x**3 - 3*x` |
| 997 | `dba17355` | `Row` | `E_7(x)` | `x**7 - (7/2)*x**6 + (35/4)*x**4 - (21/2)*x**2 + 17/8` |
| | | | **Euler numbers E_n(1/2) * 2**n** | |
| 998 | `fcb7686c` | `Row` | `values for n = 0..10` | `1, 0, -1, 0, 5, 0, -61, 0, 1385, 0, -50521` |
| | | | **Central factorials x^[n] (h = 1)** | |
| 999 | `c3d621b1` | `Row` | `x^[2]` | `x**2` |
| 1000 | `7fd9883c` | `Row` | `x^[3]` | `x**3 - (1/4)*x` |
| 1001 | `7fdbc6d3` | `Row` | `x^[4]` | `x**4 - x**2` |
| 1002 | `c3de7076` | `Row` | `x^[5]` | `x**5 - (5/2)*x**3 + (9/16)*x` |
| 1003 | `83e04a4d` | `Row` | `x^[6]` | `x**6 - 5*x**4 + 4*x**2` |
| 1004 | `7fe28298` | `Row` | `x^[7]` | `x**7 - (35/4)*x**5 + (259/16)*x**3 - (225/64)*x` |
| | | | **Powers in central factorial basis x**n = sum T(n,k) x^[k]** | |
| 1005 | `f2d10daf` | `Row` | `x**2` | `x^[2]` |
| 1006 | `f1d10c1c` | `Row` | `x**3` | `x^[3] + 1/4*x^[1]` |
| 1007 | `f0d10a89` | `Row` | `x**4` | `x^[4] + x^[2]` |
| 1008 | `efd108f6` | `Row` | `x**5` | `x^[5] + 5/2*x^[3] + 1/16*x^[1]` |
| 1009 | `eed10763` | `Row` | `x**6` | `x^[6] + 5*x^[4] + x^[2]` |
| 1010 | `edd105d0` | `Row` | `x**7` | `x^[7] + 35/4*x^[5] + 91/16*x^[3] + 1/64*x^[1]` |
| 1011 | `fcd11d6d` | `Row` | `x**8` | `x^[8] + 14*x^[6] + 21*x^[4] + x^[2]` |
| | | | **Gregory coefficients G_n = integral(0..1) C(x,n) dx** | |
| 1012 | `131cb519` | `Row` | `G_8 .. G_11` | `-33953/3628800, 8183/1036800, -3250433/479001600, 4671/788480` |


### Part P06 — INTERPOLATION ERROR FACTORS, LEBESGUE CONSTANTS AND B-SPLINE KERNELS  (leaves 1013..1166)


#### P06.C01 Interpolation Error Node Factors  (leaves 1013..1044, 32 leaves)

| ord | key | kind | expression | error = h**(n+1) f**(n+1)(xi) * P(p)/(n+1)! with P the node polynomial in p (expanded) |
|---:|:---|:---|:---|:---|
| | | | **Newton forward through Delta**n (nodes 0..n)** | |
| 1013 | `59e6f94f` | `Row` | `n = 1` | `p**2 - p` |
| 1014 | `5ae6fae2` | `Row` | `n = 2` | `p**3 - 3*p**2 + 2*p` |
| 1015 | `5be6fc75` | `Row` | `n = 3` | `p**4 - 6*p**3 + 11*p**2 - 6*p` |
| 1016 | `54e6f170` | `Row` | `n = 4` | `p**5 - 10*p**4 + 35*p**3 - 50*p**2 + 24*p` |
| 1017 | `55e6f303` | `Row` | `n = 5` | `p**6 - 15*p**5 + 85*p**4 - 225*p**3 + 274*p**2 - 120*p` |
| 1018 | `56e6f496` | `Row` | `n = 6` | `p**7 - 21*p**6 + 175*p**5 - 735*p**4 + 1624*p**3 - 1764*p**2 + 720*p` |
| | | | **Newton backward through nabla**n (nodes -n..0)** | |
| 1019 | `59e6f94f` | `Row` | `n = 1` | `p**2 + p` |
| 1020 | `5ae6fae2` | `Row` | `n = 2` | `p**3 + 3*p**2 + 2*p` |
| 1021 | `5be6fc75` | `Row` | `n = 3` | `p**4 + 6*p**3 + 11*p**2 + 6*p` |
| 1022 | `54e6f170` | `Row` | `n = 4` | `p**5 + 10*p**4 + 35*p**3 + 50*p**2 + 24*p` |
| 1023 | `55e6f303` | `Row` | `n = 5` | `p**6 + 15*p**5 + 85*p**4 + 225*p**3 + 274*p**2 + 120*p` |
| 1024 | `56e6f496` | `Row` | `n = 6` | `p**7 + 21*p**6 + 175*p**5 + 735*p**4 + 1624*p**3 + 1764*p**2 + 720*p` |
| | | | **Gauss forward through Delta**k (nodes added 0,1,-1,2,-2,...)** | |
| 1025 | `44adc8b6` | `Row` | `k = 2 (nodes 0,1,-1)` | `p**3 - p` |
| 1026 | `e88daf2d` | `Row` | `k = 3 (nodes 0,1,-1,2)` | `p**4 - 2*p**3 - p**2 + 2*p` |
| 1027 | `e89f3c45` | `Row` | `k = 4 (nodes 0,1,-1,2,-2)` | `p**5 - 5*p**3 + 4*p` |
| 1028 | `f1d6a53d` | `Row` | `k = 5 (nodes 0,1,-1,2,-2,3)` | `p**6 - 3*p**5 - 5*p**4 + 15*p**3 + 4*p**2 - 12*p` |
| 1029 | `e394d552` | `Row` | `k = 6 (nodes 0,1,-1,2,-2,3,-3)` | `p**7 - 14*p**5 + 49*p**3 - 36*p` |
| | | | **Stirling through delta**(2m) (nodes -m..m)** | |
| 1030 | `a7105cea` | `Row` | `m = 1` | `p**3 - p` |
| 1031 | `a6105b57` | `Row` | `m = 2` | `p**5 - 5*p**3 + 4*p` |
| 1032 | `a51059c4` | `Row` | `m = 3` | `p**7 - 14*p**5 + 49*p**3 - 36*p` |
| 1033 | `a4105831` | `Row` | `m = 4` | `p**9 - 30*p**7 + 273*p**5 - 820*p**3 + 576*p` |
| 1034 | `a310569e` | `Row` | `m = 5` | `p**11 - 55*p**9 + 1023*p**7 - 7645*p**5 + 21076*p**3 - 14400*p` |
| | | | **Bessel through delta**(2m+1) and Everett through delta**(2m) (nodes -m..m+1)** | |
| 1035 | `a8105e7d` | `Row` | `m = 0` | `p**2 - p` |
| 1036 | `a7105cea` | `Row` | `m = 1` | `p**4 - 2*p**3 - p**2 + 2*p` |
| 1037 | `a6105b57` | `Row` | `m = 2` | `p**6 - 3*p**5 - 5*p**4 + 15*p**3 + 4*p**2 - 12*p` |
| 1038 | `a51059c4` | `Row` | `m = 3` | `p**8 - 4*p**7 - 14*p**6 + 56*p**5 + 49*p**4 - 196*p**3 - 36*p**2 + 144*p` |
| 1039 | `a4105831` | `Row` | `m = 4` | `p**10 - 5*p**9 - 30*p**8 + 150*p**7 + 273*p**6 - 1365*p**5 - 820*p**4 + 4100*p**3 + 576*p**2 - 2880*p` |
| | | | **Maximum of the node factor at the centre interval** | |
| 1040 | `b1ff8ceb` | `Row` | `Bessel/Everett m = 0, max over 0 <= p <= 1 of \|P(p)\|/(2m+2)!` | `0.125 (at p = 1/2 the value is 1/8)` |
| 1041 | `37868a36` | `Row` | `Bessel/Everett m = 1, max over 0 <= p <= 1 of \|P(p)\|/(2m+2)!` | `0.0234375 (at p = 1/2 the value is 3/128)` |
| 1042 | `94e22ee9` | `Row` | `Bessel/Everett m = 2, max over 0 <= p <= 1 of \|P(p)\|/(2m+2)!` | `0.00488281 (at p = 1/2 the value is 5/1024)` |
| 1043 | `15aab3f4` | `Row` | `Bessel/Everett m = 3, max over 0 <= p <= 1 of \|P(p)\|/(2m+2)!` | `0.00106812 (at p = 1/2 the value is 35/32768)` |
| 1044 | `97434fc7` | `Row` | `Bessel/Everett m = 4, max over 0 <= p <= 1 of \|P(p)\|/(2m+2)!` | `0.000240326 (at p = 1/2 the value is 63/262144)` |


#### P06.C02 Lagrange Basis Polynomials on Equispaced Nodes 0..n  (leaves 1045..1062, 18 leaves)

| ord | key | kind | expression | polynomial in p |
|---:|:---|:---|:---|:---|
| | | | **n = 2** | |
| 1045 | `174df30f` | `Row` | `l_0(p)` | `(1/2)*p**2 - (3/2)*p + 1` |
| 1046 | `3619472a` | `Row` | `l_1(p)` | `-p**2 + 2*p` |
| 1047 | `53872771` | `Row` | `l_2(p)` | `(1/2)*p**2 - (1/2)*p` |
| | | | **n = 3** | |
| 1048 | `174df30f` | `Row` | `l_0(p)` | `-(1/6)*p**3 + p**2 - (11/6)*p + 1` |
| 1049 | `3619472a` | `Row` | `l_1(p)` | `(1/2)*p**3 - (5/2)*p**2 + 3*p` |
| 1050 | `53872771` | `Row` | `l_2(p)` | `-(1/2)*p**3 + 2*p**2 - (3/2)*p` |
| 1051 | `0fd77b6c` | `Row` | `l_3(p)` | `(1/6)*p**3 - (1/2)*p**2 + (1/3)*p` |
| | | | **n = 4** | |
| 1052 | `174df30f` | `Row` | `l_0(p)` | `(1/24)*p**4 - (5/12)*p**3 + (35/24)*p**2 - (25/12)*p + 1` |
| 1053 | `3619472a` | `Row` | `l_1(p)` | `-(1/6)*p**4 + (3/2)*p**3 - (13/3)*p**2 + 4*p` |
| 1054 | `53872771` | `Row` | `l_2(p)` | `(1/4)*p**4 - 2*p**3 + (19/4)*p**2 - 3*p` |
| 1055 | `0fd77b6c` | `Row` | `l_3(p)` | `-(1/6)*p**4 + (7/6)*p**3 - (7/3)*p**2 + (4/3)*p` |
| 1056 | `722dfb2b` | `Row` | `l_4(p)` | `(1/24)*p**4 - (1/4)*p**3 + (11/24)*p**2 - (1/4)*p` |
| | | | **n = 5** | |
| 1057 | `174df30f` | `Row` | `l_0(p)` | `-(1/120)*p**5 + (1/8)*p**4 - (17/24)*p**3 + (15/8)*p**2 - (137/60)*p + 1` |
| 1058 | `3619472a` | `Row` | `l_1(p)` | `(1/24)*p**5 - (7/12)*p**4 + (71/24)*p**3 - (77/12)*p**2 + 5*p` |
| 1059 | `53872771` | `Row` | `l_2(p)` | `-(1/12)*p**5 + (13/12)*p**4 - (59/12)*p**3 + (107/12)*p**2 - 5*p` |
| 1060 | `0fd77b6c` | `Row` | `l_3(p)` | `(1/12)*p**5 - p**4 + (49/12)*p**3 - (13/2)*p**2 + (10/3)*p` |
| 1061 | `722dfb2b` | `Row` | `l_4(p)` | `-(1/24)*p**5 + (11/24)*p**4 - (41/24)*p**3 + (61/24)*p**2 - (5/4)*p` |
| 1062 | `760eb0e6` | `Row` | `l_5(p)` | `(1/120)*p**5 - (1/12)*p**4 + (7/24)*p**3 - (5/12)*p**2 + (1/5)*p` |


#### P06.C03 Barycentric Weights and Lebesgue Constants  (leaves 1063..1130, 68 leaves)

| ord | key | kind | expression | values (computed exactly or numerically as stated) |
|---:|:---|:---|:---|:---|
| | | | **Equispaced barycentric weights (-1)**j C(n,j), nodes 0..n** | |
| 1063 | `5ae6fae2` | `Row` | `n = 2` | `[1, -2, 1] (times (-1)**n/n!/h**n for exact weights up to a common factor)` |
| 1064 | `5be6fc75` | `Row` | `n = 3` | `[1, -3, 3, -1] (times (-1)**n/n!/h**n for exact weights up to a common factor)` |
| 1065 | `54e6f170` | `Row` | `n = 4` | `[1, -4, 6, -4, 1] (times (-1)**n/n!/h**n for exact weights up to a common factor)` |
| 1066 | `55e6f303` | `Row` | `n = 5` | `[1, -5, 10, -10, 5, -1] (times (-1)**n/n!/h**n for exact weights up to a common factor)` |
| 1067 | `56e6f496` | `Row` | `n = 6` | `[1, -6, 15, -20, 15, -6, 1] (times (-1)**n/n!/h**n for exact weights up to a common factor)` |
| 1068 | `57e6f629` | `Row` | `n = 7` | `[1, -7, 21, -35, 35, -21, 7, -1] (times (-1)**n/n!/h**n for exact weights up to a common factor)` |
| 1069 | `60e70454` | `Row` | `n = 8` | `[1, -8, 28, -56, 70, -56, 28, -8, 1] (times (-1)**n/n!/h**n for exact weights up to a common factor)` |
| 1070 | `61e705e7` | `Row` | `n = 9` | `[1, -9, 36, -84, 126, -126, 84, -36, 9, -1] (times (-1)**n/n!/h**n for exact weights up to a common factor)` |
| 1071 | `059ac2ed` | `Row` | `n = 10` | `[1, -10, 45, -120, 210, -252, 210, -120, 45, -10, 1] (times (-1)**n/n!/h**n for exact weights up to a common factor)` |
| 1072 | `049ac15a` | `Row` | `n = 11` | `[1, -11, 55, -165, 330, -462, 462, -330, 165, -55, 11, -1] (times (-1)**n/n!/h**n for exact weights up to a common factor)` |
| 1073 | `039abfc7` | `Row` | `n = 12` | `[1, -12, 66, -220, 495, -792, 924, -792, 495, -220, 66, -12, 1] (times (-1)**n/n!/h**n for exact weights up to a common factor)` |
| | | | **Lebesgue constant of equispaced nodes on [-1,1] (computed)** | |
| 1074 | `5ae6fae2` | `Row` | `n = 2` | `1.25` |
| 1075 | `5be6fc75` | `Row` | `n = 3` | `1.6311` |
| 1076 | `54e6f170` | `Row` | `n = 4` | `2.2078` |
| 1077 | `55e6f303` | `Row` | `n = 5` | `3.1063` |
| 1078 | `56e6f496` | `Row` | `n = 6` | `4.5493` |
| 1079 | `57e6f629` | `Row` | `n = 7` | `6.9296` |
| 1080 | `60e70454` | `Row` | `n = 8` | `10.946` |
| 1081 | `61e705e7` | `Row` | `n = 9` | `17.849` |
| 1082 | `059ac2ed` | `Row` | `n = 10` | `29.9` |
| 1083 | `049ac15a` | `Row` | `n = 11` | `51.211` |
| 1084 | `039abfc7` | `Row` | `n = 12` | `89.324` |
| 1085 | `029abe34` | `Row` | `n = 13` | `158.09` |
| 1086 | `019abca1` | `Row` | `n = 14` | `283.18` |
| 1087 | `009abb0e` | `Row` | `n = 15` | `512.35` |
| 1088 | `ff9ab97b` | `Row` | `n = 16` | `934.53` |
| 1089 | `fe9ab7e8` | `Row` | `n = 17` | `1716.4` |
| 1090 | `fd9ab655` | `Row` | `n = 18` | `3170.4` |
| 1091 | `fc9ab4c2` | `Row` | `n = 19` | `5889.5` |
| 1092 | `eb9cd896` | `Row` | `n = 20` | `10986` |
| | | | **Lebesgue constant of Chebyshev points of the first kind (computed)** | |
| 1093 | `5ae6fae2` | `Row` | `n = 2` | `1.6667 (bound (2/pi) ln(n+1) + 1 = 1.6994)` |
| 1094 | `5be6fc75` | `Row` | `n = 3` | `1.8478 (bound (2/pi) ln(n+1) + 1 = 1.8825)` |
| 1095 | `54e6f170` | `Row` | `n = 4` | `1.9889 (bound (2/pi) ln(n+1) + 1 = 2.0246)` |
| 1096 | `55e6f303` | `Row` | `n = 5` | `2.1044 (bound (2/pi) ln(n+1) + 1 = 2.1407)` |
| 1097 | `56e6f496` | `Row` | `n = 6` | `2.2022 (bound (2/pi) ln(n+1) + 1 = 2.2388)` |
| 1098 | `57e6f629` | `Row` | `n = 7` | `2.287 (bound (2/pi) ln(n+1) + 1 = 2.3238)` |
| 1099 | `60e70454` | `Row` | `n = 8` | `2.3619 (bound (2/pi) ln(n+1) + 1 = 2.3988)` |
| 1100 | `61e705e7` | `Row` | `n = 9` | `2.4288 (bound (2/pi) ln(n+1) + 1 = 2.4659)` |
| 1101 | `059ac2ed` | `Row` | `n = 10` | `2.4894 (bound (2/pi) ln(n+1) + 1 = 2.5265)` |
| 1102 | `049ac15a` | `Row` | `n = 11` | `2.5448 (bound (2/pi) ln(n+1) + 1 = 2.5819)` |
| 1103 | `039abfc7` | `Row` | `n = 12` | `2.5957 (bound (2/pi) ln(n+1) + 1 = 2.6329)` |
| 1104 | `029abe34` | `Row` | `n = 13` | `2.6428 (bound (2/pi) ln(n+1) + 1 = 2.6801)` |
| 1105 | `019abca1` | `Row` | `n = 14` | `2.6867 (bound (2/pi) ln(n+1) + 1 = 2.724)` |
| 1106 | `009abb0e` | `Row` | `n = 15` | `2.7278 (bound (2/pi) ln(n+1) + 1 = 2.7651)` |
| 1107 | `ff9ab97b` | `Row` | `n = 16` | `2.7664 (bound (2/pi) ln(n+1) + 1 = 2.8037)` |
| 1108 | `fe9ab7e8` | `Row` | `n = 17` | `2.8027 (bound (2/pi) ln(n+1) + 1 = 2.8401)` |
| 1109 | `fd9ab655` | `Row` | `n = 18` | `2.8371 (bound (2/pi) ln(n+1) + 1 = 2.8745)` |
| 1110 | `fc9ab4c2` | `Row` | `n = 19` | `2.8698 (bound (2/pi) ln(n+1) + 1 = 2.9071)` |
| 1111 | `eb9cd896` | `Row` | `n = 20` | `2.9008 (bound (2/pi) ln(n+1) + 1 = 2.9382)` |
| | | | **Lebesgue constant of Chebyshev-Lobatto points (extrema) (computed)** | |
| 1112 | `5ae6fae2` | `Row` | `n = 2` | `1.25` |
| 1113 | `5be6fc75` | `Row` | `n = 3` | `1.6667` |
| 1114 | `54e6f170` | `Row` | `n = 4` | `1.7988` |
| 1115 | `55e6f303` | `Row` | `n = 5` | `1.9889` |
| 1116 | `56e6f496` | `Row` | `n = 6` | `2.0825` |
| 1117 | `57e6f629` | `Row` | `n = 7` | `2.2022` |
| 1118 | `60e70454` | `Row` | `n = 8` | `2.2747` |
| 1119 | `61e705e7` | `Row` | `n = 9` | `2.3619` |
| 1120 | `059ac2ed` | `Row` | `n = 10` | `2.421` |
| 1121 | `049ac15a` | `Row` | `n = 11` | `2.4894` |
| 1122 | `039abfc7` | `Row` | `n = 12` | `2.5393` |
| 1123 | `029abe34` | `Row` | `n = 13` | `2.5957` |
| 1124 | `019abca1` | `Row` | `n = 14` | `2.6388` |
| 1125 | `009abb0e` | `Row` | `n = 15` | `2.6867` |
| 1126 | `ff9ab97b` | `Row` | `n = 16` | `2.7246` |
| 1127 | `fe9ab7e8` | `Row` | `n = 17` | `2.7664` |
| 1128 | `fd9ab655` | `Row` | `n = 18` | `2.8002` |
| 1129 | `fc9ab4c2` | `Row` | `n = 19` | `2.8371` |
| 1130 | `eb9cd896` | `Row` | `n = 20` | `2.8678` |


#### P06.C04 Gregory End-Correction Weights  (leaves 1131..1136, 6 leaves)

| ord | key | kind | expression | quadrature weights w_0..w_(m-1) at the ends (interior weight 1, symmetric) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1131 | `9eea488a` | `Row` | `Gregory rule with 1 boundary weights (exact for degree <= 0)` | `[1/2]` |
| 1132 | `c91fa822` | `Row` | `Gregory rule with 2 boundary weights (exact for degree <= 1)` | `[5/12, 13/12]` |
| 1133 | `63345f4e` | `Row` | `Gregory rule with 3 boundary weights (exact for degree <= 2)` | `[3/8, 7/6, 23/24]` |
| 1134 | `efad26de` | `Row` | `Gregory rule with 4 boundary weights (exact for degree <= 3)` | `[251/720, 299/240, 211/240, 739/720]` |
| 1135 | `0aa52ad2` | `Row` | `Gregory rule with 5 boundary weights (exact for degree <= 4)` | `[95/288, 317/240, 23/30, 793/720, 157/160]` |
| 1136 | `aa642d7a` | `Row` | `Gregory rule with 6 boundary weights (exact for degree <= 5)` | `[19087/60480, 84199/60480, 18869/30240, 37621/30240, 55031/60480, 61343/60480]` |


#### P06.C05 Cardinal B-Splines M_n (kernels of Delta**n)  (leaves 1137..1156, 20 leaves)

| ord | key | kind | expression | pieces on [k, k+1] as polynomials in x (M_n = 0 outside [0,n]) |
|---:|:---|:---|:---|:---|
| | | | **M_2 (degree 1, knots 0..2)** | |
| 1137 | `4a1c79fb` | `Row` | `M_2 on [0,1]` | `x` |
| 1138 | `1ae94bdd` | `Row` | `M_2 on [1,2]` | `-x + 2` |
| | | | **M_3 (degree 2, knots 0..3)** | |
| 1139 | `396bf446` | `Row` | `M_3 on [0,1]` | `(1/2)*x**2` |
| 1140 | `e8a8e640` | `Row` | `M_3 on [1,2]` | `-x**2 + 3*x - 3/2` |
| 1141 | `40864eae` | `Row` | `M_3 on [2,3]` | `(1/2)*x**2 - 3*x + 9/2` |
| | | | **M_4 (degree 3, knots 0..4)** | |
| 1142 | `25db8d11` | `Row` | `M_4 on [0,1]` | `(1/6)*x**3` |
| 1143 | `0f313087` | `Row` | `M_4 on [1,2]` | `-(1/2)*x**3 + 2*x**2 - 2*x + 2/3` |
| 1144 | `86e4fff1` | `Row` | `M_4 on [2,3]` | `(1/2)*x**3 - 4*x**2 + 10*x - 22/3` |
| 1145 | `88704bdb` | `Row` | `M_4 on [3,4]` | `-(1/6)*x**3 + 2*x**2 - 8*x + 32/3` |
| | | | **M_5 (degree 4, knots 0..5)** | |
| 1146 | `9f55a214` | `Row` | `M_5 on [0,1]` | `(1/24)*x**4` |
| 1147 | `35f63ac2` | `Row` | `M_5 on [1,2]` | `-(1/6)*x**4 + (5/6)*x**3 - (5/4)*x**2 + (5/6)*x - 5/24` |
| 1148 | `f5b04b4c` | `Row` | `M_5 on [2,3]` | `(1/4)*x**4 - (5/2)*x**3 + (35/4)*x**2 - (25/2)*x + 155/24` |
| 1149 | `b9946dde` | `Row` | `M_5 on [3,4]` | `-(1/6)*x**4 + (5/2)*x**3 - (55/4)*x**2 + (65/2)*x - 655/24` |
| 1150 | `15b84f14` | `Row` | `M_5 on [4,5]` | `(1/24)*x**4 - (5/6)*x**3 + (25/4)*x**2 - (125/6)*x + 625/24` |
| | | | **M_6 (degree 5, knots 0..6)** | |
| 1151 | `a0e360f7` | `Row` | `M_6 on [0,1]` | `(1/120)*x**5` |
| 1152 | `ea6f1e39` | `Row` | `M_6 on [1,2]` | `-(1/24)*x**5 + (1/4)*x**4 - (1/2)*x**3 + (1/2)*x**2 - (1/4)*x + 1/20` |
| 1153 | `bfdab797` | `Row` | `M_6 on [2,3]` | `(1/12)*x**5 - x**4 + (9/2)*x**3 - (19/2)*x**2 + (39/4)*x - 79/20` |
| 1154 | `3144b8dd` | `Row` | `M_6 on [3,4]` | `-(1/12)*x**5 + (3/2)*x**4 - (21/2)*x**3 + (71/2)*x**2 - (231/4)*x + 731/20` |
| 1155 | `50f3aa37` | `Row` | `M_6 on [4,5]` | `(1/24)*x**5 - x**4 + (19/2)*x**3 - (89/2)*x**2 + (409/4)*x - 1829/20` |
| 1156 | `d42b70b9` | `Row` | `M_6 on [5,6]` | `-(1/120)*x**5 + (1/4)*x**4 - 3*x**3 + 18*x**2 - 54*x + 324/5` |


#### P06.C06 Euler-Maclaurin Bernoulli Coefficients  (leaves 1157..1166, 10 leaves)

| ord | key | kind | expression | B_(2k)/(2k)! (coefficient of D**(2k-1) in Delta**(-1) = 1/(e**D - 1)) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1157 | `340ca71c` | `Row` | `1` | `1/12` |
| 1158 | `370cabd5` | `Row` | `2` | `-1/720` |
| 1159 | `360caa42` | `Row` | `3` | `1/30240` |
| 1160 | `310ca263` | `Row` | `4` | `-1/1209600` |
| 1161 | `300ca0d0` | `Row` | `5` | `1/47900160` |
| 1162 | `330ca589` | `Row` | `6` | `-691/1307674368000` |
| 1163 | `320ca3f6` | `Row` | `7` | `1/74724249600` |
| 1164 | `3d0cb547` | `Row` | `8` | `-3617/10670622842880000` |
| 1165 | `3c0cb3b4` | `Row` | `9` | `43867/5109094217170944000` |
| 1166 | `1beb2a44` | `Row` | `10` | `-174611/802857662698291200000` |


### Part P07 — ERROR PROPAGATION, TRUNCATION AND ROUND-OFF, STABILITY  (leaves 1167..1203)


#### P07.C01 Difference Tables and Error Propagation  (leaves 1167..1174, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1167 | `0c1cef56` | `Rule` | `Difference Table` | `columns f_j, Delta f_j, Delta**2 f_j, ... where each entry is the difference of the two entries to its left; the entry Delta**k f_j sits between rows j and j+k; for a polynomial of degree m the column Delta**m is constant and Delta**(m+1) vanishes, which identifies the degree from data` |
| 1168 | `288c985b` | `Rule` | `Single-Error Fan Pattern` | `an error eps in one tabulated value f_j contributes eps*(-1)**(k-i) C(k,i) to the entry Delta**k f_(j-i) (i = 0..k): the binomial pattern eps, -eps (1,-1), (1,-2,1), (1,-3,3,-1), ... spreading as a fan; a misprint is located where the column pattern fits this fan` |
| 1169 | `7554c266` | `Rule` | `Maximum Error Growth` | `if every f_j has an error of at most eps then Delta**k f_j has error at most 2**k eps (sum_i C(k,i) = 2**k), attained for the alternating error pattern (-1)**j eps` |
| 1170 | `a6752cc3` | `Rule` | `Random Error Growth` | `for independent errors of variance sigma**2 the variance of Delta**k f_j is sigma**2 C(2k,k) (sum_i C(k,i)**2 = C(2k,k)): C(2k,k) = 2, 6, 20, 70, 252, 924, 3432, 12870 for k = 1..8; the standard deviation grows like 2**k/(pi k)**(1/4)` |
| 1171 | `8e8a891f` | `Rule` | `Noise Level from Differences` | `for data y_j = p(x_j) + noise with deg p < k and independent noise of variance sigma**2, E[(Delta**k y_j)**2] = C(2k,k) sigma**2, so sigma**2 is estimated by the mean of (Delta**k y_j)**2/C(2k,k) (the differences kill the smooth part exactly)` |
| 1172 | `9f735350` | `Rule` | `Smoothing by Differences (Whittaker)` | `minimising sum (y_j - z_j)**2 + lambda sum (Delta**k z_j)**2 gives (I + lambda (Delta**k)^T Delta**k) z = y (banded, solved in O(N k**2)); the discrete analogue of the Tikhonov-regularised spline smoother, with Eilers-Marx penalised splines (P-splines) as the basis version` |
| 1173 | `4f6971ed` | `Rule` | `Table Interpolation Error Estimate` | `if Delta**(n+1) f is of size D over the table then the Newton forward interpolant of degree n has error about \|C(p,n+1)\| D (D = Delta**(n+1) f_0), with \|C(p,n+1)\| <= 1/(n+1) for 0 <= p <= 1; used to decide how many differences to carry (stop when the next difference is below the rounding noise 2**k eps)` |
| 1174 | `926a263d` | `Rule` | `Order of Table Accuracy Rule` | `a table rounded to e units carries differences meaningful only while 2**k e is below the tolerance; k-th differences of rounded data fluctuate by up to 2**k times the rounding unit, so high-degree interpolation of low-precision tables is pointless beyond k ~ log2(tolerance/e)` |


#### P07.C02 Noise Amplification of Differences  (leaves 1175..1186, 12 leaves)

| ord | key | kind | expression | worst-case factor 2**k and random-error factor sqrt(C(2k,k)) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1175 | `ecfdc4d0` | `Row` | `Delta**1` | `2**k = 2; C(2k,k) = 2, sqrt = 1.4142` |
| 1176 | `effdc989` | `Row` | `Delta**2` | `2**k = 4; C(2k,k) = 6, sqrt = 2.4495` |
| 1177 | `eefdc7f6` | `Row` | `Delta**3` | `2**k = 8; C(2k,k) = 20, sqrt = 4.4721` |
| 1178 | `f1fdccaf` | `Row` | `Delta**4` | `2**k = 16; C(2k,k) = 70, sqrt = 8.3666` |
| 1179 | `f0fdcb1c` | `Row` | `Delta**5` | `2**k = 32; C(2k,k) = 252, sqrt = 15.8745` |
| 1180 | `f3fdcfd5` | `Row` | `Delta**6` | `2**k = 64; C(2k,k) = 924, sqrt = 30.3974` |
| 1181 | `f2fdce42` | `Row` | `Delta**7` | `2**k = 128; C(2k,k) = 3432, sqrt = 58.5833` |
| 1182 | `f5fdd2fb` | `Row` | `Delta**8` | `2**k = 256; C(2k,k) = 12870, sqrt = 113.4460` |
| 1183 | `f4fdd168` | `Row` | `Delta**9` | `2**k = 512; C(2k,k) = 48620, sqrt = 220.4994` |
| 1184 | `f37ceca0` | `Row` | `Delta**10` | `2**k = 1024; C(2k,k) = 184756, sqrt = 429.8325` |
| 1185 | `f47cee33` | `Row` | `Delta**11` | `2**k = 2048; C(2k,k) = 705432, sqrt = 839.9000` |
| 1186 | `f57cefc6` | `Row` | `Delta**12` | `2**k = 4096; C(2k,k) = 2704156, sqrt = 1644.4318` |


#### P07.C03 Truncation versus Round-Off and Stability  (leaves 1187..1203, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1187 | `3f0003de` | `Rule` | `Total Error Model` | `E(h) = \|C\| h**p \|f**(d+p)\| + u \|f\| S/h**d with u the unit round-off of the function values (relative error of f), S = sum_j \|w_j\| the noise gain of the stencil; the first term falls and the second rises as h decreases` |
| 1188 | `a3b342cb` | `Rule` | `Optimal Step` | `dE/dh = 0 gives h* = (d u S \|f\|/(p \|C\| \|f**(d+p)\|))**(1/(d+p)) ~ u**(1/(d+p)) and E(h*) ~ u**(p/(d+p)): first derivative, forward (p = 1): h* ~ sqrt(u), error ~ sqrt(u) ~ 1e-8; central (p = 2): h* ~ u**(1/3) ~ 6e-6, error ~ u**(2/3) ~ 1e-11; second derivative central: h* ~ u**(1/4) ~ 1e-4, error ~ u**(1/2) ~ 1e-8 (see the stencil tables for computed h*)` |
| 1189 | `eb42f751` | `Rule` | `Step for First Derivative Order p` | `h ~ eps**(1/(p+1)) scaled by the characteristic length x_c = max(\|x\|, typical scale): forward p = 1 gives h ~ sqrt(eps) x_c, central p = 2 gives eps**(1/3) x_c, fourth-order p = 4 gives eps**(1/5) x_c (about 7e-4), eighth-order eps**(1/9) (about 0.02); the attainable error is eps**(p/(p+1))` |
| 1190 | `f685ac57` | `Rule` | `Smooth Function with Hidden Scale` | `the step formulas assume \|f**(d+p)\| comparable to \|f\|/L**(d+p) for a length scale L of f (for analytic f the distance to the nearest singularity): then h* scales with L, h* ~ L (u S)**(1/(d+p)), and stencils of high order help only when h < L` |
| 1191 | `3655af02` | `Rule` | `Condition Number of Numerical Differentiation: the operator f` | `f' is unbounded: perturbing the data by delta changes a difference quotient by up to S delta/h**d, so the absolute condition number of the stencil is S/h**d (S = 1 for the 2-point first derivative, S = 4 for the 3-point second derivative of the central stencil with h**(-2))` |
| 1192 | `8e85fac7` | `Rule` | `Noise Gain Growth with Order` | `sum_j \|w_j\| of the central first-derivative stencils tends to infinity logarithmically with the order (\|w_j\| ~ 1/j): 1, 3/2, 11/6, 25/12, 137/60, 49/20 for p = 2..12 (order increases cost in noise gain, not exponentially)` |
| 1193 | `11ae130c` | `Rule` | `Ill-Conditioning of the Stencil Vandermonde System` | `solving the moment equations directly is ill-conditioned for wide stencils on non-clustered nodes (Vandermonde conditioning grows exponentially); Fornberg's recurrence avoids the solve and attains weights accurate to a few units of u relative to S` |
| 1194 | `3b19a8c0` | `Rule` | `Von Neumann Stability of Centered Space Discretisations` | `with e**(i k x) data the semi-discrete system u_t = -c D_h u has eigenvalues -i (c/h) kappa' with \|kappa'\| <= 1 for the 2nd-order central stencil (purely imaginary); forward Euler is unconditionally unstable on the imaginary axis, RK3 is stable for \|lambda\| dt <= sqrt(3) and RK4 for \|lambda\| dt <= 2*sqrt(2), i.e. c dt/h <= sqrt(3) and 2*sqrt(2) respectively` |
| 1195 | `f99ed0bf` | `Rule` | `FTCS for the Heat Equation` | `u_j^(n+1) = u_j^n + r delta**2 u_j^n with r = a dt/h**2: amplification g = 1 - 4 r sin**2(kappa/2), stable iff r <= 1/2; the implicit (BTCS) scheme has g = 1/(1 + 4 r sin**2(kappa/2)) unconditionally stable; Crank-Nicolson g = (1 - 2 r sin**2)/(1 + 2 r sin**2), \|g\| <= 1 for all r` |
| 1196 | `efea1fb2` | `Rule` | `Lax-Wendroff Amplification` | `for u_t + c u_x = 0 with nu = c dt/h: g = 1 - i nu sin(kappa) - nu**2 (1 - cos kappa), \|g\|**2 = 1 - 4 nu**2 (1 - nu**2) sin**4(kappa/2), stable iff \|nu\| <= 1; modified equation u_t + c u_x = -(c h**2/6)(1 - nu**2) u_xxx + ...` |
| 1197 | `b15533bc` | `Rule` | `Upwind Amplification` | `first-order upwind (c > 0): g = 1 - nu (1 - e**(-i kappa)), \|g\|**2 = 1 - 4 nu (1 - nu) sin**2(kappa/2), stable iff 0 <= nu <= 1; modified equation u_t + c u_x = (c h/2)(1 - nu) u_xx - (c h**2/6)(2 nu**2 - 3 nu + 1) u_xxx + ...` |
| 1198 | `24f55d99` | `Rule` | `Leapfrog Amplification` | `u_j^(n+1) = u_j^(n-1) - nu (u_(j+1)^n - u_(j-1)^n): g**2 + 2 i nu sin(kappa) g - 1 = 0, \|g\| = 1 for \|nu\| <= 1 (non-dissipative, parasitic computational mode g_2 = -conj(g_1)), unstable for \|nu\| > 1 (CFL)` |
| 1199 | `0296c905` | `Rule` | `CFL Condition` | `a necessary stability condition: the numerical domain of dependence must contain the physical one, c dt/h <= 1 for explicit three-point advection stencils; wider stencils of width s allow \|nu\| up to s/2-like bounds for the corresponding scheme` |
| 1200 | `1a98fdce` | `Rule` | `Lax Equivalence Theorem` | `for a well-posed linear initial-value problem and a consistent finite-difference scheme, stability is necessary and sufficient for convergence; the rate equals the order of consistency when the scheme is stable in the norm used` |
| 1201 | `236aafc7` | `Rule` | `Kreiss Matrix and Stability with Boundaries` | `with boundaries, von Neumann analysis is not sufficient; GKS (Gustafsson-Kreiss-Sundstrom) or energy methods with summation-by-parts operators prove stability; diagonal-norm SBP with simultaneous approximation terms (SAT) gives an energy estimate by construction` |
| 1202 | `2a9a61b7` | `Rule` | `Supraconvergence` | `on smoothly varying non-uniform grids a scheme with first-order truncation error in the interior can converge with second order globally (Kreiss, Manteuffel, Swartz, Wendroff, White 1986); consistency in the local sense is not necessary for global accuracy` |
| 1203 | `6dc155a6` | `Rule` | `Differentiation Matrix Norm Growth` | `the central-difference first-derivative matrix has spectral norm 1/h (kappa' <= 1), second-derivative norm 4/h**2; the spectral (Fourier) matrix has norm pi/h, the Chebyshev matrix norm grows like N**2 (smallest node spacing ~ 1/N**2); condition of the stencil matrix controls round-off and stiffness` |


### Part P08 — FALLBACK AND APPROXIMATION METHODS: FINITE DIFFERENCES  (leaves 1204..1352)


#### P08.C01 Diagnosis and Selection of a Differentiation Method  (leaves 1204..1207, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1204 | `9f3a3641` | `Rule` | `Decision Table by Function Access: closed form available` | `symbolic or algorithmic differentiation (exact); analytic black box that accepts complex arguments -> complex step (no subtraction, error ~ eps); real black box, smooth, noise-free -> Richardson-Ridders or optimal-step central differences; noisy data -> regularised or local-polynomial differentiation (Savitzky-Golay, smoothing splines, TV); scattered data -> RBF-FD or moving least squares; periodic or Chebyshev-sampled analytic data -> spectral differentiation` |
| 1205 | `2db2ca51` | `Rule` | `Cost of Derivative Information: gradient of f: R**n` | `R by forward differences n+1 evaluations, central 2n, complex step n, forward-mode AD n passes, reverse-mode AD about 3-5 evaluations independent of n (adjoint); Jacobian of F: R**n -> R**m: n passes forward or m passes reverse, reduced by sparsity colouring to the colour count; Hessian by differences of gradients 2n gradient evaluations` |
| 1206 | `f8911a84` | `Rule` | `When Finite Differences Are the Only Option` | `the function is an external simulation or measured response, is non-smooth only on a measure-zero set, or the source is unavailable; then accuracy is limited to u**(p/(d+p)) and the step must be chosen from a noise estimate of the evaluation, not from machine epsilon alone` |
| 1207 | `797d3503` | `Rule` | `Noise-Aware Step Choice` | `if the evaluation noise is sigma (absolute, from iterative solvers or measurement) replace u \|f\| by sigma in the total error model: h* = (d sigma S/(p \|C\| \|f**(d+p)\|))**(1/(d+p)); estimate sigma from the high-order difference table of f at nearby points (E[(Delta**k f)**2] = C(2k,k) sigma**2, see the error-propagation chapter) and the derivative scale from a pilot difference` |


#### P08.C02 Complex-Step and Hyper-Dual Differentiation  (leaves 1208..1214, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1208 | `adcc6f33` | `Rule` | `Complex-Step Derivative (Lyness-Moler, Squire-Trapp)` | `f'(x) = Im f(x + i h)/h + O(h**2) for real analytic f given by a real-coefficient program: Im f(x + i h) = h f' - h**3 f'''/6 + ...; there is no subtractive cancellation, so h = 1e-20 gives a derivative accurate to machine precision (checked: f = e**x sin x at x = 0.7 gives error < 1e-15; at h = 0.1 the error equals -h**2 f'''/6 to within 5 percent)` |
| 1209 | `b39eee2e` | `Rule` | `Complex-Step Conditions` | `every operation must be analytic in the complex extension and not use abs, max, min, conjugate, comparison of real parts or complex-unsafe library calls (use the complex-aware branch: abs(z) = z if Re z >= 0 else -z); the program must preserve the real-coefficient property; cost is 2-4 real evaluations per derivative direction (complex multiplication ~ 3-4 flops)` |
| 1210 | `d34de473` | `Rule` | `Complex-Step for Second Derivatives` | `not first-order immune to cancellation: f''(x) ~ 2 (f(x) - Re f(x + i h))/h**2 has subtractive cancellation (error u/h**2 + h**2 f''''/12); use hyper-dual or multicomplex numbers or complex-step combined with a central step: f''(x) ~ Im(f(x + h + i h2) - f(x - h + i h2))/(2 h h2) (Lai-Crassidis, mixed complex-real)` |
| 1211 | `e63b9cd9` | `Rule` | `Hyper-Dual Numbers (Fike-Alonso)` | `x = a_0 + a_1 e_1 + a_2 e_2 + a_12 e_1 e_2 with e_1**2 = e_2**2 = (e_1 e_2)**2 = 0; evaluating f(x_0 + e_1 + e_2) returns f(x_0), f'(x_0) (e_1 and e_2 parts) and f''(x_0) (e_1 e_2 part) exactly with no step size and no cancellation: f(a) = f(a_0) + f'(a_0)(a_1 e_1 + a_2 e_2) + (f''(a_0) a_1 a_2 + f'(a_0) a_12) e_1 e_2 (checked: e**x sin x at x = 0.9 gives f'' = 2 e**x cos x to 1e-13); the Hessian needs one evaluation per pair (e_i, e_j)` |
| 1212 | `f732d59e` | `Rule` | `Multicomplex and Taylor-Mode Numbers` | `multicomplex numbers C_n (Lantoine-Russell-Dargent) give derivatives to order n with machine precision; Taylor-mode (jet) arithmetic propagates truncated Taylor series f(x + t) = sum f_k t**k through the program with convolution recurrences: order-d series products cost O(d**2), elementary functions via ODE recurrences (exp: k e_k = sum_(j=1..k) j a_j e_(k-j)), so all derivatives to order d come from one pass` |
| 1213 | `e6e17e87` | `Rule` | `Cauchy Integral Differentiation (Lyness-Moler, Fornberg)` | `for f analytic in \|z - x\| <= r: f**(n)(x) ~ (n!/(N r**n)) sum_(k=0..N-1) f(x + r e**(2 pi i k/N)) e**(-2 pi i n k/N) (one FFT of N samples gives all derivatives n < N/2 at once); aliasing error ~ n! r**N a_(n+N) with a_m the Taylor coefficients, so the error decays geometrically in N when r is below the radius of convergence; the rounding error is ~ u max\|f\| n!/r**n` |
| 1214 | `c2553bc2` | `Rule` | `Choosing the Contour Radius` | `a larger r reduces rounding amplification (the factor n!/r**n) but increases aliasing and must stay inside the analyticity disc; a practical choice is r about half the distance to the nearest singularity and N a few times n (checked: e**z with r = 1, N = 32, n = 5 gives f**(5)(0) = 1 to 1e-12; r = 0.5, N = 24, n = 8 to 1e-8, limited by the rounding factor n!/r**n times u)` |


#### P08.C03 Error-Controlled Differentiation (Ridders, Richardson, Order Selection)  (leaves 1215..1219, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1215 | `06a4ba30` | `Rule` | `Ridders Extrapolation (Neville Table on Central Differences)` | `compute A_(0,i) = (f(x + h_i) - f(x - h_i))/(2 h_i) with h_i = h/con**i (con = 1.4), then A_(j,i) = (A_(j-1,i) con**(2j) - A_(j-1,i-1))/(con**(2j) - 1) eliminating h**2, h**4, ...; the error estimate err = max(\|A_(j,i) - A_(j-1,i)\|, \|A_(j,i) - A_(j-1,i-1)\|) of the best entry and the stop test \|A_(i,i) - A_(i-1,i-1)\| >= 2 err (safe factor 2) make it self-terminating; 2-20 evaluations; the returned error estimate bounded the true error in the checks (exp at 1, sin at 0.3, 1/(1+25x**2) at 0.4)` |
| 1216 | `32437c10` | `Rule` | `Richardson Error Estimate` | `with D(h) of order p: error(D(h/2)) ~ (D(h/2) - D(h))/(2**p - 1); the extrapolated value D(h/2) + (D(h/2) - D(h))/(2**p - 1) has order p+2 for central differences (even expansion) and p+1 for one-sided ones; the same quotient estimates the truncation error for automatic step halving` |
| 1217 | `5e81994d` | `Rule` | `Stencil-Order Selection by Neighbouring Orders` | `the difference of two consecutive central stencils of orders p and p+2 estimates the error of the lower one: err_p ~ \|D_(p+2) - D_p\| (and accuracy improves while this decreases); choose the order and h minimising the estimated total error err_p + (noise gain S) u \|f\|/h**d, increasing p until the estimate stagnates at the noise floor (checked on e**x: estimate within 25 percent of the true error of D_2 at h = 0.1)` |
| 1218 | `c488fba7` | `Rule` | `Stepleman-Winarsky and Gill-Murray Step Searches` | `iterate h_k = h_0/2**k computing central differences until the sequence of differences stops being monotone (noise reached) and take the last monotone value; Gill-Murray-Saunders-Wright instead chooses the step so that the ratio of truncation to round-off error of a two-sided difference is about 1/2 using an estimate of the third derivative from the table of differences` |
| 1219 | `b356a5cc` | `Rule` | `Bounds from Divided Differences (certified differentiation)` | `with interval arithmetic: f'(x) is enclosed by [x0,x1] difference quotients f[x0,x1] = f'(xi) for some xi in [x0,x1] (mean value), hence f'(x) in f'(I) interval extension of the derivative over I; Taylor models of order n enclose f in a polynomial plus an interval remainder and the derivative follows from the polynomial part with a rigorous remainder bound` |


#### P08.C04 Noise-Robust and Regularised Differentiation  (leaves 1220..1229, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1220 | `0d0f29da` | `Rule` | `Whittaker-Tikhonov Smoothing Differentiation` | `solve (I + lambda D_2^T D_2) z = y (second-difference penalty; banded, O(N) with a banded Cholesky) and differentiate z by central differences; lambda sets the smoothing length (effective window ~ lambda**(1/4) points); checked on sin(6x) with noise 0.01 on 121 points, lambda = 100: max derivative error 0.25 in the interior versus 2.37 for the plain central difference` |
| 1221 | `8f73c36a` | `Rule` | `Generalised Cross-Validation for lambda` | `choose lambda minimising GCV(lambda) = N \|\|(I - H_lambda) y\|\|**2/(N - tr H_lambda)**2 with H_lambda = (I + lambda D_2^T D_2)**(-1) (influence matrix; tr H via banded inversion or Hutchinson estimates); alternatives: L-curve corner, Morozov discrepancy \|\|z - y\|\| = N sigma**2 when the noise level is known` |
| 1222 | `c5013517` | `Rule` | `Tikhonov Regularisation of Differentiation as an Integral Equation` | `derivative u = f' solves A u = f - f(0) with A the integration operator (compact, singular values ~ 1/(k pi), so the inverse amplifies noise by k pi at wave number k); minimising \|\|A u - f_delta\|\|**2 + alpha \|\|u'\|\|**2 gives the error O(delta**(1/2)) for general data and O(delta**(2/3)) under source conditions (optimal rates of Tikhonov theory)` |
| 1223 | `49280983` | `Rule` | `Total-Variation Regularised Differentiation (Chartrand 2011)` | `minimise 0.5 \|\|A u - (y - y_0)\|\|**2 + alpha sum_i sqrt((u_(i+1) - u_i)**2 + eps**2) h with A the cumulative-sum (integration) matrix; solved by lagged diffusivity: (A^T A + alpha L^T diag(1/sqrt((L u)**2 + eps**2)) L) u^(k+1) = A^T (y - y_0), 10-50 iterations; preserves jump discontinuities of the derivative where the H1 Tikhonov penalty smears them` |
| 1224 | `7605b135` | `Rule` | `TV versus H1 on a Kink` | `for y = \|x - 0.5\| plus noise 0.002 on 81 points the derivative (a +-1 jump) is recovered with mean absolute error 0.059 by TV and 0.127 by the H1 (first-difference) penalty at the same alpha = 5e-4 (checked by running both)` |
| 1225 | `0fb8a676` | `Rule` | `Local Polynomial Regression (LOESS) Derivatives` | `fit a weighted polynomial of degree k in a window with kernel weights K((x_j - x)/b) and take the coefficient of the linear term as the derivative estimate; for a first derivative use odd k (k = 2 gives the same estimator as k = 1 in the interior, k = 3 improves the bias order) which is adaptive at boundaries; variance ~ sigma**2/(N b**3), bias ~ b**(k) f**(k+1), so the optimal bandwidth balances them (b ~ N**(-1/(2k+3)))` |
| 1226 | `704cac21` | `Rule` | `Smoothing Spline Derivative` | `the smoothing spline minimising sum (y_j - s(x_j))**2 + lambda integral (s'')**2 is a natural cubic spline computed in O(N) by the Reinsch banded algorithm; s' is the derivative estimate; the equivalent kernel has bandwidth ~ (lambda/N)**(1/4) and lambda is chosen by GCV or REML` |
| 1227 | `c939512d` | `Rule` | `Kalman-Based Derivative Estimation` | `model x = (position, velocity, acceleration) as a continuous-time white-noise-jerk process, discretised exactly on the sampling grid with transition matrix [[1,h,h**2/2],[0,1,h],[0,0,1]]; the Kalman smoother (Rauch-Tung-Striebel) returns smoothed derivative estimates with variances; its steady-state gain equals the alpha-beta-gamma tracker` |
| 1228 | `754c011f` | `Rule` | `Lanczos Differentiator` | `f'(x_0) ~ (1/h) sum_(k=-m..m) k y_k/sum_k k**2 = 3 sum_k k y_k/(h m (m+1)(2m+1)): least-squares slope over 2m+1 points; variance 3 sigma**2/(h**2 m (m+1)(2m+1)) (Savitzky-Golay order 1; see the SG table)` |
| 1229 | `6c136c15` | `Rule` | `Variance of Slope Estimators` | `the first-derivative estimators with weights w have variance sigma**2 sum w**2/h**2: central 2-point (m = 1) sigma**2/(2h**2); Lanczos m = 2: sigma**2/(10 h**2); m = 3: sigma**2/(28 h**2); m = 4: sigma**2/(60 h**2) (sum w**2 = 1/sum k**2: exact)` |


#### P08.C05 Differentiation on Scattered Data  (leaves 1230..1233, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1230 | `cf2489d2` | `Rule` | `RBF-FD Weights (Polyharmonic Spline plus Polynomial)` | `for scattered nodes x_j in a stencil of size n and the operator L (e.g. d/dx, Laplacian) solve [[Phi, P],[P^T, 0]] [w; lambda] = [L phi(\|x - x_j\|)\|_(x_c); L p(x_c)] with phi(r) = r**(2k+1) (polyharmonic) and P the monomials of degree <= m; the weights are exact for polynomials of degree <= m and the system is nonsingular for unisolvent nodes; typical choice phi = r**3, m = 1-3 in 1D to 3D with n = 2 binom(m+d, d) nodes; checked (1D, 7 random nodes, r**3 + linear): sum w = 0, sum w (x_j - x_c) = 1 and the derivative of sin(3x) correct to 5.7e-04` |
| 1231 | `de91bed0` | `Rule` | `RBF-FD Shape-Parameter Free Convergence` | `with polyharmonic phi = r**(2k+1) and polynomial degree m the stencil formula has order m + 1 - d (for derivative order d) independent of any shape parameter (Flyer-Fornberg-Bayona-Wright); Gaussian or multiquadric RBF-FD in the flat limit reproduces the pseudo-spectral/polynomial weights (Fornberg-Wright), at the price of ill-conditioned bases (use RBF-QR, Contour-Pade or Hilbert-Schmidt expansions)` |
| 1232 | `23981a13` | `Rule` | `Moving Least Squares and Generalised Finite Differences` | `at x_c fit p(x) = sum_(k<=m) a_k (x - x_c)**k minimising sum_j W(x_j - x_c)(f_j - p(x_j))**2 (Gaussian or compact weights W); the normal equations (P^T W P) a = P^T W f give a_1 = f'(x_c) with weights w_j = [(P^T W P)**(-1) P^T W]_(1,j); exact for polynomials of degree <= m (checked m = 2, 8 scattered points); the weights depend on the geometry only, so a differentiation matrix is assembled once` |
| 1233 | `f4e2118b` | `Rule` | `Choosing the Stencil on Scattered Nodes` | `n nearest neighbours with n >= 2 binom(m+d, d); avoid collinear or concyclic degeneracies (unisolvency); adaptively enlarge the stencil until the condition number of the local system is below ~1e8; the cost is one dense n x n solve per node (O(N n**3)), embarrassingly parallel` |


#### P08.C06 Differentiation Matrices on Nonuniform Grids and Adjoints  (leaves 1234..1237, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1234 | `7b27d7fb` | `Rule` | `Second-Derivative Matrix from Barycentric Formulas (Welfert)` | `D2_ij = 2 D_ij (D_ii - 1/(x_i - x_j)) for i != j and D2_ii = -sum_(j != i) D2_ij, with D_ij = (w_j/w_i)/(x_i - x_j); equals D**2 exactly (checked on 5 arbitrary nodes to 1e-9, and the recurrence for m = 3 to 1e-8) at O(N**2) cost, and the m-th derivative matrix follows by the recurrence D^(m)_ij = (m/(x_i - x_j))(w_j/w_i D^(m-1)_ii - D^(m-1)_ij) (Welfert 1997)` |
| 1235 | `38c80b57` | `Rule` | `Adjoint of a Difference Stencil (Reverse Mode)` | `if y_i = sum_j w_j u_(i+o_j) then the reverse-mode (transposed) operator is ubar_k = sum_j w_j ybar_(k-o_j): the same weights with reflected offsets (forward difference Delta^T = -nabla with zero extension; central second difference is self-adjoint); the dot-product test <D u, v> = <u, D^T v> verifies an implementation (checked for the forward difference to 1e-12)` |
| 1236 | `297d8796` | `Rule` | `Discrete versus Continuous Adjoint` | `differentiate-then-discretise (continuous adjoint) gives gradients inconsistent with the discretised objective by O(h**p); discretise-then-differentiate (algorithmic differentiation of the finite-difference program, i.e. transposing every stencil and time step in reverse order) gives the exact gradient of the discrete objective; memory O(steps x state) is reduced by binomial checkpointing (Griewank-Walther revolve: l checkpoints, O(log) recomputation factor)` |
| 1237 | `4e53a0f7` | `Rule` | `Differentiating Through Implicit Finite-Difference Solves` | `for A(theta) u = b(theta) the sensitivity du/dtheta = A**(-1)(db/dtheta - dA/dtheta u) and the adjoint gradient dJ/dtheta = lambda^T(db/dtheta - dA/dtheta u) with A^T lambda = (dJ/du)^T: one extra linear solve with the transposed (banded) matrix, regardless of the number of parameters` |


#### P08.C07 Jacobian Estimation and Sparse Colouring  (leaves 1238..1244, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1238 | `3d3ca9ef` | `Rule` | `Curtis-Powell-Reid Grouping` | `columns of the Jacobian sparsity pattern that share no row (structurally orthogonal) are perturbed together: one function evaluation F(x + h sum_(j in group) e_j) yields the nonzeros of all those columns by reading row i from the unique column of the group with a nonzero in row i; the number of evaluations equals the number of groups (greedy first-fit in column order is the CPR algorithm; Coleman-More add degree orderings and graph colouring heuristics, Newsam-Ramsdell give exact group formulas for banded patterns)` |
| 1239 | `9652ff76` | `Rule` | `Colour Counts for Standard Patterns` | `tridiagonal: 3 evaluations (checked: greedy grouping gives 3 for n = 30 and recovers a random tridiagonal Jacobian exactly), pentadiagonal: 5 (checked), banded with lower plus upper bandwidth beta: beta + 1 groups (columns j and j + beta + 1 are orthogonal) independent of n; 2D five-point stencil: 5 groups with colour (i + 2 j) mod 5 (checked on an 8 x 8 grid), 2D nine-point stencil: 9 groups with colour (i mod 3) + 3 (j mod 3) (checked); 3D seven-point: 7 groups by (i + 2 j + 4 k) mod 7 (lower bound = maximum row count in each case, so these are optimal)` |
| 1240 | `70781e15` | `Rule` | `Lower Bound and Hardness` | `the number of evaluations is at least the maximum number of nonzeros in a row; minimum column partitioning is the distance-2 colouring (column intersection graph colouring) problem, NP-hard in general, so heuristics (smallest-last, incidence degree, DSATUR) are used; for symmetric Hessians star or acyclic colourings of the adjacency graph exploit symmetry (Coleman-More, Gebremedhin-Manne-Pothen) and often halve the count` |
| 1241 | `5aabb035` | `Rule` | `Finite-Difference Jacobian Step` | `perturb component j by h_j = sqrt(eps)(1 + \|x_j\|) (forward) or eps**(1/3)(1 + \|x_j\|) (central); in a colour group use the maximum safe common step or a per-component step with the sparse recovery dividing by the individual h_j; matrix-free Newton-Krylov uses J v ~ (F(x + h v) - F(x))/h with h = sqrt(eps)(1 + \|\|x\|\|)/\|\|v\|\| (Brown-Saad)` |
| 1242 | `895e0f69` | `Rule` | `Broyden and Quasi-Newton Updates in Place of Differences` | `to avoid recomputing the Jacobian use the secant update J_(k+1) = J_k + (y - J_k s) s^T/(s^T s) (Broyden good method; satisfies J_(k+1) s = y and is the minimal Frobenius change); superlinear convergence for smooth F, each update needs no extra function evaluation; limited-memory versions store the s, y pairs only` |
| 1243 | `ce6b8ada` | `Rule` | `Gradient by Forward-Mode Versus Differences: for f: R**n` | `R forward differences cost n+1 evaluations with error ~ sqrt(eps) while forward-mode AD costs about n passes at 2-3 times an evaluation each with exact result; reverse mode costs a small constant times one evaluation for any n; finite differences remain preferable only for non-differentiable-code black boxes` |
| 1244 | `9ab50bbc` | `Rule` | `Hessian-Vector Products` | `H v ~ (grad f(x + h v) - grad f(x - h v))/(2h) (central, 2 gradient evaluations, error O(h**2)) or exactly by forward-over-reverse AD; matrix-free Newton-CG and Lanczos use only these products, never the Hessian itself` |


#### P08.C08 Savitzky-Golay Filters (exact coefficients, window -m..m, unit spacing)  (leaves 1245..1330, 86 leaves)

| ord | key | kind | expression | coefficients w_(-m..m); apply as (1/h**d) sum_j w_j y_(i+j) |
|---:|:---|:---|:---|:---|
| | | | **smoothing, polynomial order 2** | |
| 1245 | `80ce2287` | `Row` | `window 5 (m = 2)` | `(1/35)*[-3, 12, 17, 12, -3]; noise gain sum w**2 = 17/35` |
| 1246 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/21)*[-2, 3, 6, 7, 6, 3, -2]; noise gain sum w**2 = 1/3` |
| 1247 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/231)*[-21, 14, 39, 54, 59, 54, 39, 14, -21]; noise gain sum w**2 = 59/231` |
| 1248 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/429)*[-36, 9, 44, 69, 84, 89, 84, 69, 44, 9, -36]; noise gain sum w**2 = 89/429` |
| 1249 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/143)*[-11, 0, 9, 16, 21, 24, 25, 24, 21, 16, 9, 0, -11]; noise gain sum w**2 = 25/143` |
| 1250 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/1105)*[-78, -13, 42, 87, 122, 147, 162, 167, 162, 147, 122, 87, 42, -13, -78]; noise gain sum w**2 = 167/1105` |
| 1251 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/323)*[-21, -6, 7, 18, 27, 34, 39, 42, 43, 42, 39, 34, 27, 18, 7, -6, -21]; noise gain sum w**2 = 43/323` |
| | | | **smoothing, polynomial order 3** | |
| 1252 | `80ce2287` | `Row` | `window 5 (m = 2)` | `(1/35)*[-3, 12, 17, 12, -3]; noise gain sum w**2 = 17/35` |
| 1253 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/21)*[-2, 3, 6, 7, 6, 3, -2]; noise gain sum w**2 = 1/3` |
| 1254 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/231)*[-21, 14, 39, 54, 59, 54, 39, 14, -21]; noise gain sum w**2 = 59/231` |
| 1255 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/429)*[-36, 9, 44, 69, 84, 89, 84, 69, 44, 9, -36]; noise gain sum w**2 = 89/429` |
| 1256 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/143)*[-11, 0, 9, 16, 21, 24, 25, 24, 21, 16, 9, 0, -11]; noise gain sum w**2 = 25/143` |
| 1257 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/1105)*[-78, -13, 42, 87, 122, 147, 162, 167, 162, 147, 122, 87, 42, -13, -78]; noise gain sum w**2 = 167/1105` |
| 1258 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/323)*[-21, -6, 7, 18, 27, 34, 39, 42, 43, 42, 39, 34, 27, 18, 7, -6, -21]; noise gain sum w**2 = 43/323` |
| | | | **smoothing, polynomial order 4** | |
| 1259 | `80ce2287` | `Row` | `window 5 (m = 2)` | `(1/1)*[0, 0, 1, 0, 0]; noise gain sum w**2 = 1` |
| 1260 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/231)*[5, -30, 75, 131, 75, -30, 5]; noise gain sum w**2 = 131/231` |
| 1261 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/429)*[15, -55, 30, 135, 179, 135, 30, -55, 15]; noise gain sum w**2 = 179/429` |
| 1262 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/429)*[18, -45, -10, 60, 120, 143, 120, 60, -10, -45, 18]; noise gain sum w**2 = 1/3` |
| 1263 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/2431)*[110, -198, -135, 110, 390, 600, 677, 600, 390, 110, -135, -198, 110]; noise gain sum w**2 = 677/2431` |
| 1264 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/46189)*[2145, -2860, -2937, -165, 3755, 7500, 10125, 11063, 10125, 7500, 3755, -165, -2937, -2860, 2145]; noise gain sum w**2 = 851/3553` |
| 1265 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/4199)*[195, -195, -260, -117, 135, 415, 660, 825, 883, 825, 660, 415, 135, -117, -260, -195, 195]; noise gain sum w**2 = 883/4199` |
| | | | **smoothing, polynomial order 5** | |
| 1266 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/231)*[5, -30, 75, 131, 75, -30, 5]; noise gain sum w**2 = 131/231` |
| 1267 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/429)*[15, -55, 30, 135, 179, 135, 30, -55, 15]; noise gain sum w**2 = 179/429` |
| 1268 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/429)*[18, -45, -10, 60, 120, 143, 120, 60, -10, -45, 18]; noise gain sum w**2 = 1/3` |
| 1269 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/2431)*[110, -198, -135, 110, 390, 600, 677, 600, 390, 110, -135, -198, 110]; noise gain sum w**2 = 677/2431` |
| 1270 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/46189)*[2145, -2860, -2937, -165, 3755, 7500, 10125, 11063, 10125, 7500, 3755, -165, -2937, -2860, 2145]; noise gain sum w**2 = 851/3553` |
| 1271 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/4199)*[195, -195, -260, -117, 135, 415, 660, 825, 883, 825, 660, 415, 135, -117, -260, -195, 195]; noise gain sum w**2 = 883/4199` |
| | | | **first derivative, polynomial order 2** | |
| 1272 | `80ce2287` | `Row` | `window 5 (m = 2)` | `(1/10)*[-2, -1, 0, 1, 2]; noise gain sum w**2 = 1/10` |
| 1273 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/28)*[-3, -2, -1, 0, 1, 2, 3]; noise gain sum w**2 = 1/28` |
| 1274 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/60)*[-4, -3, -2, -1, 0, 1, 2, 3, 4]; noise gain sum w**2 = 1/60` |
| 1275 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/110)*[-5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5]; noise gain sum w**2 = 1/110` |
| 1276 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/182)*[-6, -5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5, 6]; noise gain sum w**2 = 1/182` |
| 1277 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/280)*[-7, -6, -5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5, 6, 7]; noise gain sum w**2 = 1/280` |
| 1278 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/408)*[-8, -7, -6, -5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8]; noise gain sum w**2 = 1/408` |
| | | | **first derivative, polynomial order 3** | |
| 1279 | `80ce2287` | `Row` | `window 5 (m = 2)` | `(1/12)*[1, -8, 0, 8, -1]; noise gain sum w**2 = 65/72` |
| 1280 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/252)*[22, -67, -58, 0, 58, 67, -22]; noise gain sum w**2 = 397/1512` |
| 1281 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/1188)*[86, -142, -193, -126, 0, 126, 193, 142, -86]; noise gain sum w**2 = 815/7128` |
| 1282 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/5148)*[300, -294, -532, -503, -296, 0, 296, 503, 532, 294, -300]; noise gain sum w**2 = 1865/30888` |
| 1283 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/24024)*[1133, -660, -1578, -1796, -1489, -832, 0, 832, 1489, 1796, 1578, 660, -1133]; noise gain sum w**2 = 5167/144144` |
| 1284 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/334152)*[12922, -4121, -14150, -18334, -17842, -13843, -7506, 0, 7506, 13843, 17842, 18334, 14150, 4121, -12922]; noise gain sum w**2 = 46205/2004912` |
| 1285 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/23256)*[748, -98, -643, -930, -1002, -902, -673, -358, 0, 358, 673, 902, 1002, 930, 643, 98, -748]; noise gain sum w**2 = 2191/139536` |
| | | | **first derivative, polynomial order 4** | |
| 1286 | `80ce2287` | `Row` | `window 5 (m = 2)` | `(1/12)*[1, -8, 0, 8, -1]; noise gain sum w**2 = 65/72` |
| 1287 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/252)*[22, -67, -58, 0, 58, 67, -22]; noise gain sum w**2 = 397/1512` |
| 1288 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/1188)*[86, -142, -193, -126, 0, 126, 193, 142, -86]; noise gain sum w**2 = 815/7128` |
| 1289 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/5148)*[300, -294, -532, -503, -296, 0, 296, 503, 532, 294, -300]; noise gain sum w**2 = 1865/30888` |
| 1290 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/24024)*[1133, -660, -1578, -1796, -1489, -832, 0, 832, 1489, 1796, 1578, 660, -1133]; noise gain sum w**2 = 5167/144144` |
| 1291 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/334152)*[12922, -4121, -14150, -18334, -17842, -13843, -7506, 0, 7506, 13843, 17842, 18334, 14150, 4121, -12922]; noise gain sum w**2 = 46205/2004912` |
| 1292 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/23256)*[748, -98, -643, -930, -1002, -902, -673, -358, 0, 358, 673, 902, 1002, 930, 643, 98, -748]; noise gain sum w**2 = 2191/139536` |
| | | | **first derivative, polynomial order 5** | |
| 1293 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/60)*[-1, 9, -45, 0, 45, -9, 1]; noise gain sum w**2 = 2107/1800` |
| 1294 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/8580)*[-254, 1381, -2269, -2879, 0, 2879, 2269, -1381, 254]; noise gain sum w**2 = 107753/257400` |
| 1295 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/17160)*[-573, 2166, -1249, -3774, -3084, 0, 3084, 3774, 1249, -2166, 573]; noise gain sum w**2 = 106063/514800` |
| 1296 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/291720)*[-9647, 27093, -12, -33511, -45741, -31380, 0, 31380, 45741, 33511, 12, -27093, 9647]; noise gain sum w**2 = 39767/336600` |
| 1297 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/2519400)*[-78351, 169819, 65229, -130506, -266401, -279975, -175125, 0, 175125, 279975, 266401, 130506, -65229, -169819, 78351]; noise gain sum w**2 = 5627251/75582000` |
| 1298 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/503880)*[-14404, 24661, 16679, -8671, -32306, -43973, -40483, -23945, 0, 23945, 40483, 43973, 32306, 8671, -16679, -24661, 14404]; noise gain sum w**2 = 757151/15116400` |
| | | | **second derivative, polynomial order 2** | |
| 1299 | `80ce2287` | `Row` | `window 5 (m = 2)` | `(1/7)*[2, -1, -2, -1, 2]; noise gain sum w**2 = 2/7` |
| 1300 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/42)*[5, 0, -3, -4, -3, 0, 5]; noise gain sum w**2 = 1/21` |
| 1301 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/462)*[28, 7, -8, -17, -20, -17, -8, 7, 28]; noise gain sum w**2 = 1/77` |
| 1302 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/429)*[15, 6, -1, -6, -9, -10, -9, -6, -1, 6, 15]; noise gain sum w**2 = 2/429` |
| 1303 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/1001)*[22, 11, 2, -5, -10, -13, -14, -13, -10, -5, 2, 11, 22]; noise gain sum w**2 = 2/1001` |
| 1304 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/6188)*[91, 52, 19, -8, -29, -44, -53, -56, -53, -44, -29, -8, 19, 52, 91]; noise gain sum w**2 = 3/3094` |
| 1305 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/3876)*[40, 25, 12, 1, -8, -15, -20, -23, -24, -23, -20, -15, -8, 1, 12, 25, 40]; noise gain sum w**2 = 1/1938` |
| | | | **second derivative, polynomial order 3** | |
| 1306 | `80ce2287` | `Row` | `window 5 (m = 2)` | `(1/7)*[2, -1, -2, -1, 2]; noise gain sum w**2 = 2/7` |
| 1307 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/42)*[5, 0, -3, -4, -3, 0, 5]; noise gain sum w**2 = 1/21` |
| 1308 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/462)*[28, 7, -8, -17, -20, -17, -8, 7, 28]; noise gain sum w**2 = 1/77` |
| 1309 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/429)*[15, 6, -1, -6, -9, -10, -9, -6, -1, 6, 15]; noise gain sum w**2 = 2/429` |
| 1310 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/1001)*[22, 11, 2, -5, -10, -13, -14, -13, -10, -5, 2, 11, 22]; noise gain sum w**2 = 2/1001` |
| 1311 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/6188)*[91, 52, 19, -8, -29, -44, -53, -56, -53, -44, -29, -8, 19, 52, 91]; noise gain sum w**2 = 3/3094` |
| 1312 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/3876)*[40, 25, 12, 1, -8, -15, -20, -23, -24, -23, -20, -15, -8, 1, 12, 25, 40]; noise gain sum w**2 = 1/1938` |
| | | | **second derivative, polynomial order 4** | |
| 1313 | `80ce2287` | `Row` | `window 5 (m = 2)` | `(1/12)*[-1, 16, -30, 16, -1]; noise gain sum w**2 = 707/72` |
| 1314 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/132)*[-13, 67, -19, -70, -19, 67, -13]; noise gain sum w**2 = 679/792` |
| 1315 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/1716)*[-126, 371, 151, -211, -370, -211, 151, 371, -126]; noise gain sum w**2 = 2023/10296` |
| 1316 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/1716)*[-90, 174, 146, 1, -136, -190, -136, 1, 146, 174, -90]; noise gain sum w**2 = 673/10296` |
| 1317 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/58344)*[-2211, 2970, 3504, 1614, -971, -3016, -3780, -3016, -971, 1614, 3504, 2970, -2211]; noise gain sum w**2 = 9415/350064` |
| 1318 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/1108536)*[-31031, 29601, 44495, 31856, 6579, -19751, -38859, -45780, -38859, -19751, 6579, 31856, 44495, 29601, -31031]; noise gain sum w**2 = 84707/6651216` |
| 1319 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/100776)*[-2132, 1443, 2691, 2405, 1256, -207, -1557, -2489, -2820, -2489, -1557, -207, 1256, 2405, 2691, 1443, -2132]; noise gain sum w**2 = 4033/604656` |
| | | | **second derivative, polynomial order 5** | |
| 1320 | `79a582e0` | `Row` | `window 7 (m = 3)` | `(1/132)*[-13, 67, -19, -70, -19, 67, -13]; noise gain sum w**2 = 679/792` |
| 1321 | `856cadc9` | `Row` | `window 9 (m = 4)` | `(1/1716)*[-126, 371, 151, -211, -370, -211, 151, 371, -126]; noise gain sum w**2 = 2023/10296` |
| 1322 | `e762f195` | `Row` | `window 11 (m = 5)` | `(1/1716)*[-90, 174, 146, 1, -136, -190, -136, 1, 146, 174, -90]; noise gain sum w**2 = 673/10296` |
| 1323 | `2d06e9fc` | `Row` | `window 13 (m = 6)` | `(1/58344)*[-2211, 2970, 3504, 1614, -971, -3016, -3780, -3016, -971, 1614, 3504, 2970, -2211]; noise gain sum w**2 = 9415/350064` |
| 1324 | `0cd6cb47` | `Row` | `window 15 (m = 7)` | `(1/1108536)*[-31031, 29601, 44495, 31856, 6579, -19751, -38859, -45780, -38859, -19751, 6579, 31856, 44495, 29601, -31031]; noise gain sum w**2 = 84707/6651216` |
| 1325 | `e16a49aa` | `Row` | `window 17 (m = 8)` | `(1/100776)*[-2132, 1443, 2691, 2405, 1256, -207, -1557, -2489, -2820, -2489, -1557, -207, 1256, 2405, 2691, 1443, -2132]; noise gain sum w**2 = 4033/604656` |
| | | | **Closed forms (verified exactly for m = 2..9)** | |
| 1326 | `60da86dc` | `Row` | `Smoothing, quadratic/cubic (orders 2 and 3)` | `w_j = 3(3m**2 + 3m - 1 - 5 j**2)/((2m+1)(2m-1)(2m+3)), j = -m..m (sum 1; w_0 = 3(3m**2+3m-1)/((2m+1)(2m-1)(2m+3)))` |
| 1327 | `8a82e4c2` | `Row` | `First derivative, linear/quadratic (orders 1 and 2: Lanczos differentiator)` | `w_j = 3 j/(m(m+1)(2m+1)) = j/sum_i i**2; f'(x_i) ~ (1/h) sum_j w_j y_(i+j)` |
| 1328 | `cb9e22fb` | `Row` | `Second derivative, quadratic/cubic (orders 2 and 3)` | `w_j = 2((2m+1) j**2 - S_2)/((2m+1) S_4 - S_2**2), S_2 = sum i**2 = m(m+1)(2m+1)/3, S_4 = sum i**4 = m(m+1)(2m+1)(3m**2+3m-1)/15` |
| 1329 | `5dfec0e6` | `Row` | `Noise gain of smoothing filters` | `sum_j w_j**2 for orders 0/1 (moving average) = 1/(2m+1); for orders 2/3 = 3(3m**2+3m-1)/((2m+1)(2m-1)(2m+3)) (equals w_0); variance reduction factor is this number` |
| 1330 | `263ccc19` | `Row` | `Equivalence with local least squares` | `the Savitzky-Golay filter of order k equals evaluating the degree-k least-squares polynomial fitted in the window; it reproduces polynomials of degree <= k exactly, and for odd derivative with order k = 2r+1 equals the order 2r filter` |


#### P08.C09 Richardson-Romberg Weights for Derivatives  (leaves 1331..1345, 15 leaves)

| ord | key | kind | expression | weights on the base differences (exact) |
|---:|:---|:---|:---|:---|
| | | | **Central first difference D(h) = (f(x+h) - f(x-h))/(2h), steps h, h/2, ..., h/2**M** | |
| 1331 | `07f273f5` | `Row` | `M = 1 (order 4)` | `w = [-1/3, 4/3]` |
| 1332 | `365a8486` | `Row` | `M = 2 (order 6)` | `w = [1/45, -4/9, 64/45]` |
| 1333 | `f703b79f` | `Row` | `M = 3 (order 8)` | `w = [-1/2835, 4/135, -64/135, 4096/2835]` |
| 1334 | `2830d6cf` | `Row` | `M = 4 (order 10)` | `w = [1/722925, -4/8505, 64/2025, -4096/8505, 1048576/722925]` |
| 1335 | `70a70ff0` | `Row` | `M = 5 (order 12)` | `w = [-1/739552275, 4/2168775, -64/127575, 4096/127575, -1048576/2168775, 1073741824/739552275]` |
| 1336 | `39bee7a5` | `Row` | `M = 6 (order 14)` | `w = [1/3028466566125, -4/2218656825, 64/32531625, -4096/8037225, 1048576/32531625, -1073741824/2218656825, 4398046511104/3028466566125]` |
| | | | **Forward first difference D(h) = (f(x+h) - f(x))/h, steps h, h/2, ..., h/2**M** | |
| 1337 | `63f781f7` | `Row` | `M = 1 (order 2)` | `w = [-1, 2]` |
| 1338 | `ba621017` | `Row` | `M = 2 (order 3)` | `w = [1/3, -2, 8/3]` |
| 1339 | `8f0da143` | `Row` | `M = 3 (order 4)` | `w = [-1/21, 2/3, -8/3, 64/21]` |
| 1340 | `a0bb6263` | `Row` | `M = 4 (order 5)` | `w = [1/315, -2/21, 8/9, -64/21, 1024/315]` |
| 1341 | `78a569d7` | `Row` | `M = 5 (order 6)` | `w = [-1/9765, 2/315, -8/63, 64/63, -1024/315, 32768/9765]` |
| | | | **Second central difference, steps h, h/2, ..., h/2**M (error expansion in h**2)** | |
| 1342 | `07f273f5` | `Row` | `M = 1 (order 4)` | `same weights as the first-derivative central table: [-1/3, 4/3]` |
| 1343 | `365a8486` | `Row` | `M = 2 (order 6)` | `same weights as the first-derivative central table: [1/45, -4/9, 64/45]` |
| 1344 | `f703b79f` | `Row` | `M = 3 (order 8)` | `same weights as the first-derivative central table: [-1/2835, 4/135, -64/135, 4096/2835]` |
| 1345 | `2830d6cf` | `Row` | `M = 4 (order 10)` | `same weights as the first-derivative central table: [1/722925, -4/8505, 64/2025, -4096/8505, 1048576/722925]` |


#### P08.C10 Spectral Differentiation Matrices  (leaves 1346..1352, 7 leaves)

| ord | key | kind | expression | entries and verified properties |
|---:|:---|:---|:---|:---|
| | | | **Chebyshev collocation matrix, nodes x_j = cos(pi j/N)** | |
| 1346 | `4138144f` | `Row` | `Entries (Trefethen)` | `D_ij = (c_i/c_j)(-1)**(i+j)/(x_i - x_j) for i != j with c_0 = c_N = 2 and c_j = 1 otherwise; D_ii = -sum_(j != i) D_ij (negative-sum trick, better rounding than the explicit formula); D_00 = (2N**2 + 1)/6, D_NN = -(2N**2 + 1)/6, D_jj = -x_j/(2(1 - x_j**2)) for 0 < j < N` |
| 1347 | `f74b8d6d` | `Row` | `Norm growth (computed spectral norm, error on exp(x) sin(5x))` | `N = 8: \|\|D\|\|_2 = 36.8, max error 2.6e-01; N = 16: \|\|D\|\|_2 = 142.3, max error 2.1e-06; N = 32: \|\|D\|\|_2 = 564.6, max error 2.0e-13; N = 64: \|\|D\|\|_2 = 2253, max error 1.3e-12; ratio \|\|D\|\|_2/N**2 = 0.575, 0.556, 0.551, 0.550 (norm grows like N**2 because the node spacing near the ends is ~ 1/N**2)` |
| 1348 | `7a59b900` | `Row` | `Spectral accuracy` | `for f analytic in a Bernstein ellipse E_rho the error of p_N' is O(rho**(-N)) (geometric), for f in C**k it is O(N**(2-k)); errors reach machine precision at N ~ 20-40 for entire functions of moderate size` |
| 1349 | `ed1b167b` | `Row` | `Stiffness consequence` | `since \|\|D\|\|_2 ~ N**2 an explicit time step for u_t = u_x must satisfy dt ~ N**(-2) (versus N**(-1) for equispaced Fourier or finite differences), and for u_t = u_xx dt ~ N**(-4); Chebyshev points trade a stiff time step for spectral accuracy and boundary resolution` |
| | | | **Fourier and sinc differentiation matrices** | |
| 1350 | `973d4abe` | `Row` | `Periodic Fourier matrix (N even, spacing h = 2 pi/N)` | `D_ij = (1/2)(-1)**(i-j) cot((i-j) h/2) for i != j, D_ii = 0 (exact on trigonometric polynomials of degree < N/2; the N/2 mode is zeroed); second derivative D2_ij = -(1/2)(-1)**(i-j)/sin**2((i-j) h/2), D2_ii = -(N**2 + 2)/12 (checked on small N)` |
| 1351 | `088a8f48` | `Row` | `Sinc (infinite grid) matrix` | `D_ij = (-1)**(i-j)/((i-j) h) for i != j, D_ii = 0 (derivative of the sinc interpolant; limit N -> inf of the Fourier matrix); second derivative: D2_ij = -2(-1)**(i-j)/((i-j)**2 h**2), D2_ii = -pi**2/(3 h**2); exact for functions band-limited to \|k\| < pi/h` |
| 1352 | `c2c6faa3` | `Row` | `Fourier matrix is the N -> inf limit of central stencils` | `central first-derivative weights a_j = (-1)**(j+1)/j in the limit of stencil half-width -> inf (Fornberg 1998); a spectral method is the p -> N limit of the finite-difference family, on periodic grids exactly equivalent` |


# 17. REGENERATION
Rebuild `.vfd` from `finite-difference-calculus.md` whenever the embedded SHA-256 (§16.3) changes.
